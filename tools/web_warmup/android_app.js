// No celular Android o jogo é pelo app: antes de baixar o jogo inteiro no navegador, oferece o
// app. Quem quiser continua no site. No PC e no iPhone (que não tem app) nada aparece.
// O version.json é o mesmo que o app lê para saber se está atualizado (builds.yml).
window.offerAndroidApp = async function () {
	if (!/Android/.test(navigator.userAgent)) return;
	let app;
	try {
		app = await (await fetch('version.json', { cache: 'no-store' })).json();
	} catch (error) {
		return;
	}
	if (!app.apk) return;
	const code = (new URLSearchParams(location.search).get('sala') || '').toUpperCase().replace(/[^A-Z0-9]/g, '').slice(0, 5);
	const box = document.createElement('div');
	box.id = 'app-offer';
	const add = (tag, text, className) => {
		const item = document.createElement(tag);
		item.textContent = text;
		item.className = className || '';
		box.append(item);
		return item;
	};
	const logo = add('img', '');
	logo.src = 'logo.png';
	logo.alt = 'Taco Torto';
	add('p', 'No celular, o Taco Torto é pelo app: mais rápido e em tela cheia.');
	if (code) add('p', `Depois de instalar, abra o app, toque em Jogar, depois em Online, e digite o código ${code}.`, 'code');
	const link = add('a', `Baixar o app (${app.version})`, 'main');
	link.href = app.apk;
	const stay = add('button', 'Continuar no navegador');
	document.body.append(box);
	await new Promise((done) => stay.addEventListener('click', done, { once: true }));
	box.remove();
};
