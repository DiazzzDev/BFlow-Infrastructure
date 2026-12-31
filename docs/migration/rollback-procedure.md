# Procedimiento de rollback

Este procedimiento cubre la extracción del state de Terraform y el retorno de
tráfico a ECS si una migración futura a Serverless falla. La extracción por sí
sola no cambia recursos AWS ni rutas de tráfico.

## Antes de migrar state

1. Confirma la cuenta y región AWS con el operador.
2. Verifica que el bucket dedicado de state tenga versionamiento, cifrado y
   bloqueo de acceso público.
3. Respalda el state actual a un archivo local protegido. Los estados ECS
   actuales son locales, así que copia primero los archivos sin inicializar el
   backend S3:

   ```bash
   cp stacks/ecs/production/terraform.tfstate ecs-monolith-before-migration.tfstate
   cp stacks/ecs/mcp/production/terraform.tfstate ecs-mcp-before-migration.tfstate
   ```

   Cuando un stack ya use S3, respáldalo con `terraform state pull` en vez de
   copiar un state local. No agregues los respaldos a Git.

4. Confirma que cada stack tiene su propia clave S3 y el `backend.hcl` correcto.
5. Ejecuta `terraform init -migrate-state` en el stack nuevo. No ejecutes
   `terraform apply` durante la migración.
6. Compara el número de direcciones de `terraform state list` antes y después.
   En el monolito, ejecuta `terraform plan`; el resultado esperado es `No
   changes`.

## Revertir la ubicación del state

Si `init -migrate-state` falla antes de finalizar, detente y conserva los dos
archivos state originales. El comando copia el state; no borres los archivos
locales de origen.

Si después de la migración quieres regresar a los repos originales:

1. Congela los applies y guarda una copia del backend actual:

   ```bash
   terraform -chdir=stacks/ecs/production state pull > ecs-monolith-rollback.tfstate
   terraform -chdir=stacks/ecs/mcp/production state pull > ecs-mcp-rollback.tfstate
   ```

2. Cambia al directorio Terraform original del repo correspondiente, que aún
   conserva su configuración y state local. Copia el archivo de respaldo más
   reciente a ese directorio y empújalo al backend local, después de comprobar
   cuenta, stack y respaldo:

   ```bash
   cd ../BFlow-Backend/infra/terraform
   terraform state push -force ./ecs-monolith-rollback.tfstate
   cd ../../../bflow-mcp/infra/terraform
   terraform state push -force ./ecs-mcp-rollback.tfstate
   ```

3. Ejecuta `terraform state list` y `terraform plan` desde el repo original.
   Continúa solo si el plan coincide con el entorno. Conserva el backend S3 y
   sus versiones hasta confirmar el rollback.

No alternes applies entre las dos ubicaciones. Debe existir un único backend
activo por stack.

## Revertir una futura ruta Serverless

La pila Serverless se mantiene separada de ECS y su estado no administra los
recursos del monolito. Si una futura activación presenta fallas:

1. Detén el despliegue o cambio de rutas Serverless y conserva ECS activo.
2. Restaura el destino anterior de DNS/API y vuelve a publicar la última imagen
   estable del servicio ECS mediante el flujo de despliegue del monolito.
3. Comprueba salud del servicio ECS, login y las rutas críticas antes de cerrar
   el incidente.
4. Mantén el state Serverless para analizar el problema. No ejecutes `destroy`
   como rollback de tráfico; revisa cualquier plan de destrucción por separado.

El cambio de state de Terraform no requiere recrear recursos, y el rollback de
tráfico no debe modificar el state ECS.
