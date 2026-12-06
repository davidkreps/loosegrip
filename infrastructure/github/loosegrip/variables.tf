variable "owner" {
  description = "GitHub account that owns the repository."
  type        = string
  default     = "davidkreps"
}

variable "repository" {
  description = "Repository name."
  type        = string
  default     = "loosegrip"
}

variable "required_check" {
  description = "Name of the CI gate job that must pass before merging (see .github/workflows/ci.yml)."
  type        = string
  default     = "ci"
}

variable "enable_secret_scanning" {
  description = "Manage secret scanning and push protection. Must be false on the first apply, while the repository is still private, and true afterwards."
  type        = bool
  default     = true
}
