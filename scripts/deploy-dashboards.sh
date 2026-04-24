#!/usr/bin/env bash
# =============================================================================
# deploy-dashboards.sh
# Author: Rameshbabu Lakshminarayana | Senior Observability Engineer
#
# Manual script to deploy Grafana dashboards and alerts via AMG API.
# Used for initial setup or when GitHub Actions is not available.
#
# Usage:
#   ./scripts/deploy-dashboards.sh [environment]
#   ./scripts/deploy-dashboards.sh prod
# =============================================================================

set -euo pipefail

ENVIRONMENT=${1:-prod}
AWS_REGION=${AWS_REGION:-ap-south-1}
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "🔭 Rameshbabu Observability Platform — Dashboard Deployment"
echo "============================================================"
echo "Environment : $ENVIRONMENT"
echo "AWS Region  : $AWS_REGION"
echo ""

# ── Get Grafana workspace info from CloudFormation ──────────────────────────
echo "📡 Fetching Grafana workspace info from CloudFormation..."

GRAFANA_STACK="observability-grafana-$ENVIRONMENT"
SNS_STACK="observability-sns-$ENVIRONMENT"

GRAFANA_ENDPOINT=$(aws cloudformation describe-stacks \
  --stack-name "$GRAFANA_STACK" \
  --region "$AWS_REGION" \
  --query 'Stacks[0].Outputs[?OutputKey==`GrafanaEndpoint`].OutputValue' \
  --output text)

WORKSPACE_ID=$(aws cloudformation describe-stacks \
  --stack-name "$GRAFANA_STACK" \
  --region "$AWS_REGION" \
  --query 'Stacks[0].Outputs[?OutputKey==`GrafanaWorkspaceId`].OutputValue' \
  --output text)

SNS_ARN=$(aws cloudformation describe-stacks \
  --stack-name "$SNS_STACK" \
  --region "$AWS_REGION" \
  --query 'Stacks[0].Outputs[?OutputKey==`SNSTopicArn`].OutputValue' \
  --output text)

if [[ -z "$GRAFANA_ENDPOINT" || -z "$WORKSPACE_ID" ]]; then
  echo "❌ Could not retrieve Grafana workspace info. Is the Grafana stack deployed?"
  exit 1
fi

echo "✅ Grafana Endpoint : $GRAFANA_ENDPOINT"
echo "✅ Workspace ID     : $WORKSPACE_ID"
echo "✅ SNS Topic ARN    : $SNS_ARN"
echo ""

# ── Create temporary API key ─────────────────────────────────────────────────
echo "🔑 Creating temporary Grafana API key..."
KEY_NAME="manual-deploy-$(date +%s)"

KEY_RESPONSE=$(aws grafana create-workspace-api-key \
  --key-name "$KEY_NAME" \
  --key-role ADMIN \
  --seconds-to-live 1800 \
  --workspace-id "$WORKSPACE_ID" \
  --region "$AWS_REGION" \
  --output json)

GRAFANA_API_KEY=$(echo "$KEY_RESPONSE" | python3 -c "import sys,json; print(json.load(sys.stdin)['key'])")
echo "✅ API key created (expires in 30 minutes)"
echo ""

# Cleanup function — always delete the API key on exit
cleanup() {
  echo ""
  echo "🧹 Cleaning up API key..."
  aws grafana delete-workspace-api-key \
    --key-name "$KEY_NAME" \
    --workspace-id "$WORKSPACE_ID" \
    --region "$AWS_REGION" 2>/dev/null || true
  echo "✅ API key deleted"
}
trap cleanup EXIT

# ── Helper function to make Grafana API calls ─────────────────────────────
grafana_api() {
  local method="$1"
  local path="$2"
  local data="$3"
  local response_file=$(mktemp)

  HTTP_STATUS=$(curl -s -o "$response_file" -w "%{http_code}" \
    -X "$method" \
    "${GRAFANA_ENDPOINT}${path}" \
    -H "Authorization: Bearer $GRAFANA_API_KEY" \
    -H "Content-Type: application/json" \
    ${data:+-d "$data"})

  RESPONSE=$(cat "$response_file")
  rm -f "$response_file"
  echo "$HTTP_STATUS|$RESPONSE"
}

# ── Create SNS contact point ─────────────────────────────────────────────────
echo "📣 Creating SNS contact point..."
SNS_CONTACT=$(cat "$REPO_ROOT/grafana/notification-templates/sns-template.json" | \
  sed "s|__SNS_ARN__|$SNS_ARN|g" | \
  sed "s|__AWS_REGION__|$AWS_REGION|g")

RESULT=$(grafana_api POST "/api/v1/provisioning/contact-points" "$SNS_CONTACT")
STATUS=$(echo "$RESULT" | cut -d'|' -f1)
if [[ "$STATUS" == "200" || "$STATUS" == "202" || "$STATUS" == "409" ]]; then
  echo "✅ SNS contact point configured (status: $STATUS)"
else
  echo "⚠️  SNS contact point status: $STATUS (may already exist)"
fi

# ── Deploy dashboards ────────────────────────────────────────────────────────
echo ""
echo "📊 Deploying dashboards..."

deploy_dashboard() {
  local name="$1"
  local file="$2"

  if [[ ! -f "$file" ]]; then
    echo "  ❌ File not found: $file"
    return 1
  fi

  PAYLOAD=$(printf '{"dashboard":%s,"overwrite":true,"folderId":0,"message":"Manual deploy - %s"}' \
    "$(cat "$file")" "$(date -u +%Y-%m-%dT%H:%M:%SZ)")

  RESULT=$(grafana_api POST "/api/dashboards/db" "$PAYLOAD")
  STATUS=$(echo "$RESULT" | cut -d'|' -f1)

  if [[ "$STATUS" == "200" ]]; then
    echo "  ✅ $name deployed"
  else
    echo "  ❌ $name failed (status: $STATUS)"
    echo "     $(echo "$RESULT" | cut -d'|' -f2)"
    return 1
  fi
}

deploy_dashboard "Infrastructure Overview" "$REPO_ROOT/grafana/dashboards/infrastructure-overview.json"
deploy_dashboard "Application KPI" "$REPO_ROOT/grafana/dashboards/application-kpi.json"

# ── Deploy alert rules ───────────────────────────────────────────────────────
echo ""
echo "🚨 Deploying alert rules..."

ALERT_RULES=$(cat "$REPO_ROOT/grafana/alerts/alert-rules.json" | \
  sed "s|__SNS_ARN__|$SNS_ARN|g" | \
  sed "s|__AWS_REGION__|$AWS_REGION|g")

for rule in $(echo "$ALERT_RULES" | python3 -c "import sys,json; rules=json.load(sys.stdin); [print(json.dumps(r)) for r in rules]"); do
  RULE_TITLE=$(echo "$rule" | python3 -c "import sys,json; print(json.loads(sys.stdin.read())['title'])")
  RESULT=$(grafana_api POST "/api/v1/provisioning/alert-rules" "$rule")
  STATUS=$(echo "$RESULT" | cut -d'|' -f1)

  if [[ "$STATUS" == "200" || "$STATUS" == "201" ]]; then
    echo "  ✅ Alert: $RULE_TITLE"
  else
    echo "  ⚠️  Alert '$RULE_TITLE' status: $STATUS (may already exist)"
  fi
done

# ── Summary ──────────────────────────────────────────────────────────────────
echo ""
echo "============================================================"
echo "✅ Deployment Complete!"
echo ""
echo "  Grafana URL : $GRAFANA_ENDPOINT"
echo "  Environment : $ENVIRONMENT"
echo ""
echo "  Next steps:"
echo "  1. Open Grafana and confirm SSO login works"
echo "  2. Check dashboards: Dashboards → Browse"
echo "  3. Check alerts: Alerting → Alert Rules"
echo "  4. Confirm SNS email subscription (check inbox)"
echo "============================================================"
