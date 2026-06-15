output "user_pool_id" {
  value = aws_cognito_user_pool.this.id
}

output "user_pool_client_id" {
  value = aws_cognito_user_pool_client.this.id
}

output "user_pool_client_domain" {
  value = aws_cognito_user_pool_domain.this.domain
}

output "admin_group_name" {
  value = aws_cognito_user_group.groups["admins"].name
}

output "users_group_name" {
  value = aws_cognito_user_group.groups["agents"].name
}

output "post_confirmation_lambda_arn" {
  value = aws_lambda_function.post_confirmation.arn
}
