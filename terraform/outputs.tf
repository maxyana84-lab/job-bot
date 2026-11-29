output "instance_id" {
  description = "GitHub variable BOT_INSTANCE_ID."
  value       = aws_instance.bot.id
}

output "github_deploy_role_arn" {
  description = "GitHub variable AWS_ROLE_ARN."
  value       = aws_iam_role.github_deploy.arn
}

output "logs_command" {
  description = "Recent bot logs, without SSH."
  value       = "aws ssm send-command --region ${var.aws_region} --instance-ids ${aws_instance.bot.id} --document-name AWS-RunShellScript --parameters commands='docker logs --tail 50 job-bot'"
}
