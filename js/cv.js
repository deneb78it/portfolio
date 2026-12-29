const $ = s => document.querySelector(s);
const el = (tag, text = '') => Object.assign(document.createElement(tag), { textContent: text });
let lang = 1;            // 0 = italiano, 1 = inglese (predefinito)
let filtro = null;       // null = tutte
const t = chiave => CV.ui[chiave][lang];
const nomeTag = tag => lang && CV.tag[tag] ? CV.tag[tag] : tag;

function scheda(e) {
  const a = el('article'), ul = el('ul');
  a.dataset.testid = 'esperienza';
  const meta = el('p', `${e.azienda} | ${e.periodo[lang]}`);
  meta.className = 'meta';
  a.append(el('h3', e.titolo), meta);
  if (e.intro) a.append(el('p', e.intro[lang]));
  ul.append(...e.punti.map(p => el('li', p[lang])));
  a.append(ul);
  return a;
}

function mostra() {
  document.documentElement.lang = lang ? 'en' : 'it';
  document.querySelectorAll('[data-t]').forEach(n => n.textContent = t(n.dataset.t));
  document.querySelectorAll('[data-lang]').forEach(b => b.ariaPressed = +b.dataset.lang === lang);
  $('#profilo').textContent = CV.profilo[lang];
  const scelte = CV.esperienze.filter(e => !filtro || e.tag.includes(filtro));
  $('#esperienze').replaceChildren(...scelte.map(scheda));
  $('#conta').textContent = `${scelte.length} ${t('conta')}`;
  const tags = [null, ...new Set(CV.esperienze.flatMap(e => e.tag))];
  $('#filtri').replaceChildren(...tags.map(tag => {
    const b = el('button', tag ? nomeTag(tag) : t('tutte'));
    b.ariaPressed = tag === filtro;
    b.onclick = () => { filtro = tag; mostra(); };
    return b;
  }));
  $('#formazione').replaceChildren(...CV.formazione.map(f => el('li', f[lang])));
  $('#lingue').textContent = CV.lingue[lang];
}

$('#competenze').append(...CV.competenze.map(c => el('li', c)));
$('#strumenti').append(...CV.strumenti.map(c => el('li', c)));
document.querySelectorAll('[data-lang]').forEach(b => b.onclick = () => { lang = +b.dataset.lang; mostra(); });
mostra();
