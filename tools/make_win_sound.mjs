// Gera o som de vitória (assets/audio/sfx/win.ogg): uma fanfarra curta de metais com sininhos
// e uma salva de palmas por trás. Sem amostras de ninguém.
//   node tools/make_win_sound.mjs   (precisa do ffmpeg)
import { execFileSync } from "node:child_process";
import { rmSync, writeFileSync } from "node:fs";

const RATE = 44100;
const LENGTH = 3.6;
const n = Math.round(RATE * LENGTH);
const dry = new Float64Array(n);
const claps = new Float64Array(n);
let seed = 7;
const rand = () => ((seed = (seed * 1103515245 + 12345) % 2147483648) / 2147483648);
const freq = (midi) => 440 * 2 ** ((midi - 69) / 12);

/** Metal: harmônicos que abrem no ataque, com um pouco de vibrato no fim da nota. */
function brass(at, length, midi, volume) {
  const f = freq(midi);
  let phase = 0;
  const total = length + 0.18;
  for (let i = 0; i < total * RATE; i++) {
    const t = i / RATE;
    const vibrato = 1 + 0.004 * Math.sin(2 * Math.PI * 5.5 * t) * Math.min(Math.max(t - 0.25, 0) * 3, 1);
    phase += (2 * Math.PI * f * vibrato) / RATE;
    const env = Math.min(t / 0.018, 1) * (0.72 + 0.28 * Math.exp(-t * 7)) * (t > length ? Math.exp(-(t - length) * 22) : 1);
    const bright = 0.35 + 0.4 * Math.exp(-t * 5);
    let s = 0;
    for (let k = 1; k <= 9 && f * k < 9000; k++) s += (Math.sin(phase * k) * bright ** (k - 1)) / Math.sqrt(k);
    const at_i = Math.round(at * RATE) + i;
    if (at_i < n) dry[at_i] += s * env * volume;
  }
}

/** Sininho: parciais de barra de metal, que somem devagar. */
function bell(at, midi, volume) {
  const f = freq(midi);
  for (let i = 0; i < 1.3 * RATE; i++) {
    const t = i / RATE;
    const s = Math.sin(2 * Math.PI * f * t) * Math.exp(-t * 4) + 0.35 * Math.sin(2 * Math.PI * f * 2.76 * t) * Math.exp(-t * 9);
    const at_i = Math.round(at * RATE) + i;
    if (at_i < n) dry[at_i] += s * Math.min(t / 0.002, 1) * volume;
  }
}

// "Tá-tá-tá TÁÁÁ": sol, sol, sol e o acorde de dó aberto
for (const at of [0, 0.14, 0.28]) {
  brass(at, 0.09, 67, 0.3);
  brass(at, 0.09, 59, 0.2);
  brass(at, 0.09, 55, 0.2);
}
for (const [midi, volume] of [[48, 0.24], [55, 0.2], [64, 0.2], [67, 0.2], [72, 0.3]]) brass(0.44, 1.35, midi, volume);
[84, 88, 91, 96].forEach((midi, i) => bell(0.46 + i * 0.085, midi, 0.17));

// Palmas: centenas por segundo, de muita gente. Densas de propósito: poucas soariam como cliques
for (let c = 0; c < 1500; c++) {
  const at = 0.35 + rand() * 3.0;
  const swell = Math.min((at - 0.35) / 0.45, 1) * Math.min((3.4 - at) / 1.5, 1);
  const volume = swell * (0.25 + 0.75 * rand()) * 0.16;
  const tone = 900 + rand() * 1100;
  const decay = 90 + rand() * 90;
  let low = 0, band = 0;
  const q = 0.55;
  const g = 2 * Math.sin((Math.PI * tone) / RATE);
  for (let i = 0; i < 0.05 * RATE; i++) {
    const at_i = Math.round(at * RATE) + i;
    if (at_i >= n) break;
    const high = (rand() * 2 - 1) - low - q * band;
    band += g * high;
    low += g * band;
    claps[at_i] += band * Math.min(i / 30, 1) * Math.exp((-i / RATE) * decay) * volume;
  }
}

// Eco de salão: quatro atrasos com realimentação
const wet = new Float64Array(n);
for (const [seconds, feedback] of [[0.0297, 0.74], [0.0371, 0.72], [0.0411, 0.7], [0.0437, 0.68]]) {
  const d = Math.round(seconds * RATE);
  const line = new Float64Array(n);
  let damp = 0;
  for (let i = 0; i < n; i++) {
    damp = i >= d ? damp * 0.35 + line[i - d] * 0.65 : 0;
    line[i] = dry[i] + claps[i] * 0.7 + damp * feedback;
    wet[i] += (line[i] - dry[i]) * 0.09;
  }
}
const out = new Float64Array(n);
let peak = 0;
for (let i = 0; i < n; i++) {
  const fade = Math.min((n - i) / (0.5 * RATE), 1);
  out[i] = Math.tanh((dry[i] * 0.62 + claps[i] + wet[i]) * 0.9) * fade;
  peak = Math.max(peak, Math.abs(out[i]));
}
const wav = Buffer.alloc(44 + n * 2);
wav.write("RIFF", 0); wav.writeUInt32LE(36 + n * 2, 4); wav.write("WAVEfmt ", 8);
wav.writeUInt32LE(16, 16); wav.writeUInt16LE(1, 20); wav.writeUInt16LE(1, 22);
wav.writeUInt32LE(RATE, 24); wav.writeUInt32LE(RATE * 2, 28); wav.writeUInt16LE(2, 32); wav.writeUInt16LE(16, 34);
wav.write("data", 36); wav.writeUInt32LE(n * 2, 40);
for (let i = 0; i < n; i++) wav.writeInt16LE(Math.round((out[i] / peak) * 0.85 * 32767), 44 + i * 2);
writeFileSync("win.tmp.wav", wav);
execFileSync("ffmpeg", ["-v", "error", "-y", "-i", "win.tmp.wav", "-c:a", "libvorbis", "-q:a", "4", "assets/audio/sfx/win.ogg"]);
rmSync("win.tmp.wav");
console.log("win.ogg pronto");
