# MyAnime

An anime app built on the real [Kitsu API](https://kitsu.docs.apiary.io/), starting from the
[Section 7 base project](https://github.com/Atef-Mousa/flutter-course-section-7).
It survives what a real API does (nulls, errors, no internet, pagination limits) and has
login, search and per-user favourites.

Packages: `dio`, `go_router`, `shared_preferences` only.

## Screenshots

| Login | Home | Upcoming (fallbacks) |
|---|---|---|
| ![Login](docs/screenshots/login.png) | ![Home](docs/screenshots/home.png) | ![Upcoming](docs/screenshots/upcoming.png) |

| Search: no results | Favourites | No internet | Drawer |
|---|---|---|---|
| ![No results](docs/screenshots/no_results.png) | ![Favourites](docs/screenshots/favourites.png) | ![No internet](docs/screenshots/no_internet.png) | ![Drawer](docs/screenshots/drawer.png) |

Screenshots are from the **release APK** running on an Android emulator.

Screen recording (1:56, played at 1.35x): [docs/recording.webm](docs/recording.webm).
It shows: no internet → message + Retry, upcoming anime with fallbacks, a search with
no results, two accounts (sara, omar) with different favourites, and removing a
favourite on the Favourites page until it shows "No favourites yet".

## Project structure

Each file has one job.

```
lib/
├── main.dart                     opens SharedPreferences, runs the app
├── router.dart                   routes + login redirect
├── core/
│   ├── api_client.dart           the ONE Dio client (baseUrl, timeouts, headers)
│   ├── api_exception.dart        DioException → clear message (uses errors[0].detail)
│   └── local_storage.dart        SharedPreferences instance
├── models/
│   ├── anime.dart                null-safe Anime.fromJson
│   └── anime_page.dart           one page: items, hasNext (links.next), total (meta.count)
├── services/
│   ├── anime_service.dart        GET /anime (list, search, status, filter[id])
│   ├── auth_service.dart         sign up / log in / log out
│   └── favourites_service.dart   favourite IDs per user
├── pages/
│   ├── login_page.dart
│   ├── home_page.dart
│   └── fav_page.dart
└── widgets/
    ├── anime_card.dart
    ├── app_drawer.dart
    └── message_view.dart         message + Retry button
```

## Part A: professional networking

- **A1 Null-safe model.** `Anime.fromJson` checks the type of every field. `averageRating` is a
  `String?` (Kitsu sends `"82.31"` or `null`), `episodeCount` is an `int?`. The UI shows `N/A`,
  `? eps`, `No description` and a placeholder image. The service parses each item in its own
  `try`, so one broken anime is skipped and never breaks the page. The Home page has an
  **Upcoming** chip (`filter[status]=upcoming`) to see this.
- **A2 Errors.** When the body has an `errors` array, the message is `errors[0].detail`, so
  `page[limit]=25` shows *"Limit exceeds maximum page size of 20."* (to try it, set
  `AnimeService.pageSize = 25`). 400 and 406 also have their own messages for when there is no body.
- **A3 One client.** `ApiClient.dio` holds all `BaseOptions`. Services never set headers or timeouts.
- **A4 Sparse fieldsets.** Every request sends
  `fields[anime]=canonicalTitle,description,averageRating,posterImage,episodeCount`, and the
  card shows `canonicalTitle`, not the slug.
- **A5 Pagination.** 20 per page. An `_isLoading` flag stops double requests. Loading stops when
  `links.next` is missing. A small spinner shows at the bottom while the next page loads. If page 2
  or later fails, a SnackBar shows the error and scrolling again retries. Pull to refresh reloads
  page 1. A `_generation` counter drops late responses from an old search.

### A6: the release build

`flutter build apk` builds fine, but in the base project the release APK could not load anything:
every request failed as if there were no internet.

**What was missing:** `<uses-permission android:name="android.permission.INTERNET"/>` in
`android/app/src/main/AndroidManifest.xml`. Without it Android blocks all network access for the app.

**Why debug worked:** Flutter's template puts the INTERNET permission in
`android/app/src/debug/AndroidManifest.xml` (and `src/profile`), because the Flutter tool needs
it for hot reload, breakpoints and DevTools. Gradle merges that manifest only into debug/profile
builds. So in debug the app got the permission "by accident", and the release build, which uses
only `src/main`, did not. The fix is to declare it in the **main** manifest.

## Part B: features

- **B1 Accounts.** Username and password are saved in `shared_preferences` as a map, so many
  accounts can exist on one device. The current user is saved too, and `GoRouter.redirect`
  sends a logged-in user straight to Home and a logged-out user to Login.
  ⚠️ Saving passwords in `shared_preferences` is **not safe**. It is only for practice here.
- **B2 Search.** `filter[text]` with the same pagination as the main list, so you get *all*
  results. `meta.count == 0` shows `No results for "…"`. Clearing the field reloads the full list.
- **B3 Favourites.** The heart saves the anime **ID** under a key per user (`favourites_<user>`).
  The ID is better than the name: it is unique, it never changes (titles can repeat, be renamed or
  translated), and it is exactly what `filter[id]` needs. The Favourites page loads everything
  with **one** request: `GET /anime?filter[id]=1,5,11` (if a user had more than 20, Kitsu's page
  limit would need one request per 20 IDs). Removing an anime removes it from the list right away.
  A Drawer moves between Home and Favourites, and has Log out.

## Part C: spot the problem

Home has `debugPrint('Home: initState')`. Home and Favourites are plain `GoRoute`s.
The drawer uses `context.go`, and the heart icon in Home's AppBar uses `context.push` (Test 2).

**1. In Test 1, the heart on Home was updated. Why? What did the console show?**
`context.go('/fav')` replaces the whole stack, so the Home page was disposed. `context.go('/home')`
then built a brand-new Home, and its `initState` read the favourites again from storage, so the
heart was correct. The console printed `Home: initState` a second time. The cost: Home was rebuilt
from zero, refetched page 1 from the network and lost its scroll position.

**2. In Test 2, the heart on Home is still filled. Why? What did the console show?**
`context.push('/fav')` puts Favourites *on top* of Home. Home is not disposed, it just waits under
it with its old `State`. `pop()` only removes the top page, so Home is shown again without
`initState` running, and its `_favouriteIds` set is the copy it read before. The console did
**not** print `Home: initState` again.

**3. Which screen has the correct favourites, and which shows an old copy?**
Favourites is correct: it changed the saved data and updated its own list. Home shows an old copy:
it keeps its own `Set<String>` in its `State`, read once in `initState`, and nobody told it that
the data changed. Two screens each hold their own copy of the same data.

**4. How can you fix Test 2 with only what we know? What was hard or ugly?**
`context.push` returns a `Future` that completes on pop. So Home does
`await context.push('/fav'); if (!mounted) return; setState(() => _favouriteIds = FavouritesService.getIds().toSet());`
(see `_openFavourites` in `home_page.dart`). It works, but it's ugly: Home has to *know* that
Favourites might change favourites, every place that opens another screen needs the same
"reload after return" code, the drawer path behaves differently from the push path, and it reloads
everything even when nothing changed. Forget it in one place and the bug is back.

**5. With 10 screens showing favourites, would this fix still work well?**
No. Each screen keeps its own copy, so every navigation would need its own reload code, and
screens that are visible at the same time (a tab, a dialog, a badge in the AppBar) never "come
back" from a push, so they would need callbacks passed through many widgets. That's a lot of
repeated code and easy to miss. The real fix is **one shared source of truth** that all screens
listen to, and that notifies them when it changes. That is what state management gives us.

## Run

```
flutter pub get
flutter run
flutter build apk          # release APK: build/app/outputs/flutter-apk/app-release.apk
flutter analyze            # no issues
flutter test               # Anime.fromJson null-safety tests
```
