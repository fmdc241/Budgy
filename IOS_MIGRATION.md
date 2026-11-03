# Continue Budgy migration on a Mac

The current Android app is version 1.9.5 (build 36). This repository contains
the latest app source, including manual bill payments, wallet reconciliation,
weekly budget periods, PayLater, notifications, and backup/restore logic.

## Backup transfer

Personal financial data is deliberately excluded from Git. Copy the private
`backups/iphone-migration-2026-11-03/` folder from the Windows computer to the Mac
separately using a USB drive or private file transfer.

The folder contains:

- `Budgy-iPhone-migration.json`: validated app-format backup for import.
- `budgy.db`: original Android SQLite database snapshot.
- `Budgy-Android-full-backup.tar`: database, Android preferences, and existing
  automatic backup. Android preference and notification files cannot simply
  replace iOS preferences or scheduled notifications.

Do not commit these files. Keep the original backup unchanged and compare record
counts, wallet balances, savings, payment statuses, and budgets after restoring.

## Remaining iPhone work

1. Open this project in Codex on the Mac and inspect the iOS toolchain.
2. Implement the `budgy/files` method channel for iOS. It currently exists only
   in Android's MainActivity; iOS AppDelegate has no matching handlers.
   BackupService needs `saveTextFile`, `openTextFile`, and `saveAutomaticBackup`.
3. Verify notification initialization, permissions, file picking, and SQLite
   behavior on iOS. Avoid generating new recurring transactions or PayLater
   payments during verification without reviewing their effects.
4. Configure signing with the user's Apple account, build, and install on the
   iPhone. Obtain access to any existing iPhone Budgy data before replacing it.
5. Import the JSON backup, verify the restored records and balances, then set up
   iPhone notification preferences separately.

The Android phone retains its original data and normal release build. No iPhone
installation or data import has been completed yet.
