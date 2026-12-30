# Delivery Pipeline

This directory is an independent Terraform root for the CI/CD control plane. Its state must not be shared with the runtime Terraform root in `..`.

It creates a GitHub CodeConnections connection, KMS-encrypted CodePipeline artifact storage, CodeBuild, and an ECS deployment pipeline. Runtime resources are referenced by names through input variables; this root does not create or import VPC, ECS, ECR, security-group, or application data resources.

The first apply has two phases. The existing authentication profile only bootstraps the least-privilege `pipeline-provisioner` role. All CodePipeline resources are then created through that role.

```sh
cd infra/terraform/pipeline
terraform init
terraform apply \
	-target=aws_iam_role.pipeline_provisioner \
	-target=aws_iam_role_policy.pipeline_provisioner \
	-target=aws_iam_role_policy.auth_assume_pipeline_provisioner
terraform apply
```

After the full apply, open the CodeConnections resource in the AWS Console and complete the GitHub authorization while its status is `PENDING`.