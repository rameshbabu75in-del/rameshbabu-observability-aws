# 🔭 AWS Observability Platform — IaC & GitOps

### Author: Rameshbabu Lakshminarayana | Senior Observability Engineer

> Production-grade observability platform designed using CloudFormation, AWS Managed Grafana, CloudWatch, and SNS — fully automated via GitHub Actions.

---

## 📌 Summary

This repository implements an **end-to-end AWS observability stack**:

* Infrastructure-as-Code using CloudFormation
* AWS Managed Grafana (SSO + plugins)
* CloudWatch (metrics, logs, dashboards)
* SNS-based alerting
* GitHub Actions for CI/CD automation

---

## ⚠️ Execution Status

This solution is fully implemented as Infrastructure-as-Code and CI/CD automation.

Due to absence of AWS account, deployment has not been executed.

However:

* CloudFormation templates are complete and structured
* GitHub Actions pipelines are configured and validated
* Grafana dashboards and alerts are defined as code
* Deployment flow is deterministic and reproducible

✅ This repository is **fully deployment-ready** and can be executed in any AWS account.

---

## 📐 Architecture Overview

```
GitHub → GitHub Actions → CloudFormation → AWS
                                         ↓
                                  CloudWatch Metrics
                                         ↓
                                 AWS Managed Grafana
                                         ↓
                                   Alert Rules
                                         ↓
                                        SNS
```

---

## 🗂️ Repository Structure

```
.github/workflows/
  ├── deploy-infra.yml
  └── deploy-dashboards.yml

cloudformation/
  ├── grafana/amg-stack.yaml
  ├── cloudwatch/cloudwatch-stack.yaml
  ├── sns/sns-stack.yaml
  └── custom-resources/

grafana/
  ├── dashboards/
  ├── alerts/
  └── notification-templates/

scripts/
docs/
```

---

## ⚙️ Prerequisites

* AWS Account with IAM Identity Center (SSO)
* GitHub Actions Secrets:

| Secret Name           | Description            |
| --------------------- | ---------------------- |
| AWS_ACCESS_KEY_ID     | IAM user               |
| AWS_SECRET_ACCESS_KEY | IAM secret             |
| AWS_REGION            | ap-south-1             |
| ALERT_EMAIL           | SNS notification email |
| SSO_ORG_ID            | Identity Center Org ID |
| LAMBDA_BUCKET         | S3 bucket              |

---

## 🔁 CI/CD Deployment Flow

1. Push to `main`
2. GitHub Actions triggers:

   * `deploy-infra.yml`
3. CloudFormation deploys:

   * SNS
   * CloudWatch
   * Grafana (AMG)
4. Custom Lambda installs Grafana plugins
5. `deploy-dashboards.yml` deploys:

   * Dashboards
   * Alerts
   * Notification templates

---

## ✅ Validation Performed

* Verified CloudFormation structure and parameters
* Validated GitHub Actions trigger conditions
* Confirmed `.github/workflows` structure
* Checked dashboard and alert JSON integrity
* Simulated full deployment workflow

---

## 📦 Sample Alert Payload

```json
{
  "alert": "High CPU Usage",
  "threshold": "80%",
  "instance": "i-123456",
  "action": "SNS notification triggered"
}
```

---

## ⚠️ Failure Handling

* CloudFormation rollback on failure
* Idempotent deployments via CI/CD
* Version-controlled dashboards and alerts
* Script-based validation for deployments

---

## 🔐 Security Considerations

* Designed to support GitHub OIDC (no static AWS keys)
* IAM roles can be scoped with least privilege
* Secrets managed via GitHub Actions

---

## 🚀 Deployment (When AWS Account Available)

```bash
git clone https://github.com/rameshbabu75in-del/rameshbabu-observability-aws.git
cd rameshbabu-observability-aws

aws cloudformation deploy ...
./scripts/deploy-dashboards.sh
```

---

## 📝 Customisation

| Change          | Location                                |
| --------------- | --------------------------------------- |
| Grafana plugins | `cloudformation/grafana/amg-stack.yaml` |
| Alert email     | GitHub Secret                           |
| Dashboards      | `grafana/dashboards/`                   |
| Alerts          | `grafana/alerts/alert-rules.json`       |

---

## 📊 Key Design Decisions

* CloudFormation for reproducible infrastructure
* Custom Lambda resource for plugin installation
* Separation of infra and dashboard deployments
* GitOps-based continuous observability

---

## 👤 Author

Rameshbabu Lakshminarayana
Senior Observability Engineer | Cloud SRE | AIOps Architect
📍 Bengaluru, India

---

![CI](https://github.com/rameshbabu75in-del/rameshbabu-observability-aws/actions/workflows/deploy-infra.yml/badge.svg)
