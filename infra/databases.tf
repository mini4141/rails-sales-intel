# DocumentDB (MongoDB compatible) and ElastiCache Redis: single small nodes, private to the VPC.
resource "aws_security_group" "data" {
  name        = "${var.project}-data"
  description = "DocumentDB and Redis, reachable from inside the VPC only"
  vpc_id      = aws_vpc.main.id
  ingress {
    description = "DocumentDB from the VPC"
    from_port   = 27017
    to_port     = 27017
    protocol    = "tcp"
    cidr_blocks = [aws_vpc.main.cidr_block]
  }
  ingress {
    description = "Redis from the VPC"
    from_port   = 6379
    to_port     = 6379
    protocol    = "tcp"
    cidr_blocks = [aws_vpc.main.cidr_block]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "random_password" "docdb" {
  count   = var.enable_documentdb ? 1 : 0
  length  = 24
  special = false
}

resource "aws_docdb_subnet_group" "main" {
  count      = var.enable_documentdb ? 1 : 0
  name       = var.project
  subnet_ids = aws_subnet.public[*].id
}

resource "aws_docdb_cluster" "main" {
  count                   = var.enable_documentdb ? 1 : 0
  cluster_identifier      = var.project
  engine                  = "docdb"
  engine_version          = "5.0.0"
  master_username         = "salesintel"
  master_password         = random_password.docdb[0].result
  db_subnet_group_name    = aws_docdb_subnet_group.main[0].name
  vpc_security_group_ids  = [aws_security_group.data.id]
  backup_retention_period = 1
  skip_final_snapshot     = true
  deletion_protection     = false
  apply_immediately       = true
}

resource "aws_docdb_cluster_instance" "main" {
  count              = var.enable_documentdb ? 1 : 0
  identifier         = "${var.project}-1"
  cluster_identifier = aws_docdb_cluster.main[0].id
  instance_class     = var.docdb_instance_class
  apply_immediately  = true
}

resource "aws_elasticache_subnet_group" "main" {
  name       = var.project
  subnet_ids = aws_subnet.public[*].id
}

resource "aws_elasticache_cluster" "redis" {
  cluster_id           = var.project
  engine               = "redis"
  engine_version       = "7.1"
  node_type            = var.redis_node_type
  num_cache_nodes      = 1
  parameter_group_name = "default.redis7"
  port                 = 6379
  subnet_group_name    = aws_elasticache_subnet_group.main.name
  security_group_ids   = [aws_security_group.data.id]
  apply_immediately    = true
}
