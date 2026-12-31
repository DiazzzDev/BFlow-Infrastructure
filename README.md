# BFlow Infrastructure

Repositorio privado que centraliza la infraestructura de BFlow. Los repos de
Backend, MCP y Serverless conservan sus archivos originales; esta extracción
los copia aquí como fuente central de infraestructura.

## Stacks

| Stack | Alcance |
| --- | --- |
| `stacks/ecs/production` | Terraform del monolito ECS, copiado desde `BFlow-Backend/infra/terraform`. |
| `stacks/ecs/mcp/production` | Terraform del MCP, copiado sin cambios de recursos desde `bflow-mcp/infra/terraform`; consulta recursos compartidos del monolito. |
| `stacks/serverless/production` | Terraform experimental serverless, copiado desde `bflow-serverless/terraform` y mantenido con estado independiente. |

Los archivos Terraform de recursos y los templates ECS conservan el contenido
de origen. En las dos pilas ECS la versión mínima de Terraform sube a 1.10 para
usar el bloqueo de estado nativo de S3 (`use_lockfile`). No se cambian recursos
ni direcciones de estado.

Los templates se encuentran bajo `templates/ecs/monolith` y
`templates/ecs/mcp`, porque sus task definitions son distintas. El diagrama
existente del monolito y el de Serverless están disponibles en el sitio de
`website/` mediante los pills **Monolith** y **Serverless**.

## Backend remoto

Cada pila usa un backend S3 y una clave exclusiva. El bucket debe ser dedicado
a state, tener versionamiento, cifrado y bloqueo de acceso público. El backend
usa el perfil AWS del operador; no guarda claves de AWS dentro de Terraform.

Los archivos `backend.hcl.example` documentan las claves. Una vez elegido el
bucket de estado, crea `backend.hcl` junto al stack a partir del ejemplo y
reemplaza el bucket por el existente. Las claves esperadas son:

- `bflow/ecs/monolith/production/terraform.tfstate`
- `bflow/ecs/mcp/production/terraform.tfstate`
- `bflow-serverless/production.tfstate` (the existing Serverless production key)

No inicialices dos stacks con la misma clave. No ejecutes `apply` durante la
migración de estado.

### Migración del state ECS

Los state files locales del monolito y MCP se copiaron a sus carpetas nuevas
como archivos ignorados por Git. Los originales siguen intactos en sus repos.
Con el bucket y una sesión AWS activa, desde la raíz del repo ejecuta por stack.
En PowerShell, define el perfil autenticado de AWS CLI:

```powershell
$env:AWS_PROFILE = "YOUR_AWS_PROFILE"
docker run --rm `
  -v "${PWD}:/workspace" `
  -v "${USERPROFILE}\.aws:/root/.aws:ro" `
  -w /workspace/stacks/ecs/production `
  -e AWS_PROFILE `
  hashicorp/terraform:1.17.3 init -migrate-state -backend-config=backend.hcl
```

Repite el comando con `-w /workspace/stacks/ecs/mcp/production` y la
configuración de backend de MCP. Después, verifica `terraform state list` y
ejecuta `terraform plan`. La migración se considera correcta cuando el plan del
monolito muestra `No changes`.

La versión Serverless ya usa state remoto en el workflow existente. La pila
nueva conserva su clave `bflow-serverless/production.tfstate`; así no inicializa
un state vacío. No importes recursos Serverless ni cambies tráfico con este
trabajo.

## Configuración local y secretos

Las copias locales de entorno están organizadas bajo
`templates/env/monolith/` y `templates/env/mcp/`, junto a los ejemplos de cada
entorno. Git ignora `.env` y `*.env` en cualquier carpeta. Los originales de
Backend y MCP permanecen intactos. Versiona solo los ejemplos saneados.
`terraform.tfvars`, `*.auto.tfvars`, archivos de state y planes también son
locales e ignorados. Para configurar un stack, parte de su
`terraform.tfvars.example` y conserva el resultado local junto al ejemplo.

La validación de CI comprueba que esos archivos locales no estén versionados y
ejecuta un escaneo de secretos antes de aceptar cambios. Borrar un secreto en
un commit nuevo no lo quita del historial Git; ante una exposición, rota primero
las credenciales afectadas y limpia la historia publicada antes de volver a
publicar.

## Validación

`scripts/validate-stacks.sh` ejecuta `terraform fmt -check`, inicializa los
providers sin backend remoto y corre `terraform validate` en cada stack con el
lockfile en modo de solo lectura. Las validaciones de templates, sintaxis y
higiene de secretos también corren en CI. Estas comprobaciones locales no
requieren credenciales AWS. Un plan contra el state remoto sí requiere una
sesión AWS autenticada.

```bash
bash scripts/validate-stacks.sh
```

## Rollback

Consulta [el procedimiento de rollback](docs/migration/rollback-procedure.md)
antes de devolver un backend a su ubicación anterior o de enrutar tráfico desde
Serverless hacia ECS.
