#!/bin/sh
# entrypoint.sh – ejecuta migraciones y luego levanta la API
# Se asume que los scripts de migración están en el directorio raíz del contenedor (/app)

set -e

echo "Ejecutando migraciones..."
# Ejecutar todos los archivos que empiecen con migrate_ y terminen en .js
for file in /app/migrate_*.js; do
  if [ -f "$file" ]; then
    echo "Running $file"
    node "$file"
  fi
done

echo "Migraciones completadas. Iniciando la API..."
exec node index.js
