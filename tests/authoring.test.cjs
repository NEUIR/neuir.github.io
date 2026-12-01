const { test } = require('node:test');
const assert = require('node:assert/strict');
const { execFile } = require('node:child_process');
const { cp, mkdir, mkdtemp, readFile, rm, writeFile } = require('node:fs/promises');
const { tmpdir } = require('node:os');
const path = require('node:path');
const { promisify } = require('node:util');

const run = promisify(execFile);
const source = path.resolve(__dirname, '..');
const image = 'images/favicon-32.png';

async function repository(t) {
  const root = await mkdtemp(path.join(tmpdir(), 'neuir-authoring-test-'));
  t.after(() => rm(root, { recursive: true, force: true }));
  for (const folder of ['scripts', '_plugins', '_data', 'images']) {
    await mkdir(path.join(root, folder));
  }
  for (const file of ['scripts/add_paper.rb', 'scripts/authoring.rb', '_plugins/paper_slugs.rb', image]) {
    await cp(path.join(source, file), path.join(root, file));
  }
  await writeFile(path.join(root, '_data/citations.yaml'), "- title: Existing paper\n  slug: existing-paper\n");
  await writeFile(path.join(root, '_data/paper-notes.yaml'), 'existing-paper:\n  background: Existing note\n');
  await writeFile(path.join(root, '_data/image_metadata.json'), JSON.stringify({ [image]: { width: 32, height: 32 } }));
  return root;
}

function addPaper(root, title, ...options) {
  return run('ruby', ['scripts/add_paper.rb', '--title', title, '--authors', 'Example Author',
    '--venue', 'ACL', '--year', '2026', '--link', 'https://example.org/paper', '--image-asset', image,
    ...options], { cwd: root });
}

async function data(root, file) {
  const result = await run('ruby', ['-ryaml', '-rjson', '-e',
    'puts JSON.generate(YAML.safe_load_file(ARGV.fetch(0)))', file], { cwd: root });
  return JSON.parse(result.stdout);
}

test('multiline and partial notes survive concurrent authoring with distinct stable slugs', async t => {
  const root = await repository(t);
  await Promise.all([
    addPaper(root, 'Test: Writing', '--no-check', '--abstract', 'First paragraph.\n\nSecond paragraph.',
      '--background', 'Background includes a | separator.'),
    addPaper(root, 'Test - Writing', '--no-check', '--results', 'One result.'),
  ]);
  const papers = await data(root, '_data/citations.yaml');
  const notes = await data(root, '_data/paper-notes.yaml');
  const first = papers.find(paper => paper.title === 'Test: Writing');
  const second = papers.find(paper => paper.title === 'Test - Writing');
  assert.deepEqual(new Set([first.slug, second.slug]), new Set(['test-writing', 'test-writing-2']));
  assert.equal(first.abstract, 'First paragraph.\n\nSecond paragraph.');
  assert.deepEqual(notes[first.slug], { background: 'Background includes a | separator.' });
  assert.deepEqual(notes[second.slug], { results: 'One result.' });
  assert.deepEqual(notes['existing-paper'], { background: 'Existing note' });
});

test('a failed production check restores the citation and reading notes', async t => {
  const root = await repository(t);
  const files = ['_data/citations.yaml', '_data/paper-notes.yaml'];
  const original = await Promise.all(files.map(file => readFile(path.join(root, file), 'utf8')));
  await writeFile(path.join(root, 'scripts/validate.sh'), '#!/usr/bin/env bash\nexit 1\n');
  await assert.rejects(addPaper(root, 'Rollback check', '--results', 'Should not remain'), /已撤销本次写入/);
  const after = await Promise.all(files.map(file => readFile(path.join(root, file), 'utf8')));
  assert.deepEqual(after, original);
});
