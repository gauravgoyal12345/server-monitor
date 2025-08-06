#!/bin/bash

source "$(dirname "$0")/.env"

TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

# Capture metrics
cpu=$(top -bn1 | grep "Cpu(s)" | awk '{print 100 - $8}')
mem=$(free | awk '/Mem/ {printf("%.2f", $3/$2 * 100)}')
disk=$(df / | awk 'END{print $5}' | sed 's/%//')

# Insert server if not already exists
mysql -h "$DB_HOST" -u "$DB_USER" -p"$DB_PASS" "$DB_NAME" -e "
INSERT IGNORE INTO servers (hostname, ip_address, location)
VALUES ('$HOSTNAME', '$IP_ADDRESS', '$LOCATION');
"

# Get server_id
server_id=$(mysql -N -h "$DB_HOST" -u "$DB_USER" -p"$DB_PASS" "$DB_NAME" -e \
"SELECT server_id FROM servers WHERE hostname = '$HOSTNAME';")

# Validate server_id
if [ -z "$server_id" ]; then
  echo "[$TIMESTAMP] Error: Failed to retrieve server_id for hostname '$HOSTNAME'"
  exit 1
fi

# Insert metric timestamp
mysql -h "$DB_HOST" -u "$DB_USER" -p"$DB_PASS" "$DB_NAME" -e "
INSERT INTO metrics (server_id) VALUES ($server_id);
"

# Get metric_id
metric_id=$(mysql -N -h "$DB_HOST" -u "$DB_USER" -p"$DB_PASS" "$DB_NAME" -e \
"SELECT metric_id FROM metrics ORDER BY metric_id DESC LIMIT 1;")

# Validate metric_id
if [ -z "$metric_id" ]; then
  echo "[$TIMESTAMP] Error: Failed to retrieve metric_id"
  exit 1
fi

# Insert metric values
mysql -h "$DB_HOST" -u "$DB_USER" -p"$DB_PASS" "$DB_NAME" -e "
INSERT INTO cpu_usage (metric_id, usage_percent) VALUES ($metric_id, $cpu);
INSERT INTO memory_usage (metric_id, usage_percent) VALUES ($metric_id, $mem);
INSERT INTO disk_usage (metric_id, usage_percent, mount_point) VALUES ($metric_id, $disk, '/');
"

# Final echo with correct lowercase variables
echo "[$TIMESTAMP] System stats collected: CPU=${cpu}%, MEM=${mem}%, DISK=${disk}%"
