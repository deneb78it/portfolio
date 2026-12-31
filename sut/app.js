const $ = s => document.querySelector(s);
const el = (tag, text, className = '') => Object.assign(document.createElement(tag), { textContent: text, className });
const number = new Intl.NumberFormat('en-GB', { minimumFractionDigits: 2, maximumFractionDigits: 2 });
const eur = value => `${number.format(value)} EUR`;
const capital = text => text[0].toUpperCase() + text.slice(1);
const MONTHS = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

const view = { page: 1, sort: 'date', direction: 'desc' };
let lastRequest = 0;   // only the newest list request may update the table
let noticeTimer;

async function api(action, { body, params = {} } = {}) {
  const response = await fetch(`api/index.php/${action}?${new URLSearchParams(params)}`, body && {
    method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body),
  });
  const data = await response.json().catch(() => null);
  if (!response.ok || !data) throw new Error(data?.error?.message ?? 'The service is not available. Please try again.');
  return data;
}

function notify(text) {
  clearTimeout(noticeTimer);
  $('#notice').textContent = text;
  noticeTimer = setTimeout(() => { $('#notice').textContent = ''; }, 4000);
}

function formatDate(date) {   // "2026-12-15 14:03:00" -> "15 Dec 2026, 14:03"
  const [day, time] = date.split(' ');
  const [y, m, d] = day.split('-');
  return `${d} ${MONTHS[m - 1].slice(0, 3)} ${y}, ${time.slice(0, 5)}`;
}

function showState(s) {
  $('#limit-current').textContent = eur(s.limit.current);
  $('#total').textContent = eur(s.total);
  $('#balance').textContent = eur(s.balance);
  $('#status').textContent = capital(s.card.status);
  $('#status').dataset.status = s.card.status;

  const [year, month] = s.period.from.split('-');
  $('#month').textContent = `Expenses of ${MONTHS[month - 1]} ${year}`;
  for (const name of ['from', 'to']) {
    const input = $('#filters').elements[name];
    input.min = s.period.from;
    input.max = s.period.to;
  }
  $('#generate').disabled = !s.generation.enabled;
  $('#generate-reason').hidden = s.generation.enabled;
  $('#generate-reason').textContent = s.generation.enabled ? '' : `You cannot add expenses. ${s.generation.reason}`;

  $('#card-number').textContent = s.card.masked_number;
  $('#holder').textContent = s.card.holder;
  $('#token').textContent = s.card.token;
  $('#limit-range').textContent = `Between ${eur(s.limit.min)} and ${eur(s.limit.max)}, and not lower than the total expenses.`;
  const blocked = s.card.status === 'blocked';
  $('#limit-form').elements.limit.disabled = $('#limit-save').disabled = $('#restore').disabled = blocked;   // LIM-09
  $('#limit-blocked').hidden = !blocked;
  if (blocked) $('#limit-error').textContent = '';
  $('#block-form').hidden = blocked;
  $('#unblock-form').hidden = !blocked;
  $('#blocked-reason').textContent = blocked ? s.card.status_reason : '';

  document.body.classList.toggle('fault', s.fault);
  $('#fault-icon').hidden = !s.fault;
  $('#fault').ariaPressed = s.fault;
  $('#fault').textContent = s.fault ? 'Remove faults' : 'Insert faults';
}

async function loadExpenses() {
  const request = ++lastRequest;
  const filters = Object.fromEntries(new FormData($('#filters')));
  try {
    const list = await api('expenses', { params: { ...view, ...filters } });
    if (request !== lastRequest) return;
    view.page = list.page;
    $('#filter-error').textContent = '';
    $('#rows').replaceChildren(...list.items.map(item => {
      const row = el('tr');
      row.dataset.testid = 'expense';
      row.append(el('td', item.merchant), el('td', formatDate(item.date)), el('td', number.format(item.amount), 'number'),
        el('td', item.currency), el('td', number.format(item.value_eur), 'number'));
      return row;
    }));
    $('#empty').hidden = list.count > 0;
    $('#page').textContent = `Page ${list.page} of ${list.pages}`;
    $('#previous').disabled = list.page === 1;
    $('#next').disabled = list.page === list.pages;
    document.querySelectorAll('th').forEach(th => {
      if (th.dataset.sort === view.sort) th.ariaSort = view.direction === 'asc' ? 'ascending' : 'descending';
      else th.removeAttribute('aria-sort');
    });
  } catch (error) {
    if (request === lastRequest) $('#filter-error').textContent = error.message;
  }
}

// Sends a change, then refreshes the page. Returns null if the change is rejected.
async function send(action, body, { button, error, done } = {}) {
  if (error) $(error).textContent = '';
  if (button) button.disabled = true;
  try {
    const state = await api(action, { body });
    if (button) button.disabled = false;
    showState(state);
    await loadExpenses();
    if (done) notify(typeof done === 'function' ? done(state) : done);
    return state;
  } catch (problem) {
    if (button) button.disabled = false;
    if (error) $(error).textContent = problem.message;
    else notify(problem.message);
    return null;
  }
}

function onSubmit(form, action, field, done) {
  $(form).addEventListener('submit', async event => {
    event.preventDefault();
    const input = event.target.elements[field];
    const saved = await send(action, { [field]: input.value }, { button: event.submitter, error: `#${action}-error`, done });
    if (saved) input.value = '';
  });
}
onSubmit('#limit-form', 'limit', 'limit', 'Limit changed.');
onSubmit('#block-form', 'block', 'reason', 'Card blocked.');
onSubmit('#unblock-form', 'unblock', 'reason', 'Card unblocked.');

$('#restore').onclick = e => send('restore-limit', {}, { button: e.target, error: '#limit-error', done: 'Maximum limit restored.' });
$('#generate').onclick = e => send('generate', {}, { button: e.target, done: s => `${s.added} ${s.added === 1 ? 'expense' : 'expenses'} added.` });

$('#fault').onclick = async e => {
  const state = await send('fault', { enabled: e.target.ariaPressed !== 'true' }, { button: e.target });
  if (state?.fault) $('#fault-dialog').showModal();
  else if (state) notify('Faults removed.');
};

$('#reset').onclick = () => {
  $('#reset-dialog').returnValue = '';
  $('#reset-dialog').showModal();
};
$('#reset-dialog').onclose = async () => {
  if ($('#reset-dialog').returnValue !== 'confirm') return;
  Object.assign(view, { page: 1, sort: 'date', direction: 'desc' });
  document.querySelectorAll('form').forEach(form => form.reset());
  document.querySelectorAll('.error').forEach(error => { error.textContent = ''; });
  await send('reset', {}, { button: $('#reset'), done: 'Data reset.' });
};

document.querySelectorAll('th').forEach(th => th.querySelector('button').onclick = () => {
  const same = view.sort === th.dataset.sort;
  Object.assign(view, { page: 1, sort: th.dataset.sort, direction: same && view.direction === 'asc' ? 'desc' : 'asc' });
  loadExpenses();
});
$('#previous').onclick = () => { view.page--; loadExpenses(); };
$('#next').onclick = () => { view.page++; loadExpenses(); };

let filterTimer;
function filtersChanged() {
  clearTimeout(filterTimer);
  filterTimer = setTimeout(() => { view.page = 1; loadExpenses(); }, 200);
}
$('#filters').addEventListener('input', filtersChanged);
$('#filters').addEventListener('reset', filtersChanged);   // the timer runs after the fields are cleared
$('#filters').addEventListener('submit', event => event.preventDefault());

const tabs = [...document.querySelectorAll('[role=tab]')];
function selectTab(tab) {
  tabs.forEach(other => {
    other.ariaSelected = other === tab;
    other.tabIndex = other === tab ? 0 : -1;
    $(`#${other.getAttribute('aria-controls')}`).hidden = other !== tab;
  });
}
tabs.forEach((tab, i) => {
  tab.onclick = () => selectTab(tab);
  tab.onkeydown = event => {
    if (!['ArrowLeft', 'ArrowRight'].includes(event.key)) return;
    const next = tabs[(i + 1) % tabs.length];   // two tabs: both arrows go to the other one
    selectTab(next);
    next.focus();
  };
});

(async () => {
  try {
    showState(await api('state'));   // first: it creates the visitor's session
    await loadExpenses();
  } catch (error) {
    notify(error.message);
  }
})();
