// Botão "Atualizar" (net/update_check.gd). Um recarregar comum pode misturar a página nova com
// arquivos velhos guardados pelo navegador (o GitHub Pages deixa guardar por 10 minutos). Aqui
// cada arquivo da versão nova é conferido com o site antes; só depois a página recarrega.
window.gameUpdate = {
	state: '', // '' | 'loading' | 'ready' | 'error'
	done: 0,
	total: 1,
	async download(files) {
		this.state = 'loading';
		this.done = 0;
		this.total = files.length + 1;
		try {
			for (const file of [location.pathname, ...files]) {
				// no-cache = pergunta ao site; o que não mudou volta na hora, sem baixar de novo
				const answer = await fetch(file, { cache: 'no-cache' });
				if (!answer.ok) throw new Error(`${file}: ${answer.status}`);
				await answer.arrayBuffer();
				this.done++;
			}
			this.state = 'ready';
		} catch (error) {
			console.warn('atualização:', error);
			this.state = 'error';
		}
	},
	/** `room`: texto para voltar à sala depois de recarregar ('' = estava no menu). */
	restart(room) {
		if (room) sessionStorage.setItem('gameRoom', JSON.stringify({ room, at: Date.now() }));
		const url = new URL(location.href);
		url.searchParams.delete('sala'); // o convite já foi usado
		history.replaceState(null, '', url);
		location.reload();
	},
	/** Sala guardada pelo `restart`, uma vez só. O servidor guarda o lugar por 90 segundos. */
	takeRoom() {
		const saved = JSON.parse(sessionStorage.getItem('gameRoom') ?? 'null');
		sessionStorage.removeItem('gameRoom');
		return saved && Date.now() - saved.at < 180000 ? saved.room : '';
	},
};
