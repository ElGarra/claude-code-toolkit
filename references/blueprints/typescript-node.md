# Blueprint: TypeScript + Node.js API

## Stack
- Runtime: Node.js {{NODE_VERSION}}
- Language: TypeScript (strict)
- Framework: Fastify
- Database: PostgreSQL via Prisma
- Testing: Vitest
- Linting: ESLint + Prettier
- CI: GitHub Actions

## Directory Structure
```
{{PROJECT_NAME}}/
├── src/
│   ├── routes/
│   │   └── health.ts
│   ├── services/
│   │   └── .gitkeep
│   ├── middleware/
│   │   └── error-handler.ts
│   ├── utils/
│   │   └── logger.ts
│   ├── config.ts
│   └── main.ts
├── tests/
│   └── routes/
│       └── health.test.ts
├── prisma/
│   └── schema.prisma
├── .github/
│   └── workflows/
│       └── ci.yml
├── .env.example
├── .gitignore
├── Dockerfile
├── docker-compose.yml
├── package.json
├── tsconfig.json
└── README.md
```

## Files

### package.json
```json
{
  "name": "{{PROJECT_NAME}}",
  "version": "0.1.0",
  "private": true,
  "type": "module",
  "scripts": {
    "dev": "tsx watch src/main.ts",
    "build": "tsc",
    "start": "node dist/main.js",
    "test": "vitest run",
    "test:watch": "vitest",
    "lint": "eslint src/ tests/",
    "format": "prettier --write 'src/**/*.ts' 'tests/**/*.ts'",
    "typecheck": "tsc --noEmit",
    "db:migrate": "prisma migrate dev",
    "db:generate": "prisma generate"
  },
  "dependencies": {
    "fastify": "^5.0.0",
    "@fastify/cors": "^10.0.0",
    "@prisma/client": "^6.0.0",
    "zod": "^3.23.0",
    "pino": "^9.0.0"
  },
  "devDependencies": {
    "typescript": "^5.6.0",
    "tsx": "^4.19.0",
    "vitest": "^2.1.0",
    "@types/node": "^{{NODE_VERSION}}.0.0",
    "prisma": "^6.0.0",
    "eslint": "^9.0.0",
    "prettier": "^3.3.0",
    "@typescript-eslint/eslint-plugin": "^8.0.0",
    "@typescript-eslint/parser": "^8.0.0"
  }
}
```

### tsconfig.json
```json
{
  "compilerOptions": {
    "target": "ES2022",
    "module": "ESNext",
    "moduleResolution": "bundler",
    "outDir": "dist",
    "rootDir": "src",
    "strict": true,
    "esModuleInterop": true,
    "skipLibCheck": true,
    "forceConsistentCasingInFileNames": true,
    "resolveJsonModule": true,
    "declaration": true,
    "declarationMap": true,
    "sourceMap": true
  },
  "include": ["src"],
  "exclude": ["node_modules", "dist"]
}
```

### src/main.ts
```typescript
import Fastify from 'fastify';
import cors from '@fastify/cors';
import { config } from './config.js';
import { healthRoutes } from './routes/health.js';
import { errorHandler } from './middleware/error-handler.js';
import { logger } from './utils/logger.js';

const app = Fastify({ logger: true });

app.register(cors);
app.setErrorHandler(errorHandler);
app.register(healthRoutes, { prefix: '/api' });

async function start() {
  try {
    await app.listen({ port: config.port, host: '0.0.0.0' });
    logger.info(`Server running on port ${config.port}`);
  } catch (err) {
    logger.error(err);
    process.exit(1);
  }
}

start();
```

### src/config.ts
```typescript
import { z } from 'zod';

const envSchema = z.object({
  PORT: z.coerce.number().default(3000),
  NODE_ENV: z.enum(['development', 'production', 'test']).default('development'),
  DATABASE_URL: z.string().default('postgresql://postgres:postgres@localhost:5432/{{PROJECT_NAME}}'),
});

export const config = envSchema.parse(process.env);
```

### src/routes/health.ts
```typescript
import { FastifyInstance } from 'fastify';

export async function healthRoutes(app: FastifyInstance) {
  app.get('/health', async () => {
    return { status: 'ok', timestamp: new Date().toISOString() };
  });
}
```

### src/middleware/error-handler.ts
```typescript
import { FastifyError, FastifyReply, FastifyRequest } from 'fastify';
import { logger } from '../utils/logger.js';

export function errorHandler(error: FastifyError, request: FastifyRequest, reply: FastifyReply) {
  logger.error({ err: error, url: request.url }, 'Request error');

  const statusCode = error.statusCode ?? 500;
  reply.status(statusCode).send({
    error: statusCode >= 500 ? 'Internal Server Error' : error.message,
  });
}
```

### src/utils/logger.ts
```typescript
import pino from 'pino';

export const logger = pino({
  level: process.env.NODE_ENV === 'test' ? 'silent' : 'info',
});
```

### tests/routes/health.test.ts
```typescript
import { describe, it, expect } from 'vitest';
import Fastify from 'fastify';
import { healthRoutes } from '../../src/routes/health.js';

describe('GET /api/health', () => {
  it('returns ok status', async () => {
    const app = Fastify();
    app.register(healthRoutes, { prefix: '/api' });

    const response = await app.inject({ method: 'GET', url: '/api/health' });

    expect(response.statusCode).toBe(200);
    expect(response.json()).toMatchObject({ status: 'ok' });
  });
});
```

### prisma/schema.prisma
```prisma
generator client {
  provider = "prisma-client-js"
}

datasource db {
  provider = "postgresql"
  url      = env("DATABASE_URL")
}

// Add your models here
```

### .env.example
```
PORT=3000
NODE_ENV=development
DATABASE_URL=postgresql://postgres:postgres@localhost:5432/{{PROJECT_NAME}}
```

### .gitignore
```
node_modules/
dist/
.env
*.log
.DS_Store
```

### Dockerfile
```dockerfile
FROM node:{{NODE_VERSION}}-slim AS base
WORKDIR /app

FROM base AS deps
COPY package.json package-lock.json* ./
RUN npm ci

FROM base AS build
COPY --from=deps /app/node_modules ./node_modules
COPY . .
RUN npm run build

FROM base AS production
ENV NODE_ENV=production
COPY --from=deps /app/node_modules ./node_modules
COPY --from=build /app/dist ./dist
COPY package.json ./
EXPOSE 3000
CMD ["node", "dist/main.js"]
```

### docker-compose.yml
```yaml
services:
  app:
    build: .
    ports:
      - "3000:3000"
    environment:
      - DATABASE_URL=postgresql://postgres:postgres@db:5432/{{PROJECT_NAME}}
    depends_on:
      db:
        condition: service_healthy

  db:
    image: postgres:16
    environment:
      POSTGRES_DB: {{PROJECT_NAME}}
      POSTGRES_USER: postgres
      POSTGRES_PASSWORD: postgres
    ports:
      - "5432:5432"
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U postgres"]
      interval: 5s
      timeout: 5s
      retries: 5
    volumes:
      - pgdata:/var/lib/postgresql/data

volumes:
  pgdata:
```

### .github/workflows/ci.yml
```yaml
name: CI
on: [push, pull_request]

jobs:
  test:
    runs-on: ubuntu-latest
    services:
      postgres:
        image: postgres:16
        env:
          POSTGRES_DB: test
          POSTGRES_USER: postgres
          POSTGRES_PASSWORD: postgres
        ports: ["5432:5432"]
        options: --health-cmd pg_isready --health-interval 10s --health-timeout 5s --health-retries 5

    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
        with:
          node-version: {{NODE_VERSION}}
          cache: npm
      - run: npm ci
      - run: npm run typecheck
      - run: npm run lint
      - run: npm test
        env:
          DATABASE_URL: postgresql://postgres:postgres@localhost:5432/test
```

### README.md
```markdown
# {{PROJECT_NAME}}

## Setup
\`\`\`bash
npm install
docker compose up db -d
npx prisma migrate dev
npm run dev
\`\`\`

## Commands
- `npm run dev` — development server with hot reload
- `npm test` — run tests
- `npm run lint` — lint code
- `npm run format` — format code
- `npm run typecheck` — type check
- `npm run db:migrate` — run database migrations
\`\`\`
```
