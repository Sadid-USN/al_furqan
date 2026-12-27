import test from "node:test";
import assert from "node:assert/strict";
import { reader, foundation, Problem } from "./content.ts";
const env = {
  QF_ENV: "prelive",
  QF_CLIENT_ID: "example",
  QF_CLIENT_SECRET: "example",
  QF_SCOPES: "content",
};
test("Server caches OAuth, refreshes once on 401 and keeps secrets off content requests", async () => {
  let tokens = 0,
    calls = 0;
  const get = foundation(
    env,
    async (url, init) => {
      const headers = new Headers(init?.headers);
      assert.equal(init?.redirect, "error");
      if (String(url).endsWith("/oauth2/token")) {
        assert.equal(
          String(url),
          "https://prelive-oauth2.quran.foundation/oauth2/token",
        );
        assert.equal(init?.method, "POST");
        assert.equal(headers.get("accept"), "application/json");
        assert.equal(
          headers.get("content-type"),
          "application/x-www-form-urlencoded",
        );
        assert.equal(
          (init?.body as URLSearchParams).get("grant_type"),
          "client_credentials",
        );
        assert.ok(headers.get("authorization")?.startsWith("Basic "));
        return Response.json({
          access_token: "demo" + ++tokens,
          expires_in: 3600,
        });
      }
      assert.equal(headers.get("authorization"), null);
      assert.equal(headers.get("x-auth-token"), "demo" + tokens);
      return ++calls === 1
        ? new Response(null, { status: 401 })
        : Response.json({ chapters: [] });
    },
    0,
  );
  await reader(get, "chapters");
  await reader(get, "chapters");
  assert.deepEqual([tokens, calls], [2, 3]);
});
test("403 has no retry, arbitrary paths never reach upstream", async () => {
  let sent = 0;
  const get = foundation(
    env,
    async () => {
      sent++;
      return new Response(null, { status: 403 });
    },
    0,
  );
  for (const p of [
    "https://invalid.test",
    "pages/605",
    "sync/mushafs/2",
    "chapters?key=demo",
  ])
    await assert.rejects(reader(get, p), { status: 404 });
  await assert.rejects(reader(get, "chapters"), { status: 403 });
  assert.equal(sent, 1);
});
test("Sync uses relative cursors, fixed snapshot and final checkpoint after rebootstrap", async () => {
  const requests: string[] = [];
  const data = await reader(
    async (path) => {
      requests.push(path);
      if (path.includes("sync_token")) throw new Problem(422);
      if (path.includes("bootstrap"))
        return {
          sync: {
            has_more: true,
            next_page_url: "/api/v4/resources/sync?cursor=opaque",
            mutations: [
              {
                sequence: 1,
                type: "RESOURCE_CREATE",
                resource_group: "translations",
                resource_id: 8,
                snapshot_url: "/api/v4/resources/snapshots/translations/8",
              },
            ],
          },
        };
      if (path.includes("snapshots"))
        return {
          schema_version: 1,
          resource_group: "translations",
          resource_id: 8,
          records: [{ id: 1, text: "sample" }],
        };
      return {
        sync: { has_more: false, next_sync_token: "ok", mutations: [] },
      };
    },
    "sync/translations/8",
    "old",
  );
  assert.equal(data.checkpoint, "ok");
  assert.equal(data.changes[0].rows[0].text, "sample");
  assert.equal(requests.at(-1), "resources/sync?cursor=opaque");
});
test("An external next page cannot receive credentials", async () => {
  await assert.rejects(
    reader(
      async () => ({
        sync: {
          has_more: true,
          mutations: [],
          next_page_url: "https://invalid.test",
        },
      }),
      "sync/quran_core/1",
    ),
    Problem,
  );
});
test("Page joins all batches, filters neighbouring words and checks lookup", async () => {
  const data = await reader(async (path) => {
    assert.match(path, /mushaf=4/);
    if (path.startsWith("pages/lookup"))
      return { pages: { 1: { from: "1:1", to: "1:2" } } };
    const n = Number(path.split("=").at(-1));
    return {
      pagination: {
        current_page: n,
        total_records: 2,
        next_page: n === 1 ? 2 : null,
      },
      verses: [
        {
          verse_key: "1:" + n,
          words: [{ page_number: 1, text_uthmani: "TEST" }, { page_number: 2 }],
        },
      ],
    };
  }, "pages/1");
  assert.equal(data.words.length, 2);
});

test("concurrent callers share a single renewal before expiration", async () => {
  let issued = 0,
    time = 10000;
  const get = foundation(
    env,
    async (url) => {
      if (String(url).endsWith("/oauth2/token"))
        return Response.json({
          access_token: "fake" + ++issued,
          expires_in: 3600,
        });
      return Response.json({ chapters: [] });
    },
    0,
    () => time,
  );
  await Promise.all([get("chapters"), get("chapters")]);
  time += 3539000;
  await get("chapters");
  assert.equal(issued, 1);
  time += 1000;
  await Promise.all([get("chapters"), get("chapters")]);
  assert.equal(issued, 2);
});

test("persistent 401 stops after the second attempt", async () => {
  let issued = 0,
    requests = 0;
  const get = foundation(
    env,
    async (url) => {
      if (String(url).endsWith("/oauth2/token"))
        return Response.json({
          access_token: "fake" + ++issued,
          expires_in: 3600,
        });
      requests++;
      return new Response(null, { status: 401 });
    },
    0,
  );
  await assert.rejects(get("chapters"), { status: 401 });
  assert.deepEqual([issued, requests], [2, 2]);
});

import { timings } from "./timing.ts";
test("chapter timing rejects mismatched words, invalid ranges and ayah arrays", () => {
  const file = {
    id: 1,
    chapter_id: 1,
    audio_url: "https://download.quranicaudio.com/test.mp3",
  };
  const check = (segments: number[][]) =>
    timings(
      {
        ...file,
        timestamps: [
          { verse_key: "1:1", timestamp_from: 50, timestamp_to: 400, segments },
        ],
      },
      1,
      1,
    );
  assert.deepEqual(
    check([
      [1, 50, 100],
      [2, 105, 400],
    ]),
    { verses: 1, words: 2 },
  );
  assert.deepEqual(timings(file, 1, 1), { verses: 0, words: 0 });
  for (const span of [
    [0, 1, 50, 100],
    [2, 50, 100],
    [1, 0, 10],
    [1, 50, 401],
  ])
    assert.throws(() => check([span]));
});

test("OAuth failures expose only known error codes and never start content calls", async () => {
  for (const code of ["invalid_client", "invalid_scope", "sensitive example"]) {
    let requests = 0;
    const get = foundation(
      env,
      async () => {
        requests++;
        return Response.json(
          { error: code, error_description: "sensitive example" },
          { status: 401 },
        );
      },
      0,
    );
    await assert.rejects(get("chapters"), (error: unknown) => {
      assert.equal(
        (error as { code: string }).code,
        code === "sensitive example" ? "token_request_failed" : code,
      );
      assert.ok(!JSON.stringify(error).includes("sensitive example"));
      return true;
    });
    assert.equal(requests, 1);
  }
});

test("production uses the documented server token endpoint and granular chapter scope", async () => {
  const get = foundation(
    { ...env, QF_ENV: "production", QF_SCOPES: "content.quran.read" },
    async (url, init) => {
      const request = new Request(url, init);
      assert.equal(request.url, "https://oauth2.quran.foundation/oauth2/token");
      assert.equal(request.method, "POST");
      assert.equal(
        request.headers.get("authorization"),
        "Basic " + Buffer.from("example:example").toString("base64"),
      );
      assert.equal(
        request.headers.get("content-type"),
        "application/x-www-form-urlencoded",
      );
      assert.equal(request.headers.get("accept"), "application/json");
      assert.equal(
        await request.text(),
        "grant_type=client_credentials&scope=content.quran.read",
      );
      return Response.json({ error: "invalid_client" }, { status: 401 });
    },
    0,
  );
  await assert.rejects(get("chapters"), {
    status: 401,
    code: "invalid_client",
  });
});

test("listening reminder only returns the requested verse and matching edition", async () => {
  const get = async (path: string) =>
    path === "resources/translations"
      ? { translations: [{ id: 12, language_name: "english", name: "Demo" }] }
      : {
          verse: {
            verse_key: "7:204",
            text_uthmani: "Sample",
            translations: [{ resource_id: 12, text: "Test" }],
          },
        };
  assert.equal((await reader(get, "reminder/en")).translation, "Test");
  await assert.rejects(reader(get, "reminder/ru"), Problem);
  await assert.rejects(
    reader(
      async (path) =>
        path.startsWith("resources")
          ? get(path)
          : { verse: { verse_key: "7:203" } },
      "reminder/en",
    ),
    Problem,
  );
  await assert.rejects(reader(get, "reminder/en/other"), Problem);
});

test("Localized voice catalog limits language codes and forwards language", async () => {
  const recitations = [{ id: 1, reciter_name: "Demo" }];
  const get = async (path: string) => {
    assert.equal(path, "resources/recitations?language=ru");
    return { recitations };
  };
  assert.deepEqual(await reader(get, "recitations/ru"), { recitations });
  await assert.rejects(reader(get, "recitations/zzz"), { status: 404 });
  await assert.rejects(reader(get, "recitations/ru?x"), { status: 404 });
});
