// The weather (port of the RN example_car_agent's src/car/weather.ts, 2026-12-08, user: "Add a get_weather tool with MET Norway").
// Answered by the app, like the questions about the car (state_answers.dart): the core's command scope sends weather questions to the
// remote assistant before the model sees them, and a new tool in the model's list would change its prompt (new pre-warmed states). So
// the app recognizes a weather question (English, Brazilian Portuguese), finds the place and asks MET Norway; the model never sees it.
//
// Place: a city the driver names ("in Berlin", "em Salvador") -> OpenStreetMap's Nominatim; "at my destination" -> the car's navigation
// destination; otherwise the phone's APPROXIMATE location (asked the first time, coarse only; rounded to 2 decimals, about 1 km, before
// it leaves the phone).
// Data: MET Norway Locationforecast 2.0 (https://api.met.no, CC BY 4.0; their terms: an identifying User-Agent, at most 4 decimals,
// respect Expires). Place search: Nominatim (© OpenStreetMap contributors, ODbL; at most 1 request a second, identifying User-Agent).
// Pure parts (detectWeatherQuestion, composeWeatherReply, summarize) are tested without the app (test/weather_test.dart, the same cases
// as the RN __tests__/weather.test.ts). The replies are the RN ones, word for word.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

enum WeatherDay { now, today, tomorrow }

class WeatherAsk {
  const WeatherAsk({required this.day, required this.rain, required this.place, required this.destination, this.placePhrase});

  final WeatherDay day;

  /// "Will it rain?", "Do I need an umbrella?": answered yes / no first.
  final bool rain;

  /// The place as the driver said it, or null (the phone's location).
  final String? place;

  /// "at my destination": the car's navigation destination.
  final bool destination;

  /// pt: the place with the driver's own preposition ("no Rio de Janeiro", "na Bahia"), or null ("em" and the place).
  final String? placePhrase;

  /// The RN app's log shape (JSON.stringify of its WeatherAsk).
  Map<String, Object?> toJson() =>
      {'day': day.name, 'rain': rain, 'place': place, 'destination': destination, 'placePhrase': placePhrase};

  @override
  String toString() => jsonEncode(toJson());
}

const _userAgent = 'DaVoiceCarAgent/1.0 https://davoice.io';
const _metUrl = 'https://api.met.no/weatherapi/locationforecast/2.0/compact';
const _nominatimUrl = 'https://nominatim.openstreetmap.org/search';
const _timeoutMs = 8000;

String? _langOf(String language) => language == 'en' ? 'en' : language == 'pt-BR' ? 'pt' : null;

// JavaScript's NFD + "remove combining marks" for the letters the two languages (and place names) use.
const _accents = 'àa áa âa ãa äa åa āa ăa ąa ǎa çc ćc ĉc ċc čc ďd èe ée êe ëe ēe ĕe ėe ęe ěe ĝg ğg ġg ģg ĥh ìi íi îi ïi ĩi īi ĭi įi ǐi ĵj ķk '
    'ĺl ļl ľl ñn ńn ņn ňn òo óo ôo õo öo ōo ŏo őo ǒo ŕr ŗr řr śs ŝs şs šs șs ţt ťt țt ùu úu ûu üu ũu ūu ŭu ůu űu ųu ǔu ŵw ýy ÿy ŷy źz żz žz';
final Map<String, String> _accentMap = {
  for (final pair in _accents.split(' '))
    if (pair.runes.length == 2) String.fromCharCode(pair.runes.first): String.fromCharCode(pair.runes.last),
};

/// Lower case, no accents, letters and digits only.
String _fold(String text) {
  final b = StringBuffer();
  for (final r in text.toLowerCase().runes) {
    final ch = String.fromCharCode(r);
    b.write(_accentMap[ch] ?? ch);
  }
  return b.toString().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
}

// ---- recognizing a weather question ----

final _cue = {
  'en': RegExp(r'\b(weather|forecast|rain|raining|rainy|snow|snowing|umbrella|sunny|thunderstorms?|storms?|drizzle|hail)\b'),
  'pt': RegExp(
      r'\b(previsao do tempo|previsao|clima|chuva|chover|chovendo|chuvoso|guarda chuva|neve|nevar|nevando|ensolarado|tempestade|trovoadas?|granizo|garoa|como (esta|ta|vai (estar|ficar)|fica) o tempo|o tempo (hoje|amanha|agora|la fora|em|no|na)|(vai (ter|fazer)|tem|faz) sol)\b'),
};
// a temperature word only with an outside / day word or a named place: "Is it going to be hot today?", "Qual a temperatura lá fora?"
final _temp = {
  'en': RegExp(r'\b(temperature|degrees|hot|cold|warm|freezing|chilly)\b'),
  'pt': RegExp(r'\b(temperatura|graus|calor|frio|quente|gelado|esfriar|esquentar)\b'),
};
final _out = {
  'en': RegExp(r'\b(outside|out there|outdoors|today|tomorrow|tonight|this (morning|afternoon|evening))\b'),
  'pt': RegExp(r'\b(la fora|hoje|amanha|de noite|a noite|a tarde|de manha|esta noite)\b'),
};
// a question or a request (a statement such as "it's raining" is not asked)
final _asks = {
  'en': RegExp(
      r'^(what|whats|how|hows|will|is|are|does|do|did|can|could|would|should|tell|check|give|show|get|any|look|find|need|i need|i wonder)\b'),
  'pt': RegExp(
      r'^(como|qual|quais|quanto|quantos|quantas|vai|sera|tem|esta|ta|me (diz|fala|conta|da)|ve|veja|verifica|confere|olha|preciso|devo|posso|pode)\b'),
};
// a car command with a car thing ("It's raining, close the windows", "tá frio, liga o aquecimento"): the agent's
final _command = {
  'en': RegExp(r'\b(open|close|shut|lock|unlock|turn|switch|set|raise|lower|roll|start|play|put|increase|decrease|crank|navigate|drive)\b'),
  'pt': RegExp(
      r'\b(abr\w*|fech\w*|liga|ligar|desliga\w*|coloca\w*|poe|bota|aumenta\w*|diminui\w*|baixa\w*|sobe|subir|levanta\w*|trava\w*|destrava\w*|toca|navega\w*|esquenta|aquece\w*|ajusta\w*|muda\w*)\b'),
};
final _carThing = {
  'en': RegExp(
      r'\b(windows?|sunroof|roof|doors?|wipers?|defrost\w*|seats?|ac|a c|air|fan|heater|heating|climate|music|radio|volume|trunk|car|lights?|cabin)\b'),
  'pt': RegExp(
      r'\b(janelas?|vidros?|teto|portas?|limpador\w*|desembaca\w*|bancos?|ar|ventilador|ventilacao|aquecimento|clima|musica|radio|som|volume|porta malas|carro|luz|luzes)\b'),
};
final _rain = {
  'en': RegExp(r'\b(rain|raining|rainy|umbrella|drizzle|showers?)\b'),
  'pt': RegExp(r'\b(chuva|chover|chovendo|chuvoso|guarda chuva|garoa)\b'),
};
final _general = {
  'en': RegExp(r'\b(weather|forecast|temperature|degrees)\b'),
  'pt': RegExp(r'\b(previsao|tempo|clima|temperatura|graus)\b'),
};
final _destination = {
  'en': RegExp(r'\b(my destination|the destination|where i m going|where we re going|where i am going|where we are going)\b'),
  'pt': RegExp(r'\b(no destino|meu destino|onde (eu )?(vou|estou indo)|onde (a gente|nos) (vai|vamos|esta indo))\b'),
};
final _tomorrow = {'en': RegExp(r'\btomorrow\b'), 'pt': RegExp(r'\bamanha\b')};
final _today = {
  'en': RegExp(r'\b(today|tonight|this (morning|afternoon|evening))\b'),
  'pt': RegExp(r'\b(hoje|esta noite|de noite|a noite|a tarde)\b'),
};
final _inHere = RegExp(r'\b(in here|inside|in the car|no carro|aqui dentro|dentro do carro)\b');

// "in Berlin" / "em Salvador": up to four words after the preposition, without the day words after them
final _place = {
  'en': RegExp(r"\b(?:in|at|for|near)\s+((?:[\p{L}][\p{L}'’.-]*)(?:\s+[\p{L}][\p{L}'’.-]*){0,3})", caseSensitive: false, unicode: true),
  'pt': RegExp(r"(?:^|\s)(em|no|na|nos|nas|para|pra|pro)\s+((?:[\p{L}][\p{L}'’.-]*)(?:\s+[\p{L}][\p{L}'’.-]*){0,3})",
      caseSensitive: false, unicode: true),
};
final _placeTail = {
  'en': RegExp(r'\s+(today|tomorrow|tonight|now|right now|this (morning|afternoon|evening|week)|please|later|at the moment)\b.*$',
      caseSensitive: false),
  'pt': RegExp(r'\s+(hoje|amanh[ãa]|agora|esta noite|de noite|à noite|a noite|à tarde|a tarde|de manh[ãa]|por favor|mais tarde)\b.*$',
      caseSensitive: false),
};
// what follows the preposition but is not a place: "in here", "for tomorrow", "pra mim", "no carro", "lá fora"
final _notPlace = {
  'en': RegExp(
      r'^(here|there|the car|my car|this car|the cabin|outside|the morning|the afternoon|the evening|the moment|a bit|a while|my area|the area|my city|my town|my location|me|us|you|today|tomorrow|tonight|now|the next|the weekend|this|that|it|my destination|the destination|where|the week|next)\b'),
  'pt': RegExp(
      r'^(aqui|ali|la|o carro|meu carro|este carro|esse carro|mim|nos|voce|hoje|amanha|agora|a noite|noite|a tarde|tarde|manha|o destino|meu destino|destino|minha cidade|minha regiao|minha area|a rua|rua|o fim de semana|semana|a semana|isso|isto|onde|o tempo|tempo|chuva|chover|o clima)\b'),
};
final _ptArticle = RegExp(r'^(no|na|nos|nas)$', caseSensitive: false);

({String place, String prep})? _placeIn(String userText, String lang) {
  // every "in X" / "em X" in turn: "a previsão para amanhã no Rio de Janeiro" -> not "amanhã", then "Rio de Janeiro"
  final text = userText.replaceAll(RegExp(r'[?!.,;:]+'), ' ');
  final re = _place[lang]!;
  var start = 0;
  while (start <= text.length) {
    final it = re.allMatches(text, start).iterator;
    if (!it.moveNext()) break;
    final m = it.current;
    final raw = lang == 'pt' ? m[2]! : m[1]!;
    final place = raw.replaceFirst(_placeTail[lang]!, '').trim();
    // pt: "no Rio", "na Bahia" keep their article; "em", "para", "pra", "pro" -> "em"
    final prep = lang == 'pt' && _ptArticle.hasMatch(m[1]!) ? m[1]!.toLowerCase() : lang == 'pt' ? 'em' : 'in';
    if (place.isNotEmpty && !_notPlace[lang]!.hasMatch(_fold(place))) return (place: place, prep: prep);
    start = m.start + 1; // the next preposition may sit inside this match ("para amanhã no Rio")
  }
  return null;
}

/// A weather question, or null (anything else: the car's or the agent's).
WeatherAsk? detectWeatherQuestion(String userText, String language) {
  final lang = _langOf(language);
  if (lang == null) return null;
  final f = _fold(userText);
  if (f.isEmpty) return null;
  if (_command[lang]!.hasMatch(f) && _carThing[lang]!.hasMatch(f)) return null;
  // a temperature word about the cabin ("the temperature in here", "no carro") is the car's
  if (_inHere.hasMatch(f)) return null;
  final found = _placeIn(userText, lang);
  final place = found?.place;
  final destination = _destination[lang]!.hasMatch(f);
  final cue = _cue[lang]!.hasMatch(f) || (_temp[lang]!.hasMatch(f) && (_out[lang]!.hasMatch(f) || place != null || destination));
  if (!cue) return null;
  final asks = userText.contains('?') || _asks[lang]!.hasMatch(f) || _general[lang]!.hasMatch(f);
  if (!asks) return null;
  final day = _tomorrow[lang]!.hasMatch(f) ? WeatherDay.tomorrow : _today[lang]!.hasMatch(f) ? WeatherDay.today : WeatherDay.now;
  final rain = _rain[lang]!.hasMatch(f) && !_general[lang]!.hasMatch(f);
  return WeatherAsk(
    day: day,
    rain: rain,
    place: destination ? null : place,
    destination: destination,
    placePhrase: !destination && found != null && lang == 'pt' ? '${found.prep} ${found.place}' : null,
  );
}

// ---- the forecast ----

enum WeatherKind {
  clearsky,
  fair,
  partlycloudy,
  cloudy,
  fog,
  lightrain,
  rain,
  heavyrain,
  lightrainshowers,
  rainshowers,
  heavyrainshowers,
  sleet,
  lightsnow,
  snow,
  heavysnow,
  thunder,
}

/// MET's symbol code ("lightrainshowers_day", "heavysnowshowersandthunder_night") as one of the kinds the replies name.
WeatherKind kindOf(String symbol) {
  final s = symbol.replaceFirst(RegExp(r'_(day|night|polartwilight)$'), '');
  if (s.contains('thunder')) return WeatherKind.thunder;
  if (s.contains('sleet')) return WeatherKind.sleet;
  if (s.contains('snow')) {
    return s.startsWith('heavy') ? WeatherKind.heavysnow : s.startsWith('light') ? WeatherKind.lightsnow : WeatherKind.snow;
  }
  if (s.contains('rainshowers')) {
    return s.startsWith('heavy')
        ? WeatherKind.heavyrainshowers
        : s.startsWith('light')
            ? WeatherKind.lightrainshowers
            : WeatherKind.rainshowers;
  }
  if (s.contains('rain')) {
    return s.startsWith('heavy') ? WeatherKind.heavyrain : s.startsWith('light') ? WeatherKind.lightrain : WeatherKind.rain;
  }
  const plain = {'clearsky', 'fair', 'partlycloudy', 'cloudy', 'fog'};
  if (plain.contains(s)) return WeatherKind.values.byName(s);
  return WeatherKind.cloudy;
}

const _wet = {
  WeatherKind.lightrain,
  WeatherKind.rain,
  WeatherKind.heavyrain,
  WeatherKind.lightrainshowers,
  WeatherKind.rainshowers,
  WeatherKind.heavyrainshowers,
  WeatherKind.sleet,
  WeatherKind.lightsnow,
  WeatherKind.snow,
  WeatherKind.heavysnow,
  WeatherKind.thunder,
};
// the strongest is named when it rains at all
const _severity = [
  WeatherKind.thunder,
  WeatherKind.heavyrain,
  WeatherKind.heavysnow,
  WeatherKind.heavyrainshowers,
  WeatherKind.snow,
  WeatherKind.sleet,
  WeatherKind.rain,
  WeatherKind.rainshowers,
  WeatherKind.lightsnow,
  WeatherKind.lightrain,
  WeatherKind.lightrainshowers,
  WeatherKind.fog,
  WeatherKind.cloudy,
  WeatherKind.partlycloudy,
  WeatherKind.fair,
  WeatherKind.clearsky,
];

const _cond = <String, Map<WeatherKind, String>>{
  'en': {
    WeatherKind.clearsky: ', with clear skies',
    WeatherKind.fair: ', with mostly clear skies',
    WeatherKind.partlycloudy: ' and partly cloudy',
    WeatherKind.cloudy: ' and cloudy',
    WeatherKind.fog: ', with fog',
    WeatherKind.lightrain: ', with light rain',
    WeatherKind.rain: ', with rain',
    WeatherKind.heavyrain: ', with heavy rain',
    WeatherKind.lightrainshowers: ', with light showers',
    WeatherKind.rainshowers: ', with showers',
    WeatherKind.heavyrainshowers: ', with heavy showers',
    WeatherKind.sleet: ', with sleet',
    WeatherKind.lightsnow: ', with light snow',
    WeatherKind.snow: ', with snow',
    WeatherKind.heavysnow: ', with heavy snow',
    WeatherKind.thunder: ', with thunderstorms',
  },
  'pt': {
    // 2026-12-08 TTS check (brv3, Rich, 5x + faster-whisper): "céu" was heard as "seu" and "com trovoadas" as one word; these pass 5/5
    WeatherKind.clearsky: ', sem nenhuma nuvem',
    WeatherKind.fair: ', com poucas nuvens',
    WeatherKind.partlycloudy: ', e o tempo está parcialmente nublado',
    WeatherKind.cloudy: ', e o tempo está nublado',
    WeatherKind.fog: ', com neblina',
    WeatherKind.lightrain: ', com chuva fraca',
    WeatherKind.rain: ', com chuva',
    WeatherKind.heavyrain: ', com chuva forte',
    WeatherKind.lightrainshowers: ', com pancadas de chuva fracas',
    WeatherKind.rainshowers: ', com pancadas de chuva',
    WeatherKind.heavyrainshowers: ', com pancadas de chuva fortes',
    WeatherKind.sleet: ', com chuva e neve',
    WeatherKind.lightsnow: ', com neve fraca',
    WeatherKind.snow: ', com neve',
    WeatherKind.heavysnow: ', com neve forte',
    WeatherKind.thunder: ', com chuva e trovoadas',
  },
};
// pt "today" / "tomorrow": the cloudy ones in the future tense (", com o tempo nublado" was 4/5 in that sentence)
const _condPtLater = {
  WeatherKind.partlycloudy: ', e o tempo vai ficar parcialmente nublado',
  WeatherKind.cloudy: ', e o tempo vai ficar nublado',
};

class WeatherSummary {
  const WeatherSummary({required this.temp, required this.min, required this.max, required this.kind, required this.wet});
  final int temp;
  final int min;
  final int max;
  final WeatherKind kind;
  final bool wet;

  WeatherSummary copyWith({WeatherKind? kind, bool? wet}) =>
      WeatherSummary(temp: temp, min: min, max: max, kind: kind ?? this.kind, wet: wet ?? this.wet);
}

/// JavaScript's Math.round (halves go up, also below zero).
int _jsRound(num x) {
  final r = x.floorToDouble();
  return (x - r >= 0.5 ? r + 1 : r).toInt();
}

/// A number as JavaScript prints it in a template string (12 -> "12", -23.55 -> "-23.55").
String _jsNum(double v) => v.isFinite && v == v.truncateToDouble() && v.abs() < 1e21 ? v.toInt().toString() : v.toString();

double _round2(double v) {
  final x = v * 100;
  final r = x.floorToDouble();
  return (x - r >= 0.5 ? r + 1 : r) / 100;
}

Map<String, dynamic>? _map(Object? v) => v is Map ? v.cast<String, dynamic>() : null;

/// The time of a forecast entry in ms (null: unreadable, as JavaScript's NaN, never in a period).
int? _timeOf(Map<String, dynamic> s) {
  final t = s['time'];
  return t is String ? DateTime.tryParse(t)?.millisecondsSinceEpoch : null;
}

num? _airTemperature(Map<String, dynamic> s) {
  final t = _map(_map(_map(_map(s['data'])?['instant'])?['details']))?['air_temperature'];
  return t is num ? t : null;
}

Map<String, dynamic>? _next(Map<String, dynamic> s, String key) => _map(_map(s['data'])?[key]);
String? _symbol(Map<String, dynamic>? next) {
  final c = _map(next?['summary'])?['symbol_code'];
  return c is String ? c : null;
}

/// The forecast for `day` at the place's local time (`offsetMinutes` east of UTC): the temperature now, the lowest and highest in the
/// period, what the sky does (the strongest rain or snow if any, else the most common sky) and whether rain or snow is expected.
WeatherSummary? summarize(Object? forecast, WeatherDay day, DateTime now, int offsetMinutes) {
  final raw = _map(_map(forecast)?['properties'])?['timeseries'];
  final series = raw is List ? [for (final s in raw) if (_map(s) != null) _map(s)!] : <Map<String, dynamic>>[];
  if (series.isEmpty) return null;
  final nowMs = now.millisecondsSinceEpoch;
  final nowLocal = DateTime.fromMillisecondsSinceEpoch(nowMs + offsetMinutes * 60000, isUtc: true);
  final dayStart = DateTime.utc(nowLocal.year, nowLocal.month, nowLocal.day).millisecondsSinceEpoch - offsetMinutes * 60000;
  final from = day == WeatherDay.tomorrow ? dayStart + 86400000 : nowMs - 3600000;
  final to = day == WeatherDay.tomorrow
      ? dayStart + 2 * 86400000
      : day == WeatherDay.today
          ? dayStart + 86400000
          : nowMs + 3 * 3600000;
  var inPeriod = series.where((s) {
    final t = _timeOf(s);
    return t != null && t >= from && t < to;
  }).toList();
  // late at night "today" has (almost) nothing left: the next hours instead
  if (inPeriod.length < 2 && day == WeatherDay.today) {
    inPeriod = series.where((s) {
      final t = _timeOf(s);
      return t != null && t >= nowMs - 3600000;
    }).take(4).toList();
  }
  if (inPeriod.isEmpty) inPeriod = series.take(1).toList();
  final temps = [for (final s in inPeriod) if (_airTemperature(s) != null) _airTemperature(s)!];
  final first = series.firstWhere((s) {
    final t = _timeOf(s);
    return t != null && t >= nowMs - 3600000;
  }, orElse: () => series.first);
  final num tempNow = _airTemperature(first) ?? (temps.isNotEmpty ? temps.first : 0);
  final kinds = <WeatherKind>[];
  num precipitation = 0;
  for (final s in inPeriod) {
    final next = _next(s, 'next_1_hours') ?? _next(s, 'next_6_hours');
    if (next == null) continue;
    kinds.add(kindOf(_symbol(next)!));
    final amount = _map(next['details'])?['precipitation_amount'];
    precipitation += amount is num ? amount : 0;
  }
  if (kinds.isEmpty) {
    kinds.add(kindOf(_symbol(_next(first, 'next_6_hours')) ?? _symbol(_next(first, 'next_12_hours')) ?? 'cloudy'));
  }
  final wetKinds = kinds.where(_wet.contains).toList();
  // a trace of rain in one hour isn't "rain expected": at least 0.5 mm in the period, or wet symbols for two hours
  final wet = wetKinds.isNotEmpty && (precipitation >= 0.5 || wetKinds.length >= 2);
  WeatherKind kind;
  if (wet) {
    kind = _severity.firstWhere(wetKinds.contains, orElse: () => wetKinds.first);
  } else {
    final dry = kinds.where((k) => !_wet.contains(k)).toList();
    final counts = <WeatherKind, int>{};
    for (final k in dry.isNotEmpty ? dry : kinds) {
      counts[k] = (counts[k] ?? 0) + 1;
    }
    final entries = counts.entries.toList()
      ..sort((a, b) => b.value != a.value ? b.value - a.value : _severity.indexOf(a.key) - _severity.indexOf(b.key));
    kind = entries.first.key;
    if (_wet.contains(kind)) kind = WeatherKind.cloudy;
  }
  final range = temps.isNotEmpty ? temps : [tempNow];
  return WeatherSummary(
    temp: _jsRound(tempNow),
    min: _jsRound(range.reduce((a, b) => a < b ? a : b)),
    max: _jsRound(range.reduce((a, b) => a > b ? a : b)),
    kind: kind,
    wet: wet,
  );
}

// ---- what the driver hears ----
// pt-BR (temporary rule, until the pt-BR voice model is fixed): every sentence about six words or more, synthesized and understood 5/5.

const _messages = <String, Map<String, String>>{
  'en': {
    'noPermission': 'I need your location to check the weather here. You can also name a city.',
    'noLocation': "I couldn't get your location right now. You can also name a city.",
    'failed': "I couldn't get the weather right now. Please try again in a moment.",
    'noDestination': "There's no destination set right now, so I can't check the weather there.",
  },
  'pt': {
    'noPermission': 'Preciso da sua localização para ver o tempo aqui. Você também pode dizer o nome de uma cidade.',
    'noLocation': 'Não consegui pegar a sua localização agora. Você também pode dizer o nome de uma cidade.',
    'failed': 'Não consegui ver a previsão do tempo agora. Tente de novo daqui a pouco.',
    'noDestination': 'Não tem nenhum destino definido agora, então não consigo ver o tempo lá.',
  },
};

/// key: noPermission, noLocation, failed or noDestination.
String weatherMessage(String language, String key) => _messages[_langOf(language) ?? 'en']![key]!;

String placeNotFound(String language, String place) => _langOf(language) == 'pt'
    ? 'Não encontrei nenhum lugar chamado $place. Pode repetir o nome da cidade?'
    : "I couldn't find a place called $place. Could you say the city again?";

const _fillers = <String, List<String>>{
  'en': ['Let me check the latest forecast.', 'Let me see what the weather looks like.'],
  'pt': ['Deixa eu ver a previsão mais recente.', 'Boa pergunta, vou olhar o tempo para você.'],
};
var _fillerVariant = 0;

/// Said while the forecast is fetched (never the same twice in a row).
String weatherFiller(String language) {
  final list = _fillers[_langOf(language) ?? 'en']!;
  return list[_fillerVariant++ % list.length];
}

/// The reply: "Right now it's 22 degrees and cloudy." / "Amanhã em Berlim a temperatura vai ficar entre 2 e 6 graus, com chuva fraca."
String composeWeatherReply(WeatherAsk ask, WeatherSummary summary, String language, String? placeName) {
  final lang = _langOf(language) ?? 'en';
  final cond = (lang == 'pt' && ask.day != WeatherDay.now ? _condPtLater[summary.kind] : null) ?? _cond[lang]![summary.kind]!;
  final hasPlace = placeName != null && placeName.isNotEmpty;
  if (lang == 'pt') {
    final em = hasPlace
        ? ' ${ask.placePhrase != null && ask.placePhrase!.isNotEmpty && ask.place == placeName ? ask.placePhrase : 'em $placeName'}'
        : '';
    final when = ask.day == WeatherDay.tomorrow
        ? 'para amanhã'
        : ask.day == WeatherDay.today
            ? 'para hoje'
            : 'nas próximas horas';
    final rain = ask.rain
        ? summary.wet
            ? 'Sim, a previsão é de chuva $when$em. '
            : 'Não, a previsão não indica chuva $when$em. '
        : '';
    final main = ask.day == WeatherDay.now
        ? 'Agora está fazendo ${summary.temp} graus$em$cond.'
        : '${ask.day == WeatherDay.tomorrow ? 'Amanhã' : 'Hoje'}$em a temperatura vai ficar entre ${summary.min} e ${summary.max} graus$cond.';
    return rain + main;
  }
  final inPlace = hasPlace ? ' in $placeName' : '';
  final when = ask.day == WeatherDay.tomorrow
      ? 'tomorrow'
      : ask.day == WeatherDay.today
          ? 'today'
          : 'in the next few hours';
  final rain = ask.rain ? (summary.wet ? 'Yes, rain is expected $when$inPlace. ' : 'No, no rain is expected $when$inPlace. ') : '';
  final main = ask.day == WeatherDay.now
      ? "Right now it's ${summary.temp} degrees$inPlace$cond."
      : '${ask.day == WeatherDay.tomorrow ? 'Tomorrow' : 'Today'}$inPlace it will be between ${summary.min} and ${summary.max} degrees$cond.';
  return rain + main;
}

// ---- getting it (network, location) ----

/// The phone's approximate position, or [WeatherPosition.deniedPermission] (no permission).
class WeatherPosition {
  const WeatherPosition(this.lat, this.lon) : denied = false;
  const WeatherPosition._denied()
      : lat = 0,
        lon = 0,
        denied = true;
  static const deniedPermission = WeatherPosition._denied();
  final double lat;
  final double lon;
  final bool denied;
}

class WeatherDeps {
  const WeatherDeps({required this.fetchJson, required this.position, required this.now, required this.deviceOffsetMinutes});
  final Future<Object?> Function(String url) fetchJson;

  /// The phone's approximate position, [WeatherPosition.deniedPermission] (no permission) or null (not available).
  final Future<WeatherPosition?> Function() position;
  final DateTime Function() now;

  /// The phone's own offset from UTC in minutes (east positive).
  final int Function() deviceOffsetMinutes;
}

typedef _Place = ({double lat, double lon, String name});
final _forecastCache = <String, ({int until, Object? data})>{};
final _placeCache = <String, _Place?>{};

/// For tests: forget the cached forecasts and places.
void clearWeatherCache() {
  _forecastCache.clear();
  _placeCache.clear();
}

/// JavaScript's Number(x) for Nominatim's "lat"/"lon" strings.
double _toNum(Object? v) {
  if (v is num) return v.toDouble();
  if (v is String) return v.trim().isEmpty ? 0 : double.tryParse(v.trim()) ?? double.nan;
  return double.nan;
}

Future<_Place?> _findPlace(WeatherDeps deps, String place, String lang) async {
  final key = '$lang|${_fold(place)}';
  if (_placeCache.containsKey(key)) return _placeCache[key];
  final url = '$_nominatimUrl?q=${Uri.encodeComponent(place)}&format=jsonv2&limit=1&accept-language=${lang == 'pt' ? 'pt-BR' : 'en'}';
  final found = await deps.fetchJson(url);
  final first = found is List && found.isNotEmpty ? _map(found.first) : null;
  final _Place? hit = first != null ? (lat: _toNum(first['lat']), lon: _toNum(first['lon']), name: place) : null;
  _placeCache[key] = hit != null && hit.lat.isFinite && hit.lon.isFinite ? hit : null;
  return _placeCache[key];
}

Future<Object?> _forecastAt(WeatherDeps deps, double lat, double lon) async {
  final key = '${_jsNum(_round2(lat))},${_jsNum(_round2(lon))}';
  final cached = _forecastCache[key];
  if (cached != null && cached.until > deps.now().millisecondsSinceEpoch) return cached.data;
  final data = await deps.fetchJson('$_metUrl?lat=${_jsNum(_round2(lat))}&lon=${_jsNum(_round2(lon))}');
  // MET updates about once an hour; 10 minutes keeps repeated questions off their servers
  _forecastCache[key] = (until: deps.now().millisecondsSinceEpoch + 10 * 60000, data: data);
  return data;
}

/// The whole answer for `ask` (never throws: a failure is said as a sentence). destination: the car's navigation destination.
Future<String> answerWeather(WeatherAsk ask, String language, {String? destination, WeatherDeps? deps}) async {
  final d = deps ?? _defaultDeps();
  final lang = _langOf(language) ?? 'en';
  final hasDestination = destination != null && destination.isNotEmpty;
  try {
    double lat, lon;
    String? placeName;
    int offset;
    final named = ask.destination ? destination : ask.place;
    if (ask.destination && !hasDestination) return weatherMessage(language, 'noDestination');
    if (named != null && named.isNotEmpty) {
      final found = await _findPlace(d, named, lang);
      if (found == null) return placeNotFound(language, named);
      lat = found.lat;
      lon = found.lon;
      placeName = named;
      // the place's own day: its time zone from the longitude (close enough for "today" / "tomorrow")
      offset = _jsRound(found.lon / 15) * 60;
    } else {
      final here = await d.position();
      if (here != null && here.denied) return weatherMessage(language, 'noPermission');
      if (here == null) return weatherMessage(language, 'noLocation');
      lat = here.lat;
      lon = here.lon;
      offset = d.deviceOffsetMinutes();
    }
    final summary = summarize(await _forecastAt(d, lat, lon), ask.day, d.now(), offset);
    if (summary == null) return weatherMessage(language, 'failed');
    final reply = composeWeatherReply(ask, summary, language, placeName);
    debugPrint('[Weather] ${ask.day.name}${ask.rain ? ' rain' : ''} ${placeName != null ? '"$placeName"' : 'here'} -> $reply');
    return reply;
  } catch (error) {
    debugPrint('[Weather] failed: $error');
    return weatherMessage(language, 'failed');
  }
}

Future<Object?> _fetchJsonWithTimeout(String url) async {
  final client = HttpClient()..userAgent = _userAgent;
  try {
    return await () async {
      final request = await client.getUrl(Uri.parse(url));
      request.headers.set(HttpHeaders.userAgentHeader, _userAgent);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode < 200 || response.statusCode > 299) throw HttpException('HTTP ${response.statusCode}');
      return jsonDecode(body);
    }()
        .timeout(const Duration(milliseconds: _timeoutMs));
  } finally {
    client.close(force: true);
  }
}

WeatherDeps _defaultDeps() => WeatherDeps(
      fetchJson: _fetchJsonWithTimeout,
      position: _approximatePosition,
      now: DateTime.now,
      deviceOffsetMinutes: () => DateTime.now().timeZoneOffset.inMinutes,
    );

/// The phone's approximate position: coarse permission only, asked the first time it is needed (the permission first, waiting for the
/// user's answer with no timeout; only then the position with its own 8 s timeout).
Future<WeatherPosition?> _approximatePosition() async {
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
  if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) return WeatherPosition.deniedPermission;
  WeatherPosition rounded(Position p) => WeatherPosition(_round2(p.latitude), _round2(p.longitude));
  try {
    // a position up to 30 minutes old is good enough for the weather
    final last = await Geolocator.getLastKnownPosition();
    if (last != null && DateTime.now().difference(last.timestamp) < const Duration(minutes: 30)) return rounded(last);
    final p = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.low, timeLimit: Duration(milliseconds: _timeoutMs)),
    );
    return rounded(p);
  } on PermissionDeniedException {
    return WeatherPosition.deniedPermission;
  } catch (error) {
    debugPrint('[Weather] location not available: $error');
    return null;
  }
}
