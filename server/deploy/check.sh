#!/bin/sh
# Local HTTPS smoke test. Only loopback ports are published.
set -eu
cd "$(dirname "$0")/.."
umask 077
work=$(mktemp -d /tmp/alfurqan-check.XXXXXXXX)
project="alfurqan-check-$$"
compose() {
  docker compose -p "$project" --env-file "$work/config/site.env" -f compose.https.yaml "$@"
}
cleanup() {
  if [ -f "$work/config/site.env" ]; then
    compose down -v --rmi local >/dev/null || echo "Check Docker project $project" >&2
  fi
  rm -rf "$work"
}
trap cleanup EXIT
trap 'exit 1' INT TERM
node --env-file=.env deploy/configure.mjs "$work/config" localhost 127.0.0.1
export READER_ENV_FILE="$work/config/reader.env"
export READER_GATEWAY_FILE="$work/config/gateway.caddy"
export READER_HTTP_BIND=127.0.0.1:18081 READER_HTTPS_BIND=127.0.0.1:18445
# Docker Desktop NAT and native Docker use different client addresses.
export READER_HOST=localhost READER_CLIENTS="127.0.0.1 10.0.0.0/8 172.16.0.0/12 192.168.0.0/16"
compose up --build -d --wait --wait-timeout 100
for n in 1 2 3 4 5; do
  if compose exec -T https cat /data/caddy/pki/authorities/local/root.crt > "$work/ca.pem" 2>/dev/null; then break; fi
  sleep 1
done
check() {
  expected=$1
  shift
  status=$(curl --noproxy '*' --ipv4 --max-time 100 --cacert "$work/ca.pem" -sS -o "$work/result" -w '%{http_code}' "$@")
  echo "HTTPS $status (expected $expected)"
  test "$status" = "$expected"
}
url=https://localhost:18445
check 403 "$url/healthz"
check 403 -X POST "$url/reader/production/chapters"
check 403 "$url/reader/prelive/chapters"
check 200 -H 'X-Reader-Gateway: ignored' "$url/reader/production/chapters"
node -e 'const r=JSON.parse(require("fs").readFileSync(process.argv[1]));if(!Array.isArray(r.data.chapters)||r.data.chapters.length!==114)process.exit(1)' "$work/result"
(cd .. && flutter test --no-pub -r expanded tool/reader_https_test.dart \
  --dart-define=READER_URL="$url/reader/production/" --dart-define=READER_TEST_CA="$work/ca.pem")
