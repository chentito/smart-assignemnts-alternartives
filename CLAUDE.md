# Symfony PHP Skeleton — CLAUDE.md

This file is the authoritative guide for Claude Code when working in any project forked from this skeleton. It describes how the project is structured, how to develop, test, and deploy, and what conventions must be followed.

---

## Project Overview

This repository is a **private Symfony skeleton**. Every new project starts by forking this repo and renaming it. All forks share the same architectural baseline: coding standards, directory layout, tooling, and CI configuration.

- **Framework**: Symfony 7.x (latest LTS)
- **Language**: PHP 8.3+
- **Package Manager**: Composer
- **Database**: PostgreSQL (via Doctrine ORM)
- **Queue**: Symfony Messenger + Redis
- **Testing**: PHPUnit + Pest (optional)
- **Linting/Static Analysis**: PHP-CS-Fixer, PHPStan (level 8), Rector
- **Containerization**: Docker + Docker Compose

---

## Directory Structure

```
project-root/
├── assets/                  # Frontend assets (if any — Webpack Encore)
├── bin/
│   └── console              # Symfony CLI entrypoint
├── config/
│   ├── packages/            # Bundle configuration (one file per bundle)
│   ├── routes/              # Route files
│   └── services.yaml        # DI container wiring
├── migrations/              # Doctrine migrations (never edit manually)
├── public/
│   └── index.php            # Web entrypoint — keep thin
├── src/
│   ├── Domain/              # Pure business logic — no framework deps
│   │   ├── Model/           # Entities, Value Objects, Aggregates
│   │   ├── Repository/      # Repository interfaces (contracts only)
│   │   ├── Event/           # Domain events
│   │   └── Exception/       # Domain-specific exceptions
│   ├── Application/         # Use cases (Commands, Queries, Handlers)
│   │   ├── Command/
│   │   ├── Query/
│   │   └── DTO/
│   ├── Infrastructure/      # Framework & external-service adapters
│   │   ├── Persistence/     # Doctrine entities, repositories, mappings
│   │   ├── Messaging/       # Messenger handlers, transports
│   │   ├── Http/            # Controllers, request/response transformers
│   │   └── Service/         # Third-party integrations
│   └── Shared/              # Cross-cutting utilities (clocks, UUIDs, etc.)
├── templates/               # Twig templates (if rendering HTML)
├── tests/
│   ├── Unit/                # Mirrors src/ — pure PHP, no Symfony kernel
│   ├── Integration/         # Uses real DB / services, minimal kernel boot
│   └── Functional/          # Full HTTP / CLI flow tests
├── var/
│   ├── cache/
│   └── log/
├── .env                     # Defaults — NEVER store secrets here
├── .env.local               # Local overrides — gitignored
├── .env.test                # Test environment overrides
├── .php-cs-fixer.dist.php
├── phpstan.neon
├── phpunit.xml.dist
├── rector.php
├── composer.json
└── docker-compose.yml
```

---

## Architecture: Hexagonal (Ports & Adapters)

The `src/` tree enforces a strict layering rule:

```
Domain ← Application ← Infrastructure
```

- **Domain** knows nothing about Symfony, Doctrine, or HTTP.
- **Application** orchestrates domain objects; knows only domain interfaces.
- **Infrastructure** implements those interfaces using concrete frameworks.

**Dependency direction is always inward.** A domain class must never import from `Infrastructure\` or `Application\`. Enforce this with PHPStan's deptrac or architecture rules in `phpstan.neon`.

### Value Objects

Prefer Value Objects over primitive types for domain concepts (Money, Email, UserId). Make them immutable — no setters.

### Entities / Aggregates

- Map Doctrine metadata via XML or PHP attributes inside `Infrastructure\Persistence\` — keep the domain model annotation-free.
- Aggregates expose domain events via a `releaseEvents(): array` method. Dispatch after persist.

---

## Coding Standards

### PHP Style

- Follow **PSR-12** plus Symfony coding standards (enforced by PHP-CS-Fixer).
- Run before every commit:
  ```bash
  composer cs-fix        # php-cs-fixer fix
  composer cs-check      # dry-run, used in CI
  ```
- Config file: `.php-cs-fixer.dist.php`

### Naming

| Thing | Convention | Example |
|---|---|---|
| Class | PascalCase | `CreateOrderHandler` |
| Method / variable | camelCase | `$orderId`, `findByEmail()` |
| Constant | UPPER_SNAKE | `MAX_RETRIES` |
| Service ID | snake_case FQCN alias | `app.order_repository` |
| Route name | `snake_case` with dots | `api.order.create` |
| Database table | `snake_case` plural | `order_items` |
| Env variable | `UPPER_SNAKE` | `DATABASE_URL` |

### PHP Rules

- Declare `strict_types=1` in every file.
- Type every parameter, return type, and property — no `mixed` unless genuinely unavoidable.
- Avoid `array` as a type hint; prefer typed collections or value objects.
- No `@suppress` or `// @phpstan-ignore` without a comment explaining why.
- Exceptions must extend domain-specific base exceptions, not `\Exception` directly.

---

## Static Analysis

```bash
composer analyse        # phpstan --level=8
composer rector-dry     # rector --dry-run (review before applying)
composer rector         # apply rector fixes
```

PHPStan is set to **level 8** (strict). New code must pass without baseline suppressions. If a third-party library causes false positives, add stubs — do not lower the level.

---

## Environment & Configuration

### Environment Variables

All configuration that changes per environment lives in `.env` files. Never hard-code secrets in PHP or YAML.

```
APP_ENV=dev|test|prod
APP_SECRET=<random>
DATABASE_URL=postgresql://user:pass@db:5432/app
REDIS_URL=redis://redis:6379
MAILER_DSN=smtp://...
```

`.env` — committed defaults (safe, non-secret).
`.env.local` — local overrides, gitignored.
`.env.test` — test environment (committed).

### Symfony Services

- Use **autowiring** and **autoconfigure** by default (`config/services.yaml`).
- Register only non-standard services explicitly.
- Prefer constructor injection. Never use `ContainerAwareTrait` or service locators except in factories.

---

## Database & Migrations

- Use **Doctrine Migrations** exclusively — never alter the schema manually.

```bash
composer db-diff        # doctrine:migrations:diff
composer db-migrate     # doctrine:migrations:migrate --no-interaction
composer db-rollback    # doctrine:migrations:execute --down <version>
```

- Migration files live in `migrations/`. They are committed and irreversible in production.
- Fixtures for dev/test data live in `src/DataFixtures/` and are loaded with:

```bash
composer fixtures       # doctrine:fixtures:load
```

---

## Testing

### Running Tests

```bash
composer test           # full suite (phpunit)
composer test-unit      # tests/Unit only
composer test-integration  # tests/Integration only
composer test-functional   # tests/Functional only
composer test-coverage  # generate HTML coverage to var/coverage/
```

### Test Structure

- **Unit tests** — no database, no HTTP, no Symfony kernel. Fast, isolated.
- **Integration tests** — use a real test database. Reset with transactions per test (`DAMA\DoctrineTestBundle`).
- **Functional tests** — use `WebTestCase` or `ApiTestCase` (API Platform). Assert HTTP responses.

### Guidelines

- Test behavior, not implementation. Test public interfaces, not private methods.
- One assertion concept per test method.
- Use factories (`zenstruck/foundry`) to build test objects — avoid raw `new Entity()` in tests.
- Every bug fix must include a regression test.
- Maintain coverage above **80%** on the `src/Domain/` and `src/Application/` layers.

---

## Common Composer Scripts

All day-to-day tasks run through Composer scripts defined in `composer.json`:

```bash
composer install         # install dependencies
composer update          # update dependencies (review changes)
composer cs-fix          # fix code style
composer cs-check        # check code style (CI)
composer analyse         # PHPStan static analysis
composer rector-dry      # preview Rector refactors
composer rector          # apply Rector refactors
composer test            # all tests
composer test-unit
composer test-integration
composer test-functional
composer test-coverage
composer db-diff         # generate migration
composer db-migrate      # run migrations
composer db-rollback     # rollback last migration
composer fixtures        # load dev fixtures
composer cache-clear     # cache:clear
```

---

## Git Workflow

### Branching

```
main          — production-ready, protected, no direct pushes
develop       — integration branch (optional, project-specific)
feature/xxx   — new feature
fix/xxx       — bug fix
chore/xxx     — tooling, CI, deps
release/x.y.z — release preparation
```

### Commit Messages

Follow **Conventional Commits**:

```
feat(order): add discount calculation
fix(auth): correct token expiry check
chore(ci): update PHP version to 8.3
refactor(domain): extract Money value object
test(order): add coverage for zero-quantity edge case
docs: update CLAUDE.md with migration instructions
```

Format: `type(scope): short imperative sentence` — max 72 chars.

### Pull Requests

- Every change goes through a PR; no direct pushes to `main`.
- PR must pass: CS check, PHPStan, all tests, Rector dry-run clean.
- Squash merge preferred to keep `main` history linear.

---

## Docker

```bash
docker compose up -d            # start all services
docker compose exec app bash    # shell into the PHP container
docker compose down             # stop all services
docker compose down -v          # stop and remove volumes (resets DB)
```

The `app` service runs PHP-FPM. Nginx (or Caddy) acts as the reverse proxy. A `worker` service runs `bin/console messenger:consume`.

---

## CI/CD Pipeline

Every push triggers the following pipeline (GitHub Actions):

1. **Lint** — PHP syntax check, YAML/XML validation.
2. **Code Style** — `composer cs-check`.
3. **Static Analysis** — `composer analyse`.
4. **Unit Tests** — fast, no DB.
5. **Integration & Functional Tests** — with PostgreSQL service container.
6. **Security Audit** — `composer audit`.

All steps must be green before merging.

---

## Security Checklist

- Never log sensitive data (passwords, tokens, PII).
- Use Symfony's `PasswordHasherInterface` for password hashing — never `md5`/`sha1`.
- Validate and sanitize all user input at the HTTP layer before it enters the domain.
- Use parameterized queries via Doctrine — never raw SQL string concatenation.
- CSRF protection enabled on all state-changing HTML forms.
- Rate-limit authentication endpoints.
- Keep `composer audit` clean — no known vulnerabilities in dependencies.

---

## Forking This Skeleton

When starting a new project:

1. Fork this repository (GitHub → "Use this template" or fork).
2. Rename the repo to match the project name.
3. Update `composer.json` → `name` field and `description`.
4. Update `.env` with real app-specific values.
5. Run `composer install`.
6. Run `docker compose up -d && composer db-migrate && composer fixtures`.
7. Delete anything domain-specific that was left from a previous fork (example entities, controllers, fixtures).
8. Begin development on a `feature/` branch.

---

## Claude Code Guidance

When working in this project, Claude must:

- **Always run `composer cs-fix` and `composer analyse` after any code change** before reporting the task as complete.
- **Never modify files in `migrations/`** manually — use `composer db-diff`.
- **Never add logic to Controllers** beyond request parsing and delegating to an Application layer service.
- **Never access `$_GET`, `$_POST`, or `$_SERVER` directly** — use Symfony's `Request` object.
- **Use `readonly` properties** for Value Objects and DTOs where possible.
- **Prefer `final` classes** unless inheritance is explicitly required.
- **Keep services stateless** — no instance state that changes between requests.
- When adding a new feature: create Domain model → Application Command/Query → Infrastructure adapter → Controller → test each layer.
- When fixing a bug: write a failing test first, then fix, then confirm test passes.
- Do not install packages without confirming with the user — new dependencies affect all forks.
