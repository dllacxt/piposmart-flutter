FROM debian:bookworm-slim AS ui
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl git unzip xz-utils && rm -rf /var/lib/apt/lists/*
RUN git clone --depth 1 --branch 3.50.3 https://github.com/flutter/flutter.git /opt/flutter
ENV PATH="/opt/flutter/bin:${PATH}"
RUN flutter config --no-analytics && flutter precache --web
WORKDIR /app
COPY frontend/ .
RUN flutter pub get && flutter build web --release --no-web-resources-cdn

FROM golang:1.27-alpine AS api
WORKDIR /src
COPY backend/go.* ./
RUN go mod download
COPY backend/ .
RUN CGO_ENABLED=0 go build -trimpath -o /piposmart .

FROM alpine:3.23
COPY --from=api /piposmart /usr/local/bin/
COPY --from=ui /app/build/web /web
ENV WEB_DIR=/web ADDR=:8787
USER 65532
EXPOSE 8787
ENTRYPOINT ["piposmart"]
