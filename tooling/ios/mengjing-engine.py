#!/usr/bin/env python3
"""Pin the six unchanged iPhone engine frameworks, then audit the new IPA."""
import argparse
import hashlib
import io
import json
from pathlib import Path
import plistlib
import shutil
import subprocess
import sys
import tempfile
import zipfile


ROOT = Path(__file__).resolve().parents[2]
BUNDLE = 'io.github.m6gg822zcw.mengjing'
PREFIX = 'Payload/Runner.app/'
FRAMEWORKS = ('NodeMobile', 'DshNodeHost', 'DshFlock', 'DshRequireBuiltin', 'DshGuest', 'DshGuestBridge')
UPSTREAM_SHA256 = '5939a808315089fc1c048f65c41f3d489d5f262571b52844a7bcadb4e24ab0cd'
RUNTIME_SHA256 = 'fb810555f19241a17628ba7976a0999d4c67d477091a6ea2c7b07b23ed58a0e7'


def sha256(path):
    digest = hashlib.sha256()
    with path.open('rb') as stream:
        for part in iter(lambda: stream.read(1048576), b''):
            digest.update(part)
    return digest.hexdigest()


def prepare(ipa, out):
    if sha256(ipa) != UPSTREAM_SHA256:
        raise ValueError('The source IPA does not match the pinned upstream v2.0.0 build.')
    if out.exists():
        raise FileExistsError(f'Not overwriting an existing engine directory: {out}')
    with tempfile.TemporaryDirectory(dir=out.parent) as scratch, zipfile.ZipFile(ipa) as release:
        engine = Path(scratch) / 'Engine'
        engine.mkdir()
        # No upstream Runner, UI, assets, extensions, personal data or third-party plugins.
        for name in FRAMEWORKS:
            dest = engine / 'device' / (name + '.framework')
            dest.mkdir(parents=True)
            prefix = PREFIX + 'Frameworks/' + dest.name + '/'
            for member in release.infolist():
                if not member.filename.startswith(prefix) or member.is_dir():
                    continue
                leaf = member.filename[len(prefix):]
                if not leaf or leaf != Path(leaf).name or leaf in ('.', '..'):
                    raise ValueError(f'Unexpected framework layout: {member.filename}')
                with release.open(member) as src, (dest / leaf).open('xb') as dst:
                    shutil.copyfileobj(src, dst)
            (dest / name).chmod(0o755)
            if plistlib.loads((dest / 'Info.plist').read_bytes())['CFBundleExecutable'] != name:
                raise ValueError(f'Unexpected framework executable: {name}')
        runtime = engine / 'runtime.zip'
        with release.open(PREFIX + 'dsh-runtime/runtime.zip') as src, runtime.open('xb') as dst:
            shutil.copyfileobj(src, dst)
        if sha256(runtime) != RUNTIME_SHA256:
            raise ValueError('Unexpected source runtime.zip.')
        patcher = ROOT / 'tooling/ios/add-local-plugins.py'
        subprocess.run([sys.executable, '-IB', str(patcher), '--archive', str(runtime)], check=True)
        if sha256(runtime) == RUNTIME_SHA256:
            raise ValueError('Local plugin support was not applied to the staged runtime.')
        (engine / '.ready').touch()
        engine.rename(out)
    print('Prepared the device engine with local plugin support:', sha256(out / 'runtime.zip'))


def verify(ipa, engine, version):
    with zipfile.ZipFile(ipa) as archive:
        corrupt = archive.testzip()
        if corrupt:
            raise ValueError(f'Corrupted IPA member: {corrupt}')
        info = plistlib.loads(archive.read(PREFIX + 'Info.plist'))
        if info['CFBundleIdentifier'] != BUNDLE or info['CFBundleDisplayName'] != '梦境':
            raise ValueError('Unexpected app bundle identifier or name.')
        if info['CFBundleShortVersionString'] != version:
            raise ValueError('IPA version does not match the expected version.')
        for name in FRAMEWORKS:
            binary = archive.read(PREFIX + f'Frameworks/{name}.framework/{name}')
            if hashlib.sha256(binary).hexdigest() != sha256(engine / 'device' / f'{name}.framework' / name):
                raise ValueError(f'{name} differs from the pinned framework.')
        runtime = archive.read(PREFIX + 'dsh-runtime/runtime.zip')
        if hashlib.sha256(runtime).hexdigest() != sha256(engine / 'runtime.zip'):
            raise ValueError('The archived engine differs from the prepared engine.')
        if hashlib.sha256(runtime).hexdigest() == RUNTIME_SHA256:
            raise ValueError('The archived runtime has not been patched.')
        with zipfile.ZipFile(io.BytesIO(runtime)) as z:
            app = json.loads(z.read('files/node_modules/@deepseek-ai/dsh-web-app/package.json'))
            if any('wujian' in entry.lower() for entry in app['dsh']['bundle']['patch']):
                raise ValueError('An optional preset has been injected into the default preset list.')
            if any('dsh-go-wujian' in path or 'wujian.patch.yml' in path for path in z.namelist()):
                raise ValueError('The optional plugin must remain a separate download.')
            manifest = json.loads(z.read('manifest.json'))
            print('Validated', info['CFBundleDisplayName'], version, BUNDLE, manifest['runtimeVersion'])
    print(sha256(ipa), ipa.name)


if __name__ == '__main__':
    args = argparse.ArgumentParser(description=__doc__)
    args.add_argument('command', choices=('prepare', 'verify'))
    args.add_argument('ipa', type=Path)
    args.add_argument('--engine', type=Path, default=ROOT / 'app/ios/Engine')
    args.add_argument('--version', default='1.0.0')
    options = args.parse_args()
    if options.command == 'prepare':
        prepare(options.ipa, options.engine)
    else:
        verify(options.ipa, options.engine, options.version)
