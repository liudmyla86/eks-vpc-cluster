output "argocd_namespace" {
  description = "Namespace where Argo CD is installed"
  value       = kubernetes_namespace_v1.infra_tools.metadata[0].name
}

output "argocd_release_name" {
  description = "Argo CD Helm release name"
  value       = helm_release.argocd.name
}

output "cluster_name" {
  description = "EKS cluster used by Argo CD"
  value       = data.terraform_remote_state.eks.outputs.cluster_name
}