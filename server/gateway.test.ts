import test from "node:test";
import assert from "node:assert/strict";
import { once } from "node:events";
import { gatewayServer } from "./gateway.ts";
import { Limits, clientNetwork } from "./limits.ts";
import { foundation, Problem } from "./content.ts";

const address = "192.0.2.10";
const env = { QF_ENV: "production", GATEWAY_KEY: "a".repeat(32) };
test("IPv6 privacy suffixes share a budget and mapped IPv4 addresses normalize", () => {
  assert.equal(clientNetwork("::ffff:192.0.2.10"), address);
  assert.equal(
    clientNetwork("2001:db8::1"),
    clientNetwork("2001:0db8:0:0:abcd::2"),
  );
  assert.notEqual(clientNetwork("2001:db8:1::"), clientNetwork("2001:db8::"));
  assert.throws(() => clientNetwork("bad"), { status: 403 });
});
test("independent client, global, and sync budgets replenish over time", () => {
  const limits = new Limits();
  for (let i = 0; i < 6; i++) limits.acquire(address, true, 0)();
  assert.throws(() => limits.acquire(address, true, 0), {
    status: 429,
    retry: "5",
  });
  for (let i = 0; i < 13; i++) limits.acquire(address, false, 0)();
  assert.throws(() => limits.acquire(address, false, 0), {
    status: 429,
    retry: "1",
  });
  for (let i = 0; i < 11; i++) limits.acquire("192.0.2.11", false, 0)();
  assert.throws(() => limits.acquire("192.0.2.12", false, 0), { status: 429 });
  limits.acquire(address, true, 5000)();
  limits.acquire(address, true, 130000)();
});
test("busy clients cannot occupy all slots and sync leaves capacity for catalogs", () => {
  const limits = new Limits();
  const slots = Array.from({ length: 3 }, () =>
    limits.acquire(address, true, 0),
  );
  assert.throws(() => limits.acquire(address, false, 0), { status: 429 });
  assert.throws(() => limits.acquire("192.0.2.11", true, 0), { status: 429 });
  for (let i = 0; i < 3; i++)
    slots.push(limits.acquire("192.0.2.11", false, 0));
  assert.throws(() => limits.acquire("192.0.2.12", false, 0), { status: 429 });
  slots.forEach((release) => release());
  limits.acquire(address, true, 0)();
});
test("gateway rejects untrusted, malformed and excessive requests before upstream", async (t) => {
  let calls = 0;
  const server = gatewayServer(env, async () => {
    calls++;
    return { chapters: [] };
  });
  server.listen(0, "127.0.0.1");
  await once(server, "listening");
  t.after(() => {
    server.close();
    server.closeAllConnections();
  });
  const bound = server.address();
  assert.ok(bound && typeof bound !== "string");
  const base = "http://127.0.0.1:" + bound.port + "/reader/production/";
  const headers = {
    "x-reader-ip": address,
    "x-reader-gateway": env.GATEWAY_KEY,
  };
  assert.equal((await fetch(base + "chapters")).status, 403);
  assert.equal(
    (await fetch(base + "chapters", { headers, method: "POST" })).status,
    403,
  );
  assert.equal((await fetch(base + "chapters?bad", { headers })).status, 400);
  assert.equal(
    (
      await fetch(base + "chapters", {
        headers: { ...headers, "x-sync-checkpoint": "abc" },
      })
    ).status,
    400,
  );
  assert.equal((await fetch(base + "unknown", { headers })).status, 404);
  assert.equal(calls, 0);
  for (let i = 0; i < 17; i++) {
    const response = await fetch(base + "chapters", {
      headers: { ...headers, "x-forwarded-for": "192.0.2." + i },
    });
    assert.equal(response.status, 200);
    await response.json();
  }
  const denied = await fetch(base + "chapters", { headers });
  assert.equal(denied.status, 429);
  assert.equal(denied.headers.get("retry-after"), "1");
  assert.equal(await denied.text(), "{}");
  assert.equal(calls, 17);
});
test("upstream throttling pauses other calls even with no Retry-After", async () => {
  let now = 0,
    calls = 0;
  const get = foundation(
    { ...env, QF_CLIENT_ID: "test", QF_CLIENT_SECRET: "test" },
    async () => {
      calls++;
      return new Response(null, { status: 429 });
    },
    0,
    () => now,
  );
  await assert.rejects(get("chapters"), { status: 429, retry: "5" });
  now = 3000;
  await assert.rejects(get("chapters"), { status: 429, retry: "2" });
  assert.equal(calls, 1);
  now = 5001;
  await assert.rejects(get("chapters"), Problem);
  assert.equal(calls, 2);
});
