#!/usr/bin/env python3
"""Add local iOS .tgz imports to the pinned runtime, without bundling any user plugin."""
import argparse
import importlib.util
import json
from pathlib import Path
import tempfile
from zipfile import ZipFile, ZIP_DEFLATED, ZIP_STORED

ROOT = Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location('composition', ROOT / 'runtime/ohos/package/compose-runtime.py')
zip32 = importlib.util.module_from_spec(spec)
spec.loader.exec_module(zip32)

# For the released runtime. Fresh compositions already have the shared JS changes.
BASE = {
    'backend': '85a0f4f2560401ede3d42162d463dfe9fe3913493afceff70ffe43beccf63243',
    'installer': '0270d1eab05a06ecce5e700a72f77768f3c3068c9d966d803eda0f616046d439',
    'graph': 'ad6e20229fd90e0925b4a5f7675e4cf2729b11c103748c856516e3c6a231ce46',
    'preload': 'ac5040b22b99385b9a269c3f203fb89c58ac47d6ed5aff40d521d06a2af72a46',
    'archive': 'c613fb9ffa5ec5243a0a5407bf369c885a0dbab417595ced38304f3fbb555435',
}
LOCAL = 'runtime/ios/plugins/local-archive.mjs'


def version(manifest):
    data = {'target': 'ios', 'dsh': manifest['dshVersion'], 'node': manifest['nodeVersion'],
            'files': manifest['files']}
    return 'ios-' + zip32.digest(zip32.json_bytes(data))[:24]


def unpack(source, expanded):
    with ZipFile(source) as archive:
        first = archive.infolist()[0]
        if first.filename != 'manifest.json' or first.compress_type != ZIP_STORED or first.file_size > zip32.MAX_MANIFEST:
            raise ValueError('Expected the iOS runtime manifest as the first stored ZIP entry')
        manifest = json.loads(archive.read(first))
        if (manifest['schema'] != 1 or manifest['nodeVersion'] != '24.22.1' or
                manifest['dshVersion'] != '0.3.0-rc.2' or manifest['runtimeVersion'] != version(manifest)):
            raise ValueError('Runtime identity or ABI does not match the iOS 2.0.0 profile')
        paths = [row['path'] for row in manifest['files']]
        if (sorted(set(paths)) != paths or len(paths) >= 65534 or
                archive.namelist()[1:] != ['files/' + path for path in paths] or
                sum(row['size'] for row in manifest['files']) > zip32.MAX_ARCHIVE):
            raise ValueError('Invalid iOS archive member list')
        for row, member in zip(manifest['files'], archive.infolist()[1:], strict=True):
            zip32.safe_path(row['path'])
            if (member.compress_type != ZIP_DEFLATED or member.file_size > zip32.MAX_FILE or
                    member.file_size != row['size']):
                raise ValueError('Invalid iOS archive entry: ' + row['path'])
            data = archive.read(member)
            if zip32.digest(data) != row['sha256']:
                raise ValueError('Runtime checksum mismatch: ' + row['path'])
            target = expanded / member.filename
            target.parent.mkdir(parents=True, exist_ok=True)
            with target.open('xb') as dest:
                dest.write(data)
    return manifest


def repack(archive):
    # Fresh and prebuilt inputs follow exactly the same path. Never mutate the
    # old archive until the complete new ZIP32 has passed a member/hash round trip.
    with tempfile.TemporaryDirectory(dir=archive.parent, prefix='.ios-plugins-') as temp:
        expanded = Path(temp) / 'expanded'
        manifest = unpack(archive, expanded)
        rows = {row['path']: row for row in manifest['files']}
        files = expanded / 'files'
        for key, digest in BASE.items():
            name = 'runtime/ohos/plugins/' + key + '.mjs'
            data = (ROOT / name).read_bytes()
            if key == 'preload':
                anchor = b'??= createPluginBackend();'
                if data.count(anchor) != 1:
                    raise ValueError('Plugin preload entry changed')
                data = data.replace(anchor, b"??= createPluginBackend({\n"
                                    b"      localArchive: (await import('../../ios/plugins/local-archive.mjs')).localArchive,\n"
                                    b"    });")
            if key == 'archive':
                data = data.replace('鸿蒙本机'.encode(), b'iOS ' + '本机'.encode())
            if rows[name]['sha256'] not in (digest, zip32.digest(data)):
                raise ValueError('Unexpected mobile runtime input: ' + name)
            (files / name).write_bytes(data)
            rows[name].update(size=len(data), sha256=zip32.digest(data))
        adapter = (ROOT / LOCAL).read_bytes()
        (files / LOCAL).parent.mkdir(parents=True, exist_ok=True)
        (files / LOCAL).write_bytes(adapter)
        rows[LOCAL] = {'path': LOCAL, 'sha256': zip32.digest(adapter), 'size': len(adapter)}
        manifest['files'] = [rows[name] for name in sorted(rows)]
        manifest['runtimeVersion'] = version(manifest)
        (expanded / 'manifest.json').write_bytes(zip32.json_bytes(manifest))
        output = Path(temp) / 'runtime.zip'
        report = zip32.write_runtime_archive(expanded, output)
        output.replace(archive)
        print('Verified iOS plugin runtime', manifest['runtimeVersion'], report['sha256'], report['members'])


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--archive', type=Path, required=True)
    repack(parser.parse_args().archive.resolve(strict=True))
