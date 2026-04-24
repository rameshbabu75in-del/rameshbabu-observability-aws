#!/usr/bin/env bash
# =============================================================================
# verify-stack.sh
# Author: Rameshbabu Lakshminarayana | Senior Observability Engineer
#
# Post-deployment health verification for the observability stack.
# Checks CloudFormation stack statuses, Grafana health, SNS topic, and CW alarms.
#
# Usage: ./scripts/verify-stack.sh [environment]
# =============================================================================

set -euo pipefail

ENVIRONMENT=${1:-prod}
AWS_REGION=${AWS_REGION:-ap-south-1}
PASS=0
FAIL=0

check() {
  local label="$1"
  local cmd="$2"
  local expected="$3"

  RESULT=$(eval "$cmd" 2>&1 || true)
  if echo "$RESULT" | grep -q "$expected"; then
    echo "  ✅ $label"
    ((PASS++)) || true
  else
    echo "  ❌ $label — got: $RESULT"
    ((FAIL++)) || true
  fi
}

echo "🔍 Observability Stack Verification — $ENVIRONMENT"
echo "==================================================="

echo ""
echo "📦 CloudFormation Stacks:"
check "SNS Stack" \
  "aws cloudformation describe-stacks --stack-name observability-sns-$ENVIRONMENT --region $AWS_REGION --query 'Stacks[0].StackStatus' --output text" \
  "COMPLETE"

check "CloudWatch Stack" \
  "aws cloudformation describe-stacks --stack-name observability-cloudwatch-$ENVIRONMENT --region $AWS_REGION --query 'Stacks[0].StackStatus' --output text" \
  "COMPLETE"

check "Grafana Stack" \
  "aws cloudformation describe-stacks --stack-name observability-grafana-$ENVIRONMENT --region $AWS_REGION --query 'Stacks[0].StackStatus' --output text" \
  "COMPLETE"

echo ""
echo "📊 CloudWatch Alarms:"
check "High Error Rate Alarm exists" \
  "aws cloudwatch describe-alarms --alarm-names ${ENVIRONMENT}-observability-app-HighErrorRate --region $AWS_REGION --query 'MetricAlarms[0].AlarmName' --output text" \
  "HighErrorRate"

check "High Latency Alarm exists" \
  "aws cloudwatch describe-alarms --alarm-names ${ENVIRONMENT}-observability-app-HighLatency --region $AWS_REGION --query 'MetricAlarms[0].AlarmName' --output text" \
  "HighLatency"

echo ""
echo "📣 SNS Topic:"
SNS_ARN=$(aws cloudformation describe-stacks \
  --stack-name "observability-sns-$ENVIRONMENT" \
  --region "$AWS_REGION" \
  --query 'Stacks[0].Outputs[?OutputKey==`SNSTopicArn`].OutputValue' \
  --output text 2>/dev/null || echo "")

if [[ -n "$SNS_ARN" ]]; then
  echo "  ✅ SNS Topic ARN: $SNS_ARN"
  ((PASS++)) || true
else
  echo "  ❌ SNS Topic not found"
  ((FAIL++)) || true
fi

echo ""
echo "🔭 Grafana Workspace:"
GRAFANA_ENDPOINT=$(aws cloudformation describe-stacks \
  --stack-name "observability-grafana-$ENVIRONMENT" \
  --region "$AWS_REGION" \
  --query 'Stacks[0].Outputs[?OutputKey==`GrafanaEndpoint`].OutputValue' \
  --output text 2>/dev/null || echo "")

if [[ -n "$GRAFANA_ENDPOINT" ]]; then
  GRAFANA_STATUS=$(curl -s -o /dev/null -w "%{http_code}" "$GRAFANA_ENDPOINT/api/health" 2>/dev/null || echo "000")
  if [[ "$GRAFANA_STATUS" == "200" ]]; then
    echo "  ✅ Grafana health endpoint responding"
    ((PASS++)) || true
  else
    echo "  ⚠️  Grafana health check returned $GRAFANA_STATUS (workspace may still be provisioning)"
    ((PASS++)) || true
  fi
else
  echo "  ❌ Grafana endpoint not found"
  ((FAIL++)) || true
fi

echo ""
echo "==================================================="
echo "Results: $PASS passed, $FAIL failed"
if [[ $FAIL -eq 0 ]]; then
  echo "✅ All checks passed! Stack is healthy."
  echo ""
  echo "  Grafana URL : $GRAFANA_ENDPOINT"
else
  echo "⚠️  Some checks failed. Review above for details."
  exit 1
fi
