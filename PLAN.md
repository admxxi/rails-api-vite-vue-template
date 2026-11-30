# PLAN.md — rails-api-vite-vue-template

Numbered by build order. Each feature should be shippable on its own, with specs, following the recipes in `STRUCTURE.md` §11. Source of domain knowledge: Obsidian `Projects/rails-api-vite-vue-template/knowledge/how-to-make.md.md` (credit engine pipeline). Update this plan as new notes land in that folder.

Status: `[ ]` todo · `[~]` in progress · `[x]` done

## Phase 0 — Foundation

- [x] 0.1 Rails 8 API-only scaffold (Postgres, Sidekiq, Devise + JWT, Blueprinter, Faraday, RSpec) per `STRUCTURE.md`
- [x] 0.2 Vue 3 + Vite + TS frontend skeleton (router, Pinia, `services/api.ts`)
- [x] 0.3 Docker Compose, Caddy proxy, Procfiles, CI workflow
- [ ] 0.4 Verify the stack boots: `docker compose up`, `db:migrate`, commit `db/schema.rb`, run the test profile
- [ ] 0.5 `git init`, first commit, quality gates green (`rubocop`, `brakeman`, `bundler-audit`, `vue-tsc`)

## Phase 1 — Access and API base

- [ ] 1.1 Auth endpoints verified end to end (sign up, sign in, sign out, `GET/PATCH /me`) with request specs
- [ ] 1.2 Machine-to-machine API keys for client systems that call the engine (hashed, revocable, per client)
- [ ] 1.3 Standard error shape and status codes across all controllers (`render_error`, 401/404/422/502)

## Phase 2 — Credit request intake

- [ ] 2.1 `CreditApplication` model (applicant document CPF/CNPJ, declared income, requested amount, term, status)
- [ ] 2.2 Input validation: document format and check digits, value and term bounds
- [ ] 2.3 `POST /api/v1/applications` returns `202` and enqueues the analysis, `GET /api/v1/applications/:id` returns the result
- [ ] 2.4 Idempotency key so a retried request does not create a second analysis

## Phase 3 — Decision pipeline (core)

- [ ] 3.1 Pipeline orchestrator service with explicit stages and a predictable result object
- [ ] 3.2 Hard rules (knockout): minimum age, internal blacklist, known fraud. Run before any paid lookup
- [ ] 3.3 Internal blacklist model and management endpoints
- [ ] 3.4 Decision outcomes: `approved`, `denied`, `manual_review`, each with machine-readable reason codes
- [ ] 3.5 Synchronous evaluation endpoint (`POST /api/v1/evaluate`) for low-latency callers

## Phase 4 — Data enrichment (provider/repository pattern, `STRUCTURE.md` §6)

- [ ] 4.1 `Enrichment` facade, `BaseRepository` contract, `Data.define` result structs, ordered fallback across providers
- [ ] 4.2 Credit bureau provider(s): score, restrictions, protests
- [ ] 4.3 Public data and anti-fraud provider(s)
- [ ] 4.4 Open Finance / SCR provider (consent-based)
- [ ] 4.5 Timeouts, retries and circuit breaker per provider, with a defined contingency (secondary provider, else manual review)
- [ ] 4.6 Response cache for bureau calls, TTL configurable (they are billed per request)
- [ ] 4.7 WebMock/VCR specs with no live network

## Phase 5 — Scoring and risk

- [ ] 5.1 Rule-based score: income commitment (debt-to-income) and bureau score thresholds
- [ ] 5.2 Rule engine with rules stored as data, changeable without a deploy
- [ ] 5.3 Probability-of-default model interface (pluggable; start rule-based, ML later)
- [ ] 5.4 Score explanation: which factors drove the result

## Phase 6 — Credit policy and pricing

- [ ] 6.1 `CreditPolicy` model with versioning (e.g. `politica_v2.4`) and an active version
- [ ] 6.2 Limit calculation from income and risk
- [ ] 6.3 Risk-based pricing: interest rate by risk band, installment simulation
- [ ] 6.4 Champion/challenger: route a share of traffic to a challenger policy and compare results

## Phase 7 — Manual review (mesa de crédito)

- [ ] 7.1 Review queue for `manual_review` cases
- [ ] 7.2 Analyst roles and permissions
- [ ] 7.3 Approve/deny with justification, request extra documents
- [ ] 7.4 Review SLA tracking and notifications (mailers queue)

## Phase 8 — Audit and compliance

- [ ] 8.1 Immutable decision log: snapshot of all inputs, rule and policy versions, output
- [ ] 8.2 LGPD: data retention, anonymization, applicant data export and deletion
- [ ] 8.3 Access log for who read which application
- [ ] 8.4 Replay a past decision from its snapshot

## Phase 9 — Operations

- [ ] 9.1 Webhook callbacks to client systems when an async analysis finishes (signed, retried)
- [ ] 9.2 Metrics: latency per stage, approval rate, provider failure and cost
- [ ] 9.3 Rate limiting per API client
- [ ] 9.4 Kamal deploy config and production environment checklist
- [ ] 9.5 Sidekiq dashboard behind auth

## Phase 10 — Frontend (back office)

- [ ] 10.1 Sign-in and app shell
- [ ] 10.2 Applications list and detail (decision, reasons, score factors)
- [ ] 10.3 Manual review workspace
- [ ] 10.4 Policy and rule management
- [ ] 10.5 Blacklist and API client management
- [ ] 10.6 Dashboards (approval rate, volume, latency)

## Open questions

- Is this a standalone engine for external clients, an internal back-office tool, or both? It decides how much of Phase 10 is needed.
- Which bureaus and providers are in scope, and are there contracts or sandbox keys?
- Is Brazil-only (CPF/CNPJ, SCR, LGPD) confirmed?
- Is ML scoring in scope for v1, or rule-based only?
