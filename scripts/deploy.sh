#!/usr/bin/env bash
# Deploys everything that sits on top of the Terraform infra (run from the repo root).
set -euo pipefail
REGION=us-east-1
CLUSTER=skills-cluster
ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
ECR=$ACCOUNT.dkr.ecr.$REGION.amazonaws.com
VPC_ID=$(terraform -chdir=terraform output -raw vpc_id)
ALB_ROLE=$(terraform -chdir=terraform output -raw alb_role_arn)
CA_ROLE=$(terraform -chdir=terraform output -raw ca_role_arn)

aws eks update-kubeconfig --name $CLUSTER --region $REGION

# 1) Images (binaries come from 02_Arquivos_do_competidor/A)
aws ecr get-login-password --region $REGION | docker login --username AWS --password-stdin $ECR
for app in match stress; do
  cp 02_Arquivos_do_competidor/A/$app "kubernetes/os docker/$app"
  docker build -f "kubernetes/os docker/Dockerfile.$app" -t $ECR/$app-ecr:latest "kubernetes/os docker"
  docker push $ECR/$app-ecr:latest
  rm "kubernetes/os docker/$app"
done

# 2) Calico (policy-only on top of the AWS VPC CNI), pinned to addon nodes
helm repo add projectcalico https://docs.tigera.io/calico/charts
helm repo add eks https://aws.github.io/eks-charts
helm repo add autoscaler https://kubernetes.github.io/autoscaler
helm repo update
helm upgrade --install calico projectcalico/tigera-operator \
  --namespace tigera-operator --create-namespace -f kubernetes/calico.yaml

# 3) AWS Load Balancer Controller
helm upgrade --install aws-load-balancer-controller eks/aws-load-balancer-controller \
  -n kube-system --set clusterName=$CLUSTER --set region=$REGION --set vpcId=$VPC_ID \
  --set serviceAccount.name=aws-load-balancer-controller \
  --set serviceAccount.annotations."eks\.amazonaws\.com/role-arn"=$ALB_ROLE \
  --set nodeSelector."skills/dedicated"=addon

# 4) Cluster Autoscaler
helm upgrade --install cluster-autoscaler autoscaler/cluster-autoscaler \
  -n kube-system --set autoDiscovery.clusterName=$CLUSTER --set awsRegion=$REGION \
  --set rbac.serviceAccount.name=cluster-autoscaler \
  --set rbac.serviceAccount.annotations."eks\.amazonaws\.com/role-arn"=$CA_ROLE \
  --set nodeSelector."skills/dedicated"=addon

# 5) Apps (image account id in the manifests is replaced with the current account)
kubectl apply -f kubernetes/namespace.yaml
for app in match stress; do
  sed "s/381491935073/$ACCOUNT/g" kubernetes/skills-code/$app/deployment.yaml | kubectl apply -f -
  kubectl apply -f kubernetes/skills-code/$app/networkpolicy.yaml
  kubectl apply -f kubernetes/skills-code/$app/ingress.yaml
done
