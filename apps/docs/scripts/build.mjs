import { access, cp, mkdir, readFile, rm } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';

process.chdir(fileURLToPath(new URL('../', import.meta.url)));
await rm('out', { recursive: true, force: true });
await cp('public', 'out', { recursive: true });
await cp('../../.github/assets', 'out/images', { recursive: true });
await mkdir('out/credits', { recursive: true });
for (const file of ['LICENSE', 'NOTICE']) {
  await cp('../../ThirdParty/OpenBot/' + file, 'out/credits/' + file + '.txt');
}
for (const page of ['index.html', 'docs/index.html', '404.html']) {
  const html = await readFile('out/' + page, 'utf8');
  for (const [, link] of html.matchAll(/(?:src|href|data-image|data-video)="(\/[^"]*)"/g)) {
    const path = link.split('#')[0];
    await access('out' + path + (path.endsWith('/') ? 'index.html' : ''));
  }
}
console.log('Built Still and checked local page links.');
