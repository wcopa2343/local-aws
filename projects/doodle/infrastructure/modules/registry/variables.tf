variable "env_label" {
  type = string
}

variable "force_delete" {
  description = "Delete the repo even if it has images (emulator only)"
  type        = bool
}

variable "common_tags" {
  type = map(string)
}
