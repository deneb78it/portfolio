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

// Run in progress (LIV) and start of a run (STA)
const $ = selector => document.querySelector(selector);
const POLL_RUNNING = 1000, POLL_IDLE = 10000, SILENCE = 3 * 60 * 1000, LATE = 10 * 60 * 1000;
const ENDED = ['finished', 'interrupted'];
const ACTIONS_URL = 'https://github.com/deneb78it/portfolio/actions/workflows/tests.yml';
const timeFormat = new Intl.DateTimeFormat('en-GB', { timeStyle: 'short', timeZone: 'Europe/Rome' });
const dayFormat = new Intl.DateTimeFormat('en-GB', { dateStyle: 'medium', timeZone: 'Europe/Rome' });
let live = null;          // last state received
let start = null;         // last start from the page
let shown = null;         // the run that this page is showing
let drawn = '';           // what the box is showing, to draw it again only when it changes
let lastEnded = null;     // the last run that ended, to refresh the latest results once
let ready = false;        // true after the first answer of the site
let sending = false;      // true while a start is being requested
let clock = 0;            // difference between the clock of the server and the one of the visitor
let timer = 0;

const serverNow = () => Date.now() + clock;
const runId = state => `${state.run}-${state.attempt}`;
const isSilent = state => serverNow() - Date.parse(state.updated) > SILENCE;   // LIV-09
const isRunning = state => state !== null && !ENDED.includes(state.phase) && !isSilent(state);

/** The run started from the page, until the runner sends its first update. "late" after 3 minutes (STA-09). */
function waitingRun() {
  if (!start?.queued || isRunning(live) || start.after !== (live ? runId(live) : '')) return null;
  const elapsed = serverNow() - Date.parse(start.requested);
  if (elapsed > LATE) return null;
  return { phase: elapsed > SILENCE ? 'late' : 'queued', mode: start.mode, started: start.requested };
}

function phaseText(state) {
  if (state.phase === 'queued') return 'Waiting for GitHub';
  if (state.phase === 'late') return 'The run has not started yet';
  if (state.phase === 'finished') return `${state.passed} passed · ${state.failed} failed`;
  if (!isRunning(state)) return 'No more updates';
  if (state.phase === 'preparation') return 'Preparing the environment';
  if (state.phase === 'publication') return 'Publishing the report';
  return `Running test ${state.tests.length} of ${state.total}`;
}

function titleText(state) {
  if (state.phase === 'late') return 'Run not started';
  if (state.phase === 'queued' || isRunning(state)) return 'Run in progress';
  return state.phase === 'finished' ? 'Run finished' : 'Run interrupted';
}

function duration(milliseconds) {
  const seconds = Math.max(0, Math.floor(milliseconds / 1000));
  return `${Math.floor(seconds / 60)}:${String(seconds % 60).padStart(2, '0')}`;
}

function setText(node, text) {   // only real changes, so that screen readers do not repeat the same text
  if (node.textContent !== text) node.textContent = text;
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

function drawRun(state, running) {
  $('#live-mode').replaceChildren(...(state.mode === 'faults'
    ? [el('strong', 'Failures expected', { className: 'label' }), ' With faults: defects are inserted on purpose.']
    : ['Without faults: every test must pass.']));
  if (state.phase === 'late') {
    $('#live-mode').append(' ', withTestId(el('a', 'View on GitHub Actions', { href: ACTIONS_URL }), 'live-github'));
  }
  $('#live-tests').replaceChildren(...(state.tests ?? []).map(test => testRow(test, state.steps ?? [], running)));
}

function showLive() {
  const waiting = waitingRun();
  const state = waiting ?? live;
  const running = isRunning(live);
  if (waiting) shown = null;
  else if (running) shown = runId(live);
  // A visitor who arrives after the end sees only the latest results (LIV-01)
  $('#live').hidden = !waiting && (live === null || shown !== runId(live));
  if (state === null) return;
  const key = JSON.stringify(waiting ? [state.phase, state.started] : [runId(live), live.phase, live.sequence, live.updated, running]);
  if (key !== drawn) {
    drawn = key;
    drawRun(state, running);
  }
  setText($('#live-phase'), phaseText(state));
  setText($('#title-live'), titleText(state));
  setText($('#live-time'), duration((waiting || running ? serverNow() : Date.parse(state.updated)) - Date.parse(state.started)));
}

function nextText(next) {   // the day only when it is not today (STA-07)
  const day = dayFormat.format(next) === dayFormat.format(serverNow()) ? '' : `${dayFormat.format(next)}, `;
  return `Next run available at ${day}${timeFormat.format(next)} (Rome)`;
}

function showStart() {
  const busy = isRunning(live) || waitingRun()?.phase === 'queued';
  const next = start ? Date.parse(start.next) : 0;
  const limited = serverNow() < next;
  document.querySelectorAll('[data-start]').forEach(button => { button.disabled = !ready || sending || busy || limited; });
  setText($('#start-next'), limited && !busy ? nextText(next) : '');
}

function refresh() {
  showLive();
  showStart();
}

async function read(name) {   // null if the file does not exist yet
  const response = await fetch(`data/${name}.json`, { cache: 'no-store' });
  const date = Date.parse(response.headers.get('Date'));
  if (date) clock = date - Date.now();
  if (response.status === 404) return null;
  if (!response.ok) throw new Error(`HTTP ${response.status}`);
  return response.json();
}

async function poll() {
  clearTimeout(timer);
  if (document.hidden) return;
  try {
    // During a run nobody can start another one, so start.json does not change
    const [newLive, newStart] = await Promise.all([read('live'), ready && isRunning(live) ? start : read('start')]);
    live = newLive;
    start = newStart;
    ready = true;
    refresh();
    if (live && ENDED.includes(live.phase) && lastEnded !== runId(live)) {   // LIV-08
      if (lastEnded !== null || shown === runId(live)) loadResults();
      lastEnded = runId(live);
    }
  } catch { /* the site does not answer: the next attempt may work */ }
  clearTimeout(timer);
  timer = setTimeout(poll, isRunning(live) || waitingRun() ? POLL_RUNNING : POLL_IDLE);
}

async function startRun(mode) {
  sending = true;
  setText($('#start-error'), '');
  showStart();
  try {
    const response = await fetch('start.php', {
      method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ mode }) });
    // 409 and 429: another visitor was faster, and the page is about to show it
    if (!response.ok && ![409, 429].includes(response.status)) throw new Error(`HTTP ${response.status}`);
  } catch {
    setText($('#start-error'), 'The run could not be started. Please try again later.');   // STA-08
  }
  await poll();
  sending = false;
  showStart();
}

document.querySelectorAll('[data-start]').forEach(button => button.addEventListener('click', () => startRun(button.dataset.start)));
document.addEventListener('visibilitychange', poll);
setInterval(refresh, 1000);
poll();
