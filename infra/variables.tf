variable "project" {
  type    = string
  default = "rails-sales-intel"
}
variable "owner" {
  type    = string
  default = "alvieirvansyah"
}
variable "region" {
  type    = string
  default = "ap-southeast-2"
}
variable "aws_profile" {
  type    = string
  default = "deployer"
}
variable "cluster_version" {
  type    = string
  default = "1.35"
}
variable "node_instance_type" {
  description = "Smallest Free Tier eligible type with room for Elasticsearch and the observability stack"
  type        = string
  default     = "m7i-flex.large"
}
variable "enable_documentdb" {
  description = "DocumentDB is denied by this account's organization SCP (rds:CreateDBCluster); MongoDB runs in EKS instead. Set true where it is allowed."
  type        = bool
  default     = false
}
variable "docdb_instance_class" {
  type    = string
  default = "db.t3.medium"
}
variable "redis_node_type" {
  type    = string
  default = "cache.t4g.micro"
}
variable "images" {
  description = "ECR repositories, one per image"
  type        = list(string)
  default     = ["api", "scoring", "web"]
}
