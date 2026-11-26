output "cluster_endpoint" {
  description = "EKS cluster endpoint"
  value = (
    var.create_eks_cluster
    ? aws_eks_cluster.main[0].endpoint
    : data.aws_eks_cluster.existing[0].endpoint
  )
}

output "cluster_name" {
  description = "EKS cluster name"
  value       = local.eks_cluster_name
}

output "cluster_arn" {
  description = "EKS cluster ARN"
  value = (
    var.create_eks_cluster
    ? aws_eks_cluster.main[0].arn
    : data.aws_eks_cluster.existing[0].arn
  )
}