import { foundation, OAuthProblem, Problem, reader } from "./content.ts";
import { timings } from "./timing.ts";

function check(ok: unknown): asserts ok {
  if (!ok) throw Error("schema");
}
let stage = "configuration";
async function verify() {
  const env = process.env;
  const missing = ["QF_CLIENT_ID", "QF_CLIENT_SECRET"].filter(
    (key) => !env[key]?.trim(),
  );
  if (missing.length) {
    console.error("Missing server/.env fields:", missing.join(", "));
    process.exitCode = 1;
    return;
  }
  check(env.QF_ENV === "production");
  const get = foundation(env);
  stage = "chapters";
  const { chapters } = await reader(get, "chapters");
  check(
    chapters.length === 114 &&
      chapters.every(
        (c: any, i: number) =>
          c.id === i + 1 && c.name_arabic && c.verses_count > 0,
      ),
  );
  console.info("chapters", chapters.length);
  const failures: string[] = [];
  async function probe(name: string, run: () => Promise<void>) {
    stage = name;
    try {
      await run();
    } catch (e) {
      failures.push(name);
      report(e);
    }
  }
  for (const n of [1, 2, 440, 604])
    await probe("page " + n, async () => {
      const page = await reader(get, "pages/" + n);
      check(
        page.words.every(
          (w: any) =>
            w.text_uthmani &&
            w.position > 0 &&
            w.line_number > 0 &&
            w.line_number <= 15,
        ),
      );
      console.info(
        stage,
        "words",
        page.words.length,
        "juz",
        page.juz.length,
        "hizb",
        page.hizb.length,
      );
    });
  for (const group of ["translations", "tafsirs", "recitations"])
    await probe(group, async () => {
      const list = (await reader(get, group))[group];
      check(
        Array.isArray(list) &&
          list.length &&
          list.every((r) => Number.isSafeInteger(r.id)),
      );
      console.info(group, "resources", list.length);
      if (group === "recitations") {
        check(list.some((r) => r.reciter_name));
        return;
      }
      const edition =
        list.find((r) => r.language_name?.toLowerCase() === "russian") ??
        list[0];
      const data = await get("verses/by_key/1:1?" + group + "=" + edition.id);
      check(
        data.verse?.verse_key === "1:1" &&
          data.verse[group]?.some(
            (r: any) =>
              r.resource_id === edition.id &&
              typeof r.text === "string" &&
              r.text.trim(),
          ),
      );
      console.info(
        group,
        "content verified",
        ...["russian", "tajik", "persian"].map(
          (lang) =>
            lang +
            "=" +
            list.filter((r) => r.language_name?.toLowerCase() === lang).length,
        ),
      );
    });
  await probe("chapter reciters", async () => {
    const { reciters } = await get("resources/chapter_reciters");
    check(Array.isArray(reciters) && reciters.length);
    console.info("chapter reciters", reciters.length);
    stage = "chapter timing";
    for (const r of reciters.slice(0, 5)) {
      check(Number.isSafeInteger(r.id) && r.id > 0);
      try {
        const { audio_file } = await get(
          "chapter_recitations/" + r.id + "/1?segments=true",
        );
        const result = timings(audio_file, 1, chapters[0].verses_count);
        console.info(
          "reciter ID",
          r.id,
          "verse intervals",
          result.verses,
          "word intervals",
          result.words,
        );
        if (result.words > 0) return;
      } catch (e) {
        if (e instanceof Problem && e.status !== 404) throw e;
        report(e);
      }
    }
    throw Error("timings unavailable");
  });
  await probe("Content Sync", async () => {
    const { sync } = await get(
      "resources/sync?bootstrap=true&resources=quran_core%3A1%3Bmushafs%3A4",
    );
    check(
      Array.isArray(sync?.mutations) &&
        ["quran_core", "mushafs"].every((group) =>
          sync.mutations.some(
            (m: any) => m.resource_group === group && m.snapshot_url,
          ),
        ),
    );
    console.info("bootstrap resources", sync.mutations.length);
  });
  if (failures.length) process.exitCode = 1;
}
function report(e: unknown) {
  if (e instanceof OAuthProblem) {
    console.error("OAuth", "HTTP", e.status, e.code);
    return;
  }
  console.error(
    stage,
    e instanceof Problem ? "HTTP " + e.status : "check failed",
  );
}
verify().catch((e) => {
  report(e);
  process.exitCode = 1;
});
