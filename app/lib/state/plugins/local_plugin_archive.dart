import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';

import '../../share_code/guest_fs.dart';

enum LocalPluginArchiveProblem implements Exception { invalid, tooLarge }

/// Android's pnpm stores a file dependency. The iOS installer consumes a
/// verified snapshot and publishes an independent copy in the profile.
class LocalPluginArchive {
  LocalPluginArchive._(this._dir, this.spec, this.name, this.version);

  static const _profile = '${GuestFs.dshHome}/profiles/web';
  static const _imports = '.dsh-go-imports';
  static const _archiveLimit = 32 * 1024 * 1024;
  static const _tarLimit = 128 * 1024 * 1024;
  static const _manifestLimit = 128 * 1024;
  static final _name = RegExp(r'^(?:@[a-z0-9][a-z0-9._-]*/)?[a-z0-9][a-z0-9._-]*$');
  static final _version = RegExp(r'^[0-9]+\.[0-9]+\.[0-9]+(?:-[0-9A-Za-z.-]+)?(?:\+[0-9A-Za-z.-]+)?$');

  final Directory _dir;
  final String spec;
  final String name;
  final String version;

  // Android direct launch sees the physical rootfs, unlike PRoot/tawcroot.
  String specFor({required bool direct}) => direct && spec.startsWith('/') ? '${_dir.path}/package.tgz' : spec;

  static Future<LocalPluginArchive> stage(File source, GuestFs guest) async {
    final length = await source.length();
    if (length > _archiveLimit) throw LocalPluginArchiveProblem.tooLarge;
    return _stage(source.openRead(0, length), guest, ios: false);
  }

  /// Files providers may not expose a stable path or a trustworthy size.
  static Future<LocalPluginArchive> stageIos(Stream<List<int>> source, GuestFs guest, {int? reportedLength}) async {
    if (reportedLength != null && reportedLength > _archiveLimit) throw LocalPluginArchiveProblem.tooLarge;
    var received = 0;
    final bounded = source.map((bytes) {
      received += bytes.length;
      if (received > _archiveLimit) throw LocalPluginArchiveProblem.tooLarge;
      return bytes;
    });
    return _stage(bounded, guest, ios: true);
  }

  static Future<LocalPluginArchive> _stage(Stream<List<int>> source, GuestFs guest, {required bool ios}) async {
    final root = await guest.dir('$_profile/$_imports').create(recursive: true);
    final dir = await root.createTemp('import-');
    final path = '${dir.path}/package.tgz';
    try {
      // Validate the same snapshot the engine will install, not the picker path.
      await source.pipe(File(path).openWrite());
      final (manifest, digest) = await Isolate.run(() async {
        final manifest = _readManifest(path);
        final digest = ios ? await sha256.bind(File(path).openRead()).first : null;
        return (manifest, digest);
      });
      final folder = dir.uri.pathSegments.where((s) => s.isNotEmpty).last;
      final relative = '$_imports/$folder/package.tgz';
      // The iOS host resolves only this profile-relative path. It checks the
      // digest and both identity fields again before publishing the package.
      final spec = ios ? './$relative#$digest:${manifest.name}:${manifest.version}' : '$_profile/$relative';
      return LocalPluginArchive._(dir, spec, manifest.name, manifest.version);
    } on Object {
      await _discard(dir);
      rethrow;
    }
  }

  static ({String name, String version}) _readManifest(String path) {
    final tar = File('$path.tar');
    try {
      final compressed = InputFileStream(path);
      try {
        final output = OutputFileStream(tar.path);
        try {
          if (!const GZipDecoder().decodeStream(compressed, output, verify: true, maxOutputSize: _tarLimit)) {
            throw LocalPluginArchiveProblem.invalid;
          }
        } finally {
          output.closeSync();
        }
      } finally {
        compressed.closeSync();
      }

      Map<String, dynamic>? manifest;
      final input = InputFileStream(tar.path);
      try {
        TarDecoder().decodeStream(
          input,
          verify: true,
          keepEntries: false,
          callback: (entry) {
            final parts = entry.name.split('/');
            if (parts.first != 'package' ||
                parts.where((part) => part.isNotEmpty).any((part) => part == '.' || part == '..') ||
                entry.name.contains(r'\') ||
                entry.isSymbolicLink) {
              throw LocalPluginArchiveProblem.invalid;
            }
            if (parts.where((part) => part.isNotEmpty).join('/') != 'package/package.json') return;
            if (entry.name != 'package/package.json' ||
                !entry.isFile ||
                manifest != null ||
                entry.size < 1 ||
                entry.size > _manifestLimit) {
              throw LocalPluginArchiveProblem.invalid;
            }
            final value = jsonDecode(utf8.decode(entry.content));
            if (value is! Map<String, dynamic>) throw LocalPluginArchiveProblem.invalid;
            manifest = value;
          },
        );
      } finally {
        input.closeSync();
      }
      final name = manifest?['name'];
      final version = manifest?['version'];
      final dsh = manifest?['dsh'];
      if (name is! String ||
          name.length > 214 ||
          !_name.hasMatch(name) ||
          version is! String ||
          version.length > 256 ||
          !_version.hasMatch(version) ||
          dsh is! Map ||
          dsh['bundle'] is! Map) {
        throw LocalPluginArchiveProblem.invalid;
      }
      return (name: name, version: version);
    } on ArchiveLimitException {
      throw LocalPluginArchiveProblem.tooLarge;
    } on ArchiveException {
      throw LocalPluginArchiveProblem.invalid;
    } on FormatException {
      throw LocalPluginArchiveProblem.invalid;
    } finally {
      if (tar.existsSync()) tar.deleteSync();
    }
  }

  Future<void> discard() => _discard(_dir);

  static Future<void> _discard(Directory dir) async {
    try {
      await dir.delete(recursive: true);
    } on PathNotFoundException {
      // The engine's data may have been reset while the picker was open.
    }
  }
}
