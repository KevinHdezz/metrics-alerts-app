import threading
import time
from flask import Flask, jsonify, Response
from prometheus_client import generate_latest, CONTENT_TYPE_LATEST
from .metrics import collect_metrics, init_metrics

# Create Flask app
app = Flask(__name__)

# Initialize Prometheus metrics objects
init_metrics()

def metrics_loop():
    """Background thread that periodically collects system metrics."""
    while True:
        # Update custom Prometheus metrics
        collect_metrics()
        time.sleep(5)

# Start background thread for metrics collection
thread = threading.Thread(target=metrics_loop, daemon=True)
thread.start()

@app.route("/")
def index():
    """Basic health endpoint returning a simple JSON payload."""
    return jsonify({"message": "Metrics Alerts App is running!"})

@app.route("/metrics")
def metrics():
    """Expose Prometheus metrics for scraping."""
    data = generate_latest()
    return Response(data, mimetype=CONTENT_TYPE_LATEST)

if __name__ == "__main__":
    # Run the Flask development server for local use
    app.run(host="0.0.0.0", port=5000)
