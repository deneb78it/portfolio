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

document.querySelectorAll('[data-run]').forEach(load);
