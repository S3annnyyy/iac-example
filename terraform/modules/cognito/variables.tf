variable "user_pool_name" {
  type        = string
  description = "Name of the Cognito User Pool"
}

variable "user_pool_domain" {
  type        = string
  description = "Domain name for Cognitoo User Pool Client"
}

variable "cognito_groups" {
  description = "Cognito user groups to create"
  type = map(object({
    name        = string
    description = string
    precedence  = number
  }))
}

variable "sign_in_with_email_enabled" {
  description = "Configure Cognito to use email as username and auto-verify it"
  type        = bool
}

variable "mfa_enabled" {
  type = bool
}

variable "admin_email_domain" {
  type        = string
  default     = ""
  description = "If set, users whose email ends with this domain (e.g. @yourdomain.com) are added to Admins group; otherwise Agents"
}

variable "tags" {
  type    = map(string)
  default = {}
}

variable "callback_urls" {
  type    = list(string)
  default = ["http://localhost:3000/callback"]
}

variable "logout_urls" {
  type    = list(string)
  default = ["http://localhost:3000/logout"]
}
