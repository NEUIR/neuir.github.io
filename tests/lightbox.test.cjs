const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const { JSDOM } = require('jsdom');
const source = fs.readFileSync('_scripts/lightbox.js', 'utf8');

async function setup(t, support) {
  const dom = new JSDOM('<a href="/images/poster.webp" data-lightbox><img alt="海报"></a>', {
    url: 'https://neuir.github.io/projects/', runScripts: 'outside-only'
  });
  const w = dom.window;
  t.after(() => w.close());
  // jsdom does not implement the modal methods.
  w.HTMLDialogElement.prototype.showModal = support ? function() { this.open = true; } : undefined;
  w.HTMLDialogElement.prototype.close = function() {
    this.open = false;
    this.dispatchEvent(new w.Event('close'));
  };
  w.eval(source);
  await new Promise(resolve => w.addEventListener('load', resolve, { once: true }));
  return w;
}

test('image links remain native without modal support or with modifiers', async t => {
  for (const support of [true, false]) {
    const w = await setup(t, support);
    const link = w.document.querySelector('a');
    assert.equal(link.getAttribute('aria-haspopup'), support ? 'dialog' : null);
    link.addEventListener('click', event => {
      assert.equal(event.defaultPrevented, false);
      event.preventDefault(); // prevent jsdom from trying to navigate
    });
    link.dispatchEvent(new w.MouseEvent('click', {bubbles:true, cancelable:true, metaKey:support}));
    assert.equal(w.document.querySelector('dialog[open]'), null);
  }
});

test('space previews the original and a failed image does not break the next preview', async t => {
  const w = await setup(t, true);
  const link = w.document.querySelector('a');
  const modal = w.document.querySelector('dialog');
  const image = modal.querySelector('img');
  link.dispatchEvent(new w.KeyboardEvent('keydown', {key:' ', bubbles:true, cancelable:true}));
  assert.ok(modal.open);
  assert.equal(image.src, link.href);
  assert.equal(image.alt, '海报');
  assert.equal(modal.querySelector('a').href, link.href);
  image.dispatchEvent(new w.Event('error'));
  assert.match(modal.querySelector('[role=status]').textContent, /失败/);
  modal.querySelector('button').click();
  assert.equal(w.document.activeElement, link);
  assert.equal(image.hasAttribute('src'), false);
  link.click();
  assert.ok(modal.open);
  assert.equal(image.hidden, false);
  assert.equal(modal.querySelector('[role=status]').textContent, '');
});
