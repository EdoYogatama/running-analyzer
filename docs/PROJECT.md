# Running Progress Analyzer (working title)

> **Last updated:** 2026-12-17
> **Current phase:** Phase 0 (not started)

## How to use this file

- This file is the source of truth for **decisions and the plan**. The repo is the source of truth for code.
- Keep one copy in the Claude Project knowledge and one in the repo (`docs/PROJECT.md`).
- Work in **one chat per phase**. At the end of each chat, ask Claude for an updated "Progress log", "Decisions log" and "Open questions", then replace this file in both places.
- Record every significant technical decision as a short ADR in `docs/adr/` and add a row to the Decisions log below.

---

## 1. Goal and scope

**What:** A web app that analyzes running progress from activity files exported from smartwatches (FIT, GPX, TCX).

**Audience:** Personal use first. Possibly released to the public later.

**Purpose:** A portfolio project that shows both **data** (data mining background) and **full-stack** skills. The company stack at work is restricted, so this project also uses a mainstream stack that is common in Indonesian job ads.

**Approach:** Built in many small iterations. Each phase must leave the app in a working, demoable state.

**In scope now:** file upload, parsing, storage, dashboards, metrics, training-load trends, data-mining features, basic auth, deployment.

**Out of scope for now:** smartwatch or Strava/Garmin API sync, native mobile app, AI-generated insights.

**App angle (the one question it answers better than existing tools):** *not decided yet, see Open question OQ1.*

---

## 2. Context and constraints

- **Limited personal data.** Early phases use a synthetic-run generator, sample FIT files, and the owner's own runs. The generator also provides test fixtures and injects known GPS and heart-rate glitches.
- **Time assumption:** about 10 to 15 focused hours per week (assumed, adjust if wrong). Total estimate: roughly 11 to 17 weeks.
- **Small-data limit for data mining.** One runner's history is too small for some methods (for example clustering). Validate on synthetic data or a public research dataset (check its license) and show confidence in the UI.
- **Work laptop (Windows).** The project is built on a company laptop. The company Confluence lists Rancher Desktop as usable, so Docker Desktop is not needed. Whether personal projects are allowed on the laptop still has to be confirmed (OQ6). Assume the laptop may be monitored, and keep the project fully separate from the employer (see "Local development environment" in section 4).
- **Data-access landscape** (checked December 2026, re-verify before building any sync feature):
  - Strava: third-party apps may only show a user's data to that user, and using Strava API data in AI models is prohibited. New developer apps have user caps.
  - Garmin: the Connect Developer Program reopened in October 2026. Business tiers are for organizations, the free Starter tier delivers no history from before a user connects and has limited capacity, and larger apps pay per active user. A personal API key exists but only for the account owner's own data. Garmin can revoke access, and has been removing some fields from files sent to third parties.
  - Apple Health and Android Health Connect are on-device APIs and need a native companion app, not a pure web app.
  - Conclusion: never depend on any single API. File upload works with every watch brand and needs no approvals.

---

## 3. Decisions log

| ID | Decision | Reason |
|----|----------|--------|
| D1 | Personal use first, public release possible later. | Keeps scope manageable while leaving the door open. |
| D2 | Ingest data by **file upload** (FIT, GPX, TCX). Smartwatch/API sync is deferred. | Brand-independent, no approvals or fees, users own their data, and API terms are restrictive and changing. |
| D3 | **Web-first build with a thin, framework-free `core/` package from day one.** | Limited data makes UI-first practical, but metric logic must not leak into API routes or React components. |
| D4 | **Basic auth and a simple landing page move into Phase 1.** Hardening stays in Phase 7. | Retrofitting per-user data isolation later is painful. A public release and a portfolio both need a real login flow. |
| D5 | Stack: **FastAPI + Next.js (TypeScript) + PostgreSQL**, containerized. | Python fits the data side. Next.js, PostgreSQL, Python, Docker and CI/CD are all common or rising in Indonesian tech job ads. |
| D6 | Store the **original uploaded files**, treat everything else as derived. Version metrics with `metrics_version`. | Lets improved formulas be re-run over the whole history without re-uploads. |
| D7 | **PostgreSQL from the start.** Per-second streams as Parquet files, summaries and metadata in Postgres. | Avoids a later migration. Streams are bulky and read-mostly. |
| D8 | Sessions in **httpOnly cookies** (database-backed), Argon2 password hashing, a vetted auth library (FastAPI Users or similar), and the API as the real authority on access. | Avoids tokens in localStorage and hand-rolled crypto. Logout and revocation actually work. |
| D9 | Track progress with `PROJECT.md` (Project knowledge plus repo `docs/`), ADRs, GitHub milestones per phase, and one chat per phase. | Claude chats do not share context unless it is in project knowledge. The repo doubles as portfolio material. |
| D10 | Develop on the Windows work laptop with **Rancher Desktop** (dockerd/moby engine, WSL2, Kubernetes off) instead of Docker Desktop. | The company Confluence lists it as usable. It gives the standard `docker` and `docker compose` CLI, so the same compose file works locally and in CI. |
| D11 | Keep the project fully separate from the employer: personal accounts, no company code or data, written confirmation of policy, work outside work hours. | Avoids IP and policy conflicts, and keeps the project clean for a public portfolio. |

---

## 4. Tech stack

| Layer | Choice | Why |
|-------|--------|-----|
| Backend language | Python (current stable) | Fits the data background, shares code with notebooks, strong FIT/GPX libraries. |
| API framework | FastAPI + Pydantic | Typed, async, auto-generates an OpenAPI spec for a typed frontend client. |
| Core package | Plain Python package (`core/`): fitdecode, gpxpy, pandas, numpy, scipy, scikit-learn, ruptures | Framework-free and unit-testable, no web imports. |
| Database | PostgreSQL + SQLAlchemy 2.0 + Alembic | Common and rising in job ads. Migrations show maturity. |
| Stream storage | Parquet files (local volume, later object storage) | Per-second data stays out of relational tables. |
| Background jobs | FastAPI `BackgroundTasks` first, later arq (Redis) if needed | No extra infrastructure until there is a real reason. |
| Auth | FastAPI Users (or similar), Argon2, httpOnly cookie sessions | Vetted library, safer than hand-rolled auth. |
| Frontend | Next.js (React) + TypeScript + Tailwind | Mainstream, fastest-growing frontend item in web job ads. |
| Data fetching | TanStack Query + generated client (openapi-typescript or Orval) | Keeps frontend and backend types in sync. |
| Charts | Apache ECharts | Handles thousands of points with zoom and linked charts. |
| Maps | MapLibre GL JS with a free-tier tile provider | Open source. Do not use OpenStreetMap's public tile server in production. |
| Testing | pytest, Vitest + Testing Library, Playwright (a few end-to-end tests) | Covers each layer. Metrics get known-answer tests. |
| Code quality | ruff, mypy, ESLint, Prettier, pre-commit | Cheap, and reviewers notice. |
| Tooling | uv (Python), pnpm (Node), monorepo | Fast, reproducible setup. |
| Containers | Docker CLI + docker compose (web, api, postgres; redis later), run locally with Rancher Desktop (dockerd engine, WSL2 on Windows) | One-command setup for reviewers. Rancher Desktop is the container tool available on the work laptop. |
| CI/CD | GitHub Actions | Lint, test, build and deploy on every merge. |
| Deployment | One cloud, containerized (e.g. GCP Cloud Run + managed Postgres) | GCP and Azure are both growing in job ads. Check current free-tier pricing before committing. |
| Documentation | README, architecture diagram, short ADRs | Explaining decisions is a large part of the portfolio value. |

### Local development environment (Windows work laptop + Rancher Desktop)

**Container tooling**

- Rancher Desktop provides the standard `docker` and `docker compose` commands through the **dockerd (moby)** container engine, so the same compose file runs locally and in CI. Do not use the containerd/nerdctl option.
- Kubernetes stays **off**. It is not needed and wastes memory.
- On Windows, Rancher Desktop runs on **WSL2**. Per its documentation, the machine needs virtualization support, and installing WSL2 and the optional privileged service needs admin rights (afterwards it can be used as a normal user). The documentation recommends 8 GB of memory and 4 CPUs.
- The privileged service is only needed to expose containers on interfaces other than 127.0.0.1. Local development works with 127.0.0.1, so it can be skipped if admin rights are not available.
- Requirements differ per Rancher Desktop version (current docs list Windows 11 or Windows Server 2025, older versions listed Windows 10). Use the version and install method approved in the company Confluence and read that version's docs.
- Image pulls may be blocked by a company proxy or TLS inspection. Rancher Desktop's docs list URL patterns to allow through a proxy. Ask IT about proxy settings or an internal registry mirror if pulls fail.
- Fallback if containers are blocked: a native PostgreSQL install (record it as an ADR).

**Separation from the employer**

- Check the employment contract (IP clauses) and IT acceptable-use policy. Get written confirmation if anything is unclear (OQ6).
- Use a personal GitHub account, a personal email for cloud and domain accounts, a separate browser profile, a per-repo git `user.email` and a separate SSH key.
- Never copy company code, data, snippets or credentials into the project. Keep the repo outside any company-synced or backed-up folder.
- Assume the laptop is monitored. Do not store personal logins on it. Real runs contain GPS tracks that can reveal your home location, so only load them if you accept that risk, and trim the start and end of those files first. Otherwise use synthetic or sample files. Anything shared or deployed (demo mode) uses synthetic or anonymized data only.
- Work on the project outside work hours.
- Keep secrets in a git-ignored `.env` and commit only `.env.example`.

---

## 5. Architecture principles

1. `core/` has **no web or database imports**. It parses files, cleans data and computes metrics with pure, tested functions.
2. Keep the **raw file** of every upload. Derived data must be reproducible from it.
3. Every user-owned table has a `user_id`, and every query filters by the current user.
4. Store `metrics_version` with computed results and provide a reprocess job.
5. Deduplicate uploads per user (file hash, start time).
6. Downsample streams on the server so charts stay fast.
7. Generate the typed frontend client from the OpenAPI spec, never hand-write fetch types.
8. The Next.js middleware check on protected routes is for user experience only. The API enforces access.
9. Serve web and API under the same site (for example proxy `/api` through Next.js) so cookies stay first-party. Use SameSite cookies and CSRF protection for state-changing requests.

**Planned repo layout**

```
.
├── core/             # framework-free Python package: parsing, cleaning, metrics
├── api/              # FastAPI app, auth, DB models, migrations, background jobs
├── web/              # Next.js + TypeScript frontend
├── notebooks/        # exploratory analysis and data-mining prototypes
├── docs/             # PROJECT.md, ADRs (docs/adr/), architecture diagram
├── docker-compose.yml
└── .github/workflows/
```

---

## 6. Phase plan

Estimates assume about 10 to 15 focused hours per week.

### Phase 0: Foundation (about 1 week)

- [ ] Set up Rancher Desktop on the work laptop and verify docker compose works (see the walkthrough below this checklist)
- [ ] Create the monorepo (`core/`, `api/`, `web/`, `notebooks/`, `docs/`) with uv, pnpm, ruff, mypy, ESLint, Prettier and pre-commit
- [ ] docker compose (web, api, Postgres) and a GitHub Actions pipeline that lints and tests
- [ ] Write down the app's angle (resolve OQ1)
- [ ] Draft the data model: users, runs, run files, run metrics, stream references, with `user_id` on every user-owned table
- [ ] Start the ADR folder

**Done when:** `docker compose up` starts Postgres on the laptop, a hello-world page talks to the API and the database, and CI is green.

#### Setup walkthrough: Rancher Desktop on Windows

Phase 0 is the first phase that runs docker compose, so the container setup lives here. Menu names can differ slightly between Rancher Desktop versions.

**Before installing**

- [ ] Confirm company policy allows personal projects on this laptop (OQ6).
- [ ] Find the Rancher Desktop version and install method approved in the company Confluence, and read that version's install docs.
- [ ] Check that virtualization is enabled (Task Manager > Performance > CPU shows "Virtualization: Enabled").
- [ ] Arrange admin help if needed. Installing WSL2 and the privileged service needs admin rights.

**Install**

1. Install WSL from an elevated PowerShell with `wsl --install`, then reboot if asked. Current Rancher Desktop docs say WSL must be installed before running the Rancher Desktop installer (older docs said the installer handles it).
2. Run the Rancher Desktop installer. If you cannot get admin rights for the privileged service, skip it. Local development only needs 127.0.0.1.
3. On first start, open Preferences and set:
   - Container engine: **dockerd (moby)**
   - Kubernetes: **disabled**
   - WSL integration: enable it for your Ubuntu distribution if you plan to develop inside WSL

**Verify**

```powershell
docker version
docker compose version
docker run --rm hello-world
docker pull postgres   # pin an exact version in docker-compose.yml later
```

If `docker compose` is not found, ask IT or check Confluence how the compose plugin is provided. It is a separate CLI component on some setups.

**Resources and project location**

- The documentation recommends 8 GB of memory and 4 CPUs. On Windows the VM runs inside WSL2, so memory and CPU limits normally come from WSL2's settings (`%UserProfile%\.wslconfig`). Verify this in your version's Preferences. Lower the limits if the laptop is tight, and raise them if containers get killed.
- Recommended: keep the repo inside the WSL filesystem (for example `~/projects/running-analyzer`) instead of under `C:\`. File watching and installs are usually much faster there.

**If image pulls fail**

- Likely cause: company proxy or TLS inspection. Check Rancher Desktop's proxy documentation for the URLs to allow, and ask IT for proxy settings or an internal registry mirror.
- Fallback: install PostgreSQL natively and record the decision as an ADR.

**Smoke test with the project**

- [ ] `docker-compose.yml` with a `postgres` service (pinned version, named volume, healthcheck, credentials from `.env`)
- [ ] `docker compose up -d` starts it, and the API can connect
- [ ] Know the difference: `docker compose down` keeps the data, `docker compose down -v` deletes it

### Phase 1: Web shell, landing page and auth (2 to 3 weeks)

- [ ] Landing page: short pitch, log in and register buttons (full redesign comes in Phase 8)
- [ ] Auth backend: FastAPI Users (or similar), Argon2, database-backed cookie sessions, a `current_user` dependency used by every endpoint
- [ ] Cookie safety: same-site setup, SameSite cookies, CSRF protection
- [ ] Auth frontend: register, login, logout pages and protected routes in Next.js
- [ ] App shell: navigation, run list page, run detail skeleton
- [ ] Run endpoints, migrations, and a typed client generated from OpenAPI
- [ ] Synthetic-run generator and seed script (dev user, synthetic runs, a few real runs)
- [ ] Test: a second user cannot read, edit or delete the first user's runs

**Done when:** you can register, log in, see seeded runs through the real API, log out, and be blocked from protected pages.

### Phase 2: Upload and ingestion (1 to 2 weeks)

- [ ] Upload endpoint with size and type limits, raw file storage, hash-based dedupe per user
- [ ] FIT, GPX and TCX parsers into one normalized stream format (handle FIT semicircle coordinates, paused time, multiple sessions, missing heart rate, timezones)
- [ ] Basic summaries: distance, duration, average pace, elevation gain, average heart rate
- [ ] Processing status in the UI (processing, ready, failed with a readable reason) and multi-file upload

**Done when:** a messy file produces either a run page or a clear error, backed by fixture-based tests.

### Phase 3: Run detail and dashboard (1 to 2 weeks)

- [ ] Run detail: route map, linked pace, heart rate, elevation and cadence charts, per-km splits and laps
- [ ] Dashboard: weekly and monthly volume, pace trend, calendar heatmap, personal bests, date filters
- [ ] Server-side downsampling

**Done when:** your real run history looks right and loads quickly.

### Phase 4: Cleaning and core metrics (1 to 2 weeks)

- [ ] GPS and pace smoothing, heart-rate spike handling, moving versus elapsed time
- [ ] Configurable heart-rate zones, training load score (e.g. TRIMP), aerobic decoupling, efficiency factor
- [ ] `metrics_version` stored with results, plus a reprocess job

**Done when:** known-answer tests pass and injected synthetic glitches are detected.

### Phase 5: Training load and trends (about 1 week)

- [ ] Fitness and fatigue curves from exponentially weighted load, weekly summaries, consistency, ramp-rate warnings
- [ ] Data-completeness indicator (for example, how many runs lack heart rate)

**Done when:** the trends page tells a coherent story for your own history.

### Phase 6: Data-mining features (2 to 3 weeks)

- [ ] Interval detection with change-point methods
- [ ] Run-type clustering (easy, tempo, interval, long)
- [ ] Race-time prediction
- [ ] Prototype in notebooks first, then move stable code into `core/`
- [ ] Compare against simple baselines (e.g. Riegel formula), use time-based train/test splits, avoid leakage
- [ ] Show confidence in the UI and be upfront about the small-data limit

**Done when:** each feature has a notebook write-up, a baseline comparison, and a UI surface that explains its output.

### Phase 7: Public-readiness hardening (1 to 2 weeks)

- [ ] Email verification and password reset (needs an email service)
- [ ] Rate limiting and brute-force protection, upload hardening, security headers, secrets management
- [ ] GPS privacy zones (hide start and end near home), data export, account and data deletion
- [ ] Optional social login (e.g. Google)
- [ ] Check obligations under Indonesia's personal data protection law (location data is involved)

**Done when:** the checklist is complete, including re-running the cross-user isolation tests against every endpoint, new ones included.

### Phase 8: Deployment and portfolio polish (about 1 week)

- [ ] Deploy via CI/CD to one cloud with a domain, plus basic logging and error tracking
- [ ] Demo mode: a read-only demo account seeded with synthetic runs, no sign-up needed
- [ ] Redesign the landing page using real screenshots
- [ ] README: problem, architecture diagram, screenshots or short GIF, key decisions and trade-offs
- [ ] Short write-up of the data-mining findings

---

## 7. Habits for every phase

- Write tests as you go, not at the end.
- Update the ADR folder when a decision is made.
- Keep commits small and the Git history clean.
- Re-run the cross-user isolation tests whenever a new endpoint is added.

---

## 8. Progress log

| Date | Phase | Notes |
|------|-------|-------|
| 2026-12-16 | Planning | Idea discussed, stack and phase plan agreed. Phase 0 not started. |
| 2026-12-17 | Planning | Dev environment decided: Windows work laptop with Rancher Desktop (dockerd, WSL2). Setup walkthrough added to Phase 0, decisions D10 and D11 and open questions OQ6 and OQ7 added. Phase 0 still not started. |

---

## 9. Open questions

- **OQ1:** What is the app's angle, the one question it answers better than Strava, Garmin Connect, Runalyze or intervals.icu? (Resolve in Phase 0.)
- **OQ2:** Which cloud and region for deployment? Check current free-tier pricing.
- **OQ3:** Final auth library choice (FastAPI Users or an alternative), to be confirmed with an ADR in Phase 1.
- **OQ4:** How much personal run data is available, and which watch brand and file formats does it come in?
- **OQ5:** Will the app really go public? If yes, the privacy and legal check in Phase 7 becomes mandatory.
- **OQ6:** Does the employment contract and IT policy allow personal projects on the work laptop? Get written confirmation if unclear. (Resolve before Phase 0 starts.)
- **OQ7:** Which Rancher Desktop version and install method does the company approve, and do image pulls work through the company proxy (or is there an internal registry mirror)? (Resolve in Phase 0.)

---

## 10. Later options

- Strava or Garmin sync (re-check each provider's terms first)
- Native companion app for Apple Health and Health Connect
- AI-generated insights (check each provider's data terms first)
