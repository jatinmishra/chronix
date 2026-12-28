# Chronix API Backend

Welcome to the official backend repository for the Chronix Event Management application. This server is built with **Swift** and the **Vapor** framework, providing a robust, secure, and scalable REST API to power the Chronix iOS, Android, and web clients.

---

## ✨ Features

- **User Authentication**: Secure user signup and login using email/password and JWT (JSON Web Tokens).
- **Event Management**: Full CRUD (Create, Read, Update, Delete) functionality for events.
- **Guest Management**: Full CRUD functionality for guests.
- **Relationship Management**: Associate multiple guests with events in a many-to-many relationship.

---

## 🛠️ Tech Stack

This project is built with a modern, server-side Swift stack, focusing on performance and type safety.

- **Framework**: [Vapor 4](https://vapor.codes/) – The most popular server-side Swift framework.
- **Database**: [PostgreSQL](https://www.postgresql.org/) – A powerful, open-source object-relational database system.
- **ORM**: [Fluent](https://docs.vapor.codes/4.0/fluent/overview/) – Vapor's native object-relational mapping framework for interacting with the database.
- **Authentication**: [JWT (JSON Web Tokens)](https://jwt.io/) – For securing API endpoints and managing user sessions.
- **API Documentation**: [VaporToOpenAPI](https://github.com/dankinsoid/VaporToOpenAPI) – For auto-generating interactive Swagger/OpenAPI documentation.

---

## 📊 Database Schema

The database consists of four main tables to manage users, events, guests, and their relationships.

```mermaid
erDiagram
    users {
        UUID id PK
        String name
        String email
        String password_hash
    }

    events {
        UUID id PK
        String name
        DateTime start_date_time
        DateTime end_date_time
        String notes
        String place_id
        UUID user_id FK
    }

    guests {
        UUID id PK
        String name
        String email
        String phone
        String notes
        UUID user_id FK
    }

    event_guest_pivot {
        UUID event_id FK
        UUID guest_id FK
    }

    users ||--o{ events : "has"
    users ||--o{ guests : "owns"
    events }o--o{ event_guest_pivot : "links to"
    guests }o--o{ event_guest_pivot : "links to"
````

---

## 🔄 Authentication Flow

The API uses a standard JWT-based authentication flow to secure protected endpoints.

```mermaid
sequenceDiagram
    participant Client
    participant Server

    Client->>Server: POST /api/users/login (email, password)
    Server->>Server: Verify credentials against database
    alt Credentials Valid
        Server->>Server: Generate JWT (with user ID & expiration)
        Server-->>Client: 200 OK (returns JWT)
    else Credentials Invalid
        Server-->>Client: 401 Unauthorized
    end

    Client->>Server: GET /api/events (Authorization: Bearer <JWT>)
    Server->>Server: Validate JWT signature and expiration
    alt JWT Valid
        Server-->>Client: 200 OK (returns user's events)
    else JWT Invalid
        Server-->>Client: 401 Unauthorized
    end
```

---

## 🚀 Local Setup and Installation

Follow these steps to get the backend running on your local machine for development.

### Prerequisites

* Xcode (latest version)
* Swift 5.10+
* PostgreSQL

---

### 1. Set Up the PostgreSQL Database

You need a local PostgreSQL instance running.

#### a. Install PostgreSQL (if you haven't already)

The recommended way on macOS is using Homebrew:

```bash
brew install postgresql
brew services start postgresql
```

#### b. Create the Database and User

Connect to the default postgres database shell:

```bash
psql -d postgres
```

Now, run the following SQL commands:

```sql
CREATE DATABASE chronix_db;
CREATE USER chronix_user WITH PASSWORD 'password'; -- Use a strong password
GRANT ALL PRIVILEGES ON DATABASE chronix_db TO chronix_user;
\q
```

---

### 2. Configure Environment Variables

The application uses a `.env` file to manage sensitive data like database credentials and JWT secrets.

```bash
cp .env.example .env
```

Set `DATABASE_URL` to the database you created, and set `JWT_SECRET` to the output of `openssl rand -base64 48`. Every variable is described in `.env.example`.

---

### 3. Build and Run the Application

#### a. Fetch Dependencies

Navigate to the project's root directory and run:

```bash
swift build
```

#### b. Run the Server

Start the Vapor server:

```bash
swift run
```

Outside production the server runs migrations on start. In production, run `swift run App migrate --env production` as part of the deployment. It will typically run at:

```
http://127.0.0.1:8080
```

---

### 4. Access API Documentation

Once the server is running, open your browser and go to:

```
http://127.0.0.1:8080/stoplight
```

Here you’ll find the interactive API documentation. `GET /health` reports whether the API can reach the database.

---

## Tests

The integration tests need their own Postgres database, with a name ending in `_test`. **They delete everything in it.**

```bash
createdb chronix_test
DATABASE_URL="postgres://localhost/chronix_test?tlsmode=disable" JWT_SECRET=test-secret swift test
```

## Security notes

- Events and guests are visible only to the user who created them.
- Signup and login are limited to 10 attempts per minute per client.
- Request logs hold method, path, status and duration only.

## Place search

Places come from OpenStreetMap Nominatim. Its [usage policy](https://operations.osmfoundation.org/policies/nominatim/) allows about one request per second and forbids search-as-you-type. Use another geocoder for real traffic.
