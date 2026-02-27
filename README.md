# CloudOps Deployment Platform

A Task Management REST API built with Java 17 and Spring Boot 3, designed as a foundation for demonstrating DevOps automation practices including CI/CD pipelines, infrastructure as code, container orchestration, configuration management, and observability.

## Project Focus

The application itself is intentionally simple - a basic task tracker. The primary focus is the DevOps automation layer surrounding it:

- **CI/CD Pipelines** - Jenkins for automated builds and deployments
- **Infrastructure as Code** - Terraform for AWS resource provisioning
- **Container Orchestration** - Docker Compose (local) and AWS EKS (production)
- **Configuration Management** - Ansible for node setup and configuration
- **Observability** - Prometheus, Grafana, and CloudWatch

## Technology Stack

| Layer | Technology |
|-------|------------|
| Language | Java 17 |
| Framework | Spring Boot 3 |
| Database | MySQL 8 |
| Containers | Docker, Docker Compose |
| CI/CD | Jenkins |
| Monitoring | Prometheus, Grafana |
| Cloud | AWS (EKS, RDS, ECR) |
| IaC | Terraform |
| Config Management | Ansible |
| App Packaging | Helm |

## Quick Start (Local)

```bash
# Clone the repository
git clone git@github.com:elpendex123/cloudops-platform.git
cd cloudops-platform

# Build and start all services
docker-compose up -d --build

# Verify application is running
curl http://localhost:8081/actuator/health
```

## Services

| Service | URL | Description |
|---------|-----|-------------|
| Application | http://localhost:8081 | Spring Boot REST API |
| Prometheus | http://localhost:9090 | Metrics collection |
| Grafana | http://localhost:3000 | Metrics visualization (admin/admin) |
| MySQL | localhost:3307 | Database (root/password) |

## API Endpoints

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | /tasks | List all tasks |
| POST | /tasks | Create a task |
| GET | /tasks/{id} | Get a task |
| PUT | /tasks/{id} | Update a task |
| DELETE | /tasks/{id} | Delete a task |
| GET | /actuator/health | Health check |

## Project Structure

```
cloudops-platform/
├── app/                    # Spring Boot application
├── docker-compose.yml      # Local development stack
├── jenkins/
│   └── local/              # Local Jenkins pipelines
├── monitoring/
│   └── prometheus/         # Prometheus configuration
└── docs/                   # Project documentation
```

## Documentation

See the [docs/](docs/) directory for detailed documentation:

- [Summary](docs/summary.md) - Project progress summary
- [Manual Deployment](docs/manual-deployment.md) - Step-by-step local setup
- [Phases](docs/phases.md) - Implementation phases and status
- [Issues](docs/issues.md) - Problems encountered and solutions
- [Todo](docs/todo.md) - Remaining tasks

## License

This project is for educational and portfolio purposes.
