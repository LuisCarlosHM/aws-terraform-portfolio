variable "bucket_name" { type = string }
variable "lifecycle_rules" {
  type = list(object({
    id              = string
    transition_days = number
    storage_class   = string
  }))
  default = []
}
variable "tags" {
  type    = map(string)
  default = {}
}
