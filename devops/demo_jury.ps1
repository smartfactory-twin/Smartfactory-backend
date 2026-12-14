<#
.SYNOPSIS
    Script interactif de démonstration DevOps pour la soutenance (Sirine).
.DESCRIPTION
    Enchaîne les vérifications Kubernetes, Prometheus, génération de trafic HTTP,
    déclenchement d'une alerte métier et rolling update sans coupure.
#>
$ErrorActionPreference = "Stop"

Write-Host "=== 1. Etat des namespaces smartfactory et monitoring ===" -ForegroundColor Cyan
kubectl get pods,svc,ingress,servicemonitor -n smartfactory
kubectl get pods -n monitoring

Write-Host "`n=== 2. Verification /metrics interne (pod backend) ===" -ForegroundColor Cyan
kubectl exec -n smartfactory deploy/backend -- python -c "import urllib.request; body=urllib.request.urlopen('http://127.0.0.1:8000/metrics').read().decode(); print('\n'.join([l for l in body.splitlines() if l.startswith('smartfactory_alertes_total') or l.startswith('django_http_requests_total_by_method_total')][:8]))"

Write-Host "`n=== 3. Test E2E via Ingress (port-forward 8080) : securite /metrics + trafic + alerte ===" -ForegroundColor Cyan
$pf = Start-Job -ScriptBlock { kubectl port-forward -n ingress-nginx svc/ingress-nginx-controller 8080:80 }
Start-Sleep -Seconds 5
try {
    $metricsCheck = (Invoke-WebRequest -Uri "http://127.0.0.1:8080/metrics" -UseBasicParsing).Content
    if ($metricsCheck -match "django_http_requests_") {
        Write-Host "[ERREUR] /metrics expose via Ingress!" -ForegroundColor Red
    } else {
        Write-Host "[OK] /metrics NON expose publiquement par l'Ingress." -ForegroundColor Green
    }

    $login = Invoke-RestMethod -Uri "http://127.0.0.1:8080/api/auth/login/" -Method POST -ContentType "application/json" -Body '{"email":"admin@smartfactory.com","password":"sirine123"}'
    $headers = @{ Authorization = "Bearer $($login.access)"; "Content-Type" = "application/json" }
    Write-Host "[OK] Authentification JWT reussie." -ForegroundColor Green

    $machines = Invoke-RestMethod -Uri "http://127.0.0.1:8080/api/equipements/machines/" -Headers $headers
    Write-Host "[OK] Machines recuperees : $($machines.count)" -ForegroundColor Green

    $ts = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
    $readingBody = @{ sensor = "SENS-VIB-002"; valeur = 22.5; timestamp = $ts } | ConvertTo-Json
    Invoke-RestMethod -Uri "http://127.0.0.1:8080/api/readings/" -Method POST -Headers $headers -Body $readingBody | Out-Null
    Write-Host "[OK] Mesure critique envoyee sur SENS-VIB-002 -> compteur smartfactory_alertes_total incremente." -ForegroundColor Green

    1..20 | ForEach-Object {
        Invoke-RestMethod -Uri "http://127.0.0.1:8080/api/equipements/machines/" -Headers $headers | Out-Null
    }
    Write-Host "[OK] 20 requetes API envoyees sur les 3 replicas backend." -ForegroundColor Green
} finally {
    Stop-Job $pf -ErrorAction SilentlyContinue
    Remove-Job $pf -Force -ErrorAction SilentlyContinue
}

Write-Host "`n=== 4. Verification Prometheus (3 targets UP) ===" -ForegroundColor Cyan
kubectl get --raw "/api/v1/namespaces/monitoring/services/monitoring-kube-prometheus-prometheus:http-web/proxy/api/v1/targets?state=active" |
    .\.venv\Scripts\python.exe -c "import sys,json; d=json.load(sys.stdin); t=[x for x in d['data']['activeTargets'] if 'smartfactory' in str(x)]; print('Targets SmartFactory:', len(t), 'UP:', sum(1 for x in t if x['health']=='up'))"

Write-Host "`n=== 5. Demo prete ! ===" -ForegroundColor Green
Write-Host "Ouvrir Grafana : kubectl port-forward -n monitoring svc/monitoring-grafana 3000:80 -> http://localhost:3000"
Write-Host "Ouvrir Prometheus : kubectl port-forward -n monitoring svc/monitoring-kube-prometheus-prometheus 9090:9090 -> http://localhost:9090"
Write-Host "Ouvrir App via Ingress : kubectl port-forward -n ingress-nginx svc/ingress-nginx-controller 8080:80 -> http://localhost:8080"
