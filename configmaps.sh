#!/usr/bin/env bash
set -e

NS=grafana-observe-stack

kubectl -n $NS create configmap tempo-config \
  --from-file=tempo.yml=./resource/tempo/tempo.yml \
  --dry-run=client -o yaml | kubectl apply -f -

kubectl -n $NS create configmap prometheus-config \
  --from-file=prometheus.yml=./resource/prometheus/prometheus.yml \
  --dry-run=client -o yaml | kubectl apply -f -

kubectl -n $NS create configmap mimir-config \
  --from-file=config.yaml=./resource/mimir/config.yaml \
  --dry-run=client -o yaml | kubectl apply -f -

kubectl -n $NS create configmap alloy-config \
  --from-file=config.alloy=./resource/alloy/config.alloy \
  --dry-run=client -o yaml | kubectl apply -f -

kubectl -n $NS create configmap grafana-datasources \
  --from-file=./resource/grafana/provisioning/datasources \
  --dry-run=client -o yaml | kubectl apply -f -

kubectl -n $NS create configmap grafana-dashboard-providers \
  --from-file=./resource/grafana/provisioning/dashboards \
  --dry-run=client -o yaml | kubectl apply -f -

echo "ConfigMaps applied."
