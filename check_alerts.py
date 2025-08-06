import os
import mysql.connector
from datetime import datetime, timedelta
from dotenv import load_dotenv

# Load environment variables from .env
load_dotenv()

# Define thresholds
THRESHOLDS = {
    "cpu_usage": 80.0,
    "memory_usage": 85.0,
    "disk_usage": 90.0
}

try:
    # Establish DB connection
    db = mysql.connector.connect(
        host=os.getenv("DB_HOST"),
        user=os.getenv("DB_USER"),
        password=os.getenv("DB_PASS"),
        database=os.getenv("DB_NAME")
    )
    cursor = db.cursor()

    # Time window: last 5 minutes
    current_time = datetime.now()
    time_limit = current_time - timedelta(minutes=5)

    # Get metrics in the last 5 minutes
    cursor.execute("""
        SELECT m.metric_id, s.hostname, m.timestamp
        FROM metrics m
        JOIN servers s ON m.server_id = s.server_id
        WHERE m.timestamp >= %s
    """, (time_limit,))
    recent_metrics = cursor.fetchall()

    print(current_time)
    print()
    
    for metric_id, hostname, timestamp in recent_metrics:
        alerts = []

        # CPU usage
        cursor.execute("SELECT usage_percent FROM cpu_usage WHERE metric_id = %s", (metric_id,))
        cpu_row = cursor.fetchone()
        if cpu_row and cpu_row[0] > THRESHOLDS["cpu_usage"]:
            alerts.append(f"⚠️ High CPU Usage: {cpu_row[0]:.2f}%")

        # Memory usage
        cursor.execute("SELECT usage_percent FROM memory_usage WHERE metric_id = %s", (metric_id,))
        mem_row = cursor.fetchone()
        if mem_row and mem_row[0] > THRESHOLDS["memory_usage"]:
            alerts.append(f"⚠️ High Memory Usage: {mem_row[0]:.2f}%")

        # Disk usage (could have multiple mounts)
        cursor.execute("SELECT usage_percent, mount_point FROM disk_usage WHERE metric_id = %s", (metric_id,))
        disk_rows = cursor.fetchall()
        for usage, mount in disk_rows:
            if usage > THRESHOLDS["disk_usage"]:
                alerts.append(f"⚠️ High Disk Usage on '{mount}': {usage:.2f}%")

        # Print alerts if any
        print(timestamp)
        if alerts:
            print(f"\n🔍 Alert for '{hostname}' at {timestamp}:")
            for alert in alerts:
                print(f"{alert}")
        else:
            print(f"everything is fine.")

        print()
        
    cursor.close()
    db.close()

except mysql.connector.Error as err:
    print(f"[Error] MySQL: {err}")
except Exception as e:
    print(f"[Error] General: {e}")
