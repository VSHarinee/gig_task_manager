# gig_task_manager

An offline-first Flutter task management application built for gig workers as a WhatBytes technical assignment, using **Riverpod** (`flutter_riverpod`) for state management, **Firebase Authentication** and **Cloud Firestore** for cloud sync, and **`shared_preferences`** for local offline caching.

## Features

- **Authentication & User Profiles:** Email/password sign-in and registration via Firebase Auth with user-scoped data mapping and auth-state routing (`AuthGate`).
- **Task CRUD & Validation:** Create, edit, toggle completion, and delete tasks with title validation, priority levels (`Low`, `Medium`, `High`), and past due-date guards.
- **Schedule Grouping & Filtering:** Automatically groups tasks into schedule sections (`Overdue`, `Today`, `Tomorrow`, `This Week`, `Later`) and supports filtering by completion status and priority.
- **Swipe & Card Actions:** Swipe right to edit, swipe left to delete (with confirmation), or tap controls directly on each task card.
- **Offline Caching & Sync:** Persists tasks locally with `shared_preferences` and syncs with Cloud Firestore under `users/{uid}/tasks`.
- **First-Time Dashboard Tour:** Displays a one-time, step-by-step usage guide on the task dashboard for new users, tracked locally via `shared_preferences`.
- **Unified Theme & Background:** Centralized theme configuration in `lib/main.dart` paired with a shared background asset (`assets/images/app_background.png`).

## Project Structure

```text
lib/
├── main.dart
├── models/
├── providers/
├── screens/
├── services/
└── widgets/
assets/
└── images/
    └── app_background.png
```
## Versions & Dependencies

- **Application Version:** `<version from pubspec.yaml, e.g., 1.0.0+1>`
- **Flutter SDK:** `<output of flutter --version>`
- **Dart SDK:** `<output of dart --version>`
- **State Management:** `flutter_riverpod` (`<version from pubspec.yaml>`)
- **Backend & Auth:** `firebase_auth`, `cloud_firestore` (`<versions from pubspec.yaml>`)
- **Local Storage & Utilities:** `shared_preferences`, `intl`, `uuid` (`<versions from pubspec.yaml>`)

To pull exact local versions before committing, run `flutter --version` and check `pubspec.yaml` in `D:\gig_task_manager`.
## Getting Started

1. **Install dependencies:**
```bash
flutter pub get

```


2. **Configure Firebase:**
* Ensure Firebase is initialized for your target platform (such as placing `android/app/google-services.json` for Android) and Cloud Firestore / Email-Password Auth are enabled in your Firebase project.


3. **Run the app:**
```bash
flutter run

```



## Flutter Resources

* [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
* [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)
* [Flutter Online Documentation](https://docs.flutter.dev/)

```

```
