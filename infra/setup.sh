#!/usr/bin/env bash
# Finishes the AWS setup once the account is verified:
#   1. Registers the domain in Route 53 (if not registered yet) and waits for it.
#   2. Requests an ACM certificate (must be us-east-1 for CloudFront) and validates it via DNS.
#   3. Creates the CloudFront distribution in front of the private S3 bucket (us-east-2).
#   4. Grants CloudFront read access to the bucket and points the domain at CloudFront.
#   5. Builds and deploys the site.
# Safe to re-run: every step checks whether its resource already exists.
set -euo pipefail

export AWS_PROFILE="${AWS_PROFILE:-church}"
DOMAIN="revivalchurchofindy.com"
WWW="www.$DOMAIN"
BUCKET="revivalchurchofindy-site"
REGION="us-east-2"
OAC_NAME="revivalchurchofindy-oac"
CONTACT_FILE="${CONTACT_FILE:-$(dirname "$0")/contact.json}"
CACHING_OPTIMIZED="658327ea-f89d-4fab-a63d-7e88639e58f6"
CLOUDFRONT_ZONE="Z2FDTNDATAQYW2"
cd "$(dirname "$0")/.."

log() { printf '\n==> %s\n' "$*"; }

# --- 1. Domain -------------------------------------------------------------
if ! aws route53domains get-domain-detail --region us-east-1 --domain-name "$DOMAIN" >/dev/null 2>&1; then
  log "Registering $DOMAIN"
  [[ -f "$CONTACT_FILE" ]] || { echo "Missing $CONTACT_FILE (see infra/contact.example.json)"; exit 1; }
  op=$(aws route53domains register-domain --region us-east-1 --domain-name "$DOMAIN" \
    --duration-in-years 1 --auto-renew \
    --admin-contact "file://$CONTACT_FILE" --registrant-contact "file://$CONTACT_FILE" --tech-contact "file://$CONTACT_FILE" \
    --privacy-protect-admin-contact --privacy-protect-registrant-contact --privacy-protect-tech-contact \
    --query OperationId --output text)
  while :; do
    status=$(aws route53domains get-operation-detail --region us-east-1 --operation-id "$op" --query Status --output text)
    echo "registration: $status"
    case "$status" in
      SUCCESSFUL) break ;;
      FAILED|ERROR) aws route53domains get-operation-detail --region us-east-1 --operation-id "$op"; exit 1 ;;
    esac
    sleep 30
  done
fi

ZONE_ID=$(aws route53 list-hosted-zones-by-name --dns-name "$DOMAIN" \
  --query "HostedZones[?Name=='$DOMAIN.'].Id | [0]" --output text | sed 's|/hostedzone/||')
[[ "$ZONE_ID" != "None" ]] || { echo "No hosted zone for $DOMAIN"; exit 1; }
log "Hosted zone $ZONE_ID"

# --- 2. Certificate --------------------------------------------------------
CERT_ARN=$(aws acm list-certificates --region us-east-1 \
  --query "CertificateSummaryList[?DomainName=='$DOMAIN'].CertificateArn | [0]" --output text)
if [[ "$CERT_ARN" == "None" ]]; then
  log "Requesting ACM certificate"
  CERT_ARN=$(aws acm request-certificate --region us-east-1 --domain-name "$DOMAIN" \
    --subject-alternative-names "$WWW" --validation-method DNS --query CertificateArn --output text)
  sleep 10
fi
aws acm describe-certificate --region us-east-1 --certificate-arn "$CERT_ARN" \
  --query 'Certificate.DomainValidationOptions[].ResourceRecord' --output json |
python3 -c '
import json, sys
recs = {(r["Name"], r["Value"]) for r in json.load(sys.stdin) if r}
changes = [{"Action": "UPSERT", "ResourceRecordSet": {"Name": n, "Type": "CNAME", "TTL": 300,
            "ResourceRecords": [{"Value": v}]}} for n, v in recs]
print(json.dumps({"Changes": changes}))' > /tmp/rc-acm-validation.json
aws route53 change-resource-record-sets --hosted-zone-id "$ZONE_ID" \
  --change-batch file:///tmp/rc-acm-validation.json >/dev/null
log "Waiting for certificate validation"
aws acm wait certificate-validated --region us-east-1 --certificate-arn "$CERT_ARN"

# --- 3. CloudFront ---------------------------------------------------------
OAC_ID=$(aws cloudfront list-origin-access-controls \
  --query "OriginAccessControlList.Items[?Name=='$OAC_NAME'].Id | [0]" --output text)
if [[ "$OAC_ID" == "None" ]]; then
  OAC_ID=$(aws cloudfront create-origin-access-control --origin-access-control-config \
    "Name=$OAC_NAME,SigningProtocol=sigv4,SigningBehavior=always,OriginAccessControlOriginType=s3" \
    --query OriginAccessControl.Id --output text)
fi

DIST_ID=$(aws cloudfront list-distributions \
  --query "DistributionList.Items[?Aliases.Items && contains(Aliases.Items, '$DOMAIN')].Id | [0]" --output text)
if [[ "$DIST_ID" == "None" || -z "$DIST_ID" ]]; then
  log "Creating CloudFront distribution"
  cat > /tmp/rc-dist.json <<JSON
{
  "CallerReference": "revivalchurchofindy-$(date +%s)",
  "Comment": "Revival Church of Indy website",
  "Enabled": true,
  "Aliases": {"Quantity": 2, "Items": ["$DOMAIN", "$WWW"]},
  "DefaultRootObject": "index.html",
  "PriceClass": "PriceClass_100",
  "HttpVersion": "http2and3",
  "IsIPV6Enabled": true,
  "ViewerCertificate": {"ACMCertificateArn": "$CERT_ARN", "SSLSupportMethod": "sni-only", "MinimumProtocolVersion": "TLSv1.2_2021"},
  "Origins": {"Quantity": 1, "Items": [{
    "Id": "s3-site",
    "DomainName": "$BUCKET.s3.$REGION.amazonaws.com",
    "OriginAccessControlId": "$OAC_ID",
    "S3OriginConfig": {"OriginAccessIdentity": ""}
  }]},
  "DefaultCacheBehavior": {
    "TargetOriginId": "s3-site",
    "ViewerProtocolPolicy": "redirect-to-https",
    "CachePolicyId": "$CACHING_OPTIMIZED",
    "Compress": true,
    "AllowedMethods": {"Quantity": 2, "Items": ["GET", "HEAD"]}
  },
  "CustomErrorResponses": {"Quantity": 1, "Items": [
    {"ErrorCode": 403, "ResponsePagePath": "/index.html", "ResponseCode": "200", "ErrorCachingMinTTL": 60}
  ]}
}
JSON
  DIST_ID=$(aws cloudfront create-distribution --distribution-config file:///tmp/rc-dist.json \
    --query Distribution.Id --output text)
fi
DIST_ARN=$(aws cloudfront get-distribution --id "$DIST_ID" --query Distribution.ARN --output text)
DIST_DOMAIN=$(aws cloudfront get-distribution --id "$DIST_ID" --query Distribution.DomainName --output text)
log "Distribution $DIST_ID ($DIST_DOMAIN)"

# --- 4. Bucket policy and DNS ----------------------------------------------
cat > /tmp/rc-policy.json <<JSON
{
  "Version": "2012-10-17",
  "Statement": [{
    "Sid": "AllowCloudFrontRead",
    "Effect": "Allow",
    "Principal": {"Service": "cloudfront.amazonaws.com"},
    "Action": "s3:GetObject",
    "Resource": "arn:aws:s3:::$BUCKET/*",
    "Condition": {"StringEquals": {"AWS:SourceArn": "$DIST_ARN"}}
  }]
}
JSON
aws s3api put-bucket-policy --bucket "$BUCKET" --policy file:///tmp/rc-policy.json

python3 - "$DOMAIN" "$WWW" "$DIST_DOMAIN" "$CLOUDFRONT_ZONE" > /tmp/rc-dns.json <<'PY'
import json, sys
domain, www, target, zone = sys.argv[1:]
changes = [{"Action": "UPSERT", "ResourceRecordSet": {"Name": name, "Type": t,
            "AliasTarget": {"HostedZoneId": zone, "DNSName": target, "EvaluateTargetHealth": False}}}
           for name in (domain, www) for t in ("A", "AAAA")]
print(json.dumps({"Changes": changes}))
PY
aws route53 change-resource-record-sets --hosted-zone-id "$ZONE_ID" --change-batch file:///tmp/rc-dns.json >/dev/null

# --- 5. Deploy -------------------------------------------------------------
npm run build
DISTRIBUTION_ID="$DIST_ID" BUCKET="$BUCKET" ./deploy.sh
log "Done: https://$WWW (CloudFront: https://$DIST_DOMAIN)"
