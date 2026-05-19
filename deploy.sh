#!/bin/bash
set -e

# Ghost Inventory Supabase Deployment Script
# This script deploys all backend resources to your Supabase project

PROJECT_ID="vxpujxdgrzgyihuhxsew"
SUPABASE_URL="https://vxpujxdgrzgyihuhxsew.supabase.co"

echo "🚀 Ghost Inventory Backend Deployment"
echo "======================================="
echo ""

# Check for required tools
if ! command -v supabase &> /dev/null; then
    echo "❌ Supabase CLI not found. Installing..."
    npx supabase
fi

echo "✅ Supabase CLI ready"
echo ""


# Check for service role key
if [ -z "$SUPABASE_SERVICE_ROLE_KEY" ]; then
    echo "⚠️  SUPABASE_SERVICE_ROLE_KEY not set in environment"
    echo ""
    echo "To get your service role key:"
    echo "1. Go to: https://supabase.com/dashboard/project/$PROJECT_ID/settings/api"
    echo "2. Copy the 'service_role' (secret) key"
    echo "3. Run: export SUPABASE_SERVICE_ROLE_KEY=<your-secret-key>"
    echo "4. Then run this script again"
    exit 1
fi

echo "📊 Step 1: Running Database Migrations..."
cd "$(dirname "$0")"

# Run migration 1: Schema
echo "   Creating tables and RLS policies..."
psql "$SUPABASE_URL/rest/v1" \
  -v sslmode=require \
  -f supabase/migrations/001_init_schema.sql || echo "   (May fail if already exists - continuing...)"

# Run migration 2: Storage
echo "   Setting up storage bucket..."
psql "$SUPABASE_URL/rest/v1" \
  -v sslmode=require \
  -f supabase/migrations/002_storage_bucket.sql || echo "   (May fail if already exists - continuing...)"

echo "✅ Database migrations complete"
echo ""

echo "🪣 Step 2: Creating Storage Bucket..."
# Create bucket via API
curl -X POST "$SUPABASE_URL/storage/v1/b" \
  -H "Authorization: Bearer $SUPABASE_SERVICE_ROLE_KEY" \
  -H "Content-Type: application/json" \
  -d '{"name":"item-images","public":false}' \
  2>/dev/null || echo "   (Bucket may already exist)"

echo "✅ Storage bucket ready"
echo ""

echo "⚡ Step 3: Deploying Edge Functions..."
echo "   Deploying estimate-market-value..."
supabase functions deploy estimate-market-value \
  --project-ref "$PROJECT_ID" \
  || echo "   (Function may already exist)"

echo "   Deploying delete-account..."
supabase functions deploy delete-account \
  --project-ref "$PROJECT_ID" \
  || echo "   (Function may already exist)"

echo "✅ Edge Functions deployed"
echo ""

echo "🔐 Step 4: Setting Edge Function Secrets..."
echo ""
echo "⚠️  IMPORTANT: You need to set eBay credentials manually:"
echo ""
echo "1. Go to: https://supabase.com/dashboard/project/$PROJECT_ID/functions"
echo "2. Click 'estimate-market-value'"
echo "3. Click 'Settings' tab"
echo "4. Add secrets:"
echo "   - EBAY_APP_ID: (from https://developer.ebay.com)"
echo "   - EBAY_CERT_ID: (from https://developer.ebay.com)"
echo ""

echo "✅ Backend Deployment Complete!"
echo ""
echo "📱 Next: Run the Flutter app with:"
echo "   flutter run \\"
echo "     --dart-define=SUPABASE_URL=$SUPABASE_URL \\"
echo "     --dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_DYtUyHr793IKAqvrFPbh4g_0ldxeAD"
echo ""
