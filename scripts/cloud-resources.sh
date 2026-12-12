#!/usr/bin/env bash
# Phase 2: list the deployed cloud resources (Terraform state and describe calls) into proof/phase2-cloud/resources.txt.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
source scripts/cloud-lib.sh
P=proof/phase2-cloud
mkdir -p "$P"
{
  echo "# $(date -u +%FT%TZ) resources created by Terraform (infra/), region $AWS_REGION"
  terraform -chdir=infra state list
  echo; echo "# EKS cluster and node group"
  aws eks describe-cluster --name "$CLUSTER_NAME" --query 'cluster.{name:name,version:version,status:status}' --output table
  aws eks describe-nodegroup --cluster-name "$CLUSTER_NAME" --nodegroup-name default --query 'nodegroup.{status:status,instanceTypes:instanceTypes,size:scalingConfig.desiredSize}' --output table
  echo; echo "# DocumentDB (MongoDB compatible): the account's organization SCP denies rds:CreateDBCluster, so"
  echo "# infra/databases.tf has enable_documentdb=false and MongoDB 7.0 runs as a pod on EKS (same driver, same code)."
  [ -n "${DOCDB_ENDPOINT:-}" ] && aws docdb describe-db-clusters --db-cluster-identifier "$PROJECT" --query 'DBClusters[0].{engine:Engine,version:EngineVersion,status:Status,endpoint:Endpoint,deletionProtection:DeletionProtection,backupDays:BackupRetentionPeriod}' --output table
  [ -n "${DOCDB_ENDPOINT:-}" ] && aws docdb describe-db-instances --query "DBInstances[?starts_with(DBInstanceIdentifier,'$PROJECT')].[DBInstanceIdentifier,DBInstanceClass,DBInstanceStatus,PubliclyAccessible]" --output text
  kubectl get deploy mongodb -o wide 2>/dev/null || true
  echo; echo "# ElastiCache Redis"
  aws elasticache describe-cache-clusters --cache-cluster-id "$PROJECT" --show-cache-node-info --query 'CacheClusters[0].{engine:Engine,version:EngineVersion,nodeType:CacheNodeType,status:CacheClusterStatus,endpoint:CacheNodes[0].Endpoint.Address}' --output table
  echo; echo "# data security group: VPC CIDR only"
  aws ec2 describe-security-groups --filters "Name=group-name,Values=$PROJECT-data" --query 'SecurityGroups[0].IpPermissions[].[FromPort,IpRanges[0].CidrIp]' --output text
  echo; echo "# ECR images"
  for r in api scoring web; do aws ecr describe-images --repository-name "$PROJECT/$r" --query 'imageDetails[].[repositoryName,imageTags[0],imageSizeInBytes]' --output text; done
  echo; echo "# S3 import bucket and IRSA role"
  aws s3 ls "s3://$IMPORT_BUCKET/imports/"
  aws iam get-role --role-name "$PROJECT-app" --query 'Role.AssumeRolePolicyDocument.Statement[0].Condition' --output json
  echo; echo "# public load balancer (classic, created by the web Service)"
  aws elb describe-load-balancers --query "LoadBalancerDescriptions[?DNSName=='${CLOUD_URL#http://}'].[LoadBalancerName,DNSName,Scheme]" --output text
  echo; echo "# no NAT gateway"
  aws ec2 describe-nat-gateways --filter "Name=tag:Project,Values=$PROJECT" --query 'length(NatGateways)' --output text | sed 's/^/NAT gateways: /'
  echo; echo "# Kubernetes"
  kubectl get nodes -o wide
  kubectl get pods -A -o wide | grep -vE '^kube-system'
  kubectl get svc web
  echo; echo "# images come from ECR"
  kubectl get pods -o jsonpath='{range .items[*]}{.spec.containers[0].image}{"\n"}{end}' | sort -u
} 2>&1 | redact > "$P/resources.txt"
log "resources written to $P/resources.txt"
