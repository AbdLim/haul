// In a real Chrome: starting the browser again does not send the downloads in
// its history to the app, nor delete their files. Chrome announces each of them
// as if it were new. Run: node e2e/restart.e2e.js
const assert = require('node:assert');
const fs = require('node:fs');
const http = require('node:http');
const os = require('node:os');
const path = require('node:path');
const { execFileSync } = require('node:child_process');
const { launch, until, sleep } = require('./chrome.js');
const { startMockBridge } = require('../test/mock_bridge.js');

(async () => {
  const root = path.join(__dirname, '..');
  execFileSync(path.join(root, 'build.sh'), ['chrome'], { stdio: 'pipe' });
  const extensionDir = path.join(root, 'dist/chrome');
  const downloadsDir = fs.mkdtempSync(path.join(os.tmpdir(), 'haul-dl-'));
  const saved = path.join(downloadsDir, 'old.zip');
  const site = http.createServer((_, res) => {
    res.writeHead(200, { 'content-type': 'application/zip', 'content-disposition': 'attachment; filename="old.zip"' });
    res.end(Buffer.alloc(2048, 7));
  });
  await new Promise((r) => site.listen(0, '127.0.0.1', r));
  const bridge = await startMockBridge({ token: 'secret' });
  const posts = () => bridge.log.filter((e) => e.method === 'POST');

  // A download the browser keeps, because the switch is off at the time.
  const first = await launch({ extensionDir, downloadsDir });
  const worker = await first.worker();
  await worker.eval(`chrome.storage.local.set({ enabled: false, token: 'secret', port: ${bridge.port} }).then(() => true)`);
  await first.cdp.send('Target.createTarget', { url: `http://127.0.0.1:${site.address().port}/old.zip` });
  await until(() => fs.existsSync(saved), 'Chrome to save the file');
  await until(async () => (await worker.eval(`chrome.downloads.search({ state: 'complete' })`)).length === 1, 'it to finish');
  await worker.eval('chrome.storage.local.set({ enabled: true }).then(() => true)');
  await sleep(1500); // the browser writes its history a moment later
  await first.close({ keepProfile: true });

  const second = await launch({ extensionDir, downloadsDir, profile: first.profile });
  let failed = 0;
  try {
    const list = await (await second.worker()).eval('chrome.downloads.search({})');
    await sleep(3000);
    assert.equal(list.length, 1, 'the download is in the history');
    assert.deepEqual(posts().map((e) => JSON.parse(e.body).url), [], 'nothing is sent to the app');
    assert.ok(fs.existsSync(saved), 'the saved file is still there');
    console.log('  ok   a restart leaves old downloads alone');
  } catch (e) {
    failed = 1;
    console.log('  FAIL a restart leaves old downloads alone\n      ', e.message, '\n       file still there:', fs.existsSync(saved));
  }

  await second.close();
  await bridge.close();
  site.close();
  fs.rmSync(downloadsDir, { recursive: true, force: true });
  process.exit(failed);
})().catch((e) => { console.error(e); process.exit(1); });
