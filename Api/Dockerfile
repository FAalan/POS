# ─── Stage 1: Build dependencies ──────────────────────────────────────────────
FROM node:20-alpine AS builder

# Instalar herramientas de compilación para módulos nativos (bcrypt, sqlite3)
RUN apk add --no-cache make gcc g++ python3

WORKDIR /app

# Copiar archivos de dependencias
COPY package*.json ./

# Instalar dependencias compilando módulos nativos
RUN npm ci

# ─── Stage 2: Production image ────────────────────────────────────────────────
FROM node:20-alpine AS production

# Instalar libstdc++ necesaria para los binarios nativos de sqlite3 y tzdata para los husos horarios
RUN apk add --no-cache libstdc++ tzdata

WORKDIR /app

# Copiar node_modules ya compilados y listos desde la etapa anterior
COPY --from=builder /app/node_modules ./node_modules

# Copiar el código fuente (excluyendo lo que está en .dockerignore)
COPY . .

# Copiar script de entrypoint, limpiar finales de línea Windows (CRLF -> LF) y darle permisos
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN sed -i 's/\r$//' /usr/local/bin/entrypoint.sh && \
    chmod +x /usr/local/bin/entrypoint.sh

# Crear los directorios persistentes con los permisos correctos
RUN mkdir -p /app/data /app/uploads && \
    chown -R node:node /app

# Usar usuario no-root por seguridad
USER node

# Puerto de la API
EXPOSE 3000

# Variable de entorno: path de la base de datos en el volumen persistente
ENV DB_PATH=/app/data/pos.db \
    NODE_ENV=production

# Comando de arranque usando el entrypoint
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
