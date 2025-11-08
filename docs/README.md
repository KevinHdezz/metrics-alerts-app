# metrics-alerts-app

Aplicación Flask que expone `/` y `/metrics`, con métricas generadas via `prometheus_client` y `psutil`. Incluye Docker Compose para levantar **app + Prometheus + Grafana**, dashboards provisionados, y manifiestos Kubernetes (Deployment/Service para la app, ServiceMonitor para Prometheus Operator, y despliegues mínimos de Grafana y Alertmanager).

## Requisitos
- macOS (chip Apple)
- Docker Desktop
- kubectl, Minikube
- VS Code

## Instalación de Docker Compose v2 (si no existe)
```bash
docker compose version || true
# Si falla, instalar plugin:
mkdir -p ~/.docker/cli-plugins
ARCH=$(uname -m)
curl -L https://github.com/docker/compose/releases/download/v2.27.0/docker-compose-darwin-aarch64 -o ~/.docker/cli-plugins/docker-compose
chmod +x ~/.docker/cli-plugins/docker-compose
docker compose version
```

## Ejecutar local con Docker Compose
Validar el YAML y levantar servicios:
```bash
cd metrics-alerts-app
docker compose -f docker-compose.yaml config
docker compose -f docker-compose.yaml up --build
```

Endpoints:
- App: <http://localhost:5000>
- Prometheus: <http://localhost:9090/targets>
- Grafana: <http://localhost:3000> (user: `admin`, pass: `admin`)

## Probar
- `curl http://localhost:5000/` → `{"message":"Metrics Alerts App is running!"}`
- `curl http://localhost:5000/metrics` → métricas
- En Prometheus `/targets` debe estar **UP** el job `flask-app`
- En Grafana verás el dashboard **Metrics Alerts App** con CPU y memoria

## Despliegue en Minikube
Construir la imagen local y aplicar manifiestos:
```bash
cd metrics-alerts-app
eval $(minikube docker-env)
docker build -t metrics-alerts-app .
kubectl apply -f manifests/
kubectl get pods
kubectl port-forward svc/metrics-alerts-service 5000:5000
# Verifica:
curl http://localhost:5000/
curl http://localhost:5000/metrics
```

### Prometheus en Kubernetes
Este repo asume **Prometheus Operator** y crea un **ServiceMonitor** que selecciona el `Service` de la app (puerto `http`, path `/metrics`, intervalo `5s`). Debes tener un release del operador (`kube-prometheus-stack`) instalado (el label `release: prometheus` del ServiceMonitor debe coincidir con tu instalación).

Si **no** usas Prometheus Operator, reemplaza `manifests/prometheus.yaml` por scraping plano y despliega Prometheus con Helm:
```bash
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm install prometheus prometheus-community/prometheus
# En lugar del ServiceMonitor, añade una entrada scrape_configs que apunte al ClusterIP de metrics-alerts-service:5000
```

## Estructura
```
metrics-alerts-app/
├── app/
│   ├── __init__.py
│   ├── main.py
│   └── metrics.py
├── Dockerfile
├── requirements.txt
├── docker-compose.yaml
├── prometheus.yaml
├── grafana-provisioning/
│   ├── datasources/
│   │   └── datasource.yaml
│   └── dashboards/
│       ├── dashboard.yaml
│       └── dashboard.json
├── manifests/
│   ├── deployment.yaml
│   ├── service.yaml
│   ├── prometheus.yaml
│   ├── grafana.yaml
│   └── alertmanager.yaml
├── docs/
│   └── README.md
├── LICENSE
└── CONTRIBUTING.md
```
#Kubernetes Alerts (Prometheus + Alertmanager)
Deployed kube-prometheus-stack via Helm (namespace: monitoring).
Added `ServiceMonitor` for app metrics scraping.
Added `PrometheusRule` for:
**HighCPUUsage** (app_cpu_percent > 80%)
**HighMemoryUsage** (app_memory_percent > 85%)
Verified Prometheus at http://localhost:9090/alerts
Verified Alertmanager at http://localhost:9093

## Notes
- El target de Prometheus en Docker apunta a `host.docker.internal:5000` para acceder al contenedor `app` via host.
