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
  for (const file of ['scripts/add_paper.rb', 'scripts/add_member.rb', 'scripts/authoring.rb',
    '_plugins/paper_slugs.rb', '_data/ccf.yaml', image]) {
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

test('a manual edit during validation is neither rolled back nor reported as validated', async t => {
  const root = await repository(t);
  for (const code of [1, 0]) {
    await writeFile(path.join(root, 'scripts/validate.sh'),
      `echo '# External edit ${code}' >> _data/citations.yaml\nexit ${code}\n`);
    await assert.rejects(addPaper(root, `Manual edit ${code}`, '--results', 'Keep related notes'), /其他程序修改了/);
    const catalog = await readFile(path.join(root, '_data/citations.yaml'), 'utf8');
    assert.ok(catalog.includes(`# External edit ${code}`));
    const notes = await data(root, '_data/paper-notes.yaml');
    assert.equal(notes[`manual-edit-${code}`].results, 'Keep related notes');
  }
});

test('venue abbreviations resolve to the exact CCF labels and custom venues remain intact', async t => {
  const root = await repository(t);
  const expected = {
    fcs: 'Journal of Frontiers of Computer Science (FCS)',
    'NAACL (Findings)': 'Proceedings of NAACL (Findings)',
    'ACL(Findings)': 'Proceedings of ACL (Findings)',
    'emnlp findings': 'Proceedings of EMNLP (Findings)',
    'KDD D&B': 'Proceedings of KDD (Datasets and Benchmarks Track)',
    'Workshop on IR': 'Workshop on IR',
  };
  await Promise.all(Object.keys(expected).map(venue => addPaper(root, venue, '--venue', venue, '--no-check')));
  const papers = await data(root, '_data/citations.yaml');
  assert.deepEqual(Object.fromEntries(papers.slice(1).map(paper => [paper.title, paper.publisher])), expected);
});

test('arXiv defaults to a preprint without overriding an explicit publication status', async t => {
  const root = await repository(t);
  await addPaper(root, 'Preprint', '--venue', 'arXiv', '--no-check');
  await addPaper(root, 'Report', '--venue', 'arXiv', '--status', 'report', '--no-check');
  const papers = await data(root, '_data/citations.yaml');
  assert.deepEqual(papers.slice(1).map(paper => paper.status), ['preprint', 'report']);
});

test('paper authoring rejects ambiguous image sources without changing the catalog', async t => {
  const root = await repository(t);
  await assert.rejects(addPaper(root, 'Conflicting images', '--image', image, '--no-check'), /只选择一项/);
  assert.equal((await data(root, '_data/citations.yaml')).length, 1);
});

test('CLI validation catches invalid years, contact data and unreachable port numbers', async t => {
  const root = await repository(t);
  const member = (...options) => run('ruby', ['scripts/add_member.rb', '--name', 'New Member',
    '--name-cn', '新成员', '--role', 'ms', '--year', '2026', '--image', image, '--dry-run', ...options], { cwd: root });
  await assert.rejects(member('--year', '0'), /四位数/);
  await assert.rejects(member('--email', 'bad-address'), /联系邮箱/);
  await assert.rejects(member('--homepage', 'https://example.org:65536'), /有效的 HTTP/);
  const { stdout } = await member('--email', 'new@example.org');
  assert.match(stdout, /joined_year: 2026/);
  await assert.rejects(addPaper(root, 'Invalid year', '--year', '22', '--no-check'), /YYYY-MM-DD/);
});

test('the local form reads chunked JSON and rejects invalid arguments before launching a writer', async () => {
  const { stdout } = await run('bundle', ['exec', 'ruby', '-rstringio', '-r./scripts/form', '-e', `
    req = WEBrick::HTTPRequest.new(WEBrick::Config::HTTP)
    json = JSON.generate(kind: 'member', name: '新成员')
    headers = ["POST /api/add HTTP/1.1", "Host: localhost", "Transfer-Encoding: chunked", ""]
    chunks = [json.bytesize.to_s(16), json, "0", "", ""]
    req.parse(StringIO.new((headers + chunks).join("\\r\\n").b))
    body = request_body(req)
    command = add_command(body, nil)
    begin
      add_command(body.merge("name" => "bad\\0name"), nil)
    rescue SiteAuthoring::Error => e
      puts JSON.generate([command.last, e.message])
    end
  `], { cwd: source });
  const [name, error] = JSON.parse(stdout);
  assert.equal(name, '新成员');
  assert.match(error, /无效字符/);
});
