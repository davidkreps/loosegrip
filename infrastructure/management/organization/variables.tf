variable "allowed_account_ids" {
  description = "The management account ID, as a one-element list. Set it in the untracked organization.auto.tfvars; never commit it."
  type        = list(string)

  validation {
    condition     = length(var.allowed_account_ids) > 0 && alltrue([for id in var.allowed_account_ids : can(regex("^[0-9]{12}$", id))])
    error_message = "Give at least one 12-digit AWS account ID."
  }
}

variable "organization_id" {
  description = "ID of the existing organization, used once to import it. Kept out of the repository: set it in an untracked *.auto.tfvars file."
  type        = string
}

variable "anomaly_monitor_arn" {
  description = "ARN of the default Cost Anomaly Detection monitor, used once to import it. Contains the account ID: set it in an untracked *.auto.tfvars file."
  type        = string
}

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
