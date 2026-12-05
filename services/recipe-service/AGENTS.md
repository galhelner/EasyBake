# Recipe Service (`services/recipe-service`) — Agent Instructions

`recipe-service` (port `4000`) is EasyBake's primary REST API and orchestration gateway (Node.js 22, TypeScript, Express, Prisma 7, Supabase Auth & Storage, Multer, Zod, Winston).

## Non-Obvious Rules & Gotchas

- **Auth & ID Mapping**:
  - Every endpoint except `GET /health` requires `X-App-Secret` matching `process.env.INTERNAL_APP_SECRET`.
  - `auth.middleware.ts` sets `req.user.id` to the **Supabase Auth UUID** (`User.authId`), **not** the internal Prisma `User.id`. Always resolve `User.id` via `where: { authId: req.user.id }` (or `author: { authId: req.user.id }`).
- **Route Ordering & Permissions**:
  - In `recipe.routes.ts`, `/folders` routes must remain declared **before** parametric `/:id` routes.
  - `GET /recipes/:id` intentionally allows **any** authenticated user to read a recipe (so shared community chat recipes can be viewed), while `PUT` and `DELETE` enforce `author: { authId: req.user.id }`.
  - `/chat/internal/*` endpoints are internal callbacks invoked by `ai-service` ADK tools forwarding the user's `Authorization` and `X-App-Secret` headers.
- **Database (`pgvector` & Schema Sync)**:
  - `Recipe.embedding` is `Unsupported("vector(768)")?`. Always read/write it with `prisma.$queryRaw` / `prisma.$executeRaw` using `CAST(${vectorLiteral} AS vector)` and `<=>`.
  - Any change to `prisma/schema.prisma` **must** be mirrored in `services/chat-service/prisma/schema.prisma`, followed by `npx prisma generate` in both services.
- **Uploads, Validation & Errors**:
  - Validate request payloads in controllers with `zod` (`safeParse`), returning `400` with `{ error: 'Validation error', details: parsed.error.flatten() }`.
  - Forward service/unexpected errors via `forwardError(...)` (`AppError` for expected 4xx statuses).
  - Clean up Multer temporary uploads (`tmp/uploads`) in a `finally` block.

## Verification Commands

- **Unit tests (CI enforced, mock external deps)**: `npm run test:unit`
- **Lint (CI enforced, 0 warnings)**: `npm run lint`
- **TypeScript build (CI enforced)**: `npm run build`
- **Dev server**: `npm run dev`
