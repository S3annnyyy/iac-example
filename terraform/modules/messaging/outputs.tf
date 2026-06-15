output "sqs_queue_arn" {
  value       = aws_sqs_queue.main.arn
  description = "SQS queue ARN."
}

output "sqs_queue_url" {
  value       = aws_sqs_queue.main.id
  description = "SQS queue URL."
}

output "sqs_queue_name" {
  value       = aws_sqs_queue.main.name
  description = "SQS queue name."
}

output "sqs_dlq_name" {
  value       = aws_sqs_queue.dlq.name
  description = "SQS dead-letter queue name."
}
