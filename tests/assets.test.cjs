const { test } = require('node:test');
const assert = require('node:assert/strict');
const { execFileSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { JSDOM } = require('jsdom');

// Render only the templates under test, without touching a running preview.
function fixture(t, sources) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'neuir-assets-'));
  t.after(() => fs.rmSync(dir, { recursive: true, force: true }));
  function write(file, content) {
    const target = path.join(dir, file);
    fs.mkdirSync(path.dirname(target), { recursive: true });
    fs.writeFileSync(target, content);
  }
  for (const source of sources) write(source, fs.readFileSync(source));
  function build() {
    execFileSync('bundle', ['exec', 'jekyll', 'build', '--quiet', '--baseurl', '/lab', '--incremental'], {
      cwd: dir, env: { ...process.env, BUNDLE_GEMFILE: path.resolve('Gemfile') }, stdio: 'pipe',
    });
  }
  return { write, build, read: file => fs.readFileSync(path.join(dir, '_site', file), 'utf8') };
}

test('publication previews use the grid width and broken srcset images fall back only once', t => {
  const site = fixture(t, ['_plugins/images.rb', '_includes/fallback.html']);
  const metadata = { 'images/figure.webp': { width: 1200, height: 600 } };
  for (const width of [320, 640, 960]) {
    metadata[`images/thumbnails/figure-${width}.webp`] = { width, height: width / 2 };
  }
  site.write('_data/image_metadata.json', JSON.stringify(metadata));
  const image = '<div class="citation-image"><img src="/lab/images/figure.webp" {% include fallback.html %}></div>';
  site.write('index.html', `---\n---\n<div class="pub-list">${image}</div>${image}`);
  site.build();
  const dom = new JSDOM(site.read('index.html'), { runScripts: 'dangerously' });
  t.after(() => dom.window.close());
  const [grid, news] = dom.window.document.images;
  assert.match(grid.sizes, /^auto, .*284px$/);
  assert.match(grid.srcset, /\/lab\/images\/thumbnails\/figure-640.webp 640w$/);
  assert.match(news.srcset, /960w$/);
  grid.dispatchEvent(new dom.window.Event('error'));
  assert.equal(grid.srcset, '');
  assert.equal(grid.src, '/lab/images/fallback.svg');
  assert.equal(grid.onerror, null);
});
