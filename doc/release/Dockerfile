FROM golang:1.27-bookworm AS build
WORKDIR /src
COPY go.mod main.go ./
RUN CGO_ENABLED=0 go build -ldflags '-s -w' -o /demo .

FROM scratch
COPY --from=build /demo /demo
USER 65534
EXPOSE 8080
ENTRYPOINT ["/demo"]
