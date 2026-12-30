data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  fargate_name = "${local.project_name}-${local.environment}"
  az_names     = slice(data.aws_availability_zones.available.names, 0, 2)
}

variable "vpc_cidr" {
  type    = string
  default = "10.40.0.0/16"
}

variable "alb_certificate_arn" {
  description = "ACM or IAM server certificate ARN for the public ALB listener"
  type        = string
}

variable "cloudfront_acm_certificate_arn" {
  description = "ACM certificate ARN in us-east-1 for the CloudFront viewer"
  type        = string
}

variable "container_image_tag" {
  description = "Immutable ECR image tag deployed to all ECS services"
  type        = string
  default     = "latest"
}

resource "aws_vpc" "fargate" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = merge(local.common_tags, { Name = "${local.fargate_name}-vpc" })
}

resource "aws_internet_gateway" "fargate" {
  vpc_id = aws_vpc.fargate.id
  tags   = merge(local.common_tags, { Name = "${local.fargate_name}-igw" })
}

resource "aws_subnet" "public" {
  for_each = toset(local.az_names)

  vpc_id                  = aws_vpc.fargate.id
  availability_zone       = each.value
  cidr_block              = cidrsubnet(var.vpc_cidr, 8, index(local.az_names, each.value))
  map_public_ip_on_launch = true

  tags = merge(local.common_tags, { Name = "${local.fargate_name}-public-${each.value}" })
}

resource "aws_subnet" "private" {
  for_each = toset(local.az_names)

  vpc_id            = aws_vpc.fargate.id
  availability_zone = each.value
  cidr_block        = cidrsubnet(var.vpc_cidr, 8, 10 + index(local.az_names, each.value))

  tags = merge(local.common_tags, { Name = "${local.fargate_name}-private-${each.value}" })
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.fargate.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.fargate.id
  }
}

resource "aws_route_table_association" "public" {
  for_each = aws_subnet.public

  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

resource "aws_eip" "nat" {
  domain = "vpc"
}

resource "aws_nat_gateway" "fargate" {
  allocation_id = aws_eip.nat.id
  subnet_id     = values(aws_subnet.public)[0].id

  depends_on = [aws_internet_gateway.fargate]
}

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.fargate.id
  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.fargate.id
  }
}

resource "aws_route_table_association" "private" {
  for_each = aws_subnet.private

  subnet_id      = each.value.id
  route_table_id = aws_route_table.private.id
}

resource "aws_security_group" "alb" {
  name        = "${local.fargate_name}-alb"
  description = "HTTPS access to the Fargate frontend ALB"
  vpc_id      = aws_vpc.fargate.id

  ingress {
    protocol        = "tcp"
    from_port       = 443
    to_port         = 443
    prefix_list_ids = [data.aws_ec2_managed_prefix_list.cloudfront_origin.id]
  }
  egress {
    protocol    = "-1"
    from_port   = 0
    to_port     = 0
    cidr_blocks = ["0.0.0.0/0"]
  }
}

data "aws_ec2_managed_prefix_list" "cloudfront_origin" {
  name = "com.amazonaws.global.cloudfront.origin-facing"
}

resource "aws_security_group" "frontend" {
  name   = "${local.fargate_name}-frontend"
  vpc_id = aws_vpc.fargate.id
  ingress {
    protocol        = "tcp"
    from_port       = 8501
    to_port         = 8501
    security_groups = [aws_security_group.alb.id]
  }
  egress {
    protocol    = "-1"
    from_port   = 0
    to_port     = 0
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "backend" {
  name   = "${local.fargate_name}-backend"
  vpc_id = aws_vpc.fargate.id
  ingress {
    protocol        = "tcp"
    from_port       = 8000
    to_port         = 8000
    security_groups = [aws_security_group.frontend.id]
  }
  egress {
    protocol    = "-1"
    from_port   = 0
    to_port     = 0
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "cache" {
  name   = "${local.fargate_name}-cache"
  vpc_id = aws_vpc.fargate.id
  ingress {
    protocol        = "tcp"
    from_port       = 6379
    to_port         = 6379
    security_groups = [aws_security_group.frontend.id]
  }
}

resource "aws_elasticache_subnet_group" "redis" {
  name       = "${local.fargate_name}-cache"
  subnet_ids = values(aws_subnet.private)[*].id
}

resource "aws_elasticache_replication_group" "redis" {
  replication_group_id       = "${local.fargate_name}-redis"
  description                = "Shared Streamlit sessions"
  engine                     = "redis"
  engine_version             = "7.1"
  node_type                  = "cache.t4g.micro"
  port                       = 6379
  num_cache_clusters         = 2
  automatic_failover_enabled = true
  multi_az_enabled           = true
  at_rest_encryption_enabled = true
  transit_encryption_enabled = true
  subnet_group_name          = aws_elasticache_subnet_group.redis.name
  security_group_ids         = [aws_security_group.cache.id]
}

resource "aws_service_discovery_private_dns_namespace" "fargate" {
  name = "${local.fargate_name}.local"
  vpc  = aws_vpc.fargate.id
}

resource "aws_service_discovery_service" "backend" {
  name = "backend"
  dns_config {
    namespace_id = aws_service_discovery_private_dns_namespace.fargate.id
    dns_records {
      ttl  = 10
      type = "A"
    }
    routing_policy = "MULTIVALUE"
  }
}

resource "aws_ecr_repository" "backend" {
  name                 = "${local.fargate_name}-backend"
  image_tag_mutability = "IMMUTABLE"
}

resource "aws_ecr_repository" "frontend" {
  name                 = "${local.fargate_name}-frontend"
  image_tag_mutability = "IMMUTABLE"
}

resource "aws_cloudwatch_log_group" "ecs" {
  for_each          = toset(["backend", "worker", "frontend"])
  name              = "/retaillen/ecs/${each.value}"
  retention_in_days = 30
}

resource "aws_ecs_cluster" "fargate" {
  name = "${local.fargate_name}-cluster"
}

resource "aws_iam_role" "ecs_execution" {
  name = "${local.fargate_name}-ecs-execution"
  assume_role_policy = jsonencode({
    Version   = "2012-10-17"
    Statement = [{ Effect = "Allow", Action = "sts:AssumeRole", Principal = { Service = "ecs-tasks.amazonaws.com" } }]
  })
}

resource "aws_iam_role_policy_attachment" "ecs_execution" {
  role       = aws_iam_role.ecs_execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

resource "aws_iam_role" "ecs_frontend_task" {
  name               = "${local.fargate_name}-frontend-task"
  assume_role_policy = aws_iam_role.ecs_execution.assume_role_policy
}

resource "aws_iam_role_policy_attachment" "ecs_frontend_task" {
  role       = aws_iam_role.ecs_frontend_task.name
  policy_arn = aws_iam_policy.frontend_runtime.arn
}

resource "aws_iam_role" "ecs_backend_task" {
  name               = "${local.fargate_name}-backend-task"
  assume_role_policy = aws_iam_role.ecs_execution.assume_role_policy
}

resource "aws_iam_role_policy_attachment" "ecs_backend_task" {
  role       = aws_iam_role.ecs_backend_task.name
  policy_arn = aws_iam_policy.backend_runtime.arn
}

resource "aws_lb" "frontend" {
  name               = "${local.fargate_name}-frontend"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = values(aws_subnet.public)[*].id
}

resource "aws_lb_target_group" "frontend" {
  name        = "${local.fargate_name}-frontend"
  port        = 8501
  protocol    = "HTTP"
  target_type = "ip"
  vpc_id      = aws_vpc.fargate.id
  health_check {
    path = "/_stcore/health"
  }
}

resource "aws_lb_listener" "frontend" {
  load_balancer_arn = aws_lb.frontend.arn
  port              = 443
  protocol          = "HTTPS"
  certificate_arn   = var.alb_certificate_arn
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.frontend.arn
  }
}

resource "aws_cloudfront_distribution" "frontend" {
  enabled             = true
  is_ipv6_enabled     = true
  comment             = "${local.fargate_name} frontend"
  default_root_object = ""

  origin {
    domain_name = aws_lb.frontend.dns_name
    origin_id   = "frontend-alb"

    custom_origin_config {
      http_port              = 80
      https_port             = 443
      origin_protocol_policy = "https-only"
      origin_ssl_protocols   = ["TLSv1.2"]
    }
  }

  default_cache_behavior {
    target_origin_id       = "frontend-alb"
    viewer_protocol_policy = "redirect-to-https"
    allowed_methods        = ["DELETE", "GET", "HEAD", "OPTIONS", "PATCH", "POST", "PUT"]
    cached_methods         = ["GET", "HEAD"]
    compress               = true
    min_ttl                = 0
    default_ttl            = 0
    max_ttl                = 0

    forwarded_values {
      query_string = true
      cookies {
        forward = "all"
      }
    }
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    acm_certificate_arn      = var.cloudfront_acm_certificate_arn
    ssl_support_method       = "sni-only"
    minimum_protocol_version = "TLSv1.2_2021"
  }
}

resource "aws_ecs_task_definition" "frontend" {
  family                   = "${local.fargate_name}-frontend"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = 512
  memory                   = 1024
  execution_role_arn       = aws_iam_role.ecs_execution.arn
  task_role_arn            = aws_iam_role.ecs_frontend_task.arn
  container_definitions = jsonencode([{
    name         = "frontend"
    image        = "${aws_ecr_repository.frontend.repository_url}:${var.container_image_tag}"
    essential    = true
    portMappings = [{ containerPort = 8501 }]
    environment = [
      { name = "APP_ENV", value = "aws" },
      { name = "AWS_REGION", value = local.iam_resource_region },
      { name = "BACKEND_URL", value = "http://backend.${aws_service_discovery_private_dns_namespace.fargate.name}:8000" },
      { name = "REDIS_URL", value = "rediss://${aws_elasticache_replication_group.redis.primary_endpoint_address}:6379" },
    ]
    logConfiguration = {
      logDriver = "awslogs"
      options = {
        awslogs-group         = aws_cloudwatch_log_group.ecs["frontend"].name
        awslogs-region        = local.iam_resource_region
        awslogs-stream-prefix = "ecs"
      }
    }
  }])
}

resource "aws_ecs_task_definition" "backend" {
  family                   = "${local.fargate_name}-backend"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = 1024
  memory                   = 2048
  execution_role_arn       = aws_iam_role.ecs_execution.arn
  task_role_arn            = aws_iam_role.ecs_backend_task.arn
  container_definitions = jsonencode([{
    name         = "backend"
    image        = "${aws_ecr_repository.backend.repository_url}:${var.container_image_tag}"
    essential    = true
    portMappings = [{ containerPort = 8000 }]
    environment = [
      { name = "APP_ENV", value = "aws" },
      { name = "AWS_REGION", value = local.iam_resource_region },
      { name = "S3_BUCKET", value = aws_s3_bucket.terraform_s3_bucket.bucket },
      { name = "SQS_ANALYSIS_QUEUE_URL", value = aws_sqs_queue.analysis.url },
      { name = "SNS_ANALYSIS_COMPLETE_TOPIC_ARN", value = aws_sns_topic.analysis_complete.arn },
      { name = "DDB_USERS_TABLE", value = aws_dynamodb_table.users.name },
      { name = "DDB_LOGIN_HISTORY_TABLE", value = aws_dynamodb_table.login_history.name },
      { name = "DDB_PASSWORD_RESET_TABLE", value = aws_dynamodb_table.password_reset.name },
      { name = "DDB_OTPS_TABLE", value = aws_dynamodb_table.otps.name },
      { name = "DDB_ANALYSES_TABLE", value = aws_dynamodb_table.analyses.name },
    ]
    logConfiguration = {
      logDriver = "awslogs"
      options = {
        awslogs-group         = aws_cloudwatch_log_group.ecs["backend"].name
        awslogs-region        = local.iam_resource_region
        awslogs-stream-prefix = "ecs"
      }
    }
  }])
}

resource "aws_ecs_task_definition" "worker" {
  family                   = "${local.fargate_name}-worker"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = 1024
  memory                   = 2048
  execution_role_arn       = aws_iam_role.ecs_execution.arn
  task_role_arn            = aws_iam_role.ecs_backend_task.arn
  container_definitions = jsonencode([{
    name      = "worker"
    image     = "${aws_ecr_repository.backend.repository_url}:${var.container_image_tag}"
    essential = true
    command   = ["python", "-m", "workers.clustering"]
    environment = [
      { name = "APP_ENV", value = "aws" },
      { name = "AWS_REGION", value = local.iam_resource_region },
      { name = "S3_BUCKET", value = aws_s3_bucket.terraform_s3_bucket.bucket },
      { name = "SQS_ANALYSIS_QUEUE_URL", value = aws_sqs_queue.analysis.url },
      { name = "SNS_ANALYSIS_COMPLETE_TOPIC_ARN", value = aws_sns_topic.analysis_complete.arn },
      { name = "DDB_ANALYSES_TABLE", value = aws_dynamodb_table.analyses.name },
    ]
    logConfiguration = {
      logDriver = "awslogs"
      options = {
        awslogs-group         = aws_cloudwatch_log_group.ecs["worker"].name
        awslogs-region        = local.iam_resource_region
        awslogs-stream-prefix = "ecs"
      }
    }
  }])
}

resource "aws_ecs_service" "frontend" {
  name            = "frontend"
  cluster         = aws_ecs_cluster.fargate.id
  task_definition = aws_ecs_task_definition.frontend.arn
  desired_count   = 2
  launch_type     = "FARGATE"
  network_configuration {
    subnets          = values(aws_subnet.private)[*].id
    security_groups  = [aws_security_group.frontend.id]
    assign_public_ip = false
  }
  load_balancer {
    target_group_arn = aws_lb_target_group.frontend.arn
    container_name   = "frontend"
    container_port   = 8501
  }
}

resource "aws_ecs_service" "backend" {
  name            = "backend"
  cluster         = aws_ecs_cluster.fargate.id
  task_definition = aws_ecs_task_definition.backend.arn
  desired_count   = 2
  launch_type     = "FARGATE"
  network_configuration {
    subnets          = values(aws_subnet.private)[*].id
    security_groups  = [aws_security_group.backend.id]
    assign_public_ip = false
  }
  service_registries {
    registry_arn = aws_service_discovery_service.backend.arn
  }
}

resource "aws_ecs_service" "worker" {
  name            = "worker"
  cluster         = aws_ecs_cluster.fargate.id
  task_definition = aws_ecs_task_definition.worker.arn
  desired_count   = 1
  launch_type     = "FARGATE"
  network_configuration {
    subnets          = values(aws_subnet.private)[*].id
    security_groups  = [aws_security_group.backend.id]
    assign_public_ip = false
  }
}

output "frontend_alb_dns_name" {
  value = aws_lb.frontend.dns_name
}

output "frontend_cloudfront_domain_name" {
  value = aws_cloudfront_distribution.frontend.domain_name
}

output "redis_endpoint" {
  value = aws_elasticache_replication_group.redis.primary_endpoint_address
}
