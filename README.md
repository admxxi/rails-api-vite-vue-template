# rails-api-vite-vue-template

A credit decision engine exposed as an API. It receives a credit request, enriches it with external data, applies business rules and risk models, and returns an auditable decision: **approved**, **denied** or **manual review**.

Rails 8 API + Vue 3 back office, on PostgreSQL, Sidekiq and Docker.

> Status: scaffold. The stack, auth and infrastructure are in place; the decision pipeline is not built yet. See [PLAN.md](PLAN.md) for the roadmap.

## How it works

---

Domain notes live in the Obsidian vault under `Projects/...`

## Stack

| Layer | Choice |
|---|---|
| Language | Ruby 4.0.10 |
| Framework | Rails 8.1, API-only |
| Database | PostgreSQL 16 |
| Jobs | Sidekiq + Redis |
| Auth | Devise + devise-jwt |
| Serialization | Blueprinter |
| Tests | RSpec, FactoryBot, Faker, shoulda-matchers, WebMock, VCR |
| Quality | RuboCop (rails-omakase), Brakeman, bundler-audit |
| Frontend | Vue 3, Vite, TypeScript, Pinia, vue-router (`/frontend`) |
| Containers | Docker Compose (dev), Kamal (deploy) |

## Getting started

Requirements: Docker, or Ruby 4.0.10 with Node 22, Yarn, PostgreSQL 16 and Redis 7.

```bash
cp .env.example .env        # fill in the values, see Environment variables
docker compose up -d
docker compose exec api bin/rails db:migrate
```

The app is served at http://localhost:3000 (Caddy sends `/api/*` to Rails and everything else to Vite).

Without Docker:

```bash
bundle install
bin/rails db:create db:migrate
bin/rails server                          # API on :3000
bundle exec sidekiq -C config/sidekiq.yml # worker
cd frontend && yarn install && yarn dev   # frontend on :5174
```

## Tests and quality gates

```bash
docker compose --profile test run --rm api-test      # RSpec in a throwaway database
bundle exec rspec                                    # or locally

bin/rubocop
bin/brakeman
bin/bundler-audit
cd frontend && yarn vue-tsc --noEmit -p tsconfig.app.json
```

CI runs the same checks on every pull request.

## API

Versioned under `/api/v1`. Authentication is a JWT returned in the `Authorization` header on sign in; send it back on later requests.

```
POST   /api/v1/auth/sign_up
POST   /api/v1/auth/sign_in
DELETE /api/v1/auth/sign_out
GET    /api/v1/auth/google_oauth2            # starts Google sign in (browser redirect)
GET    /api/v1/auth/google_oauth2/callback   # Google returns here
GET    /api/v1/me
PATCH  /api/v1/me
GET    /up                    # health check
```

**Google sign in.** The frontend links to `/api/v1/auth/google_oauth2`. After Google approves, the API redirects to `FRONTEND_URL/auth/callback#token=<jwt>` (or `#error=oauth_failed`), and the frontend stores the token. In Google Cloud Console, create an OAuth client (Web application) and add the authorized redirect URI `http://localhost:3000/api/v1/auth/google_oauth2/callback`. An existing password account is linked only when Google reports the email as verified.

Errors share one shape: `{ "error": "message", "details": ... }`. Status codes: `401` unauthenticated, `404` missing, `422` validation, `502` upstream provider failed.

## Project structure

```
app/
  controllers/api/v1/   thin controllers
  models/               state, validations, scopes
  services/             workflows and the provider/repository facades
  serializers/          Blueprinter JSON contracts
  workers/              Sidekiq workers (idempotent, IDs only)
config/                 routes, Sidekiq queues, cron schedule, initializers
db/                     migrations and schema
spec/                   factories, models, requests, services, workers
frontend/src/           components, views, stores, composables, services, router, types
```

Layering: `Controller → Service / Worker → Model / external API`. The frontend holds no business rules. Full conventions are in [STRUCTURE.md](STRUCTURE.md).

External data sources follow the provider/repository pattern: one facade per integration tries each configured provider in order, and the first success wins. Adding a provider means adding one repository class and its key.

## Environment variables

| Variable | Purpose |
|---|---|
| `DATABASE_URL` | Production database |
| `DB_HOST`, `DB_PORT`, `DB_USERNAME`, `DB_PASSWORD` | Dev and test database |
| `REDIS_URL` | Sidekiq |
| `DEVISE_JWT_SECRET_KEY` | JWT signing secret |
| `FRONTEND_URL` | Frontend address (scheme, domain, port): CORS origin, Google sign-in redirect target, Vite dev port. Default `http://localhost:5174` |
| `API_URL` | API address (scheme, domain, port): Google callback base and allowed dev host. Default `http://localhost:3000` |
| `GOOGLE_OAUTH_CLIENT_ID`, `GOOGLE_OAUTH_CLIENT_SECRET` | Google sign in |
| `SKIP_GOOGLE_AUTH` | Set to `true` in development to skip Google and sign in as a fake `dev@example.com` user (found or created). Refuses to boot in production |
| `ALLOWED_EMAILS` | Comma-separated emails allowed to sign up and log in (Google and password), case-insensitive. Blank means everyone. Removing an email also locks out its existing account |
| `RAILS_MASTER_KEY` | Credentials |
| `RAILS_MAX_THREADS`, `SIDEKIQ_CONCURRENCY` | Concurrency |
| `RAILS_LOG_LEVEL` | Log level |
| `DEPLOY_HOST`, `DOCKER_REGISTRY_*`, `KAMAL_REGISTRY_PASSWORD` | Kamal deploy |

Every new variable goes into `.env.example` with an empty value. Secrets never enter the repository.

## Deploying to Heroku

One Heroku app serves both the API and the built frontend, so `FRONTEND_URL` and `API_URL` are the same URL.

```
heroku create
heroku buildpacks:add heroku/nodejs && heroku buildpacks:add heroku/ruby   # nodejs must come first
heroku addons:create heroku-postgresql && heroku addons:create heroku-redis
heroku config:set RAILS_MASTER_KEY=... DEVISE_JWT_SECRET_KEY=$(openssl rand -hex 64) \
  FRONTEND_URL=https://<app>.herokuapp.com API_URL=https://<app>.herokuapp.com \
  GOOGLE_OAUTH_CLIENT_ID=... GOOGLE_OAUTH_CLIENT_SECRET=...
git push heroku main
heroku ps:scale worker=1
```

The `Procfile` runs migrations on release, `web` (Puma) and `worker` (Sidekiq). The Node buildpack builds the frontend into `public/` (`heroku-postbuild` in the root `package.json`) and `SpaController` serves it for client routes. Add `https://<app>.herokuapp.com/api/v1/auth/google_oauth2/callback` as an authorized redirect URI in Google Cloud. The `cron` process is not deployed: use the Heroku Scheduler add-on. Never set `SKIP_GOOGLE_AUTH` there.

## Roadmap

[PLAN.md](PLAN.md) lists the features in build order: access and API base, credit request intake, decision pipeline, data enrichment, scoring, policy and pricing, manual review, audit and compliance, operations, and the back-office frontend.

## Working with Claude

[CLAUDE.md](CLAUDE.md) guides the agent. It looks for project knowledge in the Obsidian vault under `Projects/rails-api-vite-vue-template` before starting any task.
