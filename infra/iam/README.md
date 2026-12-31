# Team IAM

Terraform is the canonical source for all IAM permissions. Runtime role trusts,
managed policies, inline policies, attachments, and the GitHub EICE scope are
defined in `../terraform/modules/app_iam/`. Do not attach or edit policies through
the AWS console.

| Course role | Member (proposal) | AWS access needed |
| --- | --- | --- |
| Infrastructure & Deployment | Mike Xiao | EC2, ALB, EICE, CloudWatch billing, sign-in Lambda CLI deploy |
| Authentication & Security | Farhan Hridoy | Secrets Manager, SNS, IAM policy review (attach the deployer policy to `mike`) |
| Data & ML Pipeline | Tahreem Tahir | S3, DynamoDB, SQS |
| LLM & reference analysis | Arya Dhuri | Secrets Manager (OpenAI), S3 reports |
| Frontend & Monitoring | Ei Thae | CloudWatch dashboards and alarms |

IAM user `mike` has the Terraform-managed `signin-lambda-deployer` inline policy. The Lambda uses the execution role `retaillen-signin-lambda`, not `AWS_PROFILE=mike`. Deploy with the AWS CLI or console — no CloudFormation, no API Gateway.

Both `retaillen-signin-lambda` and the backend EC2 role need `secretsmanager:GetSecretValue` on `retaillen/jwt`. Production processes set only `JWT_SECRET_NAME=retaillen/jwt`; the secret value must not be stored in Lambda or EC2 environment variables. Backend also reads `retaillen/SMTP_USER` and `retaillen/SMTP_PASSWORD` when `APP_ENV=aws`, SMTP is enabled, and those `.env` values are empty.

Frontend EC2 reads `AUTH_API_URL`, `REDIS_URL`, `REDIS_PASSWORD`, and `SESSION_COOKIE_PASSWORD` from Secrets Manager as `retaillen/<ENV_VAR>` when `APP_ENV=aws` and those `.env` values are empty. Locally put real values in `.env` instead.

The sign-in Lambda also needs `retaillen-otps` plus `sns:Publish` so a 2FA login can send the SMS. Set `SNS_SMS_ENABLED=true` on Lambda and backend EC2 when using real SNS.

EC2 instance roles:

| Role | Terraform policy | Why |
| --- | --- | --- |
| `retail-ec2role` | `module.app_iam.aws_iam_policy.backend_runtime` | FastAPI + clustering worker: DynamoDB, S3, SQS, SNS, Secrets Manager. |
| `retail-frontend-runtime-role` | `module.app_iam.aws_iam_policy.frontend_runtime` | Streamlit: Secrets Manager values and CloudWatch logs only. |
| `retaillen-signin-lambda` | `module.app_iam.aws_iam_role_policy.signin_lambda_execution` | Sign-in Lambda logs, DynamoDB, SNS SMS, and JWT secret access. |

Do not give frontend DynamoDB/S3/SQS. Do not put `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, or `AWS_PROFILE` on frontend EC2. Omit `AWS_PROFILE` on backend instances (do not set it to an empty string) so boto3 uses the instance role. Containers need IMDSv2 hop limit ≥ 2 to reach the instance role.

GitHub Actions deploy user `github-eice` is managed by `module.app_iam.aws_iam_user_policy.github_eice`. Its EICE endpoint and allowed instance IDs are Terraform variables, so deployment access remains restricted to known targets. `aws ec2-instance-connect ssh` calls `ec2:DescribeInstances`, `ec2:DescribeInstanceConnectEndpoints`, `SendSSHPublicKey`, and `OpenTunnel`.

Do not issue long-lived access keys into the repo. Backend EC2 uses an instance profile. Do not use SSM for access or parameters.
