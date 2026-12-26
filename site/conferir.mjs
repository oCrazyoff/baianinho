// Diz o que ficou velho na página de apresentação. Rode antes de cada lançamento:
//   node site/conferir.mjs             -> lista o que refazer; sai com erro se houver algo
//   node site/conferir.mjs --revisado  -> anota que a página foi revista nesta versão
// O GitHub Actions roda a conferência na main e em cada tag: sem ela em dia, a versão não sai.
// O passo a passo fica em .claude/skills/atualizar-site/SKILL.md.
import { createHash } from 'node:crypto';
import { existsSync, readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const RECORD = join(root, 'site/revisao.json');
const text = (path) => readFileSync(join(root, path), 'utf8').replace(/\r/g, '');
const list = (folder, end) => readdirSync(join(root, folder)).filter((f) => f.endsWith(end)).sort().map((f) => `${folder}/${f}`);

// O mesmo código no PC (fim de linha do Windows) e sem o Git LFS baixado (só o ponteiro).
const LFS = /^version https:\/\/git-lfs[^]*?oid sha256:(\w+)/;
function digest(path) {
	if (!existsSync(join(root, path))) return 'não existe';
	const data = readFileSync(join(root, path));
	if (/\.(png|webp|mp4|ogg)$/.test(path)) return LFS.exec(data.toString('latin1', 0, 200))?.[1] ?? createHash('sha256').update(data).digest('hex');
	return createHash('sha256').update(text(path)).digest('hex');
}
const mark = (paths) => createHash('sha256').update(paths.map((p) => `${p} ${digest(p)}`).join('\n')).digest('hex').slice(0, 12);

const cards = [...list('cards/data', '.tres'), ...list('cards/powers', '.tres')];
const id = (path) => path.split('/').pop().replace('.tres', '');
// O que cada parte da página mostra e de que arquivos do jogo ela depende.
const PARTS = {
	'vídeo e clipes (cenas em site/capture/scenes.gd, montagem em trailer.py)': [
		...['data/giant_pocket', 'data/meteor', 'data/living_dead', 'data/cue_rain', 'powers/samurai_cut'].map((c) => `cards/${c}.tres`),
		'simulation/special_balls.gd', 'game/table_view.gd', 'game/table_fx.gd', 'ui/hud.gd'],
	'fotos dos lugares (cena "mapas")': list('game/maps', '.gd').concat('game/room_view.gd'),
	'foto de Personalizar (cena "telas")': ['game/character_kit.gd', 'shop/shop_catalog.gd', 'ui/ui_kit.gd'],
	'moldura das cartas e escudo dos poderes (todas as fotos, site/capture/cards.gd)': ['ui/card_view.gd', 'ui/card_frame.gd', 'ui/legendary_frame.gd', 'ui/power_emblem.gd'],
	'textos dos modos, do deck e das bolas especiais (site/page/index.html)': ['net/cup.gd', 'cards/deck.gd', 'simulation/special_balls.gd', 'cards/card_pace.gd'],
};
for (const [name, paths] of Object.entries(PARTS)) for (const p of paths) if (!existsSync(join(root, p))) { console.error(`site: ${p} mudou de lugar; acerte "${name}" em site/conferir.mjs`); process.exit(1); }

const now = {
	version: /^config\/version="(.+)"/m.exec(text('project.godot'))[1],
	parts: Object.fromEntries(Object.entries(PARTS).map(([name, paths]) => [name, mark(paths)])),
	cards: Object.fromEntries(cards.map((c) => [id(c), mark([c, `assets/cards/${id(c)}.png`])])),
};
const missing = cards.map(id).filter((c) => !existsSync(join(root, `site/page/media/cards/${c}.webp`))).map((c) => `falta a foto da carta ${c} (site/capture/cards.gd)`);
if (!JSON.parse(text('site/titulos.json'))[now.version]) missing.push(`falta o nome curto da ${now.version} em site/titulos.json`);
if (!text('CHANGELOG.md').includes(`## [${now.version}] - `)) missing.push(`falta a ${now.version} no CHANGELOG.md`);

if (process.argv.includes('--revisado') && !missing.length) {
	writeFileSync(RECORD, JSON.stringify(now, null, '\t') + '\n');
	console.log(`site: página revista na ${now.version}`);
	process.exit(0);
}
const seen = existsSync(RECORD) ? JSON.parse(readFileSync(RECORD, 'utf8')) : { parts: {}, cards: {} };
const stale = [
	...Object.keys(now.parts).filter((k) => seen.parts[k] !== now.parts[k]).map((k) => `pode ter mudado: ${k}`),
	...Object.keys(now.cards).filter((k) => seen.cards[k] !== now.cards[k]).map((k) => `a carta ${k} mudou: refaça a foto`),
	...Object.keys(seen.cards).filter((k) => !now.cards[k]).map((k) => `a carta ${k} saiu do jogo: apague a foto e tire do texto e do vídeo`),
];
if (seen.version !== now.version) stale.push(`a página foi revista na ${seen.version ?? 'nenhuma versão'}, e esta é a ${now.version}: leia o CHANGELOG`);
const all = [...missing, ...stale];
if (!all.length) console.log(`site: página em dia com a ${now.version}`);
else {
	console.error(`site: a página precisa de revisão (skill atualizar-site):\n- ${all.join('\n- ')}\nDepois de rever: node site/conferir.mjs --revisado`);
	process.exit(1);
}
