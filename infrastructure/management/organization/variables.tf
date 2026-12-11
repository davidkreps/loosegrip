variable "ou_name" {
  description = "Name of the OU that houses all loosegrip accounts."
  type        = string
  default     = "loosegrip"
}

variable "account_email_local_part" {
  description = "Local part of the address that account root emails are aliased from, for example \"name\". Accounts get <local>+<account-name>@<domain>. Kept out of the repository: set it in an untracked *.auto.tfvars file."
  type        = string
}

variable "account_email_domain" {
  description = "Domain of the address that account root emails are aliased from. Set in an untracked *.auto.tfvars file."
  type        = string
}

variable "allowed_regions" {
  description = "Regions member accounts may use. Everything else is denied by SCP (global services are exempt)."
  type        = list(string)
  default     = ["us-east-1"]
}

variable "budget_limit_usd" {
  description = "Monthly organization budget in USD. A ceiling to stay under, not a target."
  type        = number
  default     = 10
}
