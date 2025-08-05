# Chronix Web Application

This repository contains the official web client for the **Chronix Event Management** application. It's a modern, performant, and responsive web app built with **Next.js** and **Tailwind CSS**, designed to provide a seamless user experience for managing events and guests.

---

## ✨ Features

- **Modern UI/UX**: A clean, sleek, and responsive interface built with Tailwind CSS.
- **Full Authentication**: Secure login, signup, and session management.
- **Event Management**: Full CRUD (Create, Read, Update, Delete) functionality for events in a user-friendly modal interface.
- **Guest Management**: Full CRUD functionality for guests, displayed in a clean tabular format.
- **Relationship Management**: Easily associate and manage guests for each event.
- **Client-Side Routing**: Fast and smooth navigation powered by Next.js App Router.

---

## 🛠️ Tech Stack

This project is built with a cutting-edge, production-grade frontend stack:

- **Framework**: [Next.js 14+](https://nextjs.org/) (App Router)
- **Language**: [TypeScript](https://www.typescriptlang.org/)
- **UI Library**: [React 18](https://react.dev/)
- **Styling**: [Tailwind CSS](https://tailwindcss.com/) (utility-first)
- **State Management**: [React Context](https://react.dev/learn/passing-data-deeply-with-context) (authentication state)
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
│   ├── shared/             # App-specific components (Sidebar, Modals, etc.)
│   └── ui/                 # Reusable UI primitives (Button, Card, etc.)
├── hooks/
│   └── useAuth.tsx         # Authentication hook and context
├── lib/
│   └── api.ts              # Central API client
├── types/
│   └── api.ts              # API model types
├── globals.css             # Global styles & Tailwind directives
└── ...                     # Config files (next.config.js, tsconfig.json)

````

---

## 🚀 Local Setup and Installation

Follow these steps to get the web application running on your local machine.

### Prerequisites

- **Node.js** (v18.17 or later)
- **npm** or **yarn**
- A running instance of the **Chronix API Backend**

---

### 1. Clone the Repository

```bash
git clone https://github.com/your-username/chronix-web.git
cd chronix-web
````

---

### 2. Install Dependencies

```bash
npm install
```

---

### 3. Configure the Backend Connection

The web app needs to know where your Chronix backend is running.

* Open the API service file:

```ts
// lib/api.ts
const API_BASE_URL = 'http://localhost:8080/api';
```

* Update `API_BASE_URL` to match your backend server address.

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

