# Ghost Inventory

Ghost Inventory is an Android-first Flutter resale portfolio tracker backed by
Supabase Auth, Postgres, Storage, and Edge Functions.

## Backend Setup

1. Create or link a Supabase project.
2. Apply the SQL in `supabase/migrations` to create profiles, items,
   valuation snapshots, RLS policies, and the private `item-images` bucket.
3. Configure the auth redirect URL in Supabase:
   `com.ghostinventory.app://login-callback`
4. Deploy the Edge Functions:
   `estimate-market-value`, `delete-account`, and `identify-item-photo`.
5. Store secrets only in Supabase:
   `EBAY_CLIENT_ID`, `EBAY_CLIENT_SECRET`, optional `EBAY_MARKETPLACE_ID`,
   optional `EBAY_CURRENCY`, and optional `GOOGLE_VISION_API_KEY`.

## Run

```sh
flutter pub get
flutter run \
  --dart-define=SUPABASE_URL=your_project_url \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=your_publishable_key
```

If the Supabase dart-defines are missing, the app shows a blocking
configuration screen instead of falling back to mock auth or inventory data.

## Notes

- eBay pricing is labeled as “Estimated active listing value” because the
  Browse API uses active listings, not sold comps.
- Item photos are uploaded to the private `item-images` bucket under
  `<user_id>/<item_id>/<filename>` and loaded through signed URLs.
- Optional photo identification runs through `identify-item-photo`; when
  `GOOGLE_VISION_API_KEY` is absent, manual item entry continues normally.
