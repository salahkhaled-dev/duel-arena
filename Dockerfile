# Duelborne en production : le client est construit par Vite et les données de jeu
# (cartes, scripts, images, sons) sont téléchargées pendant le build, car l'instance
# gratuite n'a pas de disque persistant.
FROM node:22-bookworm-slim AS build
RUN apt-get update && apt-get install -y --no-install-recommends git ca-certificates \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --no-audit --no-fund
COPY . .
RUN npm run fetch-cards -- --no-images \
 && npm run fetch-ocg \
 && npm run build \
 && npm run fetch-cards -- --size=cropped \
 && npm run fetch-sounds \
 && rm -rf data/raw

FROM node:22-bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends git ca-certificates \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /app
ENV NODE_ENV=production \
    PORT=10000 \
    DUEL_SAVE_DIR=/tmp/save
COPY --from=build /app/node_modules ./node_modules
COPY --from=build /app/package.json ./
COPY --from=build /app/src ./src
COPY --from=build /app/vendor ./vendor
COPY --from=build /app/dist ./dist
COPY --from=build /app/data ./data
COPY --from=build /app/decks ./decks
RUN mkdir -p /tmp/save decks/user
EXPOSE 10000
CMD ["node", "src/server/index.ts", "--prod"]
