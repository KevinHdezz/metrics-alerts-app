import psutil
from prometheus_client import Gauge, Counter

# Global metric objects
CPU_PERCENT = None
MEMORY_PERCENT = None
COLLECTION_COUNT = None

def init_metrics():
    """Create Prometheus metrics (Gauges and Counters)."""
    global CPU_PERCENT, MEMORY_PERCENT, COLLECTION_COUNT
    CPU_PERCENT = Gauge("app_cpu_percent", "CPU utilization percent as seen by psutil")
    MEMORY_PERCENT = Gauge("app_memory_percent", "Memory utilization percent as seen by psutil")
    COLLECTION_COUNT = Counter("app_collection_total", "Number of metric collection cycles executed")

def collect_metrics():
    """Update metric values using psutil system measurements."""
    cpu = psutil.cpu_percent(interval=None)
    mem = psutil.virtual_memory().percent
    CPU_PERCENT.set(cpu)
    MEMORY_PERCENT.set(mem)
    COLLECTION_COUNT.inc()
