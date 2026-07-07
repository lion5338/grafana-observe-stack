#!/bin/bash

set -e

echo "Preparing resource folders and downloading configuration files..."

# Create all necessary resource folders
mkdir -p resource/tempo
mkdir -p resource/prometheus
mkdir -p resource/mimir
mkdir -p resource/loki/chunks
mkdir -p resource/loki/rules

mkdir -p resource/alloy
mkdir -p resource/grafana/provisioning/datasources
mkdir -p resource/grafana/provisioning/dashboards
mkdir -p resource/grafana/dashboards

# Download Tempo configuration
curl -sSL -o resource/tempo/tempo.yml https://raw.githubusercontent.com/aussiearef/grafana-udemy/main/tempo/tempo.yml

# Download Prometheus configuration
curl -sSL -o resource/prometheus/prometheus.yml https://raw.githubusercontent.com/aussiearef/grafana-udemy/main/prometheus/prometheus.yml

# Download Alloy configuration
curl -sSL -o resource/alloy/config.alloy https://raw.githubusercontent.com/aussiearef/grafana-udemy/main/alloy/config.alloy


# Download Mimir configuration
curl -sSL -o resource/mimir/config.yaml https://raw.githubusercontent.com/aussiearef/grafana-udemy/main/mimir/config.yaml

# Download Grafana dashboard and provisioning files
curl -sSL -o resource/grafana/dashboards/ShoeHub_Dashboard.json https://raw.githubusercontent.com/aussiearef/grafana-udemy/main/grafana/ShoeHub_Dashboard.json
curl -sSL -o resource/grafana/provisioning/dashboards/dashboards.yml https://raw.githubusercontent.com/aussiearef/grafana-udemy/main/grafana/dashboards.yml
curl -sSL -o resource/grafana/provisioning/datasources/datasources.yml https://raw.githubusercontent.com/aussiearef/grafana-udemy/main/grafana/datasources.yml

# Create Tempo data folders if not exist
mkdir -p tempo-data/traces
mkdir -p tempo-data/wal

# Create Mimir data folder
mkdir -p mimir-data

# Set correct permissions
chmod -R 755 resource
chmod -R 777 tempo-data
chmod -R 777 mimir-data
chmod -R 777 resource/logs/shoehub

echo "All files downloaded and permissions set."

 
