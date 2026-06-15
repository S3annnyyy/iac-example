output "function_arn" {
  description = "ARN of the DB writer Lambda function."
  value       = aws_lambda_function.db_writer.arn
}

output "function_name" {
  description = "Name of the DB writer Lambda function."
  value       = aws_lambda_function.db_writer.function_name
}
