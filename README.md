# 🎓 nooMarket — Classroom App Store

> **A Flutter app + FastAPI backend for students to publish, browse, and share their Flutter projects with their class. Built for real classrooms with instructors, progress tracking, and bilingual support.**

[![Flutter](https://img.shields.io/badge/Flutter-3.10%2B-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![FastAPI](https://img.shields.io/badge/FastAPI-0.166%2B-009688?logo=fastapi&logoColor=white)](https://fastapi.tiangolo.com)
[![Python](https://img.shields.io/badge/Python-3.11%2B-3776AB?logo=python&logoColor=white)](https://python.org)
[![SQLite](https://img.shields.io/badge/SQLite-WAL%20mode-003B57?logo=sqlite&logoColor=white)](https://sqlite.org)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![PRs Welcome](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)](CONTRIBUTING.md)

---

## 📖 Overview

**nooMarket** is a complete classroom app store where:

- 👨‍🎓 **Students** register in 3 guided steps, publish their Flutter builds (APK/ZIP + screenshots + video), browse classmates' projects, and chat with their class
- 👨‍🏫 **Instructors** manage class progress, moderate projects & chat, reset passwords, and view contribution heatmaps
- 🌍 **Bilingual** — English & Persian (RTL) support on sign-in and in Profile → Settings, persisted locally after sign-out
- 🔒 **Privacy-first** — No external services, no Firebase/FCM, no Google Fonts/CDNs, no SMS/email providers. Everything runs on your VPS

---

## ✨ Features

### 🎯 Core Features
| Feature | Description |
|---------|-------------|
| **3-Step Registration** | Account → Details → Recovery (phone/email) — atomic, no half-created accounts |
| **Project Publishing** | Title, description, screenshot carousel (5 max), video (MP4/link), APK/ZIP download (200 MB), repo link |
| **Class Progress** | Professor sets `required_apps` & `target_students`; live progress bar on Home |
| **Contribution Heatmap** | GitHub-style 52-week activity grid (class + per-student), Saturday-start, Asia/Tehran timezone |
| **Class Chat** | Single room per class, 500-char messages, 3s polling, delete own/professor-delete-any |
| **Profiles** | Banner + avatar, bio, student ID (private), contribution heatmap, my apps, settings |

### 🛡️ Security & Auth
- **Argon2** password hashing
- **JWT** (30-day expiry, no refresh token complexity)
- **Rate limiting**: login (5/min/IP+username), forgot-password (5/hr/username)
- **Account disable** takes effect immediately (`is_active` checked per request)
- **Upload validation**: type, size, server-side resize (avatar 256px, banner 1200×400, screenshots ≤1600px)

### 🏗️ Architecture Principles
- **One process, one DB file, one uploads folder** — backup = copy two things
- **No external dependencies** — works offline/under restrictions
- **Polling over WebSockets** — fewer moving parts
- **Chunked uploads** — create app → upload each file separately (retry failed file only)
- **Default widgets only** — Material 3, no custom animations/assets (except fonts)

---

## 🏗️ Tech Stack

```mermaid
graph TB
    subgraph Client["📱 Flutter Client"]
        A[Material 3 UI] --> B[Riverpod State]
        B --> C[GoRouter Navigation]
        C --> D[Dio HTTP Client]
        D --> E[flutter_secure_storage]
    end

    subgraph Server["🐍 FastAPI Backend"]
        F[Uvicorn ASGI] --> G[FastAPI Routers]
        G --> H[SQLAlchemy 2.0 ORM]
        H --> I[(SQLite WAL)]
        G --> J[Pillow Image Processing]
        G --> K[argon2-cffi Auth]
        G --> L[PyJWT Tokens]
    end

    D -.->|HTTPS /api/v1| G
    I -.->|File Storage| M[/files/ UUID names]
```

| Layer | Technology |
|-------|------------|
| **Frontend** | Flutter 3.10+, Dart 3.10+, Riverpod, GoRouter, Dio, `flutter_secure_storage` |
| **Backend** | FastAPI 0.166+, Uvicorn, SQLAlchemy 2.0, Alembic, Pydantic Settings |
| **Auth** | Argon2, JWT (HS256), 30-day expiry |
| **Database** | SQLite (WAL mode), Alembic migrations |
| **Storage** | Local disk, UUID filenames, Nginx static serving |
| **Fonts** | Vazirmatn (Persian), Instrument Sans, Sora, Space Mono (bundled) |

---

## 🚀 Quick Start (Windows)

### Prerequisites
- **Python 3.11+**
- **Flutter SDK** with Dart 3.10.8+
- **Google Chrome** (for web dev)

### One-Command Launch
```powershell
# From repository root
.\Run.bat
```

This starts:
- 🔗 **FastAPI** at `http://127.0.0.1:8000` — API docs at `/docs`
- 🌐 **Flutter Web** at `http://localhost:3000` (opens in Chrome)

---

## ⚙️ Manual Setup

### Backend
```powershell
cd backend
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
.\.venv\Scripts\python.exe -m alembic upgrade head
```

### Flutter Client
```powershell
cd app
flutter pub get
flutter run -d chrome --web-hostname localhost --web-port 3000 --no-web-resources-cdn
```

### Provision a Class (Required Before Student Registration)
```powershell
cd backend
.\.venv\Scripts\python.exe -m app.cli create-class "Flutter 2026-A"
# Note the class ID printed (e.g., 1)

.\.venv\Scripts\python.exe -m app.cli create-professor 1 instructor "Sara Ahmadi"
# Enter professor password when prompted
```

### Create Super Admin (Optional)
```powershell
cd backend
.\.venv\Scripts\python.exe -m app.cli create-super-admin admin_username "Super Admin"
```

---

## 📁 Project Structure

```
nooMarket/
├── README.md                 # This file
├── Plan.md                   # Product roadmap & milestones
├── Run.bat                   # One-click Windows launcher
├── .gitignore
│
├── backend/                  # FastAPI API
│   ├── app/
│   │   ├── main.py           # FastAPI entry, router wiring
│   │   ├── config.py         # Settings from .env
│   │   ├── db.py             # Engine, session, WAL pragma
│   │   ├── models.py         # SQLAlchemy models
│   │   ├── cli.py            # create-class, create-professor, create-super-admin
│   │   ├── routers/          # auth, assets, admin, classroom, health
│   │   └── services/         # progress, contributions, storage
│   ├── alembic/              # Migrations (4 versions)
│   ├── tests/                # pytest suite
│   ├── requirements.txt
│   └── data/                 # SQLite DB (gitignored)
│
├── app/                      # Flutter client
│   ├── lib/
│   │   ├── main.dart
│   │   ├── core/             # API client, router, theme, token storage
│   │   ├── features/
│   │   │   ├── auth/         # Login, 3×register, forgot-password
│   │   │   ├── home/         # Progress bar, latest apps, class heatmap
│   │   │   ├── apps/         # List + detail screen
│   │   │   ├── publish/      # Create/edit form
│   │   │   ├── chat/         # Class chat room
│   │   │   ├── profile/      # Banner, avatar, bio, my heatmap
│   │   │   └── professor/    # Class settings, student table
│   │   └── widgets/
│   │       └── contribution_heatmap.dart  # Custom GitHub-style grid
│   ├── assets/
│   │   ├── fonts/            # Vazirmatn, Instrument Sans, Sora, Space Mono
│   │   └── preview/          # App preview images
│   ├── pubspec.yaml
│   └── web/                  # PWA manifest, icons
│
├── introduction_animation/   # Onboarding animation components (Dart)
│
└── Sample/                   # UI design references (HTML exports)
    └── stitch_classroom_app_hub/
```

---

## 🔌 API Reference

**Base URL:** `http://127.0.0.1:8000/api/v1`  
**Auth:** `Authorization: Bearer <JWT>` (30-day expiry)

| Group | Endpoints |
|-------|-----------|
| **Auth** | `POST /auth/register` · `GET /auth/username-available?u=` · `POST /auth/login` · `POST /auth/reset-password` |
| **Me** | `GET /me` · `PATCH /me` · `POST /me/password` · `POST /me/avatar` · `POST /me/banner` |
| **Classes** | `GET /classes` (public) · `GET /classes/{id}/progress` · `GET /classes/{id}/contributions` |
| **Users** | `GET /users/{id}` · `GET /users/{id}/contributions` |
| **Apps** | `GET /apps?class_id=&q=&page=` · `GET /apps/{id}` · `POST /apps` · `PATCH /apps/{id}` · `DELETE /apps/{id}` · `POST /apps/{id}/images` · `DELETE /apps/{id}/images/{image_id}` · `POST /apps/{id}/file` · `POST /apps/{id}/video` |
| **Chat** | `GET /chat/messages?after_id=&before_id=` · `POST /chat/messages` · `DELETE /chat/messages/{id}` |
| **Professor** | `PATCH /classes/{id}/settings` · `GET /professor/students` · `POST /professor/users/{id}/reset-password` · `POST /professor/users/{id}/disable` · `POST /apps/{id}/hide` |
| **Health** | `GET /health` · `GET /api/v1/health` |

### Upload Limits
| Item | Limit | Formats |
|------|-------|---------|
| Avatar | 2 MB (→ 256px) | jpg, png, webp |
| Banner | 4 MB (→ 1200×400) | jpg, png, webp |
| Screenshot | 5 MB each, max 5 (→ ≤1600px) | jpg, png, webp |
| App file | 200 MB | apk, zip |
| Video | 100 MB | mp4 (or external link) |

Files served by Nginx at `/files/<uuid>` (no auth round-trip).

---

## 🧪 Testing

```powershell
# Backend tests
cd backend
.\.venv\Scripts\python.exe -m pytest

# Flutter tests
cd app
flutter test
```

---

## 📦 Deployment

### Build Flutter Web
```powershell
cd app
flutter build web --no-web-resources-cdn
# Output: app/build/web/
```

### Production Stack
- **Nginx** — HTTPS, `/api` proxy to FastAPI, `/files` static, `client_max_body_size 210M`
- **Systemd** — `class-app-store.service` for FastAPI
- **Backup** — Nightly `sqlite3 .backup` + uploads copy, 14-day retention

See [`Plan.md#deploy`](Plan.md#deploy) for full deployment steps.

---

## 🗺️ Roadmap

| Milestone | Status | Description |
|-----------|--------|-------------|
| **M0** Skeleton | ✅ | Repo, `/health`, Flutter boots |
| **M1** Accounts | ✅ | DB, auth, CLI, 3-step register, 5-tab shell |
| **M2** Apps | ✅ | CRUD, uploads, list/detail, publish form |
| **M3** Progress | ✅ | Activity, heatmaps, professor settings |
| **M4** Profile | ✅ | Avatar/banner, bio, forgot-password |
| **M5** Chats | ✅ | Class room, 3s polling |
| **M6** Ship it | 🔄 | Nginx, systemd, backup, release APK |

### Phase 2 Ideas (Out of Scope v1)
- OTP/SMS, push notifications, DMs, unread badges
- Likes/comments/ratings, video transcoding
- WebSockets, web admin panel, forced-update check
- Persian calendar in heatmap, roster import

---

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/amazing-feature`
3. Commit changes: `git commit -m 'Add amazing feature'`
4. Push to branch: `git push origin feature/amazing-feature`
5. Open a Pull Request

Please read [`CONTRIBUTING.md`](CONTRIBUTING.md) for code style, commit conventions, and testing requirements.

---

## 📄 License

Distributed under the **MIT License**. See [`LICENSE`](LICENSE) for details.

---

## 🙏 Acknowledgments

- **Flutter Team** — For an amazing cross-platform framework
- **FastAPI** — For the modern, fast Python API framework
- **SQLAlchemy** — For robust ORM with async support
- **Vazirmatn Font** — For beautiful Persian typography
- **All Contributors** — Who make this project better

---

## 📞 Support

- 🐛 **Bug Reports:** [GitHub Issues](https://github.com/DanixMP/App-Store/issues)
- 💡 **Feature Requests:** [GitHub Discussions](https://github.com/DanixMP/App-Store/discussions)
- 📧 **Questions:** Open an issue with the `question` label

---

<div align="center">

**Made with ❤️ for classrooms everywhere**

[⭐ Star this repo](https://github.com/DanixMP/App-Store) • [🍴 Fork it](https://github.com/DanixMP/App-Store/fork) • [📖 Read the Plan](Plan.md)

</div>