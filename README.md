# Quick Budget

A simple, offline-first daily budget app designed for Google Pixel with **Material You** (dynamic color), one-tap expense logging, and a resizable **2×2 / 4×2** home-screen widget.

## Features
- **Daily budget**: Set your daily target (default **RM50**) in one tap, with support for **RM**, **USD**, **SGD**, and **EUR**.
- **9 expense categories & one-tap Quick Log popup**: Log **Food**, **Coffee**, **Fuel**, **Transport**, **Groceries**, **Bills**, **Shopping**, **Health**, and **Other**, with time-of-day quick amount presets, payment methods, optional notes, and pin-able **Quick Log** shortcuts that open a compact popup with `+/-` price adjusters, last-used payment memory, and a **3-second Undo**.
- **Receipt / payment-text paste parser**: Paste SMS or e-wallet payment text inside the Add Expense sheet to auto-fill amount, category, payment method, and note — 100% on-device with zero notification-listener permissions.
- **Live pace indicator & escalating sarcasm tiers**: Track whether you're **On Track**, **Tight**, or **Over** (factoring in upcoming fixed bills and time of day), and choose **Gentle**, **Cheeky**, or **Savage** tone with personalized end-of-day verdicts.
- **4 tabs**:
  - **Today**: Animated progress bar, pace pill, mood indicator, savings advisory card, Quick Log grid, and today's expenses (swipe-to-edit).
  - **History**: Multi-day grouped log with swipe-to-edit (with optional confirmation lock) and **Delete** (with Undo).
  - **Awards**: **12 badges**, Savings Tiers (**Starter** to **Diamond Saver**), XP & streaks, monthly calendar **heat-strip**, shareable **End-of-Day Summary Card**, and **00:00** daily reset rewards.
  - **Settings**: Profile/avatar editing, currency, sarcasm tier, upcoming fixed bills, backup reminder, **encrypted JSON backup (export/import)**, **CSV export**, **Load Sample Week** sandbox, quick start guide replay, widget preview, clear today, and reset all data.
- **Privacy Eye (`Blur Balances` + `FLAG_SECURE`)**: Mask all monetary amounts with one tap and hide Android recents/app-switcher thumbnails automatically (zero extra permissions).
- **Material You & animated Light / Dark / System theme**: Adapts to your Pixel wallpaper colors on Android 12+ with smooth sun/moon icon and theme crossfade transitions.
- **Resizable Pixel Widget (2×2 and 4×2)**: Shows today's remaining budget, a progress bar, and a quick **+** button that opens the app directly into the Add Expense sheet.
- **100% Offline-first**: All data is saved locally on your device using `SharedPreferences`. No ads, no cloud, no tracking.

## Build APK with GitHub Actions
Push this repository to GitHub and run the **Build Android APK** workflow (or push to `main`).
- Download the compiled **`quick-budget-apk`** artifact from the workflow run's **Artifacts** section.
- Pushes and manual `workflow_dispatch` runs also publish a versioned **GitHub Release** (`v1.0.<run_number>`) for automatic updates via **Obtainium**.

## Local Build
```bash
flutter pub get
flutter build apk --release
```
