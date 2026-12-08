# Build the frontend with the Node/Yarn toolchain.
FROM node:22-bookworm-slim AS frontend
WORKDIR /src
RUN corepack enable && corepack prepare yarn@1.22.22 --activate
COPY package.json yarn.lock .yarnrc ./
COPY frontend ./frontend
COPY tsconfig.json ./tsconfig.json
RUN yarn install --frozen-lockfile --network-timeout 120000 && yarn run build --env production

# Build and package the Linux x64 self-contained app.
FROM mcr.microsoft.com/dotnet/sdk:10.0 AS app-build
WORKDIR /src
COPY . .
RUN chmod +x build.sh && ./build.sh --backend --framework net10.0 --runtime linux-x64
COPY --from=frontend /src/_output/UI /src/_output/UI
RUN ./build.sh --packages --framework net10.0 --runtime linux-x64 \
    && chmod +x _artifacts/linux-x64/net10.0/Lidarr/Lidarr

# Runtime dependencies only; app files are self-contained.
FROM mcr.microsoft.com/dotnet/runtime-deps:10.0
WORKDIR /app
COPY --from=app-build /src/_artifacts/linux-x64/net10.0/Lidarr/ /app/
EXPOSE 8686
ENTRYPOINT ["/app/Lidarr", "-nobrowser", "-data=/config"]
