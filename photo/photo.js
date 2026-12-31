// Photo gallery. Requirement IDs (GAL-01, WRK-02...) refer to docs/photo.md.
// Filters and works are normal links (?category=..., ?work=...), so the address can be shared and Back works (WRK-03).
const $ = selector => document.querySelector(selector);
const el = (tag, props = {}, ...children) => {
  const node = Object.assign(document.createElement(tag), props);
  node.append(...children);
  return node;
};
const query = new URLSearchParams(location.search);
const viewer = $('#viewer');
let photos = [];     // the photos in the viewer
let title = '';
let position = 0;

function showPhoto(index) {
  position = (index + photos.length) % photos.length;
  const image = $('#viewer-photo');
  image.src = photos[position].src;
  image.alt = `${title}, photo ${position + 1} of ${photos.length}`;
  $('#viewer-count').textContent = photos.length > 1 ? `${position + 1} / ${photos.length}` : '';
  for (const near of [position + 1, position - 1]) {   // ready for the next click
    new Image().src = photos[(near + photos.length) % photos.length].src;
  }
}

function openViewer(newTitle, newPhotos, index) {
  title = newTitle;
  photos = newPhotos;
  $('#viewer-previous').hidden = $('#viewer-next').hidden = photos.length < 2;
  showPhoto(index);
  viewer.showModal();   // Esc closes it (VIE-03)
}

function showWorks(works) {
  const selected = query.get('category');
  const categories = [...new Set(works.flatMap(work => work.categories))];   // GAL-04
  $('#categories').append(...[null, ...categories].map(name => {
    const link = el('a', { href: name ? `?category=${encodeURIComponent(name)}` : 'index.html', textContent: name ?? 'All' });
    if (name === selected) link.setAttribute('aria-current', 'page');
    return link;
  }));
  const visible = works.filter(work => !selected || work.categories.includes(selected));
  $('#message').textContent = visible.length ? '' : 'No works in this category.';
  $('#works').append(...visible.map(work => {
    const link = el('a', { href: `?work=${work.folder}` },
      el('img', { src: work.cover.thumb, alt: '', loading: 'lazy' }), el('span', { textContent: work.title }));
    link.dataset.testid = 'work';
    if (work.count === 1) {   // WRK-02
      link.addEventListener('click', event => {
        event.preventDefault();
        openViewer(work.title, [work.cover], 0);
      });
    }
    return link;
  }));
}

function showWork(work) {
  document.title = `${work.title} · Massimo Santo Photography`;
  $('#title').textContent = work.title;
  $('#message').textContent = '';
  $('#photos').append(...work.photos.map((photo, index) => {
    const button = el('button', { type: 'button', onclick: () => openViewer(work.title, work.photos, index) },
      el('img', { src: photo.thumb, alt: `${work.title}, photo ${index + 1}`, width: photo.width, height: photo.height, loading: 'lazy' }));
    button.dataset.testid = 'photo';
    button.style.setProperty('--ratio', photo.width / photo.height);
    return button;
  }));
}

async function load() {
  const work = query.get('work');
  $('#back').hidden = !work;
  try {
    const response = await fetch(work ? `works.php?work=${encodeURIComponent(work)}` : 'works.php');
    if (work && response.status === 404) {
      $('#message').textContent = 'This work does not exist.';
      return;
    }
    if (!response.ok) throw new Error(`HTTP ${response.status}`);
    (work ? showWork : showWorks)(await response.json());
  } catch {
    $('#message').textContent = 'The photos cannot be loaded. Please try again later.';   // GAL-05
  }
}

$('#viewer-previous').addEventListener('click', () => showPhoto(position - 1));
$('#viewer-next').addEventListener('click', () => showPhoto(position + 1));
$('#viewer-close').addEventListener('click', () => viewer.close());
viewer.addEventListener('click', event => { if (event.target === viewer) viewer.close(); });
viewer.addEventListener('keydown', event => {
  if (event.key === 'ArrowLeft') showPhoto(position - 1);
  if (event.key === 'ArrowRight') showPhoto(position + 1);
});
// Swipe with one finger: with two, the visitor is zooming (VIE-02)
let touch = null;
viewer.addEventListener('touchstart', event => {
  touch = event.touches.length === 1 ? { x: event.touches[0].clientX, y: event.touches[0].clientY } : null;
}, { passive: true });
viewer.addEventListener('touchend', event => {
  if (!touch || (window.visualViewport?.scale ?? 1) > 1.01) return;
  const x = event.changedTouches[0].clientX - touch.x, y = event.changedTouches[0].clientY - touch.y;
  touch = null;
  if (Math.abs(x) > 50 && Math.abs(x) > 2 * Math.abs(y)) showPhoto(position + (x < 0 ? 1 : -1));
});
load();
