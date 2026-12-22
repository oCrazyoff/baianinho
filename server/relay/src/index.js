// Servidor de salas na Cloudflare: um Durable Object por sala, dormindo quando ninguém fala.
//   wss://.../create?token=...          cria uma sala e devolve o código em {"sys":"welcome"}
//   wss://.../join?code=...&token=...   entra (ou volta) na sala
import { DurableObject } from "cloudflare:workers";
import { RoomCore, makeCode, validCode, validToken } from "./room_core.js";

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (request.headers.get("Upgrade") !== "websocket") {
      return new Response("Salas do Baianinho: no ar.", { headers: { "content-type": "text/plain; charset=utf-8" } });
    }
    const token = url.searchParams.get("token");
    if (!validToken(token)) return new Response("token", { status: 400 });

    if (url.pathname === "/create") {
      for (let attempt = 0; attempt < 5; attempt++) {
        const code = makeCode();
        const room = env.ROOMS.get(env.ROOMS.idFromName(code));
        if (await room.reserve(token)) return room.fetch(forward(request, code));
      }
      return new Response("sem código livre", { status: 503 });
    }
    if (url.pathname === "/join") {
      const code = (url.searchParams.get("code") ?? "").toUpperCase();
      if (!validCode(code)) return new Response("code", { status: 400 });
      return env.ROOMS.get(env.ROOMS.idFromName(code)).fetch(forward(request, code));
    }
    return new Response("não existe", { status: 404 });
  },
};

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
    setSeat: (seat) => ws.serializeAttachment({ seat }),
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
    return this.core.message(wrap(ws), message);
  }

  async webSocketClose(ws, code) {
    const peer = wrap(ws);
    peer.close(1000, "bye"); // completa a despedida
    await this.core.disconnect(peer, code === 1000);
  }

  async webSocketError(ws) {
    await this.core.disconnect(wrap(ws), false);
  }

  alarm() {
    return this.core.alarm();
  }
}
