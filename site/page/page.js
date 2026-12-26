// Tudo aqui é conforto: sem este arquivo a página inteira continua legível.
{
	const calm = matchMedia('(prefers-reduced-motion: reduce)').matches;

	// Abas das cartas, também com as setas do teclado
	const tabs = [...document.querySelectorAll('[role=tab]')];
	const open = (tab) => {
		for (const t of tabs) {
			const on = t === tab;
			t.setAttribute('aria-selected', on);
			t.tabIndex = on ? 0 : -1;
			document.getElementById(t.getAttribute('aria-controls')).hidden = !on;
		}
	};
	for (const [i, tab] of tabs.entries()) {
		tab.addEventListener('click', () => open(tab));
		tab.addEventListener('keydown', (event) => {
			const step = { ArrowRight: 1, ArrowLeft: -1 }[event.key];
			if (!step) return;
			const next = tabs[(i + step + tabs.length) % tabs.length];
			open(next);
			next.focus();
		});
	}
	if (tabs.length) open(tabs[0]);

	// Os vídeos curtos só andam enquanto estão à vista
	const back = document.querySelector('.back');
	const clips = [back, ...document.querySelectorAll('[data-clip]')];
	if (calm) {
		back.pause();
		back.removeAttribute('autoplay');
		for (const clip of clips.slice(1)) clip.controls = true;
	} else {
		const watch = new IntersectionObserver((entries) => {
			for (const { target, isIntersecting } of entries) isIntersecting ? target.play().catch(() => {}) : target.pause();
		}, { threshold: 0.25 });
		for (const clip of clips) watch.observe(clip);
	}

	// Pular para uma parte do vídeo
	const trailer = document.getElementById('trailer');
	document.getElementById('chapters').addEventListener('click', (event) => {
		const button = event.target.closest('button');
		if (!button) return;
		const go = () => { trailer.currentTime = Number(button.dataset.at); };
		trailer.readyState ? go() : trailer.addEventListener('loadedmetadata', go, { once: true });
		trailer.play().catch(() => {});
	});
}
