#!/bin/bash
set -e

echo ":rocket: Trigger automático de alerta de CPU en metrics-alerts-app"
echo "------------------------------------------------------------"

POD=$(kubectl get pods -o name | grep metrics-alerts-app | head -n 1 | cut -d'/' -f2)

if [ -z "$POD" ]; then
  echo ":x: No se encontró el pod metrics-alerts-app."
  exit 1
fi

echo ":white_check_mark: Usando pod: $POD"
echo ":zap: Simulando alta carga de CPU durante 70 segundos..."

kubectl exec -it "$POD" -- sh -c 'python -c "while True: pass"' >/dev/null 2>&1 &
CPU_PID=$!

sleep 70

echo ":mag: Consultando Prometheus..."
curl -s http://localhost:9090/api/v1/alerts | jq '.data.alerts' > prometheus_alerts.json

echo ":mag: Consultando Alertmanager..."
curl -s http://localhost:9093/api/v2/alerts > alertmanager_alerts.json

echo ":receipt: Guardando evidencia en alerts_status.txt"
{
  echo "==== PROMETHEUS ===="
  jq '.data.alerts[] | {alert: .labels.alertname, state: .state, severity: .labels.severity}' prometheus_alerts.json
  echo
  echo "==== ALERTMANAGER ===="
  jq '.[] | {alert: .labels.alertname, status: .status.state, severity: .labels.severity}' alertmanager_alerts.json
} > alerts_status.txt

echo ":broom: Deteniendo simulación..."
kill $CPU_PID >/dev/null 2>&1 || true

echo
echo ":white_check_mark: Evidencia guardada en alerts_status.txt"
echo "   - Prometheus: http://localhost:9090/alerts"
echo "   - Alertmanager: http://localhost:9093"
