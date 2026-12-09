// 2026-12-01 (as the React Native car agent's src/redesign/OtherLanguages.tsx): the language screen offers English and Brazilian
// Portuguese only (the car agent is tuned for them). Any other language: contact DaVoice. The last tile of the list opens this sheet:
// send an email (the phone's mail app) or copy the address to send it from another app.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'theme.dart';

/// The languages the first screen offers.
const offeredLanguages = ['en', 'pt-BR'];

const davoiceContactEmail = 'info@davoice.io';
const otherLanguagesTitle = 'Other languages';
const otherLanguagesSubtitle = 'Contact DaVoice';
const _subject = 'DaVoice car agent in another language';
const _body = 'Hi DaVoice,\n\nI would like to try the car agent in this language: \n';

Uri get _mailto => Uri.parse(
    'mailto:$davoiceContactEmail?subject=${Uri.encodeComponent(_subject)}&body=${Uri.encodeComponent(_body)}');

Future<void> showOtherLanguagesSheet(BuildContext context) => showDialog<void>(
      context: context,
      barrierColor: const Color(0x99000000),
      builder: (_) => const _OtherLanguagesSheet(),
    );

class _OtherLanguagesSheet extends StatefulWidget {
  const _OtherLanguagesSheet();

  @override
  State<_OtherLanguagesSheet> createState() => _OtherLanguagesSheetState();
}

class _OtherLanguagesSheetState extends State<_OtherLanguagesSheet> {
  String _note = '';
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _say(String text) {
    if (!mounted) return;
    setState(() => _note = text);
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 2500), () {
      if (mounted) setState(() => _note = '');
    });
  }

  Future<void> _sendEmail() async {
    var opened = false;
    try {
      opened = await launchUrl(_mailto, mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!opened) _say('No email app found. Copy the address and send it from any app.');
  }

  Future<void> _copyAddress() async {
    try {
      await Clipboard.setData(const ClipboardData(text: davoiceContactEmail));
      _say('Address copied');
    } catch (_) {
      _say('Copy failed. The address is $davoiceContactEmail');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF161B2A), // React Native: the Purple Blue CONTACT_PALETTE
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: C.tileBorder)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(otherLanguagesTitle, style: inter(20, FontWeight.w700, C.text)),
              const SizedBox(height: 8),
              Text('This demo speaks English and Brazilian Portuguese. For another language, contact DaVoice:',
                  style: inter(15, FontWeight.w400, C.text2, height: 21)),
              const SizedBox(height: 10),
              SelectableText(davoiceContactEmail, style: inter(17, FontWeight.w700, C.mintLight)),
              const SizedBox(height: 18),
              SizedBox(
                height: 50,
                child: FilledButton.icon(
                  key: const ValueKey('otherLanguages:email'),
                  style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF3E5BC2), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13))),
                  onPressed: () => unawaited(_sendEmail()),
                  icon: const Icon(Icons.mail_outline_rounded, color: Colors.white, size: 18),
                  label: Text('Send email', style: inter(16, FontWeight.w700, Colors.white)),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 50,
                child: OutlinedButton(
                  key: const ValueKey('otherLanguages:copy'),
                  style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFF3E5BC2), width: 1.5),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13))),
                  onPressed: () => unawaited(_copyAddress()),
                  child: Text('Copy address', style: inter(16, FontWeight.w700, C.mintLight)),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 18,
                child: Text(_note, textAlign: TextAlign.center, style: inter(13, FontWeight.w400, C.text2)),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text('Close', style: inter(15, FontWeight.w700, C.text2)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
