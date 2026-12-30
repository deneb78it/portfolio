// Shows the latest run for each mode. Requirement IDs (PAG-02, REP-01...) refer to docs/test-runs.md.
const el = (tag, text = '', props = {}) => Object.assign(document.createElement(tag), { textContent: text }, props);
const dateFormat = new Intl.DateTimeFormat('en-GB', { dateStyle: 'medium', timeStyle: 'short', timeZone: 'Europe/Rome' });

function withTestId(node, id) {
  node.dataset.testid = id;
  return node;
}

function showRun(box, run) {
  const numbers = withTestId(el('p', '', { className: 'numbers' }), 'result');
  numbers.append(el('span', `${run.passed} passed`, { className: run.passed ? 'passed' : '' }), ' · ',
    el('span', `${run.failed} failed`, { className: run.failed ? 'failed' : '' }));
  const details = withTestId(el('p', `${dateFormat.format(new Date(run.started))} (Rome) · ${run.seconds.toFixed(1)} seconds`, { className: 'hint' }), 'details');
  const links = el('p', '', { className: 'actions' });
  links.append(
    withTestId(el('a', 'Open report', { href: `data/${run.folder}/report.html`, target: '_blank', rel: 'noopener' }), 'report'),
    withTestId(el('a', 'View on GitHub', { href: run.url }), 'github'));
  box.replaceChildren(numbers, details, links);
}

async function load(section) {
  const box = section.querySelector('.result');
  try {
    const response = await fetch(`data/${section.dataset.run}.json`, { cache: 'no-store' });
    if (response.status === 404) {
      box.replaceChildren(el('p', 'No runs yet'));
      return;
    }
    if (!response.ok) throw new Error(`HTTP ${response.status}`);
    showRun(box, await response.json());
  } catch {
    box.replaceChildren(el('p', 'The results cannot be loaded. Please try again later.', { className: 'failed' }));
  }
}

const loadResults = () => document.querySelectorAll('[data-run]').forEach(load);
loadResults();

// Run in progress (LIV)
const $ = selector => document.querySelector(selector);
const POLL_RUNNING = 1000, POLL_IDLE = 10000, SILENCE = 3 * 60 * 1000;
const ENDED = ['finished', 'interrupted'];
let live = null;          // last state received
let shown = null;         // the run that this page is showing
let lastEnded = null;     // the last run that ended, to refresh the latest results once
let clock = 0;            // difference between the clock of the server and the one of the visitor
let timer = 0;

const serverNow = () => Date.now() + clock;
const runId = state => `${state.run}-${state.attempt}`;
const isSilent = state => serverNow() - Date.parse(state.updated) > SILENCE;   // LIV-09
const isRunning = state => state !== null && !ENDED.includes(state.phase) && !isSilent(state);

function phaseText(state) {
  if (state.phase === 'finished') return `${state.passed} passed · ${state.failed} failed`;
  if (!isRunning(state)) return 'No more updates';
  if (state.phase === 'preparation') return 'Preparing the environment';
  if (state.phase === 'publication') return 'Publishing the report';
  return `Running test ${state.tests.length} of ${state.total}`;
}

function duration(milliseconds) {
  const seconds = Math.max(0, Math.floor(milliseconds / 1000));
  return `${Math.floor(seconds / 60)}:${String(seconds % 60).padStart(2, '0')}`;
}

function setText(node, text) {   // only real changes, so that screen readers do not repeat the same text
  if (node.textContent !== text) node.textContent = text;
}

function showTime() {
  if (!live || $('#live').hidden) return;
  const running = isRunning(live);
  setText($('#live-phase'), phaseText(live));
  setText($('#title-live'), running ? 'Run in progress' : live.phase === 'finished' ? 'Run finished' : 'Run interrupted');
  setText($('#live-time'), duration((running ? serverNow() : Date.parse(live.updated)) - Date.parse(live.started)));
}

function testRow(test, steps, running) {
  const row = withTestId(el('li'), 'live-test');
  const line = el('div', '', { className: 'test' });
  const status = test.status === 'running' && !running ? 'interrupted' : test.status;
  line.append(el('span', test.name), withTestId(el('strong', status, { className: status }), 'live-status'));
  row.append(line);
  if (test.message) row.append(withTestId(el('p', test.message, { className: 'message failed' }), 'live-message'));
  if (status === 'running' && steps.length) {
    const list = withTestId(el('ol', '', { className: 'steps' }), 'live-steps');
    list.append(...steps.map(step => el('li', step)));
    row.append(list);
  }
  return row;
}

function showLive(state) {
  const running = isRunning(state);
  if (running) shown = runId(state);
  // A visitor who arrives after the end sees only the latest results (LIV-01)
  $('#live').hidden = shown !== runId(state);
  $('#live-mode').replaceChildren(...(state.mode === 'faults'
    ? [el('strong', 'Failures expected', { className: 'label' }), ' With faults: defects are inserted on purpose.']
    : ['Without faults: every test must pass.']));
  $('#live-tests').replaceChildren(...(state.tests ?? []).map(test => testRow(test, state.steps ?? [], running)));
  showTime();
}

async function poll() {
  clearTimeout(timer);
  if (document.hidden) return;
  try {
    const response = await fetch('data/live.json', { cache: 'no-store' });
    if (response.ok) {
      const date = Date.parse(response.headers.get('Date'));
      if (date) clock = date - Date.now();
      const state = await response.json();
      const silent = live !== null && isSilent(state);
      if (!live || silent || runId(state) !== runId(live) || state.updated !== live.updated
          || state.phase !== live.phase || state.sequence !== live.sequence) {
        live = state;
        showLive(state);
      }
      if (ENDED.includes(state.phase) && lastEnded !== runId(state)) {   // LIV-08
        if (lastEnded !== null || shown === runId(state)) loadResults();
        lastEnded = runId(state);
      }
    }
  } catch { /* the site does not answer: the next attempt may work */ }
  clearTimeout(timer);
  timer = setTimeout(poll, isRunning(live) ? POLL_RUNNING : POLL_IDLE);
}

document.addEventListener('visibilitychange', poll);
setInterval(showTime, 1000);
poll();
