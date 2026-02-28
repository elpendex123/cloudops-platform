# EKS Testing Commands

Commands to explore, test, and experiment with your EKS cluster. Includes deploying test workloads and cleaning them up.

---

## Prerequisites

```bash
# Ensure kubectl is configured
aws eks update-kubeconfig --name cloudops-platform-dev --region us-east-1

# Verify connection
kubectl cluster-info
```

---

## Cluster Information

### Basic Info

```bash
# Cluster details
kubectl cluster-info

# API server version
kubectl version

# View current context
kubectl config current-context

# List all contexts
kubectl config get-contexts
```

### Nodes

```bash
# List nodes
kubectl get nodes

# List nodes with more details
kubectl get nodes -o wide

# Describe a specific node (get node name from above)
kubectl describe node <node-name>

# Show node resource usage (requires metrics-server)
kubectl top nodes
```

### Namespaces

```bash
# List namespaces
kubectl get namespaces

# Create a test namespace
kubectl create namespace test

# Delete a namespace (and everything in it)
kubectl delete namespace test
```

---

## View System Components

### Kube-System Pods

```bash
# List system pods
kubectl get pods -n kube-system

# List system pods with details
kubectl get pods -n kube-system -o wide

# Common system components you'll see:
# - coredns: DNS for the cluster
# - aws-node: AWS VPC CNI plugin
# - kube-proxy: Network proxy
```

### All Resources in All Namespaces

```bash
# List everything
kubectl get all -A

# List just pods everywhere
kubectl get pods -A
```

---

## Deploy Test Workloads

### Simple Nginx Deployment

```bash
# Create namespace for testing
kubectl create namespace test

# Deploy nginx
kubectl create deployment nginx-test \
  --image=nginx:alpine \
  --replicas=2 \
  -n test

# Check deployment
kubectl get deployment nginx-test -n test

# Check pods
kubectl get pods -n test

# Watch pods come up
kubectl get pods -n test -w
```

### Expose Nginx as a Service

```bash
# Create ClusterIP service (internal only)
kubectl expose deployment nginx-test \
  --port=80 \
  --target-port=80 \
  --type=ClusterIP \
  -n test

# Check service
kubectl get svc -n test

# Create LoadBalancer service (creates AWS ALB - COSTS MONEY!)
# kubectl expose deployment nginx-test \
#   --port=80 \
#   --target-port=80 \
#   --type=LoadBalancer \
#   -n test
```

### Test Connectivity Inside Cluster

```bash
# Run a temporary pod to test connectivity
kubectl run curl-test --rm -it \
  --image=curlimages/curl \
  --restart=Never \
  -n test \
  -- curl http://nginx-test.test.svc.cluster.local

# Or with busybox
kubectl run busybox-test --rm -it \
  --image=busybox \
  --restart=Never \
  -n test \
  -- wget -qO- http://nginx-test.test.svc.cluster.local
```

### Port Forward to Test Locally

```bash
# Forward local port 8080 to nginx pod port 80
kubectl port-forward deployment/nginx-test 8080:80 -n test

# Then in another terminal:
# curl http://localhost:8080
```

---

## Deploy a Simple App

### Echo Server (Shows Request Info)

```bash
# Deploy echo server
kubectl create deployment echo-server \
  --image=hashicorp/http-echo \
  -n test \
  -- -text="Hello from EKS!"

# Expose it
kubectl expose deployment echo-server \
  --port=5678 \
  --target-port=5678 \
  -n test

# Port forward and test
kubectl port-forward svc/echo-server 8080:5678 -n test
# curl http://localhost:8080
```

### BusyBox for Debugging

```bash
# Create a debug pod that stays running
kubectl run debug-pod \
  --image=busybox \
  --restart=Never \
  -n test \
  -- sleep 3600

# Exec into it
kubectl exec -it debug-pod -n test -- /bin/sh

# Inside the pod you can:
# - nslookup nginx-test.test.svc.cluster.local
# - wget -qO- http://nginx-test.test.svc.cluster.local
# - cat /etc/resolv.conf
# - env

# Delete when done
kubectl delete pod debug-pod -n test
```

---

## View Logs and Debug

### Pod Logs

```bash
# Get logs from a pod
kubectl logs <pod-name> -n test

# Follow logs
kubectl logs -f <pod-name> -n test

# Get logs from all pods in deployment
kubectl logs deployment/nginx-test -n test

# Get previous container logs (if it crashed)
kubectl logs <pod-name> -n test --previous
```

### Describe Resources (Debug)

```bash
# Describe pod (shows events, status, errors)
kubectl describe pod <pod-name> -n test

# Describe deployment
kubectl describe deployment nginx-test -n test

# Describe service
kubectl describe svc nginx-test -n test
```

### Events

```bash
# View recent events in namespace
kubectl get events -n test --sort-by='.lastTimestamp'

# View all cluster events
kubectl get events -A --sort-by='.lastTimestamp' | tail -20
```

---

## Resource Management

### Scale Deployments

```bash
# Scale up
kubectl scale deployment nginx-test --replicas=3 -n test

# Scale down
kubectl scale deployment nginx-test --replicas=1 -n test

# Scale to zero (stops all pods)
kubectl scale deployment nginx-test --replicas=0 -n test
```

### Resource Limits

```bash
# View pod resource usage (requires metrics-server)
kubectl top pods -n test

# View resource requests/limits
kubectl get pods -n test -o=custom-columns=\
'NAME:.metadata.name,CPU_REQ:.spec.containers[0].resources.requests.cpu,MEM_REQ:.spec.containers[0].resources.requests.memory'
```

---

## ConfigMaps and Secrets

### Create ConfigMap

```bash
# Create from literal values
kubectl create configmap test-config \
  --from-literal=APP_ENV=development \
  --from-literal=LOG_LEVEL=debug \
  -n test

# View configmap
kubectl get configmap test-config -n test -o yaml

# Delete configmap
kubectl delete configmap test-config -n test
```

### Create Secret

```bash
# Create secret from literal (base64 encoded automatically)
kubectl create secret generic test-secret \
  --from-literal=username=admin \
  --from-literal=password=secret123 \
  -n test

# View secret (values are base64 encoded)
kubectl get secret test-secret -n test -o yaml

# Decode a secret value
kubectl get secret test-secret -n test -o jsonpath='{.data.password}' | base64 -d

# Delete secret
kubectl delete secret test-secret -n test
```

---

## YAML Manifests (Alternative to CLI)

### Deploy with YAML

```bash
# Create a simple deployment YAML
cat <<EOF | kubectl apply -f -
apiVersion: apps/v1
kind: Deployment
metadata:
  name: nginx-yaml-test
  namespace: test
spec:
  replicas: 2
  selector:
    matchLabels:
      app: nginx-yaml-test
  template:
    metadata:
      labels:
        app: nginx-yaml-test
    spec:
      containers:
      - name: nginx
        image: nginx:alpine
        ports:
        - containerPort: 80
        resources:
          requests:
            memory: "64Mi"
            cpu: "100m"
          limits:
            memory: "128Mi"
            cpu: "200m"
EOF

# Delete it
kubectl delete deployment nginx-yaml-test -n test
```

---

## Cleanup Test Resources

### Delete Everything in Test Namespace

```bash
# Delete all resources in test namespace
kubectl delete all --all -n test

# Delete the namespace itself (deletes everything in it)
kubectl delete namespace test
```

### Delete Specific Resources

```bash
# Delete deployment
kubectl delete deployment nginx-test -n test

# Delete service
kubectl delete svc nginx-test -n test

# Delete pod
kubectl delete pod <pod-name> -n test

# Force delete stuck pod
kubectl delete pod <pod-name> -n test --force --grace-period=0
```

### Verify Cleanup

```bash
# Check nothing is left in test namespace
kubectl get all -n test

# List all namespaces (test should be gone)
kubectl get namespaces
```

---

## Useful Aliases

Add these to your `~/.bashrc` or `~/.zshrc`:

```bash
# Kubernetes aliases
alias k='kubectl'
alias kgp='kubectl get pods'
alias kgpa='kubectl get pods -A'
alias kgn='kubectl get nodes'
alias kgs='kubectl get svc'
alias kgd='kubectl get deployments'
alias kd='kubectl describe'
alias kl='kubectl logs'
alias kex='kubectl exec -it'
alias kctx='kubectl config current-context'

# Apply with:
# source ~/.bashrc
```

---

## Quick Test Sequence

Run these in order for a quick test:

```bash
# 1. Create test namespace
kubectl create namespace test

# 2. Deploy nginx
kubectl create deployment nginx-test --image=nginx:alpine --replicas=2 -n test

# 3. Wait for pods
kubectl get pods -n test -w
# (Ctrl+C when both are Running)

# 4. Expose service
kubectl expose deployment nginx-test --port=80 -n test

# 5. Test connectivity
kubectl run curl-test --rm -it --image=curlimages/curl --restart=Never -n test -- curl -s http://nginx-test

# 6. Cleanup
kubectl delete namespace test
```

---

## What NOT to Do (Can Break Cluster)

```bash
# DON'T delete system namespaces
# kubectl delete namespace kube-system  # NEVER DO THIS!

# DON'T delete system components
# kubectl delete pod coredns-xxx -n kube-system  # Will break DNS

# DON'T edit system resources without knowing what you're doing
# kubectl edit deployment coredns -n kube-system

# DON'T create LoadBalancer services unless you want to pay for ALB
# They create AWS resources that cost money
```
