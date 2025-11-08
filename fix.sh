#!/usr/bin/env bash
set -euo pipefail
ROOT="$HOME/Documents/metrics-alerts-app"
cd "$ROOT"
echo "== [1] Verificar Minikube y cluster activo =="
if ! minikube status >/dev/null 2>&1; then
  minikube start --driver=docker
fi
echo "== [2] Construir imagen local y cargarla al nodo =="
docker build -t metrics-alerts-app:latest .
minikube image load metrics-alerts-app:latest --overwrite
echo "== [3] Aplicar manifests del repo =="
kubectl apply -f manifests/
echo "== [4] Instalar/actualizar kube-prometheus-stack (Prometheus Operator) =="
if ! command -v helm >/dev/null 2>&1; then
  echo "Helm no está instalado. En macOS: brew install helm"
  exit 1
fi
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts >/dev/null 2>&1 || true
helm repo update >/dev/null
helm upgrade --install prometheus prometheus-community/kube-prometheus-stack --namespace default --create-namespace >/dev/null
echo "== [5] Esperar a que todo esté Running =="
kubectl rollout status deploy/metrics-alerts-app --timeout=180s || true
kubectl rollout status statefulset/prometheus-kube-prometheus-prometheus --timeout=300s || true
kubectl rollout status statefulset/alertmanager-prometheus-kube-prometheus-alertmanager --timeout=300s || true
kubectl rollout status deploy/grafana --timeout=180s || true
echo "== [6] Port-forwards locales (app, Prometheus del stack, tu Grafana) =="
# App
pkill -f "port-forward.*metrics-alerts-service 5000:5000" 2>/dev/null || true
kubectl port-forward svc/metrics-alerts-service 5000:5000 >/tmp/maa_pf.log 2>&1 &
# Prometheus del stack
pkill -f "port-forward.*prometheus-kube-prometheus-prometheus 9090:9090" 2>/dev/null || true
kubectl port-forward svc/prometheus-kube-prometheus-prometheus 9090:9090 >/tmp/prom_pf.log 2>&1 &
# Tu Grafana (del repo)
pkill -f "port-forward.*svc/grafana 3000:3000" 2>/dev/null || true
kubectl port-forward svc/grafana 3000:3000 >/tmp/gf_pf.log 2>&1 &
sleep 5
echo "== [7] Configurar tu Grafana vía API (datasource + dashboard) =="
GRAFANA_URL="http://localhost:3000"
GRAFANA_USER="admin"
GRAFANA_PASS="admin"
# Crear/actualizar datasource apuntando al Prometheus del stack
curl -s -u "$GRAFANA_USER:$GRAFANA_PASS" \
  -H "Content-Type: application/json" \
  -X POST "$GRAFANA_URL/api/datasources" \
  -d '{"name":"Prometheus","type":"prometheus","access":"proxy","url":"http://prometheus-kube-prometheus-prometheus:9090","isDefault":true,"editable":true}' >/dev/null || true
# Importar tu dashboard
DASH_JSON=$(cat "$ROOT/grafana-provisioning/dashboards/dashboard.json")
curl -s -u "$GRAFANA_USER:$GRAFANA_PASS" \
  -H "Content-Type: application/json" \
  -X POST "$GRAFANA_URL/api/dashboards/db" \
  -d "{\"dashboard\": $DASH_JSON, \"overwrite\": true, \"folderId\": 0}" >/dev/null || true
echo "== [8] Smoke tests =="
echo "- App / =>"; curl -s http://localhost:5000/; echo
echo "- App /metrics (primeras líneas) =>"; curl -s http://localhost:5000/metrics | head -n 5; echo
echo "- Prometheus /targets (debería listar targets) =>"; curl -s http://localhost:9090/targets >/dev/null && echo "OK"
echo
echo "Listo:"
echo "  App:        http://localhost:5000"
echo "  Prometheus: http://localhost:9090/targets"
echo "  Grafana:    http://localhost:3000  (admin/admin)"
echo "Si no ves el dashboard, recarga Grafana; ya quedó importado por API."
