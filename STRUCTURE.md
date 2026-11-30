# <App Name> — Project Structure (template)

A reusable blueprint for a **Rails API + Vue/Vite** application on PostgreSQL, Sidekiq, Docker and
Kamal. It describes the stack, directory layout and conventions only — no business domain. Copy it to
a new project, replace the `<placeholders>`, and delete the optional modules you don't need.

Companion document: `STACK.md` (guidelines, quality gates, workflow).

---

## 1. Stack

| Layer           | Choice                                                                    |
|-----------------|---------------------------------------------------------------------------|
| Language        | Ruby 4.0.10+                                                              |
| Framework       | Rails 8.x, **API-only** (`config.api_only = true`, time zone `UTC`)       |
| Database        | PostgreSQL 16                                                             |
| Background jobs | Sidekiq + Redis, `sidekiq-throttled` for rate-limited calls               |
| Auth            | Devise + devise-jwt (+ OmniAuth for social login, optional)               |
| Serialization   | Blueprinter                                                               |
| HTTP client     | Faraday + faraday-retry                                                   |
| Tests           | RSpec, FactoryBot, Faker, shoulda-matchers, WebMock, VCR, DatabaseCleaner |
| Quality         | RuboCop (rails-omakase), Brakeman, bundler-audit                          |
| Frontend        | Vue 3 + Vite + TypeScript (+ Vuetify), in `/frontend`                     |
| Containers      | Docker Compose (dev), Kamal (deploy), OrbStack/Docker Desktop locally     |

---

## 2. Directory map

```
app/
  controllers/
    application_controller.rb       # authenticate_user!, render_error, rescue_from RecordInvalid
    api/
      base_controller.rb
      v1/
        base_controller.rb          # version-wide behaviour
        auth/                       # sessions / registrations / omniauth callbacks → JWT
        users_controller.rb         # GET/PATCH /me
        <resources>_controller.rb   # one per resource, thin
  models/
    application_record.rb
    user.rb                         # Devise + JWT (+ OmniAuth)
    <resource>.rb                   # state, validations, scopes — no workflows
  services/
    <workflow>_service.rb           # one responsibility, explicit inputs, predictable result
    <integration>_service.rb        # facade over provider repositories (§6)
    <integration>/
      base_repository.rb            # contract
      <provider>_repository.rb      # one per provider
      <result_struct>.rb            # Data.define value objects
  serializers/
    <resource>_serializer.rb        # Blueprinter: the JSON contract
  workers/
    <task>_worker.rb                # Sidekiq: idempotent, retryable, IDs only
    schedule_<task>_worker.rb       # cron fan-out: enqueues one worker per record
  mailers/
  jobs/                             # ActiveJob base only; Sidekiq workers live in workers/
  lib/
    devise_failure_app.rb           # JSON 401 instead of an HTML redirect
  views/                            # only for admin/landing pages, if any

config/
  application.rb                    # api_only, time_zone, queue adapter
  routes.rb                         # namespaced /api/v1
  sidekiq.yml                       # queues and weights
  schedule                          # cron lines run by supercronic in the worker container
  deploy.yml                        # Kamal
  initializers/
    cors.rb                         # FRONTEND_URL, exposes Authorization header
    devise.rb / devise_jwt.rb       # API-mode Devise, JWT secret/expiry
    sidekiq.rb                      # Redis URL, throttling setup
    filter_parameter_logging.rb
  environments/                     # dev logging, allowed hosts

db/
  migrate/                          # every schema change, Migration[8.x]
  schema.rb                         # committed, always matches the migrations
  seeds.rb

spec/
  factories/                        # one file per model
  models/ requests/api/v1/ services/ workers/
  support/
    auth_helpers.rb                 # auth_headers_for(user)
    webmock.rb                      # block external HTTP, allow localhost
    vcr.rb                          # cassette dir, filter secrets

frontend/
  src/
    components/  common/ + <feature>/
    views/       <feature>/         # one folder per feature area, routed pages
    stores/                         # state (Pinia)
    composables/                    # reusable logic (useToast, useAuth, …)
    services/                       # api.ts + one file per resource; the only place that calls fetch
    router/ types/
  vite.config.ts                    # dev port, allowedHosts, /api proxy
  package.json

Dockerfile            # production image (multi-stage)
dev.Dockerfile        # dev image, same Ruby version
web.Dockerfile        # built frontend served by Caddy
docker-compose.yml    # db, redis, api, worker, web, + test profile
docker-compose.override.yml   # local resource budget (gitignored)
Caddyfile             # dev proxy: /api/* → api, everything else → Vite
Procfile*             # foreman processes per container (api, web, worker)
.env.example          # every variable, empty values
.github/workflows/ci.yml
bin/                  # setup, ci, rubocop, brakeman, bundler-audit, precommit
```

---

## 3. Layering

```
Controller  →  Service / Worker  →  Model / external API
```

- **Controller:** authenticate, scope to `current_user`, permit params, call a service, render.
- **Service:** a workflow larger than one model operation. Raises meaningful errors.
- **Worker:** slow, scheduled or retryable work. Calls services.
- **Model:** state and simple behaviour. No orchestration.
- **Serializer:** the only place that decides JSON shape.
- Frontend never holds business rules; it renders what the API returns.

---

## 4. API conventions

- Namespaced and versioned: `/api/v1/...`. New breaking change → `/api/v2`.
- Standard resource routes, plus named collection/member actions for non-CRUD operations:

```
POST   /api/v1/auth/sign_up
POST   /api/v1/auth/sign_in            → JWT in the Authorization header
DELETE /api/v1/auth/sign_out
GET    /api/v1/me            PATCH /api/v1/me

GET    /api/v1/<resources>             POST   /api/v1/<resources>
GET    /api/v1/<resources>/:id         PATCH  /api/v1/<resources>/:id     DELETE /api/v1/<resources>/:id
GET    /api/v1/<parents>/:parent_id/<children>        # nested for owned collections
POST   /api/v1/<resources>/:id/<action>               # 202 when it enqueues a job
```

- Ownership by scoping the query: `current_user.<resources>.find(params[:id])`. Never trust a client
  supplied owner id.
- Errors use one shape via `render_error`: `{ "error": "message", "details": ... }`.
- Status codes: `200/201/202/204`, `401` unauthenticated, `404` missing or not yours, `422` validation,
  `502` upstream provider failed.

---

## 5. Background jobs

| Queue | Weight | Typical use |
|---|---|---|
| `default` | 3 | general work |
| `<io_bound>` | 2 | external-API calls, throttled |
| `<heavy>` | 2 | long CPU/IO jobs (imports, reports) |
| `mailers` | 1 | email |

- Workers take IDs, never objects, and are safe to run twice.
- Rate-limited providers use `sidekiq-throttled`.
- Recurring work = a `schedule_*` worker that fans out one job per record, triggered by `config/schedule`
  (supercronic) in the worker container.
- Specs stub `perform_async`; test logic with `Worker.new.perform(...)`.

---

## 6. Provider / repository pattern (for any external integration)

One facade, many interchangeable providers, automatic fallback:

```
<Integration>Service
  .call(...)   → tries each configured repository in order; first success wins;
                 raises only when every repository failed
```

- **Contract:** `<Integration>::BaseRepository` defines the methods and the result structs
  (`Data.define`, immutable). Raising from a repository means "failed, try the next one".
- **Adding a provider:** subclass `BaseRepository`, return the same structs, register it in the
  service's registry, add its key to `<INTEGRATION>_PROVIDERS` (ordered, comma-separated).
- Callers (workers, controllers, agents) only know the facade, never a concrete provider or HTTP client.

---

## 7. Frontend

- Vue 3 `<script setup lang="ts">`; Vite dev server on `5173`.
- Layers: `View → store/composable → service → API`. No raw `fetch` in components.
- `services/api.ts` adds the `Authorization` header, handles `401`, and supports JSON and `FormData`.
- Type every API response in `src/types`; keep `vue-tsc --noEmit` clean.
- Display-only aggregates may be computed in the client from data already loaded, with a comment saying
  so. Anything authoritative is computed by Rails.

---

## 8. Docker & environments

| Service | Role                                                                           |
|---|--------------------------------------------------------------------------------|
| `db` | PostgreSQL 18, named volume                                                     |
| `redis` | Redis 7                                                                        |
| `api` | Rails (puma) — `Procfile.api`                                                  |
| `worker` | Sidekiq + supercronic — `Procfile.worker`                                      |
| `web` | Vite + Caddy; Caddy sends `/api/*` to `api`, the rest to Vite — `Procfile.web` |
| `db-test`, `api-test` | Profile `test`: throwaway Postgres (tmpfs), no dev data, no real API keys      |

- Use service names inside containers (`DB_HOST=db`, `REDIS_URL=redis://redis:6379/0`).
- Source is bind-mounted; gems and `node_modules` live in named volumes. Rebuild the image after
  `Gemfile` or Ruby changes.
- Per-developer tuning (CPU/memory caps, GC/jemalloc, relaxed DB durability) goes in the gitignored
  `docker-compose.override.yml`. Never copy dev DB settings to production.
- Domains in dev (OrbStack): `<service>.<project>.orb.local`; add each to `config.hosts` and Vite
  `allowedHosts`.

```bash
docker compose up -d
docker compose exec api bin/rails db:migrate
docker compose --profile test run --rm api-test bundle exec rspec
```

---

## 9. Environment variables

| Variable | Purpose |
|---|---|
| `DATABASE_URL` | Production database |
| `DB_HOST` / `DB_PORT` / `DB_USERNAME` / `DB_PASSWORD` | Dev/test database |
| `REDIS_URL` | Sidekiq |
| `DEVISE_JWT_SECRET_KEY` | JWT signing secret |
| `GOOGLE_OAUTH_CLIENT_ID` / `GOOGLE_OAUTH_CLIENT_SECRET` | Social login (optional) |
| `FRONTEND_URL` | CORS allowed origin |
| `RAILS_MASTER_KEY` | Credentials |
| `RAILS_MAX_THREADS` / `SIDEKIQ_CONCURRENCY` | Concurrency |
| `RAILS_LOG_LEVEL` | `info` in dev; `debug` shows SQL |
| `<PROVIDER>_API_KEY` | One per external provider |
| `<INTEGRATION>_PROVIDERS` | Ordered provider list (§6) |
| `DEPLOY_HOST`, `DOCKER_REGISTRY_*`, `KAMAL_REGISTRY_PASSWORD` | Kamal deploy |

Every new variable is added to `.env.example` (empty). Secrets never enter the repo.

---

## 10. Versions to keep in sync

The Ruby version lives in four places; change them together:
`.ruby-version`, `mise.toml`, `Dockerfile` (`ARG RUBY_VERSION`), `dev.Dockerfile`.
Brakeman flags a Ruby version with a known CVE, so a Ruby bump and a Brakeman bump travel together.

---

## 11. Recipes

**New resource (API):** migration → model (+ validations) → serializer → controller under `api/v1` →
route → factory → model spec → request spec (auth, ownership, happy path, validation error) →
frontend type + service + view.

**New background task:** worker in `app/workers` (idempotent, IDs only) → queue in `sidekiq.yml` →
optional `schedule_*` worker + `config/schedule` line → worker spec stubbing external calls.

**New external provider:** repository subclass → register in the facade → env key + API key in
`.env.example` → spec with WebMock/VCR (no live network).

---

## 12. Bootstrap checklist for a new project

1. Copy this file, `STACK.md`, the Dockerfiles, compose files, `Caddyfile`, `Procfile*`, `bin/`, CI
   workflow and `.rubocop.yml`.
2. Rename the Rails module (`config/application.rb`), the Kamal `service`/`image`, the compose project,
   and the database names.
3. Pin the Ruby version in the four places above and run `bundle install`.
4. Fill `.env` from `.env.example`; set `DEVISE_JWT_SECRET_KEY` and the CORS origin.
5. `docker compose up -d` → `db:create db:migrate` → run the test profile once to prove the stack boots.
6. Run the quality gates (`bin/rubocop`, `bin/brakeman`, `bin/bundler-audit`, `vue-tsc`) on the empty
   project so CI starts green.
7. Delete the sections for optional modules you don't use (social login, provider pattern, mailers).
