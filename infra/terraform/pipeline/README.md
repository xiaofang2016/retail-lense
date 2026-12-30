# Delivery Pipeline

This directory is an independent Terraform root for the CI/CD control plane. Its state must not be shared with the runtime Terraform root in `..`.

It creates a GitHub CodeConnections connection, KMS-encrypted CodePipeline artifact storage, CodeBuild, and an ECS deployment pipeline. Runtime resources are referenced by names through input variables; this root does not create or import VPC, ECS, ECR, security-group, or application data resources.

After the first apply, open the CodeConnections resource in the AWS Console and complete the GitHub authorization while its status is `PENDING`. Then release the pipeline.

```sh
cd infra/terraform/pipeline
terraform init
terraform apply
```