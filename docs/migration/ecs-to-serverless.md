# ECS and Serverless coexistence

Serverless remains experimental and has a Terraform stack and state separate
from ECS. Its existing remote backend uses the key
`bflow-serverless/production.tfstate`, which remains in use when the stack is
moved into this repository. The ECS monolith remains the production service
during this repository extraction. This repository migration does not cut
traffic, change DNS, or run `apply`.

Before a future cutover, verify route, job, authorization, and observability
parity, Supabase access, and the exact path back to ECS. To roll back traffic,
follow the Serverless section of
[rollback-procedure.md](rollback-procedure.md).
