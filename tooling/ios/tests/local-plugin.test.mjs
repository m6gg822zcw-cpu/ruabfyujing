// Node 24, against the actual iOS archive, offline:
// MENGJING_RUNTIME_ZIP=app/ios/Engine/runtime.zip node --test tooling/ios/tests/local-plugin.test.mjs
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { mkdir, mkdtemp, readFile, realpath, rm, symlink, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { test } from 'node:test';
import { pathToFileURL } from 'node:url';
import { gzipSync } from 'node:zlib';

const archive = process.env.MENGJING_RUNTIME_ZIP;
const name = '@dream/local-fixture';
const version = '1.0.0';
const patch = 'cordis.patch.yml';
const tarFile = (path, content) => {
  const data = Buffer.from(content), header = Buffer.alloc(512);
  header.write('package/' + path);
  for (const [offset, size, value] of [[100, 8, 0o600], [108, 8, 0], [116, 8, 0], [124, 12, data.length], [136, 12, 0]])
    header.write(value.toString(8).padStart(size - 1, '0') + '\0', offset, size);
  header.fill(32, 148, 156);
  header.write('0', 156); header.write('ustar\0', 257); header.write('00', 263);
  header.write(header.reduce((a, b) => a + b, 0).toString(8).padStart(6, '0') + '\0 ', 148, 8);
  return Buffer.concat([header, data, Buffer.alloc((512 - data.length % 512) % 512)]);
};
function bundle(fields = {}, others = []) {
  return gzipSync(Buffer.concat([
    tarFile('package.json', JSON.stringify({ name, version, type: 'module', main: './index.js',
      dsh: { bundle: { patch } }, ...fields })),
    tarFile(patch, JSON.stringify([{ insert: [{ id: 'local-fixture', name }] }])),
    tarFile('index.js', 'export const name="dream-test"; export function apply() {}'),
    ...others, Buffer.alloc(1024),
  ]));
}

test('iOS .tgz installation via DSH PluginManager', { skip: !archive && 'Provide MENGJING_RUNTIME_ZIP' }, async t => {
  const scratch = await realpath(await mkdtemp(join(tmpdir(), 'ios-import-')));
  t.after(() => rm(scratch, { recursive: true, force: true }));
  execFileSync('unzip', ['-oq', resolve(archive), 'files/*', '-d', scratch]);
  const root = join(scratch, 'files');
  const home = join(scratch, 'Application Support', 'root', '.dsh'), dir = join(home, 'profiles', 'web');
  const installAnchor = join(root, 'node_modules/@deepseek-ai/dsh/package.json');
  const pkg = module => pathToFileURL(join(root, 'node_modules/@deepseek-ai', module, 'lib/index.js')).href;
  const main = join(dir, 'cordis.yml'), patchPath = join(dir, 'cordis.patch.yml');
  const profile = join(dir, 'package.json');
  const relative = './.dsh-go-imports/import-xYz123/package.tgz';
  const file = join(dir, relative);
  const spec = data => relative + '#' + createHash('sha256').update(data).digest('hex') + ':' + name + ':' + version;
  const rows = [{ insert: [{ id: 'manager', name: pkg('dsh-plugin-manager'), config: { fallbackRegistries: [] } }] }];
  await mkdir(join(file, '..'), { recursive: true });
  await writeFile(main, '[]\n');
  await writeFile(patchPath, JSON.stringify(rows));
  await writeFile(profile, JSON.stringify({ name: 'test', private: true, dependencies: {}, dsh: { profile: { bundles: [] } } }));
  let requests = 0;
  globalThis.fetch = async () => { requests++; throw Error('Unexpected network activity'); };
  // DshNodeHost exposes this value to select the mobile plugin backend.
  Object.defineProperty(process, 'platform', { value: 'openharmony' });
  await import(pathToFileURL(join(root, 'runtime/ohos/plugins/preload.mjs')));
  const backend = globalThis[Symbol.for('dsh.go.ohos.plugins')];
  const { profilePackageRoots } = await import(pathToFileURL(join(root, 'runtime/ohos/plugins/store.mjs')));
  const { boot } = await import(pkg('dsh-app-boot'));
  const ctx = await boot('dsh', main, rows, c => c.provide('profileContext', {
    name: 'web', cwd: dir, dir, home, installAnchor, patchPath, overlayPaths: [], startedBundles: [], telemetryDisabledEnv: '1',
  }));
  t.after(() => ctx.fiber.dispose());
  const install = (data, approved = data) => writeFile(file, data).then(() => ctx.pluginManager.installBundle(spec(approved), { enabled: true }));
  const original = await readFile(profile, 'utf8');
  const good = bundle();
  assert.equal(backend.accepts(spec(good)), true);
  for (const bad of [spec(good).replace('import-xYz123', '..'), spec(good).slice(2), spec(good).replace('#', '?'),
    spec(good).replace(name, '../bad'), 'file:/tmp/unsafe.tgz']) assert.equal(backend.accepts(bad), false);
  await t.test('malformed, replaced, executable, and escaping packages cannot change the profile', async () => {
    for (const [bytes, approved] of [
      [Buffer.from('invalid')],
      [good, Buffer.from('different')],
      [bundle({ version: '2.0.0' })],
      [bundle({ scripts: { install: 'echo no' } })],
      [bundle({ dsh: { bundle: { patch: '../cordis.yml' } } })],
      [bundle({}, [tarFile('../escape.js', 'no')])],
      [bundle({}, [tarFile('native.node', 'no')])],
      [bundle({}, [tarFile('unmarked', Buffer.from('feedfacf', 'hex'))])],
    ]) {
      const rejected = await install(bytes, approved);
      assert.equal(rejected.application, 'failed', JSON.stringify(rejected));
      assert.equal(await readFile(profile, 'utf8'), original);
      assert.deepEqual(profilePackageRoots(dir), []);
    }
    await rm(file);
    const external = join(home, 'unapproved.tgz');
    await writeFile(external, good);
    await symlink(external, file);
    const linked = await ctx.pluginManager.installBundle(spec(good), { enabled: true });
    assert.equal(linked.application, 'failed');
    await rm(file);
  });
  await t.test('selected, readable after picker cleanup, rejects duplicate and uninstalls', async () => {
    const result = await install(good);
    assert.equal(result.application, 'restart-required', JSON.stringify(result));
    assert.equal(result.bundle, name);
    const [entry] = profilePackageRoots(dir);
    const saved = JSON.parse(await readFile(profile, 'utf8'));
    assert.deepEqual(saved.dsh.profile.bundles, [name]);
    assert.ok(saved.dependencies[name].startsWith('file:'));
    const duplicate = await install(good);
    assert.equal(duplicate.application, 'failed');
    assert.deepEqual(profilePackageRoots(dir), [entry]);
    await rm(file);
    const item = (await ctx.pluginManager.listBundles()).find(bundle => bundle.name === name);
    assert.ok(item.installed && item.enabled && item.removable);
    assert.equal(item.rows[0].rowId, 'local-fixture');
    const installed = await import(pathToFileURL(join(entry.realPath, 'index.js')));
    assert.equal(installed.name, 'dream-test');
    const removal = await ctx.pluginManager.removeBundle(name);
    assert.ok(removal.changed, JSON.stringify(removal));
    assert.deepEqual(profilePackageRoots(dir), []);
  });
  assert.equal(requests, 0);
});
