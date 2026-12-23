// Gera os avisos de vez: assets/audio/sfx/my_turn.ogg (três notas subindo) e
// other_turn.ogg (duas notas, mais grave e curto). Som criado do zero aqui, sem amostras.
// Rodar: node tools/make_turn_sounds.mjs  (precisa do ffmpeg)
import { writeFileSync, rmSync } from "node:fs";
import { execFileSync } from "node:child_process";
import { tmpdir } from "node:os";
import { join } from "node:path";

const RATE = 44100;

// Sino/marimba: fundamental e parciais que somem rápido
function chime(notes, length, peak) {
	const out = new Float64Array(Math.round(length * RATE));
	for (const [at, freq, gain, decay] of notes) {
		const start = Math.round(at * RATE);
		for (let i = start; i < out.length; i++) {
			const t = (i - start) / RATE;
			const attack = Math.min(t / 0.004, 1);
			let v = Math.sin(2 * Math.PI * freq * t) * Math.exp(-t / decay);
			v += 0.35 * Math.sin(2 * Math.PI * freq * 2 * t) * Math.exp(-t / (decay * 0.5));
			v += 0.22 * Math.sin(2 * Math.PI * freq * 4 * t) * Math.exp(-t / (decay * 0.16));
			out[i] += v * attack * gain;
		}
	}
	const top = out.reduce((m, v) => Math.max(m, Math.abs(v)), 0);
	const fade = 0.05 * RATE;
	return out.map((v, i) => (v / top) * peak * Math.min((out.length - i) / fade, 1));
}

function save(name, samples) {
	const wav = Buffer.alloc(44 + samples.length * 2);
	wav.write("RIFF", 0); wav.writeUInt32LE(36 + samples.length * 2, 4); wav.write("WAVEfmt ", 8);
	wav.writeUInt32LE(16, 16); wav.writeUInt16LE(1, 20); wav.writeUInt16LE(1, 22);
	wav.writeUInt32LE(RATE, 24); wav.writeUInt32LE(RATE * 2, 28); wav.writeUInt16LE(2, 32); wav.writeUInt16LE(16, 34);
	wav.write("data", 36); wav.writeUInt32LE(samples.length * 2, 40);
	samples.forEach((v, i) => wav.writeInt16LE(Math.round(v * 32767), 44 + i * 2));
	const tmp = join(tmpdir(), name + ".wav");
	writeFileSync(tmp, wav);
	execFileSync("ffmpeg", ["-v", "error", "-y", "-i", tmp, "-c:a", "libvorbis", "-q:a", "5", `assets/audio/sfx/${name}.ogg`]);
	rmSync(tmp);
}

// Sol, dó, mi: sobe e fica no ar
save("my_turn", chime([[0, 783.99, 0.8, 0.2], [0.11, 1046.5, 0.9, 0.24], [0.22, 1318.51, 1, 0.42]], 1.3, 0.85));
save("other_turn", chime([[0, 523.25, 0.9, 0.16], [0.12, 392, 1, 0.26]], 0.8, 0.8));
