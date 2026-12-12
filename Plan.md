# Class App Store — Plan

A small app where students of a class publish their Flutter projects, everyone can browse and download them, and the professor can see who has finished.

**Stack:** Flutter (app) + Python / FastAPI (backend) + SQLite + local disk for uploads.
**Goals:** small, low maintenance, reliable. Minimal UI (default Material 3, no custom design work).

---

## 1. Principles (what "low maintenance" means here)

- **One process, one database file, one uploads folder.** Backup = copy two things.
- **No external services.** No Firebase/FCM, no Google Fonts/CDNs, no SMS/email provider, no Redis. Everything runs on your VPS and still works under internet restrictions. Bundle fonts inside the app.
- **No OTP.** Recovery phone/email is just stored data used for password reset checks.
- **Polling instead of WebSockets** for chat. Fewer moving parts, no connection state to babysit.
- **Uploads are separate requests** (create app → upload each file). On a flaky connection only the failed file is retried, not the whole form.
- **Scale target:** 30 students, up to 70 if two classes merge. One uvicorn worker is plenty.
- **Default widgets only.** `NavigationBar`, `Card`, `ListTile`, `TextFormField`. No animations, no custom assets except a font.

---

## 2. Roles

| Role | How created | Can do |
|---|---|---|
| **student** | Self-registration | Publish/edit/delete own apps, chat, edit own profile |
| **professor** | CLI command only (no public signup) | Everything a student can, plus: set progress rules, view class progress table, hide any app, delete any chat message, reset passwords, disable accounts |

Professors and super admins can create classes from the Admin tab. The CLI can also provision a class (`python -m app.cli create-class "Flutter 2026-A"`).

---

## 3. User flow

### Registration (3 separate screens, one request at the end)

The app keeps the answers in memory across the three screens and sends a single `POST /auth/register` at the end, so there are never half-created accounts.

1. **Account** — username, password, confirm password (live username-availability check).
2. **Details** — first name, last name, student ID, class (dropdown loaded from `GET /classes`).
3. **Recovery** — phone number **or** email (at least one). No OTP.

Then → Home.

### Login

Separate screen: username + password → Home. Token stored in `flutter_secure_storage`.

### Forgot password (no OTP)

Enter username + student ID + the recovery phone/email on file. If all three match, the user sets a new password. Rate-limited (5 attempts/hour per username). Professor can also reset any password as a fallback.

### Navigation (`NavigationBar` on compact screens, navigation rail on wide screens)

| Tab | Route | Content |
|---|---|---|
| Home | `/home` | Class progress bar, my progress, latest apps, class contribution heatmap |
| Apps | `/apps` | Searchable list of all apps in the class |
| Publish | `/publish` | Create/edit form for my app |
| Chats | `/chats` | Class chat room |
| Profile | `/profile` | Banner + avatar, bio, my progress, my contribution heatmap, my apps, settings |
| Admin (staff only) | `/admin` | Create classes, review rosters and submissions, open class progress settings |

Other screens (not tabs): `/apps/:id` (project detail), `/users/:id` (someone's profile), `/professor` (class settings + progress table), `/login`, `/register/account`, `/register/details`, `/register/recovery`, `/forgot-password`.

---

## 4. Key features

### 4.1 Project detail screen (separate screen)
Title, author (tap → their profile), description, screenshot carousel, video (uploaded mp4 or external link), download button (APK/ZIP), repo link, last updated. Edit/delete for owner; hide/delete for professor.

### 4.2 GitHub-style contribution (publish) display
- A grid of the last ~52 weeks × 7 days. Each cell = number of publish/update events that day, shown in 5 intensity levels.
- Tap a cell → tooltip with date and count.
- Same widget, two data sources: **per student** (Profile) and **whole class** (Home).
- Backed by an `activity` table. Every publish or update writes one row. Days are bucketed in `Asia/Tehran` time. Week starts Saturday.
- Built with a plain `GridView`/`CustomPaint`. No package.

### 4.3 Profile
Banner image across the top, circular avatar overlapping it, name, `@username`, class, bio. Student ID is visible only to the student themself and the professor. Edit profile: avatar, banner, bio, change password, logout. Images are resized on the server (avatar 256 px, banner 1200×400).

### 4.4 Progress (decided by the professor)
Per class, the professor sets two numbers:

- `required_apps` — how many published apps a student needs to count as **finished** (default 1).
- `target_students` — how many students must finish for the class to count as 100% (default = all students in the class; e.g. set 25 of 30).

Calculation (computed on the fly, no stored counters):

```
student_done   = count(my visible, valid apps) >= class.required_apps
class_progress = students_done / (class.target_students or total_students)   # capped at 100%
```

A **valid** app has a title, a description and at least one screenshot. Hidden apps don't count.
Professor screen: edit both numbers, see a table of students with their app counts and done/not done.

### 4.5 Chats
One chat room per class (auto-created). Message list + input, 500-character limit, poll every 3 s while the screen is open (`after_id` for new messages, `before_id` to load older). Delete own message; professor can delete any. DMs are Phase 2.

---

## 5. Data model (SQLite, WAL mode)

```
classes   id, name, required_apps (default 1), target_students (nullable), created_at
users     id, username (unique), password_hash, first_name, last_name,
          student_id (unique), class_id -> classes, role ('student'|'professor'),
          recovery_phone (nullable), recovery_email (nullable), bio,
          avatar_path, banner_path, is_active, created_at
apps      id, owner_id -> users, class_id -> classes, title, description,
          repo_url, file_path, video_path, video_url,
          is_hidden, created_at, updated_at
app_images id, app_id -> apps, path, position
activity  id, user_id, app_id, kind ('publish'|'update'), day (DATE), created_at
messages  id, class_id, sender_id, body, created_at
```

Use SQLAlchemy 2.0 + Alembic migrations from day one (cheap now, painful later).

---

## 6. API (`/api/v1`, JSON, `Authorization: Bearer <token>`)

| Group | Endpoints |
|---|---|
| Auth | `POST /auth/register` · `GET /auth/username-available?u=` · `POST /auth/login` · `POST /auth/reset-password` |
| Me | `GET /me` · `PATCH /me` · `POST /me/password` · `POST /me/avatar` · `POST /me/banner` |
| Classes | `GET /classes` (public, id + name only, needed for signup) · `GET /classes/{id}/progress` · `GET /classes/{id}/contributions` |
| Users | `GET /users/{id}` · `GET /users/{id}/contributions` |
| Apps | `GET /apps?class_id&q&page` · `GET /apps/{id}` · `POST /apps` · `PATCH /apps/{id}` · `DELETE /apps/{id}` · `POST /apps/{id}/images` · `DELETE /apps/{id}/images/{image_id}` · `POST /apps/{id}/file` · `POST /apps/{id}/video` |
| Chat | `GET /chat/messages?after_id=&before_id=` · `POST /chat/messages` · `DELETE /chat/messages/{id}` |
| Professor | `PATCH /classes/{id}/settings` · `GET /professor/students` · `POST /professor/users/{id}/reset-password` · `POST /professor/users/{id}/disable` · `POST /apps/{id}/hide` |
| Ops | `GET /health` |

Files are served by Nginx straight from disk at `/files/...` with random UUID filenames (not guessable, no auth round-trip).

### Auth details
- Passwords hashed with **argon2** (`argon2-cffi`).
- **JWT**, one token, 30-day expiry, secret in `.env`. When it expires the app sends the user to Login. No refresh-token machinery.
- `is_active` checked on every request so disabling an account takes effect immediately.
- Login: 5 attempts/min per IP+username, in-memory counter (fine for one process).
- Validation: username `3–20 [a-z0-9_.]`, password ≥ 8, student ID digits only, phone normalized (e.g. `09xxxxxxxxx`), at least one recovery field.

### Upload limits

| Item | Limit | Allowed |
|---|---|---|
| Avatar | 2 MB (resized) | jpg, png, webp |
| Banner | 4 MB (resized) | jpg, png, webp |
| Screenshot | 5 MB each, max 5 (resized to ≤1600 px) | jpg, png, webp |
| App file | 200 MB | apk, zip |
| Video | 100 MB, or just paste a link | mp4 |

Worst case for 70 students ≈ 70 × 325 MB ≈ 23 GB, so the 300 GB VPS is more than enough. No video transcoding.

---

## 7. Project structure

```
class-app-store/
├── Plan.md
├── backend/
│   ├── app/
│   │   ├── main.py            # FastAPI app, router wiring
│   │   ├── config.py          # settings from .env
│   │   ├── db.py              # engine, session, WAL pragma
│   │   ├── models.py          # SQLAlchemy models
│   │   ├── schemas.py         # Pydantic models
│   │   ├── security.py        # hashing, JWT, rate limit
│   │   ├── deps.py            # get_db, current_user, require_professor
│   │   ├── routers/           # auth, me, users, classes, apps, chat, professor
│   │   ├── services/          # progress.py, contributions.py, storage.py
│   │   └── cli.py             # create-class, create-professor
│   ├── alembic/
│   ├── tests/
│   ├── requirements.txt
│   └── .env.example
├── app/                       # Flutter
│   └── lib/
│       ├── main.dart
│       ├── core/              # api client (dio), router, theme, token storage
│       ├── features/
│       │   ├── auth/          # login, register x3, forgot password
│       │   ├── home/
│       │   ├── apps/          # list, detail
│       │   ├── publish/
│       │   ├── chat/
│       │   ├── profile/
│       │   └── professor/
│       └── widgets/
│           └── contribution_heatmap.dart
└── deploy/
    ├── nginx.conf
    ├── class-app-store.service   # systemd unit
    └── backup.sh
```

**Flutter packages:** `flutter_riverpod`, `go_router`, `dio`, `flutter_secure_storage`, `image_picker`, `file_picker`, `video_player`, `url_launcher`, `cached_network_image`, `intl`.
Navigation uses `go_router` with a `StatefulShellRoute` for the 5 tabs and a redirect guard (no token → `/login`).

**Backend packages:** `fastapi`, `uvicorn[standard]`, `sqlalchemy`, `alembic`, `pydantic-settings`, `pyjwt`, `argon2-cffi`, `python-multipart`, `pillow`, `pytest`, `httpx`.

---

## 8. Step 0 — setup commands

```bash
# repo
mkdir class-app-store && cd class-app-store
git init

# backend
mkdir backend && cd backend
python -m venv .venv
source .venv/bin/activate            # Windows: .venv\Scripts\activate
pip install fastapi "uvicorn[standard]" sqlalchemy alembic pydantic-settings \
            pyjwt argon2-cffi python-multipart pillow pytest httpx
pip freeze > requirements.txt        # pin versions once it runs
mkdir -p app/routers app/services tests
# create app/main.py with a /health route, then:
uvicorn app.main:app --reload
cd ..

# flutter
flutter create app --org com.classappstore --platforms=android,windows
cd app
flutter pub add flutter_riverpod go_router dio flutter_secure_storage \
                image_picker file_picker video_player url_launcher \
                cached_network_image intl
```

Checkpoint: `GET /health` returns `{"status":"ok"}` and the Flutter app shows it on a blank screen.

---

## 9. Milestones

Each milestone ends with something that runs end to end.

**M0 — Skeleton**
- [x] Repo, backend `/health`, Flutter app boots, `dio` base URL from config

**M1 — Accounts**
- [ ] DB models + first Alembic migration
- [ ] `register`, `login`, `me`, `username-available`, `GET /classes`
- [ ] CLI: `create-class`, `create-professor`
- [ ] Flutter: login, 3 register screens, token storage, router guard, empty 5-tab shell

**M2 — Apps**
- [ ] Apps CRUD + image/file/video upload endpoints (limits, resize, UUID names)
- [ ] Flutter: Apps list (search), project detail screen, Publish form (create + edit)

**M3 — Progress and contributions**
- [ ] `activity` rows on publish/update, contributions endpoints, progress endpoint
- [ ] `contribution_heatmap.dart`, Home screen (class progress, latest apps)
- [ ] Professor screen: set `required_apps` / `target_students`, student table

**M4 — Profile**
- [ ] Avatar + banner upload, edit bio, change password, public profile `/users/:id`
- [ ] Forgot-password flow

**M5 — Chats**
- [ ] Message endpoints, Flutter class chat with 3 s polling

**M6 — Ship it**
- [ ] Nginx (HTTPS, `/api` proxy, `/files` static, `client_max_body_size 210m`), systemd unit
- [ ] `backup.sh` nightly: `sqlite3 db ".backup ..."` + copy uploads, keep 14 days
- [ ] Build release APK, host it on the server itself so students can install it
- [ ] Smoke test with 3 real accounts (2 students + professor)

---

## 10. Definition of done (v1)

- A new student can register in 3 screens, log in, and land on Home.
- A student can publish an app with screenshots and a file, and everyone in the class can open and download it.
- Home shows class progress based on the professor's numbers; professor can change them in the app.
- Profile has avatar, banner and a working contribution heatmap.
- Class chat works between two phones.
- Server survives a restart (systemd) and a nightly backup exists and has been test-restored once.

---

## 11. Decisions I made (change any that are wrong)

1. **Progress rule:** professor sets *apps required per student* and *students required for 100%*. A student is done when they hit their required count.
2. **Password reset without OTP:** username + student ID + recovery contact must all match. This is weak if someone knows another student's details, so the professor can disable/reset accounts, and Phase 2 can add a roster check.
3. **Chat:** class room only for v1.
4. **Platforms:** Android first (Windows build is free with Flutter if needed).
5. **UI language:** English labels, but text fields must render Persian/RTL correctly (chat, descriptions, names). Bundle a Persian-capable font (e.g. Vazirmatn) in the app.
6. **Recovery step:** at least one of phone/email is required, not skippable.

## 12. Out of scope on purpose (Phase 2 ideas)

OTP/SMS, push notifications, DMs, unread badges, likes/comments/ratings, roster import (only allow student IDs the professor uploaded), video transcoding, WebSockets, web admin panel, forced-update `min_app_version` check, Persian calendar in the heatmap.
