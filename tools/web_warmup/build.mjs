// Roda depois de exportar a versão Web: abre o jogo num Chrome sem tela, anota todos os
// shaders que a Godot compila no lobby e em cada cenário (game/map_tour.gd) e deixa a lista na pasta, com o warmup.js.
//   node tools/web_warmup/build.mjs build/web
// Precisa do Node 22 ou mais novo e de um Chrome ou Edge (variável CHROME para escolher).
import { spawn } from 'node:child_process';
import { createReadStream, copyFileSync, cpSync, existsSync, mkdtempSync, readdirSync, readFileSync, statSync, writeFileSync } from 'node:fs';
import { createServer } from 'node:http';
import { tmpdir } from 'node:os';
import { dirname, extname, join, normalize } from 'node:path';
import { fileURLToPath } from 'node:url';

const LIMIT_MS = 600_000;
const QUIET_MS = 8_000; // sem shader novo por este tempo depois do passeio = acabou
const MIN_PROGRAMS = 40;
const dir = process.argv[2];
const here = dirname(fileURLToPath(import.meta.url));
const sleep = (ms) => new Promise((done) => setTimeout(done, ms));
const fail = (text) => { console.error('warmup:', text); process.exit(1); };
if (!dir || !existsSync(join(dir, 'index.html'))) fail('passe a pasta da versão Web exportada');

// --- músicas: ficam fora do .pck e o jogo busca depois de abrir (game/game_audio.gd) --------
const songs = join(here, '../../assets/audio/music/songs');
cpSync(songs, join(dir, 'music'), { recursive: true, filter: (path) => !path.endsWith('.import') });
if (readdirSync(join(dir, 'music')).some((f) => statSync(join(dir, 'music', f)).size < 10_000)) fail('as músicas não vieram do Git LFS');

// --- captura ---------------------------------------------------------------------------
const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.json': 'application/json', '.png': 'image/png' };
const server = createServer((request, response) => {
	const file = join(dir, normalize(new URL(request.url, 'http://x').pathname));
	if (!existsSync(file) || !statSync(file).isFile()) return response.writeHead(404).end();
	response.writeHead(200, { 'content-type': TYPES[extname(file)] ?? 'application/octet-stream' });
	createReadStream(file).pipe(response);
});
await new Promise((done) => server.listen(0, '127.0.0.1', done));

function recorder() {
	const proto = WebGL2RenderingContext.prototype;
	const shaders = new Map(), info = new Map();
	window.__programs = [];
	window.mapTour = true; // o jogo passeia pelos cenários e avisa em mapTourDone
	const get = (p) => info.get(p) ?? info.set(p, { attributes: [], feedback: null }).get(p);
	const watch = (name, seen) => {
		const original = proto[name];
		proto[name] = function (...args) {
			const result = original.apply(this, args);
			seen(args, result);
			return result;
		};
	};
	watch('createShader', ([type], shader) => shaders.set(shader, { type }));
	watch('shaderSource', ([shader, source]) => { shaders.get(shader).source = source; });
	watch('attachShader', ([program, shader]) => {
		const { type, source } = shaders.get(shader);
		get(program)[type === proto.VERTEX_SHADER ? 'vertex' : 'fragment'] = source;
	});
	watch('bindAttribLocation', ([program, index, name]) => get(program).attributes.push([index, name]));
	watch('transformFeedbackVaryings', ([program, names, mode]) => { get(program).feedback = [names, mode]; });
	watch('linkProgram', ([program]) => window.__programs.push(get(program)));
}

const chrome = [process.env.CHROME, '/usr/bin/google-chrome', '/usr/bin/chromium',
	'C:/Program Files/Google/Chrome/Application/chrome.exe', 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',
].find((path) => path && existsSync(path));
if (!chrome) fail('não achei Chrome nem Edge');
const browser = spawn(chrome, ['--headless=new', '--remote-debugging-pipe', `--user-data-dir=${mkdtempSync(join(tmpdir(), 'warmup-'))}`,
	'--no-first-run', '--no-sandbox', '--mute-audio', '--window-size=640,360', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', 'about:blank'],
{ stdio: ['ignore', 'ignore', 'pipe', 'pipe', 'pipe'] });
let complaints = '', count = 0, finished = false;
browser.stderr.on('data', (chunk) => { complaints = (complaints + chunk).slice(-3000); });
browser.on('exit', (code) => { if (!finished) fail(`o navegador fechou sozinho (${code})\n${complaints}`); });
setTimeout(() => { browser.kill(); fail(`demorou demais (${count} shaders)\n${complaints}`); }, LIMIT_MS);
const replies = new Map();
let next = 0, buffer = '';
browser.stdio[4].on('data', (chunk) => {
	buffer += chunk;
	const parts = buffer.split('\0');
	buffer = parts.pop();
	for (const part of parts) {
		const message = JSON.parse(part);
		if (message.error) fail(message.error.message);
		replies.get(message.id)?.(message.result);
	}
});
const call = (method, params = {}, sessionId) => new Promise((done) => {
	replies.set(++next, done);
	browser.stdio[3].write(JSON.stringify({ id: next, method, params, sessionId }) + '\0');
});
const { targetId } = await call('Target.createTarget', { url: 'about:blank' });
const { sessionId } = await call('Target.attachToTarget', { targetId, flatten: true });
const evaluate = async (expression) => (await call('Runtime.evaluate', { expression, returnByValue: true }, sessionId)).result.value;
await call('Page.enable', {}, sessionId);
await call('Page.addScriptToEvaluateOnNewDocument', { source: `(${recorder})()` }, sessionId);
const start = Date.now();
await call('Page.navigate', { url: `http://127.0.0.1:${server.address().port}/index.html` }, sessionId);
let changed = Date.now();
while (count < MIN_PROGRAMS || Date.now() - changed < QUIET_MS || !await evaluate('!!window.mapTourDone')) {
	await sleep(500);
	const now = await evaluate('window.__programs?.length ?? 0');
	if (now !== count) {
		count = now;
		changed = Date.now();
	}
}
const recorded = JSON.parse(await evaluate('JSON.stringify(window.__programs.filter((p) => p.vertex && p.fragment))'));
finished = true;
await call('Browser.close');
server.close();

// --- arquivos --------------------------------------------------------------------------
// Os shaders são quase iguais entre si: cada linha vai uma vez só e eles viram listas de números
const lineIds = new Map(), sourceIds = new Map(), sources = [];
const lineId = (line) => lineIds.get(line) ?? lineIds.set(line, lineIds.size).get(line);
const sourceId = (source) => {
	if (!sourceIds.has(source)) {
		sourceIds.set(source, sources.length);
		sources.push(source.split('\n').map(lineId));
	}
	return sourceIds.get(source);
};
const programs = recorded.map((p) => ({ ...p, vertex: sourceId(p.vertex), fragment: sourceId(p.fragment) }));

const engine = readFileSync(join(dir, 'index.js'), 'utf8');
const list = /getEmscriptenSupportedExtensions=\w+=>\{var supportedExtensions=(\[[^\]]*\])/.exec(engine);
if (!list) fail('a lista de extensões mudou de lugar no index.js');
const extensions = JSON.parse(list[1]).filter((name) => !name.includes('lose_context') && !name.includes('debug'));
for (const [, name] of engine.matchAll(/getExtension\("(\w+)"\)/g)) if (!extensions.includes(name)) extensions.push(name);
writeFileSync(join(dir, 'shaders.json'), JSON.stringify({ lines: [...lineIds.keys()], sources, programs, extensions }));
copyFileSync(join(here, 'warmup.js'), join(dir, 'warmup.js'));
copyFileSync(join(here, 'keepalive.js'), join(dir, 'keepalive.js'));
copyFileSync(join(here, 'update.js'), join(dir, 'update.js'));
copyFileSync(join(here, 'play.js'), join(dir, 'play.js'));
copyFileSync(join(here, 'android_app.js'), join(dir, 'android_app.js'));

let html = readFileSync(join(dir, 'index.html'), 'utf8');
const swap = (from, to) => {
	if (html.split(from).length !== 2) fail(`não achei "${from}" no index.html`);
	html = html.replace(from, () => to);
};
if (!html.includes('warmup.js')) {
	// Tela de carregamento com a logo do jogo no lugar da padrão da Godot
	copyFileSync(join(here, '../../assets/ui/logo.png'), join(dir, 'logo.png'));
	if (statSync(join(dir, 'logo.png')).size < 10_000) fail('a logo não veio do Git LFS');
	// Ícone da guia: só as letras TT. Ao abrir, o jogo põe o ícone do app no elemento
	// "-gd-engine-icon"; ele vira uma meta sem efeito para a guia continuar com o TT.
	const sizes = [16, 32, 48, 192];
	for (const size of sizes) {
		const icon = join(here, 'favicon', `${size}.png`);
		if (readFileSync(icon).subarray(1, 4).toString() !== 'PNG') fail('o ícone da guia não veio do Git LFS');
		copyFileSync(icon, join(dir, `favicon-${size}.png`));
	}
	swap('<link id="-gd-engine-icon" rel="icon" type="image/png" href="index.icon.png" />', '<meta id="-gd-engine-icon">'
		+ sizes.map((size) => `\n\t\t<link rel="icon" type="image/png" sizes="${size}x${size}" href="favicon-${size}.png">`).join(''));
	swap('<html lang="en">', '<html lang="pt-BR">');
	swap('</head>', `	<style>\n${readFileSync(join(here, 'loading.css'), 'utf8')}\t\t</style>\n\t</head>`);
	swap('src="index.png"', 'src="logo.png"');
	swap('<progress id="status-progress"></progress>', '<progress id="status-progress"></progress>\n\t\t\t<div id="status-text">Carregando...</div>');
	swap('<script src="index.js"></script>', '<script src="keepalive.js"></script>\n\t\t<script src="update.js"></script>\n\t\t<script src="play.js"></script>\n\t\t<script src="index.js"></script>\n\t\t<script src="warmup.js"></script>\n\t\t<script src="android_app.js"></script>');
	swap('engine.startGame({', 'offerAndroidApp().then(() => warmUpShaders(GODOT_CONFIG, statusProgress)).then(() => engine.startGame({');
	swap('\t\t}).then(() => {\n\t\t\tsetStatusMode(\'hidden\');', '\t\t})).then(() => askToPlay()).then(() => {\n\t\t\tsetStatusMode(\'hidden\');');
	writeFileSync(join(dir, 'index.html'), html);
}
// Versão publicada, para o aviso de atualização (net/update_check.gd). "files" é o que o navegador
// confere antes de recarregar; as músicas quase não mudam e ficam de fora.
const read = (file, pattern) => pattern.exec(readFileSync(join(here, '../..', file), 'utf8'))?.[1] ?? fail(`não achei a versão em ${file}`);
writeFileSync(join(dir, 'version.json'), JSON.stringify({
	version: read('project.godot', /^config\/version="([\d.]+)"/m),
	protocol: Number(read('net/net_protocol.gd', /const VERSION: int = (\d+)/)),
	apk: '',
	files: readdirSync(dir).filter((f) => f !== 'version.json' && statSync(join(dir, f)).isFile()),
}));
console.log(`warmup: ${programs.length} shaders em ${((Date.now() - start) / 1000).toFixed(0)} s`);
process.exit(0);
