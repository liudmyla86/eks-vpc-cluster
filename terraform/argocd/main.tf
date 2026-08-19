resource "kubernetes_namespace_v1" "infra_tools" {
  metadata {
    name = var.argocd_namespace
  }
}

resource "helm_release" "argocd" {
  name       = var.argocd_release_name
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argo-cd"
  version    = "10.4.0"
  namespace  = kubernetes_namespace_v1.infra_tools.metadata[0].name

  values = [
    file("${path.module}/values/argocd-values.yaml")
  ]

  wait    = true
  timeout = 900

  depends_on = [
    kubernetes_namespace_v1.infra_tools
  ]
}