# TODO

## Completed
- [x] Spring Boot app with REST endpoints
- [x] Docker Compose local stack
- [x] Prometheus metrics collection
- [x] Grafana data source setup
- [x] Jenkins local pipelines (build-deploy, down)
- [x] GitHub repository setup

## In Progress
- [ ] Grafana dashboards (basic setup done, needs more panels)

## Pending

### Infrastructure (Terraform)
- [ ] VPC module
- [ ] EKS module
- [ ] RDS module
- [ ] ECR module
- [ ] Security groups module
- [ ] S3 backend for Terraform state
- [ ] DynamoDB for state locking

### Ansible
- [ ] Node hardening playbook
- [ ] Monitoring agents playbook
- [ ] EKS post-config playbook
- [ ] Secrets rotation playbook

### Helm
- [ ] Chart for cloudops-app
- [ ] Deployment template
- [ ] Service template
- [ ] Ingress template
- [ ] ConfigMap template
- [ ] values.yaml and values-dev.yaml

### Jenkins (EKS)
- [ ] Application pipeline for EKS deployment
- [ ] Terraform pipeline with approval gate
- [ ] Terraform destroy job

### Monitoring
- [ ] Complete Grafana dashboards (Application, JVM, Infrastructure)
- [ ] CloudWatch alarms
- [ ] SNS email notifications

### Scripts
- [ ] aws-status.sh
- [ ] aws-stop.sh
- [ ] aws-nuke.sh

### Documentation
- [ ] Architecture diagram
- [ ] README.md
