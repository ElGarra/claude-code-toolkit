# Example CLAUDE.md — TypeScript + Node.js API

## Stack
- Language: TypeScript (strict mode)
- Runtime: Node.js 20
- Framework: Fastify
- Database: PostgreSQL via Prisma
- Testing: Vitest
- Linting: ESLint + Prettier
- CI: GitHub Actions

## Commands
- Install: `npm install`
- Build: `npm run build`
- Test: `npm test`
- Test (watch): `npm run test:watch`
- Test (single file): `npx vitest run src/services/user.test.ts`
- Lint: `npm run lint`
- Format: `npm run format`
- Type check: `npx tsc --noEmit`
- Dev server: `npm run dev`
- Migrations: `npx prisma migrate dev`
- New migration: `npx prisma migrate dev --name description`
- Generate Prisma client: `npx prisma generate`

## Architecture
- `src/routes/` — Fastify route handlers (one file per resource)
- `src/services/` — Business logic (one service per domain)
- `src/models/` — Prisma schema and generated types
- `src/middleware/` — Auth, validation, error handling
- `src/utils/` — Shared helpers
- `tests/` — Mirrors src/ structure, *.test.ts files
- `prisma/` — Schema and migrations

## Conventions
- 2-space indentation, semicolons, single quotes
- Exported functions need JSDoc with @param and @returns
- Use Zod for input validation at API boundaries
- Use Result pattern for errors (no throwing in services)
- Database access only through services, never in routes
- Environment config via `src/config.ts`, never process.env directly
- One router per resource, mounted in src/main.ts

## Common Workflows
- **Add a new route**: Create file in `src/routes/`, service in `src/services/`, test in `tests/`, mount in `src/main.ts`
- **Add a DB field**: Update `prisma/schema.prisma` → `npx prisma migrate dev --name add_field` → update service + route + test
- **Debug a test**: `npx vitest run --reporter=verbose src/path/to.test.ts`

## Self-Healing Protocol
When tests fail: read error → identify root cause → minimal fix → re-run failing test → full suite → max 3 attempts.

## What NOT to Do
- No console.log in production code (use logger)
- No any types
- No raw SQL (use Prisma)
- No business logic in route handlers
