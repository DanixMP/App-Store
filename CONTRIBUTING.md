# Contributing to nooMarket

Thank you for your interest in contributing! This document outlines the process and standards for contributing to this project.

## 🎯 Ways to Contribute

- 🐛 **Bug Reports** — Found a bug? [Open an issue](https://github.com/DanixMP/App-Store/issues/new?template=bug_report.md)
- 💡 **Feature Requests** — Have an idea? [Start a discussion](https://github.com/DanixMP/App-Store/discussions/new)
- 📝 **Documentation** — Improve docs, fix typos, add examples
- 🔧 **Code** — Fix bugs, implement features, improve performance
- 🧪 **Testing** — Add tests, improve coverage, report flaky tests

## 🚀 Getting Started

### Prerequisites

- Python 3.11+
- Flutter SDK 3.10+ (Dart 3.10+)
- Git

### Development Setup

```bash
# Clone your fork
git clone https://github.com/YOUR_USERNAME/App-Store.git
cd App-Store

# Backend
cd backend
python -m venv .venv
source .venv/bin/activate  # Windows: .venv\Scripts\activate
pip install -r requirements.txt
cp .env.example .env  # Edit as needed
alembic upgrade head

# Frontend
cd ../app
flutter pub get
```

### Running Tests

```bash
# Backend tests
cd backend
source .venv/bin/activate
pytest -v

# Frontend tests
cd ../app
flutter test
```

## 📋 Pull Request Process

### Before Submitting

1. **Check existing issues/PRs** — Avoid duplicates
2. **Create an issue first** for significant changes (features, refactors)
3. **Keep PRs focused** — One logical change per PR
4. **Write tests** for new functionality
5. **Update documentation** if behavior changes

### PR Checklist

- [ ] Tests pass locally (`pytest` and `flutter test`)
- [ ] Code follows style guides (see below)
- [ ] Commit messages follow [Conventional Commits](https://www.conventionalcommits.org/)
- [ ] Documentation updated (README, docstrings, comments)
- [ ] No breaking changes without discussion
- [ ] CI passes (if configured)

### Commit Message Format

```
<type>(<scope>): <subject>

<body>

<footer>
```

**Types:** `feat`, `fix`, `docs`, `style`, `refactor`, `test`, `chore`, `perf`

**Examples:**
```
feat(auth): add password strength meter to registration
fix(apps): handle upload failure when disk is full
docs(readme): update deployment section for Docker
```

## 🎨 Code Style

### Python (Backend)

- **Formatter:** `black` (line length 100)
- **Linter:** `ruff` (or `flake8`)
- **Type hints:** Required for public APIs
- **Imports:** `isort` profile `black`

```bash
# Format
black backend/
isort backend/

# Lint
ruff check backend/
```

### Dart (Frontend)

- **Formatter:** `dart format` (official)
- **Linter:** `flutter analyze` (uses `flutter_lints`)
- **Naming:** Follow [Effective Dart](https://dart.dev/guides/language/effective-dart)

```bash
# Format
dart format app/lib/

# Analyze
flutter analyze
```

### Git

- **Branch naming:** `feature/short-description`, `fix/short-description`, `docs/short-description`
- **No direct pushes to `main`** — Use PRs
- **Squash merges** preferred for feature branches

## 🧪 Testing Guidelines

### Backend (pytest)

- Place tests in `backend/tests/`
- Use `httpx.AsyncClient` for API tests
- Fixtures in `conftest.py`
- Target: >80% coverage for new code

```python
# Example test structure
async def test_create_app_requires_auth(client: AsyncClient):
    response = await client.post("/api/v1/apps", json={...})
    assert response.status_code == 401
```

### Frontend (flutter_test)

- Place tests in `app/test/`
- Use `flutter_test` widgets library
- Mock dependencies with `mockito` or `mocktail`
- Test user flows, not implementation details

## 🏷️ Issue Labels

| Label | Purpose |
|-------|---------|
| `bug` | Something isn't working |
| `enhancement` | New feature or improvement |
| `documentation` | Docs need update |
| `good first issue` | Beginner-friendly |
| `help wanted` | Community help needed |
| `question` | Clarification needed |
| `wontfix` | Not planned |

## 🔒 Security

**Do not report security vulnerabilities in public issues.**

Email security concerns to: **mahdipur97@gmail.com** (or open a [private advisory](https://github.com/DanixMP/App-Store/security/advisories/new))

## 📞 Getting Help

- 💬 **Discussions:** [GitHub Discussions](https://github.com/DanixMP/App-Store/discussions)
- 🐛 **Issues:** [GitHub Issues](https://github.com/DanixMP/App-Store/issues)
- 📧 **Email:** opensource@danixmp.dev

## 🙏 Recognition

Contributors are recognized in:
- `CONTRIBUTORS.md` (auto-generated)
- Release notes
- Project README

Thank you for making nooMarket better! 🎓