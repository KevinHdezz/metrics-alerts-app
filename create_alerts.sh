#!/usr/bin/env bash
set -euo pipefail
echo "== [1] Crear PrometheusRule con indentación correcta =="
cat <<'EOF' > manifests/prometheus-rule.yaml
apiVersion: monitoring.coreos.com/v1
kind: PrometheusRule
metadata:
  name: metrics-alerts-rules
  labels:
    release: prometheus
spec:
  groups:
name: metrics-alerts
      rules:
alert: HighCPUUsage
          expr: 'app_cpu_percent > 80'
          for: 1m
          labels:
            severity: warning
          annotations:
            summary: "High CPU usage detected"
            description: "Instance {{ $labels.instance }} CPU usage is above 80% (current: {{ $value }}%)"
alert: HighMemoryUsage
          expr: 'app_memory_percent > 85'
          for: 1m
          labels:
            severity: critical
          annotations:
            summary: "High Memory usage detected"
            description: "Instance {{ $labels.instance }} memory usage is above 85% (current: {{ $value }}%)"
EOF
echo "== [2] Aplicando regla =="
kubectl apply -f manifests/prometheus-rule.yaml
echo "== [3] Reiniciando Prometheus para recargar =="
kubectl rollout restart statefulset/prometheus-kube-prometheus-prometheus
sleep 10
kubectl rollout status statefulset/prometheus-kube-prometheus-prometheus --timeout=180s
echo "== [4] Port-forward Prometheus y Alertmanager =="
pkill -f "port-forward.*9090:9090" 2>/dev/null || true
pkill -f "port-forward.*9093:9093" 2>/dev/null || true
kubectl port-forward svc/prometheus-kube-prometheus-prometheus 9090:9090 >/tmp/prom_pf.log 2>&1 &
kubectl port-forward svc/alertmanager-prometheus-kube-prometheus-alertmanager 9093:9093 >/tmp/am_pf.log 2>&1 &
sleep 5
echo "== [5] Verificando reglas cargadas =="
curl -s http://localhost:9090/api/v1/rules | jq -r '.data.groups[]?.name' | grep metrics-alerts && echo ":white_check_mark: Regla cargada correctamente" || echo ":x: No se encontró metrics-alerts"
echo
echo "Prometheus:   http://localhost:9090/alerts" echo "Alertmanager: http://localhost:9093" echo echo "Para probar CPU alta:"
echo "kubectl exec -it deploy/metrics-alerts-app -- sh -c 'python -c \"while True: pass\"'"
