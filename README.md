# 🔭 AWS Observability Platform — IaC & GitOps
### Author: Rameshbabu Lakshminarayana | Senior Observability Engineer

> **Role Context:** Built as part of a Senior Observability Engineer (Grafana) contract engagement.  
> This repo provisions a **production-grade observability stack** on AWS using CloudFormation, AWS Managed Grafana, CloudWatch, and SNS — fully automated via GitHub Actions CI/CD.

---

## 📐 Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│                     Single AWS Account                       │
│                                                             │
│  ┌──────────────┐    ┌───────────────┐   ┌──────────────┐  │
│  │  CloudWatch  │───▶│  AWS Managed  │──▶│     SNS      │  │
│  │  (Metrics,   │    │    Grafana    │   │ (Alerting)   │  │
│  │   Logs,      │    │  (SSO +       │   │              │  │
│  │  Dashboards) │    │   Plugins)    │   └──────────────┘  │
│  └──────────────┘    └───────────────┘                      │
└─────────────────────────────────────────────────────────────┘
```

---

## 🗂️ Repository Structure

```
rameshbabu-observability-aws/
├── .github/workflows/
│   ├── deploy-infra.yml          # Deploys CFN stacks
│   └── deploy-dashboards.yml     # Deploys Grafana dashboards & alerts
├── cloudformation/
│   ├── grafana/amg-stack.yaml            # AWS Managed Grafana (SSO + Plugins)
│   ├── cloudwatch/cloudwatch-stack.yaml  # CloudWatch setup
│   ├── sns/sns-stack.yaml                # SNS alerting topic
│   └── custom-resources/grafana-plugin-installer/
│       ├── index.js
│       └── package.json
├── grafana/
│   ├── dashboards/
│   │   ├── infrastructure-overview.json
│   │   └── application-kpi.json
│   ├── alerts/alert-rules.json
│   └── notification-templates/sns-template.json
├── scripts/
│   ├── deploy-dashboards.sh
│   └── verify-stack.sh
├── docs/PROJECT_NARRATIVE.md
└── README.md
```

---

## ⚙️ Prerequisites

1. AWS Account with IAM Identity Center (SSO) enabled
2. GitHub Repository Secrets configured:

| Secret Name | Description |
|-------------|-------------|
| `AWS_ACCESS_KEY_ID` | IAM user with CFN + AMG + SNS permissions |
| `AWS_SECRET_ACCESS_KEY` | Corresponding secret key |
| `AWS_REGION` | e.g. `ap-south-1` |
| `ALERT_EMAIL` | Email for SNS alert notifications |
| `SSO_ORG_ID` | AWS IAM Identity Center Organization ID |
| `LAMBDA_BUCKET` | S3 bucket for Lambda deployment package |

---

## 🚀 Manual First-Time Deployment

```bash
# 1. Clone the repo
git clone https://github.com/YOUR_GITHUB_USERNAME/rameshbabu-observability-aws.git
cd rameshbabu-observability-aws

# 2. Package Lambda Custom Resource
cd cloudformation/custom-resources/grafana-plugin-installer
npm install && zip -r function.zip .
aws s3 cp function.zip s3://YOUR-BUCKET/lambda/grafana-plugin-installer.zip
cd ../../..

# 3. Deploy SNS stack
aws cloudformation deploy \
  --template-file cloudformation/sns/sns-stack.yaml \
  --stack-name observability-sns \
  --parameter-overrides AlertEmail=YOUR_EMAIL \
  --capabilities CAPABILITY_IAM

# 4. Deploy CloudWatch stack
aws cloudformation deploy \
  --template-file cloudformation/cloudwatch/cloudwatch-stack.yaml \
  --stack-name observability-cloudwatch \
  --capabilities CAPABILITY_IAM

# 5. Deploy Grafana stack
aws cloudformation deploy \
  --template-file cloudformation/grafana/amg-stack.yaml \
  --stack-name observability-grafana \
  --parameter-overrides SsoOrgId=YOUR_SSO_ORG_ID LambdaBucket=YOUR-BUCKET \
  --capabilities CAPABILITY_IAM CAPABILITY_NAMED_IAM

# 6. Deploy Grafana dashboards & alerts
./scripts/deploy-dashboards.sh
```

After initial setup, **all future changes auto-deploy via GitHub Actions** on push to `main`.

---

## 📊 CI/CD Auto-Deploy Flow

```
Push to main → deploy-infra.yml (CFN stacks) → deploy-dashboards.yml (Grafana API)
```

---

## 📝 Customisation

| What to change | Where |
|----------------|-------|
| Add Grafana plugins | `cloudformation/grafana/amg-stack.yaml` → `GrafanaPlugins` param |
| Change alert email | GitHub Secret `ALERT_EMAIL` |
| Add new dashboard | Add JSON to `grafana/dashboards/` and push to `main` |
| Modify alert thresholds | `grafana/alerts/alert-rules.json` |

---

## 👤 Author

**Rameshbabu Lakshminarayana** — Senior Observability Engineer | Cloud SRE | AIOps Architect  
📧 rameshbabu75.in@gmail.com | 📍 Bengaluru, India
# trigger
