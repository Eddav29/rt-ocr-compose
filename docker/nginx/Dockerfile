FROM node:22.14.0-bookworm-slim AS assets
WORKDIR /src
COPY package.json package-lock.json vite.config.js .npmrc ./
COPY resources ./resources
COPY public ./public
RUN npm ci && npm run build

FROM nginx:1.29.1-alpine
COPY public /var/www/html/public
COPY --from=assets /src/public/build /var/www/html/public/build
COPY --from=docker docker/nginx/default.conf /etc/nginx/conf.d/default.conf
