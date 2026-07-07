# Grafana Observability Stack on Minikube

This side project is a local Kubernetes observability demo built with Grafana OSS components. It runs a sample ShoeHub microservice app and wires metrics, logs, and traces into Grafana through Prometheus, Loki, Tempo, Mimir, and Grafana Alloy.

The project is tested in this local setup:

- Windows 11
- Git Bash
- Docker Desktop
- Minikube with the Docker driver
- `kubectl`

## What This Demo Shows

- Run a small microservice app on Kubernetes.
- Scrape business metrics from ShoeHub with Prometheus.
- Send Prometheus remote-write data to Mimir.
- Receive traces with Alloy and forward them to Tempo.
- Use Alloy as a Promtail replacement to tail ShoeHub log files and push them to Loki.
- Open Grafana locally and explore metrics, logs, and traces.
- Optionally persist Tempo and Mimir data through `minikube mount`.

## Architecture

```mermaid
flowchart LR
  User[Browser] --> Grafana[Grafana]

  Stimulator[stimulator] --> ShoeHub[shoehub]
  ShoeHub --> Order[orderservice]
  ShoeHub --> Payment[paymentservice]

  Prometheus[Prometheus] --> Mimir[Mimir]
  Grafana --> Prometheus
  Grafana --> Loki[Loki]
  Grafana --> Tempo[Tempo]
  Grafana --> Mimir

  ShoeHub -- metrics --> Prometheus
  ShoeHub -- log file on /data/shoehub-logs --> Alloy[Grafana Alloy]
  ShoeHub -- OTLP traces --> Alloy
  Alloy -- logs --> Loki
  Alloy -- traces --> Tempo
  Tempo -- generated metrics --> Prometheus
```

## Project Structure

```text
.
|-- k8s/
|   |-- alloy.yaml
|   |-- apps.yaml
|   |-- grafana.yaml
|   |-- loki.yaml
|   |-- mimir.yaml
|   |-- prometheus.yaml
|   `-- tempo.yaml
|-- resource/
|   |-- alloy/config.alloy
|   |-- grafana/
|   |   |-- dashboards/ShoeHub_Dashboard.json
|   |   `-- provisioning/
|   |-- mimir/config.yaml
|   |-- prometheus/prometheus.yml
|   `-- tempo/tempo.yml
|-- configmaps.sh
|-- down_config_file.sh
|-- mount-mimir-data.sh
|-- mount-tempo-data.sh
|-- namespace.yaml
|-- port-forward.sh
`-- port-readme.md
```

## Prerequisites

Install these first:

- Docker Desktop
- Minikube
- kubectl
- Git Bash

Start Minikube with Docker Desktop as the driver:

```sh
minikube start --driver=docker
```

Check that Kubernetes is reachable:

```sh
kubectl get nodes
```

## Quick Start

Create the namespace:

```sh
kubectl apply -f namespace.yaml
```

Create or update ConfigMaps from local config files:

```sh
sh configmaps.sh
```

Apply the stack:

```sh
kubectl apply -f k8s/tempo.yaml
kubectl apply -f k8s/prometheus.yaml
kubectl apply -f k8s/mimir.yaml
kubectl apply -f k8s/loki.yaml
kubectl apply -f k8s/alloy.yaml
kubectl apply -f k8s/grafana.yaml
kubectl apply -f k8s/apps.yaml
```

Check pod status:

```sh
kubectl get pods -n grafana-observe-stack -o wide
```

Expected result:

```text
alloy            1/1 Running
grafana          1/1 Running
loki             1/1 Running
mimir            1/1 Running
prometheus       1/1 Running
tempo            1/1 Running
shoehub          1/1 Running
orderservice     1/1 Running
paymentservice   1/1 Running
stimulator       1/1 Running
```

## Access From Browser

The most reliable option on Windows + Docker Desktop driver is `kubectl port-forward` to `localhost`.

Start all port forwards in the background:

```sh
sh port-forward.sh
```

Then open:

| Service | URL | Purpose |
| --- | --- | --- |
| Grafana | `http://localhost:3000` | Dashboards and Explore |
| Prometheus | `http://localhost:9090` | PromQL and scrape targets |
| ShoeHub | `http://localhost:8080` | Sample app |
| Loki | `http://localhost:3100/ready` | Logs API readiness |
| Tempo | `http://localhost:3200/ready` | Traces API readiness |
| Mimir | `http://localhost:9009` | Metrics backend API |

Manage background port forwards:

```sh
sh port-forward.sh status
sh port-forward.sh stop
sh port-forward.sh restart
```

See [port-readme.md](./port-readme.md) for a full port reference.

## Grafana Login

Open:

```text
http://localhost:3000
```

Default credentials:

```text
username: admin
password: admin
```

After login, use Grafana Explore:

- Prometheus: query `shoehub_sales` or `shoehub_payments`
- Loki: query `{app="shoehub"}`
- Tempo: search traces from the Tempo datasource

## Useful Checks

Check all services:

```sh
kubectl get svc -n grafana-observe-stack
```

Check Alloy logs:

```sh
kubectl logs deploy/alloy -n grafana-observe-stack --tail=100
```

Check Tempo readiness:

```sh
kubectl -n grafana-observe-stack exec deploy/grafana -- wget -qO- http://tempo:3200/ready
```

Check Loki labels:

```sh
kubectl -n grafana-observe-stack exec deploy/grafana -- wget -qO- "http://loki:3100/loki/api/v1/labels"
```

Check Loki ShoeHub logs:

```sh
kubectl -n grafana-observe-stack exec deploy/grafana -- wget -qO- "http://loki:3100/loki/api/v1/query_range?query=%7Bapp%3D%22shoehub%22%7D&limit=10"
```

Check Prometheus metrics:

```sh
kubectl -n grafana-observe-stack exec deploy/grafana -- wget -qO- "http://prometheus:9090/api/v1/query?query=shoehub_sales"
kubectl -n grafana-observe-stack exec deploy/grafana -- wget -qO- "http://prometheus:9090/api/v1/query?query=shoehub_payments"
```

## Persistent Local Data

By default, normal Kubernetes `emptyDir` data disappears when a Pod is recreated. This project changes Tempo and Mimir to use Minikube node `hostPath` volumes:

| Component | Container path | Minikube node path | Local folder |
| --- | --- | --- | --- |
| Tempo | `/var/tempo` | `/data/tempo` | `tempo-data/` |
| Mimir | `/var/mimir` | `/data/mimir` | `mimir-data/` |

To map the Minikube node paths back to your Windows project folders, run these in separate Git Bash terminals and keep them open while the stack is running.

Terminal 1:

```sh
sh mount-tempo-data.sh
```

Terminal 2:

```sh
sh mount-mimir-data.sh
```

Then restart the workloads:

```sh
kubectl rollout restart deploy/tempo deploy/mimir -n grafana-observe-stack
```

Verify inside the containers:

```sh
kubectl exec -n grafana-observe-stack deploy/tempo -- ls -la /var/tempo
kubectl exec -n grafana-observe-stack deploy/mimir -- ls -la /var/mimir
```

Important: if the mount scripts are not running, Tempo and Mimir still write to the Minikube node paths, but the data will not be synced to the local `tempo-data/` and `mimir-data/` folders.

## ConfigMaps

The stack reads several local config files through Kubernetes ConfigMaps. If you edit any file under `resource/`, recreate the related ConfigMap and restart the corresponding Deployment.

Recreate all ConfigMaps:

```sh
sh configmaps.sh
```

Restart common components:

```sh
kubectl rollout restart deploy/tempo deploy/alloy deploy/prometheus deploy/mimir deploy/grafana -n grafana-observe-stack
```

For focused updates:

```sh
kubectl -n grafana-observe-stack create configmap tempo-config \
  --from-file=tempo.yml=./resource/tempo/tempo.yml \
  --dry-run=client -o yaml | kubectl apply -f -

kubectl -n grafana-observe-stack create configmap alloy-config \
  --from-file=config.alloy=./resource/alloy/config.alloy \
  --dry-run=client -o yaml | kubectl apply -f -

kubectl rollout restart deploy/tempo deploy/alloy -n grafana-observe-stack
```

## Grafana Dashboard

The exported ShoeHub dashboard is stored at:

```text
resource/grafana/dashboards/ShoeHub_Dashboard.json
```

You can import it manually in Grafana:

```text
Dashboards -> New -> Import -> Upload JSON file
```

The provisioning files are included under `resource/grafana/provisioning/`. If you want fully automatic dashboard provisioning, mount the dashboard JSON into the Grafana container at the path configured in:

```text
resource/grafana/provisioning/dashboards/dashboards.yml
```

## Clean Up

Stop local port forwards:

```sh
sh port-forward.sh stop
```

Delete the whole demo namespace:

```sh
kubectl delete namespace grafana-observe-stack
```

This removes all Kubernetes resources in the namespace. Data stored only in Pods or `emptyDir` volumes will be deleted. Data written through `minikube mount` may remain in local folders such as `tempo-data/` and `mimir-data/`.

## Troubleshooting

Tempo config error:

```text
field compactor not found in type app.Config
```

This happens when an older Tempo config is used with `grafana/tempo:latest`. The current `resource/tempo/tempo.yml` removes the old top-level `compactor` block and exposes OTLP on `4317` and `4318`.

Alloy cannot send traces:

```text
connection refused tempo:4318
```

Check that Tempo is running and that `svc/tempo` exposes port `4318`:

```sh
kubectl get svc tempo -n grafana-observe-stack
kubectl logs deploy/tempo -n grafana-observe-stack --tail=100
```

No ShoeHub logs in Loki:

```sh
kubectl logs deploy/alloy -n grafana-observe-stack --tail=100
kubectl exec -n grafana-observe-stack deploy/grafana -- wget -qO- "http://loki:3100/loki/api/v1/label/app/values"
```

If Alloy is working, the `app` label should include:

```text
shoehub
```

Port already in use:

```sh
sh port-forward.sh stop
sh port-forward.sh start
```

Or edit `port-forward.sh` and change the local port mapping.

## Notes

- This is a local demo project, not a production-ready Kubernetes deployment.
- Images currently use `latest` tags for convenience. For reproducible demos, pin explicit versions.
- `hostPath` and `minikube mount` are useful for local development, but use PVCs or object storage for real deployments.
