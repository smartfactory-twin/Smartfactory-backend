# Guide de Démonstration en Soutenance — Partie DevOps (Sirine)

Ce guide permet de dérouler la démonstration complète devant le jury (conformément à la section 7 du rapport **Supervision et Infrastructure as Code**).

---

## Pré-vérification rapide (avant d'entrer en salle)

```powershell
# 1. Vérifier que Minikube et les pods sont prêts
minikube status
kubectl get pods -n monitoring
kubectl get pods,svc,ingress,servicemonitor -n smartfactory
```

**État attendu :**
- Namespace `monitoring` : `monitoring-grafana` (`3/3`), `prometheus-monitoring-kube-prometheus-prometheus-0` (`2/2`), `monitoring-kube-prometheus-operator` (`1/1`) en `Running`.
- Namespace `smartfactory` : **3 réplicas** `backend` (`1/1 Running`), `frontend` (`1/1 Running`), `postgres` (`1/1 Running`), `servicemonitor/backend-monitor` présent.

---

## Ouvrir les accès en local (3 terminaux)

Laissez ces 3 commandes tourner chacune dans un petit terminal en arrière-plan :

```powershell
# Terminal 1 — Application complète via Ingress NGINX (Frontend + API)
kubectl port-forward -n ingress-nginx svc/ingress-nginx-controller 8080:80

# Terminal 2 — Prometheus
kubectl port-forward -n monitoring svc/monitoring-kube-prometheus-prometheus 9090:9090

# Terminal 3 — Grafana
kubectl port-forward -n monitoring svc/monitoring-grafana 3000:80
```

---

## Scénario de démonstration en 5 étapes devant le jury

### Étape 1 — Présentation de l'application déployée (Kubernetes + Ingress)
1. Ouvrir `http://localhost:8080` dans le navigateur.
2. Se connecter avec **`admin@smartfactory.com`** / **`sirine123`**.
3. Montrer le tableau de bord SmartFactory (12 machines, Usine Alger, alertes actives).
4. **Preuve de sécurité (`/metrics` non exposé publiquement) :** ouvrir `http://localhost:8080/metrics` → l'Ingress ne sert **pas** les métriques internes Prometheus (seul le réseau interne Kubernetes y accède).

### Étape 2 — Vérification du cluster et de l'instrumentation
Dans un terminal :
```powershell
kubectl get pods -n monitoring
kubectl get pods,servicemonitor -n smartfactory
```
Expliquer le contrat d'interface : namespace `smartfactory`, label `app: backend`, port nommé `http` (`8000`).

### Étape 3 — Prometheus : Targets UP & PromQL
1. Ouvrir `http://localhost:9090/targets` → montrer **`serviceMonitor/smartfactory/backend-monitor/0` avec `3 / 3 up`** (les 3 réplicas du backend sont scrapés toutes les 15s).
2. Ouvrir `http://localhost:9090/graph` et exécuter les 2 requêtes :
   ```promql
   sum(rate(django_http_requests_total_by_method_total[1m]))
   ```
   ```promql
   sum(rate(smartfactory_alertes_total[5m])) by (severite)
   ```
   *(Rappel à expliquer au jury : chaque réplica ayant son propre compteur en mémoire, on agrège toujours avec `sum(...)`.)*

### Étape 4 — Grafana & Trafic en direct + Alerte métier
1. Ouvrir `http://localhost:3000` (`admin` / `smartfactory-demo`) → **Dashboards → SmartFactory - Backend**.
2. Lancer une génération de trafic + mesure hors seuil depuis le terminal (ou exécuter `.\devops\demo_jury.ps1`) :
   - Des requêtes HTTP passent par l'Ingress et les 3 réplicas.
   - Une mesure de vibration critique (`20.0 mm/s` sur `SENS-VIB-002`) déclenche une alerte **`CRITIQUE`**, faisant monter le compteur `smartfactory_alertes_total{severite="CRITIQUE"}`.
3. Observer les courbes se mettre à jour en direct dans Grafana (rafraîchissement 10s).

### Étape 5 — Rolling Update en direct (`1.1` → `1.2`) sans coupure
1. Pendant que le dashboard Grafana ou une boucle de `curl` reste visible :
   ```powershell
   # Revenir sur 1.1 pour la démo (si déjà en 1.2), puis basculer vers 1.2 :
   kubectl set image deployment/backend backend=smartfactory-backend:1.1 -n smartfactory
   kubectl rollout status deployment/backend -n smartfactory

   # Rolling update live 1.1 -> 1.2 :
   kubectl set image deployment/backend backend=smartfactory-backend:1.2 -n smartfactory
   kubectl rollout status deployment/backend -n smartfactory
   ```
2. Montrer `maxSurge: 1, maxUnavailable: 0` : Kubernetes crée le nouveau pod `1.2` et attend sa `readinessProbe` avant de terminer l'ancien pod `1.1`, sans coupure de service.

---

## Validation Infrastructure as Code (Terraform & Ansible)
- **Terraform (`devops/terraform/`) :** `terraform validate` et `terraform plan` prêts pour un cluster vierge (crée namespace `smartfactory`, installe `kube-prometheus-stack`, provisionne le ConfigMap Grafana, déploie le chart Helm de l'application).
- **Ansible (`devops/ansible/playbook.yml`) :** playbook de 12 tâches préparant Minikube, Ingress, Helm, supervision et dashboard (à exécuter depuis un hôte Linux / WSL configuré avec Ansible).
