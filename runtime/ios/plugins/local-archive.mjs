// Only the iOS package registers this adapter with the shared linkless installer.
import { constants } from 'node:fs';
import { lstat, open, realpath, unlink } from 'node:fs/promises';
import { join } from 'node:path';
import { extractPackage } from '../../ohos/plugins/archive.mjs';
import { registryError } from '../../ohos/plugins/registry.mjs';

const limit = 32 * 1024 * 1024;
const specPattern = /^\.\/\.dsh-go-imports\/(import-[A-Za-z0-9_-]{1,96})\/package\.tgz#([a-f0-9]{64}):((?:@[a-z0-9][a-z0-9._-]*\/)?[a-z0-9][a-z0-9._-]*):(\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?(?:\+[0-9A-Za-z.-]+)?)$/;
const invalid = () => registryError('iOS 插件包或预设补丁路径无效。', 'ERR_OHOS_PLUGIN_ARCHIVE_INVALID');
const tooLarge = () => registryError('插件包超过本机大小限制。', 'ERR_OHOS_PLUGIN_ARCHIVE_LIMIT');

// The UI approved a specific file. Never read a path supplied by the picker or
// accept arbitrary URLs. Copy into the private transaction before hashing and
// extracting, so a later change to the picker staging directory cannot race us.
async function snapshot(dir, folder, path, signal) {
  const root = await realpath(dir);
  const source = join(root, '.dsh-go-imports', folder, 'package.tgz');
  const info = await lstat(source);
  if (!info.isFile() || info.nlink !== 1 || await realpath(source) !== source) throw invalid();
  const input = await open(source, constants.O_RDONLY | constants.O_NOFOLLOW | constants.O_NONBLOCK);
  try {
    const current = await input.stat();
    if (!current.isFile() || current.ino !== info.ino || current.dev !== info.dev || current.nlink !== 1)
      throw invalid();
    if (current.size > limit) throw tooLarge();
    const output = await open(path, 'wx', 0o600);
    try {
      let size = 0;
      for await (const chunk of input.createReadStream({ autoClose: false, signal })) {
        size += chunk.length;
        if (size > limit) throw tooLarge();
        await output.writeFile(chunk);
      }
      return size;
    } finally { await output.close(); }
  } finally { await input.close(); }
}

export function localArchive(spec) {
  const match = typeof spec === 'string' && specPattern.exec(spec);
  if (!match || match[3].length > 214 || match[4].length > 256) return;
  const [, folder, digest, name, version] = match;
  const integrity = 'sha256-' + Buffer.from(digest, 'hex').toString('base64');
  return {
    name, version,
    async stage(dir, generation, signal) {
      const archivePath = join(generation, 'local.tgz');
      const bytes = await snapshot(dir, folder, archivePath, signal);
      const extracted = await extractPackage({ archivePath, integrity, stagingRoot: generation, name, version, signal });
      await unlink(archivePath);
      const patch = extracted.manifest.dsh?.bundle?.patch;
      const files = Array.isArray(patch) ? patch : [patch];
      if (!files.length) throw invalid();
      for (const file of files) {
        if (typeof file !== 'string' || file.startsWith('/') || file.includes('\\') || file.includes('\0') ||
            file.split('/').includes('..') || !(await lstat(join(extracted.directory, file))).isFile()) throw invalid();
      }
      return { ...extracted, bytes, integrity, resolved: 'sha256:' + digest };
    },
  };
}
