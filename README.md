# 🎓 nooMarket — Classroom App Store

> **A Flutter app + FastAPI backend for students to publish, browse, and share their Flutter projects with their class. Built for real classrooms with instructors, progress tracking, and bilingual support.**

[![Flutter](https://img.shields.io/badge/Flutter-3.10%2B-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![FastAPI](https://img.shields.io/badge/FastAPI-0.166%2B-009688?logo=fastapi&logoColor=white)](https://fastapi.tiangolo.com)
[![Python](https://img.shields.io/badge/Python-3.11%2B-3776AB?logo=python&logoColor=white)](https://python.org)
[![SQLite](https://img.shields.io/badge/SQLite-WAL%20mode-003B57?logo=sqlite&logoColor=white)](https://sqlite.org)
[![Dart](https://img.shields.io/badge/Dart-3.10%2B-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![PRs Welcome](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)](CONTRIBUTING.md)
[![Stars](https://img.shields.io/github/stars/DanixMP/App-Store?style=social)](https://github.com/DanixMP/App-Store/stargazers)
[![Forks](https://img.shields.io/github/forks/DanixMP/App-Store?style=social)](https://github.com/DanixMP/App-Store/network/members)
[![Issues](https://img.shields.io/github/issues/DanixMP/App-Store)](https://github.com/DanixMP/App-Store/issues)
[![Last Commit](https://img.shields.io/github/last-commit/DanixMP/App-Store)](https://github.com/DanixMP/App-Store/commits/main)

---

## 📋 Table of Contents

<details>
<summary><b>🔍 Click to expand navigation</b></summary>

- [🎯 Overview](#-overview)
- [✨ Features](#-features)
- [🛡️ Security & Auth](#️-security--auth)
- [🏗️ Architecture](#️-architecture)
- [🚀 Quick Start](#-quick-start-windows)
- [⚙️ Manual Setup](#️-manual-setup)
- [📁 Project Structure](#-project-structure)
- [🔌 API Reference](#-api-reference)
- [📦 Deployment](#-deployment)
- [🗺️ Roadmap](#️-roadmap)
- [🤝 Contributing](#-contributing)
- [📄 License](#-license)
- [🙏 Acknowledgments](#-acknowledgments)

</details>

---

## 🎯 Overview

<div align="center">

| 🎓 **For Students** | 👨‍🏫 **For Instructors** | 🔧 **For Admins** |
|:---:|:---:|:---:|
| 3-step guided registration | Class progress configuration | Super admin dashboard |
| Publish Flutter builds (APK/ZIP) | Moderate projects & chat | Cross-class roster view |
| Browse classmates' projects | Reset student passwords | System-wide analytics |
| Class chat (real-time polling) | Contribution heatmaps | User management |
| Bilingual: EN / FA (RTL) | Profile & settings control | Backup & monitoring |

</div>

**nooMarket** is a **complete classroom app store** designed for Flutter development courses:

- 🌐 **Zero external dependencies** — No Firebase, FCM, Google Fonts/CDNs, SMS/email providers
- 🔒 **Privacy-first** — Runs entirely on your VPS, works under internet restrictions
- 📦 **Self-contained** — One process, one SQLite DB, one uploads folder (backup = copy 2 things)
- 🌍 **Bilingual** — English & Persian (RTL) on sign-in and Profile → Settings, persisted locally
- ⚡ **Lightweight** — Polling over WebSockets, chunked uploads, default Material 3 widgets only

---

## ✨ Features

<details open>
<summary><b>🎓 Student Features</b></summary>

| Feature | Description | Tech |
|---------|-------------|------|
| **3-Step Registration** | Account → Details → Recovery (phone/email) — atomic, no half-created accounts | Riverpod + GoRouter |
| **Project Publishing** | Title, description, screenshot carousel (5 max), video (MP4/link), APK/ZIP (200 MB), repo link | Dio multipart + Pillow resize |
| **Project Discovery** | Searchable list, detail screen with carousel, video player, download button | cached_network_image + video_player |
| **Class Chat** | Single room per class, 500-char messages, 3s polling, delete own messages | REST polling + Riverpod |
| **Profile** | Banner + avatar, bio, student ID (private), contribution heatmap, my apps, settings | Custom widgets + flutter_secure_storage |
| **Bilingual UI** | English & Persian (RTL) with bundled Vazirmatn font, persisted in SharedPreferences | flutter_localizations + intl |

</details>

<details>
<summary><b>👨‍🏫 Instructor Features</b></summary>

| Feature | Description | Tech |
|---------|-------------|------|
| **Class Progress** | Set `required_apps` & `target_students`; live progress bar on Home | Computed on-the-fly via SQL |
| **Moderation** | Hide/delete any app, delete any chat message, disable accounts | Role-based access control |
| **Password Reset** | Reset any student password via Admin panel | Argon2 + JWT invalidation |
| **Contribution Heatmap** | GitHub-style 52-week grid for whole class + per-student | Custom `CustomPaint` widget |
| **Student Roster** | Table with app counts, done/not-done status, registration source | SQLAlchemy + Pydantic |
| **Class Creation** | Create new classrooms from Admin tab or CLI | Alembic migrations |

</details>

<details>
<summary><b>🛡️ Security & Auth</b></summary>

| Layer | Implementation |
|-------|----------------|
| **Password Hashing** | Argon2id via `argon2-cffi` (memory-hard, timing-resistant) |
| **Tokens** | JWT HS256, 30-day expiry, stored in `flutter_secure_storage` |
| **Rate Limiting** | Login: 5/min/IP+username · Forgot-password: 5/hr/username (in-memory) |
| **Account Status** | `is_active` checked on every request — instant disable |
| **Upload Validation** | MIME + extension + size + server-side resize (Pillow) |
| **File Serving** | UUID filenames via Nginx `/files/` — no auth round-trip |
| **CORS** | Configurable origins via `.env` |
| **Input Sanitization** | Pydantic v2 validation on all endpoints |

</details>

<details>
<summary><b>🏗️ Architecture Principles</b></summary>

```mermaid
flowchart LR
    subgraph Client["📱 Flutter Client (Web/Android)"]
        UI[Material 3 UI] --> State[Riverpod State]
        State --> Router[GoRouter Navigation]
        Router --> HTTP[Dio HTTP Client]
        HTTP --> Storage[flutter_secure_storage]
    end

    subgraph Server["🐍 FastAPI Backend"]
        ASGI[Uvicorn ASGI] --> Routers[FastAPI Routers]
        Routers --> ORM[SQLAlchemy 2.0 ORM]
        ORM --> DB[(SQLite WAL)]
        Routers --> Img[Pillow Image Processing]
        Routers --> Auth[argon2-cffi + PyJWT]
        Routers --> Files[Local Disk Storage]
    end

    HTTP -.->|HTTPS /api/v1| Routers
    DB -.->|File Metadata| Files
    Files -.->|Static /files/| Nginx[Nginx Reverse Proxy]
```

<details>
<summary><b>📐 Design Decisions (click to expand)</b></summary>

| Decision | Rationale |
|----------|-----------|
| **SQLite WAL** | Single file, ACID, concurrent reads, easy backup |
| **Polling (3s)** | Simpler than WebSockets, no connection state, works behind proxies |
| **Chunked Uploads** | Create app → upload files separately — retry failed file only |
| **No Refresh Tokens** | 30-day JWT expiry, re-login on expiry — fewer moving parts |
| **Bundled Fonts** | Vazirmatn (Persian), Instrument Sans, Sora, Space Mono — no CDN |
| **Saturday Week Start** | Matches Persian calendar convention for heatmaps |
| **Asia/Tehran Timezone** | Class-local day bucketing for contribution grid |

</details>

</details>

---

## 🚀 Quick Start (Windows)

### Prerequisites

- **Python 3.11+** — [Download](https://python.org/downloads)
- **Flutter SDK 3.10+** — [Install Guide](https://docs.flutter.dev/get-started/install)
- **Google Chrome** — For web development

### ⚡ One-Command Launch

```powershell
# From repository root
.\Run.bat
```

**What happens:**
1. ✅ Applies database migrations (`alembic upgrade head`)
2. 🚀 Starts FastAPI at `http://127.0.0.1:8000` — [API Docs](http://127.0.0.1:8000/docs)
3. 🌐 Launches Flutter Web at `http://localhost:3000` in Chrome

> **First run?** Provision a class before registering students (see below).

---

## ⚙️ Manual Setup

<details>
<summary><b>🐍 Backend Setup</b></summary>

```powershell
cd backend

# Create virtual environment
python -m venv .venv
.\.venv\Scripts\activate

# Install dependencies
pip install -r requirements.txt

# Run migrations
alembic upgrade head

# Start server (dev)
uvicorn app.main:app --reload --host 127.0.0.1 --port 8000
```

**Verify:** Open [http://127.0.0.1:8000/docs](http://127.0.0.1:8000/docs) — Swagger UI should load.

</details>

<details>
<summary><b>📱 Flutter Client Setup</b></summary>

```powershell
cd app

# Get dependencies
flutter pub get

# Run on Chrome (web)
flutter run -d chrome --web-hostname localhost --web-port 3000 --no-web-resources-cdn

# Or run on Android
flutter run -d android
```

**API Base URL:** Configured via `--dart-define=API_BASE_URL=https://your-host/api/v1`

</details>

<details>
<summary><b>🏫 Provision a Class (Required)</b></summary>

```powershell
cd backend
.\.venv\Scripts\activate

# Create class — note the printed class ID (e.g., 1)
.\.venv\Scripts\python.exe -m app.cli create-class "Flutter 2026-A"

# Create professor — enter password when prompted
.\.venv\Scripts\python.exe -m app.cli create-professor 1 instructor "Sara Ahmadi"

# Optional: Create super admin
.\.venv\Scripts\python.exe -m app.cli create-super-admin admin_username "Super Admin"
```

**Student Registration Flow:**
1. Open app → **Sign Up**
2. Step 1: Username + password (live availability check)
3. Step 2: Name, student ID, select class from dropdown
4. Step 3: Phone **or** email (required, no OTP)
5. → **Home** screen

</details>

---

## 📁 Project Structure

<details>
<summary><b>📂 Repository Tree (click to expand)</b></summary>

```
nooMarket/
├── 📄 README.md                 # This file
├── 📄 Plan.md                   # Product roadmap & milestones
├── 📄 CONTRIBUTING.md           # Contribution guidelines
├── 📄 LICENSE                   # MIT License
├── 📄 Run.bat                   # One-click Windows launcher
├── 📄 .gitignore
│
├── 📁 backend/                  # FastAPI API
│   ├── 📁 app/
│   │   ├── 📄 main.py           # FastAPI entry, router wiring, middleware
│   │   ├── 📄 config.py         # Settings from .env (pydantic-settings)
│   │   ├── 📄 db.py             # Engine, session, WAL pragma, base class
│   │   ├── 📄 models.py         # SQLAlchemy models (User, Class, App, etc.)
│   │   ├── 📄 cli.py            # create-class, create-professor, create-super-admin
│   │   ├── 📁 routers/          # auth, assets, admin, classroom, health
│   │   └── 📁 services/         # progress, contributions, storage
│   ├── 📁 alembic/              # 4 migrations (classroom tables, sessions, admin, creators)
│   ├── 📁 tests/                # pytest suite (health check)
│   ├── 📄 requirements.txt      # Pinned dependencies
│   ├── 📄 .env.example          # Environment template
│   └── 📁 data/                 # SQLite DB + uploads (gitignored)
│
├── 📁 app/                      # Flutter client
│   ├── 📁 lib/
│   │   ├── 📄 main.dart         # App entry, Riverpod providers, router init
│   │   ├── 📁 core/             # API client (Dio), router, theme, token storage
│   │   ├── 📁 features/
│   │   │   ├── 📁 auth/         # Login, 3×register, forgot-password, welcome
│   │   │   ├── 📁 home/         # Progress bar, latest apps, class heatmap
│   │   │   ├── 📁 apps/         # List + detail screen (carousel, video, download)
│   │   │   ├── 📁 publish/      # Create/edit form (multi-step, file pickers)
│   │   │   ├── 📁 chat/         # Class chat room (polling, delete, RTL)
│   │   │   ├── 📁 profile/      # Banner, avatar, bio, my heatmap, settings
│   │   │   └── 📁 professor/    # Class settings, student table, moderation
│   │   └── 📁 widgets/
│   │       └── 📄 contribution_heatmap.dart  # Custom GitHub-style grid (CustomPaint)
│   ├── 📁 assets/
│   │   ├── 📁 fonts/            # Vazirmatn, Instrument Sans, Sora, Space Mono
│   │   └── 📁 preview/          # App preview images for showcase
│   ├── 📄 pubspec.yaml
│   ├── 📁 web/                  # PWA manifest, icons, index.html
│   └── 📁 android/              # Android config (build.gradle.kts, Manifest)
│
├── 📁 introduction_animation/   # Onboarding animation components (Dart)
│   └── 📁 components/           # splash, welcome, care, mood, relax, buttons
│
└── 📁 Sample/                   # UI design references (HTML exports from Stitch)
    └── 📁 stitch_classroom_app_hub/
        ├── 📄 *_classdrop/code.html        # Light theme screens
        └── 📄 *_dark_classdrop/code.html   # Dark theme screens
```

</details>

---

## 🔌 API Reference

**Base URL:** `http://127.0.0.1:8000/api/v1`  
**Authentication:** `Authorization: Bearer <JWT>` (30-day expiry)  
**Content-Type:** `application/json` (multipart for uploads)

<details>
<summary><b>📚 Endpoints by Group (click to expand)</b></summary>

### 🔐 Auth
| Method | Endpoint | Description |
|--------|----------|-------------|
| `POST` | `/auth/register` | Register student (3-step data in single request) |
| `GET` | `/auth/username-available?u=` | Live username availability check |
| `POST` | `/auth/login` | Username + password → JWT |
| `POST` | `/auth/reset-password` | Forgot password (username + student ID + recovery contact) |

### 👤 Me (Current User)
| Method | Endpoint | Description |
|--------|----------|-------------|
| `GET` | `/me` | Current user profile |
| `PATCH` | `/me` | Update bio, name, etc. |
| `POST` | `/me/password` | Change password (old + new) |
| `POST` | `/me/avatar` | Upload avatar (→ 256px, max 2 MB) |
| `POST` | `/me/banner` | Upload banner (→ 1200×400, max 4 MB) |

### 🏫 Classes
| Method | Endpoint | Description |
|--------|----------|-------------|
| `GET` | `/classes` | Public list (id + name) — for signup dropdown |
| `GET` | `/classes/{id}/progress` | Class progress % + student counts |
| `GET` | `/classes/{id}/contributions` | Class-wide heatmap data (52 weeks) |

### 👥 Users
| Method | Endpoint | Description |
|--------|----------|-------------|
| `GET` | `/users/{id}` | Public profile (banner, avatar, bio, apps) |
| `GET` | `/users/{id}/contributions` | Student's personal heatmap data |

### 📱 Apps
| Method | Endpoint | Description |
|--------|----------|-------------|
| `GET` | `/apps?class_id=&q=&page=` | Paginated, searchable list |
| `GET` | `/apps/{id}` | Full detail (images, video, file, repo) |
| `POST` | `/apps` | Create app (title, description, repo, video_url) |
| `PATCH` | `/apps/{id}` | Update app metadata |
| `DELETE` | `/apps/{id}` | Delete own app (professor: any) |
| `POST` | `/apps/{id}/images` | Upload screenshot (≤5, 5 MB each → ≤1600px) |
| `DELETE` | `/apps/{id}/images/{image_id}` | Delete screenshot |
| `POST` | `/apps/{id}/file` | Upload APK/ZIP (max 200 MB) |
| `POST` | `/apps/{id}/video` | Upload MP4 (max 100 MB) |

### 💬 Chat
| Method | Endpoint | Description |
|--------|----------|-------------|
| `GET` | `/chat/messages?after_id=&before_id=` | Poll for new / load older (500 char limit) |
| `POST` | `/chat/messages` | Send message |
| `DELETE` | `/chat/messages/{id}` | Delete own (professor: any) |

### 👨‍🏫 Professor (Role Required)
| Method | Endpoint | Description |
|--------|----------|-------------|
| `PATCH` | `/classes/{id}/settings` | Set `required_apps`, `target_students` |
| `GET` | `/professor/students` | Roster with app counts, done status |
| `POST` | `/professor/users/{id}/reset-password` | Set new password, revoke sessions |
| `POST` | `/professor/users/{id}/disable` | Toggle `is_active` |
| `POST` | `/apps/{id}/hide` | Hide app from class (professor only) |

### ❤️ Health
| Method | Endpoint | Description |
|--------|----------|-------------|
| `GET` | `/health` | `{"status":"ok"}` (legacy) |
| `GET` | `/api/v1/health` | `{"status":"ok"}` (versioned) |

</details>

### 📤 Upload Limits

| Item | Limit | Processing | Formats |
|------|-------|------------|---------|
| **Avatar** | 2 MB | Resize → 256×256 | jpg, png, webp |
| **Banner** | 4 MB | Resize → 1200×400 | jpg, png, webp |
| **Screenshot** | 5 MB each (max 5) | Resize → ≤1600px | jpg, png, webp |
| **App File** | 200 MB | Stored as-is (UUID) | apk, zip |
| **Video** | 100 MB | Stored as-is (UUID) | mp4 (or external URL) |

> Files served by Nginx at `/files/<uuid>` — no auth round-trip, `client_max_body_size 210M`

---

## 🧪 Testing

```powershell
# Backend tests
cd backend
.\.venv\Scripts\python.exe -m pytest -v

# Frontend tests
cd ..\app
flutter test
```

---

## 📦 Deployment

<details>
<summary><b>🏗️ Production Build (click to expand)</b></summary>

### Flutter Web
```powershell
cd app
flutter build web --no-web-resources-cdn
# Output: app/build/web/
```

### Production Stack
| Component | Purpose |
|-----------|---------|
| **Nginx** | HTTPS termination, `/api` proxy → FastAPI, `/files` static, `client_max_body_size 210M` |
| **Systemd** | `class-app-store.service` — auto-restart, logging, environment |
| **Backup** | Nightly `sqlite3 .backup` + `rsync` uploads, 14-day retention |

### Example Nginx Config
```nginx
server {
    listen 443 ssl http2;
    server_name your-domain.com;

    ssl_certificate /etc/letsencrypt/live/your-domain.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/your-domain.com/privkey.pem;

    client_max_body_size 210M;

    location /api/ {
        proxy_pass http://127.0.0.1:8000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }

    location /files/ {
        alias /path/to/backend/data/uploads/;
        expires 1y;
        add_header Cache-Control "public, immutable";
    }

    location / {
        root /path/to/app/build/web;
        try_files $uri $uri/ /index.html;
    }
}
```

### Systemd Unit
```ini
# /etc/systemd/system/class-app-store.service
[Unit]
Description=nooMarket FastAPI Backend
After=network.target

[Service]
Type=exec
User=www-data
WorkingDirectory=/opt/nooMarket/backend
Environment=PATH=/opt/nooMarket/backend/.venv/bin
ExecStart=/opt/nooMarket/backend/.venv/bin/uvicorn app.main:app --host 127.0.0.1 --port 8000
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
```

</details>

---

## 🗺️ Roadmap

<div align="center">

| Milestone | Status | Target | Description |
|-----------|:------:|:------:|-------------|
| **M0** Skeleton | ✅ Done | Week 1 | Repo, `/health`, Flutter boots, Dio config |
| **M1** Accounts | ✅ Done | Week 2 | DB models, auth, CLI, 3-step register, 5-tab shell |
| **M2** Apps | ✅ Done | Week 3 | CRUD, uploads, list/detail, publish form |
| **M3** Progress | ✅ Done | Week 4 | Activity, heatmaps, professor settings |
| **M4** Profile | ✅ Done | Week 5 | Avatar/banner, bio, forgot-password |
| **M5** Chats | ✅ Done | Week 6 | Class room, 3s polling |
| **M6** Ship It | 🔄 In Progress | Week 7 | Nginx, systemd, backup, release APK, smoke test |

</div>

### 🎯 Definition of Done (v1)
- [x] Student registers in 3 screens → lands on Home
- [x] Student publishes app with screenshots + file → class downloads
- [x] Home shows class progress (professor-configurable)
- [x] Profile: avatar, banner, working contribution heatmap
- [x] Class chat works between two devices
- [x] Server survives restart (systemd) + nightly backup tested

### 🚀 Phase 2 Ideas (Out of Scope v1)
| Feature | Priority | Notes |
|---------|----------|-------|
| OTP/SMS verification | Medium | Requires external provider |
| Push notifications (FCM) | Low | Adds external dependency |
| Direct messages | Medium | New chat schema |
| Likes / comments / ratings | Low | Social features |
| Video transcoding | Low | Heavy, use external links |
| WebSockets | Low | Polling works fine |
| Web admin panel | Medium | Separate React/Vue app |
| Forced app update check | Low | `min_app_version` in API |
| Persian calendar in heatmap | Medium | Jalali date support |
| Roster import (CSV) | Medium | Professor uploads student IDs |

---

## 🤝 Contributing

We welcome contributions! Please see **[CONTRIBUTING.md](CONTRIBUTING.md)** for details.

### Quick Start for Contributors

```bash
# 1. Fork & clone
git clone https://github.com/YOUR_USERNAME/App-Store.git
cd App-Store

# 2. Setup backend
cd backend
python -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
alembic upgrade head

# 3. Setup frontend
cd ../app
flutter pub get

# 4. Run tests
cd ../backend && pytest
cd ../app && flutter test

# 5. Create feature branch
git checkout -b feature/amazing-feature
```

### Commit Convention
We follow [Conventional Commits](https://www.conventionalcommits.org/):
```
feat(auth): add password strength meter
fix(apps): handle upload failure on disk full
docs(readme): update deployment for Docker
```

---

## 🏆 Hall of Fame

Thanks to all contributors! 🎉

<!-- Contributors will be listed here automatically via GitHub Actions -->

<a href="https://github.com/DanixMP/App-Store/graphs/contributors">
  <img src="https://contrib.rocks/image?repo=DanixMP/App-Store" alt="Contributors" />
</a>

---

## 📄 License

Distributed under the **MIT License**. See **[LICENSE](LICENSE)** for details.

```
MIT License

Copyright (c) 2024 DanixMP

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction...
```

---

## 🙏 Acknowledgments

| Project | Why We Love It |
|---------|----------------|
| [Flutter](https://flutter.dev) | Beautiful, fast, cross-platform UI |
| [FastAPI](https://fastapi.tiangolo.com) | Modern, fast, type-safe Python APIs |
| [SQLAlchemy](https://sqlalchemy.org) | Powerful ORM with async support |
| [Riverpod](https://riverpod.dev) | Compile-safe state management |
| [GoRouter](https://pub.dev/packages/go_router) | Declarative routing for Flutter |
| [Vazirmatn Font](https://github.com/rastikerdar/vazirmatn) | Gorgeous Persian typography |
| [Dio](https://pub.dev/packages/dio) | Powerful HTTP client for Dart |
| [argon2-cffi](https://github.com/hynek/argon2_cffi) | Memory-hard password hashing |

---

## 📞 Support & Community

| Channel | Purpose |
|---------|---------|
| 🐛 **[Issues](https://github.com/DanixMP/App-Store/issues)** | Bug reports, feature requests |
| 💬 **[Discussions](https://github.com/DanixMP/App-Store/discussions)** | Questions, ideas, showcase |
| 📧 **Email** | security@danixmp.dev (security only) |
| ⭐ **Star** | Show your support! |

---

<div align="center">

## 🌟 Star History

[![Star History Chart](https://api.star-history.com/svg?repos=DanixMP/App-Store&type=Date)](https://star-history.com/#DanixMP/App-Store&Date)

---

**Made with ❤️ for Flutter classrooms everywhere**

[![GitHub Stars](https://img.shields.io/github/stars/DanixMP/App-Store?style=social)](https://github.com/DanixMP/App-Store/stargazers)
[![GitHub Forks](https://img.shields.io/github/forks/DanixMP/App-Store?style=social)](https://github.com/DanixMP/App-Store/fork)
[![Follow](https://img.shields.io/github/followers/DanixMP?style=social)](https://github.com/DanixMP)

**[⬆ Back to Top](#-noomarket--classroom-app-store)**

<!-- Roses are red, violets are blue, this commit is sweet, and so are you 🌹 -->

</div>