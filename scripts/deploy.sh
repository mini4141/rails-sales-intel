#!/usr/bin/env bash
# Phase 2: Terraform (VPC, EKS, ECR, DocumentDB, ElastiCache, S3, IRSA), images to ECR, Prometheus
# and Grafana, the app chart with a public LoadBalancer, then the 500-contact import.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
source scripts/cloud-lib.sh
aws_check
TAG="${IMAGE_TAG:-$(git rev-parse --short=7 HEAD)}"
mkdir -p .local
[ -f .local/cloud-start ] || date -u +%FT%TZ > .local/cloud-start
log "cloud window started $(cat .local/cloud-start)"

log "terraform apply"
terraform -chdir=infra init -input=false >/dev/null
terraform -chdir=infra apply -input=false -auto-approve
out() { terraform -chdir=infra output -raw "$1"; }
{
  echo "CLUSTER_NAME=$(out cluster_name)"
  echo "ECR_REGISTRY=$(out ecr_registry)"
  echo "ECR_PREFIX=$(out ecr_prefix)"
  echo "IMPORT_BUCKET=$(out import_bucket)"
  echo "APP_ROLE_ARN=$(out app_role_arn)"
  echo "DOCDB_ENDPOINT=$(out docdb_endpoint)"
  echo "REDIS_ENDPOINT=$(out redis_endpoint)"
} > .local/cloud.env
source .local/cloud.env
DOCDB_PASSWORD="$(out docdb_password)"

log "kubeconfig"
aws eks update-kubeconfig --name "$CLUSTER_NAME" --region "$AWS_REGION" --kubeconfig "$KUBECONFIG" >/dev/null
kubectl wait node --all --for=condition=Ready --timeout=600s

log "images to ECR ($TAG)"
aws ecr get-login-password --region "$AWS_REGION" | docker login --username AWS --password-stdin "$ECR_REGISTRY" >/dev/null
docker compose build -q api scoring web
for img in api scoring web; do
  docker tag "rsi-$img:local" "$ECR_PREFIX/$img:$TAG"
  docker push -q "$ECR_PREFIX/$img:$TAG"
done

log "Prometheus and Grafana"
bash scripts/observability.sh

log "app chart (DocumentDB or MongoDB on EKS, ElastiCache, S3 through IRSA, public LoadBalancer)"
umask 077
cat > .local/eks-values.yaml <<VALUES
image: {registry: "$ECR_PREFIX", tag: "$TAG", pullPolicy: IfNotPresent}
images: {api: api, scoring: scoring, web: web}
$(if [ -n "$DOCDB_ENDPOINT" ]; then cat <<MONGO
mongodb:
  internal: false
  uri: "mongodb://salesintel:$DOCDB_PASSWORD@$DOCDB_ENDPOINT:27017/sales_intel?tls=true&tlsCAFile=/app/certs/global-bundle.pem&replicaSet=rs0&readPreference=secondaryPreferred&retryWrites=false"
MONGO
else echo "mongodb: {internal: true}   # DocumentDB not available in this account (SCP), MongoDB 7.0 pod on EKS"; fi)
redis: {internal: false, url: "redis://$REDIS_ENDPOINT:6379/0"}
importBucket: "$IMPORT_BUCKET"
serviceAccount: {roleArn: "$APP_ROLE_ARN"}
web: {serviceType: LoadBalancer}
secretKeyBase: "$(openssl rand -hex 32)"
VALUES
helm upgrade --install sales-intel charts/sales-intel -f .local/eks-values.yaml --wait --timeout 15m

log "public endpoint"
for _ in $(seq 1 60); do
  host="$(kubectl get svc web -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')"
  [ -n "$host" ] && break; sleep 5
done
echo "CLOUD_URL=http://$host" >> .local/cloud.env
wait_for "load balancer DNS and health" 150 curl -sf "http://$host/api/healthz"
curl -s "http://$host/api/healthz"; echo
log "deployed: http://$host  (capture with scripts/capture-proof.sh phase2-cloud)"
