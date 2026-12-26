// Monta a página de apresentação do jogo (a pasta /sobre/ do site):
//   node site/build.mjs build/web/sobre
// A versão sai do project.godot, as novidades do CHANGELOG.md e os textos das cartas de cards/,
// assim como os lugares e o tamanho do deck. O nome curto de cada versão é escrito à mão, em
// titulos.json. Textos, fotos e vídeo não se refazem sozinhos: conferir.mjs diz quais ficaram velhos.
import { cpSync, existsSync, mkdirSync, readdirSync, readFileSync, statSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const root = join(here, '..');
const out = process.argv[2];
const fail = (text) => { console.error('site:', text); process.exit(1); };
if (!out) fail('passe a pasta de saída');
const read = (...path) => readFileSync(join(root, ...path), 'utf8');
const escape = (text) => text.replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]);
const SITE = 'https://ocrazyoff.github.io/baianinho/';

const version = /^config\/version="(.+)"/m.exec(read('project.godot'))?.[1] ?? fail('sem versão no project.godot');

// --- cartas e poderes ------------------------------------------------------------------
const RARITIES = [['lendarias', 'Lendárias', 3], ['epicas', 'Épicas', 2], ['raras', 'Raras', 1], ['comuns', 'Comuns', 0]];
const field = (text, name) => {
	const value = new RegExp(`^${name} = (.+)$`, 'm').exec(text)?.[1];
	return value?.startsWith('"') ? JSON.parse(value) : value;
};
const load = (folder) => readdirSync(join(root, folder)).filter((f) => f.endsWith('.tres')).map((f) => {
	const text = read(folder, f);
	const card = { id: field(text, 'id'), title: field(text, 'title'), about: field(text, 'description'), rarity: Number(field(text, 'rarity') ?? 0) };
	if (existsSync(join(here, 'page/media/cards', `${card.id}.webp`))) return card;
	return fail(`falta a foto de ${card.id} (site/capture/cards.gd)`);
}).sort((a, b) => a.title.localeCompare(b.title, 'pt-BR'));
const cards = load('cards/data');
const powers = load('cards/powers');
const tile = (c, size) => `<li><img src="media/cards/${c.id}.webp" alt="" width="300" height="${size}" loading="lazy"><div><h3>${escape(c.title)}</h3><p>${escape(c.about)}</p></div></li>`;
const groups = [...RARITIES.map(([id, name, rarity]) => [id, name, cards.filter((c) => c.rarity === rarity)]), ['poderes', 'Poderes', powers]];
const tabs = groups.map(([id, name], i) => `<button type="button" role="tab" id="aba-${id}" aria-controls="${id}" aria-selected="${i === 0}">${name}</button>`).join('');
const panels = groups.map(([id, name, list]) => `<ul class="cards" role="tabpanel" id="${id}" aria-labelledby="aba-${id}">${list.map((c) => tile(c, 390)).join('')}</ul>`).join('\n');

// --- lugares e números do jogo ---------------------------------------------------------
// Os cenários da história ficam de fora (STORY_MAPS), para não dar spoiler.
const NUMBERS = ['Zero', 'Um', 'Dois', 'Três', 'Quatro', 'Cinco', 'Seis', 'Sete', 'Oito', 'Nove', 'Dez'];
const maps = [...read('game/maps/map_catalog.gd').split('const STORY_MAPS')[0].matchAll(/\{"id": "(\w+)", "name": "([^"]+)"/g)];
if (!maps.length) fail('não achei os mapas em game/maps/map_catalog.gd');
const places = maps.map(([, id, name]) => `<figure><img src="media/mapa_${id}.webp" alt="Mesa no cenário ${escape(name)}" width="1280" height="720" loading="lazy"><figcaption>${escape(name)}</figcaption></figure>`).join('\n\t\t\t');
const deckSize = (name) => new RegExp(`^const ${name}: int = (\\d+)`, 'm').exec(read('cards/deck.gd'))?.[1] ?? fail(`não achei ${name} em cards/deck.gd`);

// --- novidades ---------------------------------------------------------------------------
const titles = JSON.parse(readFileSync(join(here, 'titulos.json'), 'utf8'));
// Quem ainda não jogou não pode levar spoiler da história (pedido do dono): o que cita gente ou
// lugar depois do Ato 1 fica fechado até a pessoa tocar.
const SPOILER = /Kyle|Brenda|Tony|Sterling|\bRex\b|\bMitch\b|Kenji|Aoi|Ryuji|Kurosawa|Malakor|Vespera|Goroth|Lúcifer|Seraph|Nyra|Arconte|Vazio|Neo-Tóquio|Liga EUA|Submundo|Pátio do Templo|Dojô|Atos? [2-5]|Atos 1/;
const INTERNAL = /protocolo do online|GitHub Actions|testes? (automáticos|novos)|Presets de exportação/i;
const inline = (text) => escape(text).replace(/\*\*(.+?)\*\*/g, '<b>$1</b>').replace(/`(.+?)`/g, '$1').replace(/\[(.+?)\]\((https?:[^)]+)\)/g, '<a href="$2">$1</a>');
const day = (iso) => iso.split('-').reverse().join('/');

function notes(body) {
	let html = '', list = false;
	const close = () => { if (list) html += '</ul>'; list = false; };
	for (const line of body.split('\n').map((l) => l.trim()).filter(Boolean)) {
		if (INTERNAL.test(line)) continue;
		const text = line.replace(/^(- |### )/, '');
		const hidden = SPOILER.test(text);
		if (line.startsWith('### ')) {
			close();
			html += `<h4>${hidden ? 'História' : inline(text)}</h4>`;
		} else if (line.startsWith('- ')) {
			if (!list) html += '<ul>';
			list = true;
			html += hidden ? `<li><details class="spoiler"><summary>Spoiler da história: tocar para ler</summary>${inline(text)}</details></li>` : `<li>${inline(text)}</li>`;
		} else {
			close();
			html += hidden ? '' : `<p>${inline(text)}</p>`;
		}
	}
	close();
	return html.replace(/<h4>[^<]*<\/h4>(?=<h4>|$)/g, ''); // título que ficou sem nada embaixo
}

const releases = read('CHANGELOG.md').split(/^## /m).slice(1).map((part) => {
	const [, number, date] = /^\[(\d+\.\d+\.\d+)\] - (\d{4}-\d\d-\d\d)/.exec(part) ?? [];
	if (!number) return null; // "Não lançado"
	const body = part.slice(part.indexOf('\n'));
	const bold = [...body.matchAll(/\*\*(.+?)\*\*/g)].map((m) => m[1].replace(/[.:,]$/, '')).filter((t) => !SPOILER.test(t));
	return { number, date, title: titles[number] ?? (bold.slice(0, 2).join(', ') || 'Ajustes e correções'), html: notes(body) };
}).filter(Boolean);
const current = releases.find((r) => r.number === version) ?? fail(`a versão ${version} não está no CHANGELOG.md`);
const row = (r) => `<details class="release"${r === current ? ' open' : ''}><summary><b>${r.number}</b><span>${escape(r.title)}</span><time datetime="${r.date}">${day(r.date)}</time></summary><div class="notes">${r.html}</div></details>`;
const RECENT = 8;
const older = releases.slice(RECENT);
const changelog = releases.slice(0, RECENT).map(row).join('\n')
	+ (older.length ? `\n<details class="older"><summary>Ver as ${older.length} versões anteriores</summary>\n${older.map(row).join('\n')}\n</details>` : '');

// --- página --------------------------------------------------------------------------------
const values = {
	VERSION: version, DATE: day(current.date), ISO_DATE: current.date, SITE, APK: `${SITE}TacoTorto.apk`,
	CARD_COUNT: cards.length, POWER_COUNT: powers.length, TABS: tabs, PANELS: panels, CHANGELOG: changelog, RELEASES: releases.length,
	PLACES: places, PLACE_COUNT: NUMBERS[maps.length] ?? maps.length, DECK_MIN: deckSize('MIN_SIZE'), DECK_MAX: deckSize('MAX_SIZE'),
};
const html = readFileSync(join(here, 'page/index.html'), 'utf8').replace(/\{\{(\w+)\}\}/g, (_, key) => String(values[key] ?? fail(`{{${key}}} não existe`)));
mkdirSync(out, { recursive: true });
cpSync(join(here, 'page'), out, { recursive: true });
writeFileSync(join(out, 'index.html'), html);
for (const [, file] of html.matchAll(/(?:src|href|poster|data-src)="(media\/[^"]+)"/g)) {
	const path = join(out, file);
	if (!existsSync(path)) fail(`falta ${file}`);
	if (statSync(path).size < 400) fail(`${file} não veio do Git LFS`);
}
console.log(`site: página da versão ${version} em ${out}, com ${releases.length} versões, ${cards.length} cartas e ${powers.length} poderes`);
