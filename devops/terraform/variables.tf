variable "kubeconfig_path" {
  description = "Chemin du kubeconfig du cluster Minikube actif."
  type        = string
  default     = "~/.kube/config"
}

variable "monitoring_namespace" {
  description = "Namespace Kubernetes pour Prometheus et Grafana."
  type        = string
  default     = "monitoring"
}

variable "application_namespace" {
  description = "Namespace Kubernetes de SmartFactory."
  type        = string
  default     = "smartfactory"
}

variable "monitoring_chart_version" {
  description = "Version Helm validée de kube-prometheus-stack."
  type        = string
  default     = "96.2.1"
}

variable "backend_image_tag" {
  description = "Tag de l'image backend déjà chargé dans Minikube."
  type        = string
  default     = "1.1"
}

variable "backend_replicas" {
  description = "Nombre de réplicas du backend Django."
  type        = number
  default     = 3
}

variable "frontend_image_tag" {
  description = "Tag de l'image frontend déjà chargé dans Minikube."
  type        = string
  default     = "1.0"
}

variable "grafana_admin_password" {
  description = "Mot de passe de démonstration Grafana; remplacer pour tout environnement partagé."
  type        = string
  sensitive   = true
  default     = "smartfactory-demo"
}

variable "db_password" {
  description = "Mot de passe PostgreSQL applicatif (démonstration)."
  type        = string
  sensitive   = true
  default     = "dev-only-change-this-password"
}

variable "django_secret_key" {
  description = "Clé secrète Django (démonstration)."
  type        = string
  sensitive   = true
  default     = "dev-only-change-this-secret-key"
}
