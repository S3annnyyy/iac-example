# ------------------------------------------------------------------------------------------------------- #
# References:                                                                                             #
# 1. https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cognito_user_pool        #                                                                                          #
# 2. https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cognito_user_pool_client #
# ------------------------------------------------------------------------------------------------------- #
resource "aws_cognito_user_pool" "this" {
  name                     = var.user_pool_name
  alias_attributes         = var.sign_in_with_email_enabled ? ["email"] : null
  auto_verified_attributes = var.sign_in_with_email_enabled ? ["email"] : []
  mfa_configuration        = var.mfa_enabled ? "ON" : "OFF"

  password_policy {
    minimum_length                   = 8
    require_uppercase                = true
    require_lowercase                = true
    require_numbers                  = true
    require_symbols                  = true
    temporary_password_validity_days = 7
  }

  admin_create_user_config {
    allow_admin_create_user_only = true
  }

  lambda_config {
    post_confirmation = aws_lambda_function.post_confirmation.arn
  }

  # * Uncomment this code block if domain created for email mfa verification with SES
  #   email_configuration {
  #     email_sending_account  = "COGNITO_DEFAULT"
  #     reply_to_email_address = var.reply_to_email
  #   }
  #   email_mfa_configuration {
  #     subject = "(Scrooge Global Bank) Account verification code"
  #     message = "Your one-time code is: {####}. It will expire in 5 minutes."
  #   }

  software_token_mfa_configuration {
    enabled = true
  }

  account_recovery_setting {
    recovery_mechanism {
      name     = "verified_email"
      priority = 1
    }
  }

  tags = var.tags
}

resource "aws_cognito_user_pool_client" "this" {
  name                                 = "${var.user_pool_name}-client"
  user_pool_id                         = aws_cognito_user_pool.this.id
  generate_secret                      = false
  allowed_oauth_flows_user_pool_client = true

  allowed_oauth_flows = [
    "code" # AUTHORIZATION_CODE_GRANT
  ]

  allowed_oauth_scopes = [
    "email",
    "openid",
    "profile"
  ]

  callback_urls = var.callback_urls
  logout_urls   = var.logout_urls

  explicit_auth_flows = [
    "ALLOW_USER_PASSWORD_AUTH",
    "ALLOW_REFRESH_TOKEN_AUTH",
    "ALLOW_USER_SRP_AUTH"
  ]
  supported_identity_providers  = ["COGNITO"]
  prevent_user_existence_errors = "ENABLED"
}

resource "aws_cognito_user_pool_domain" "this" {
  domain       = var.user_pool_domain
  user_pool_id = aws_cognito_user_pool.this.id
}

resource "aws_cognito_user_group" "groups" {
  for_each = var.cognito_groups

  name         = each.value.name
  user_pool_id = aws_cognito_user_pool.this.id
  description  = each.value.description
  precedence   = each.value.precedence
}

data "archive_file" "lambda_zip" {
  type        = "zip"
  source_file = "${path.module}/lambda/main.py"
  output_path = "${path.module}/lambda/main.zip"
}

resource "aws_lambda_function" "post_confirmation" {
  filename         = data.archive_file.lambda_zip.output_path
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256
  function_name    = "${var.user_pool_name}-post-confirmation"
  handler          = "main.lambda_handler"
  runtime          = "python3.11"
  role             = aws_iam_role.lambda_exec.arn

  environment {
    variables = {
      ADMIN_GROUP        = var.cognito_groups["admins"].name
      USERS_GROUP        = var.cognito_groups["agents"].name
      ADMIN_EMAIL_DOMAIN = var.admin_email_domain
    }
  }
}

# Role ARN is provided by the parent module (no role creation in this module).
resource "aws_iam_role" "lambda_exec" {
  name = "${var.user_pool_name}-lambda-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "lambda_basic" {
  role       = aws_iam_role.lambda_exec.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

# Lambda is only invoked by this user pool (Cognito trigger); effective scope is this pool.
resource "aws_iam_role_policy" "lambda_cognito" {
  name = "${var.user_pool_name}-lambda-cognito-policy"
  role = aws_iam_role.lambda_exec.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "cognito-idp:AdminAddUserToGroup"
        ]
        Effect   = "Allow"
        Resource = "*"
      }
    ]
  })
}

resource "aws_lambda_permission" "cognito_invoke" {
  statement_id  = "AllowCognitoInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.post_confirmation.function_name
  principal     = "cognito-idp.amazonaws.com"
  source_arn    = aws_cognito_user_pool.this.arn
}
