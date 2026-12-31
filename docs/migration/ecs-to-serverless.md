# Convivencia ECS y Serverless

Serverless permanece experimental y tiene un stack Terraform y un state
separados del ECS. El backend remoto actual usa la clave
`bflow-serverless/production.tfstate`, que se conserva al llevar el stack a este
repo. El monolito ECS sigue siendo el servicio productivo durante esta
extracción. No se hace corte de tráfico, cambio de DNS ni `apply` como parte de
la migración de repositorio.

Antes de un corte futuro, confirma paridad de rutas, jobs, autorizaciones,
observabilidad, acceso a Supabase y la ruta exacta de regreso a ECS. Para
revertir tráfico, sigue el apartado Serverless de
[rollback-procedure.md](rollback-procedure.md).
