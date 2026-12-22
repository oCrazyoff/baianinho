// Prepara os shaders do jogo antes de ele abrir (só na versão Web).
//
// Na primeira visita o navegador precisa compilar todos os shaders. A Godot faz isso um por
// um, esperando cada um, e a página fica travada (uns 40 s no Windows). Aqui eles são
// compilados todos ao mesmo tempo, sem travar, num contexto à parte. O navegador guarda o
// resultado, e quando a Godot pede os mesmos shaders eles já estão prontos.
// A lista vem de shaders.json, feita por build.mjs a cada exportação. Se ela faltar ou não
// combinar com o aparelho, o jogo abre como antes.
window.warmUpShaders = async function (config, progress) {
	const LIMIT_MS = 60000;
	// Só o Chromium guarda os programas de um contexto para o outro. Nos demais seria trabalho em dobro.
	if (!/Chrom(e|ium)\//.test(navigator.userAgent)) return;
	const label = document.createElement('div');
	label.textContent = 'Preparando o salão... Só demora assim na primeira vez.';
	label.style.cssText = 'position:absolute;left:0;right:0;bottom:4%;text-align:center;color:#fff;font:600 18px sans-serif;padding:0 16px';
	try {
		const canvas = document.createElement('canvas');
		const gl = canvas.getContext('webgl2');
		if (!gl || !gl.getExtension('KHR_parallel_shader_compile')) return;
		// Enquanto isso o jogo já vai baixando
		Engine.load(config.executable, config.fileSizes[config.executable + '.wasm']).catch(() => {});
		fetch(config.executable + '.pck').then((r) => r.arrayBuffer()).catch(() => {});

		const answer = await fetch('shaders.json');
		if (!answer.ok) return;
		const { lines, sources, programs, extensions } = await answer.json();
		// O navegador só reaproveita o programa se as extensões ligadas forem as mesmas da Godot
		for (const name of extensions) gl.getExtension(name);
		const compile = (type, i) => {
			const shader = gl.createShader(type);
			gl.shaderSource(shader, sources[i].map((l) => lines[l]).join('\n'));
			gl.compileShader(shader);
			return shader;
		};
		const start = performance.now();
		const COMPLETION_STATUS_KHR = 0x91B1;
		let waiting = [];
		for (const p of programs) {
			const program = gl.createProgram();
			gl.attachShader(program, compile(gl.FRAGMENT_SHADER, p.fragment));
			gl.attachShader(program, compile(gl.VERTEX_SHADER, p.vertex));
			for (const [index, name] of p.attributes) gl.bindAttribLocation(program, index, name);
			if (p.feedback) gl.transformFeedbackVaryings(program, p.feedback[0], p.feedback[1]);
			gl.linkProgram(program);
			waiting.push(program);
			if (waiting.length % 10 === 0) await new Promise((done) => setTimeout(done));
		}
		progress.max = programs.length;
		while (waiting.length > 0 && performance.now() - start < LIMIT_MS && !gl.isContextLost()) {
			waiting = waiting.filter((p) => {
				if (!gl.getProgramParameter(p, COMPLETION_STATUS_KHR)) return true;
				gl.getProgramParameter(p, gl.LINK_STATUS); // só ao perguntar é que o navegador guarda o resultado
				return false;
			});
			progress.value = programs.length - waiting.length;
			// Nas próximas visitas está tudo guardado e termina antes de o aviso aparecer
			if (performance.now() - start > 1500 && !label.isConnected) progress.parentElement.append(label);
			await new Promise((done) => setTimeout(done, 50));
		}
		const lose = gl.getExtension('WEBGL_lose_context');
		if (lose) lose.loseContext();
	} catch (error) {
		console.warn('Preparo dos shaders pulado:', error);
	} finally {
		label.remove();
		progress.removeAttribute('value');
		progress.removeAttribute('max');
	}
};
