# =============================================================
# Dockerfile multi-stage - Meteora Backend (NestJS + Prisma)
# Estágios: base -> deps -> build -> (tools | prod-deps -> runner)
# =============================================================

# ---------- base: imagem leve, OpenSSL e usuário sem privilégios ----------
FROM node:22-alpine AS base
# hadolint ignore=DL3018
RUN apk add --no-cache openssl
WORKDIR /app
RUN chown node:node /app
USER node

# ---------- deps: todas as dependências (dev + prod) ----------
FROM base AS deps
COPY --chown=node:node package*.json ./
RUN npm ci

# ---------- build: gera o Prisma Client e compila o NestJS ----------
FROM deps AS build
COPY --chown=node:node . .
RUN npx prisma generate && npm run build

# ---------- tools: imagem completa p/ migrations e seed (prisma + ts-node) ----------
FROM build AS tools

# ---------- prod-deps: remove as dependências de desenvolvimento ----------
FROM build AS prod-deps
RUN npm prune --omit=dev

# ---------- runner: imagem final, só o essencial para rodar ----------
FROM base AS runner
ENV NODE_ENV=production
LABEL org.opencontainers.image.title="meteora-api" \
      org.opencontainers.image.description="Meteora Backend - API GraphQL (NestJS + Prisma)"
COPY --from=prod-deps --chown=node:node /app/node_modules ./node_modules
COPY --from=prod-deps --chown=node:node /app/dist ./dist
COPY --from=prod-deps --chown=node:node /app/package.json ./
EXPOSE 3000
# O build gera dist/src/main.js (o prisma/seed.ts também entra na compilação)
CMD ["node", "dist/src/main.js"]
