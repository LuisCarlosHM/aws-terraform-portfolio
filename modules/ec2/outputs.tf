output "launch_template_id" {
  value = aws_launch_template.this.id
}

output "security_group_id" {
  value = aws_security_group.this.id
}

output "iam_role_arn" {
  value = aws_iam_role.this.arn
}
