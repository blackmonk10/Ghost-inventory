# GitHub OAuth Setup for Ghost Inventory

This guide explains how to set up GitHub OAuth authentication for the Ghost Inventory app using Supabase.

## Overview

GitHub OAuth allows users to sign up and log in using their GitHub accounts. This integration is already built into the Flutter app; you just need to configure it in Supabase.

## Step 1: Create a GitHub OAuth App

### 1.1 Go to GitHub Developer Settings

1. Log in to your GitHub account
2. Go to [GitHub Settings > Developer settings > OAuth Apps](https://github.com/settings/developers)
3. Click **New OAuth App**

### 1.2 Register Your Application

Fill in the following details:

| Field | Value |
|-------|-------|
| **Application name** | `Ghost Inventory` |
| **Homepage URL** | `https://<your-supabase-project-id>.supabase.co` |
| **Application description** | `Resale portfolio tracker with GitHub authentication` |
| **Authorization callback URL** | `https://<your-supabase-project-id>.supabase.co/auth/v1/callback` |

Replace `<your-supabase-project-id>` with your actual Supabase project ID. For example: `vxpujxdgrzgyihuhxsew`

### 1.3 Get Your Credentials

After creating the app, you'll see:
- **Client ID**
- **Client Secret** (keep this secret!)

Copy both values — you'll need them in Step 2.

## Step 2: Configure GitHub OAuth in Supabase

### 2.1 Access Supabase Dashboard

1. Go to [Supabase Dashboard](https://supabase.com/dashboard)
2. Select your **Ghost Inventory** project
3. Navigate to **Authentication > Providers**

### 2.2 Enable GitHub Provider

1. Find **GitHub** in the provider list
2. Click to expand it
3. Toggle **Enable** to turn it on
4. Paste your GitHub OAuth credentials:
   - **Client ID**: (from Step 1.3)
   - **Client Secret**: (from Step 1.3)

### 2.3 Save Configuration

Click **Save** to apply the changes.

## Step 3: Update Redirect URL (if using Flutter app on device)

For native Flutter apps on Android/iOS, you may need to set custom redirect URLs:

1. In Supabase, go to **Authentication > URL Configuration**
2. Add your custom redirect URL under **Redirect URLs**:
   ```
   com.ghostinventory.app://login-callback
   ```

This is already configured in the app's `app_config.dart` file.

## Step 4: Test the Integration

### On Web (if deployed)

1. Open your web app
2. Click **Sign in with GitHub**
3. You'll be redirected to GitHub to authorize
4. After authorization, you'll be logged in

### On Mobile (Flutter)

1. Run the app: `flutter run` or `.\run.ps1`
2. On the login screen, click **Sign in with GitHub**
3. A browser will open for GitHub authorization
4. After authorizing, you'll return to the app logged in

## Troubleshooting

### "Invalid Client ID" Error

- Verify your Client ID and Client Secret are correctly copied
- Check that there are no extra spaces

### "Redirect URL mismatch" Error

- Ensure the callback URL in GitHub matches Supabase:
  - GitHub setting: `https://<project-id>.supabase.co/auth/v1/callback`
  - Supabase redirect URL: `com.ghostinventory.app://login-callback` (for mobile)

### OAuth flow doesn't complete

- Check that your Supabase project is accessible (test with other auth methods)
- Verify network connectivity
- Check browser/console for error messages

## Security Notes

⚠️ **Never commit your GitHub Client Secret to version control!**

The GitHub Client Secret should only be stored in:
1. Supabase Dashboard (encrypted)
2. Local `.env` files (not committed to git)
3. Environment variables on deployment servers

## Code Changes Made

The following updates were made to support GitHub OAuth:

### Backend
- No migrations needed — Supabase handles OAuth automatically

### Frontend (Flutter)
1. **`lib/services/auth_service.dart`**
   - Added `signInWithGitHub()` method to `AuthService` interface
   - Implemented GitHub OAuth in `SupabaseAuthService`

2. **`lib/screens/login_screen.dart`**
   - Added "Sign in with GitHub" button
   - Added `_signInWithGitHub()` handler
   - Added `_DividerWithText` widget for UI

3. **`lib/screens/signup_screen.dart`**
   - Added "Sign up with GitHub" button
   - Added `_signUpWithGitHub()` handler
   - Added `_DividerWithText` widget for UI

## What Happens After GitHub Login

When a user signs in with GitHub:

1. They're redirected to GitHub's authorization page
2. After approving, GitHub sends their profile data to Supabase
3. Supabase creates/updates a user in the system
4. The app stores the session and logs them in
5. User can now access their inventory

## User Data from GitHub

Supabase automatically captures:
- GitHub username
- Email (if public on GitHub profile)
- Avatar URL
- GitHub profile ID

This data is stored in Supabase's `auth.users` table and can be accessed in your app.

## Next Steps

- Test GitHub authentication thoroughly
- Monitor auth logs in Supabase dashboard
- Consider adding GitHub as an additional sign-in option alongside email/password
- Set up email verification policies for GitHub accounts

## References

- [Supabase GitHub OAuth Documentation](https://supabase.com/docs/guides/auth/social-login/auth-github)
- [GitHub OAuth Documentation](https://docs.github.com/en/developers/apps/building-oauth-apps)
- [Flutter Supabase Auth Examples](https://github.com/supabase/supabase-flutter/tree/main/examples)
