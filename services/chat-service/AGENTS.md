# Chat Service (`services/chat-service`) — Agent Instructions

`chat-service` (port `4001`) provides real-time community chat via Socket.IO and Express, user profile display name management, and `@aichef` community AI assistant integration. Built with Node.js 22, TypeScript, Express 5, Socket.IO, Prisma 7 (`@prisma/adapter-pg`), Supabase Auth, Zod, and Winston.

---

## 1. Architecture & Conventions

Follows the monorepo **Route -> Controller -> Service** pattern (plus `src/sockets/` for Socket.IO event wiring) defined in the root `AGENTS.md`:

- **Auth & User Resolution**: `authenticateToken(token)` in `src/middlewares/auth.middleware.ts` verifies the Supabase JWT and resolves `authId -> User.id`. Unlike `recipe-service`, `req.user.userId` and `authSocket.userId` are **already** the internal Prisma `User.id`.
- **Prisma Access Pattern**: `src/lib/prismaClient.ts` exports a lazy factory `getPrismaClient()` (default export) rather than an eager instance. Always call `getPrismaClient()` to obtain the client.
- **Schema Sync**: `prisma/schema.prisma` must stay identical to `services/recipe-service/prisma/schema.prisma`; run `npx prisma generate` in both services after any schema change.
- **Community AI Assistant**: `@aichef` (`messageType: 'ai-assistant'`) calls `ai-service` (`/api/agent/chat` with `session_id: "community-chat-${userId}"`) and saves/broadcasts replies under system user `id: 'ai-chef'` (`authId: 'system:ai-chef'`) as an `ai-assistant` text message and, when present, a `recipePreview` card.
- **Error Handling**: Throw `AppError` (`src/utils/errors.ts`) from services for expected HTTP errors and delegate in controllers via `forwardError(...)`.

---

## 2. Verification Commands

- **Install & generate Prisma client**: `npm install && npx prisma generate`
- **Dev server (hot reload)**: `npm run dev`
- **Linter (CI enforced, `--max-warnings=0`)**: `npm run lint`
- **Unit tests (CI enforced)**: `npm run test:unit`
- **TypeScript build (CI enforced)**: `npm run build`
