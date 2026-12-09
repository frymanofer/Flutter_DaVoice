// The recognizer's text that was already sent, carried into the next request (2026-12-09 S20, React Native car agent): a request
// sent on the end-of-speech silence leaves Android's recognition session open, so after the reply the microphone's first results
// start with the OLD sentence ("Data voice hit the driver's seat to low Te." 3 s after "Could you say it again?" -> sent again as a
// new request). The recognizer may revise the old last word ("The?" -> "Te."). What was sent is cut off the front of the new text;
// nothing left = nothing new was said. Same rules as the React Native car app (src/conversation/carryOver.ts, shared fixture
// test/fixtures/carry_over.json).
import 'dart:math';

const _accents = {'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'é': 'e', 'ê': 'e', 'í': 'i', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ú': 'u', 'ü': 'u', 'ç': 'c'};
String _norm(String w) => w.toLowerCase().split('').map((c) => _accents[c] ?? c).join().replaceAll(RegExp('[^a-z0-9]'), '');

int _distance(String a, String b) {
  final d = List<int>.generate(b.length + 1, (j) => j);
  for (var i = 1; i <= a.length; i++) {
    var prev = d[0];
    d[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final keep = d[j];
      d[j] = min(min(d[j] + 1, d[j - 1] + 1), prev + (a[i - 1] == b[j - 1] ? 0 : 1));
      prev = keep;
    }
  }
  return d[b.length];
}

/// The recognizer's revision of the same word ("The" -> "Te"), not a new word.
bool _revised(String a, String b) => a == b || _distance(a, b) <= max(1, max(a.length, b.length) ~/ 3);

/// [text] without the already-sent [sent] at its front; null = it does not start with it (a new recognition session).
String? cutCarriedOver(String text, String sent) {
  final said = text.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  final old = sent.trim().split(RegExp(r'\s+')).map(_norm).where((w) => w.isNotEmpty).toList();
  if (old.length < 2) return null;
  final words = said.map(_norm).toList();
  var k = 0;
  while (k < old.length && k < words.length && words[k] == old[k]) {
    k++;
  }
  if (k < old.length - 1) return null;
  var rest = said.sublist(k);
  // the last old word revised ("The?" -> "Te.")
  if (k == old.length - 1 && rest.isNotEmpty && _revised(_norm(rest.first), old[k])) rest = rest.sublist(1);
  return rest.join(' ');
}

// what was sent last (one recognizer at a time)
String _sent = '';

/// The recognizer's text just went out as a request.
void noteSentSpeech(String text) => _sent = text.trim();

/// A new recognizer result without what was already sent ('' = nothing new yet).
String withoutCarriedOver(String text, {void Function(String)? log}) {
  if (_sent.isEmpty || text.isEmpty) return text;
  final cut = cutCarriedOver(text, _sent);
  if (cut == null) {
    _sent = ''; // a new session: its text is all new
    return text;
  }
  if (cut != text.trim()) log?.call('[STT] carried over from the last request, cut: "$text" -> "$cut"');
  return cut;
}
