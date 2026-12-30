import { createServer } from "node:http";
import { finished } from "node:stream/promises";
import { foundation, Problem, reader } from "./content.ts";
import { Limits } from "./limits.ts";

export function gatewayServer(env: NodeJS.ProcessEnv, get = foundation(env)) {
  const gateway = env.GATEWAY_KEY;
  if (!gateway || gateway.length < 32) throw Error("Private ingress required");
  const prefix = "/reader/" + env.QF_ENV + "/";
  const limits = new Limits();
  const server = createServer(
    { maxHeaderSize: 8192, headersTimeout: 10000, requestTimeout: 15000 },
    async (req, res) => {
      res.setHeader("Cache-Control", "no-store");
      if (req.method === "GET" && req.url === "/healthz") {
        res.writeHead(204).end();
        return;
      }
      res.setHeader("Content-Type", "application/json");
      let release;
      try {
        const address = req.headers["x-reader-ip"];
        if (
          req.headers["x-reader-gateway"] !== gateway ||
          typeof address !== "string" ||
          req.method !== "GET" ||
          !req.url?.startsWith(prefix)
        )
          throw new Problem(403);
        const path = req.url.slice(prefix.length);
        const sync = path.startsWith("sync/");
        release = limits.acquire(address, sync);
        const checkpoint = req.headers["x-sync-checkpoint"] ?? "";
        if (
          path.length > 80 ||
          !/^[a-z0-9_/]+$/.test(path) ||
          req.headers["transfer-encoding"] ||
          (req.headers["content-length"] ?? "0") !== "0" ||
          typeof checkpoint !== "string" ||
          (!sync && checkpoint) ||
          !/^[\x21-\x2b\x2d-\x7e]{0,4096}$/.test(checkpoint)
        )
          throw new Problem(400);
        const data = await reader(get, path, checkpoint);
        if (!res.destroyed) res.end(JSON.stringify({ data }));
      } catch (e) {
        const failure = e instanceof Problem ? e : new Problem();
        if (failure.retry && /^\d{1,7}$/.test(failure.retry))
          res.setHeader("Retry-After", failure.retry);
        else if (failure.status === 429) res.setHeader("Retry-After", "5");
        res.writeHead(failure.status).end("{}");
      } finally {
        if (release) {
          // Keep the slot until both upstream work and the socket write end.
          try {
            await finished(res, { cleanup: true });
          } catch {
            res.destroy();
          } finally {
            release();
          }
        }
      }
    },
  );
  server.setTimeout(100_000);
  return server;
}
