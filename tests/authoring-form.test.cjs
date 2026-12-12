const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const { setImmediate } = require('node:timers/promises');
const { JSDOM } = require('jsdom');

function paperForm(t) {
  const dom = new JSDOM(fs.readFileSync('scripts/form.html', 'utf8'), { runScripts: 'outside-only' });
  const { window } = dom;
  t.after(() => window.close());
  window.eval(window.document.querySelector('script').textContent);
  const get = id => window.document.getElementById('p-' + id);
  get('title').value = 'Title';
  get('authors').value = 'Example Author';
  get('venue').value = 'FCS';
  get('year').value = '2026';
  get('link').value = 'https://example.org/paper';
  get('asset').value = 'images/projects/example.webp';
  return { window, get, form: window.document.getElementById('panel-paper') };
}

test('a pending save locks the draft, preserves it on failure and resets only on success', async t => {
  const { window, get, form } = paperForm(t);
  let reply;
  let submissions = 0;
  window.fetch = () => {
    submissions++;
    return new Promise(resolve => { reply = ok => resolve({ json: async () => ({ ok }) }); });
  };
  form.requestSubmit();
  assert.ok([...form.elements].every(control => control.disabled));
  form.requestSubmit();
  await setImmediate();
  assert.equal(submissions, 1);
  reply(false);
  await setImmediate();
  assert.equal(get('title').value, 'Title');
  assert.ok([...form.elements].every(control => !control.disabled));
  form.requestSubmit();
  await setImmediate();
  reply(true);
  await setImmediate();
  assert.equal(get('title').value, '');
  assert.equal(get('asset').value, '');
  assert.ok([...form.elements].every(control => !control.disabled));
});

test('the paper form keeps both image choices visible until the conflict is resolved', t => {
  const { window, get, form } = paperForm(t);
  const input = get('file');
  const file = new window.File(['image'], 'diagram.png', { type: 'image/png' });
  Object.defineProperty(input, 'files', { value: [file] });
  window.URL.createObjectURL = () => 'blob:preview';
  input.dispatchEvent(new window.Event('change'));
  form.requestSubmit();
  assert.match(get('status').textContent, /只保留一项/);
  assert.equal(window.document.activeElement, get('asset'));
  assert.equal(get('remove').hidden, false);
  assert.equal(get('asset').value, 'images/projects/example.webp');
  assert.equal(get('drop').textContent, 'diagram.png');
});
