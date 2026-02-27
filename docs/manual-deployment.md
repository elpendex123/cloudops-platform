# Manual Deployment Guide

Step-by-step instructions for building and deploying the local environment by hand.

## Prerequisites

- Docker and Docker Compose installed
- Git installed
- Java 17 (optional, for local development without Docker)

## Step 1: Clone the Repository

```bash
git clone git@github.com:elpendex123/cloudops-platform.git
cd cloudops-platform
```

## Step 2: Build and Start All Services

```bash
docker-compose up -d --build
```

This will:
- Build the Spring Boot app image (multi-stage Dockerfile)
- Start MySQL container
- Start the app container (waits for MySQL to be healthy)
- Start Prometheus
- Start Grafana

## Step 3: Verify Services Are Running

```bash
docker ps --filter "name=cloudops"
```

Expected output shows 4 containers running:
- `cloudops-app`
- `cloudops-mysql`
- `cloudops-prometheus`
- `cloudops-grafana`

## Step 4: Verify Application Health

```bash
curl http://localhost:8081/actuator/health
```

Expected response:
```json
{"status":"UP","components":{"db":{"status":"UP",...}}}
```

## Step 5: Test API Endpoints

List all tasks:
```bash
curl http://localhost:8081/tasks | jq 'length'
# Should return: 100
```

Get a single task:
```bash
curl http://localhost:8081/tasks/1 | jq
```

Create a new task:
```bash
curl -X POST http://localhost:8081/tasks \
  -H "Content-Type: application/json" \
  -d '{"title":"New Task","description":"Test task","assignee":"Test User"}'
```

## Step 6: Set Up Prometheus

1. Open http://localhost:9090
2. Go to **Status** -> **Targets**
3. Verify `spring-app` target shows state "UP"

Test a query:
```
http_server_requests_seconds_count
```

## Step 7: Set Up Grafana

1. Open http://localhost:3000
2. Login: `admin` / `admin`
3. Skip or set new password

### Add Prometheus Data Source:
1. Menu -> **Connections** -> **Data sources**
2. **Add data source** -> **Prometheus**
3. URL: `http://prometheus:9090`
4. Click **Save & test**

### Create Dashboard:
1. Menu -> **Dashboards** -> **New** -> **New dashboard**
2. **Add visualization**
3. Select **Prometheus**
4. Switch to **Code** mode
5. Enter query: `rate(http_server_requests_seconds_count{uri="/tasks"}[1m])`
6. Set title: "Requests per Second"
7. Click **Apply**
8. Save dashboard as "CloudOps Overview"

### Useful Queries:
| Metric | Query |
|--------|-------|
| Request Rate | `rate(http_server_requests_seconds_count[1m])` |
| JVM Heap Used | `jvm_memory_used_bytes{area="heap"}` |
| Active DB Connections | `hikaricp_connections_active` |
| Live Threads | `jvm_threads_live_threads` |

## Step 8: Stop All Services

```bash
docker-compose down
```

To also remove data volumes:
```bash
docker-compose down -v
```

## Service URLs

| Service | URL | Credentials |
|---------|-----|-------------|
| Application | http://localhost:8081 | - |
| Prometheus | http://localhost:9090 | - |
| Grafana | http://localhost:3000 | admin / admin |
| MySQL | localhost:3307 | root / password |

## Troubleshooting

### App won't start
Check MySQL is healthy first:
```bash
docker logs cloudops-mysql
```

### Metrics not appearing in Prometheus
Verify the app exposes metrics:
```bash
curl http://localhost:8081/actuator/prometheus | head -20
```

### Grafana can't connect to Prometheus
Make sure to use `http://prometheus:9090` (Docker network hostname), not `localhost`.
