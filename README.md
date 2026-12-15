# Simulado 2026.08 — Module A: Web Service Provisioning (EKS)

> ## ⚠️ PROVA ZERADA
> **A prova foi zerada porque um script de correção foi executado antes da hora.**
> A pontuação abaixo é apenas o resultado registrado nesse momento, para referência.

```
== SUMMARY - Module A (Web Service Provisioning (EKS)) ==
ID     Aspect                                  Max    Mark
A1.1   VPC CIDR                                1.2    1.2
A1.2   Subnets / NAT route (private-b)         1.5    1.5
A2.1   Match API positive                      1.3    1.3
A2.2   Match API negative                      1.6    1.6
A2.3   Stress stress API                       1.4    1.4
A2.4   Stress random API                       1.0    1.0
A3.1   ECR                                     0.9    0.9
A3.2   Docker user                             1.5    1.5
A3.3   Docker image                            1.1    1.1
A4.1   EKS Cluster                             1.5    1.5
A4.2   EKS logging                             1.5    1.5
A4.3   EKS Node Group scale                    1.5    1.5
A4.4   EKS Node Group subnets                  1.5    1.5
A5.1   Deploy match container                  1.4    1.4
A5.2   Deploy error test - 8 errors or fewer   1.02   1.02
A5.3   Deploy error test - 6 errors or fewer   1.02   1.02
A5.4   Deploy error test - 4 errors or fewer   1.02   1.02
A5.5   Deploy error test - 2 errors or fewer   1.02   1.02
A5.6   Deploy error test - no errors           1.02   1.02
A6.1   Match ext access                        1.3    1.3
A6.2   Match deny rule                         1.5    1.5
A6.3   Stress ext access                       1.3    1.3
A6.4   Stress deny rule                        1.5    0
A7.1   Match LB                                0.8    0.8
A7.2   Match routing                           1.5    1.5
A7.3   Stress LB                               0.8    0.8
A7.4   Stress routing                          1.5    1.5
A8.1   App placement                           1.5    1.5
A8.2   Addon placement                         1.5    0
A9.1   Stress aging                            1.5    1.5
A10.1  Worker dashboard                        0.6    0
A10.2  Stress dashboard                        0.7    0
       TOTAL                                   40.00  35.70
```

Pontos perdidos: **A6.4** (stress deny rule), **A8.2** (addon placement), **A10.1/A10.2** (dashboards).
O `terraform/` fixa coredns/metrics-server no node group `addon` (A8.2) e cria os dashboards `worker`/`stress` (A10.x). A6.4 (deny rule do stress) não foi diagnosticada; a causa provável está na NetworkPolicy do `stress` (existe um `.bak` só com ingress). Nada disso foi aplicado nem validado contra o corretor.

## Arquitetura

| Camada | Recurso |
|---|---|
| Rede | VPC `10.0.0.0/16` (`skills-vpc`), 3 subnets privadas + 3 públicas (us-east-1a/b/c), IGW, 3 NAT Gateways (uma rota privada por AZ) |
| Registry | ECR `match-ecr` e `stress-ecr` |
| EKS | `skills-cluster` v1.35, endpoint público, logs `api/audit/authenticator/controllerManager/scheduler`, OIDC (IRSA) |
| Node groups | `skills-app` (2× c5.large, fixo, label `skills/dedicated=app`) e `skills-addon` (2–4× c5.large, label `skills/dedicated=addon`), ambos em subnets privadas |
| Add-ons | vpc-cni, kube-proxy, coredns, metrics-server (coredns/metrics-server fixados em `addon`) |
| IAM | roles IRSA para o AWS Load Balancer Controller e Cluster Autoscaler, role/profile do bastion (`skills-bastion`) |
| Rede K8s | Calico em modo policy-only sobre o AWS VPC CNI, NetworkPolicy por app |
| Apps | `match` (ALB internet-facing) e `stress` (ALB internal), ambos em `/v1`, default backend retornando 403; HPA 2–10 @60% CPU |
| Observabilidade | dashboards CloudWatch `worker` e `stress` |

## Estrutura

```
terraform/     VPC, EKS, node groups, add-ons, ECR, IAM/IRSA, bastion, dashboards
kubernetes/    cluster.yaml (eksctl original), calico*.yaml/installation.yaml, namespace, skills-code/{match,stress}, Dockerfiles
scripts/       deploy.sh (build/push das imagens, Calico, ALB controller, autoscaler, apps)
```

## Como usar

```bash
# 1) infra
cd terraform && terraform init && terraform apply
# 2) coloque os binários match e stress em 02_Arquivos_do_competidor/A/ (não versionados) e rode:
cd .. && bash scripts/deploy.sh
# 3) dashboard stress: depois que o ALB interno existir
terraform -chdir=terraform apply -var 'stress_alb_dimension=app/k8s-skills-stress-XXXX/YYYY'
```

Observação: os IDs de VPC/subnets em `kubernetes/cluster.yaml` são do ambiente original da prova; o Terraform cria tudo do zero.
