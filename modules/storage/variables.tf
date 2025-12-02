# ------------------------------------------------------------------------------
# Storage Module - Variables
# ------------------------------------------------------------------------------

variable "name_prefix" {
  description = "Prefix for resource names"
  type        = string
}

variable "run_id" {
  description = "Unique run identifier"
  type        = string
}

variable "retention_days" {
  description = "Days to retain artifacts before expiration"
  type        = number
  default     = 30
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}
