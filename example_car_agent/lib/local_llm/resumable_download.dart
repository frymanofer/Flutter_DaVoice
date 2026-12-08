// Downloads a url into a file, continuing where an earlier try stopped instead of starting again (as the React Native car agent's
// src/local_llm/resumableDownload.ts, 2026-11-24: the model and the pre-warmed states are ~430 MB each; one network stall used to throw
// the whole download away).
//
// - The bytes of a failed try stay in the file. The next try asks the server only for the rest (HTTP Range) and adds it to the end of
//   the file. A partial file left by an earlier app start is continued the same way.
// - Timeouts are for silence, not for the whole download: a try ends only after [stallTimeout] with no data at all.
// - Completes when the file is complete ([expectedBytes], when known); the caller checks the sha256 and moves the file into place.
import 'dart:async';
import 'dart:io';
import 'dart:math';

Future<void> downloadResumable({
  required String url,
  required String tmpPath,
  int? expectedBytes,
  void Function(double fractionComplete)? onProgress,
  int retries = 5,
  String log = '[download]',
  Duration connectTimeout = const Duration(seconds: 20),
  Duration stallTimeout = const Duration(seconds: 60),
  Duration Function(int attempt)? pause,
}) async {
  final file = File(tmpPath);
  for (var attempt = 0;; attempt++) {
    var have = await file.exists() ? await file.length() : 0;
    if (expectedBytes != null && have == expectedBytes) return;
    if (expectedBytes != null && have > expectedBytes) {
      await file.delete(); // not this file
      have = 0;
    }
    try {
      await _downloadRest(url, file, have, expectedBytes, onProgress, log, connectTimeout, stallTimeout);
      return;
    } catch (error) {
      if (attempt >= retries) rethrow;
      final now = await file.exists() ? await file.length() : 0;
      // ignore: avoid_print
      print('$log try ${attempt + 1} stopped at ${(now / 1e6).round()} MB ($error); continuing');
    }
    await Future<void>.delayed(pause?.call(attempt) ?? Duration(milliseconds: min(2000 * (attempt + 1), 10000)));
  }
}

/// One try from byte [from] on. Completes when the file is complete; throws when the try stopped (its bytes stay in the file).
Future<void> _downloadRest(
  String url,
  File file,
  int from,
  int? expectedBytes,
  void Function(double)? onProgress,
  String log,
  Duration connectTimeout,
  Duration stallTimeout,
) async {
  final client = HttpClient()..connectionTimeout = connectTimeout;
  try {
    final request = await client.getUrl(Uri.parse(url));
    if (from > 0) {
      request.headers.set(HttpHeaders.rangeHeader, 'bytes=$from-');
      // ignore: avoid_print
      print('$log continuing from ${(from / 1e6).round()} MB');
    }
    final response = await request.close().timeout(stallTimeout);
    final status = response.statusCode;
    if (status == HttpStatus.requestedRangeNotSatisfiable) {
      // nothing left to send: the partial file is already complete
      await response.drain<void>();
      return;
    }
    if (status != HttpStatus.ok && status != HttpStatus.partialContent) {
      await response.drain<void>();
      throw HttpException('HTTP $status');
    }
    // 200: the whole file (also when the server ignored the range): it replaces the partial one
    final start = status == HttpStatus.partialContent ? from : 0;
    final total = expectedBytes ?? (response.contentLength > 0 ? start + response.contentLength : 0);
    final sink = file.openWrite(mode: start == 0 ? FileMode.write : FileMode.append);
    var written = start;
    var lastReport = DateTime.fromMillisecondsSinceEpoch(0);
    try {
      await for (final chunk in response.timeout(stallTimeout)) {
        sink.add(chunk);
        written += chunk.length;
        final now = DateTime.now();
        if (total > 0 && onProgress != null && now.difference(lastReport).inMilliseconds >= 100) {
          lastReport = now;
          onProgress(min(1, written / total));
        }
      }
      await sink.flush();
    } finally {
      await sink.close();
    }
    if (total > 0 && written < total) throw HttpException('cut off at $written of $total bytes');
  } finally {
    client.close(force: true);
  }
}
