
# <img width="34" height="34" src="https://github.com/user-attachments/assets/654b8eff-2c86-4e50-a464-5157377fc77d" /> Chronix - Full Stack Event Management

Welcome to the official **monorepo** for the **Chronix Event Management** application.  
This project is a full-stack solution designed to provide a seamless experience for managing events and guests across multiple platforms.

This repo is built to be used as a full stack development learning launchpad. It is designed to mimic a real production software product.
Improvements and additions are welcome!

## 🧩 Tech Stack

This repository contains the complete codebase for:

- **Backend API** – built with **Swift** & **Vapor**
- **Native iOS App** – built with **SwiftUI**
- **Web Application** – built with **Next.js** & **React**

---

## 📂 Monorepo Structure

This project is organized as a monorepo to streamline development and ensure consistency across platforms.  
Each major component of the application lives in its own dedicated directory.

```

chronix/
├── backend/vapor-be        # The Swift/Vapor backend server
├── mobile/ios/             # The native SwiftUI iOS application
├── web/react-web           # The Next.js/React web application

```

## 🚀 Quick start

Start the backend first, then the web or iOS app. Each part's README covers setup.

| Part | Run | Test |
|---|---|---|
| Backend | `cd backend/vapor-be && swift run` | `swift test` (see [backend README](backend/vapor-be/README.md#tests)) |
| Web | `cd web/react-web && npm ci && npm run dev` | `npm run lint && npm run typecheck && npm test` |
| iOS + watch | open `mobile/ios/Chronix/Chronix.xcodeproj` | build the `Chronix` scheme |

## 🎓 What to study here

| Topic | Where |
|---|---|
| Authentication and per-user data access | `backend/vapor-be/Sources/App/Controllers` |
| Data migrations | `Migrations/AddUserIDToGuest.swift` |
| Calling a third-party API politely (cache, throttle) | `Controllers/PlacesController.swift` |
| Integration tests | `backend/vapor-be/Tests` |
| Time zones in web forms | `web/react-web/lib/datetime.ts` |
| Offline storage and watch sync | `mobile/ios/Chronix/Chronix/Modules/Core` |

## 🧭 Good next exercises

These are left out on purpose or not done yet:

- Pagination for event and guest lists
- Refresh tokens, and an `HttpOnly` cookie instead of `localStorage` on the web
- A shared rate-limit and cache store (Redis) for more than one API instance
- Exporting the video invitation (the web app previews it only)
- A test target for the iOS app
- Production deployment: TLS, a managed database, and a release API URL for the iOS app

## Demo

### Web

https://github.com/user-attachments/assets/5b9331de-83b6-4675-a41a-c4a66cbb55b0

### API doc (swagger)

https://github.com/user-attachments/assets/7a51854a-6d88-4eac-83b2-4668a7e7d3a6

### Mobile (iOS)

https://github.com/user-attachments/assets/ef633ad8-8dfa-4498-af79-ddc12c5cd7c5

# References
Backend: https://github.com/jatinmishra/chronix/tree/main/backend/vapor-be#readme

Web: https://github.com/jatinmishra/chronix/tree/main/web/react-web#readme


