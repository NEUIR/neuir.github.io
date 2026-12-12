const { test } = require('node:test');
const assert = require('node:assert/strict');
const { execFileSync } = require('node:child_process');
const { createHash } = require('node:crypto');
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

test('news figures describe their content and opt in to animation only without reduced motion', t => {
  const post = '_posts/2026-07-08-modelbest-neu-lab.md';
  const site = fixture(t, ['_includes/figure.html', '_includes/fallback.html']);
  site.write('index.md', fs.readFileSync(post));
  site.build();
  const dom = new JSDOM(site.read('index.html'));
  t.after(() => dom.window.close());
  const { document } = dom.window;
  const animation = document.querySelector('picture source');
  const still = document.querySelector('picture img');
  assert.equal(animation.media, '(prefers-reduced-motion: no-preference)');
  assert.match(animation.srcset, /\/header\.gif$/);
  assert.match(still.src, /\/header-still\.webp$/);
  for (const path of [animation.srcset, still.src]) assert.ok(fs.existsSync(path.slice('/lab/'.length)));
  for (const image of document.images) assert.match(image.alt, /\p{Script=Han}/u);
});

test('compiled CSS, JS modules and the 404 script are fingerprinted across incremental builds', t => {
  const site = fixture(t, [
    '_config.yaml', '_plugins/asset_versions.rb', '_plugins/file.rb', '_includes/styles.html', '_includes/scripts.html',
    'assets/js/site.js', 'assets/js/search.js', '_scripts/site-search.js', '_scripts/search-core.js',
  ]);
  const page = '---\n---\n{% include styles.html %}{% include scripts.html %}';
  site.write('research/index.html', page);
  site.write('404.html', page);
  site.write('_posts/2024-01-01-news.html', page);
  site.write('assets/css/site.scss', '---\n---\n@use "theme";');
  site.write('_styles/theme.scss', 'body { color: blue; }');
  site.write('_scripts/dark-mode.js', 'window.theme = "light";');

  function verify() {
    site.build();
    const urls = {};
    for (const asset of ['assets/css/site.css', 'assets/js/site.js', 'assets/js/search.js', '_scripts/site-search.js']) {
      const version = createHash('sha256').update(site.read(asset)).digest('hex').slice(0, 12);
      urls[asset] = `/lab/${asset}?v=${version}`;
      const html = site.read(asset.startsWith('_scripts') ? '404.html' : 'research/index.html');
      assert.ok(html.includes(urls[asset]), `stale or missing ${urls[asset]}`);
    }
    return urls;
  }

  const initial = verify();
  assert.throws(() => site.read('_scripts/dark-mode.js'), {code: 'ENOENT'});
  site.write('research/index.html', page + '<p>Content update</p>');
  assert.deepEqual(verify(), initial);

  site.write('_styles/theme.scss', 'body { color: green; }');
  site.write('_scripts/dark-mode.js', 'window.theme = "dark";');
  site.write('_scripts/site-search.js', 'window.searchUpdated = true;');
  const updated = verify();
  assert.notEqual(updated['assets/css/site.css'], initial['assets/css/site.css']);
  assert.notEqual(updated['assets/js/site.js'], initial['assets/js/site.js']);
  assert.notEqual(updated['_scripts/site-search.js'], initial['_scripts/site-search.js']);
  assert.equal(updated['assets/js/search.js'], initial['assets/js/search.js']);
});
