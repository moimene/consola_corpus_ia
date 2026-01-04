#!/bin/bash

# Configuration
FILE="csc-api-2.1.0.1.pdf"
URL="https://mmenendeza.app.n8n.cloud/webhook-test/ingest"
UD_ID="a1b2c3d4-e5f6-4a5b-8c9d-0e1f2a3b4c5d" # Seeded UD ID for EUDI Wallet

# 1. Check for file
if [ ! -f "$FILE" ]; then
  echo "❌ Error: File '$FILE' not found in current directory."
  echo "➡️  Action Required: Please copy the file here by running:"
  echo "   cp \"$HOME/Documents/documentacion eidas 2/$FILE\" ."
  exit 1
fi

# 2. Execute Ingestion Trigger
echo "🚀 Sending '$FILE' to n8n Ingestion Workflow..."
echo "📍 Target: $URL"
echo "📂 UD ID: $UD_ID"

curl -v -X POST "$URL" \
  -H "Content-Type: multipart/form-data" \
  -F "data=@$FILE" \
  -F "title=CSC API v2.1.0.1" \
  -F "category=technical" \
  -F "version=2.1.0.1" \
  -F "ud_id=$UD_ID"

echo -e "\n\n✅ Request sent! Check the n8n Editor UI for execution results."
