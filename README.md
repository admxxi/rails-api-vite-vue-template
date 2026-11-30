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
| HTTP client | Faraday + faraday-retry |
| Tests | RSpec, FactoryBot, Faker, shoulda-matchers, WebMock, VCR |
| Quality | RuboCop (rails-omakase), Brakeman, bundler-audit |
| Frontend | Vue 3, Vite, TypeScript, Pinia, vue-router (`/frontend`) |
| Containers | Docker Compose (dev), Kamal (deploy) |

## Getting started

Requirements: Docker, or Ruby 4.0.10 with Node 22, pnpm, PostgreSQL 16 and Redis 7.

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
cd frontend && pnpm install && pnpm dev   # frontend on :5173
```

## Tests and quality gates

```bash
docker compose --profile test run --rm api-test      # RSpec in a throwaway database
bundle exec rspec                                    # or locally

bin/rubocop
bin/brakeman
bin/bundler-audit
cd frontend && pnpm exec vue-tsc --noEmit -p tsconfig.app.json
```

CI runs the same checks on every pull request.

## API

Versioned under `/api/v1`. Authentication is a JWT returned in the `Authorization` header on sign in; send it back on later requests.

```
POST   /api/v1/auth/sign_up
POST   /api/v1/auth/sign_in
DELETE /api/v1/auth/sign_out
GET    /api/v1/me
PATCH  /api/v1/me
GET    /up                    # health check
```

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
| `FRONTEND_URL` | CORS allowed origin |
| `RAILS_MASTER_KEY` | Credentials |
| `RAILS_MAX_THREADS`, `SIDEKIQ_CONCURRENCY` | Concurrency |
| `RAILS_LOG_LEVEL` | Log level |
| `DEPLOY_HOST`, `DOCKER_REGISTRY_*`, `KAMAL_REGISTRY_PASSWORD` | Kamal deploy |

Every new variable goes into `.env.example` with an empty value. Secrets never enter the repository.

## Roadmap

[PLAN.md](PLAN.md) lists the features in build order: access and API base, credit request intake, decision pipeline, data enrichment, scoring, policy and pricing, manual review, audit and compliance, operations, and the back-office frontend.

## Working with Claude

[CLAUDE.md](CLAUDE.md) guides the agent. It looks for project knowledge in the Obsidian vault under `Projects/rails-api-vite-vue-template` before starting any task.
