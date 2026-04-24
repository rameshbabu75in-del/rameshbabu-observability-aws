# Project Narrative — Observability Platform Experience
## Rameshbabu Lakshminarayana | Senior Observability Engineer

> This document maps the observability work in this repository to real-world project experience from my 28+ year career.
> It demonstrates *how* and *why* these architectural decisions were made, grounded in lessons learned at Ushur, YellowAnt/Xurrent, InnoWave, and other engagements.

---

## 1. The Problem This Repo Solves (Real Context)

### At Ushur Inc (Mar 2024 – Apr 2025) — The Alert Noise Crisis

When I joined Ushur, the observability stack was generating **5,000+ alerts per day**. On-call engineers were alert-fatigued, genuine incidents were buried in noise, and MTTR was sitting at **3 hours** — unacceptable for a SaaS platform.

The core issues were:
- No alerting hierarchy — every metric threshold fired directly to PagerDuty
- Grafana v9 with no unified alerting (using legacy dashboard alerts)
- No Alertmanager routing, inhibition, or grouping configured
- No SLO framework — engineers had no idea what "good" looked like

**What I built (reflected in this repo):**
- Rebuilt the full alerting pipeline with Alertmanager routing rules, inhibition chains, and grouping policies
- Migrated from Grafana v9 to v11 unified alerting
- Defined SLIs per service and rebuilt alerts as burn-rate alerts (1h/6h/3d windows)
- Introduced error budget policies — alert only when budget burn was meaningful

**Outcome:** Alerts reduced from 5,000+/day → under 300/day (**70% reduction**). MTTR dropped from 3 hours to 45 minutes.

---

## 2. CloudFormation IaC — Why Not Terraform?

### At InnoWave GDU India (Apr 2025 – Jul 2025) — Migration Observability

During a large AWS migration project (25+ apps, 5TB data), I needed observability deployed **from day 1 of each cut-over** — not after. The team was AWS-native and every environment was a fresh AWS account. CloudFormation was the natural fit:

- No Terraform state management overhead across 40+ workloads
- Native integration with CloudWatch, AMG, and IAM — no provider versioning issues
- CloudFormation StackSets allowed multi-account rollout for the migration phase

**The Custom Resource pattern (Lambda for Grafana plugins)** came from a real challenge: AMG's CloudFormation resource did not support plugin installation natively. I implemented a Lambda-backed Custom Resource to bridge this gap — the same pattern used in this repo's `custom-resources/grafana-plugin-installer/`.

> **Note:** The repo also works with Terraform. See the Terraform Grafana provider if you prefer — I have implemented dashboard-as-code with `grafana_dashboard` resources in my freelance work (Dec 2025–present).

---

## 3. AWS Managed Grafana + SSO — The Enterprise Choice

### At YellowAnt Technologies (Jul 2025 – Sep 2025) — Multi-Tenant Observability

YellowAnt's Xurrent platform served multiple enterprise tenants on a shared EKS/AKS infrastructure. The observability challenge was **role-based access** — each tenant needed to see only their own metrics, not their neighbours'.

AMG with SSO (AWS IAM Identity Center) was the right solution because:
- Native OIDC/SAML integration with the existing corporate IdP
- Grafana RBAC (org-level team folders, folder-level permissions) mapped cleanly to tenant boundaries
- No self-hosted Grafana maintenance overhead — SLAs covered by AWS

In this repo, the `amg-stack.yaml` provisions AMG with SSO and the correct IAM role scoping. The **RBAC configuration** (team folders, viewer/editor/admin mapping) is applied post-deploy via the Grafana API in the dashboard workflow.

---

## 4. CloudWatch as the Metrics Backbone

### Why CloudWatch (not just Prometheus)?

At both Ushur and YellowAnt, the application stack mixed:
- EC2-based services (legacy) → CloudWatch native metrics
- EKS workloads → Prometheus + kube-state-metrics + node_exporter
- Lambda functions → CloudWatch Logs Insights only
- RDS, ALB, S3 → AWS native CloudWatch namespaces

A unified Grafana dashboard correlating **all these sources** — CloudWatch + Prometheus + ELK — was the only way to get a single pane of glass. This repo demonstrates the **CloudWatch-first** approach for a single-account setup, which is the quickest path to value.

The `cloudwatch-stack.yaml` provisions:
- **Metric Filters** — parses structured application logs into custom metrics (error count, latency P99)
- **Custom Namespace** — `ObservabilityPlatform/{env}` keeps application metrics separate from AWS native namespaces
- **CloudWatch Dashboard** — native CW dashboard for ops teams who don't have Grafana access

---

## 5. The Golden Signals Framework (Grafana Dashboards)

Every dashboard I build starts with Google's four golden signals:

| Signal | Implementation in this repo |
|--------|------------------------------|
| **Latency** | `RequestLatencyMs` metric filter (P50/P99) → Grafana timeseries panel |
| **Traffic** | ALB `RequestCount` metric → stat panel with sparkline |
| **Errors** | `ApplicationErrorCount` metric filter → error rate panel with threshold annotation |
| **Saturation** | EC2 `CPUUtilization` + memory (via CloudWatch Agent) → gauge panels |

The `application-kpi.json` dashboard additionally includes:
- **SLO gauge** — 30-day rolling availability calculation
- **MTTD / MTTR stat panels** — feeds the post-incident review process
- **Error-Latency correlation panel** — dual-axis timeseries that shows errors and latency together, which is critical for distinguishing "high traffic" from "degraded service"

---

## 6. GitHub Actions CI/CD — The Zero-Touch Principle

### At Ushur — Dashboard Drift Problem

Before CI/CD, Grafana dashboards were edited directly in the UI by multiple engineers. Within weeks, the "source of truth" was unclear, dashboards had inconsistent thresholds, and nobody knew which version was deployed where.

The solution was **dashboard-as-code** with GitHub Actions:
- All dashboard JSON lives in Git — every change is reviewed via PR
- GitHub Actions deploys on merge to `main` — no manual steps
- The Grafana API key is created ephemerally per run and deleted after deployment
- CloudFormation stack outputs drive the Grafana endpoint — no hardcoded URLs

This pattern (also used in my freelance work with Terraform Grafana provider + GitHub Actions) produced a **70% reduction in deployment time** for infrastructure changes and eliminated dashboard drift entirely.

---

## 7. SLO/SLI Engineering — From Theory to Practice

At Ushur, I built the SLO framework from scratch:

```
Service: Payment API
SLI: (successful_requests / total_requests) * 100
SLO: 99.9% over 30 days
Error Budget: 43.8 minutes/month

Burn Rate Alerts:
  - 1h window  > 14.4x burn → page immediately (fast burn)
  - 6h window  > 6x burn    → ticket (medium burn)
  - 3d window  > 1x burn    → weekly review (slow burn)
```

The `application-kpi.json` dashboard's SLO gauge and the alert rules in `alert-rules.json` implement this exact pattern. The burn-rate alert thresholds (rather than raw error count thresholds) are what drove the alert noise from 5,000 → 300/day.

---

## 8. AIOps Layer (Next Phase)

In my current freelance work, I'm extending this stack with:
- **LangChain + FAISS + Azure OpenAI** — RAG-based incident knowledge base (40% reduction in mean time to triage)
- **AI alert deduplication** — correlates related alerts into single incident objects
- **Predictive alerting** — anomaly detection on Grafana ML to catch issues before threshold breach

These are not in this repo's initial scope but are the natural next layer on top of this foundation. See my CV for the AIOps work done at Ushur and in freelance engagements.

---

## 9. Key Metrics Achieved Across Projects

| Metric | Baseline | After | Project |
|--------|----------|-------|---------|
| Alert volume | 5,000+/day | <300/day | Ushur |
| MTTR | 3 hours | 45 minutes | Ushur |
| Deployment time | 1.5 hrs | 25 min | Ushur (Terraform IaC) |
| Infrastructure cost | Baseline | -$90K/year | InnoWave/YellowAnt |
| Migration uptime | — | 99.9% | InnoWave (40+ workloads) |
| Alert noise reduction | — | 60% | YellowAnt/Xurrent |
| Mean time to triage | Baseline | -40% | Freelance (RAG/AIOps) |

---

## 10. How to Use This Repo for the Contract Role

This repository demonstrates the following capabilities relevant to the Senior Observability Engineer (Grafana) contract:

| Requirement | Evidence in this repo |
|-------------|----------------------|
| Grafana v11+ dashboards, alerts, templates | `grafana/dashboards/`, `grafana/alerts/` |
| Automate dashboards (sustainability, EOSL reporting) | GitHub Actions `deploy-dashboards.yml` |
| Integrate Grafana with AWS CloudWatch | `cloudformation/cloudwatch/`, AMG data source config |
| Terraform / IaC | CloudFormation (CFN) used here; Terraform Grafana provider patterns in use in freelance work |
| CI/CD pipelines | `.github/workflows/` — full deploy pipeline |
| Authentication (SSO, OIDC) | AMG stack with IAM Identity Center SSO |
| RBAC / access control | AMG RBAC via IAM role scoping |
| SLO/SLI/error budgets | `application-kpi.json` dashboard + alert burn-rate rules |
| Incident management & runbooks | Alert annotations include runbook links |

---

*Rameshbabu Lakshminarayana — rameshbabu75.in@gmail.com — Bengaluru, India*  
*LinkedIn: linkedin.com/in/rameshbabu-lakshminarayana*
