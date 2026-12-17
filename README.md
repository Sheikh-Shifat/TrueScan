# TrueScan

FMCG product authenticity verification and smart shop inventory management (Round 1 Flutter Frontend Skeleton).

## Standalone Demo Link (Phone / Any Device)

- **Live Web App (GitHub Pages):** https://sheikh-shifat.github.io/TrueScan/
- **Repository:** https://github.com/Sheikh-Shifat/TrueScan

> Open the live link in Chrome/Safari on your phone and choose **Add to Home Screen** to run it as a standalone app.
> The repository's name is `TrueScan`, so the Pages path is case-sensitive; use `/TrueScan/`, not `/truescan/`.

### Automatic deployment

The GitHub Actions workflow in `.github/workflows/deploy-web.yml` builds and tests the Flutter web app, then deploys it to GitHub Pages when changes are pushed to `main` (and can also be started manually).

To enable deployment the first time, open the repository's **Settings → Pages** and set **Build and deployment → Source** to **GitHub Actions**. After that, pushes to `main` that change `frontend/` deploy automatically.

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
