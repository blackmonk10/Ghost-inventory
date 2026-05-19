# Ghost Inventory - Flutter Run Script with Supabase Configuration
# This script runs the Flutter app with proper Supabase credentials

# Set your Supabase credentials here
$SUPABASE_URL = "https://<your-project-id>.supabase.co"
$SUPABASE_PUBLISHABLE_KEY = "<your-anon-key>"  # Replace with your anon key from Supabase dashboard

Write-Host "🚀 Starting Ghost Inventory with Supabase..." -ForegroundColor Green
Write-Host "URL: $SUPABASE_URL" -ForegroundColor Cyan
Write-Host ""

# Run Flutter with environment variables
flutter run `
  --dart-define=SUPABASE_URL=https://<your-project-id>.supabase.co `
  --dart-define=SUPABASE_PUBLISHABLE_KEY=<your-anon-key>