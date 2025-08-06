FROM python:3.10-slim

# Prevent interactive prompts
ENV DEBIAN_FRONTEND=noninteractive

# Update and install dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    cron \
    bash \
    curl \
    procps \
    iputils-ping \
    net-tools \
    default-mysql-client \
 && apt-get clean && rm -rf /var/lib/apt/lists/*

# Set workdir and copy project files
WORKDIR /app
COPY check_alerts.py collect_stats.sh requirements.txt cronjob ./
COPY .env .

# Install Python dependencies
RUN pip install --no-cache-dir -r requirements.txt

# Make the shell script executable
RUN chmod +x collect_stats.sh

# Set up cron job
COPY cronjob /etc/cron.d/server-monitor-cron
RUN chmod 0644 /etc/cron.d/server-monitor-cron && \
    crontab /etc/cron.d/server-monitor-cron

# Start cron in foreground
CMD ["cron", "-f"]
