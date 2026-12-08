// The weather (lib/car/weather.dart): which sentences are weather questions (and which stay with the car / the agent), the place, the
// day, and the replies from a real MET Norway forecast (fixtures/met_sao_paulo.json, compact, fetched 2026-12-08 12:00 UTC). The same
// cases as the RN example's __tests__/weather.test.ts.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_davoice_car_agent/car/weather.dart';
import 'package:flutter_test/flutter_test.dart';

final Object? forecast = jsonDecode(File('test/fixtures/met_sao_paulo.json').readAsStringSync());
final now0 = DateTime.parse('2026-12-08T12:00:00Z');
const sp = -180; // São Paulo, UTC-3

/// The fields the RN case checks (toMatchObject: only these).
void expectAsk(WeatherAsk? ask, Map<String, Object?> want) {
  expect(ask, isNotNull);
  final got = ask!.toJson();
  want.forEach((k, v) => expect(got[k], v, reason: k));
}

WeatherSummary s0 = const WeatherSummary(temp: 22, min: 18, max: 27, kind: WeatherKind.cloudy, wet: false);

void main() {
  group('weather questions', () {
    final yes = <(String, String, Map<String, Object?>)>[
      ('en', "What's the weather today?", {'day': 'today', 'rain': false, 'place': null}),
      ('en', "What's the weather like?", {'day': 'now', 'place': null}),
      ('en', "What's the temperature outside?", {'day': 'now'}),
      ('en', 'How cold is it outside?', {'day': 'now'}),
      ('en', 'Is it going to be hot today?', {'day': 'today'}),
      ('en', 'Will it rain tomorrow?', {'day': 'tomorrow', 'rain': true}),
      ('en', 'Do I need an umbrella today?', {'day': 'today', 'rain': true}),
      ('en', "What's the weather like in Berlin?", {'place': 'Berlin', 'day': 'now'}),
      ('en', 'What is the weather in Sao Paulo tomorrow?', {'place': 'Sao Paulo', 'day': 'tomorrow'}),
      ('en', 'Can you check the weather for New York today?', {'place': 'New York', 'day': 'today'}),
      ('en', "What's the weather at my destination?", {'destination': true, 'place': null}),
      ('en', 'Tell me the weather forecast.', {'day': 'now'}),
      ('pt-BR', 'Como está o tempo hoje?', {'day': 'today', 'place': null}),
      ('pt-BR', 'Vai chover hoje?', {'day': 'today', 'rain': true}),
      ('pt-BR', 'Qual é a previsão do tempo?', {'day': 'now'}),
      ('pt-BR', 'Qual a temperatura lá fora?', {'day': 'now'}),
      ('pt-BR', 'Vai fazer calor hoje?', {'day': 'today'}),
      ('pt-BR', 'Como está o clima lá fora?', {'day': 'now'}),
      ('pt-BR', 'Vai chover amanhã em Salvador?', {'day': 'tomorrow', 'rain': true, 'place': 'Salvador', 'placePhrase': 'em Salvador'}),
      (
        'pt-BR',
        'Qual a previsão do tempo para amanhã no Rio de Janeiro?',
        {'day': 'tomorrow', 'place': 'Rio de Janeiro', 'placePhrase': 'no Rio de Janeiro'}
      ),
      ('pt-BR', 'Como está o tempo na Bahia?', {'day': 'now', 'place': 'Bahia', 'placePhrase': 'na Bahia'}),
      ('pt-BR', 'Como vai estar o tempo no destino?', {'destination': true}),
    ];
    for (final (lang, text, want) in yes) {
      test('$lang "$text"', () => expectAsk(detectWeatherQuestion(text, lang), want));
    }

    const no = <(String, String)>[
      ('en', "It's raining, close the windows."),
      ('en', 'Set the temperature to 22 degrees.'),
      ('en', "What's the temperature in here?"),
      ('en', "I'm cold."),
      ('en', 'Turn up the heat, it is cold outside.'),
      ('en', 'Open the sunroof.'),
      ('en', 'Navigate to Berlin.'),
      ('en', "It's raining."),
      ('pt-BR', 'Tá chovendo, fecha as janelas.'),
      ('pt-BR', 'Coloca a temperatura em 22 graus.'),
      ('pt-BR', 'Tá frio, liga o aquecimento.'),
      ('pt-BR', 'Liga o clima.'),
      ('pt-BR', 'Quanto tempo falta para chegar?'),
      ('pt-BR', 'Qual a temperatura no carro?'),
      ('pt-BR', 'Abre o teto solar.'),
      ('de', 'Wie ist das Wetter?'),
    ];
    for (final (lang, text) in no) {
      test('not weather: $lang "$text"', () => expect(detectWeatherQuestion(text, lang), isNull));
    }
  });

  group('the forecast', () {
    test('symbol codes', () {
      expect(kindOf('lightrainshowers_day'), WeatherKind.lightrainshowers);
      expect(kindOf('heavysnowshowersandthunder_night'), WeatherKind.thunder);
      expect(kindOf('partlycloudy_polartwilight'), WeatherKind.partlycloudy);
      expect(kindOf('lightssleetshowers_day'), WeatherKind.sleet);
    });

    test('now / today / tomorrow from the São Paulo fixture', () {
      final now = summarize(forecast, WeatherDay.now, now0, sp)!;
      expect(now.temp, 22);
      final today = summarize(forecast, WeatherDay.today, now0, sp)!;
      final tomorrow = summarize(forecast, WeatherDay.tomorrow, now0, sp)!;
      for (final s in [now, today, tomorrow]) {
        expect(s.min, lessThanOrEqualTo(s.max));
        expect(s.max, lessThan(45));
        expect(s.min, greaterThan(0));
      }
      // the fixture has rain showers this afternoon (2.2 mm in the next 6 hours)
      expect(today.wet, isTrue);
    });

    test('replies, English and Brazilian Portuguese', () {
      final s = s0;
      final wet = s0.copyWith(kind: WeatherKind.lightrain, wet: true);
      WeatherAsk ask(WeatherDay day, {bool rain = false, String? place, String? placePhrase}) =>
          WeatherAsk(day: day, rain: rain, place: place, destination: false, placePhrase: placePhrase);
      expect(composeWeatherReply(ask(WeatherDay.now), s, 'en', null), "Right now it's 22 degrees and cloudy.");
      expect(composeWeatherReply(ask(WeatherDay.tomorrow, place: 'Berlin'), wet, 'en', 'Berlin'),
          'Tomorrow in Berlin it will be between 18 and 27 degrees, with light rain.');
      expect(composeWeatherReply(ask(WeatherDay.today, rain: true), s, 'en', null),
          'No, no rain is expected today. Today it will be between 18 and 27 degrees and cloudy.');
      expect(composeWeatherReply(ask(WeatherDay.now), s, 'pt-BR', null), 'Agora está fazendo 22 graus, e o tempo está nublado.');
      expect(composeWeatherReply(ask(WeatherDay.today), s, 'pt-BR', null),
          'Hoje a temperatura vai ficar entre 18 e 27 graus, e o tempo vai ficar nublado.');
      expect(
          composeWeatherReply(
              ask(WeatherDay.now, place: 'Rio de Janeiro', placePhrase: 'no Rio de Janeiro'), s, 'pt-BR', 'Rio de Janeiro'),
          'Agora está fazendo 22 graus no Rio de Janeiro, e o tempo está nublado.');
      expect(composeWeatherReply(ask(WeatherDay.tomorrow, rain: true, place: 'Salvador'), wet, 'pt-BR', 'Salvador'),
          'Sim, a previsão é de chuva para amanhã em Salvador. Amanhã em Salvador a temperatura vai ficar entre 18 e 27 graus, com chuva fraca.');
    });
  });

  group('getting it', () {
    setUp(clearWeatherCache);
    final urls = <String>[];
    WeatherDeps deps({Future<Object?> Function(String url)? fetchJson, Future<WeatherPosition?> Function()? position}) {
      urls.clear();
      return WeatherDeps(
        fetchJson: fetchJson ??
            (url) async {
              urls.add(url);
              if (url.contains('nominatim')) {
                return url.contains('Nowhereville') ? <Object?>[] : [
                    {'lat': '-12.97', 'lon': '-38.50'}
                  ];
              }
              return forecast;
            },
        position: position ?? () async => const WeatherPosition(-23.5512, -46.6334),
        now: () => now0,
        deviceOffsetMinutes: () => sp,
      );
    }

    const here = WeatherAsk(day: WeatherDay.now, rain: false, place: null, destination: false);

    test('here: the phone position, rounded to 2 decimals before it is sent', () async {
      final reply = await answerWeather(here, 'en', deps: deps());
      expect(reply, startsWith("Right now it's 22 degrees"));
      expect(urls[0], contains('lat=-23.55&lon=-46.63'));
      expect(urls[0], contains('api.met.no/weatherapi/locationforecast/2.0/compact'));
    });

    test('a named place is looked up; an unknown one is asked again', () async {
      final reply = await answerWeather(const WeatherAsk(day: WeatherDay.tomorrow, rain: false, place: 'Salvador', destination: false),
          'pt-BR', deps: deps());
      expect(reply, matches(RegExp(r'^Amanhã em Salvador a temperatura vai ficar entre \d+ e \d+ graus, com ')));
      expect(urls[0], contains('nominatim.openstreetmap.org/search?q=Salvador'));
      expect(
          await answerWeather(const WeatherAsk(day: WeatherDay.now, rain: false, place: 'Nowhereville', destination: false), 'en',
              deps: deps()),
          "I couldn't find a place called Nowhereville. Could you say the city again?");
    });

    test('no permission, no position, no destination, offline', () async {
      expect(await answerWeather(here, 'en', deps: deps(position: () async => WeatherPosition.deniedPermission)),
          startsWith('I need your location'));
      expect(await answerWeather(here, 'pt-BR', deps: deps(position: () async => null)), startsWith('Não consegui pegar a sua localização'));
      expect(
          await answerWeather(const WeatherAsk(day: WeatherDay.now, rain: false, place: null, destination: true), 'en', deps: deps()),
          startsWith("There's no destination set"));
      expect(await answerWeather(here, 'en', deps: deps(fetchJson: (url) async => throw Exception('offline'))),
          "I couldn't get the weather right now. Please try again in a moment.");
    });
  });
}
