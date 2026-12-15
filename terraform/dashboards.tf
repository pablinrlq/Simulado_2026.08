# Worker dashboard (A10.1) - CPU / network of the "skills-app" node group ASG
resource "aws_cloudwatch_dashboard" "worker" {
  dashboard_name = "worker"
  dashboard_body = jsonencode({
    widgets = [
      {
        type = "metric", x = 0, y = 0, width = 12, height = 6
        properties = {
          title   = "WORKER CPU", region = var.region, period = 60, stat = "Average", view = "timeSeries"
          metrics = [["AWS/EC2", "CPUUtilization", "AutoScalingGroupName", aws_eks_node_group.app.resources[0].autoscaling_groups[0].name]]
        }
      },
      {
        type = "metric", x = 12, y = 0, width = 12, height = 6
        properties = {
          title = "WORKER NETWORK", region = var.region, period = 60, stat = "Average", view = "timeSeries"
          metrics = [
            ["AWS/EC2", "NetworkOut", "AutoScalingGroupName", aws_eks_node_group.app.resources[0].autoscaling_groups[0].name],
            ["AWS/EC2", "NetworkIn", "AutoScalingGroupName", aws_eks_node_group.app.resources[0].autoscaling_groups[0].name],
          ]
        }
      },
    ]
  })
}

# Stress dashboard (A10.2) needs the ALB created by the Ingress, so it is a variable
variable "stress_alb_dimension" {
  description = "ALB dimension, e.g. app/k8s-skills-stress-xxxx/yyyy (empty = dashboard not created)"
  type        = string
  default     = ""
}

resource "aws_cloudwatch_dashboard" "stress" {
  count          = var.stress_alb_dimension == "" ? 0 : 1
  dashboard_name = "stress"
  dashboard_body = jsonencode({
    widgets = [
      {
        type = "metric", x = 0, y = 0, width = 12, height = 6
        properties = {
          title   = "STRESS REQ COUNT", region = var.region, period = 60, stat = "Sum", view = "timeSeries"
          metrics = [["AWS/ApplicationELB", "RequestCount", "LoadBalancer", var.stress_alb_dimension]]
        }
      },
      {
        type = "metric", x = 12, y = 0, width = 12, height = 6
        properties = {
          title   = "STRESS RES TIME", region = var.region, period = 60, stat = "Average", view = "timeSeries"
          metrics = [["AWS/ApplicationELB", "TargetResponseTime", "LoadBalancer", var.stress_alb_dimension]]
        }
      },
    ]
  })
}
