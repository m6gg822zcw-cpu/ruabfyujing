import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:dsh_app/runtime/local_paths.dart';
import 'package:dsh_app/state/android_features.dart';
import 'package:dsh_app/ui/plugins/plugins_screen.dart';
import 'package:dsh_client/dsh_client.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../chat/support/harness.dart';
import 'support/fake_plugin_host.dart';

final class _Picked extends PlatformFile {
  _Picked() {
    final tar = OutputMemoryStream();
    TarEncoder()
      ..start(tar)
      ..add(
        ArchiveFile.string(
          'package/package.json',
          '{"name":"fixture","version":"1.0.0","dsh":{"bundle":{"patch":"./cordis.patch.yml"}}}',
        ),
      )
      ..add(ArchiveFile.string('package/cordis.patch.yml', '[]'))
      ..finish();
    bytes = Uint8List.fromList(gzip.encode(tar.getBytes()));
  }

  late Uint8List bytes;
  int reads = 0;
  @override
  String get name => '第三方插件.TGZ';
  @override
  Uri get uri => Uri.parse('memory:input');
  @override
  int? lengthSync() => null;
  @override
  Stream<Uint8List> readAsByteStream() {
    reads++;
    return Stream.value(bytes);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Picker extends FilePickerPlatform {
  final file = _Picked();

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    expect(type, FileType.any);
    expect(allowedExtensions, isNull);
    return file;
  }
}

// File I/O and archive validation use the system event loop and an isolate.
Future<void> _settle(WidgetTester tester, bool Function() ready) async {
  final wait = Stopwatch()..start();
  while (!ready() && wait.elapsed < const Duration(seconds: 8)) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
    await tester.pump(const Duration(milliseconds: 16));
  }
  await tester.pumpAndSettle();
  expect(ready(), isTrue);
}

void main() {
  for (final approve in [false, true]) {
    testWidgets('iOS asks before dispatching the selected snapshot and clears staging (approve $approve)', (
      tester,
    ) async {
      usePhoneView(tester);
      final root = Directory.systemTemp.createTempSync('ios-local-plugin-');
      final original = FilePickerPlatform.instance;
      final picker = _Picker();
      FilePickerPlatform.instance = picker;
      LocalPaths.debugRoot = root.path;
      final carrier = FakePluginCarrier();
      final client = DshClient.withCarrier(carrier);
      addTearDown(() async {
        await client.close();
        LocalPaths.debugRoot = null;
        FilePickerPlatform.instance = original;
        root.deleteSync(recursive: true);
      });
      carrier.handlers['pluginManager/listBundles'] = (_) => [];
      carrier.handlers['pluginManager/installBundle'] = (_) => installResult(target: 'fixture');
      await tester.pumpWidget(
        testApp(
          const PluginsScreen(),
          overrides: [...pluginOverrides(fakeHost(client)), operatingSystemProvider.overrideWithValue('ios')],
        ),
      );
      await tester.pumpAndSettle();
      final digest = sha256.convert(picker.file.bytes);
      await tester.tap(find.text('从本地导入'));
      await _settle(tester, () => find.byType(AlertDialog).evaluate().isNotEmpty);
      expect(find.textContaining('fixture'), findsOneWidget);
      expect(find.textContaining('JavaScript'), findsOneWidget);
      expect(carrier.argsOf('pluginManager/installBundle'), isEmpty);

      final imports = Directory('${root.path}/root/.dsh/profiles/web/.dsh-go-imports');
      final staged = imports.listSync().single.uri.pathSegments.where((s) => s.isNotEmpty).last;
      picker.file.bytes = Uint8List(0);
      await tester.tap(approve ? find.widgetWithText(FilledButton, '安装') : find.widgetWithText(TextButton, '取消'));
      await _settle(tester, () => imports.listSync().isEmpty);
      expect(picker.file.reads, 1);
      final calls = carrier.argsOf('pluginManager/installBundle');
      if (approve) {
        expect(calls.single['spec'], './.dsh-go-imports/$staged/package.tgz#$digest:fixture:1.0.0');
        expect(calls.single['options'], containsPair('enabled', true));
      } else {
        expect(calls, isEmpty);
      }
    });
  }
}
