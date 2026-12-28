# Chronix for iOS and watchOS

SwiftUI app for iOS 18 or later, with a watch app for watchOS 11.5 or later. It uses the same backend as the web and Android apps, over REST or GraphQL. Switch under Settings, API protocol; REST is the default.

## Run

1. Start the backend (see [backend README](../../backend/vapor-be/README.md)).
2. Open `Chronix/Chronix.xcodeproj` in Xcode.
3. Choose the `Chronix` scheme and a simulator, then Run.

To run on a device, select your own team under Signing & Capabilities. The app and the watch app use the App Group `group.com.jatin.chronix`, so change the identifiers if your team cannot use them.

## Backend address

The default is `http://127.0.0.1:8080/api`, which reaches your computer from the simulator. Override it with the launch argument (Product, Scheme, Edit Scheme, Arguments):

```
-APIBaseURL https://your.host/api
```

GraphQL is expected at `/graphql` beside `/api`.

## Layout

| Folder under `Chronix/Chronix/Modules` | What is in it |
| --- | --- |
| `Core/Network` | REST and GraphQL clients behind one `APIClient` protocol |
| `Core/Data`, `Core/Persistance` | Repository and Core Data cache |
| `Core/Preferences` | Settings and reminders |
| `Core/Watch` | Sends events to the watch |
| `Core/Design` | Theme, motion and the unsaved-changes prompt |
| `Events`, `Guests`, `Login`, `Settings` | Screens and view models |

The watch app is in `Chronix/ChronixWatch Watch App`.

## Behaviour worth knowing

- The login token is kept in the Keychain.
- Venue search runs only when you ask, because OpenStreetMap does not allow search-as-you-type.
- Text is in `Resources/Localizable.xcstrings` (English, Spanish, Hindi).
- There is no test target yet.
