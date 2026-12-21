const buttons = [...document.querySelectorAll('#choices button')];
const image = document.querySelector('#scene');
const video = document.querySelector('#animation');
const motion = document.querySelector('#motion');
const reduced = matchMedia('(prefers-reduced-motion: reduce)');
let current = 0;
let inView = false;
let enabled = !reduced.matches;
video.muted = true;

function label(playing) {
  motion.textContent = playing ? 'Ⅱ' : '▶';
  motion.setAttribute('aria-label', playing ? 'Pause animation' : 'Play animation');
}

function syncPlayback() {
  if (!inView || document.hidden || !enabled) {
    video.pause();
    return;
  }
  if (!video.hasAttribute('src')) video.src = buttons[current].dataset.video;
  video.play().catch(error => {
    // A switch can interrupt a pending play. Preserve the next clip's playback.
    if (error.name === 'NotAllowedError') {
      enabled = false;
      label(false);
    }
  });
}

function show(index) {
  current = (index + buttons.length) % buttons.length;
  const item = buttons[current];
  video.pause();
  video.classList.remove('ready');
  video.removeAttribute('src');
  video.load();
  motion.hidden = false;
  image.src = item.dataset.image;
  image.alt = item.dataset.alt;
  document.querySelector('#caption').textContent = item.textContent;
  document.querySelector('#position').textContent =
    [current + 1, buttons.length].map(n => String(n).padStart(2, '0')).join(' / ');
  buttons.forEach(button => button.setAttribute('aria-pressed', String(button === item)));
  syncPlayback();
}

video.addEventListener('playing', () => {
  video.classList.add('ready');
  label(true);
});
video.addEventListener('pause', () => label(false));
video.addEventListener('error', () => {
  video.classList.remove('ready');
  motion.hidden = true;
});
motion.addEventListener('click', () => {
  enabled = video.paused;
  syncPlayback();
});
reduced.addEventListener('change', () => {
  enabled = !reduced.matches;
  syncPlayback();
});
document.addEventListener('visibilitychange', syncPlayback);
buttons.forEach((button, index) => button.addEventListener('click', () => show(index)));
document.querySelector('#prev').addEventListener('click', () => show(current - 1));
document.querySelector('#next').addEventListener('click', () => show(current + 1));
motion.hidden = false;
new IntersectionObserver(([entry]) => {
  inView = entry.isIntersecting;
  syncPlayback();
}).observe(video);
