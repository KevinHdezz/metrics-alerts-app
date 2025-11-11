NS=monitoring
PROM_STS=prometheus-prometheus-kube-prometheus-prometheus

echo "1) Verificando que exista la PrometheusRule…"
kubectl get prometheusrule metrics-alerts-rules -n $NS >/dev/null 2>&1 || {
  echo "   No existe, aplicando manifests/prometheus-rule.yaml…"
  kubectl apply -f manifests/prometheus-rule.yaml -n $NS
}

echo "2) Asegurando label release=prometheus en la PrometheusRule…"
kubectl label prometheusrule metrics-alerts-rules release=prometheus -n $NS --overwrite

echo "3) Mostrando labels de la PrometheusRule:"
kubectl get prometheusrule metrics-alerts-rules -n $NS -o jsonpath='{.metadata.labels}'; echo

echo "4) Reiniciando Prometheus para recargar reglas…"
kubectl rollout restart statefulset/$PROM_STS -n $NS

echo "5) Esperando a que el pod vuelva a Running…"
kubectl rollout status statefulset/$PROM_STS -n $NS --timeout=180s

# Port-forward Prometheus si no lo tenés ya
pkill -f "port-forward.*9090:9090" 2>/dev/null || true
kubectl -n $NS port-forward svc/$PROM_STS 9090:9090 >/tmp/prom_pf.log 2>&1 & disown
sleep 3B

echo "6) Verificando reglas en la API de Prometheus…"
curl -s http://localhost:9090/api/v1/rules | jq '.data.groups[].name'

echo "7) Verificando conexión con Alertmanager…"
curl -s http://localhost:9090/api/v1/alertmanagers | jq .

echo "== Si no ves \"metrics-alerts\" arriba, muestro logs útiles =="
POD=$(kubectl get pods -n $NS -l app.kubernetes.io/name=prometheus -o jsonpath='{.items[0].metadata.name}')
echo "Pod Prometheus: $POD"
echo "--- Logs del config-reloader (si algo falló montando reglas) ---"
kubectl logs -n $NS $POD -c prometheus-config-reloader --tail=100 | sed -n '1,120p'

