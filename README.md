
# <img width="34" height="34" src="https://github.com/user-attachments/assets/654b8eff-2c86-4e50-a464-5157377fc77d" /> Chronix - Full Stack Event Management

Welcome to the official **monorepo** for the **Chronix Event Management** application.  
This project is a full-stack solution designed to provide a seamless experience for managing events and guests across multiple platforms.

This repo is built to be used as a full stack development learning launchpad. It is designed to mimic a real production software product.
Improvements and additions are welcome!

## 🧩 Tech Stack

This repository contains the complete codebase for:

- **Backend API** – **Swift** and **Vapor**, serving the same features over **REST** and **GraphQL**
- **iOS and watch apps** – **SwiftUI**
- **Android app** – **Kotlin** and **Jetpack Compose**
- **Web application** – **Next.js** and **React**

```mermaid
flowchart LR
    web[Web] & ios[iOS + watch] & android[Android] -->|REST or GraphQL| api[Vapor API]
    api --> db[(PostgreSQL)]
    api --> osm[OpenStreetMap Nominatim]
```

Every client has a REST / GraphQL switch in Settings, so you can compare the two against the same data. REST is the default.

---

## 📂 Monorepo Structure

```
chronix/
├── backend/vapor-be        # Swift/Vapor server (REST and GraphQL)
├── mobile/ios/             # SwiftUI iOS and watchOS apps
├── mobile/android/         # Kotlin/Compose Android app
└── web/react-web           # Next.js/React web application
```

## 🚀 Quick start

Start the backend first, then any client. Each part's README covers setup.

| Part | Run | Test | Guide |
|---|---|---|---|
| Backend | `cd backend/vapor-be && swift run` | `swift test` (needs a test database) | [README](backend/vapor-be/README.md) |
| Web | `cd web/react-web && npm ci && npm run dev` | `npm run lint && npm run typecheck && npm test` | [README](web/react-web/README.md) |
| iOS + watch | open `mobile/ios/Chronix/Chronix.xcodeproj` | build the `Chronix` scheme | [README](mobile/ios/README.md) |
| Android | `cd mobile/android && ./gradlew installDebug` | `./gradlew testDebugUnitTest lintDebug` | [README](mobile/android/README.md) |

## ✨ What the apps do

- Sign up, log in and manage your profile
- Create, edit and delete events and guests, and invite guests to events
- Month calendar, upcoming and past events
- Venue search with OpenStreetMap
- Theme, language (English, Spanish, Hindi), time zone, week start and event reminders
- A warning before unsaved changes are discarded

## 🎓 What to study here

| Topic | Where |
|---|---|
| REST routes | `backend/vapor-be/Sources/App/Controllers` |
| GraphQL schema, resolvers and query limits | `backend/vapor-be/Sources/App/GraphQL` |
| Business logic shared by both APIs, per-user data access | `backend/vapor-be/Sources/App/Services` |
| Data migrations | `backend/vapor-be/Sources/App/Migrations/AddUserIDToGuest.swift` |
| Calling a third-party API politely (cache, throttle) | `backend/vapor-be/Sources/App/Services/PlaceService.swift` |
| Integration tests | `backend/vapor-be/Tests` |
| One interface, two protocols | `web/react-web/lib/api.ts`, iOS `Modules/Core/Network`, Android `data` |
| Time zones in web forms | `web/react-web/lib/datetime.ts` |
| Offline storage and watch sync | `mobile/ios/Chronix/Chronix/Modules/Core` |

## 🧭 Good next exercises

These are left out on purpose or not done yet:

- Pagination for event and guest lists
- Refresh tokens, and an `HttpOnly` cookie instead of `localStorage` on the web
- Keeping an open editor's changes when the session expires (web and Android lose them)
- A shared rate-limit and cache store (Redis) for more than one API instance
- Exporting the video invitation (the web app previews it only)
- A test target for the iOS app, and a Wear OS app for Android
- Production deployment: TLS, a managed database, and release API URLs for the mobile apps

## Demo

### Web

<!-- Paste the video link here, replacing the line below. -->
_Video coming soon._

### API doc (Swagger)

https://github.com/user-attachments/assets/7a51854a-6d88-4eac-83b2-4668a7e7d3a6

### GraphQL and the REST / GraphQL switch

<!-- Paste the video link here, replacing the line below. -->
_Video coming soon._

### Mobile (iOS)

<!-- Paste the video link here, replacing the line below. -->
_Video coming soon._

### Apple Watch

<!-- Paste the video link here, replacing the line below. -->
_Video coming soon._

### Mobile (Android)

<!-- Paste the video link here, replacing the line below. -->
_Video coming soon._

# References
Backend: https://github.com/jatinmishra/chronix/tree/main/backend/vapor-be#readme

iOS: https://github.com/jatinmishra/chronix/tree/main/mobile/ios#readme

Android: https://github.com/jatinmishra/chronix/tree/main/mobile/android#readme

Web: https://github.com/jatinmishra/chronix/tree/main/web/react-web#readme


