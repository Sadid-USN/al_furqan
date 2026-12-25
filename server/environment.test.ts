import { readFileSync } from "node:fs";
import { parseEnv } from "node:util";
import test from "node:test";
import assert from "node:assert/strict";

test("the public environment template has no credentials", () => {
  const template = parseEnv(
    readFileSync(new URL(".env.example", import.meta.url), "utf8"),
  );
  for (const key of ["QF_CLIENT_ID", "QF_CLIENT_SECRET", "GATEWAY_KEY"]) {
    assert.ok(template[key] === "", "Clear " + key + " in .env.example");
  }
});
