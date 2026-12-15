output "cluster_name" { value = aws_eks_cluster.main.name }
output "vpc_id" { value = aws_vpc.main.id }
output "alb_role_arn" { value = aws_iam_role.alb.arn }
output "ca_role_arn" { value = aws_iam_role.ca.arn }
output "match_ecr_url" { value = aws_ecr_repository.match.repository_url }
output "stress_ecr_url" { value = aws_ecr_repository.stress.repository_url }
