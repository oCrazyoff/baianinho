import test from "node:test";
import assert from "node:assert/strict";
import { DAILY_BUDGET, Meter, RoomCore, GRACE_MS, MAX_PER_SECOND, connectionCost, isLimitError, makeCode, nextReset, validCode, validToken } from "../src/room_core.js";

const T = (n) => String(n).repeat(20);

function setup() {
  const data = new Map();
  const room = { list: [], time: 1_000_000, alarmAt: null };
  const store = {
    get: async (k) => structuredClone(data.get(k)),
    put: async (k, v) => void data.set(k, structuredClone(v)),
    clear: async () => data.clear(),
    setAlarm: async (t) => void (room.alarmAt = t),
  };
  room.core = new RoomCore(store, () => room.list, () => room.time);
  room.join = async (token) => {
    let seat = 0;
    const ws = {
      got: [], closed: null,
      send: (t) => ws.got.push(JSON.parse(t)),
      close: (code, reason) => { ws.closed = [code, reason]; room.list = room.list.filter((x) => x !== ws); },
      seat: () => seat,
      setSeat: (n) => { seat = n; },
    };
    room.list.push(ws);
    await room.core.connect(ws, "ABCDE", token);
    return ws;
  };
  room.drop = async (ws, left) => {
    room.list = room.list.filter((x) => x !== ws);
    await room.core.disconnect(ws, left);
  };
  room.say = (ws, ...m) => room.core.message(ws, JSON.stringify({ m }));
  return room;
}

async function pair() {
  const r = setup();
  assert.equal(await r.core.reserve(T(1)), true);
  const host = await r.join(T(1));
  const guest = await r.join(T(2));
  return { r, host, guest };
}

test("código e senha", () => {
  assert.ok(validCode(makeCode()));
  assert.ok(!validCode("ABC0E") && !validCode("ABCD") && !validCode(null));
  assert.ok(validToken(T(1)) && !validToken("curta") && !validToken(null));
});

test("cria, entra e não repete o código", async () => {
  const { r, host, guest } = await pair();
  assert.equal(await r.core.reserve(T(9)), false);
  assert.deepEqual(host.got, [{ sys: "welcome", id: 1, code: "ABCDE", peers: [] }, { sys: "peer", id: 2, on: true }]);
  assert.deepEqual(guest.got, [{ sys: "welcome", id: 2, code: "ABCDE", peers: [1] }]);
});

test("convidado fala só com o dono e não falsifica o remetente", async () => {
  const { r, host, guest } = await pair();
  const third = await r.join(T(3));
  r.say(guest, { to: 3, from: 1, d: { type: "shot" } });
  assert.deepEqual(host.got.at(-1), { from: 2, d: { type: "shot" } });
  assert.equal(third.got.length, 1);
});

test("dono fala com um ou com todos", async () => {
  const { r, host, guest } = await pair();
  const third = await r.join(T(3));
  r.say(host, { to: 3, d: { a: 1 } });
  r.say(host, { to: 0, d: { a: 2 } });
  assert.deepEqual(guest.got.at(-1), { from: 1, d: { a: 2 } });
  assert.deepEqual(third.got.slice(-2).map((m) => m.d.a), [1, 2]);
});

test("várias mensagens num envio só", async () => {
  const { r, host, guest } = await pair();
  const third = await r.join(T(3));
  r.say(host, { to: 2, d: { a: 1 } }, { to: 3, d: { a: 2 } }, null, { to: 0, d: { a: 3 } });
  assert.deepEqual(guest.got.slice(-2).map((m) => m.d.a), [1, 3]);
  assert.deepEqual(third.got.slice(-2).map((m) => m.d.a), [2, 3]);
  r.core.message(guest, JSON.stringify({ d: {} }));
  assert.equal(guest.closed[0], 4400);
});

test("conta do dia: para antes do limite e zera às 00:00 UTC", async () => {
  const data = new Map();
  let now = Date.parse("2026-12-22T23:50:00Z");
  const m = new Meter({ get: async (k) => data.get(k), put: async (k, v) => void data.set(k, v) }, () => now);
  assert.equal(nextReset(now), Date.parse("2026-12-23T00:00:00Z") / 1000);
  assert.equal(connectionCost(41), 7);
  await m.add(DAILY_BUDGET - 1);
  assert.equal(await m.allowed(), true);
  await m.add(1);
  assert.equal(await m.allowed(), false);
  now += 11 * 60_000;
  assert.equal(await m.allowed(), true);
  assert.ok(isLimitError(new Error("Exceeded allowed requests in Durable Objects free tier.")));
  assert.ok(!isLimitError(new Error("socket hang up")));
});

test("sala que não existe e sala cheia", async () => {
  assert.deepEqual((await setup().join(T(1))).closed, [4404, "room_not_found"]);
  const { r } = await pair();
  for (let i = 3; i <= 8; i++) await r.join(T(i));
  assert.deepEqual((await r.join(T(9))).closed, [4403, "room_full"]);
});

test("caiu e voltou: mesmo assento", async () => {
  const { r, host, guest } = await pair();
  await r.drop(guest, false);
  assert.deepEqual(host.got.at(-1), { sys: "peer", id: 2, on: false, left: false });
  const back = await r.join(T(2));
  assert.equal(back.got[0].id, 2);
});

test("conexão nova derruba a velha sem avisar queda", async () => {
  const { r, host, guest } = await pair();
  const back = await r.join(T(2));
  assert.deepEqual(guest.closed, [4409, "replaced"]);
  await r.core.disconnect(guest, false);
  assert.deepEqual(host.got.at(-1), { sys: "peer", id: 2, on: true });
  assert.equal(back.seat(), 2);
});

test("assento abandonado fica livre depois do prazo", async () => {
  const { r, guest } = await pair();
  for (let i = 3; i <= 8; i++) await r.join(T(i));
  await r.drop(guest, false);
  assert.equal((await r.join(T(9))).closed[1], "room_full");
  r.time += GRACE_MS + 1;
  assert.equal((await r.join(T(10))).seat(), 2);
});

test("dono sai: sala fecha na hora", async () => {
  const { r, host, guest } = await pair();
  await r.drop(host, true);
  assert.deepEqual(guest.got.at(-1), { sys: "closed", reason: "host_left" });
  assert.equal((await r.join(T(7))).closed[1], "room_not_found");
});

test("dono cai: a sala espera, e fecha se ele não voltar", async () => {
  const { r, host, guest } = await pair();
  await r.drop(host, false);
  r.time += GRACE_MS / 2;
  await r.core.alarm();
  assert.equal(guest.closed, null);
  const back = await r.join(T(1));
  r.time += GRACE_MS;
  await r.core.alarm();
  assert.equal(guest.closed, null);
  await r.drop(back, false);
  r.time += GRACE_MS + 1;
  await r.core.alarm();
  assert.equal(guest.closed[1], "host_left");
});

test("mensagens ruins ou demais fecham a conexão", async () => {
  const a = await pair();
  a.r.core.message(a.guest, "{");
  assert.equal(a.guest.closed[0], 4400);
  const b = await pair();
  for (let i = 0; i <= MAX_PER_SECOND; i++) b.r.say(b.guest, { d: {} });
  assert.equal(b.guest.closed[0], 4429);
});
