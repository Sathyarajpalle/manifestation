# Manifest — Phases 1, 2 and 3

Manifest is a local-first Flutter Android app for personal affirmations, sequential reminders and Pinterest-inspired vision boards.

## Requirements

- Flutter stable (Flutter 3.24+ recommended)
- Android Studio or Android SDK command-line tools
- Android device or emulator (Android 6.0 / API 23 or newer)

## Create the Android platform scaffold

This source bundle contains the Dart application and native Kotlin notification engine. Generate the Android platform files on a machine with Flutter installed:

```bash
./bootstrap_android.sh
flutter run
```

The bootstrap script runs `flutter create`, installs dependencies, generates the Android launcher icons from `assets/icon/manifest_icon.png`, and applies the existing Phase 2 Kotlin notification bridge. If you already have an Android scaffold, run `flutter pub get` and `./scripts/apply_android_phase2.sh` only when you need to reinstall the bridge.

## Phase 1 — Affirmations

- Create affirmations with a category.
- Edit and delete affirmations.
- Activate/deactivate affirmations.
- Local persistence using SharedPreferences.
- Starter affirmations on first launch.
- Lavender, calm home screen with affirmation cards.

## Phase 2 — Android notification engine

- Native Android notification channels.
- Notification permission and exact-alarm permission checks.
- Smart schedules (1–12 reminders in a daily window).
- Custom daily clock times.
- One-time reminders from 1 minute to 7 days.
- Sequential affirmation sessions in one ongoing Android notification.
- Intermediate affirmations show **Next** and **Done**.
- The final affirmation shows **Finish** only. Finish closes the session.
- Reboot, app-update, time-zone-change and exact-alarm-permission-grant schedule recovery.
- Inexact allow-while-idle fallback when exact-alarm access is unavailable.

Android renders notification action buttons using its system UI. The app controls the labels and actions, but not the full Flutter card layout inside the notification drawer.

## Phase 3 — Vision Board and appearance

- Create multiple vision boards.
- Pick multiple images from the device gallery.
- Copy selected images into app-private storage so they remain available after the picker closes.
- Pinterest-inspired masonry board and image layouts.
- Add, edit and remove image captions.
- Remove individual images or delete a complete board.
- Persist board metadata and image paths locally.
- Six complete atmosphere palettes with coordinated backgrounds, surfaces, accents, text, and borders. Still Sage is the default; Still After Dark is the dedicated dark option, and the other palettes also adapt to system dark mode.
- Theme previews and selection remain available from the Home screen palette button.

## Local data and privacy

The app does not require an account or network connection for these features. Affirmations and board metadata are stored locally. Vision-board images are copied into the app's private documents directory. Uninstalling the app removes app-private data unless the user has a device backup.

## Known limitations / verification

- Profile is implemented as a private, local-only profile editor.
- Vision-board image files are stored locally and are not cloud-backed up or synchronised.
- The app source bundle has not been compiled in this authoring environment because Flutter and the Android SDK are not installed here. Run `flutter pub get`, `flutter analyze` and test on a physical Android device before release.
- Force-stopping the app from Android settings prevents alarms and boot receivers from running until the user launches it again. Some manufacturers impose additional battery/background restrictions.
- Android exact-alarm access is subject to OS policy. If unavailable, fallback alarms may be delivered later than requested.

## Project structure

```text
lib/
  core/theme/                  Light/dark themes and persisted theme preference
  data/models/                 Affirmation and vision-board models
  data/repositories/           Local persistence
  features/affirmations/       Affirmation controller and editor
  features/home/               Dashboard and navigation drawer
  features/notifications/      Notification settings and Flutter bridge
  features/vision_board/       Board gallery, masonry layout and captions
  main.dart                    App entry point
scripts/
  NotificationEngine.kt        Native Android AlarmManager/notification engine
  apply_android_phase2.sh      Installs Kotlin bridge and manifest receivers
```

## Useful commands

```bash
flutter doctor
flutter pub get
flutter analyze
flutter test
flutter build appbundle --release
```

## Notification verification checklist

1. Open the Home screen palette button and try Still Sage, Warm Linen, Misty Blue, Rose Clay, Olive Grove, and Still After Dark.
2. Allow Android notification permission and exact-alarm access where available.
3. Send a test notification and confirm it appears.
4. With at least two active affirmations, verify the first notification has Next and Done.
5. Tap Next until the final affirmation. Verify the final notification has only Finish.
6. Tap Finish and confirm the notification is dismissed.
7. Schedule a one-time reminder for 1–2 minutes and verify delivery with the screen locked.
8. Verify daily smart/custom schedules and reboot recovery on a real Android device.

Build and test on a real Android device before treating notification delivery as production-verified.


## Phase 3.1 — Profile and visual customisation (1.3.0)

This update builds on the existing Phase 1 and Phase 2 project rather than replacing its notification engine.

### Included in this update
- A consistent dark palette for notification settings, cards, labels, dividers, and introductory panels; light mode remains warm ivory and lavender.
- A private, local-only profile with editable display name, profile photo, short bio, personal intention, and local affirmation/vision-board counts.
- Vision-board collections and individual boards offer only **Grid 2** (default) or **Scroll**; Grid 3 is not included.
- Traditional gallery frame styling inspired by West Elm Traditional Gallery Frames: walnut (default), wheat, brass and black finishes, with a layered mat effect.
- Per-image frame choices (traditional gallery finishes, rounded, Polaroid, vintage, minimal, botanical, floral Polaroid, rose scrapbook, linen matte, film and lace); photos and videos scale proportionally within their frames, and videos autoplay muted with looping controls.
- Caption styles (serif, handwritten, modern, elegant), adjustable text size, bold toggle, and caption colour choices.
- Tap an image to open an immersive full-screen viewer with pinch zoom.
- Existing Phase 2 notification scheduling, exact-alarm handling, reboot recovery, and final-notification Finish-only action are preserved.

### Privacy
Profile details and selected images are stored in the app's private local storage. This update does not add accounts, public profiles, analytics, or cloud sync.

### Build and verification
Run `flutter pub get`, `./scripts/apply_android_phase2.sh`, `flutter analyze`, then `flutter run`. The source package was updated here, but a Flutter SDK/device was not available in this environment, so compilation and on-device rendering still need to be verified on the Android development machine.


## Phase 3.2 — Refined vision boards and profile greeting

- Both the vision-board collection and each board’s media view default to **Grid 2** and can be switched to **Scroll**. Grid 3 has been removed.
- Vision-board entries can contain photos or videos (videos are selected separately from the media picker and play inline in their vision-board frame).
- Added a traditional gallery frame treatment inspired by West Elm’s Traditional Gallery Frames, with walnut as the default and wheat, brass and black finish choices. The design uses a substantial outer frame and an inset mat; botanical, film, lace, rounded, Polaroid, vintage and minimal styles remain available.
- The profile editor collapses after **Save changes**. The saved profile shows the display name, bio and intention beneath the profile photo; tap the edit icon to change them again.
- The home screen greets the user by their saved display name and shows their profile avatar. Bio and intention remain exclusively on the profile page.

Run `flutter pub get` after extracting the project so the `video_player` dependency is installed. The vision-board media cards now play selected local videos inline with tap-to-play/pause, seek controls, mute and looping options, loading/error states, and controller disposal when the card is removed or the view is closed. Run `dart run flutter_launcher_icons` to regenerate Android launcher icon resources if you change the icon. Then run `flutter analyze` and build/test on an Android device. The gallery frame is a stylised, app-native interpretation of the West Elm reference rather than a pixel-exact reproduction.


## Phase 3.3 — Home, caption typography and affirmation tracking

- Home header uses the Manifest sparkle mark at the top-right; the user's photo remains in the home greeting card.
- Home greeting uses the saved profile name and displays a warm welcome.
- Added a lifetime affirmation-created counter. It increments only when a new affirmation is created and is persisted with SharedPreferences, so it survives app restarts and deleted affirmations do not erase the historical total.
- Expanded caption font choices using Android system font families (serif, cursive, monospace, condensed, light and small-caps variants) without runtime font downloads.
- Android reminder notifications use an expanded, affirmation-card style with a distinct title, quote treatment, accent tint and the existing Next/Done/Finish flow. Android still controls the final notification drawer layout.

### Validation
The archive and source edits are checked, but this environment does not include Flutter/Dart or the Android SDK. Run `flutter pub get`, `flutter analyze`, and build/test on an Android device before release.


## Phase 5 — Inline vision-board video and launcher icon (1.6.0)

- Vision-board videos now load through Flutter's `video_player` plugin and render inside their existing frame/card.
- Tap the video area or play control to play/pause; scrub the timeline; toggle mute and looping. Playback starts only after a user tap, and videos are muted and looped by default.
- Loading and unsupported/missing-file states are shown inside the card. The player pauses and releases its controller when the card is disposed or the board view is closed.
- Added a custom lavender journal-and-sparkle Manifest launcher icon at `assets/icon/manifest_icon.png`. Android legacy/adaptive launcher icon generation is configured in `pubspec.yaml` and runs during `bootstrap_android.sh`.

### Validation
The source archive is structurally checked. Flutter/Dart and Android SDK are not available in this authoring environment, so run `flutter pub get`, `flutter analyze`, and an Android device build/playback test before release.

## Affirmation notification flashcard styling (1.7.1)

The native Android notification uses Android's standard notification template for reliable display across device manufacturers. The affirmation is emphasized with bold serif, lavender-toned text; expanding the notification adds the progress indicator and quieter breathing/grounding text. Android supplies the notification layout and action area, preserving its system behavior and the existing Done/Next/Finish flow. Notification scheduling, alarm IDs, and stored affirmation rotation are unchanged.

When regenerating the Android notification bridge, run `./bootstrap_android.sh` (if the Android scaffold is not present) and then `./scripts/apply_android_phase2.sh`. The latter copies the custom notification layouts from `scripts/notification_layouts/` into Android resources.
