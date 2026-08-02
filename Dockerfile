FROM golang:1.25-alpine AS builder

WORKDIR /app

COPY go.mod ./
COPY . .

RUN CGO_ENABLED=0 go build -o /http-server-projeto-korp .

FROM alpine:3.20

COPY --from=builder /http-server-projeto-korp /usr/local/bin/http-server-projeto-korp

EXPOSE 8080

ENTRYPOINT ["http-server-projeto-korp"]
