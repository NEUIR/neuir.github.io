const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const { JSDOM } = require('jsdom');

const script = fs.readFileSync('_scripts/paper-return.js', 'utf8');

async function returnUrl(t, referrer) {
  const dom = new JSDOM(`
    <nav class="post-breadcrumb"><a href="/lab/">首页</a><a href="/lab/research/">论文发表</a></nav>
    <a href="/lab/research/" data-paper-return>返回论文列表</a>`, {
    url: 'https://example.org/lab/papers/first/', referrer, runScripts: 'outside-only',
  });
  t.after(() => dom.window.close());
  dom.window.eval(script);
  await new Promise(resolve => dom.window.addEventListener('DOMContentLoaded', resolve, { once: true }));
  const [home, section, back] = dom.window.document.querySelectorAll('a');
  assert.equal(home.href, 'https://example.org/lab/');
  assert.equal(section.href, back.href);
  return new URL(back.href);
}

test('the paper return link keeps the previous list search', async t => {
  const target = await returnUrl(t, 'https://example.org/lab/research/?search=MetaMem+%26+%E8%AE%BA%E6%96%87');
  assert.equal(target.pathname, '/lab/research/');
  assert.equal(target.searchParams.get('search'), 'MetaMem & 论文');
});

test('an unrelated or external referrer does not change the paper return link', async t => {
  for (const referrer of ['https://other.example/lab/research/?search=example', 'https://example.org/lab/news/?search=example']) {
    const target = await returnUrl(t, referrer);
    assert.equal(target.href, 'https://example.org/lab/research/');
  }
});
