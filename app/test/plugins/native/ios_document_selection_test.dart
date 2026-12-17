import 'dart:async';
import 'dart:typed_data';

import 'package:dsh_app/plugins/native/native_effects.dart';
import 'package:dsh_app/plugins/native/native_file_platform.dart';
import 'package:dsh_app/plugins/native/native_files.dart';
import 'package:dsh_client/dsh_client.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

final class _Picked extends PlatformFile {
  _Picked(this.bytes, {this.reported});
  final Uint8List bytes;
  final int? reported;
  int reads = 0;
  @override
  String get name => '月光 01.JSON';
  @override
  Uri get uri => Uri.parse('memory:document');
  @override
  int? lengthSync() => reported;
  @override
  Stream<Uint8List> readAsByteStream() async* {
    reads++;
    yield Uint8List.sublistView(bytes, 0, 1);
    yield Uint8List.sublistView(bytes, 1);
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Picker extends FilePickerPlatform {
  _Picked? file;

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

class _Transport implements NativeFileTransport {
  final statuses = <String>[];
  final uploaded = <int>[];
  @override
  Future<void> upload(String request, String stream, NativeSelectedFile file, Uint8List bytes) async {
    expect(file.name, '月光 01.JSON');
    expect(file.mediaType, 'application/json');
    uploaded.addAll(bytes);
  }
  @override
  Future<DshGoInvokeResult> complete(String request, String stream, String status) async {
    statuses.add(status);
    return const DshGoInvokeResult();
  }
}

void main() {
  testWidgets('iOS single plugin document streams once, cancel and limit do not upload', (tester) async {
    final original = FilePickerPlatform.instance;
    final picker = _Picker();
    FilePickerPlatform.instance = picker;
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <String>[];
    messenger.setMockMethodCallHandler(MethodNativeFilePlatform.channel, (call) async {
      calls.add(call.method);
      if (call.method == 'capabilities') return {'files': true};
      return null;
    });
    addTearDown(() {
      FilePickerPlatform.instance = original;
      messenger.setMockMethodCallHandler(MethodNativeFilePlatform.channel, null);
    });
    final host = MethodNativeFilePlatform(ios: true);
    final transport = _Transport();
    final runtime = NativeFileCoordinator(platform: host, transport: transport, gate: NativeFileGate());
    final now = DateTime.utc(2026);
    var serial = 0;
    Future<DshGoInvokeResult?> pick({bool gesture = true}) => runtime.execute(
      PickFileEffect(request: (++serial).toString().padLeft(32, 'a'), action: 'selected',
        images: false, maxFiles: 1, maxBytes: 300000, maxTotalBytes: 300000),
      pkg: 'test', stream: 'stream', userGesture: gesture, tappedAt: now, now: () => now, isCurrent: () => true);
    final bytes = Uint8List(262533)..last = 125;
    final file = _Picked(bytes);
    picker.file = file;
    await pick(gesture:false);
    expect(file.reads, 0);
    await pick();
    expect(file.reads, 1);
    expect(transport.uploaded, orderedEquals(bytes));
    picker.file = null;
    await pick();
    picker.file = _Picked(Uint8List(2), reported: 300001);
    await expectLater(pick(), throwsA(isA<NativeFileException>()));
    expect(picker.file!.reads, 0);
    picker.file = _Picked(Uint8List(300001));
    await expectLater(pick(), throwsA(isA<NativeFileException>()));
    expect(transport.uploaded.length, 262533);
    expect(transport.statuses, ['cancelled', 'selected', 'cancelled', 'error', 'error']);
    expect(calls, isNot(contains('pick')));
    await host.pick(const PickFileEffect(request: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', action: 'selected',
        images: true, maxFiles: 1, maxBytes: 8, maxTotalBytes: 8));
    expect(calls.last, 'pick');
  });
}
