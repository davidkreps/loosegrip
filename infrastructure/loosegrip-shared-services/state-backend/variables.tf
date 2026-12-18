variable "region" {
  description = "AWS region for the state bucket."
  type        = string
  default     = "us-east-1"
}

variable "allowed_account_ids" {
  description = "The loosegrip-shared-services account ID, as a one-element list. Set it in the git-ignored state-backend.auto.tfvars; never commit it."
  type        = list(string)

  validation {
    condition     = length(var.allowed_account_ids) > 0 && alltrue([for id in var.allowed_account_ids : can(regex("^[0-9]{12}$", id))])
    error_message = "Give at least one 12-digit AWS account ID."
  }
}
