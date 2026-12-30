import { setTimeout as sleep } from "node:timers/promises";
type Row = Record<string, any>;
export class Problem extends Error {
  status: number;
  retry: string | null;
  constructor(status = 502, retry: string | null = null) {
    super();
    this.status = status;
    this.retry = retry;
  }
}
export class OAuthProblem extends Problem {
  readonly code: string;
  constructor(status: number, retry: string | null, code: unknown) {
    super(status, retry);
    this.code =
      typeof code === "string" &&
      [
        "invalid_client",
        "invalid_scope",
        "unauthorized_client",
        "invalid_request",
        "unsupported_grant_type",
      ].includes(code)
        ? code
        : "token_request_failed";
  }
}
function requireValue(condition: unknown): asserts condition {
  if (!condition) throw new Problem();
}
export function foundation(
  env: NodeJS.ProcessEnv,
  send = fetch,
  spacing = 220,
  clock = Date.now,
) {
  const {
    QF_ENV: mode,
    QF_CLIENT_ID: id,
    QF_CLIENT_SECRET: secret,
    QF_SCOPES:
      scope = "content.quran.read content.translations.read content.tafsirs.read content.audio.read content.metadata.read content.sync.read",
  } = env;
  if (
    !id ||
    !secret ||
    !scope ||
    !["prelive", "production"].includes(mode ?? "")
  )
    throw Error("Missing server configuration");
  const live = mode === "production";
  const origin = live
    ? "https://apis.quran.foundation"
    : "https://apis-prelive.quran.foundation";
  const oauth = live
    ? "https://oauth2.quran.foundation/oauth2/token"
    : "https://prelive-oauth2.quran.foundation/oauth2/token";
  let blockedUntil = 0,
    next = 0,
    expires = 0,
    token = "",
    pending: Promise<string> | undefined;
  async function request(url: string, init: RequestInit) {
    const now = Date.now();
    const start = Math.max(now, next);
    if (start - now > 5000) throw new Problem(429, "5");
    next = start + spacing;
    await sleep(start - now);
    const remaining = blockedUntil - clock();
    if (remaining > 0)
      throw new Problem(429, String(Math.ceil(remaining / 1000)));
    const res = await send(url, {
      ...init,
      redirect: "error",
      signal: AbortSignal.timeout(45000),
    });
    if (!res.ok) {
      if (res.status === 429) {
        const retry = res.headers.get("retry-after") ?? "";
        const now = clock();
        const delay = /^\d{1,7}$/.test(retry)
          ? Number(retry) * 1000
          : Date.parse(retry) - now;
        blockedUntil = Math.max(blockedUntil, now + (delay > 0 ? delay : 5000));
        await res.body?.cancel();
        throw new Problem(429, String(Math.ceil((blockedUntil - now) / 1000)));
      }
      if (url === oauth) {
        const error = await res.json().catch(() => null);
        throw new OAuthProblem(
          res.status,
          res.headers.get("retry-after"),
          error?.error,
        );
      }
      await res.body?.cancel();
      throw new Problem(res.status, res.headers.get("retry-after"));
    }
    const body = (await res.json()) as Row;
    requireValue(body && !body.error && !body.warnings?.length);
    return body;
  }
  const issue = async () => {
    const body = await request(oauth, {
      method: "POST",
      headers: {
        Accept: "application/json",
        "Content-Type": "application/x-www-form-urlencoded",
        Authorization:
          "Basic " + Buffer.from(id + ":" + secret).toString("base64"),
      },
      body: new URLSearchParams({ grant_type: "client_credentials", scope }),
    });
    requireValue(
      typeof body.access_token === "string" &&
        body.access_token &&
        Number.isSafeInteger(body.expires_in) &&
        body.expires_in > 0,
    );
    expires =
      clock() + 1000 * (body.expires_in - Math.min(60, body.expires_in / 2));
    return (token = body.access_token);
  };
  return async (path: string): Promise<Row> => {
    for (let attempt = 0; ; attempt++) {
      const used =
        clock() < expires
          ? token
          : await (pending ??= issue().finally(() => {
              pending = undefined;
            }));
      try {
        return await request(origin + "/content/api/v4/" + path, {
          headers: { "x-auth-token": used, "x-client-id": id },
        });
      } catch (e) {
        if (!(e instanceof Problem) || e.status !== 401) throw e;
        if (token === used) expires = 0;
        if (attempt) throw e;
      }
    }
  };
}
type Get = ReturnType<typeof foundation>;
const mushaf = 4;
const kfgqpcHafs = 5;
async function sync(get: Get, group: string, id: number, checkpoint: string) {
  const params = new URLSearchParams({
    resources: group + ":" + id,
    ...(checkpoint ? { sync_token: checkpoint } : { bootstrap: "true" }),
  });
  let path = "resources/sync?" + params;
  const changes: Row[] = [];
  const seen = new Set<string>();
  let last = -1;
  while (true) {
    requireValue(!seen.has(path) && seen.size < 500);
    seen.add(path);
    const { sync: s } = await get(path);
    requireValue(Array.isArray(s.mutations) && typeof s.has_more === "boolean");
    for (const m of s.mutations) {
      requireValue(
        m.resource_group === group &&
          m.resource_id === id &&
          Number.isSafeInteger(m.sequence) &&
          m.sequence >= last,
      );
      last = m.sequence;
      switch (m.type) {
        case "RESOURCE_CREATE":
        case "RESOURCE_INVALIDATE": {
          const expected = "resources/snapshots/" + group + "/" + id;
          requireValue(m.snapshot_url === "/api/v4/" + expected);
          const snapshot = await get(expected);
          requireValue(
            snapshot.resource_group === group &&
              snapshot.resource_id === id &&
              snapshot.schema_version === 1 &&
              Array.isArray(snapshot.records) &&
              snapshot.records.length,
          );
          changes.push({ op: "replace", rows: snapshot.records });
          break;
        }
        case "RESOURCE_DELETE":
          changes.push({ op: "remove" });
          break;
        case "RESOURCE_UPDATE":
          break;
        case "ROW_CREATE":
        case "ROW_UPDATE":
        case "ROW_DELETE":
          requireValue(m.record_key && m.record_type);
          changes.push({
            op: m.type === "ROW_DELETE" ? "delete" : "put",
            kind: m.record_type,
            key: m.record_key,
            data: m.data,
          });
          break;
        default:
          throw new Problem();
      }
    }
    if (!s.has_more) {
      requireValue(typeof s.next_sync_token === "string" && s.next_sync_token);
      if (!checkpoint && !changes.some((c) => c.op === "replace"))
        throw new Problem(404);
      return { group, id, changes, checkpoint: s.next_sync_token };
    }
    requireValue(
      typeof s.next_page_url === "string" &&
        s.next_page_url.startsWith("/api/v4/resources/sync?"),
    );
    path = s.next_page_url.slice("/api/v4/".length);
  }
}
const recitationLanguages = new Set(
  "aa sq kab am ar ak as az bm bn ceb bs bg km ce zh hr cs prs dv nl en fi fr ff lg ka de gu ha he hi id it ja kn kk rw ko ckb ky ln lt mk mdh ms ml mrw mr mos ne nb om ps fa pl pt pa ro rn ru sr sd si so es sw sv fil tg ta tt te th tr ug uk ur uz vi yao yo".split(
    " ",
  ),
);

export async function reader(
  get: Get,
  path: string,
  checkpoint = "",
): Promise<Row> {
  const match =
    /^sync\/(quran_core|mushafs|translations|tafsirs|recitations)\/([1-9]\d{0,8})$/.exec(
      path,
    );
  if (match) {
    const [, group, num] = match;
    if (
      (group === "quran_core" && num !== "1") ||
      (group === "mushafs" && ![mushaf, kfgqpcHafs].includes(Number(num)))
    )
      throw new Problem(404);
    try {
      return await sync(get, group, +num, checkpoint);
    } catch (e) {
      if (checkpoint && e instanceof Problem && [400, 422].includes(e.status))
        return sync(get, group, +num, "");
      throw e;
    }
  }
  if (path === "reminder/en" || path === "reminder/ru") {
    const language = path === "reminder/ru" ? "russian" : "english";
    const { translations } = await get("resources/translations");
    requireValue(Array.isArray(translations));
    const edition = translations.find(
      (t) =>
        t?.language_name === language &&
        Number.isSafeInteger(t.id) &&
        t.id > 0 &&
        typeof t.name === "string" &&
        t.name.trim(),
    );
    if (!edition) throw new Problem(404);
    const key = "7:204";
    const { verse } = await get(
      "verses/by_key/" +
        key +
        "?fields=text_uthmani&translations=" +
        edition.id,
    );
    requireValue(
      verse?.verse_key === key &&
        typeof verse.text_uthmani === "string" &&
        verse.text_uthmani.trim() &&
        Array.isArray(verse.translations),
    );
    const matches = verse.translations.filter(
      (t: Row) => t?.resource_id === edition.id,
    );
    requireValue(
      matches.length === 1 &&
        typeof matches[0].text === "string" &&
        matches[0].text.trim() &&
        !matches[0].text.includes("<"),
    );
    return {
      key,
      language,
      arabic: verse.text_uthmani,
      translation: matches[0].text,
      edition: edition.name,
      id: edition.id,
    };
  }
  const localized = /^recitations\/([a-z]{2,3})$/.exec(path);
  if (localized && recitationLanguages.has(localized[1])) {
    const { recitations } = await get(
      "resources/recitations?language=" + localized[1],
    );
    requireValue(Array.isArray(recitations));
    return { recitations };
  }
  if (["translations", "tafsirs", "recitations"].includes(path)) {
    const result = await get("resources/" + path);
    return { [path]: result[path] };
  }
  if (path === "chapters")
    return { chapters: (await get("chapters?language=ru")).chapters };
  const page = /^pages\/([1-9]\d{0,2})$/.exec(path);
  if (!page || +page[1] > 604) throw new Problem(404);
  const number = +page[1],
    words: Row[] = [],
    juz = new Set<number>(),
    hizb = new Set<number>();
  let count = 0,
    total = 0;
  for (let n = 1; n <= 50; n++) {
    const { verses, pagination: p } = await get(
      "verses/by_page/" +
        number +
        "?mushaf=" +
        mushaf +
        "&words=true&word_fields=text_uthmani,page_number,line_number,position,char_type_name&fields=juz_number,hizb_number&per_page=50&page=" +
        n,
    );
    requireValue(
      p.current_page === n && Array.isArray(verses) && verses.length,
    );
    total = p.total_records;
    for (const v of verses) {
      count++;
      const before = words.length;
      for (const w of v.words) {
        if (w.page_number === number)
          words.push({
            verse_key: v.verse_key,
            position: w.position,
            line_number: w.line_number,
            text_uthmani: w.text_uthmani,
            char_type_name: w.char_type_name,
          });
      }
      requireValue(words.length > before);
      if (v.juz_number) juz.add(v.juz_number);
      if (v.hizb_number) hizb.add(v.hizb_number);
    }
    if (p.next_page === null) break;
    requireValue(p.next_page === n + 1);
  }
  requireValue(count === total && words.length);
  const from = words[0].verse_key,
    to = words.at(-1)!.verse_key;
  requireValue([from, to].every((k) => /^\d+:\d+$/.test(k)));
  const { pages } = await get(
    "pages/lookup?mushaf=" + mushaf + "&from=" + from + "&to=" + to,
  );
  requireValue(pages[number]?.from === from && pages[number]?.to === to);
  return {
    page: number,
    mushaf,
    words,
    total_words: words.length,
    juz: [...juz],
    hizb: [...hizb],
    lines: [],
  };
}
