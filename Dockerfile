FROM node:24-bookworm-slim AS build
WORKDIR /app
ARG SOURCE_KEY
COPY source.enc unlock.mjs ./
RUN node unlock.mjs && rm source.enc unlock.mjs
RUN npm ci
RUN npm run build && node scripts/prepare-ocr.mjs

FROM node:24-bookworm-slim AS runtime
ENV NODE_ENV=production PORT=8080 OCR_LANG_PATH=/app/ocr-lang
WORKDIR /app
COPY --from=build /app/package.json /app/package-lock.json ./
RUN npm ci --omit=dev && npm cache clean --force
COPY --from=build /app/dist ./dist
COPY --from=build /app/server ./server
COPY --from=build /app/shared ./shared
COPY --from=build /app/src/App.tsx ./src/App.tsx
COPY --from=build /app/scripts ./scripts
COPY --from=build /app/ocr-lang ./ocr-lang
RUN mkdir -p .local/ocr && chown -R node:node /app
USER node
EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=5s --start-period=60s CMD node -e "fetch('http://127.0.0.1:8080/api/health').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"
CMD ["npm", "start"]
