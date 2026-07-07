# Port Reference

This project runs the `grafana-observe-stack` observability stack in Minikube. Pod IPs such as `10.244.x.x` are internal to Kubernetes, so use `kubectl port-forward`, `minikube service`, or NodePort to access services from a browser on Windows.

## Quick Start

Start all local browser ports in the background:

```sh
sh port-forward.sh
```

Check or stop them:

```sh
sh port-forward.sh status
sh port-forward.sh stop
```

Port-forward logs are written to:

```text
.port-forward/logs/
```

## Localhost Ports

These are the ports created by `port-forward.sh`.

| Local URL | Service | Kubernetes target | Purpose | Browser use |
| --- | --- | --- | --- | --- |
| `http://localhost:3000` | `grafana` | `svc/grafana 3000:3000` | Grafana UI for dashboards, Explore, datasources | Yes |
| `http://localhost:9090` | `prometheus` | `svc/prometheus 9090:9090` | Prometheus UI and PromQL queries | Yes |
| `http://localhost:8080/metrics` | `shoehub` | `svc/shoehub 8080:8080` | ShoeHub sample application(https://github.com/aussiearef/ShoeHubV2) | Yes |
| `http://localhost:3100/ready` | `loki` | `svc/loki 3100:3100` | Loki HTTP API for logs | API endpoint |
| `http://localhost:3200/ready` | `tempo` | `svc/tempo 3200:3200` | Tempo HTTP API for traces | API endpoint |
| `http://localhost:9009` | `mimir` | `svc/mimir 9009:9009` | Mimir HTTP API for metrics backend | API endpoint |

Note: if `svc/mimir` does not exist, `port-forward.sh` skips Mimir and continues starting the other services.

## Main Browser Entry Points

Grafana:

```text
http://localhost:3000
```

Default login:

```text
username: admin
password: admin
```

Prometheus:

```text
http://localhost:9090
```

ShoeHub:

```text
http://localhost:8080
```

Loki readiness:

```text
http://localhost:3100/ready
```

Tempo readiness:

```text
http://localhost:3200/ready
```

## Useful API URLs

Loki labels:

```text
http://localhost:3100/loki/api/v1/labels
```

Loki ShoeHub app label:

```text
http://localhost:3100/loki/api/v1/label/app/values
```

Loki ShoeHub logs query:

```text
http://localhost:3100/loki/api/v1/query_range?query=%7Bapp%3D%22shoehub%22%7D&limit=10
```

Tempo ready:

```text
http://localhost:3200/ready
```

Prometheus ShoeHub metrics queries:

```text
http://localhost:9090/api/v1/query?query=shoehub_sales
http://localhost:9090/api/v1/query?query=shoehub_payments
```

## Kubernetes Service Ports

These are the service ports inside Kubernetes and their NodePorts, based on the manifests.

| Service | Type | Service port | Target port | NodePort | Meaning |
| --- | --- | ---: | ---: | ---: | --- |
| `grafana` | `NodePort` | `3000` | `3000` | `30030` | Grafana web UI |
| `prometheus` | `NodePort` | `9090` | `9090` | `30090` | Prometheus web UI and API |
| `shoehub` | `NodePort` | `8080` | `8080` | `30081` | ShoeHub sample app |
| `loki` | `NodePort` | `3100` | `3100` | `30100` | Loki HTTP API |
| `tempo` | `NodePort` | `3200` | `3200` | `30200` | Tempo HTTP API |
| `tempo` | `NodePort` | `4317` | `4317` | auto-assigned | OTLP gRPC receiver |
| `tempo` | `NodePort` | `4318` | `4318` | auto-assigned | OTLP HTTP receiver |
| `alloy` | `NodePort` | `4317` | `4317` | `30317` | Alloy OTLP gRPC receiver |
| `alloy` | `NodePort` | `4318` | `4318` | `30318` | Alloy OTLP HTTP receiver |
| `mimir` | `NodePort` | `9009` | `9009` | `30099` | Mimir HTTP API |
| `orderservice` | `ClusterIP` | `8080` | `8080` | none | Internal order service |
| `paymentservice` | `ClusterIP` | `8080` | `8080` | none | Internal payment service |

## NodePort Access

With Minikube, NodePort URLs look like this:

```text
http://$(minikube ip):<nodePort>
```

Examples:

```text
http://$(minikube ip):30030  # Grafana
http://$(minikube ip):30090  # Prometheus
http://$(minikube ip):30081  # ShoeHub
http://$(minikube ip):30100  # Loki
http://$(minikube ip):30200  # Tempo
http://$(minikube ip):30099  # Mimir
```

On Windows with Docker Desktop as the Minikube driver, `kubectl port-forward` to `localhost` is usually the most predictable browser path.

## Internal Pipeline Ports

These ports are mostly for services talking to each other inside the cluster:

| Port | Protocol | Used by | Meaning |
| ---: | --- | --- | --- |
| `4317` | OTLP gRPC | apps or collectors -> Alloy/Tempo | Trace ingestion over gRPC |
| `4318` | OTLP HTTP | apps or Alloy -> Tempo | Trace ingestion over HTTP |
| `3100` | HTTP | Grafana/Alloy -> Loki | Log query and log push API |
| `9090` | HTTP | Grafana/Tempo -> Prometheus | Metrics query and remote write receiver |
| `9009` | HTTP | Prometheus/Grafana -> Mimir | Mimir remote write and query API |
| `3200` | HTTP | Grafana -> Tempo | Trace query API |

## Common Commands

Show services:

```sh
kubectl get svc -n grafana-observe-stack
```

Show pods:

```sh
kubectl get pods -n grafana-observe-stack -o wide
```

Start port forwards:

```sh
sh port-forward.sh start
```

Stop port forwards:

```sh
sh port-forward.sh stop
```

Restart port forwards:

```sh
sh port-forward.sh restart
```
