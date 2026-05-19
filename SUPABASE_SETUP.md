# Ghost Inventory Supabase Backend Setup Guide

## Overview
This document guides you through deploying the Ghost Inventory backend to Supabase. You have:
- **Database schema** (tables + RLS policies)
- **Storage bucket** for item images
- **Edge Functions** for eBay pricing and account deletion

## Step 1: Run Database Migrations

Go to your Supabase dashboard → SQL Editor and run each migration:

### 1a. Create Tables and RLS (Migration 001)
Copy and paste the entire contents of:
```
supabase/migrations/001_init_schema.sql
```

Expected result:
- `profiles`, `items`, `valuation_snapshots` tables created
- RLS enabled on all tables
- Indexes created
- Trigger set up for automatic profile creation

### 1b. Set Up Storage Bucket (Migration 002)
Copy and paste the entire contents of:
```
supabase/migrations/002_storage_bucket.sql
```

Expected result:
- `item-images` bucket created (private)
- RLS policies applied for secure image uploads

---

## Step 2: Configure eBay Credentials (Required for pricing)

### 2a. Get eBay OAuth Credentials
1. Go to [eBay Developer Portal](https://developer.ebay.com)
2. Create/log into your account
3. Navigate to **Keyset** and create a Production Application
4. Get your:
   - **Client ID** (App ID)
   - **Client Secret**

### 2b. Set Edge Function Secrets
In your Supabase dashboard → Edge Functions → `estimate-market-value`:

1. Click **Settings**
2. Add secrets:
   - `EBAY_CLIENT_ID` = your Client ID
   - `EBAY_CLIENT_SECRET` = your Client Secret

Repeat for `delete-account` (though it doesn't use them, for consistency).

---

## Step 3: Deploy Edge Functions

### 3a. Deploy via Supabase Dashboard (Easiest)
1. Go to **Edge Functions** in your Supabase dashboard
2. Click **Create function**

**For `estimate-market-value`:**
- Name: `estimate-market-value`
- Copy entire contents of: `supabase/functions/estimate-market-value/index.ts`
- Paste into editor
- Click **Deploy**

**For `delete-account`:**
- Name: `delete-account`
- Copy entire contents of: `supabase/functions/delete-account/index.ts`
- Paste into editor
- Click **Deploy**

### 3b. Deploy via Supabase CLI (Alternative)
If you have the Supabase CLI installed:
```bash
cd ghost
supabase functions deploy estimate-market-value
supabase functions deploy delete-account
supabase secrets set EBAY_CLIENT_ID=<your-client-id>
supabase secrets set EBAY_CLIENT_SECRET=<your-client-secret>
```

---

## Step 4: Verify Deployment

### Test the Database
Run this query in SQL Editor:
```sql
SELECT * FROM profiles LIMIT 1;  -- Should return empty (no users yet)
SELECT * FROM items LIMIT 1;     -- Should return empty
```

### Test Storage
In Supabase dashboard → Storage:
- Should see `item-images` bucket (private)

### Test Edge Functions
In Supabase dashboard → Edge Functions:
- Should see `estimate-market-value` (deployed)
- Should see `delete-account` (deployed)

---

## Step 5: Configure App to Use Backend

The Flutter app is already configured to call these services. Ensure you're running with:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://vxpujxdgrzgyihuhxsew.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_DYtUyHr793IKAqvrFPbh4g_0ldxeAD
```

---

## Step 6: Test the Full Flow

1. **Create Account**
   - Sign up in the app
   - Profile should auto-create in database
   - Check SQL Editor: `SELECT * FROM profiles;`

2. **Add Item**
   - Add an item with image
   - Check `items` table
   - Image should be in `item-images` storage

3. **Refresh eBay Estimate**
   - Go to Market screen
   - Tap refresh icon
   - Should call `estimate-market-value` Edge Function
   - Check `valuation_snapshots` table for new entry

4. **Security Actions**
   - Password reset: Should send email
   - Delete account: Should cascade delete all user data

---

## Troubleshooting

### "eBay credentials not configured"
- Go to Edge Function settings
- Verify `EBAY_CLIENT_ID` and `EBAY_CLIENT_SECRET` are set correctly
- Check credentials are from eBay Developer Portal → Keyset (OAuth 2.0)
- Redeploy function

### "No listings found"
- eBay API may have no matches for item name + category
- Try with more common item names
- Check eBay has active listings for that category

### RLS policy error on insert
- Ensure user is authenticated
- App passes JWT automatically; this is backend-only for testing

### Storage image upload fails
- Verify `item-images` bucket exists and is private
- Check user_id in path matches JWT user

---

## Security Notes

✅ **RLS ensures:**
- Users can only see their own items
- Users can only upload to their own folder in storage
- No cross-user data leakage

✅ **eBay secrets:**
- Stored server-side (never sent to Flutter app)
- App only calls Edge Function (which calls eBay internally)

✅ **Delete account:**
- Cascade deletes all items and valuations
- Removes storage objects
- Safely removes auth user

---

## Next Steps

Once verified:
1. Run full test suite: `flutter test --no-pub`
2. Build APK: `flutter build apk --debug`
3. Manual Android testing (see Test Plan in main README)

---

## Support

For issues, check:
- [Supabase Docs](https://supabase.com/docs)
- [eBay Browse API Docs](https://developer.ebay.com/api-docs/buy/browse)
- Edge Function logs in dashboard
