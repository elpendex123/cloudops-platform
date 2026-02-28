# Phase 1-2: Command Line Reference

## Overview

This document logs all command line operations performed during Phase 1 (Spring Boot App) and Phase 2 (Dockerfile).

**Git Tag:** `local-stack-dockerfile`

---

## Phase 1: Spring Boot Application

### Project Initialization

```bash
# Create project directory
mkdir -p cloudops-platform/app
cd cloudops-platform

# Initialize git repository
git init
```

**Purpose:** Set up the project structure and version control.

**Expected Output:** Git repository initialized message.

---

### Maven Build Commands

```bash
# Navigate to app directory
cd app

# Clean and build the project
mvn clean package

# Run tests only
mvn test

# Skip tests during build (for quick iterations)
mvn clean package -DskipTests
```

**Purpose:**
- `clean package` - Compiles code, runs tests, creates JAR file
- `test` - Runs unit tests only
- `-DskipTests` - Builds without running tests (faster)

**Expected Output:**
```
[INFO] BUILD SUCCESS
[INFO] ------------------------------------------------------------------------
[INFO] Total time:  X.XXX s
```

**Output Location:** `app/target/cloudops-platform-0.0.1-SNAPSHOT.jar`

---

### Running the Application Locally

```bash
# Run with Maven (development mode)
mvn spring-boot:run

# Or run the JAR directly
java -jar target/cloudops-platform-0.0.1-SNAPSHOT.jar
```

**Purpose:** Start the Spring Boot application for local testing.

**Expected Output:**
```
Started CloudopsPlatformApplication in X.XXX seconds
```

**Verification:**
```bash
# Test health endpoint
curl http://localhost:8080/actuator/health

# Expected output
{"status":"UP"}
```

---

### Docker Compose - Local Stack

```bash
# Start the full local stack (MySQL + App)
docker-compose up -d

# View running containers
docker-compose ps

# View logs
docker-compose logs -f

# View logs for specific service
docker-compose logs -f app
docker-compose logs -f mysql

# Stop all services
docker-compose down

# Stop and remove volumes (clean slate)
docker-compose down -v
```

**Purpose:**
- `up -d` - Start containers in detached mode (background)
- `ps` - List running containers and their status
- `logs -f` - Follow log output in real-time
- `down` - Stop and remove containers
- `down -v` - Also remove volumes (deletes database data)

**Expected Output for `docker-compose ps`:**
```
NAME                    STATUS    PORTS
cloudops-mysql          Up        0.0.0.0:3306->3306/tcp
cloudops-app            Up        0.0.0.0:8080->8080/tcp
```

---

### Testing REST Endpoints

```bash
# List all tasks
curl http://localhost:8080/tasks

# Get a specific task
curl http://localhost:8080/tasks/1

# Create a new task
curl -X POST http://localhost:8080/tasks \
  -H "Content-Type: application/json" \
  -d '{"title": "Test Task", "description": "Testing the API", "assignee": "Developer"}'

# Update a task
curl -X PUT http://localhost:8080/tasks/1 \
  -H "Content-Type: application/json" \
  -d '{"title": "Updated Task", "description": "Updated description", "assignee": "Developer"}'

# Delete a task
curl -X DELETE http://localhost:8080/tasks/1

# Health check
curl http://localhost:8080/actuator/health
```

**Purpose:** Verify all CRUD operations work correctly.

**Expected Output for `GET /tasks`:**
```json
[
  {"id": 1, "title": "Task 1", "description": "...", "assignee": "...", "createdDate": "..."},
  {"id": 2, "title": "Task 2", "description": "...", "assignee": "...", "createdDate": "..."},
  ...
]
```
(100 seeded tasks from data.sql)

---

### MySQL Database Verification

```bash
# Connect to MySQL container
docker exec -it cloudops-mysql mysql -u cloudops -pcloudops123 cloudops_db

# Or using docker-compose
docker-compose exec mysql mysql -u cloudops -pcloudops123 cloudops_db
```

**MySQL Commands Inside Container:**
```sql
-- Show tables
SHOW TABLES;

-- Count tasks
SELECT COUNT(*) FROM task;

-- View sample data
SELECT * FROM task LIMIT 5;

-- Describe table structure
DESCRIBE task;
```

**Expected Output for `COUNT(*)`:**
```
+----------+
| COUNT(*) |
+----------+
|      100 |
+----------+
```

---

## Phase 2: Dockerfile

### Building Docker Image

```bash
# Build the Docker image
docker build -t cloudops-platform:latest ./app

# Build with a specific tag
docker build -t cloudops-platform:v1.0.0 ./app

# Build with no cache (fresh build)
docker build --no-cache -t cloudops-platform:latest ./app
```

**Purpose:** Create a container image from the Dockerfile.

**Expected Output:**
```
Successfully built <image-id>
Successfully tagged cloudops-platform:latest
```

---

### Viewing Docker Images

```bash
# List all images
docker images

# Filter by name
docker images | grep cloudops

# Show image details
docker inspect cloudops-platform:latest
```

**Purpose:** Verify the image was built correctly.

**Expected Output:**
```
REPOSITORY          TAG       IMAGE ID       CREATED          SIZE
cloudops-platform   latest    abc123def456   10 seconds ago   ~300MB
```

---

### Running Container Standalone

```bash
# Run container (requires MySQL to be running)
docker run -d \
  --name cloudops-app-test \
  -p 8080:8080 \
  -e SPRING_DATASOURCE_URL=jdbc:mysql://host.docker.internal:3306/cloudops_db \
  -e SPRING_DATASOURCE_USERNAME=cloudops \
  -e SPRING_DATASOURCE_PASSWORD=cloudops123 \
  cloudops-platform:latest

# View container logs
docker logs -f cloudops-app-test

# Stop container
docker stop cloudops-app-test

# Remove container
docker rm cloudops-app-test
```

**Purpose:** Test the Docker image independently.

**Note:** `host.docker.internal` allows container to reach host machine's MySQL. On Linux, may need `--network host` or use Docker network.

---

### Docker Cleanup Commands

```bash
# Remove stopped containers
docker container prune

# Remove unused images
docker image prune

# Remove all unused resources
docker system prune

# Remove specific image
docker rmi cloudops-platform:latest

# Force remove (if container is using it)
docker rmi -f cloudops-platform:latest
```

**Purpose:** Clean up disk space and old images.

---

## Git Operations

### Creating the Phase 1-2 Tag

```bash
# View current status
git status

# Add all files
git add .

# Commit
git commit -m "Complete Phase 1-2: Spring Boot app with Dockerfile"

# Create annotated tag
git tag -a local-stack-dockerfile -m "Phase 1-2 complete: Local development stack with Spring Boot and Docker"

# Push commits
git push origin master

# Push tag
git push origin local-stack-dockerfile

# Verify tag
git tag -l
git show local-stack-dockerfile
```

**Purpose:** Create a checkpoint before moving to AWS/EKS infrastructure.

**Expected Output for `git tag -l`:**
```
local-stack-dockerfile
```

---

## Troubleshooting Commands

### Check Port Usage

```bash
# Check if port 8080 is in use
lsof -i :8080
netstat -tlnp | grep 8080

# Check if port 3306 is in use
lsof -i :3306
netstat -tlnp | grep 3306
```

**Purpose:** Debug port conflicts.

---

### Check Docker Logs for Errors

```bash
# View last 100 lines of app logs
docker-compose logs --tail=100 app

# View MySQL logs for startup issues
docker-compose logs mysql | grep -i error

# Check container health
docker inspect --format='{{.State.Health.Status}}' cloudops-app
```

**Purpose:** Diagnose container startup failures.

---

### Java/Maven Diagnostics

```bash
# Check Java version
java -version

# Check Maven version
mvn -version

# Check for dependency issues
mvn dependency:tree

# Force update dependencies
mvn clean install -U
```

**Expected Java Version:** 17.x.x
**Expected Maven Version:** 3.x.x

---

## Summary

| Phase | Key Commands | Verification |
|-------|--------------|--------------|
| 1 | `mvn clean package`, `docker-compose up -d` | `curl localhost:8080/tasks` returns 100 tasks |
| 2 | `docker build -t cloudops-platform:latest ./app` | `docker images` shows image |

**Phase 1-2 Complete When:**
- [x] `docker-compose up -d` starts MySQL and app
- [x] `curl localhost:8080/actuator/health` returns `{"status":"UP"}`
- [x] `curl localhost:8080/tasks` returns 100 seeded tasks
- [x] Docker image builds successfully
- [x] Git tag `local-stack-dockerfile` created and pushed
