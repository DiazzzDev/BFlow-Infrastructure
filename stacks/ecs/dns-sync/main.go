package main

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"os"
	"strings"
	"time"

	"github.com/aws/aws-lambda-go/events"
	"github.com/aws/aws-lambda-go/lambda"
	"github.com/aws/aws-sdk-go-v2/config"
	"github.com/aws/aws-sdk-go-v2/service/ec2"
	"github.com/aws/aws-sdk-go-v2/service/ecs"
	ecstypes "github.com/aws/aws-sdk-go-v2/service/ecs/types"
	"github.com/aws/aws-sdk-go-v2/service/secretsmanager"
)

const (
	publicIPMaxAttempts   = 5
	publicIPRetryInterval = 3 * time.Second
	taskLookupMaxAttempts = 5
	taskLookupRetryDelay  = 2 * time.Second
	cloudflareAPIBase     = "https://api.cloudflare.com/client/v4"
)

type ecsServiceActionDetail struct {
	EventName  string `json:"eventName"`
	ClusterArn string `json:"clusterArn"`
}

type cloudflareConfig struct {
	APIToken   string
	ZoneID     string
	RecordID   string
	RecordName string
}

type cloudflareDNSRecord struct {
	Content string `json:"content"`
	Name    string `json:"name"`
	Type    string `json:"type"`
}

type cloudflareRecordResponse struct {
	Success bool                `json:"success"`
	Result  cloudflareDNSRecord `json:"result"`
	Errors  []struct {
		Message string `json:"message"`
	} `json:"errors"`
}

type syncResult struct {
	Status     string `json:"status"`
	PublicIP   string `json:"publicIp,omitempty"`
	PreviousIP string `json:"previousIp,omitempty"`
}

type ecsAPI interface {
	ListTasks(context.Context, *ecs.ListTasksInput, ...func(*ecs.Options)) (*ecs.ListTasksOutput, error)
	DescribeTasks(context.Context, *ecs.DescribeTasksInput, ...func(*ecs.Options)) (*ecs.DescribeTasksOutput, error)
}

type ec2API interface {
	DescribeNetworkInterfaces(context.Context, *ec2.DescribeNetworkInterfacesInput, ...func(*ec2.Options)) (*ec2.DescribeNetworkInterfacesOutput, error)
}

type secretsAPI interface {
	GetSecretValue(context.Context, *secretsmanager.GetSecretValueInput, ...func(*secretsmanager.Options)) (*secretsmanager.GetSecretValueOutput, error)
}

type handlerDeps struct {
	ecsClient         ecsAPI
	ec2Client         ec2API
	secretsClient     secretsAPI
	httpClient        *http.Client
	cloudflareAPIBase string

	ecsClusterName       string
	ecsServiceName       string
	cloudflareSecretARN  string
	cloudflareZoneID     string
	cloudflareRecordID   string
	cloudflareRecordName string
}

func main() {
	ctx := context.Background()

	cfg, err := config.LoadDefaultConfig(ctx)
	if err != nil {
		panic(fmt.Sprintf("unable to load AWS config: %v", err))
	}

	deps := &handlerDeps{
		ecsClient:            ecs.NewFromConfig(cfg),
		ec2Client:            ec2.NewFromConfig(cfg),
		secretsClient:        secretsmanager.NewFromConfig(cfg),
		httpClient:           &http.Client{Timeout: 10 * time.Second},
		cloudflareAPIBase:    cloudflareAPIBase,
		ecsClusterName:       os.Getenv("ECS_CLUSTER_NAME"),
		ecsServiceName:       os.Getenv("ECS_SERVICE_NAME"),
		cloudflareSecretARN:  os.Getenv("CLOUDFLARE_SECRET_ARN"),
		cloudflareZoneID:     os.Getenv("CLOUDFLARE_ZONE_ID"),
		cloudflareRecordID:   os.Getenv("CLOUDFLARE_DNS_RECORD_ID"),
		cloudflareRecordName: os.Getenv("CLOUDFLARE_DNS_RECORD_NAME"),
	}

	lambda.Start(deps.handle)
}

func (d *handlerDeps) handle(ctx context.Context, event events.CloudWatchEvent) (syncResult, error) {
	if event.Source != "aws.ecs" || event.DetailType != "ECS Service Action" {
		return syncResult{Status: "skipped: unexpected event type"}, nil
	}

	var detail ecsServiceActionDetail
	if err := json.Unmarshal(event.Detail, &detail); err != nil {
		return syncResult{}, fmt.Errorf("decoding event detail: %w", err)
	}

	if detail.EventName != "SERVICE_STEADY_STATE" {
		return syncResult{Status: "skipped: service not steady"}, nil
	}
	if !matchesCluster(detail.ClusterArn, d.ecsClusterName) ||
		!containsServiceResource(event.Resources, d.ecsClusterName, d.ecsServiceName) {
		return syncResult{Status: "skipped: different service"}, nil
	}

	eniID, err := d.currentTaskENI(ctx)
	if err != nil {
		return syncResult{}, err
	}
	if eniID == "" {
		fmt.Println("No RUNNING task with an ENI attachment found for the service.")
		return syncResult{Status: "skipped: no active task"}, nil
	}

	publicIP, err := d.getPublicIPWithRetry(ctx, eniID)
	if err != nil {
		return syncResult{}, err
	}
	if publicIP == "" {
		return syncResult{}, fmt.Errorf("no public IP resolved for ENI %s after %d attempts", eniID, publicIPMaxAttempts)
	}

	cfConfig, err := d.getCloudflareConfig(ctx)
	if err != nil {
		return syncResult{}, err
	}

	record, err := d.getCurrentDNSRecord(cfConfig)
	if err != nil {
		return syncResult{}, err
	}
	if record.Name != cfConfig.RecordName || record.Type != "A" {
		return syncResult{}, fmt.Errorf(
			"Cloudflare record %s/%s is %q type %q; expected name %q type A",
			cfConfig.ZoneID, cfConfig.RecordID, record.Name, record.Type, cfConfig.RecordName,
		)
	}

	if record.Content == publicIP {
		fmt.Printf("DNS already points to %s. Nothing to do.\n", publicIP)
		return syncResult{Status: "noop", PublicIP: publicIP}, nil
	}

	if err := d.updateDNSRecord(cfConfig, publicIP); err != nil {
		return syncResult{}, err
	}

	fmt.Printf("Updated %s from %s to %s.\n", cfConfig.RecordName, record.Content, publicIP)
	return syncResult{Status: "updated", PublicIP: publicIP, PreviousIP: record.Content}, nil
}

func matchesCluster(clusterARN, clusterName string) bool {
	return strings.HasSuffix(clusterARN, ":cluster/"+clusterName)
}

func containsServiceResource(resources []string, clusterName, serviceName string) bool {
	expectedSuffix := ":service/" + clusterName + "/" + serviceName
	for _, resource := range resources {
		if strings.HasSuffix(resource, expectedSuffix) {
			return true
		}
	}
	return false
}

func isEligibleRunningTask(task *ecstypes.Task) bool {
	// ECS reports UNKNOWN for tasks without a container health check. A
	// SERVICE_STEADY_STATE event confirms the service is stable, so reject
	// only tasks explicitly marked unhealthy.
	return task != nil && task.LastStatus != nil && *task.LastStatus == "RUNNING" &&
		task.HealthStatus != ecstypes.HealthStatusUnhealthy
}

func (d *handlerDeps) currentTaskENI(ctx context.Context) (string, error) {
	for attempt := 1; attempt <= taskLookupMaxAttempts; attempt++ {
		eniID, err := d.lookupNewestTaskENI(ctx)
		if err != nil {
			return "", err
		}
		if eniID != "" {
			return eniID, nil
		}

		fmt.Printf("No RUNNING task found yet for %s (attempt %d/%d).\n", d.ecsServiceName, attempt, taskLookupMaxAttempts)
		if attempt < taskLookupMaxAttempts {
			time.Sleep(taskLookupRetryDelay)
		}
	}

	return "", nil
}

func (d *handlerDeps) lookupNewestTaskENI(ctx context.Context) (string, error) {
	listOutput, err := d.ecsClient.ListTasks(ctx, &ecs.ListTasksInput{
		Cluster:       &d.ecsClusterName,
		ServiceName:   &d.ecsServiceName,
		DesiredStatus: ecstypes.DesiredStatusRunning,
	})
	if err != nil {
		return "", fmt.Errorf("listing ECS tasks: %w", err)
	}
	if len(listOutput.TaskArns) == 0 {
		return "", nil
	}

	describeOutput, err := d.ecsClient.DescribeTasks(ctx, &ecs.DescribeTasksInput{
		Cluster: &d.ecsClusterName,
		Tasks:   listOutput.TaskArns,
	})
	if err != nil {
		return "", fmt.Errorf("describing ECS tasks: %w", err)
	}

	var newest *ecstypes.Task
	for i := range describeOutput.Tasks {
		task := &describeOutput.Tasks[i]
		if !isEligibleRunningTask(task) {
			continue
		}
		if newest == nil || taskTimestamp(task).After(taskTimestamp(newest)) {
			newest = task
		}
	}
	if newest == nil {
		return "", nil
	}

	// ECS uses different attachment Type strings in events and DescribeTasks;
	// networkInterfaceId is stable in the API response.
	for _, attachment := range newest.Attachments {
		for _, item := range attachment.Details {
			if item.Name != nil && *item.Name == "networkInterfaceId" && item.Value != nil {
				return *item.Value, nil
			}
		}
	}
	return "", nil
}

func taskTimestamp(task *ecstypes.Task) time.Time {
	if task.StartedAt != nil {
		return *task.StartedAt
	}
	if task.CreatedAt != nil {
		return *task.CreatedAt
	}
	return time.Time{}
}

func (d *handlerDeps) getPublicIPWithRetry(ctx context.Context, eniID string) (string, error) {
	for attempt := 1; attempt <= publicIPMaxAttempts; attempt++ {
		output, err := d.ec2Client.DescribeNetworkInterfaces(ctx, &ec2.DescribeNetworkInterfacesInput{
			NetworkInterfaceIds: []string{eniID},
		})
		if err != nil {
			return "", fmt.Errorf("describing network interface %s: %w", eniID, err)
		}

		if len(output.NetworkInterfaces) > 0 {
			association := output.NetworkInterfaces[0].Association
			if association != nil && association.PublicIp != nil && *association.PublicIp != "" {
				return *association.PublicIp, nil
			}
		}

		fmt.Printf("Public IP not ready yet for %s (attempt %d/%d).\n", eniID, attempt, publicIPMaxAttempts)
		if attempt < publicIPMaxAttempts {
			time.Sleep(publicIPRetryInterval)
		}
	}
	return "", nil
}

func (d *handlerDeps) getCloudflareConfig(ctx context.Context) (*cloudflareConfig, error) {
	for key, value := range map[string]string{
		"CLOUDFLARE_ZONE_ID":         d.cloudflareZoneID,
		"CLOUDFLARE_DNS_RECORD_ID":   d.cloudflareRecordID,
		"CLOUDFLARE_DNS_RECORD_NAME": d.cloudflareRecordName,
	} {
		if strings.TrimSpace(value) == "" {
			return nil, fmt.Errorf("required environment variable %s is empty", key)
		}
	}

	output, err := d.secretsClient.GetSecretValue(ctx, &secretsmanager.GetSecretValueInput{
		SecretId: &d.cloudflareSecretARN,
	})
	if err != nil {
		return nil, fmt.Errorf("reading Cloudflare secret: %w", err)
	}
	if output.SecretString == nil {
		return nil, fmt.Errorf("Cloudflare secret has no SecretString")
	}

	var secret struct {
		APIToken string `json:"CLOUDFLARE_API_TOKEN"`
	}
	if err := json.Unmarshal([]byte(*output.SecretString), &secret); err != nil {
		return nil, fmt.Errorf("decoding Cloudflare secret: %w", err)
	}
	if strings.TrimSpace(secret.APIToken) == "" {
		return nil, fmt.Errorf("Cloudflare secret has no API token")
	}

	return &cloudflareConfig{
		APIToken:   secret.APIToken,
		ZoneID:     d.cloudflareZoneID,
		RecordID:   d.cloudflareRecordID,
		RecordName: d.cloudflareRecordName,
	}, nil
}

func (d *handlerDeps) cloudflareRequest(method, path string, cfg *cloudflareConfig, payload any) (*cloudflareRecordResponse, error) {
	var body io.Reader
	if payload != nil {
		encoded, err := json.Marshal(payload)
		if err != nil {
			return nil, fmt.Errorf("encoding Cloudflare payload: %w", err)
		}
		body = bytes.NewReader(encoded)
	}

	apiBase := d.cloudflareAPIBase
	if apiBase == "" {
		apiBase = cloudflareAPIBase
	}
	req, err := http.NewRequest(method, apiBase+path, body)
	if err != nil {
		return nil, fmt.Errorf("building Cloudflare request: %w", err)
	}
	req.Header.Set("Authorization", "Bearer "+cfg.APIToken)
	req.Header.Set("Content-Type", "application/json")

	resp, err := d.httpClient.Do(req)
	if err != nil {
		return nil, fmt.Errorf("calling Cloudflare API: %w", err)
	}
	defer resp.Body.Close()

	respBody, err := io.ReadAll(resp.Body)
	if err != nil {
		return nil, fmt.Errorf("reading Cloudflare response: %w", err)
	}
	if resp.StatusCode < http.StatusOK || resp.StatusCode >= http.StatusMultipleChoices {
		return nil, fmt.Errorf("Cloudflare API returned HTTP %d", resp.StatusCode)
	}

	var parsed cloudflareRecordResponse
	if err := json.Unmarshal(respBody, &parsed); err != nil {
		return nil, fmt.Errorf("decoding Cloudflare response (status %d): %w", resp.StatusCode, err)
	}
	if !parsed.Success {
		return nil, fmt.Errorf("Cloudflare API request failed: %v", parsed.Errors)
	}
	return &parsed, nil
}

func (d *handlerDeps) getCurrentDNSRecord(cfg *cloudflareConfig) (*cloudflareDNSRecord, error) {
	path := fmt.Sprintf("/zones/%s/dns_records/%s", url.PathEscape(cfg.ZoneID), url.PathEscape(cfg.RecordID))
	result, err := d.cloudflareRequest(http.MethodGet, path, cfg, nil)
	if err != nil {
		return nil, fmt.Errorf("reading Cloudflare DNS record: %w", err)
	}
	return &result.Result, nil
}

func (d *handlerDeps) updateDNSRecord(cfg *cloudflareConfig, publicIP string) error {
	path := fmt.Sprintf("/zones/%s/dns_records/%s", url.PathEscape(cfg.ZoneID), url.PathEscape(cfg.RecordID))
	payload := map[string]any{
		"type":    "A",
		"name":    cfg.RecordName,
		"content": publicIP,
		"proxied": true,
		"ttl":     1,
	}
	if _, err := d.cloudflareRequest(http.MethodPut, path, cfg, payload); err != nil {
		return fmt.Errorf("updating Cloudflare DNS record: %w", err)
	}
	return nil
}
