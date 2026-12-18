# Field Visits

A small Flutter app for logging shop visits. Visit records are stored locally in SQLite, and the home screen lists today's visits with their sync status.

## Run it

```sh
flutter pub get
flutter run
```

Run the tests with:

```sh
flutter test
```

## Sync behavior

The app uses a fake sync endpoint; there is no server integration yet. New visits are queued locally and sent in the background. The endpoint waits briefly and sometimes fails. Failed visits show a **Failed** badge and retry with exponential backoff, starting at one second and capped at five minutes. A successful retry changes the badge to **Synced**.

Use the **Offline** switch in the home screen's app bar to simulate having no connection. While enabled, every sync attempt fails; turn it off to let eligible visits sync again.

## Codex

I used Codex to build the visit model and SQLite storage, add Riverpod providers and screens, implement simulated sync and retries, and write a sync service unit test. I reviewed the generated changes and asked Codex to fix the startup race revealed by that test.

## Next steps

- Connect a real sync API and define server-side conflict handling.
- Add visit editing, search, and history beyond today.
- Expand tests for offline mode, retry limits, and persistence.
