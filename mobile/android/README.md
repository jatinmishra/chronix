# Chronix for Android

Kotlin, Jetpack Compose and Material 3. It uses the same backend API as the web and iOS apps,
over REST or GraphQL. Switch under Settings, API protocol; REST is the default.

## Run

Needs JDK 17 or newer and the Android SDK (platform 36). Android Studio can open this folder directly.

From the command line, point Gradle at the SDK with `ANDROID_HOME` or a `local.properties` file
containing `sdk.dir=/path/to/Android/sdk`, then start the backend (see `backend/vapor-be`) and:

```bash
./gradlew installDebug
```

```bash
./gradlew testDebugUnitTest lintDebug
```

## Backend address

| Build | Default | HTTP allowed |
| --- | --- | --- |
| Debug | `http://10.0.2.2:8080/api` (your computer, seen from the emulator) | only `10.0.2.2` and `localhost` |
| Release | a placeholder that does not resolve | no, HTTPS only |

Override either with `-Pchronix.apiBaseUrl=https://your.host/api`.

On a physical device over USB, forward the port and use `localhost`:

```bash
adb reverse tcp:8080 tcp:8080
```

```bash
./gradlew installDebug -Pchronix.apiBaseUrl=http://localhost:8080/api
```

## Layout

| Folder under `app/src/main/java/com/jatin/chronix` | What is in it |
| --- | --- |
| `data` | API client, models, token and settings storage, offline cache |
| `domain` | Dates, event status, calendar grid and editor drafts (unit tested) |
| `reminders` | Local notifications |
| `ui` | Compose screens |

`AppViewModel` holds the app state and the screen stack.

## Behaviour worth knowing

- The login token is encrypted with an Android Keystore key. Nothing is backed up or copied to another device.
- The last events and guests are kept on the device and shown when the server cannot be reached.
- Venue search runs only when you press Search, because OpenStreetMap does not allow search-as-you-type.
- Reminders are set on the device from the saved events, and set again after a restart or an update.
- Text is in `res/values`, `values-es` and `values-hi`, with translations taken from the iOS app.

## Differences from the iOS app

- No map preview on an event. A Google map needs an API key; **Directions** opens the installed maps app instead.
- No watch app (Wear OS).
- Call and email are on the guest's screen, not swipe actions.
- Animations are simpler: a check mark replaces the Lottie success animation.
