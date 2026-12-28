# Chronix Web Application

This repository contains the official web client for the **Chronix Event Management** application. It's a modern, performant, and responsive web app built with **Next.js** and **Tailwind CSS**, designed to provide a seamless user experience for managing events and guests.

---

## ✨ Features

- **Modern UI/UX**: A clean, sleek, and responsive interface built with Tailwind CSS.
- **Full Authentication**: Secure login, signup, and session management.
- **Event Management**: Create, edit and delete events, with a month calendar and venue search.
- **Guest Management**: Create, edit and delete guests.
- **Relationship Management**: Invite guests to each event.
- **REST or GraphQL**: Choose under Settings. Both implement one `ApiService` interface.
- **Video invitation**: A preview of an animated invitation for an event.
- **Client-Side Routing**: Fast and smooth navigation powered by Next.js App Router.
- **Unsaved-changes warning**: The event and guest editors ask before discarding edits.
- **Preferences**: Theme, language (English, Spanish, Hindi), time zone, week start, default event length, start view and event reminders. They are saved in the browser, not on the account. Reminders appear only while Chronix is open in a tab.

---

## 🛠️ Tech Stack

This project is built with a cutting-edge, production-grade frontend stack:

- **Framework**: [Next.js 16](https://nextjs.org/) (App Router)
- **Language**: [TypeScript](https://www.typescriptlang.org/)
- **UI Library**: [React 19](https://react.dev/)
- **Styling**: [Tailwind CSS](https://tailwindcss.com/) (utility-first)
- **State Management**: [React Context](https://react.dev/learn/passing-data-deeply-with-context) (authentication state)
- **Video**: [Remotion](https://www.remotion.dev/) Player
- **Icons**: [Lucide React](https://lucide.dev/) (lightweight SVG icons)

---

## 📂 Project Structure

The project follows a standard **Next.js App Router** structure with a clear separation of concerns.

```

chronix-web/
├── app/
│   ├── (auth)/             # Authentication routes
│   │   ├── login/page.tsx
│   │   └── signup/page.tsx
│   ├── (dashboard)/        # Protected dashboard routes
│   │   ├── layout.tsx      # Dashboard layout with sidebar
│   │   ├── events/page.tsx
│   │   ├── guests/page.tsx
│   │   └── settings/page.tsx
│   ├── layout.tsx          # Root layout
│   └── page.tsx            # Main entry/landing page
├── components/
│   ├── events/             # Dashboard, calendar, event panels
│   ├── guests/             # Guest form and picker
│   ├── layout/             # App shell, page header, sign-in screen
│   ├── shared/             # Icon and place search
│   ├── video/              # Video invitation preview
│   └── ui/                 # Reusable primitives (Button, Modal, Toasts, etc.)
├── hooks/
│   ├── useAuth.tsx         # Authentication hook and context
│   ├── usePreferences.ts   # Saved settings
│   ├── useI18n.ts          # Translation and locale
│   └── useDiscardGuard.ts  # Unsaved-changes warning
├── lib/
│   ├── api.ts              # REST client and the protocol switch
│   ├── graphql.ts          # GraphQL client
│   ├── events.ts           # Status, grouping and calendar maths
│   ├── datetime.ts         # Local time and API time
│   ├── preferences.ts      # Settings and their defaults
│   ├── reminders.ts        # Which reminders are due
│   └── i18n.ts             # Spanish and Hindi text
├── types/
│   └── api.ts              # API model types
├── globals.css             # Global styles & Tailwind directives
└── ...                     # Config files (next.config.mjs, tsconfig.json)

````

---

## 🚀 Local Setup and Installation

Follow these steps to get the web application running on your local machine.

### Prerequisites

- **Node.js** (v22.18 or later)
- **npm** or **yarn**
- A running instance of the **Chronix API Backend**

---

### 1. Clone the Repository

```bash
git clone https://github.com/jatinmishra/chronix.git
cd chronix/web/react-web
````

---

### 2. Install Dependencies

```bash
npm ci
```

---

### 3. Configure the Backend Connection

The web app needs to know where your Chronix backend is running.

Copy the example environment file and change the URL if your backend is elsewhere:

```bash
cp .env.example .env.local
```

`NEXT_PUBLIC_API_BASE_URL` is the REST address. GraphQL is expected at `/graphql` beside `/api`; set `NEXT_PUBLIC_GRAPHQL_URL` if it is elsewhere.

---

### 4. Run the Development Server

```bash
npm run dev
```

Open your browser and visit:

```
http://localhost:3000
```

You should now see the Chronix landing page. You can log in or sign up.

---

## Checks

```bash
npm run lint && npm run typecheck && npm test && npm run build
```
