package main

import (
	"context"
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/aws/aws-lambda-go/events"
	"github.com/aws/aws-sdk-go-v2/aws"
	"github.com/aws/aws-sdk-go-v2/service/ec2"
	ec2types "github.com/aws/aws-sdk-go-v2/service/ec2/types"
	"github.com/aws/aws-sdk-go-v2/service/ecs"
	ecstypes "github.com/aws/aws-sdk-go-v2/service/ecs/types"
	"github.com/aws/aws-sdk-go-v2/service/secretsmanager"
)

const (
	testCluster    = "bflow-cluster"
	testService    = "bflow-service"
	testOther      = "bflow-mcp"
	testPublicIP   = "203.0.113.24"
	testZoneID     = "zone-123"
	testRecordID   = "record-456"
	testRecordName = "api.example.com"
)

type fakeECS struct {
	listCalls     int
	describeCalls int
	healthStatus  ecstypes.HealthStatus
}

func (f *fakeECS) ListTasks(context.Context, *ecs.ListTasksInput, ...func(*ecs.Options)) (*ecs.ListTasksOutput, error) {
	f.listCalls++
	return &ecs.ListTasksOutput{TaskArns: []string{"task/test"}}, nil
}

func (f *fakeECS) DescribeTasks(context.Context, *ecs.DescribeTasksInput, ...func(*ecs.Options)) (*ecs.DescribeTasksOutput, error) {
	f.describeCalls++
	healthStatus := f.healthStatus
	if healthStatus == "" {
		healthStatus = ecstypes.HealthStatusHealthy
	}
	return &ecs.DescribeTasksOutput{Tasks: []ecstypes.Task{{
		LastStatus:   aws.String("RUNNING"),
		HealthStatus: healthStatus,
		Attachments: []ecstypes.Attachment{{
			Details: []ecstypes.KeyValuePair{{
				Name:  aws.String("networkInterfaceId"),
				Value: aws.String("eni-test"),
			}},
		}},
	}}}, nil
}

type fakeEC2 struct {
	calls int
}

func (f *fakeEC2) DescribeNetworkInterfaces(context.Context, *ec2.DescribeNetworkInterfacesInput, ...func(*ec2.Options)) (*ec2.DescribeNetworkInterfacesOutput, error) {
	f.calls++
	return &ec2.DescribeNetworkInterfacesOutput{NetworkInterfaces: []ec2types.NetworkInterface{{
		Association: &ec2types.NetworkInterfaceAssociation{PublicIp: aws.String(testPublicIP)},
	}}}, nil
}

type fakeSecrets struct {
	calls int
}

func (f *fakeSecrets) GetSecretValue(context.Context, *secretsmanager.GetSecretValueInput, ...func(*secretsmanager.Options)) (*secretsmanager.GetSecretValueOutput, error) {
	f.calls++
	return &secretsmanager.GetSecretValueOutput{
		SecretString: aws.String(`{"CLOUDFLARE_API_TOKEN":"test-token"}`),
	}, nil
}

func newTestDeps(t *testing.T, currentIP string, failUpdate bool) (*handlerDeps, *fakeECS, *fakeEC2, *fakeSecrets, *[]string) {
	t.Helper()

	methods := []string{}
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if got, want := r.URL.Path, "/client/v4/zones/"+testZoneID+"/dns_records/"+testRecordID; got != want {
			t.Errorf("Cloudflare path = %q, want %q", got, want)
		}
		methods = append(methods, r.Method)
		switch r.Method {
		case http.MethodGet:
			fmt.Fprintf(w, `{"success":true,"result":{"content":%q,"name":%q,"type":"A"}}`, currentIP, testRecordName)
		case http.MethodPut:
			if failUpdate {
				fmt.Fprint(w, `{"success":false,"errors":[{"message":"permission denied"}]}`)
				return
			}
			var payload map[string]any
			if err := json.NewDecoder(r.Body).Decode(&payload); err != nil {
				t.Errorf("decode Cloudflare update: %v", err)
			}
			if payload["name"] != testRecordName || payload["content"] != testPublicIP {
				t.Errorf("unexpected Cloudflare update payload: %#v", payload)
			}
			fmt.Fprint(w, `{"success":true,"result":{"content":"203.0.113.24","name":"api.example.com","type":"A"}}`)
		default:
			t.Errorf("unexpected Cloudflare method %q", r.Method)
			http.Error(w, "unexpected method", http.StatusMethodNotAllowed)
		}
	}))
	t.Cleanup(server.Close)

	ecsClient := &fakeECS{}
	ec2Client := &fakeEC2{}
	secretsClient := &fakeSecrets{}
	deps := &handlerDeps{
		ecsClient:            ecsClient,
		ec2Client:            ec2Client,
		secretsClient:        secretsClient,
		httpClient:           server.Client(),
		cloudflareAPIBase:    server.URL + "/client/v4",
		ecsClusterName:       testCluster,
		ecsServiceName:       testService,
		cloudflareSecretARN:  "secret/test",
		cloudflareZoneID:     testZoneID,
		cloudflareRecordID:   testRecordID,
		cloudflareRecordName: testRecordName,
	}
	return deps, ecsClient, ec2Client, secretsClient, &methods
}

func serviceActionEvent(service string) events.CloudWatchEvent {
	detail, _ := json.Marshal(map[string]string{
		"eventName":  "SERVICE_STEADY_STATE",
		"clusterArn": "arn:aws:ecs:us-east-1:123456789012:cluster/" + testCluster,
	})
	return events.CloudWatchEvent{
		Source:     "aws.ecs",
		DetailType: "ECS Service Action",
		Resources:  []string{"arn:aws:ecs:us-east-1:123456789012:service/" + testCluster + "/" + service},
		Detail:     detail,
	}
}

func TestHandleOwnServiceActionEvent(t *testing.T) {
	deps, ecsClient, ec2Client, secretsClient, methods := newTestDeps(t, "198.51.100.10", false)

	result, err := deps.handle(context.Background(), serviceActionEvent(testService))
	if err != nil {
		t.Fatalf("handle() error = %v", err)
	}
	if result.Status != "updated" || result.PublicIP != testPublicIP {
		t.Fatalf("handle() = %#v, want updated with %s", result, testPublicIP)
	}
	if ecsClient.listCalls != 1 || ecsClient.describeCalls != 1 || ec2Client.calls != 1 || secretsClient.calls != 1 {
		t.Fatalf("unexpected AWS calls: ECS list=%d describe=%d, EC2=%d, Secrets=%d",
			ecsClient.listCalls, ecsClient.describeCalls, ec2Client.calls, secretsClient.calls)
	}
	if got := strings.Join(*methods, ","); got != "GET,PUT" {
		t.Fatalf("Cloudflare methods = %q, want GET,PUT", got)
	}
}

func TestHandleOtherServiceEventDoesNothing(t *testing.T) {
	deps, ecsClient, ec2Client, secretsClient, methods := newTestDeps(t, "198.51.100.10", false)

	result, err := deps.handle(context.Background(), serviceActionEvent(testOther))
	if err != nil {
		t.Fatalf("handle() error = %v", err)
	}
	if result.Status != "skipped: different service" {
		t.Fatalf("handle() status = %q, want different-service skip", result.Status)
	}
	if ecsClient.listCalls != 0 || ecsClient.describeCalls != 0 || ec2Client.calls != 0 || secretsClient.calls != 0 || len(*methods) != 0 {
		t.Fatal("an event for another service caused AWS or Cloudflare calls")
	}
}

func TestHandleMCPServiceActionWithUnknownTaskHealth(t *testing.T) {
	deps, ecsClient, _, _, _ := newTestDeps(t, "198.51.100.10", false)
	deps.ecsServiceName = testOther
	ecsClient.healthStatus = ecstypes.HealthStatusUnknown

	result, err := deps.handle(context.Background(), serviceActionEvent(testOther))
	if err != nil {
		t.Fatalf("handle() error = %v", err)
	}
	if result.Status != "updated" || result.PublicIP != testPublicIP {
		t.Fatalf("handle() = %#v, want updated with %s for the MCP task with unknown health", result, testPublicIP)
	}
}

func TestHandleUnchangedIPDoesNotWrite(t *testing.T) {
	deps, _, _, _, methods := newTestDeps(t, testPublicIP, false)

	result, err := deps.handle(context.Background(), serviceActionEvent(testService))
	if err != nil {
		t.Fatalf("handle() error = %v", err)
	}
	if result.Status != "noop" {
		t.Fatalf("handle() status = %q, want noop", result.Status)
	}
	if got := strings.Join(*methods, ","); got != "GET" {
		t.Fatalf("Cloudflare methods = %q, want only GET", got)
	}
}

func TestHandleCloudflareUpdateError(t *testing.T) {
	deps, _, _, _, _ := newTestDeps(t, "198.51.100.10", true)

	_, err := deps.handle(context.Background(), serviceActionEvent(testService))
	if err == nil || !strings.Contains(err.Error(), "Cloudflare API request failed") {
		t.Fatalf("handle() error = %v, want Cloudflare API failure", err)
	}
}

func TestContainsServiceResource(t *testing.T) {
	if !containsServiceResource(
		[]string{"arn:aws:ecs:us-east-1:123456789012:service/bflow-cluster/bflow-service"},
		"bflow-cluster",
		"bflow-service",
	) {
		t.Fatal("expected exact service resource to match")
	}
	if containsServiceResource(
		[]string{"arn:aws:ecs:us-east-1:123456789012:service/bflow-cluster/bflow-mcp"},
		"bflow-cluster",
		"bflow-service",
	) {
		t.Fatal("event for another service matched")
	}
}

func TestIsEligibleRunningTask(t *testing.T) {
	running := "RUNNING"
	stopped := "STOPPED"
	tests := []struct {
		name string
		task *ecstypes.Task
		want bool
	}{
		{
			name: "healthy running task",
			task: &ecstypes.Task{LastStatus: &running, HealthStatus: ecstypes.HealthStatusHealthy},
			want: true,
		},
		{
			name: "unhealthy task",
			task: &ecstypes.Task{LastStatus: &running, HealthStatus: ecstypes.HealthStatusUnhealthy},
		},
		{
			name: "unknown health is eligible after service steady state",
			task: &ecstypes.Task{LastStatus: &running, HealthStatus: ecstypes.HealthStatusUnknown},
			want: true,
		},
		{
			name: "stopped task",
			task: &ecstypes.Task{LastStatus: &stopped, HealthStatus: ecstypes.HealthStatusHealthy},
		},
		{
			name: "nil task",
		},
	}

	for _, test := range tests {
		t.Run(test.name, func(t *testing.T) {
			if got := isEligibleRunningTask(test.task); got != test.want {
				t.Fatalf("isEligibleRunningTask() = %v, want %v", got, test.want)
			}
		})
	}
}
