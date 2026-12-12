const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const { JSDOM } = require('jsdom');

test('a shared text tooltip preserves accessible descriptions and dismisses on Escape or blur', async t => {
  const dom = new JSDOM(`
    <button aria-describedby="hint" data-tooltip="&lt;alpha&gt;">A</button>
    <span id="hint">Instructions</span>
    <button data-tooltip="Beta">B</button>
  `, { runScripts: 'outside-only' });
  const w = dom.window;
  t.after(() => w.close());
  w.eval(fs.readFileSync('_scripts/tooltip.js', 'utf8'));
  await new Promise(resolve => w.addEventListener('load', resolve, { once:true }));
  const [a, b] = w.document.querySelectorAll('button');
  const tip = w.document.querySelector('[role="tooltip"]');
  a.focus();
  assert.equal(tip.hidden, false);
  assert.equal(tip.textContent, '<alpha>');
  assert.equal(tip.childElementCount, 0);
  assert.equal(a.getAttribute('aria-describedby'), 'hint ' + tip.id);
  w.document.dispatchEvent(new w.KeyboardEvent('keydown', { key:'Escape' }));
  assert.equal(tip.hidden, true);
  assert.equal(a.getAttribute('aria-describedby'), 'hint');
  b.focus();
  assert.equal(tip.textContent, 'Beta');
  b.blur();
  assert.equal(tip.hidden, true);
  assert.ok(!b.hasAttribute('aria-describedby'));
});
