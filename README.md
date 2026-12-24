# MyBookShelf — Personal Reading Tracker

A Flutter mobile application for discovering books via a live public API, saving them to a personal shelf in Cloud Firestore, and tracking reading progress, ratings, and personal notes.

## Project Idea

Readers often start multiple books or want a quick way to search for titles and keep track of how many pages they have finished. **MyBookShelf** lets each user create an account, search millions of real books from Open Library, save books to their personal shelf, update pages read and reading status (`Want to Read`, `Reading`, `Finished`), rate books from 1 to 5 stars, and record notes.

## Main Features

- **Firebase Email & Password Authentication**: Registration, sign in, password reset, sign out, and automatic session state listening via `authStateChanges()`.
- **Live Book Discovery (Open Library API)**: Searches real book metadata (title, author, publish year, median page count, cover art, and subject) over HTTPS without requiring an API key.
- **Personal Shelf in Cloud Firestore**: Real-time shelf updates with `StreamBuilder`, reading summary cards (total books, currently reading, finished books, total pages read), status filters, custom book entry, progress updates, and book deletion.
- **Interactive Reading Progress**: Increment/decrement pages by 10, type exact page counts and total pages, select reading status, rate 1–5 stars, and edit notes.

## Object-Oriented Design

Defined in `lib/models/book_item.dart`:

- **Abstraction**: `abstract class ReadingMaterial` models common reading item fields (`id`, `title`, `author`, `coverUrl`, `publishYear`) and declares abstract methods `getCategoryLabel()` and `getReadingSummary()`.
- **Inheritance & Polymorphism**: `ApiBook` (for Open Library search results) and `SavedBook` (for Firestore documents) both `extend` `ReadingMaterial` and `@override` `getCategoryLabel()` and `getReadingSummary()` with subclass-specific output.
- **Encapsulation**: `SavedBook` keeps `_pagesRead`, `_totalPages`, `_rating`, `_status`, and `_notes` private with read-only getters and validated update methods (`updateProgress()`, `updateTotalPages()`, `setRating()`, `setStatus()`, `updateNotes()`) so invalid values such as negative pages or ratings outside `0..5` are prevented.

## External API

- **Provider**: Open Library Search API (Internet Archive)
- **Endpoint**: `https://openlibrary.org/search.json?q=<query>&fields=key,title,author_name,first_publish_year,number_of_pages_median,cover_i,subject&limit=15`
- **Covers**: `https://covers.openlibrary.org/b/id/<cover_i>-M.jpg` (falls back to local `images/book_placeholder.png` when unavailable)
- **Authentication**: Public endpoint (no secret API key required)

## Database & Security Rules

- **Database**: Cloud Firestore (`books` collection)
- **Document fields**: `userId`, `userEmail`, `workKey`, `title`, `author`, `coverUrl`, `publishYear`, `pagesRead`, `totalPages`, `rating`, `status`, `notes`, `createdAt`
- **Security Rules (`firestore.rules`)**: Prototype rules restricting reads, creates, updates, and deletes to the authenticated document owner (`request.auth.uid == resource.data.userId`), validating field types, ranges, and immutable ownership fields (`userId`, `userEmail`, `workKey`, `createdAt`).

## Setup & Running Instructions

> **Supported Platforms:** **Android** (emulator or physical device) and **Web (Chrome)**. Windows desktop is not configured for Firebase in this project.

1. **Install Flutter dependencies**:
   ```bash
   flutter pub get
   ```
2. **Run the app** (Firebase is already configured for Android and Web via `lib/firebase_options.dart` and `android/app/google-services.json`):
   ```bash
   # Web (Chrome)
   flutter run -d chrome

   # Android Emulator / Device
   flutter run
   ```
   Open the app and tap **Create an account** to register and start adding books to your personal shelf.
3. **Optional — Connect your own Firebase project** (only if you want to deploy a separate backend):
   ```bash
   firebase login
   firebase projects:create <your-project-id> --display-name "BookTracker"
   flutterfire configure --project=<your-project-id> --platforms=android,web
   firebase deploy --only auth,firestore
   ```
4. **Run unit and widget tests**:
   ```bash
   flutter test
   ```

## Troubleshooting & Evaluator Notes

- **Use Android or Chrome (Not Windows Desktop)**: `lib/firebase_options.dart` is generated for `android` and `web` only. Running on Windows desktop will throw an `UnsupportedError`.
- **First-Time Run**: Always run `flutter pub get` after cloning the repository to fetch all required Flutter and Firebase dependencies.
- **Clean Rebuild**: If switching machines or Flutter/Gradle SDK versions, run `flutter clean` followed by `flutter pub get` before running the app.

