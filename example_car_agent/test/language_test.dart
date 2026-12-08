import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_davoice/flutter_davoice_method_channel.dart';
import 'package:flutter_davoice/flutter_davoice_platform_interface.dart';
import 'package:flutter_davoice_car_agent/flow/app_language.dart';
import 'package:flutter_davoice_car_agent/main.dart';
import 'package:flutter_test/flutter_test.dart';

// The language screen (first): Brazilian Portuguese loads its own TTS model and STT locale.
void main() {
  tearDown(() => setCurrentAppLanguage('en'));

  testWidgets('Brazilian Portuguese loads the pt-BR model and recognizer', (tester) async {
    rootBundle.clear();
    FlutterDavoicePlatform.instance = MethodChannelFlutterDavoice();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final init = Completer<void>();
    Map? initArgs;
    const channels = [
      MethodChannel('flutter_davoice'),
      MethodChannel('flutter_wake_word'),
      MethodChannel('flutter.baseflow.com/permissions/methods'),
      MethodChannel('flutter_davoice/events'),
      MethodChannel('flutter_wake_word/events'),
      MethodChannel('plugins.flutter.io/path_provider'),
    ];
    messenger.setMockMethodCallHandler(channels[0], (call) async {
      if (call.method == 'initAll') {
        initArgs = call.arguments as Map;
        await init.future;
        return null;
      }
      if (call.method == 'changeVoice') return 0;
      if (call.method == 'setLicense') return true;
      return null;
    });
    messenger.setMockMethodCallHandler(channels[1], (call) async {
      if (call.method == 'getRecordingWav') return '';
      return call.method == 'setAudioRoutingConfig' ? null : true;
    });
    messenger.setMockMethodCallHandler(channels[2], (_) async => 1);
    messenger.setMockMethodCallHandler(channels[3], (_) async => null);
    messenger.setMockMethodCallHandler(channels[4], (_) async => null);
    messenger.setMockMethodCallHandler(channels[5], (_) async => '/tmp/davoice-flutter-language-test');
    addTearDown(() {
      for (final channel in channels) {
        messenger.setMockMethodCallHandler(channel, null);
      }
    });

    await tester.pumpWidget(const DavoiceExampleApp());
    expect(find.text('CHOOSE YOUR LANGUAGE'), findsOneWidget);
    expect(find.text('EN • English', findRichText: true), findsOneWidget);
    // English is selected by default (as the React Native example_car_agent, 2026-11-24); Brazilian Portuguese is second.
    expect(find.text('Continue with English'), findsOneWidget);
    await tester.tap(find.text('PT-BR • Português', findRichText: true));
    await tester.pump();
    await tester.tap(find.text('Continue with Português do Brasil'));
    await tester.pump();
    for (var i = 0; i < 30 && initArgs == null; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(currentAppLanguage, 'pt-BR');
    expect(initArgs?['model'], 'assets/models/model_ex2_portuguese_brv3.dm');
    expect(initArgs?['locale'], 'pt-BR');
    init.complete();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('English and Brazilian Portuguese only; "Other languages" tells how to contact DaVoice', (tester) async {
    rootBundle.clear();
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const DavoiceExampleApp());
    await tester.pump();
    // 2026-12-01 (as the React Native car agent): the car agent is tuned for these two; any other language: contact DaVoice
    expect(find.text('EN • English', findRichText: true), findsOneWidget);
    expect(find.text('PT-BR • Português', findRichText: true), findsOneWidget);
    expect(find.text('FR • Français', findRichText: true), findsNothing);
    expect(find.text('EL • Ελληνικά', findRichText: true), findsNothing);
    expect(find.text('2 LANGUAGES'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('language:other')));
    await tester.tap(find.byKey(const ValueKey('language:other')));
    // the screen animates for ever: fixed pumps, no pumpAndSettle
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('info@davoice.io'), findsOneWidget);
    expect(find.text('Send email'), findsOneWidget);
    expect(find.text('Copy address'), findsOneWidget);
    await tester.tap(find.text('Close'));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('info@davoice.io'), findsNothing);
    expect(find.text('CHOOSE YOUR LANGUAGE'), findsOneWidget);
    expect(currentAppLanguage, 'en');
    await tester.pumpWidget(const SizedBox());
  });
}
