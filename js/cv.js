const $ = s => document.querySelector(s);
const el = (tag, props = {}, ...children) => {
  const node = Object.assign(document.createElement(tag), props);
  node.append(...children);
  return node;
};
let lang = 1;            // 0 = Italian, 1 = English (default)
const t = text => Array.isArray(text) ? text[lang] : text;   // a plain text is the same in both languages

function chapter(item) {
  const title = el('h3');
  item.companies.forEach(([name, href], i) => title.append(i ? ' / ' : '', el('a', { href, textContent: name })));
  const text = el('p', { textContent: t(item.text) });
  if (item.link) text.append(' ', el('a', { href: item.link.href, textContent: t(item.link.text) }));
  const node = el('article', { className: 'chapter' },
    el('img', { src: `img/story/${item.image}.svg`, alt: '', width: 400, height: 300 }),
    el('div', {}, el('p', { className: 'years', textContent: t(item.years) }), title,
      el('p', { className: 'role-place', textContent: t(item.role) }), text));
  node.dataset.testid = 'chapter';
  return node;
}

function render() {
  document.documentElement.lang = lang ? 'en' : 'it';
  document.querySelectorAll('[data-t]').forEach(n => { n.textContent = t(CV.ui[n.dataset.t]); });
  document.querySelectorAll('[data-lang]').forEach(b => { b.ariaPressed = +b.dataset.lang === lang; });
  $('#chapters').replaceChildren(...CV.path.map(chapter));
  $('#skills').replaceChildren(...CV.skills.map(group => el('div', {}, el('h3', { textContent: t(group.title) }),
    el('ul', { className: 'pill' }, ...group.items.map(item => el('li', { textContent: t(item) }))))));
  $('#education').replaceChildren(...CV.education.map(item => el('li', { textContent: t(item) })));
}

/** Three covers from the gallery. Without the gallery, for example on a local copy, the text is enough. */
async function showPhotos() {
  try {
    const works = await (await fetch('photo/works.php')).json();
    const chosen = CV.photos.map(folder => works.find(work => work.folder === folder)).filter(Boolean);
    $('#photos').append(...chosen.map(work => el('a', { href: `photo/index.html?work=${work.folder}` },
      el('img', { src: `photo/${work.cover.thumb}`, alt: work.title, loading: 'lazy' }))));
  } catch { /* no covers */ }
}

document.querySelectorAll('[data-lang]').forEach(b => { b.onclick = () => { lang = +b.dataset.lang; render(); }; });
render();
showPhotos();
