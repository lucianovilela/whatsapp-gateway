FROM node:22-alpine AS builder
WORKDIR /app

# Toolchain para compilar o better-sqlite3 caso nao haja binario pre-compilado para musl.
RUN apk add --no-cache python3 make g++

COPY package.json package-lock.json prisma.config.ts ./
COPY prisma ./prisma
RUN npm ci

COPY . .
# Os modulos de rota leem DATABASE_PATH ao serem carregados durante o build.
RUN DATABASE_PATH=/tmp/build.db npx next build

FROM node:22-alpine AS runner
WORKDIR /app

# openssl: Prisma CLI no db push; bash e sqlite: script de limpeza; su-exec: troca para o usuario node.
RUN apk add --no-cache openssl bash sqlite su-exec

ENV NODE_ENV=production \
    PORT=3000 \
    DATABASE_PATH=/app/data/gateway.db

COPY --from=builder --chown=node:node /app/package.json /app/next.config.ts /app/prisma.config.ts ./
COPY --from=builder /app/node_modules ./node_modules
COPY --from=builder --chown=node:node /app/.next ./.next
COPY --from=builder --chown=node:node /app/public ./public
COPY --from=builder --chown=node:node /app/prisma ./prisma
COPY --from=builder --chown=node:node /app/generated ./generated
COPY --chown=node:node docker-entrypoint.sh ./
COPY --chown=node:node scripts/purge-old-requests.sh ./scripts/

RUN sed -i 's/\r$//' docker-entrypoint.sh scripts/purge-old-requests.sh \
    && chmod +x docker-entrypoint.sh scripts/purge-old-requests.sh \
    && mkdir -p /app/data && chown node:node /app/data

# O entrypoint inicia o crond como root e roda o app como node via su-exec.
VOLUME ["/app/data"]
EXPOSE 3000

ENTRYPOINT ["./docker-entrypoint.sh"]