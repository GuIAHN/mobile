const {test} = require('node:test');
const assert = require('node:assert/strict');
const vm = require('node:vm');
const fs = require('node:fs');
const path = require('node:path');

function loader() {
  const scripts = [];
  const timers = new Set();
  const window = {};
  const context = {
    window, URLSearchParams,
    document: {
      createElement: () => ({remove() {this.removed = true;}}),
      head: {appendChild: (script) => scripts.push(script)},
    },
    setTimeout: (callback) => {timers.add(callback); return callback;},
    clearTimeout: (id) => timers.delete(id),
  };
  vm.runInNewContext(fs.readFileSync(
    path.join(__dirname, '../../web/google_maps_loader.js'), 'utf8'), context);
  return {window, scripts, timers};
}

test('missing key rejects without creating a map SDK request', async () => {
  const {window, scripts} = loader();
  await assert.rejects(window.guiaLoadGoogleMaps(''), /GOOGLE_MAPS_WEB_API_KEY/);
  assert.equal(scripts.length, 0);
});

test('concurrent maps wait for one fully initialized SDK', async () => {
  const {window, scripts, timers} = loader();
  const first = window.guiaLoadGoogleMaps('test-key');
  const second = window.guiaLoadGoogleMaps('test-key');
  assert.equal(first, second);
  assert.equal(scripts.length, 1);
  let ready = false;
  first.then(() => ready = true);
  await Promise.resolve();
  assert.equal(ready, false);
  window.google = {maps: {MapTypeId: {ROADMAP: 'roadmap'}}};
  window.guiaGoogleMapsReady();
  await first;
  assert.equal(ready, true);
  assert.equal(timers.size, 0);
  await window.guiaLoadGoogleMaps('test-key');
  assert.equal(scripts.length, 1);
});

test('a network failure or incomplete SDK can be retried', async () => {
  const {window, scripts} = loader();
  const failed = window.guiaLoadGoogleMaps('test-key');
  const rejection = assert.rejects(failed, /could not be loaded/);
  scripts[0].onerror();
  await rejection;
  assert.equal(scripts[0].removed, true);
  const incomplete = window.guiaLoadGoogleMaps('test-key');
  const incompleteRejection = assert.rejects(incomplete, /could not be loaded/);
  window.guiaGoogleMapsReady();
  await incompleteRejection;
  const retry = window.guiaLoadGoogleMaps('test-key');
  window.google = {maps: {MapTypeId: {}}};
  window.guiaGoogleMapsReady();
  await retry;
  assert.equal(scripts.length, 3);
});

test('a stalled SDK load times out and permits a new attempt', async () => {
  const {window, scripts, timers} = loader();
  const pending = window.guiaLoadGoogleMaps('test-key');
  const rejection = assert.rejects(pending, /could not be loaded/);
  [...timers][0]();
  await rejection;
  const retry = window.guiaLoadGoogleMaps('test-key');
  window.google = {maps: {MapTypeId: {}}};
  window.guiaGoogleMapsReady();
  await retry;
  assert.equal(scripts.length, 2);
});

test('authorization failures reach mounted maps after SDK initialization', async () => {
  const {window} = loader();
  let errors = 0;
  const listener = () => errors++;
  window.guiaAddMapsErrorListener(listener);
  const loaded = window.guiaLoadGoogleMaps('local-test-key');
  window.google = {maps: {MapTypeId: {}}};
  window.guiaGoogleMapsReady();
  await loaded;
  window.gm_authFailure();
  assert.equal(errors, 1);
  await assert.rejects(window.guiaLoadGoogleMaps('local-test-key'), /authorization failed/);
  window.guiaRemoveMapsErrorListener(listener);
  window.gm_authFailure();
  assert.equal(errors, 1);
});
