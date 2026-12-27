import { randomBytes } from "node:crypto";
import { mkdirSync, writeFileSync } from "node:fs";
import { isIPv4 } from "node:net";
import { join } from "node:path";

const [dir, host, ...clients] = process.argv.slice(2);
const publicAccess = clients.length === 1 && clients[0] === "public";
const local = host === "localhost";
const domain = /^(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,63}$/;
if (
  !dir ||
  !host ||
  (!local && !isIPv4(host) && !domain.test(host)) ||
  !clients.length ||
  (!publicAccess && !clients.every(isIPv4))
) {
  throw Error(
    "Expected output directory, hostname and public or allowed client IPv4 addresses",
  );
}
const { QF_ENV, QF_CLIENT_ID, QF_CLIENT_SECRET, QF_SCOPES } = process.env;
if (QF_ENV !== "production" || !QF_CLIENT_ID || !QF_CLIENT_SECRET || !QF_SCOPES)
  throw Error("Production server settings are missing");
const GATEWAY_KEY = randomBytes(32).toString("hex");
const entries = Object.entries({
  QF_ENV,
  QF_CLIENT_ID,
  QF_CLIENT_SECRET,
  QF_SCOPES,
  GATEWAY_KEY,
});
if (entries.some(([, value]) => /['\r\n]/.test(value)))
  throw Error("Invalid server environment value");
mkdirSync(dir, { mode: 0o700 });
function save(name, data) {
  writeFileSync(join(dir, name), data, { mode: 0o600, flag: "wx" });
}
save("reader.env", entries.map(([k, v]) => k + "='" + v + "'\n").join(""));
save("gateway.caddy", 'header_up X-Reader-Gateway "' + GATEWAY_KEY + '"\n');
save(
  "site.env",
  `READER_HOST=${host}\nREADER_TLS=${isIPv4(host) ? "public_ip" : "automatic"}\nREADER_CLIENTS='${publicAccess ? "0.0.0.0/0 ::/0" : clients.join(" ")}'\n`,
);
