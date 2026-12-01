# Tickr

Tickr is a Flutter app for remembering important dates and keeping track of short-term tasks. Events are saved on the device and synced to Supabase under your Google account. Tasks are stored on the device in Isar. Both use local notifications.

## Events and tasks

| | Events | Tasks |
| --- | --- | --- |
| When | A single date for a one-time event, or the same month and day each year for a yearly event | An editable due date and time |
| Reminders | A week before, a day before, and on the event date | One reminder at the selected due time |
| Storage | Isar with Supabase sync | Isar on the current device |
| Where to find them | Upcoming and Calendar tabs | Tasks tab |

**Upcoming** groups events into Today, This Week, Later, and Past. Yearly events can show the number of years since the original date. **Calendar** marks event dates and lists events for the selected day. **Tasks** groups items into Overdue, Today, Upcoming, and Completed. Completing or deleting a task cancels its reminder. Reopening a task schedules a reminder if its due time is still in the future.

## How it works

1. The app opens Isar, initializes local notifications and the device time zone, and connects to Supabase. Google sign-in supplies the tokens used to create the Supabase Auth session. The session unlocks the three main tabs.
2. The event and task repositories write changes to Isar first. Riverpod listens to Isar query streams so changes appear in the UI as soon as they are saved locally.
3. Event sync runs when the main screen opens and after event changes. It pushes pending edits and deletions to Supabase, then pulls the signed-in user's events into Isar. A UUID identifies each event across devices. Task changes stay in the local task collection.
4. Event changes rebuild the local event notification schedule. Task changes update that task's individual notification. Signing out clears both local collections and cancels all scheduled notifications. Synced events can be pulled back after signing in again. Local tasks are removed on sign-out.

### Current reminder behavior

- Event reminders are based on a **12:01 a.m. local time** event-day alert. The scheduler skips times that have already passed and queues up to 50 event notifications per rebuild.
- Each rebuild schedules the next occurrence of a yearly event. Later years are queued when the schedule is rebuilt after that occurrence passes.
- Event schedule rebuilds currently clear all pending notifications, including task reminders. Editing an incomplete task with a future due time schedules its reminder again.
- Local notifications are currently configured for Android. Allow notifications and exact alarms when prompted.

## Tech stack

| Area | Tools |
| --- | --- |
| App and state | Flutter, Dart (`^3.10.4`), Material, Riverpod |
| Local data | Isar 3, `isar_flutter_libs`, and `path_provider` |
| Cloud data and auth | Supabase Postgres, Supabase Auth, and `google_sign_in` |
| Calendar and formatting | `table_calendar` and `intl` |
| Reminders | `flutter_local_notifications`, `timezone`, and `flutter_timezone` |
| Development | `build_runner` and `isar_generator` for database code, `flutter_lints` for analysis, and `flutter_launcher_icons` for app icons |

## Run locally

1. Install Flutter with a compatible Dart SDK and set up an Android emulator or device with Google Play services.
2. Set your Supabase URL and client anon key in [main.dart](lib/main.dart). Enable Google in Supabase Auth and set `kGoogleWebServerClientId` in [auth_controller.dart](lib/features/auth/presentation/auth_controller.dart) to your Google OAuth web client ID. Register the Android application ID from [build.gradle.kts](android/app/build.gradle.kts) and your signing certificate's SHA-1 in Google Cloud.
3. Create `public.tickr_events` in Supabase. The sync service expects the following columns. Enable row-level security and allow authenticated users to select, insert, update, and delete their own rows using `auth.uid() = user_id`.

   | Columns | PostgreSQL type |
   | --- | --- |
   | `sync_id` | `uuid` with a primary key or unique constraint for upsert |
   | `user_id` | `uuid`, the owner's Supabase Auth user ID |
   | `title`, `notes` | `text` (notes are nullable) |
   | `event_date`, `created_at`, `updated_at` | `timestamptz` |
   | `is_recurring`, `is_deleted` | `boolean` |

4. Install dependencies and launch the app.

   ```sh
   flutter pub get
   flutter run
   ```

The generated Isar files are checked in. Regenerate them after changing an Isar model.

```sh
dart run build_runner build --delete-conflicting-outputs
```

## Project layout

- [lib/main.dart](lib/main.dart) initializes services and routes between login and the main tabs.
- [lib/core/](lib/core/) contains the Isar database provider, event sync service, local notification scheduler, and shared theme.
- [lib/features/auth/](lib/features/auth/) handles Google sign-in, Supabase sessions, and sign-out.
- [lib/features/events/](lib/features/events/) contains the event model, repository, Upcoming and Calendar screens, and the event editor.
- [lib/features/tasks/](lib/features/tasks/) contains the task model, local repository, Tasks screen, and the task editor.
