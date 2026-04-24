# Changelog

## 2026-04-10 — Firebase signup/login and home dashboard

### Summary
This session implemented end-to-end Firebase authentication and a real Firestore-backed home dashboard. The app was updated so:
- Signup now creates an Auth user and saves profile data to Firestore.
- Login now authenticates users and navigates to the dashboard.
- The home page was rebuilt to display personalized content, announcements, discussions, search, dynamic tags, and CRUD actions.
- Several bugs were fixed, including Firestore data typing, async context safety in dialogs, and correct success navigation after signup.

### Files changed
- `lib/widgets/signup_form.dart`
- `lib/widgets/login_form.dart`
- `lib/pages/login.dart`
- `lib/pages/signup.dart`
- `lib/pages/home.dart`

### Detailed changes

#### `lib/widgets/signup_form.dart`
- Added a fully working Firebase signup flow using `FirebaseAuth.instance.createUserWithEmailAndPassword`.
- Added Firestore persistence: saved `username`, `email`, `phone`, and `createdAt` into `users` collection.
- Implemented a multi-step signup UX with step state, validation, and per-field progress.
- Added loading state tracking via `_isSubmitting` to disable submit buttons while requests are pending.
- Improved error handling: mapped Firebase auth error codes to friendly messages and showed `SnackBar` feedback.
- Ensured success navigation only occurs after signup and Firestore writes complete.
- Fixed the previous bug where signup succeeded but still showed a generic error by using a dedicated `signupSuccess` boolean.

#### `lib/widgets/login_form.dart`
- Added a new login form component with email/password input and validation.
- Implemented `FirebaseAuth.instance.signInWithEmailAndPassword` for login.
- Added submit state and disabled login button while authenticating.
- Added friendly error messages for invalid credentials and account issues.
- On successful login, replaced the current route with `CommunityDashboard`.

#### `lib/pages/login.dart`
- Added a `LoginPage` wrapper screen for the login form.
- Added navigation from login to signup (`SignUpPage`) using `Navigator.pushReplacement`.
- Built a clean login page layout with app bar and form container.

#### `lib/pages/signup.dart`
- Added a `SignUpPage` wrapper screen for the signup form.
- Added navigation from signup to login using `Navigator.pushReplacement`.
- Built a clean signup page layout and kept the UI consistent with the app theme.

#### `lib/pages/home.dart`
- Rewrote `home.dart` to become a Firestore-backed community dashboard.
- Added username loading from Firestore `users` collection and displayed it in the header.
- Added a search bar that filters announcements and discussions by title/body.
- Added announcements stream using `StreamBuilder` on `announcements`, sorted by `createdAt`.
- Added create/edit/delete dialogs for announcements.
- Added discussions stream using `StreamBuilder` on `discussions`, sorted by `likes` and `createdAt`.
- Added discussion post dialogs with title, body, and comma-separated tags.
- Added dynamic top discussion tags extracted from Firestore discussion documents, not hardcoded.
- Added a tag filter so users can select popular tags to refine discussion results.
- Added owner-only edit/delete actions for announcements and discussions.
- Added discussion like support using `likedBy` arrays and `likes` counts to avoid duplicate likes.
- Added several UI features: action buttons, chips, cards, bottom navigation, and date formatting.

### Bug fixes and implementation details
- Fixed Firestore snapshot access by casting `DocumentSnapshot.data()` to `Map<String, dynamic>` before indexing.
- Replaced unsafe `Navigator.of(context).pop()` inside dialog async callbacks with `Navigator.of(dialogContext).pop()` to avoid using a stale `BuildContext` after awaits.
- Added `mounted` checks inside async logic to prevent state updates after widget disposal.
- Removed an unnecessary cast that was flagged by `flutter analyze`.
- Confirmed `flutter analyze lib/pages/home.dart` reports no issues after the fix.

### Conceptual implementation notes
- Signup and login are now separated into reusable form widgets backed by `StatefulWidget` controllers and validators.
- The home page uses real-time Firestore listeners with `StreamBuilder`, so announcements and discussions update live.
- Search and tag filters are computed in Dart as a post-query filter, allowing fast user-side filtering while preserving real-time streams.
- Firestore writes are split into create and update paths so the same dialog can be used for both new and edit actions.
- The app follows a straightforward auth flow: signup creates both Firebase auth user and Firestore profile, login authenticates users, and the dashboard loads personalized data.

### Notes
- No package or `pubspec.yaml` dependency changes were required in this session.
- The changes are focused on Firebase authentication, Firestore persistence, UI flow, and dashboard CRUD functionality.
