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
