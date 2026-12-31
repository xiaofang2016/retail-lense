# Terraform

Runtime infrastructure and the delivery pipeline are separate Terraform roots. Each root composes reusable modules under `modules/`.

## Layout

```text
infra/terraform/
  main.tf                 # runtime root: wires modules together
  pipeline/               # delivery root: independent state
  modules/
    bootstrap/            # least-privilege provisioner role
    app_iam/              # runtime IAM roles, policies, and CI user policies
    auth/                 # sign-in Lambda and Function URL
    network/              # VPC, subnets, NAT, and security groups
    data/                 # S3, DynamoDB, SQS, SNS, EventBridge, completion Lambda
    compute/              # ECR, ECS Fargate, ALB, CloudFront, ElastiCache
    observability/        # CloudWatch log archive through Firehose
    pipeline/             # CodeConnections, CodeBuild, CodePipeline
```

`moved.tf` keeps existing state addresses valid after the module split. `imports.tf` still adopts the pre-existing IAM roles, policies, and the sign-in log group.

## Runtime apply

The authentication profile first creates `retaillen-dev-runtime-provisioner`. Later applies assume that role.

```sh
cd infra/terraform
terraform init
terraform apply \
  -target=module.bootstrap
terraform apply
```

Package the sign-in Lambda before apply:

```sh
infra/scripts/package_signin_lambda.sh
```

## Pipeline apply

See `pipeline/README.md`. The pipeline root does not create VPC, ECS, ECR, or application data resources.

## Destroy

Application, log-archive, and pipeline artifact buckets set `force_destroy = true`, so `terraform destroy` deletes remaining objects and object versions with the bucket. Destroy the pipeline root before the runtime root, and keep `module.bootstrap` until the rest of that root is gone:

```sh
cd infra/terraform/pipeline
terraform destroy -exclude=module.bootstrap
terraform destroy -target=module.bootstrap

cd infra/terraform
terraform destroy -exclude=module.bootstrap
terraform destroy -target=module.bootstrap
```
