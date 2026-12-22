# Quick Budget

A simple, offline-first daily budget app designed for Google Pixel with **Material You** (dynamic color), one-tap expense logging, and a resizable **2×2 / 4×2** home-screen widget.

## Features
- **Daily budget**: Set your daily target (default **RM50**) in one tap.
- **One-tap logging**: Big, friendly buttons for **Food**, **Coffee**, **Fuel**, **Transport**, and **Other**, plus quick amount chips and an optional note.
- **Animated progress bar**: Smoothly shows how much budget is left today (turns amber when low, red when over budget).
- **Simple history**: Grouped by day with easy **Edit** and **Delete** actions for mistakes.
- **Material You & Dark Mode**: Adapts to your Pixel wallpaper colors on Android 12+, with Light / Dark / System mode toggle.
- **Resizable Pixel Widget (2×2 and 4×2)**: Shows today's remaining budget, a progress bar, and a quick **+** button that opens the app directly into the Add Expense sheet.
- **100% Offline-first**: All data is saved locally on your device using `SharedPreferences`.

## Build APK with GitHub Actions
Push this repository to GitHub and run the **Build Android APK** workflow (or push to `main`). Download the compiled `quick-budget-debug.apk` or `quick-budget-release.apk` from the workflow run's **Artifacts** section.

## Local Build
```bash
flutter pub get
flutter build apk --release
```
