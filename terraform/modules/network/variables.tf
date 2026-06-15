variable "name_prefix" {
  type        = string
  description = "Name prefix for resources."
}

variable "tags" {
  type        = map(string)
  description = "Tags to apply to resources."
  default     = {}
}

variable "vpc_cidr" {
  type        = string
  description = "CIDR block for the VPC."
}

variable "azs" {
  type        = list(string)
  description = "Availability zones."
}

variable "public_subnet_cidrs" {
  type        = list(string)
  description = "CIDR blocks for public subnets."
}

variable "private_subnet_cidrs" {
  type        = list(string)
  description = "CIDR blocks for private subnets."
}

variable "db_subnet_cidrs" {
  type        = list(string)
  description = "CIDR blocks for database subnets."
}

variable "enable_nat_gateway" {
  type        = bool
  description = "Whether to deploy NAT gateways."
  default     = true
}

variable "single_nat_gateway" {
  type        = bool
  description = "Use a single NAT gateway if true."
  default     = false
}

variable "flow_logs_retention_in_days" {
  type        = number
  description = "Retention days for VPC flow logs."
  default     = 90
}

variable "interface_endpoints" {
  type        = list(string)
  description = "Interface endpoint services (short names)."
  default     = []
}

variable "gateway_endpoints" {
  type        = list(string)
  description = "Gateway endpoint services (short names)."
  default     = []
}

variable "manage_network_acls" {
  type        = bool
  description = "Whether to manage custom network ACLs."
  default     = true
}

variable "enable_flow_logs" {
  type        = bool
  description = "Enable VPC flow logs."
  default     = true
}

variable "enable_vpc_endpoints" {
  type        = bool
  description = "Enable VPC endpoints."
  default     = true
}
