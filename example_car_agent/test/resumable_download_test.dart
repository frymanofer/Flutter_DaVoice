// downloadResumable (lib/local_llm/resumable_download.dart): a download that stops continues from where it stopped (HTTP Range,
// appended), and a partial file from an earlier start is continued (as the React Native __tests__/resumableDownload.test.ts).
import 'dart:io';

import 'package:flutter_davoice_car_agent/local_llm/resumable_download.dart';
import 'package:flutter_test/flutter_test.dart';

final _file = List<int>.generate(100000, (i) => i % 251);

/// A local server on a raw socket (exact control over a dropped connection): each request takes the next step of [plan] (cut the
/// body off at `stopAt`, or answer `status`), else serves the file (honoring a Range header unless `ignoreRange`).
class _Server {
  _Server(this.server);
  final ServerSocket server;
  final plan = <Map<String, Object>>[];
  final ranges = <String?>[];

  static Future<_Server> start() async {
    final s = _Server(await ServerSocket.bind(InternetAddress.loopbackIPv4, 0));
    s.server.listen(s._handle);
    return s;
  }

  String get url => 'http://127.0.0.1:${server.port}/model.gguf';

  Future<void> _handle(Socket socket) async {
    final head = StringBuffer();
    await for (final data in socket) {
      head.write(String.fromCharCodes(data));
      if (head.toString().contains('\r\n\r\n')) break;
    }
    final range = RegExp(r'range: *bytes=(\d+)-', caseSensitive: false).firstMatch(head.toString());
    ranges.add(range == null ? null : 'bytes=${range.group(1)}-');
    final step = plan.isEmpty ? const <String, Object>{} : plan.removeAt(0);
    void headers(int status, String reason, int length, [String extra = '']) =>
        socket.add('HTTP/1.1 $status $reason\r\nContent-Length: $length\r\n${extra}Connection: close\r\n\r\n'.codeUnits);
    if (step['status'] != null) {
      headers(step['status'] as int, 'Error', 0);
      await socket.flush();
      await socket.close();
      return;
    }
    var from = 0;
    if (range != null && step['ignoreRange'] != true) {
      from = int.parse(range.group(1)!);
      if (from >= _file.length) {
        headers(416, 'Range Not Satisfiable', 0);
        await socket.flush();
        await socket.close();
        return;
      }
      headers(206, 'Partial Content', _file.length - from, 'Content-Range: bytes $from-${_file.length - 1}/${_file.length}\r\n');
    } else {
      headers(200, 'OK', _file.length);
    }
    final stopAt = step['stopAt'] as int?;
    socket.add(_file.sublist(from, stopAt ?? _file.length));
    await socket.flush();
    if (stopAt != null) {
      socket.destroy(); // the connection drops in the middle of the body
      return;
    }
    await socket.close();
  }
}

void main() {
  late Directory dir;
  late _Server server;
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('resumable');
    server = await _Server.start();
  });
  tearDown(() async {
    await server.server.close();
    await dir.delete(recursive: true);
  });

  Future<void> download(String path, {int? expected, int retries = 5}) => downloadResumable(
        url: server.url,
        tmpPath: path,
        expectedBytes: expected,
        retries: retries,
        pause: (_) => Duration.zero,
        log: '[test]',
      );

  test('stops twice, continues from the bytes it has; the file is complete and correct', () async {
    server.plan.addAll([
      {'stopAt': 30000},
      {'stopAt': 70000},
    ]);
    final path = '${dir.path}/m.download';
    await download(path, expected: _file.length);
    expect(await File(path).readAsBytes(), _file);
    expect(server.ranges, [null, 'bytes=30000-', 'bytes=70000-']);
  });

  test('a partial file from an earlier start is continued, not downloaded again', () async {
    final path = '${dir.path}/m.download';
    await File(path).writeAsBytes(_file.sublist(0, 40000));
    await download(path, expected: _file.length);
    expect(await File(path).readAsBytes(), _file);
    expect(server.ranges, ['bytes=40000-']);
  });

  test('a complete partial file: nothing is asked; the server says nothing is left (416): done', () async {
    final path = '${dir.path}/m.download';
    await File(path).writeAsBytes(_file);
    await download(path, expected: _file.length);
    expect(server.ranges, isEmpty);
    await download(path); // size unknown: asks for the rest, 416
    expect(server.ranges, ['bytes=100000-']);
    expect(await File(path).readAsBytes(), _file);
  });

  test('the server ignores the range and sends the whole file: it replaces the partial one', () async {
    final path = '${dir.path}/m.download';
    await File(path).writeAsBytes(_file.sublist(0, 500));
    server.plan.add({'ignoreRange': true});
    await download(path, expected: _file.length);
    expect(await File(path).readAsBytes(), _file);
  });

  test('a bigger file on disk is not this file: downloaded again from the start', () async {
    final path = '${dir.path}/m.download';
    await File(path).writeAsBytes(List<int>.filled(_file.length + 10, 7));
    await download(path, expected: _file.length);
    expect(await File(path).readAsBytes(), _file);
    expect(server.ranges, [null]);
  });

  test('gives up after the retries; the bytes it has stay for the next start', () async {
    server.plan.addAll([
      for (var i = 0; i < 3; i++) {'stopAt': 10000 * (i + 1)},
    ]);
    final path = '${dir.path}/m.download';
    await expectLater(download(path, expected: _file.length, retries: 2), throwsA(anything));
    expect(await File(path).length(), 30000);
  });

  test('HTTP errors are retried, then reported', () async {
    server.plan.addAll([
      {'status': 503},
      {'status': 404},
    ]);
    final path = '${dir.path}/m.download';
    await expectLater(download(path, expected: _file.length, retries: 1), throwsA(isA<HttpException>()));
    server.plan.add({'status': 503});
    await download(path, expected: _file.length, retries: 1);
    expect(await File(path).readAsBytes(), _file);
  });
}
