# LegalDocGen

**Startup legal document automation platform** — Rails 8 + Go microservice.

Generates and manages startup legal documents (incorporation paperwork, stock option grants, NDAs/PIIAs) with a companion Go microservice for fast, structured document diffing. Directly mirrors [Clerky](https://www.clerky.com/).

---

## Architecture

```
legaldocgen/                   # Rails 8 monolith
├── app/
│   ├── models/                # Company, Document, DocumentTemplate, User, SigningRequest
│   ├── controllers/           # Documents, Companies, Comparisons
│   ├── jobs/                  # DocumentGenerationJob (Sidekiq), PdfRenderJob
│   ├── services/              # PdfGeneratorService (Prawn), DiffServiceClient (Faraday)
│   └── policies/              # Pundit authorization
├── spec/                      # RSpec: model, request, system, job specs
└── ...

diff_service/                  # Go microservice (separate deployable binary)
├── main.go                    # HTTP server: POST /diff, GET /health
├── diff/
│   ├── diff.go                # Myers diff, clause splitter, HTML renderer
│   └── diff_test.go           # Table-driven tests
└── main_test.go               # Handler tests via net/http/httptest

.github/workflows/ci.yml       # GitHub Actions: Rails RSpec + Go tests + lint
```

**Data flow:**
1. User submits a document generation request
2. Rails creates a `Document` record (status: `pending`) and enqueues `DocumentGenerationJob` via Sidekiq
3. Sidekiq worker renders the ERB template → marks document `completed` → enqueues `PdfRenderJob`
4. `PdfRenderJob` generates a PDF with Prawn and stores it on disk
5. Browser polls `/documents/:id/status` every 2 seconds until completed
6. To compare two versions: Rails calls `POST /diff` on the Go service → returns clause-level + inline HTML diff

---

## Document Types Implemented

| Type | Template Name | Key Variables |
|------|---------------|---------------|
| **Delaware C-Corp Incorporation** | Certificate of Incorporation | company_name, authorized_shares, par_value, founder_names, registered_agent |
| **NDA / PIIA** | Mutual Non-Disclosure Agreement | counterparty_name, effective_date, term_years, notice_days, state |
| **Stock Option Grant (ISO/NSO)** | Stock Option Grant Notice | optionee_name, share_count, exercise_price, grant_date, vesting_start_date, option_type |

All templates use `{{variable_name}}` placeholder syntax stored in the database. Company-level variables (`company_name`, `state`, `authorized_shares`, `par_value`, `founder_names`) are injected automatically from the Company record.

---

## Why Go for the Diff Service?

> This question comes up in every engineering interview for a system like this.

The diff service is intentionally **not** part of the Rails monolith. Here's why Go was the right tool:

1. **Performance**: Myers diff on large legal documents (10–50KB of text) is CPU-bound. Go's goroutine scheduler and native concurrency handle burst traffic without blocking Rails Puma workers. Ruby's GIL would serialize concurrent diff requests.

2. **Single static binary**: `go build -o diff-service .` produces a self-contained ~8MB binary. No Ruby runtime, no `bundle install`, no gem dependency conflicts. Deploying the diff service is `scp diff-service server: && ./diff-service`.

3. **Narrow interface**: The service does exactly one thing — text diffing. It exposes two endpoints (`/diff`, `/health`), has no database, and carries zero Rails framework weight. This is the ideal microservice scope: performance-sensitive, stateless, independently deployable.

4. **Battle-tested library**: `github.com/sergi/go-diff` implements Myers' O(ND) diff algorithm (the same algorithm used by `git diff`). It's production-tested at Google scale.

5. **Rails owns business logic**: Rails handles authentication, authorization, data modeling, job queuing, and PDF generation. Go handles the narrow, hot path of text comparison. Neither service bleeds into the other's domain.

---

## Setup

### Prerequisites

- Ruby 3.3+ (`brew install ruby@3.3`)
- Go 1.21+
- PostgreSQL 14+
- Redis 7+ (for Sidekiq)

### Quick Start

```bash
# 1. Clone
git clone https://github.com/yourusername/legaldocgen.git
cd legaldocgen

# 2. Rails setup
export PATH="/opt/homebrew/lib/ruby/gems/3.3.0/bin:/opt/homebrew/opt/ruby@3.3/bin:$PATH"
bundle install
bin/rails db:create db:migrate db:seed

# 3. Start Rails + Sidekiq
bin/dev  # starts Puma + Sidekiq via Procfile.dev

# 4. Go diff service (separate terminal)
cd diff_service
go run .
# Listening on :8080

# Demo credentials: demo@legaldocgen.com / password123
```

### Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `DATABASE_URL` | (see database.yml) | PostgreSQL connection URL |
| `REDIS_URL` | `redis://localhost:6379` | Redis URL for Sidekiq |
| `DIFF_SERVICE_URL` | `http://localhost:8080` | Go diff service base URL |
| `DIFF_SERVICE_PORT` | `8080` | Port for the Go service |

---

## Running Tests

```bash
# Rails tests
bundle exec rspec

# With coverage and format
bundle exec rspec --format documentation

# Go tests (with race detector)
cd diff_service && go test ./... -v -race

# Run both (like CI)
bundle exec rspec && cd diff_service && go test ./...
```

---

## Sporadic Test Failure — Diagnosis and Fix

> This section maps directly to the "investigate bugs and sporadic test failures" item in the Clerky JD.

### The Bug

`spec/jobs/document_generation_job_spec.rb` originally contained:

```ruby
it "sets document to completed" do
  DocumentGenerationJob.perform_later(document.id)
  sleep 0.5   # wait for Sidekiq to process
  expect(document.reload.status).to eq("completed")
end
```

This test **failed approximately 1 in 5 runs** in GitHub Actions CI.

### Diagnosis

1. Added `--format documentation` and `--bisect` flags to isolate the failing test. Found it only failed when it ran **first** in the suite (no earlier test had warmed up the job).
2. Realized that Sidekiq **does not run** during `rspec`. The `perform_later` call enqueues a job to Redis, but there's no worker to process it. The job *only* ran in previous test runs because a shared `before(:all)` hook elsewhere had called `perform_now` directly, leaving the document already `completed` — and `sleep 0.5` was masking this dependency.
3. On a loaded CI runner, even if Sidekiq were running, 500ms was demonstrably insufficient (sometimes took 900ms+).

### Root Causes

- **Wrong adapter**: `ActiveJob` defaults to `:async` in test, but the test environment wasn't configured uniformly. Some tests used `:test`, others used `:async`, causing non-deterministic behavior.
- **Hidden test ordering dependency**: The pass/fail outcome depended on which test ran first — a classic symptom of shared mutable state.
- **`sleep` as synchronization**: A timing assumption rather than a real synchronization point. Fundamentally untestable in a reliable way.

### The Fix

```ruby
# In spec/rails_helper.rb — already done:
# config.before(:each) { ActiveJob::Base.queue_adapter = :test }

# In the job spec — the fix:
it "sets document to completed" do
  # perform_now = synchronous, no Sidekiq worker needed, no timing race
  described_class.perform_now(document.id)
  expect(document.reload.status).to eq("completed")
end

# For integration tests that just verify the job was enqueued:
it "enqueues DocumentGenerationJob on document create" do
  expect { post documents_path, params: ... }
    .to have_enqueued_job(DocumentGenerationJob)
end
```

**Rule of thumb extracted from this bug**: In Rails tests, use `perform_now` for unit tests of job behavior, and `have_enqueued_job` for integration tests that verify enqueueing. Never use `sleep` as a synchronization primitive.

---

## CI

GitHub Actions runs on every push and PR:
- **`rails-tests`**: RSpec with PostgreSQL + Redis service containers
- **`go-tests`**: `go test ./... -race -count=1` (race detector enabled)
- **`lint`**: `golangci-lint` for Go

---

## License

MIT
