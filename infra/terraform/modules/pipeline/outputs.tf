output "codeconnections_connection_arn" {
  value = aws_codestarconnections_connection.github.arn
}

output "codepipeline_name" {
  value = aws_codepipeline.application.name
}
