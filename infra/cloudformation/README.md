# CloudFormation (legacy EC2 reference)

`stack.yaml` describes the retired EC2/EICE layout. The active infrastructure definition is Terraform under `../terraform/`, which deploys ECS Fargate and ElastiCache instead of EC2 and a Compose Redis container.

**Do not deploy this stack into account `817817875692`.** Those resources already exist; they were created with the AWS CLI. Applying the template would try to create a second VPC, ALB, bucket, tables, and instances.

Do not deploy this template. The `deploy_ec2_*.sh` and EICE workflow are legacy and must not be used for the Fargate target.

Secrets Manager names (`retaillen/jwt`, `retaillen/openai`, Redis, SMTP, frontend session secrets) are **not** created here. IAM only grants `GetSecretValue` on those names. The ALB certificate is an IAM server certificate (ACM is out of scope); pass its ARN if you ever launched a copy in an empty account.

Validate locally if you want:

```bash
aws cloudformation validate-template \
  --template-body file://infra/cloudformation/stack.yaml
```
