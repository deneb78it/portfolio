const $ = s => document.querySelector(s);
const el = (tag, text = '') => Object.assign(document.createElement(tag), { textContent: text });
let lang = 1;            // 0 = Italian, 1 = English (default)
let filter = null;       // null = all
const t = key => CV.ui[key][lang];
const tagName = tag => lang ? tag : CV.tagsInItalian[tag] ?? tag;

function jobCard(job) {
  const card = el('article'), list = el('ul');
  card.dataset.testid = 'job';
  const meta = el('p', `${job.company} | ${job.period[lang]}`);
  meta.className = 'meta';
  card.append(el('h3', job.title), meta);
  if (job.intro) card.append(el('p', job.intro[lang]));
  list.append(...job.points.map(point => el('li', point[lang])));
  card.append(list);
  return card;
}

function render() {
  document.documentElement.lang = lang ? 'en' : 'it';
  document.querySelectorAll('[data-t]').forEach(n => n.textContent = t(n.dataset.t));
  document.querySelectorAll('[data-lang]').forEach(b => b.ariaPressed = +b.dataset.lang === lang);
  $('#profile').textContent = CV.profile[lang];
  $('#demo-intro').textContent = CV.demo.intro[lang];
  $('#demo-steps').replaceChildren(...CV.demo.steps.map(step => el('li', step[lang])));
  const jobs = CV.jobs.filter(job => !filter || job.tags.includes(filter));
  $('#jobs').replaceChildren(...jobs.map(jobCard));
  $('#count').textContent = `${jobs.length} ${t('count')}`;
  const tags = [null, ...new Set(CV.jobs.flatMap(job => job.tags))];
  $('#filters').replaceChildren(...tags.map(tag => {
    const b = el('button', tag ? tagName(tag) : t('all'));
    b.ariaPressed = tag === filter;
    b.onclick = () => { filter = tag; render(); };
    return b;
  }));
  $('#education').replaceChildren(...CV.education.map(item => el('li', item[lang])));
  $('#languages').textContent = CV.languages[lang];
}

$('#skills').append(...CV.skills.map(skill => el('li', skill)));
$('#tools').append(...CV.tools.map(tool => el('li', tool)));
document.querySelectorAll('[data-lang]').forEach(b => b.onclick = () => { lang = +b.dataset.lang; render(); });
render();
