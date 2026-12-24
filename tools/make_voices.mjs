// Monta as vozes dos diálogos: as cinco vogais de cada pessoa gravada, curtinhas, na mesma afinação e no
// mesmo volume, em assets/audio/sfx/voice/<voz>_<vogal>.ogg. Quem usa qual voz, e em que tom, está em
// Story.PEOPLE ("voice"). Gravações do Freesound, todas CC0 (autores em assets/audio/CREDITS.md).
//   node tools/make_voices.mjs   (precisa do ffmpeg)
import { execFileSync, spawnSync } from "node:child_process";
import { existsSync, mkdirSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const OUT = "assets/audio/sfx/voice";
const CACHE = process.env.SFX_CACHE ?? join(tmpdir(), "taco_torto_sfx");
const RATE = 32000;
const LENGTH = 0.11; // segundos de cada vogal
const LUFS = -21;
const AUTHORS = { 523046: 11590235, 523105: 11582230, 523106: 11582230, 523101: 11582230, 87778: 1425687, 883516: 19512113 };

// hz: a afinação em que a voz sai (a mesma de GameAudio.VOICES).
// at: [começo do trecho estável, afinação ali] para a, e, i, o, u.
const VOICES = {
	man: { id: 523046, hz: 122, at: [[28.73, 107], [30.54, 116], [32.62, 138], [34.51, 125], [36.44, 127]] },
	deep: { id: 523046, hz: 110, at: [[47.42, 113], [49.2, 118], [50.91, 107], [52.54, 106], [54.24, 105]] },
	clerk: { id: 87778, hz: 98, at: [[1.01, 97], [2.21, 97], [3.49, 99], [5.08, 94], [6.59, 102]] },
	youth: { id: 523101, hz: 150, at: [[1.0, 143], [2.17, 148], [3.35, 155], [4.49, 148], [5.53, 181]] },
	elder: { id: 523105, hz: 155, at: [[1.24, 123], [2.56, 155], [3.79, 163], [4.92, 162], [5.75, 196]] },
	woman: { id: 523046, hz: 215, at: [[19.65, 215], [21.52, 206], [23.45, 213], [25.35, 206], [27.18, 276]] },
	lady_calm: { id: 523046, hz: 215, at: [[38.32, 203], [39.89, 219], [41.7, 230], [43.55, 185], [45.12, 302]] },
	lady_old: { id: 523106, hz: 167, at: [[1.61, 161], [2.91, 165], [3.91, 177], [4.84, 162], [5.67, 169]] },
	boy: { id: 523046, hz: 305, at: [[8.86, 281], [11.29, 299], [13.82, 317], [16.11, 311], [18.22, 344]] },
	girl: { id: 523046, hz: 280, at: [[0.07, 254], [2.12, 262], [4.14, 286], [5.92, 276], [7.38, 368]] },
	robot: { id: 883516, hz: 120, at: [[0.23, 131], [0.69, 98], [1.13, 110], [2.01, 131], [2.44, 131]] },
};

async function source(id) {
	const file = join(CACHE, `${id}.ogg`);
	if (!existsSync(file)) {
		const res = await fetch(`https://cdn.freesound.org/previews/${Math.floor(id / 1000)}/${id}_${AUTHORS[id]}-hq.ogg`);
		if (!res.ok) throw new Error(`Freesound ${id}: ${res.status}`);
		writeFileSync(file, Buffer.from(await res.arrayBuffer()));
	}
	return file;
}

function loudness(file) {
	const log = spawnSync("ffmpeg", ["-hide_banner", "-i", file, "-af", "apad=pad_dur=1,ebur128", "-f", "null", "-"]).stderr.toString();
	return Math.max(...[...log.matchAll(/M:\s*(-?[\d.]+)/g)].map((m) => Number(m[1])));
}

mkdirSync(CACHE, { recursive: true });
mkdirSync(OUT, { recursive: true });
for (const [voice, v] of Object.entries(VOICES)) {
	const input = await source(v.id);
	const levels = [];
	for (const [i, vowel] of [..."aeiou"].entries()) {
		const [from, hz] = v.at[i];
		const tune = v.hz / hz;
		const tmp = join(CACHE, `voice_${voice}_${vowel}.wav`);
		// Começo e fim suaves: a sílaba não pode estalar. O corte dos agudos tira o chiado do telefone.
		execFileSync("ffmpeg", ["-v", "error", "-y", "-i", input, "-af", [
			`aresample=${RATE}`, "aformat=channel_layouts=mono", `atrim=${from}:${from + LENGTH * tune}`, "asetpts=PTS-STARTPTS",
			`asetrate=${Math.round(RATE * tune)}`, `aresample=${RATE}`, "highpass=f=70", "lowpass=f=5200",
			"afade=t=in:d=0.01:curve=hsin", `afade=t=out:st=${LENGTH - 0.06}:d=0.06:curve=hsin`].join(","), "-c:a", "pcm_f32le", tmp]);
		const gain = LUFS - loudness(tmp);
		const file = join(OUT, `${voice}_${vowel}.ogg`);
		execFileSync("ffmpeg", ["-v", "error", "-y", "-i", tmp, "-af", `volume=${gain.toFixed(2)}dB,alimiter=limit=0.8:attack=1:release=40:level=false`,
			"-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "3", file]);
		levels.push(loudness(file).toFixed(1));
	}
	console.log(voice.padEnd(10), levels.join("  "));
}
