// Regras de uma sala, sem depender da Cloudflare (dá para testar no Node).
//
// A sala só entrega mensagens: quem criou (assento 1) roda a partida e manda o
// resultado; os outros falam só com ele. O servidor carimba quem mandou, então
// ninguém consegue se passar por outro jogador.
//
// Do jogo para a sala:   {"m": [...]}, uma lista para gastar menos do limite grátis. Cada item é
//                        {"d": {...}} ou, vindo do dono, {"to": assento, "d": {...}} (0 = todos)
// Da sala para o jogo:   {"from": assento, "d": {...}}  e avisos {"sys": "..."}

export const HOST = 1;
export const MAX_SEATS = 8; // o torneio; a partida comum aceita 4, e quem recusa é o dono da sala
export const MAX_MESSAGE = 32 * 1024;
export const MAX_BATCH = 24;
export const MAX_PER_SECOND = 40;
export const GRACE_MS = 90_000; // tempo para voltar depois de a internet cair
export const ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"; // sem 0/O e 1/I
export const CODE_LENGTH = 5;

export function makeCode(random = (n) => crypto.getRandomValues(new Uint8Array(n))) {
  // 32 letras: cada byte vira uma letra sem favorecer nenhuma
  return Array.from(random(CODE_LENGTH), (b) => ALPHABET[b % ALPHABET.length]).join("");
}

// Limite grátis da Cloudflare: 100 mil pedidos por dia, e cada 20 mensagens recebidas contam
// como um. Perto do fim só param as salas novas, para as partidas em andamento terminarem.
export const DAILY_BUDGET = 85_000;
export const MESSAGES_PER_REQUEST = 20;
const DAY_MS = 86_400_000;

/** Quando o limite zera: a próxima 00:00 UTC (21h em Brasília), em segundos. */
export function nextReset(now = Date.now()) {
  return ((Math.floor(now / DAY_MS) + 1) * DAY_MS) / 1000;
}

/** O erro é do limite do plano grátis? (o texto exato não é documentado) */
export function isLimitError(error) {
  return /free (tier|plan)|daily|exceed|limit/i.test(String(error?.message ?? error));
}

/** Pedidos gastos por uma conexão: entrar, avisar o gasto e as mensagens. */
export function connectionCost(messages) {
  return 4 + Math.ceil(messages / MESSAGES_PER_REQUEST);
}

/** Soma do gasto de hoje. `store`: {get, put}. */
export class Meter {
  constructor(store, now = Date.now, budget = DAILY_BUDGET) {
    this.budget = budget;
    this.store = store;
    this.now = now;
  }

  async used() {
    const saved = await this.store.get("usage");
    return saved?.day === Math.floor(this.now() / DAY_MS) ? saved.used : 0;
  }

  async add(cost) {
    const used = (await this.used()) + cost;
    await this.store.put("usage", { day: Math.floor(this.now() / DAY_MS), used });
  }

  async allowed() {
    return (await this.used()) < this.budget;
  }
}

export function validCode(code) {
  return typeof code === "string" && code.length === CODE_LENGTH && [...code].every((c) => ALPHABET.includes(c));
}

export function validToken(token) {
  return typeof token === "string" && /^[A-Za-z0-9]{16,64}$/.test(token);
}

/**
 * `store`: {get, put, clear, setAlarm} assíncronos.
 * `sockets()`: conexões abertas; cada uma tem send, close, seat() e setSeat(n).
 */
export class RoomCore {
  constructor(store, sockets, now = Date.now) {
    this.store = store;
    this.sockets = sockets;
    this.now = now;
    this.rate = new Map();
  }

  /** Guarda o código para quem está criando. false = já tem sala com ele. */
  async reserve(token) {
    if ((await this.store.get("seats")) !== undefined) return false;
    await this.store.put("seats", [{ id: HOST, token, lostAt: this.now() }]);
    await this.store.setAlarm(this.now() + GRACE_MS);
    return true;
  }

  /** Senta a conexão nova. Quem volta com a mesma senha recupera o assento. */
  async connect(ws, code, token) {
    const seats = await this.store.get("seats");
    if (seats === undefined) return this.refuse(ws, 4404, "room_not_found");
    let seat = seats.find((s) => s.token === token);
    if (seat === undefined) {
      seat = this.newSeat(seats, token);
      if (seat === null) return this.refuse(ws, 4403, "room_full");
    }
    for (const old of this.sockets()) {
      if (old.seat() === seat.id) {
        old.setSeat(0); // a queda dela não conta mais
        old.close(4409, "replaced");
      }
    }
    seat.lostAt = 0;
    ws.setSeat(seat.id);
    await this.store.put("seats", seats);
    const peers = this.online().filter((id) => id !== seat.id);
    this.send(ws, { sys: "welcome", id: seat.id, code, peers });
    this.broadcast({ sys: "peer", id: seat.id, on: true }, seat.id);
  }

  newSeat(seats, token) {
    for (let id = HOST + 1; id <= MAX_SEATS; id++) {
      const taken = seats.find((s) => s.id === id);
      if (taken === undefined) {
        const seat = { id, token, lostAt: 0 };
        seats.push(seat);
        return seat;
      }
      if (taken.lostAt > 0 && this.now() - taken.lostAt > GRACE_MS) {
        taken.token = token;
        return taken;
      }
    }
    return null;
  }

  message(ws, raw) {
    const seat = ws.seat();
    if (!seat) return;
    if (typeof raw !== "string" || raw.length > MAX_MESSAGE) return ws.close(4400, "bad_message");
    if (this.tooFast(seat)) return ws.close(4429, "too_fast");
    let msg;
    try {
      msg = JSON.parse(raw);
    } catch {
      return ws.close(4400, "bad_message");
    }
    if (!Array.isArray(msg?.m) || msg.m.length > MAX_BATCH) return ws.close(4400, "bad_message");
    for (const item of msg.m) this.deliver(seat, item);
  }

  deliver(seat, msg) {
    if (msg === null || typeof msg !== "object" || msg.d === null || typeof msg.d !== "object") return;
    const out = { from: seat, d: msg.d };
    if (seat !== HOST) return this.sendTo(HOST, out);
    if (Number.isInteger(msg.to) && msg.to > 0) return this.sendTo(msg.to, out);
    this.broadcast(out, HOST);
  }

  /** `left` = saiu porque quis (fechou com 1000); senão a internet caiu e o assento espera. */
  async disconnect(ws, left) {
    const id = ws.seat();
    if (!id) return;
    ws.setSeat(0);
    this.rate.delete(id);
    const seats = await this.store.get("seats");
    if (seats === undefined) return;
    if (left && id === HOST) return this.closeRoom("host_left");
    const seat = seats.find((s) => s.id === id);
    if (left) seats.splice(seats.indexOf(seat), 1);
    else if (seat) seat.lostAt = this.now();
    await this.store.put("seats", seats);
    this.broadcast({ sys: "peer", id, on: false, left }, id);
    if (id === HOST) await this.store.setAlarm(this.now() + GRACE_MS);
  }

  /** O dono sumiu e não voltou: acaba a sala. */
  async alarm() {
    const seats = await this.store.get("seats");
    if (seats === undefined) return;
    const host = seats.find((s) => s.id === HOST);
    if (host.lostAt === 0) return;
    const left = host.lostAt + GRACE_MS - this.now();
    if (left > 0) return this.store.setAlarm(this.now() + left);
    await this.closeRoom("host_left");
  }

  async closeRoom(reason) {
    await this.store.clear();
    for (const ws of this.sockets()) {
      if (!ws.seat()) continue;
      ws.setSeat(0);
      this.send(ws, { sys: "closed", reason });
      ws.close(4410, reason);
    }
  }

  refuse(ws, code, reason) {
    this.send(ws, { sys: "closed", reason });
    ws.close(code, reason);
  }

  online() {
    return this.sockets().map((s) => s.seat()).filter((id) => id > 0);
  }

  tooFast(seat) {
    const second = Math.floor(this.now() / 1000);
    const r = this.rate.get(seat);
    if (r === undefined || r.second !== second) {
      this.rate.set(seat, { second, count: 1 });
      return false;
    }
    return ++r.count > MAX_PER_SECOND;
  }

  sendTo(id, msg) {
    for (const ws of this.sockets()) if (ws.seat() === id) this.send(ws, msg);
  }

  broadcast(msg, except) {
    for (const ws of this.sockets()) if (ws.seat() && ws.seat() !== except) this.send(ws, msg);
  }

  send(ws, msg) {
    try {
      ws.send(JSON.stringify(msg));
    } catch {
      // conexão morrendo: o aviso de queda chega em seguida
    }
  }
}
