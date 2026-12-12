output "cluster_name" { value = aws_eks_cluster.main.name }
output "region" { value = var.region }
output "ecr_registry" { value = split("/", aws_ecr_repository.images["api"].repository_url)[0] }
output "ecr_prefix" { value = "${split("/", aws_ecr_repository.images["api"].repository_url)[0]}/${var.project}" }
output "import_bucket" { value = aws_s3_bucket.imports.bucket }
output "app_role_arn" { value = aws_iam_role.app.arn }
output "docdb_endpoint" { value = var.enable_documentdb ? aws_docdb_cluster.main[0].endpoint : "" }
output "docdb_password" {
  value     = var.enable_documentdb ? random_password.docdb[0].result : ""
  sensitive = true
}
output "redis_endpoint" { value = aws_elasticache_cluster.redis.cache_nodes[0].address }
