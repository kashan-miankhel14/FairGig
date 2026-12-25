#!/bin/bash
# Temporary demo deploy script for FairGig on AWS
# Usage: ./deploy/demo_deploy_aws.sh [deploy|destroy]
# Note: This creates real AWS resources. Delete after demo to avoid costs.

set -euo pipefail

MODE=${1:-deploy}
REGION=${AWS_REGION:-ap-south-1}
CLUSTER_NAME=${EKS_CLUSTER_NAME:-fairgig-demo-cluster}

if [ "$MODE" == "deploy" ]; then
  echo "=== Deploying FairGig demo on AWS ==="
  echo "Region: $REGION | Cluster: $CLUSTER_NAME"
  echo "WARNING: This creates billable AWS resources. Run destroy after demo."

  # 1. Create EKS cluster (simplified - assume Terraform or eksctl is configured)
  # eksctl create cluster --name $CLUSTER_NAME --region $REGION --nodes 2

  # 2. Build and push images
  docker-compose -f docker-compose.yml build

  # 3. Update kubeconfig
  aws eks update-kubeconfig --region $REGION --name $CLUSTER_NAME

  # 4. Apply Kubernetes manifests
  kubectl apply -f k8s/

  # 5. Wait for rollout
  kubectl rollout status deployment/auth-service -n fairgig --timeout=180s || true

  echo "=== Demo deployed. Access via LoadBalancer or Ingress endpoint ==="
  echo "Run: $0 destroy  (after demo) to remove resources and stop billing."

elif [ "$MODE" == "destroy" ]; then
  echo "=== Destroying FairGig demo resources ==="
  kubectl delete -f k8s/ || true
  # eksctl delete cluster --name $CLUSTER_NAME --region $REGION --wait || true
  echo "=== Resources removed. Verify no leftover ECR images or EKS clusters. ==="
else
  echo "Unknown mode: $MODE. Use 'deploy' or 'destroy'."
  exit 1
fi
