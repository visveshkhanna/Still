const buttons = [...document.querySelectorAll('#choices button')];
const image = document.querySelector('#scene');
let current = 0;
function show(index) {
  current = (index + buttons.length) % buttons.length;
  const item = buttons[current];
  image.src = item.dataset.image;
  image.alt = item.dataset.alt;
  document.querySelector('#caption').textContent = item.textContent;
  document.querySelector('#position').textContent =
    [current + 1, buttons.length].map(n => String(n).padStart(2, '0')).join(' / ');
  buttons.forEach(button => button.setAttribute('aria-pressed', String(button === item)));
}
buttons.forEach((button, index) => button.addEventListener('click', () => show(index)));
document.querySelector('#prev').addEventListener('click', () => show(current - 1));
document.querySelector('#next').addEventListener('click', () => show(current + 1));
