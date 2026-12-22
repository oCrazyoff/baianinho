// Servidor de salas na Cloudflare: um Durable Object por sala, dormindo quando ninguém fala.
//   wss://.../create?token=...          cria uma sala e devolve o código em {"sys":"welcome"}
//   wss://.../join?code=...&token=...   entra (ou volta) na sala
import { DurableObject } from "cloudflare:workers";
import { DAILY_BUDGET, Meter, RoomCore, connectionCost, isLimitError, makeCode, nextReset, validCode, validToken } from "./room_core.js";

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (request.headers.get("Upgrade") !== "websocket") {
      return new Response("Salas do Baianinho: no ar.", { headers: { "content-type": "text/plain; charset=utf-8" } });
    }
    const token = url.searchParams.get("token");
    if (!validToken(token)) return new Response("token", { status: 400 });

    if (url.pathname !== "/create" && url.pathname !== "/join") return new Response("não existe", { status: 404 });
    try {
      return await open(url, request, env, token);
    } catch (error) {
      console.error(error);
      return isLimitError(error) ? refuse("daily_limit", { back_at: nextReset() }) : refuse("server_error");
    }
  },
};

async function open(url, request, env, token) {
  if (url.pathname === "/create") {
    if (!(await meter(env).allowed())) return refuse("daily_limit", { back_at: nextReset() });
    for (let attempt = 0; attempt < 5; attempt++) {
      const code = makeCode();
      const room = env.ROOMS.get(env.ROOMS.idFromName(code));
      if (await room.reserve(token)) return room.fetch(forward(request, code));
    }
    return new Response("sem código livre", { status: 503 });
  }
  const code = (url.searchParams.get("code") ?? "").toUpperCase();
  if (!validCode(code)) return new Response("code", { status: 400 });
  return env.ROOMS.get(env.ROOMS.idFromName(code)).fetch(forward(request, code));
}

function meter(env) {
  return env.METER.get(env.METER.idFromName("hoje"));
}

/** Aceita a conexão só para explicar: o navegador não mostra ao jogo o erro de um pedido recusado. */
function refuse(reason, extra = {}) {
  const { 0: client, 1: server } = new WebSocketPair();
  server.accept();
  server.send(JSON.stringify({ sys: "closed", reason, ...extra }));
  // O motivo vai também na despedida: a mensagem se perde se as duas chegarem juntas
  server.close(4430, extra.back_at ? `${reason} ${extra.back_at}` : reason);
  return new Response(null, { status: 101, webSocket: client });
}

function forward(request, code) {
  const url = new URL(request.url);
  url.searchParams.set("code", code);
  return new Request(url, request);
}

/** Dá à conexão da Cloudflare o formato que o RoomCore espera. O assento sobrevive ao sono. */
function wrap(ws) {
  return {
    raw: ws,
    send: (text) => ws.send(text),
    close: (code, reason) => {
      try {
        ws.close(code, reason);
      } catch {
        // já fechada
      }
    },
    seat: () => ws.deserializeAttachment()?.seat ?? 0,
    setSeat: (seat) => ws.serializeAttachment({ ...ws.deserializeAttachment(), seat }),
  };
}

export class Room extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env);
    const store = {
      get: (k) => ctx.storage.get(k),
      put: (k, v) => ctx.storage.put(k, v),
      clear: async () => {
        await ctx.storage.deleteAlarm();
        await ctx.storage.deleteAll();
      },
      setAlarm: (t) => ctx.storage.setAlarm(t),
    };
    this.core = new RoomCore(store, () => ctx.getWebSockets().map(wrap));
    // Responde o "ping" sem acordar a sala
    ctx.setWebSocketAutoResponse(new WebSocketRequestResponsePair("ping", "pong"));
  }

  reserve(token) {
    return this.core.reserve(token);
  }

  async fetch(request) {
    const params = new URL(request.url).searchParams;
    const { 0: client, 1: server } = new WebSocketPair();
    this.ctx.acceptWebSocket(server);
    await this.core.connect(wrap(server), params.get("code"), params.get("token"));
    return new Response(null, { status: 101, webSocket: client });
  }

  webSocketMessage(ws, message) {
    // A conta fica na própria conexão: não gasta gravação e sobrevive ao sono
    const saved = ws.deserializeAttachment();
    ws.serializeAttachment({ ...saved, messages: (saved?.messages ?? 0) + 1 });
    return this.core.message(wrap(ws), message);
  }

  async webSocketClose(ws, code) {
    const peer = wrap(ws);
    peer.close(1000, "bye"); // completa a despedida
    await this.core.disconnect(peer, code === 1000);
    await this.report(ws);
  }

  async webSocketError(ws) {
    await this.core.disconnect(wrap(ws), false);
    await this.report(ws);
  }

  /** Soma o gasto desta conexão na conta do dia. */
  async report(ws) {
    const saved = ws.deserializeAttachment();
    if (saved?.reported) return;
    ws.serializeAttachment({ ...saved, reported: true });
    await meter(this.env).add(connectionCost(saved?.messages ?? 0));
  }

  alarm() {
    return this.core.alarm();
  }
}

/** Quanto do limite de hoje já foi. Um só para o servidor inteiro. */
export class UsageMeter extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env);
    const store = { get: (k) => ctx.storage.get(k), put: (k, v) => ctx.storage.put(k, v) };
    // `--var DAILY_BUDGET:0` no wrangler dev mostra como fica quando o limite bate
    this.core = new Meter(store, Date.now, Number(env.DAILY_BUDGET ?? DAILY_BUDGET));
  }

  add(cost) {
    return this.core.add(cost);
  }

  allowed() {
    return this.core.allowed();
  }
}
