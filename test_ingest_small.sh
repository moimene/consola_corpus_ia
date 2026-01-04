#!/bin/bash

# Configuration
# This uses the small 300KB file "Proceso de compra.pdf" which I renamed to small_test.pdf
FILE="small_test.pdf"
URL="https://mmenendeza.app.n8n.cloud/webhook-test/ingest"
UD_ID="a1b2c3d4-e5f6-4a5b-8c9d-0e1f2a3b4c5d"

# 1. Check for file
if [ ! -f "$FILE" ]; then
  echo "❌ Error: File '$FILE' not found (I should have created it previously)."
  exit 1
fi

# 2. Execute Ingestion Trigger
echo "🚀 Sending '$FILE' (Small PDF) to n8n..."
echo "📍 Target: $URL"

curl -v -X POST "$URL" \
  -H "Content-Type: multipart/form-data" \
  -F "data=@$FILE" \
  -F "title=Test Small PDF" \
  -F "category=technical" \
  -F "version=1.0" \
  -F "ud_id=$UD_ID"

echo -e "\n\n✅ Request sent! Check n8n Editor."
