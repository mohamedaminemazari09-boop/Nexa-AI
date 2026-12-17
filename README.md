# Nexa AI — starter 0.7.1

Nexa AI is an AI-assistant app starter with a Flutter client and FastAPI backend. It includes email/password registration, Argon2 password hashing, JWT access tokens, per-user conversation ownership, persistent messages, and explicit user-memory CRUD. This source archive is not an APK and is not a publicly hosted service.

## Run locally (computer required)

1. Install Docker Desktop and Flutter SDK.
2. From this folder, copy `.env.example` to `.env`. Replace `POSTGRES_PASSWORD` and `JWT_SECRET` with unique random values. Keep `.env` private.
3. Run `docker compose up --build -d`. PostgreSQL starts first; the API waits for its health check. The API is published on `127.0.0.1:8000` only.
4. Open `http://localhost:8000/api/health`. A successful response reports both `status: healthy` and `database: connected`. API docs: `http://localhost:8000/docs`.
5. In `frontend`, run `flutter pub get`, then `flutter run --dart-define=NexaAI_API_URL=http://10.0.2.2:8000` for an Android emulator. For a physical phone, use the computer's LAN IP and configure the API port binding/firewall intentionally; do not expose an unprotected development server to the public internet.

## Authentication

- `POST /api/auth/register` creates an account (password length 10–128) and returns a JWT.
- `POST /api/auth/login` checks the password and returns a JWT.
- `GET /api/auth/me` validates a stored JWT. The Flutter app now restores a saved session only after this endpoint validates it, and deletes invalid/expired tokens.
- The Chat screen has a sign-out action that removes the locally stored token.
- Passwords are hashed with Argon2; tokens are stored using Flutter Secure Storage.

## AI provider

The chat endpoint deliberately returns HTTP 503 until both `AI_API_KEY` and `AI_MODEL` are configured in the backend environment. Configure them privately in `.env`; never put provider keys in Flutter or commit them. Provider rate limits, timeouts, and API errors return explicit HTTP errors.

## Data and privacy

Conversation and memory endpoints require a valid bearer token and filter records by the authenticated user's ID. Memory entries are only saved when the user explicitly submits them; they are not automatically inserted into AI prompts.

## Deployment limitations

- No internet-hosted server or managed PostgreSQL database has been created for you. A real public deployment requires your hosting account, a PostgreSQL service, HTTPS, environment secrets, explicit CORS origins, and a migration workflow.
- `Base.metadata.create_all` is a development convenience, not a production migration system. Add and run Alembic migrations before production deployment or schema upgrades.
- No Android APK was built in this environment. Flutter SDK/Android build tools and a running PostgreSQL/Docker service were not available for end-to-end verification.
- Image/video generation, file processing, web search, voice, password reset, email verification, refresh-token rotation, rate limiting, founder role/greeting, and production hardening are not implemented.

## Verify

Backend syntax can be checked with `python -m compileall -q backend/app`. To verify real registration/login, database persistence, and AI replies, run the Docker stack and configure a valid AI provider key/model first.


## البناء من الهاتف فقط

راجع `CLOUD_BUILD_PHONE_AR.md` لإعداد GitHub Actions وبناء APK سحابياً. يتطلب ذلك نشر الخادم أولاً وإضافة متغير المستودع `NEXAAI_API_URL` كرابط HTTPS حقيقي.


## Render deployment

A Render Blueprint is included in `render.yaml`. Follow `RENDER_SETUP_AR.md` to create the PostgreSQL database and API service. Deployment still requires your own GitHub and Render accounts and a privately configured AI provider key/model.