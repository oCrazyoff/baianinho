// Teste de ponta a ponta contra o servidor de verdade: node test/live.mjs ws://127.0.0.1:8799
const base = process.argv[2] ?? "ws://127.0.0.1:8799";
const token = () => crypto.randomUUID().replaceAll("-", "");
const open = (path) => new Promise((ok, fail) => {
  const ws = new WebSocket(base + path);
  const queue = [], waiting = [];
  ws.next = () => queue.length ? Promise.resolve(queue.shift()) : new Promise((r) => waiting.push(r));
  ws.onmessage = (e) => { const m = e.data === "pong" ? "pong" : JSON.parse(e.data); waiting.length ? waiting.shift()(m) : queue.push(m); };
  ws.onopen = () => ok(ws);
  ws.onerror = () => fail(new Error("não conectou"));
});
const expect = (got, want) => { if (JSON.stringify(got) !== JSON.stringify(want)) { console.error("esperava", want, "veio", got); process.exit(1); } };
setTimeout(() => { console.error("demorou demais"); process.exit(1); }, 15000);

const host = await open(`/create?token=${token()}`);
const { code } = await host.next();
const gt = token();
let guest = await open(`/join?code=${code.toLowerCase()}&token=${gt}`);
expect(await guest.next(), { sys: "welcome", id: 2, code, peers: [1] });
expect(await host.next(), { sys: "peer", id: 2, on: true });
guest.send("ping");
expect(await guest.next(), "pong");
guest.send(JSON.stringify({ m: [{ d: { type: "shot" } }] }));
expect(await host.next(), { from: 2, d: { type: "shot" } });
host.send(JSON.stringify({ m: [{ to: 0, d: { type: "x" } }] }));
expect(await guest.next(), { from: 1, d: { type: "x" } });
guest.close(3001);
expect(await host.next(), { sys: "peer", id: 2, on: false, left: false });
guest = await open(`/join?code=${code}&token=${gt}`);
expect((await guest.next()).id, 2);
await host.next();
host.close(1000);
expect(await guest.next(), { sys: "closed", reason: "host_left" });
const lost = await open(`/join?code=${code}&token=${token()}`);
expect(await lost.next(), { sys: "closed", reason: "room_not_found" });
console.log("servidor ok");
process.exit(0);
