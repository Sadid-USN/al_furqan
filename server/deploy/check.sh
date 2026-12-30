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
# Use rejected routes only. No requests to Quran Foundation or real credentials.
QF_ENV=production QF_SCOPES=test QF_CLIENT_ID=test QF_CLIENT_SECRET=test \
  node deploy/configure.mjs "$work/config" localhost public
export READER_ENV_FILE="$work/config/reader.env"
export READER_GATEWAY_FILE="$work/config/gateway.caddy"
export READER_HTTP_BIND=127.0.0.1:18081 READER_HTTPS_BIND=127.0.0.1:18445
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
check 200 "$url/privacy"
check 200 "$url/support"
check 403 -X POST "$url/support"
check 403 "$url/privacy.html"
check 403 "$url/healthz"
check 403 -X POST "$url/reader/production/chapters"
check 403 "$url/reader/prelive/chapters"
check 404 -H 'X-Reader-Gateway: ignored' "$url/reader/production/not_found"
check 400 "$url/reader/production/chapters?invalid"
# Spoofed addresses must still share the same budget at the TLS ingress.
node - "$work/ca.pem" <<'JS'
const https = require('node:https');
const ca = require('node:fs').readFileSync(process.argv[2]);
async function run() {
  for (let i=1;i<=30;i++) {
    const {statusCode,headers} = await new Promise((resolve,reject)=>{
      https.get('https://localhost:18445/reader/production/not_found',{
        ca,family:4,headers:{'X-Reader-IP':'192.0.2.'+i,'X-Forwarded-For':'192.0.2.'+i}
      },res=>{res.resume();res.on('end',()=>resolve(res));}).on('error',reject);
    });
    if (statusCode===429 && Number(headers['retry-after'])>0) {
      console.log('HTTPS 429 with Retry-After');
      return;
    }
    if(statusCode!==404) throw Error('Unexpected HTTP status '+statusCode);
  }
  throw Error('Missing rate limit');
}
run().catch(()=>{console.error('HTTPS throttling check failed');process.exitCode=1;});
JS
