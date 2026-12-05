# TrueScan

FMCG product authenticity verification and smart shop inventory management (Round 1 Flutter Frontend Skeleton).

## Standalone Demo Link (Phone / Any Device)

- **Live Web App (GitHub Pages):** https://sheikh-shifat.github.io/TrueScan/
- **Repository:** https://github.com/Sheikh-Shifat/TrueScan

> Open the live link in Chrome/Safari on your phone and choose **Add to Home Screen** to run it as a standalone app.
> (If Pages is not yet enabled on the repository, open **Settings → Pages** in GitHub and select **GitHub Actions** or the **`gh-pages`** branch.)

## Features Included (Round 1 Mock Prototype)

- **Welcome Screen:** Instant first-frame launch with role switcher (**Shop Owner / Retailer**, **Customer**, **Admin**), **Sign Up**, **Sign In**, **Quick Scan Demo**, and **Dashboard Preview**.
- **Role-Aware Sign Up & Sign In:** Dedicated flows with validation and one-tap demo autofill for Customer, Retailer, and Admin (with Admin access/invite code check).
- **4 Core Screens:** Home Dashboard (Shop Trust Score, Needs Attention, Weekly Scans, Recent Scans), Authenticate (Camera viewfinder, Barcode/QR/Manual verification, AI anomaly notes, fake reporting), Shop Tools (Digital stock, Expiry alerts, Product tracking trail, Quick actions), and Profile & Badges.
- **Cache-First Mock Architecture:** `ApiClient` + `MemoryCache` with TTL caching, request deduplication, short timeouts, retry/backoff, and `TODO` hooks for future Supabase/REST integration.

## Run Locally

```bash
cd frontend
flutter pub get
flutter analyze
flutter test
flutter run -d chrome   # Web
flutter run -d linux    # Linux Desktop
```
