// The 3D car on the car screen, as the React Native car agent's src/redesign/Car3DView.tsx: the same three.js page
// (assets/car3d/car3d_viewer_blue.html, self-contained) in a web view. Display only: it reads the car state and never changes it.
//
// Protocol (the page was written for React Native's WebView): the page posts {type:'ready'} through window.ReactNativeWebView
// (here a JavaScript channel of that name); the app then sends {type:'state', state, lastAction} on every car change, and
// {type:'pause', on} while the agent works (the model needs every CPU core).
//
// Where no web view exists (widget tests), the 2D drawing (car_drawing.dart) is shown instead.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../car/car_state.dart';
import 'car_drawing.dart';
import 'theme.dart';

const _viewerAsset = 'assets/car3d/car3d_viewer_blue.html';

/// The car state in the shape the viewer reads (React Native's CarState: ambient is {on, color}).
Map<String, Object?> viewerState(CarState s) => {
  'windows': s.windows,
  'doors': s.doors,
  'locked': s.locked,
  'doorLocks': s.doorLocks,
  'sunroof': s.sunroof,
  'sunshade': s.sunshade,
  'trunk': s.trunk,
  'frunk': s.frunk,
  'chargePort': s.chargePort,
  'seatHeater': s.seatHeater,
  'seatVentilation': s.seatVentilation,
  'wheelHeater': s.wheelHeater,
  'defrost': s.defrost,
  'ambient': {'on': s.ambientOn, 'color': s.ambientColor},
  'call': s.call,
  'driving': s.driving,
  'temperature': s.temperature,
  'fan': s.fan,
  'volume': s.volume,
  'muted': s.muted,
};

Map<String, Object?> viewerAction(CarAction a) => {
  'id': a.id,
  'tool': a.tool,
  'args': a.args,
  'summary': a.summary,
  'ok': a.ok,
};

class Car3DView extends StatefulWidget {
  const Car3DView({super.key, this.paused = false, this.child});

  /// No rendering at all (set while the agent works).
  final bool paused;

  /// Drawn on top of the car (the stats row).
  final Widget? child;

  @override
  State<Car3DView> createState() => _Car3DViewState();
}

class _Car3DViewState extends State<Car3DView> {
  WebViewController? _web;
  bool _ready = false;
  bool _loaded = false;
  bool _touched = false;
  int? _sentActionId;

  @override
  void initState() {
    super.initState();
    if (WebViewPlatform.instance != null) {
      _web = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(C.bg)
        ..addJavaScriptChannel('ReactNativeWebView', onMessageReceived: (m) => _onMessage(m.message))
        ..setNavigationDelegate(NavigationDelegate(onPageStarted: (_) => _ready = false))
        ..loadFlutterAsset(_viewerAsset);
    }
    Car.instance.addListener(_send);
  }

  @override
  void didUpdateWidget(Car3DView old) {
    super.didUpdateWidget(old);
    if (old.paused != widget.paused && _ready) _post({'type': 'pause', 'on': widget.paused});
  }

  @override
  void dispose() {
    Car.instance.removeListener(_send);
    super.dispose();
  }

  void _post(Map<String, Object?> message) {
    // as React Native's WebView.postMessage: a 'message' event on the page's window
    _web?.runJavaScript('window.dispatchEvent(new MessageEvent("message", {data: ${jsonEncode(jsonEncode(message))}}));');
  }

  void _send() {
    if (!_ready) return;
    final actions = Car.instance.actions;
    final latest = actions.isEmpty ? null : actions.last;
    // The viewer turns the camera to the part and shows a tag for each lastAction, so an action is sent once: a later change
    // that is not a new action (Parked/Driving, reset) must not replay the previous one.
    final lastAction = latest != null && latest.id != _sentActionId ? viewerAction(latest) : null;
    _sentActionId = latest?.id;
    _post({'type': 'state', 'state': viewerState(Car.instance.state), 'lastAction': lastAction});
  }

  void _onMessage(String data) {
    Object? m;
    try {
      m = jsonDecode(data);
    } catch (_) {
      return;
    }
    if (m is! Map || m['type'] != 'ready') return;
    _ready = true;
    // The opening state carries no action: the car starts as it is, without replaying the last command.
    final actions = Car.instance.actions;
    _sentActionId = actions.isEmpty ? null : actions.last.id;
    _post({'type': 'state', 'state': viewerState(Car.instance.state), 'lastAction': null});
    if (widget.paused) _post({'type': 'pause', 'on': true});
    if (mounted) setState(() => _loaded = true);
  }

  @override
  Widget build(BuildContext context) {
    final web = _web;
    return ClipRect(
      child: ColoredBox(
        color: C.bg,
        child: Stack(
          children: [
            if (web != null)
              Positioned.fill(
                child: Listener(
                  onPointerDown: (_) {
                    if (!_touched) setState(() => _touched = true);
                  },
                  child: Semantics(label: '3D car. Drag to rotate.', child: WebViewWidget(
                      controller: web,
                      // the page gets every drag (it rotates the car)
                      gestureRecognizers: {Factory<OneSequenceGestureRecognizer>(() => EagerGestureRecognizer())},
                    ),
                  ),
                ),
              )
            else
              // no web view (tests): the 2D car
              Positioned.fill(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final w = (box.maxHeight * kCarAspect).clamp(0.0, box.maxWidth);
                    final actions = Car.instance.actions;
                    return w <= 0
                        ? const SizedBox()
                        : Center(
                            child: CarDrawing(state: Car.instance.state, latest: actions.isEmpty ? null : actions.last, width: w),
                          );
                  },
                ),
              ),
            if (web != null && !_loaded)
              IgnorePointer(
                child: Center(child: Text('Loading the 3D car…', style: inter(13, FontWeight.w500, C.mintLight))),
              ),
            if (web != null && _loaded && !_touched)
              Positioned(
                right: 12,
                top: 10,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: C.border),
                      color: const Color(0xB3080D0B),
                    ),
                    child: Text('Drag to rotate', style: inter(11, FontWeight.w400, C.text2)),
                  ),
                ),
              ),
            if (widget.child != null) widget.child!,
          ],
        ),
      ),
    );
  }
}
