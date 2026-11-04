# service-order - imagem de produção enxuta (Node.js 24 LTS, sem dependências de dev)
FROM node:24-alpine
WORKDIR /app
ENV NODE_ENV=production PORT=3001 DB_PATH=/data/orders.db
COPY package.json package-lock.json ./
RUN npm ci --omit=dev && npm cache clean --force
COPY src ./src
# Pasta do banco SQLite, gravável pelo usuário sem privilégios "node"
RUN mkdir -p /data && chown node:node /data
USER node
EXPOSE 3001
HEALTHCHECK --interval=10s --timeout=3s --start-period=20s --retries=3   CMD node -e "fetch('http://localhost:3001/health').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"
CMD ["node", "--disable-warning=ExperimentalWarning", "src/app.js"]
