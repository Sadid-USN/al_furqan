import { isIP } from "node:net";
import { Problem } from "./content.ts";

// Only the direct TLS terminator supplies this address. Group IPv6 privacy
// addresses by /64 so rotating the device suffix does not reset the budget.
export function clientNetwork(address: string) {
  const family = isIP(address);
  if (family === 4) return address;
  if (family !== 6 || address.includes("%")) throw new Problem(403);
  const canonical = new URL("http://[" + address + "]").hostname.slice(1, -1);
  if (canonical.startsWith("::ffff:")) {
    return canonical
      .slice(7)
      .split(":")
      .flatMap((hex) => {
        const word = parseInt(hex, 16);
        return [word >> 8, word & 255];
      })
      .join(".");
  }
  const [left, right] = canonical.split("::");
  const parts = left ? left.split(":") : [];
  if (right !== undefined) {
    const tail = right ? right.split(":") : [];
    parts.push(...Array(8 - parts.length - tail.length).fill("0"), ...tail);
  }
  return parts.slice(0, 4).join(":");
}

// Each accepted request reserves one interval. Allow a bounded burst after idle.
class Budget {
  private next = 0;
  take(now: number, interval: number, burst: number) {
    const wait = this.next - now - (burst - 1) * interval;
    if (wait > 0) throw new Problem(429, String(Math.ceil(wait / 1000)));
    this.next = Math.max(this.next, now) + interval;
  }
}

class Client {
  requests = new Budget();
  sync = new Budget();
  active = 0;
  last = 0;
}

export class Limits {
  private clients = new Map<string, Client>();
  private requests = new Budget();
  private sync = new Budget();
  private active = 0;
  private syncing = 0;
  private sweep = 0;

  acquire(address: string, heavy: boolean, now = performance.now()) {
    const network = clientNetwork(address);
    if (now >= this.sweep) {
      this.sweep = now + 30_000;
      for (const [key, c] of this.clients)
        if (!c.active && now - c.last >= 120_000) this.clients.delete(key);
    }
    let client = this.clients.get(network);
    if (!client) {
      if (this.clients.size >= 10000) throw new Problem(429, "30");
      client = new Client();
      this.clients.set(network, client);
    }
    client.last = now;
    client.requests.take(now, 1000, 20);
    if (heavy) client.sync.take(now, 5000, 6);
    if (client.active >= 3 || this.active >= 6 || (heavy && this.syncing >= 3))
      throw new Problem(429, "2");
    this.requests.take(now, 300, 30);
    if (heavy) this.sync.take(now, 1500, 10);
    client.active++;
    this.active++;
    if (heavy) this.syncing++;
    return () => {
      client.active--;
      this.active--;
      if (heavy) this.syncing--;
    };
  }
}
