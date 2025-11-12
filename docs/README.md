# Metrics Alerts App

## Overview

**metrics‑alerts‑app** is a lightweight Python/Flask application that demonstrates how to expose and monitor application metrics using **Prometheus**, **Grafana**, and **Kubernetes**.  
It exposes two HTTP endpoints:

- `/` → Returns a simple JSON message confirming that the app is running.
- `/metrics` → Exposes CPU and memory usage metrics in Prometheus format, generated via `prometheus_client` and `psutil`.

This project integrates **Docker Compose** for local testing and **Kubernetes manifests** for deployment with the **Prometheus Operator**, **Grafana**, and **Alertmanager**.

---

## Requirements

- macOS (Apple Silicon or Intel)
- Docker Desktop
- kubectl and Minikube
- Visual Studio Code

---

## Run Locally (Docker Compose)

Validate and start the stack:

```bash
cd metrics-alerts-app
docker compose -f docker-compose.yaml config
docker compose -f docker-compose.yaml up --build
```

**Endpoints:**

- Flask App → http://localhost:5000  
- Prometheus → http://localhost:9090/targets  
- Grafana → http://localhost:3000 (user: `admin`, pass: `admin`)

**Quick test:**

```bash
curl http://localhost:5000/
curl http://localhost:5000/metrics
```

You should see metrics and the Flask app status message.

---

## Kubernetes Deployment (Minikube)

Build and deploy inside Minikube:

```bash
eval $(minikube docker-env)
docker build -t metrics-alerts-app .
kubectl apply -f manifests/
kubectl get pods
kubectl port-forward svc/metrics-alerts-service 5000:5000
```

Then verify:

```bash
curl http://localhost:5000/
curl http://localhost:5000/metrics
```

---

## Prometheus Integration

If you’re using **Prometheus Operator (kube-prometheus-stack)**, this repo includes a `ServiceMonitor` that scrapes the Flask app automatically.  
Ensure that the label `release: prometheus` matches your Helm installation.

If you’re using standalone Prometheus, replace it with a flat scrape configuration defined in `manifests/prometheus.yaml`:

```bash
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm install prometheus prometheus-community/prometheus
```

---

## Project Structure

```
metrics-alerts-app/
├── app/
│   ├── __init__.py
│   ├── main.py
│   └── metrics.py
├── manifests/
│   ├── deployment.yaml
│   ├── service.yaml
│   ├── prometheus.yaml
│   ├── prometheus-rule.yaml
│   ├── grafana.yaml
│   └── alertmanager.yaml
│   └── alertmanager-gmail.yaml
├── grafana-provisioning/
│   ├── datasources/
│   │   └── datasource.yaml
│   └── dashboards/
│       ├── dashboard.yaml
│       └── dashboard.json
├── configs/
│   ├── prometheus_alerts.json
│   ├── alertmanager_alerts.json
│   ├── alerts_status.txt
│   └── README.md
├── scripts/
│   ├── fix-prometheus.sh
│   ├── trigger_alert.sh
│   └── README.md
├── Dockerfile
├── docker-compose.yaml
├── requirements.txt
├── README.md
└── LICENSE

```

---

## Alerts Configuration

Custom alerts (`PrometheusRule`) include:

- **HighCPUUsage:** triggers if `app_cpu_percent > 80%`
- **HighMemoryUsage:** triggers if `app_memory_percent > 85%`

These are visible under the **“Alerts”** tab in Prometheus and in the **Alertmanager** UI.

---
#Email Alerts (Gmail Integration)

This setup includes a working email notification system integrated with Alertmanager and Gmail SMTP.
	•	Each alert (e.g., HighCPUUsage, HighMemoryUsage, and Watchdog) triggers a custom HTML email.
	•	Emails are sent automatically to the configured recipient (e.g., Kevin.hs1811@gmail.com).
	•	SMTP credentials are stored securely as a Kubernetes Secret:
 
 ```
kubectl create secret generic alertmanager-prometheus-kube-prometheus-alertmanager \
  --from-file=alertmanager.yaml=manifests/alertmanager-gmail.yaml \
  -n monitoring


 ```

## Notes

- Prometheus scrapes the Flask app using `host.docker.internal:5000` when running locally.
- Tested with **Prometheus Operator 79.4.1** and **Grafana 11.4.0**.

---

## Author

Developed by *Kevin Hernández Salazar*  
IBM – Remote Technical Support Engineer
