#!/bin/sh
# This script will backup InfluxDB
if docker exec GrafanaDB influxd backup -portable /dbbackup/; then
  echo "Backup complete"
else
  echo "Backup failed" >&2
  exit 1
fi