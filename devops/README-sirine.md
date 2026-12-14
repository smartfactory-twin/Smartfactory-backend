# Partie DevOps de Sirine : supervision et IaC

Ce dossier couvre l'instrumentation Django, Prometheus/Grafana, le `ServiceMonitor`,
Terraform et Ansible prévus dans le rapport DevOps.

## Prérequis

- Docker Desktop démarré avec le moteur Linux.
- Minikube, kubectl et Helm installés et fonctionnels.
- Images de l'application construites puis chargées dans Minikube :
  `smartfactory-backend:1.1` et `smartfactory-frontend:1.0`.
- Le contexte `kubectl` actif doit être `minikube`.
- Sur Windows, exécuter Ansible depuis WSL (pas depuis PowerShell/Git Bash natif).

> Le chart Helm de l'application crée lui-même le ConfigMap, PostgreSQL et les PVC.
> Le Secret `backend-secret` doit exister avant l'installation :
> `kubectl apply -f devops/k8s/02-secret.yaml`.
>
> **Important pour ton cluster actuel :** tu as déjà créé des objets Kubernetes avec
> `kubectl apply`. Helm peut refuser de reprendre ces objets non gérés par Helm. Ne
> lance pas Terraform ou le playbook d'installation de l'application sur ce cluster
> existant avant d'avoir choisi une migration ou un cluster Minikube propre. Les deux
> méthodes IaC sont préparées pour une installation propre.

## ServiceMonitor

Le manifeste `monitoring/servicemonitor.yaml` cible le Service `backend` du namespace
`smartfactory`, son label `app: backend` et son port nommé `http`. Il scrape `/metrics`
toutes les 15 secondes. Le label `release: monitoring` permet au chart
`kube-prometheus-stack` de le sélectionner.

La configuration Helm désactive Alertmanager, kube-state-metrics et node-exporter
pour réduire la charge sur le profil Minikube de 4 Gio. Prometheus, Grafana et
l'opérateur Prometheus restent activés pour collecter et afficher les métriques de
l'application.

Après installation du stack et du Service backend :

```powershell
kubectl apply -f devops/monitoring/servicemonitor.yaml
kubectl get servicemonitor -n smartfactory
```

Dans Prometheus, vérifier **Status > Targets** : le job backend doit être **UP**.

Le dashboard JSON exporté est aussi provisionné automatiquement dans Grafana :
Terraform crée le ConfigMap marqué `grafana_dashboard=1`, et Ansible applique le même
ConfigMap depuis `monitoring/dashboards/smartfactory-backend.json`.

## Déploiement Terraform

Terraform et Ansible sont deux voies alternatives pour l'installation. N'exécute pas
les deux simultanément sur le même cluster. Pour Terraform, depuis ce dossier :

```powershell
cd devops/terraform
terraform init
terraform plan
terraform apply
```

Les images doivent déjà être chargées dans Minikube et le Secret mentionné dans les
prérequis doit exister. Le chart installe l'application et `kube-prometheus-stack`.
Applique ensuite le ServiceMonitor avec `kubectl apply`.

Pour remplacer les tags d'images :

```powershell
terraform apply -var="backend_image_tag=1.1" -var="frontend_image_tag=1.0"
```

Pour un test non interactif, configure un mot de passe de démonstration dédié avec
`-var="grafana_admin_password=..."`. Ne conserve pas la valeur de démonstration dans
un environnement partagé.

## Déploiement Ansible

Sur Windows, depuis une distribution WSL où Docker, Minikube, kubectl, Helm et Ansible
sont accessibles, prépare le Secret indiqué dans les prérequis et charge les images
dans le profil Minikube. Exécute ce playbook uniquement sur un environnement propre
ou après migration des ressources existantes. Puis :

```bash
cd /chemin/vers/SmartFactory-Twin/Smartfactory-backend
ansible-playbook devops/ansible/playbook.yml
```

Le playbook démarre/vérifie Minikube, active Ingress, installe le stack, déploie le
chart local de SmartFactory et applique le ServiceMonitor. Il peut être relancé : Helm
met à niveau les releases existantes et `kubectl apply` conserve le manifeste à jour.

## Vérifications pour la soutenance

```powershell
kubectl get pods -n monitoring
kubectl get pods -n smartfactory
kubectl get servicemonitor -n smartfactory
kubectl port-forward -n monitoring svc/monitoring-kube-prometheus-prometheus 9090:9090
```

Dans Prometheus (`http://localhost:9090`), consulter **Status > Targets** et exécuter :

```promql
sum(rate(django_http_requests_total_by_method_total[1m]))
sum(rate(smartfactory_alertes_total[5m])) by (severite)
```

Le code de la métrique métier est un compteur local au processus. Avec plusieurs
réplicas, Prometheus collecte chaque endpoint et la requête doit agréger avec `sum`.
