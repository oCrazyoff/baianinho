// Mantém o jogo andando com a aba escondida (alt tab), só durante o online.
//
// A Godot anda a cada requestAnimationFrame, e o navegador para de chamar isso em aba
// escondida: a partida travava para a sala inteira se quem a criou trocasse de janela.
// Aqui, com a aba escondida, quem chama é um Worker, que o navegador não desacelera.
// No celular o sistema congela a página inteira; aí o jogo se atualiza quando a pessoa volta.
(function () {
	const EVERY_MS = 50; // 20 vezes por segundo bastam para a física acompanhar
	const realRequest = window.requestAnimationFrame.bind(window);
	const realCancel = window.cancelAnimationFrame.bind(window);
	const pending = new Map(); // id -> { callback, handle }
	let nextId = 1;
	let awake = false;
	let worker = null;

	window.requestAnimationFrame = function (callback) {
		const id = nextId++;
		const handle = realRequest((time) => {
			if (pending.delete(id)) callback(time);
		});
		pending.set(id, { callback, handle });
		return id;
	};
	window.cancelAnimationFrame = function (id) {
		const item = pending.get(id);
		if (item) realCancel(item.handle);
		pending.delete(id);
	};

	function runFrame() {
		const now = [...pending.values()];
		pending.clear();
		for (const item of now) realCancel(item.handle);
		for (const item of now) item.callback(performance.now());
	}

	function update() {
		const needed = awake && document.hidden;
		if (needed && !worker) {
			// Só pede o próximo depois de terminar este, para não acumular
			const code = `onmessage = () => setTimeout(() => postMessage(0), ${EVERY_MS})`;
			const url = URL.createObjectURL(new Blob([code], { type: 'text/javascript' }));
			worker = new Worker(url);
			URL.revokeObjectURL(url);
			const mine = worker;
			worker.onmessage = () => {
				if (worker !== mine) return;
				try {
					runFrame();
				} finally {
					if (worker === mine) mine.postMessage(0);
				}
			};
			worker.postMessage(0);
		} else if (!needed && worker) {
			worker.terminate();
			worker = null;
		}
	}

	document.addEventListener('visibilitychange', update);
	/** O jogo liga ao entrar numa sala e desliga ao sair. */
	window.keepGameAwake = function (on) {
		awake = on;
		update();
	};
})();
