// These are chapter timestamps, not the half-open ranges of ayah audio.
export function timings(
  file: Record<string, unknown>,
  chapter: number,
  count: number,
) {
  const rows = file.timestamps;
  if (
    file.chapter_id !== chapter ||
    !Number.isSafeInteger(file.id) ||
    typeof file.audio_url !== "string"
  )
    throw Error("file");
  const cdn = new URL(
    file.audio_url.startsWith("//")
      ? "https:" + file.audio_url
      : file.audio_url,
  );
  if (
    cdn.protocol !== "https:" ||
    cdn.username ||
    cdn.password ||
    cdn.port ||
    !["download.quranicaudio.com", "mirrors.quranicaudio.com"].includes(
      cdn.hostname,
    )
  )
    throw Error("cdn");
  if (!Array.isArray(rows) || !rows.length) return { verses: 0, words: 0 };
  if (rows.length !== count) throw Error("incomplete");
  let words = 0,
    previous = 0;
  for (const [i, row] of rows.entries()) {
    const { timestamp_from: start, timestamp_to: end, segments } = row;
    if (
      row.verse_key !== chapter + ":" + (i + 1) ||
      ![start, end].every(Number.isSafeInteger) ||
      start < previous ||
      end <= start
    )
      throw Error("verse");
    previous = end;
    if (segments == null) continue;
    if (!Array.isArray(segments)) throw Error("segments");
    let cursor = start;
    for (const [index, segment] of segments.entries()) {
      if (
        !Array.isArray(segment) ||
        segment.length !== 3 ||
        !segment.every(Number.isSafeInteger)
      )
        throw Error("shape");
      const [word, from, to] = segment;
      if (word !== index + 1 || from < cursor || to <= from || to > end)
        throw Error("range");
      cursor = to;
      words++;
    }
  }
  return { verses: rows.length, words };
}
