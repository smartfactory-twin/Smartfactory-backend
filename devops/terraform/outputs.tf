output "application_namespace" {
  value       = kubernetes_namespace_v1.smartfactory.metadata[0].name
  description = "Namespace de l'application SmartFactory."
}

output "monitoring_release" {
  value       = helm_release.monitoring.name
  description = "Release Helm kube-prometheus-stack."
}

output "application_release" {
  value       = helm_release.smartfactory.name
  description = "Release Helm de l'application SmartFactory."
}
