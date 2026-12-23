// Gera os sons do poder: power_ready.ogg (ficou pronto: sininhos subindo e um acorde que abre) e
// power_use.ogg (alguém usou: sopro que sobe, pancada grave e acorde de metais). Sem amostras de ninguém.
//   node tools/make_power_sounds.mjs   (precisa do ffmpeg)
import { execFileSync } from "node:child_process";
import { rmSync, writeFileSync } from "node:fs";

const RATE = 44100;
let seed = 11;
const rand = () => ((seed = (seed * 1103515245 + 12345) % 2147483648) / 2147483648) * 2 - 1;
const freq = (midi) => 440 * 2 ** ((midi - 69) / 12);

function track(seconds) {
  const out = new Float64Array(Math.round(seconds * RATE));
  const add = (at, length, sound) => {
    const start = Math.round(at * RATE);
    for (let i = 0; i < length * RATE && start + i < out.length; i++) out[start + i] += sound(i / RATE);
  };
  return { out, add };
}

const bell = (midi, volume) => (t) =>
  volume * Math.min(t / 0.002, 1) * (Math.sin(2 * Math.PI * freq(midi) * t) * Math.exp(-t * 3.5) + 0.3 * Math.sin(2 * Math.PI * freq(midi) * 2.76 * t) * Math.exp(-t * 9));

/** Acorde cheio: serras levemente desafinadas, com os agudos abrindo e fechando. */
const pad = (midi, length, volume, open) => (t) => {
  let s = 0;
  for (const detune of [0.997, 1, 1.0035])
    for (let k = 1; k <= 10 && freq(midi) * k < 9000; k++)
      s += (Math.sin(2 * Math.PI * freq(midi) * detune * k * t) / k) * Math.exp((-k * 0.35) / (0.25 + open(t)));
  return (volume * s * Math.min(t / 0.02, 1) * Math.min(Math.max((length - t) / (length * 0.55), 0), 1)) / 3;
};

/** Sopro: ruído filtrado que sobe de tom até a pancada. */
function whoosh(length, volume) {
  let low = 0, band = 0;
  return (t) => {
    const k = t / length;
    const g = 2 * Math.sin((Math.PI * (250 + 3200 * k * k)) / RATE);
    const high = rand() - low - 0.6 * band;
    band += g * high;
    low += g * band;
    return band * volume * k * k * (k > 0.97 ? (1 - k) / 0.03 : 1);
  };
}

function save(name, { out }) {
  // Eco curto de salão
  for (const [seconds, gain] of [[0.031, 0.22], [0.047, 0.18], [0.083, 0.14], [0.131, 0.1]]) {
    const d = Math.round(seconds * RATE);
    for (let i = d; i < out.length; i++) out[i] += out[i - d] * gain;
  }
  let peak = 0;
  for (let i = 0; i < out.length; i++) {
    out[i] = Math.tanh(out[i] * 1.1) * Math.min((out.length - i) / (0.25 * RATE), 1);
    peak = Math.max(peak, Math.abs(out[i]));
  }
  const wav = Buffer.alloc(44 + out.length * 2);
  wav.write("RIFF", 0); wav.writeUInt32LE(36 + out.length * 2, 4); wav.write("WAVEfmt ", 8);
  wav.writeUInt32LE(16, 16); wav.writeUInt16LE(1, 20); wav.writeUInt16LE(1, 22);
  wav.writeUInt32LE(RATE, 24); wav.writeUInt32LE(RATE * 2, 28); wav.writeUInt16LE(2, 32); wav.writeUInt16LE(16, 34);
  wav.write("data", 36); wav.writeUInt32LE(out.length * 2, 40);
  out.forEach((v, i) => wav.writeInt16LE(Math.round((v / peak) * 0.85 * 32767), 44 + i * 2));
  writeFileSync(`${name}.tmp.wav`, wav);
  execFileSync("ffmpeg", ["-v", "error", "-y", "-i", `${name}.tmp.wav`, "-c:a", "libvorbis", "-q:a", "4", `assets/audio/sfx/${name}.ogg`]);
  rmSync(`${name}.tmp.wav`);
  console.log(`${name}.ogg pronto`);
}

const ready = track(2.0);
[69, 73, 76, 81, 85, 88].forEach((midi, i) => ready.add(i * 0.065, 1.2, bell(midi, 0.2)));
for (const midi of [57, 64, 69, 73]) ready.add(0.36, 1.5, pad(midi, 1.5, 0.3, (t) => 1.6 * Math.exp(-t * 2)));
[93, 97, 100].forEach((midi, i) => ready.add(0.42 + i * 0.09, 1.1, bell(midi, 0.1)));
save("power_ready", ready);

const use = track(2.2);
use.add(0, 0.26, whoosh(0.26, 1.3));
use.add(0.24, 0.9, (t) => 1.1 * Math.sin(2 * Math.PI * (42 * t + (95 / 18) * (1 - Math.exp(-t * 18)))) * Math.exp(-t * 5)); // pancada
use.add(0.24, 0.12, (t) => rand() * 0.5 * Math.exp(-t * 45));
for (const midi of [45, 52, 57, 60, 64]) use.add(0.25, 1.7, pad(midi, 1.7, 0.34, (t) => 2.2 * Math.exp(-t * 2.4)));
[88, 93].forEach((midi, i) => use.add(0.3 + i * 0.08, 1.1, bell(midi, 0.12)));
save("power_use", use);
