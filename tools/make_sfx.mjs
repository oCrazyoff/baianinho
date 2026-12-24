// Monta os efeitos sonoros que são mistura de gravações (vitória, derrota, poder, vez, falta, bolas especiais)
// e apara os que tinham silêncio ou batida sobrando. Baixa as gravações do Freesound (todas CC0; autores em
// assets/audio/CREDITS.md), corta, mistura e deixa cada som no volume certo em relação aos outros.
//   node tools/make_sfx.mjs [nome...]   (precisa do ffmpeg; sem nome, refaz todos os das gravações)
// As opções que não estão no jogo (win_b, win_c, lose_b) saem em build/sfx_options/.
import { execFileSync, spawnSync } from "node:child_process";
import { existsSync, mkdirSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const OUT = "assets/audio/sfx";
const OPTIONS = "build/sfx_options";
const CACHE = process.env.SFX_CACHE ?? join(tmpdir(), "taco_torto_sfx");
const RATE = 44100;

// id no Freesound -> id de quem gravou (faz parte do endereço)
const AUTHORS = {
	863035: 15176424, 397354: 4284968, 456966: 6456158, 462362: 9159316, 400590: 3372256,
	619007: 781461, 362206: 6629901, 542009: 6856600, 495674: 3979548, 271355: 2367139,
	118934: 643327, 430977: 8698658, 239569: 4336114, 207322: 2368212, 452645: 612689,
	342546: 3562222, 370204: 4682356, 320521: 2906614,
};

const pitch = (k) => `asetrate=${Math.round(RATE * k)},aresample=${RATE}`;
const cut = (from, to, fade = 0.05) => `atrim=${from}:${to},asetpts=PTS-STARTPTS${from > 0 ? ",afade=t=in:d=0.004" : ""},afade=t=out:st=${(to - from - fade).toFixed(3)}:d=${fade}`;
const at = (ms) => `adelay=${ms}:all=1`;

// lufs = o quanto soa alto no momento mais forte. layers: [gravação, filtros].
const SOUNDS = {
	// Vitória: metais "tada" e a comemoração gravada num bar, com palmas e assobios
	win: { lufs: -15, stereo: true, layers: [
		[397354, "volume=0dB"],
		[863035, `highpass=f=110,${cut(0.35, 4.6, 0.9)},volume=9dB`]] },
	win_b: { lufs: -15, stereo: true, option: true, layers: [
		[456966, "volume=0dB"],
		[462362, `highpass=f=110,${cut(0, 4.2, 1.6)},${at(450)},volume=1dB`]] },
	win_c: { lufs: -15, stereo: true, option: true, layers: [
		[863035, `highpass=f=110,${cut(0.6, 4.6, 0.9)},volume=6dB`],
		[400590, `highpass=f=110,${cut(0.4, 4.2, 1.6)},volume=0dB`]] },
	lose: { lufs: -17, layers: [[619007, `highpass=f=80,${cut(0.34, 1.85, 0.5)}`]] },
	lose_b: { lufs: -17, option: true, layers: [[362206, `highpass=f=90,${cut(0.1, 3.7, 0.4)}`]] },
	// Avisos: a mesma marimba nos três; sobe na sua vez, uma nota só na do outro, desce na falta
	my_turn: { lufs: -18, layers: [[542009, cut(0, 0.75, 0.2)]] },
	other_turn: { lufs: -22, layers: [[542009, `${cut(0, 0.19, 0.1)},${pitch(0.75)}`]] },
	foul: { lufs: -18, layers: [
		[542009, `${cut(0.2, 0.38, 0.1)},${pitch(0.6)}`],
		[542009, `${cut(0, 0.19, 0.1)},${pitch(0.5)},${at(190)}`]] },
	talk: { lufs: -20, layers: [[542009, `${cut(0, 0.09, 0.075)},${pitch(0.6)}`]] },
	power_ready: { lufs: -17, layers: [
		[495674, cut(0, 2.2, 0.6)],
		[271355, `highpass=f=1500,${cut(0.7, 2.6, 1.2)},volume=14dB`]] },
	// A faixa do poder abre em 0,25 s: a pancada cai junto
	power_use: { lufs: -15, layers: [
		[118934, `${cut(0.65, 2.7, 0.8)},volume=8dB`],
		[430977, `${cut(0, 1.6, 0.9)},${at(250)},volume=-9dB`]] },
	boom: { lufs: -15, layers: [[207322, cut(0, 1.2, 0.5)]] },
	meteor: { lufs: -13, layers: [
		[239569, `${cut(0.42, 2.4, 1.3)},volume=-6dB`],
		[430977, `${cut(0, 2.2, 1.0)},volume=-4dB`]] },
	freeze: { lufs: -18, layers: [
		[342546, `highpass=f=200,${cut(4.06, 5.1, 0.3)}`],
		[452645, `highpass=f=500,${cut(3.6, 4.7, 0.7)},volume=10dB`],
		[271355, `highpass=f=2500,${cut(1.0, 2.2, 0.8)},volume=10dB`]] },
	slash: { lufs: -16, layers: [
		[370204, "highpass=f=180,volume=-3dB"],
		[320521, `${cut(0.03, 1.1, 0.7)},volume=-9dB`]] },
};

// Gravações que já estavam no jogo com sobra ou volume torto: só na primeira vez (o corte é em cima do próprio arquivo).
//   node tools/make_sfx.mjs --trim
const TRIMS = {
	cue_1: ["cue_1", cut(0, 0.275, 0.08)], // tinha a batida na bola gravada no fim
	cue_3: ["cue_1", `${cut(0, 0.275, 0.08)},${pitch(0.94)}`], // a antiga eram quatro estalos seguidos
	card_1: ["card_1", cut(0.12, 0.42, 0.1)],
	card_2: ["card_2", cut(0.36, 0.7, 0.1)],
	card_draw_1: ["card_draw_1", cut(0.045, 0.4, 0.1)],
	card_draw_2: ["card_draw_2", cut(0.13, 0.5, 0.1)],
	chips: ["chips", cut(0.035, 0.45, 0.1)],
};
// As duas gravações da caçapa: uma tocava 10 dB mais alta que a outra.
for (const n of ["pocket_1", "pocket_2"]) TRIMS[n] = [n, "anull"];
const TRIM_LUFS = { cue_1: -22, cue_3: -22, card_1: -20, card_2: -20, card_draw_1: -20, card_draw_2: -20, chips: -20, pocket_1: -18, pocket_2: -20 };

async function source(id) {
	const file = join(CACHE, `${id}.ogg`);
	if (!existsSync(file)) {
		const res = await fetch(`https://cdn.freesound.org/previews/${Math.floor(id / 1000)}/${id}_${AUTHORS[id]}-hq.ogg`);
		if (!res.ok) throw new Error(`Freesound ${id}: ${res.status}`);
		writeFileSync(file, Buffer.from(await res.arrayBuffer()));
	}
	return file;
}

// Volume percebido no trecho mais forte (o silêncio no fim deixa medir sons curtos).
function loudness(file) {
	const log = spawnSync("ffmpeg", ["-hide_banner", "-i", file, "-af", "aformat=channel_layouts=mono,apad=pad_dur=1,ebur128", "-f", "null", "-"]).stderr.toString();
	return Math.max(...[...log.matchAll(/M:\s*(-?[\d.]+)/g)].map((m) => Number(m[1])));
}

function render(name, dir, inputs, filters, stereo, lufs) {
	const tmp = join(CACHE, `${name}.wav`);
	const layout = `aresample=${RATE},aformat=sample_fmts=fltp:channel_layouts=${stereo ? "stereo" : "mono"}`;
	const graph = filters.map((f, i) => `[${i}:a]${layout},${f}[l${i}]`).join(";")
		+ `;${filters.map((_, i) => `[l${i}]`).join("")}amix=inputs=${filters.length}:normalize=0:duration=longest`;
	execFileSync("ffmpeg", ["-v", "error", "-y", ...inputs.flatMap((f) => ["-i", f]), "-filter_complex", graph, "-c:a", "pcm_f32le", tmp]);
	const gain = lufs - loudness(tmp);
	mkdirSync(dir, { recursive: true });
	execFileSync("ffmpeg", ["-v", "error", "-y", "-i", tmp, "-af", `volume=${gain.toFixed(2)}dB,alimiter=limit=0.84:attack=1:release=60:level=false`,
		"-map_metadata", "-1", "-ar", String(RATE), "-c:a", "libvorbis", "-q:a", "4", join(dir, `${name}.ogg`)]);
	console.log(name.padEnd(12), `${loudness(join(dir, `${name}.ogg`)).toFixed(1)} LUFS`);
}

mkdirSync(CACHE, { recursive: true });
const args = process.argv.slice(2);
if (args[0] === "--trim") {
	const originals = Object.fromEntries(Object.keys(TRIMS).map((n) => [n, join(CACHE, `old_${n}.wav`)]));
	for (const [n, wav] of Object.entries(originals)) execFileSync("ffmpeg", ["-v", "error", "-y", "-i", `${OUT}/${n}.ogg`, wav]);
	for (const [n, [from, filter]] of Object.entries(TRIMS)) render(n, OUT, [originals[from]], [filter], false, TRIM_LUFS[n]);
} else {
	for (const [name, s] of Object.entries(SOUNDS)) {
		if (args.length && !args.includes(name)) continue;
		const inputs = [];
		for (const [id] of s.layers) inputs.push(await source(id));
		render(name, s.option ? OPTIONS : OUT, inputs, s.layers.map((l) => l[1]), Boolean(s.stereo), s.lufs);
	}
}
