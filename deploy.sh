#!/usr/bin/env bash
# Uploads dist/ to the S3 bucket and invalidates the CloudFront cache.
set -euo pipefail

: "${AWS_PROFILE:=church}"
export AWS_PROFILE
BUCKET="${BUCKET:-revivalchurchofindy-site}"
DISTRIBUTION_ID="${DISTRIBUTION_ID:?Set DISTRIBUTION_ID to the CloudFront distribution id}"

# Long cache for assets, short cache for HTML so content updates show quickly.
aws s3 sync dist/ "s3://$BUCKET/" --delete --exclude "*.html" \
  --cache-control "public, max-age=86400"
aws s3 sync dist/ "s3://$BUCKET/" --exclude "*" --include "*.html" \
  --cache-control "public, max-age=300" --content-type "text/html; charset=utf-8"

aws cloudfront create-invalidation --distribution-id "$DISTRIBUTION_ID" --paths "/*" \
  --query 'Invalidation.Id' --output text
