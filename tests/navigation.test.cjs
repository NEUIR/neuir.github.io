const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const { JSDOM } = require('jsdom');

async function setup(t) {
  const dom = new JSDOM(`
    <header style="position:sticky">
      <a href="/">首页</a>
      <button class="nav-toggle" aria-expanded="false"></button>
      <nav id="primary-navigation"><a href="#main">论文发表</a></nav>
    </header>
    <main id="main" tabindex="-1">
      <section id="original"><h2 id="a%2F中文">简介</h2></section>
      <section aria-labelledby="year"><h2 id="year">2026</h2></section>
    </main>
  `, { url: 'https://neuir.github.io/research/', runScripts: 'outside-only' });
  const { window } = dom;
  t.after(() => window.close());
  for (const name of ['navigation', 'anchors']) {
    window.eval(fs.readFileSync(`_scripts/${name}.js`, 'utf8'));
  }
  await new Promise(resolve => window.addEventListener('load', resolve, {once:true}));
  return window;
}

test('menu stays open for its links, closes outside and returns focus on Escape', async t => {
  const { document, KeyboardEvent } = await setup(t);
  const toggle = document.querySelector('button');
  const link = document.querySelector('nav a');
  const changes = [];
  document.addEventListener('navigationtoggle', event => changes.push(event.detail.expanded));
  toggle.click();
  link.focus();
  assert.equal(toggle.getAttribute('aria-expanded'), 'true');
  link.dispatchEvent(new KeyboardEvent('keydown', {key:'Escape', bubbles:true}));
  assert.equal(document.activeElement, toggle);
  toggle.click();
  document.querySelector('main').focus();
  assert.equal(toggle.getAttribute('aria-expanded'), 'false');
  toggle.click();
  document.body.click();
  assert.deepEqual(changes, [true, false, true, false, true, false]);
});

test('a collapsed drawer does not reopen after resize or history restoration', async t => {
  const w = await setup(t);
  const toggle = w.document.querySelector('button');
  toggle.click();
  w.dispatchEvent(new w.Event('resize'));
  assert.equal(toggle.getAttribute('aria-expanded'), 'true');
  toggle.style.display = 'none';
  w.dispatchEvent(new w.Event('resize'));
  assert.equal(toggle.getAttribute('aria-expanded'), 'false');
  toggle.style.display = '';
  toggle.click();
  w.dispatchEvent(new w.Event('pagehide'));
  assert.equal(toggle.getAttribute('aria-expanded'), 'false');
});

test('permalinks preserve section IDs and reference the actual heading', async t => {
  const { document } = await setup(t);
  assert.ok(document.getElementById('original'));
  for (const id of ['year', 'a%2F中文']) {
    const heading = document.getElementById(id);
    assert.equal(heading.tagName, 'H2');
    assert.equal(decodeURIComponent(heading.querySelector('.anchor').hash.slice(1)), id);
  }
});

test('table regions are reachable only when content actually scrolls', async t => {
  const dom = new JSDOM('<table data-table-label="往届成员"><tr><td>成员</td></tr></table>',
    {runScripts:'outside-only'});
  const w = dom.window;
  t.after(() => w.close());
  w.eval(fs.readFileSync('_scripts/table-wrap.js', 'utf8'));
  await new Promise(resolve => w.addEventListener('load', resolve, { once: true }));
  const wrapper = w.document.querySelector('table').parentElement;
  assert.ok(!wrapper.hasAttribute('tabindex'));
  Object.defineProperty(wrapper, 'scrollWidth', { value: 500 });
  w.dispatchEvent(new w.Event('resize'));
  assert.equal(wrapper.tabIndex, 0);
  assert.match(wrapper.getAttribute('aria-label'), /往届成员/);
  Object.defineProperty(wrapper, 'clientWidth', { value: 500 });
  w.dispatchEvent(new w.Event('resize'));
  assert.ok(!wrapper.hasAttribute('tabindex'));
  assert.ok(!wrapper.hasAttribute('role'));
});
