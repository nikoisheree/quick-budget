# Quick Budget

A simple, offline-first daily budget app designed for Google Pixel with **Material You** (dynamic color), one-tap expense logging, and a resizable **2×2 / 4×2** home-screen widget.

## Features
- **Daily budget**: Set your daily target (default **RM50**) in one tap, with support for **RM**, **USD**, **SGD**, and **EUR**.
- **9 expense categories & one-tap Quick Log**: Log **Food**, **Coffee**, **Fuel**, **Transport**, **Groceries**, **Bills**, **Shopping**, **Health**, and **Other**, with quick amount chips, payment methods, optional notes, and pin-able **Quick Log** shortcuts.
- **4 tabs**:
  - **Today**: Animated progress bar, mood indicator, savings advisory card, Quick Log grid, and today's expense list.
  - **History**: Multi-day grouped log with one-tap **Edit** and **Delete** (with Undo).
  - **Awards**: **12 badges**, Savings Tiers (**Starter** to **Diamond Saver**), XP & streaks, monthly calendar summary, and **00:00** daily reset rewards.
  - **Settings**: Profile/avatar editing, currency, theme mode, quick start guide replay, widget preview, JSON backup copy, clear today, and reset all data.
- **Material You & Dark Mode**: Adapts to your Pixel wallpaper colors on Android 12+, with Light / Dark / System mode toggle.
- **Resizable Pixel Widget (2×2 and 4×2)**: Shows today's remaining budget, a progress bar, and a quick **+** button that opens the app directly into the Add Expense sheet.
- **100% Offline-first**: All data is saved locally on your device using `SharedPreferences`.

## Build APK with GitHub Actions
Push this repository to GitHub and run the **Build Android APK** workflow (or push to `main`).
- Download the compiled **`quick-budget-apk`** artifact from the workflow run's **Artifacts** section.
- Pushes and manual `workflow_dispatch` runs also publish a versioned **GitHub Release** (`v1.0.<run_number>`) for automatic updates via **Obtainium**.

## Local Build
```bash
flutter pub get
flutter build apk --release
```
