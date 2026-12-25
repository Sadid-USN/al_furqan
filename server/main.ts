import { createServer } from "node:http";
import { foundation, Problem, reader } from "./content.ts";
const get = foundation(process.env);
const gateway = process.env.GATEWAY_KEY;
if (!gateway || gateway.length < 32) throw Error("Private ingress required");
let active = 0;
createServer(async (req, res) => {
  res.setHeader("Cache-Control", "no-store");
  if (req.method === "GET" && req.url === "/healthz")
    return res.writeHead(204).end();
  res.setHeader("Content-Type", "application/json");
  if (
    req.headers["x-reader-gateway"] !== gateway ||
    req.method !== "GET" ||
    !req.url?.startsWith("/reader/" + process.env.QF_ENV + "/")
  )
    return res.writeHead(403).end("{}");
  if (active >= 6) return res.writeHead(429, { "Retry-After": "5" }).end("{}");
  active++;
  try {
    const path = req.url.split("/").slice(3).join("/");
    const data = await reader(
      get,
      path,
      String(req.headers["x-sync-checkpoint"] ?? ""),
    );
    res.end(JSON.stringify({ data }));
  } catch (e) {
    const failure = e instanceof Problem ? e : new Problem();
    if (failure.retry) res.setHeader("Retry-After", failure.retry);
    res.writeHead(failure.status).end("{}");
  } finally {
    active--;
  }
}).listen(8080, "0.0.0.0");
