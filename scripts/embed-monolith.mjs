import { readFile, writeFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import { dirname, resolve } from 'node:path';

const scriptsDirectory = dirname(fileURLToPath(import.meta.url));
const repositoryRoot = resolve(scriptsDirectory, '..');
const indexPath = resolve(repositoryRoot, 'website/index.html');
const diagramPath = resolve(repositoryRoot, 'website/assets/monolith-diagram.html');
const startMarker = '<!-- MONOLITH_DIAGRAM_SOURCE_START -->';
const endMarker = '<!-- MONOLITH_DIAGRAM_SOURCE_END -->';

const [index, diagram] = await Promise.all([
  readFile(indexPath, 'utf8'),
  readFile(diagramPath, 'utf8')
]);
const start = index.indexOf(startMarker);
const end = index.indexOf(endMarker);
if (start < 0 || end < 0 || end <= start) {
  throw new Error('Monolith diagram source markers are missing or out of order in website/index.html.');
}

const generatedBlock = startMarker + '\n' + diagram.trim() + '\n' + endMarker;
const currentBlock = index.slice(start, end + endMarker.length);
if (process.argv.includes('--check')) {
  if (currentBlock !== generatedBlock) {
    throw new Error('website/index.html is out of sync with website/assets/monolith-diagram.html. Run node scripts/embed-monolith.mjs.');
  }
  process.stdout.write('Monolith diagram embed is up to date.\n');
} else {
  const updatedIndex = index.slice(0, start) + generatedBlock + index.slice(end + endMarker.length);
  await writeFile(indexPath, updatedIndex, 'utf8');
  process.stdout.write('Embedded monolith diagram in website/index.html.\n');
}
