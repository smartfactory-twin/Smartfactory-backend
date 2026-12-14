resource "kubernetes_namespace_v1" "smartfactory" {
  metadata {
    name = var.application_namespace
  }
}

resource "kubernetes_secret_v1" "backend_secret" {
  metadata {
    name      = "backend-secret"
    namespace = kubernetes_namespace_v1.smartfactory.metadata[0].name
  }

  data = {
    DB_PASSWORD = var.db_password
    SECRET_KEY  = var.django_secret_key
  }

  type = "Opaque"
}

resource "helm_release" "monitoring" {
  name             = "monitoring"
  repository       = "https://prometheus-community.github.io/helm-charts"
  chart            = "kube-prometheus-stack"
  version          = var.monitoring_chart_version
  namespace        = var.monitoring_namespace
  create_namespace = true
  wait             = true
  timeout          = 900

  values = [
    file("${path.module}/../monitoring/kube-prometheus-values.yaml"),
    yamlencode({ grafana = { adminPassword = var.grafana_admin_password } })
  ]
}

resource "kubernetes_config_map_v1" "grafana_dashboard" {
  metadata {
    name      = "smartfactory-backend-dashboard"
    namespace = var.monitoring_namespace
    labels = {
      grafana_dashboard = "1"
    }
  }

  data = {
    "smartfactory-backend.json" = file("${path.module}/../monitoring/dashboards/smartfactory-backend.json")
  }

  depends_on = [helm_release.monitoring]
}

resource "helm_release" "smartfactory" {
  name      = "smartfactory"
  chart     = "${path.module}/../helm/smartfactory"
  namespace = kubernetes_namespace_v1.smartfactory.metadata[0].name
  wait      = true
  timeout   = 600

  values = [yamlencode({
    backend = {
      replicas = var.backend_replicas
      image = {
        tag = var.backend_image_tag
      }
      resources = {
        requests = {
          cpu    = "100m"
          memory = "256Mi"
        }
        limits = {
          cpu    = "1"
          memory = "768Mi"
        }
      }
    }
    frontend = {
      replicas = 1
      image = {
        tag = var.frontend_image_tag
      }
    }
  })]

  depends_on = [
    kubernetes_namespace_v1.smartfactory,
    kubernetes_secret_v1.backend_secret,
    helm_release.monitoring,
  ]
}
