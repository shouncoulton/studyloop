# StudyLoop

A spaced-repetition flashcard app for Android, built with Flutter. Cards are
scheduled with the SM-2 algorithm, the app works offline, and changes sync to
Firebase when a connection is available.

## Features

- Email and password accounts, with password reset
- Create, edit, search and delete decks and cards
- Study sessions that rate each card Again, Hard, Good or Easy
- Dashboard with due cards, streak and activity heatmap
- Statistics for reviews, accuracy and card maturity
- Offline use, with an offline banner and sync status
- Dictionary lookup to fill in a card's answer (English)

## Architecture

MVVM with a repository pattern. Screens watch Riverpod providers, which use
repositories. The local Drift database is the source of truth for the UI, and
Firestore holds the remote copy.

```
lib/
  app/        router, theme, navigation shell
  core/       errors and validators
  domain/     models, SM-2 scheduler, statistics
  data/       local database, remote clients, repositories, sync
  features/   one folder per screen area
  shared/     reusable widgets
```

### How sync works

1. Each local change is saved together with an entry in an outbox table.
2. A sync first downloads changes newer than the last download, then uploads
   the outbox.
3. Conflicts are resolved by "last write wins", using `updatedAt`.
4. Deletes are soft, so other devices learn about them.

## Setup

Requires Flutter 3.50 or later and an Android device or emulator.

```bash
flutter pub get
flutter run
```

### Using your own Firebase project

The repository is configured for the author's Firebase project. To use your own:

1. Create a project and enable Email/Password authentication and Firestore.
2. Run `flutterfire configure`.
3. Run `firebase deploy --only firestore:rules --project <your-project-id>`.

### After changing database tables

```bash
dart run build_runner build
```

## Tests and release build

```bash
flutter analyze
flutter test
flutter build apk --release
```

## Credits

Definitions come from the [Free Dictionary API](https://dictionaryapi.dev/),
using Wiktionary content licensed under CC BY-SA.
