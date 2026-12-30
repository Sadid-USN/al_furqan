FROM node:24-alpine AS verify
WORKDIR /app
COPY package*.json ./
RUN npm ci --ignore-scripts
COPY *.ts tsconfig.json ./
RUN ./node_modules/.bin/tsc && node --test content.test.ts gateway.test.ts
FROM node:24-alpine
WORKDIR /app
COPY --from=verify /app/package.json /app/main.ts /app/content.ts /app/gateway.ts /app/limits.ts ./
USER node
EXPOSE 8080
CMD ["node","main.ts"]
