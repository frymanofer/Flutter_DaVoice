// Which way the driver wants the volume, from their own words (2026-12-09 phone: "The volume is too high..." -> the model called
// set_volume {action: "up"}, twice, 15 -> 18). set_volume corrects an "up" / "down" that contradicts a clear complaint or request.
// Only clear phrases count; a sentence with words for both ways (or none) leaves the model's choice alone. Same rules as the React
// Native car app (src/car/volumeWords.ts, shared fixture test/fixtures/volume_direction.json).

const _accents = {'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'é': 'e', 'ê': 'e', 'í': 'i', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ú': 'u', 'ü': 'u', 'ç': 'c'};

// lower case, no accents, single spaces
String _fold(String s) => s
    .toLowerCase()
    .split('')
    .map((c) => _accents[c] ?? c)
    .join()
    .replaceAll('’', "'")
    .replaceAll(RegExp(r'\s+'), ' ');

const _sound = '(?:(?:the|o|a|esse|essa|this|that) )?(?:volume|sound|music|radio|it|this|that|som|musica)';
const _down = [
  'too (?:loud|high)',
  '(?:so|very|really|way) loud',
  '(?:hurts?|hurting) my ears',
  'quieter',
  'softer',
  '(?:turn|bring|put) $_sound down',
  '(?:turn|bring) down $_sound',
  '(?:lower|reduce|decrease) $_sound',
  'volume down',
  '(?:muito|bem|tao) alt[oa]',
  'alt[oa] demais',
  '(?:abaixa|abaixe|abaixar|diminui|diminua|diminuir|reduz|reduza)',
  '(?:baixa|baixe) $_sound',
  'mais baix[oa]',
  'estourando',
];
const _up = [
  'too (?:low|quiet|soft)',
  '(?:can\'t|cannot|can not|don\'t|do not) hear',
  '(?:barely|hardly) hear',
  'louder',
  '(?:turn|crank|pump|bring) $_sound up',
  '(?:turn|crank|pump) up $_sound',
  '(?:raise|increase|boost) $_sound',
  'volume up',
  '(?:muito|bem|tao) baix[oa]',
  'baix[oa] demais',
  '(?:aumenta|aumente|aumentar|sobe|suba|subir)',
  'mais alt[oa]',
  'nao (?:to|estou|consigo|da pra|da para) ouvi(?:ndo|r)',
];
RegExp _any(List<String> parts) => RegExp('(?<![a-z])(?:${parts.join('|')})(?![a-z])');
final _downRe = _any(_down);
final _upRe = _any(_up);

/// 'up' / 'down' when the words ask clearly for one way, else null.
String? volumeDirection(String userText) {
  final t = _fold(userText);
  final down = _downRe.hasMatch(t), up = _upRe.hasMatch(t);
  return down == up ? null : (down ? 'down' : 'up');
}
