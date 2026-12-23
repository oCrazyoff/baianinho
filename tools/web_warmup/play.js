// Botão "Clique para jogar" depois do carregamento (só na versão Web).
//
// O navegador não deixa um site tocar som antes de a pessoa clicar em alguma coisa. O jogo abre
// por trás desta tela, já pronto, com o som parado; o clique solta o som e mostra o lobby, e a
// música começa do começo.
(function () {
	const contexts = [];
	let waiting = true;
	for (const name of ['AudioContext', 'webkitAudioContext']) {
		const Original = window[name];
		if (!Original) continue;
		window[name] = class extends Original {
			constructor(...args) {
				super(...args);
				contexts.push(this);
				if (waiting) this.suspend().catch(() => {});
			}
		};
	}

	const frame = () => new Promise((done) => requestAnimationFrame(done));

	/** Espera o jogo andar sem travar, mostra o botão e termina no clique. */
	window.askToPlay = async function () {
		const start = performance.now();
		let last = start;
		for (let smooth = 0; smooth < 5 && performance.now() - start < 6000;) {
			await frame();
			const now = performance.now();
			smooth = now - last < 100 ? smooth + 1 : 0;
			last = now;
		}
		const screen = document.getElementById('status');
		const button = document.createElement('button');
		button.id = 'play-button';
		button.textContent = matchMedia('(pointer: coarse)').matches ? 'Toque para jogar' : 'Clique para jogar';
		document.getElementById('status-progress').remove();
		document.getElementById('status-text').replaceWith(button);
		button.focus({ preventScroll: true }); // Enter e espaço também valem
		await new Promise((done) => screen.addEventListener('click', () => {
			waiting = false;
			for (const context of contexts) context.resume().catch(() => {}); // tem de ser dentro do clique
			done();
		}, { once: true }));
		document.getElementById('canvas').focus();
	};
})();
