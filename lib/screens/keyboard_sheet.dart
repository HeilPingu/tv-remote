import 'dart:async';

import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../drivers/tv_driver.dart';
import '../services/app_log.dart';

/// Opens the panel to type (or speak) into the TV's search box.
Future<void> showKeyboardSheet(BuildContext context, TvDriver driver,
    {bool startWithVoice = false}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => KeyboardSheet(driver: driver, startWithVoice: startWithVoice),
  );
}

class KeyboardSheet extends StatefulWidget {
  const KeyboardSheet({
    super.key,
    required this.driver,
    this.startWithVoice = false,
  });

  final TvDriver driver;
  final bool startWithVoice;

  @override
  State<KeyboardSheet> createState() => _KeyboardSheetState();
}

class _KeyboardSheetState extends State<KeyboardSheet> {
  final _ctrl = TextEditingController();
  final _speech = SpeechToText();
  Timer? _debounce;
  String _sent = ''; // what the TV has right now
  bool _speechReady = false;
  bool _listening = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.startWithVoice) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _voice());
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _speech.stop();
    _ctrl.dispose();
    super.dispose();
  }

  // Waits a moment after each letter, then sends everything at once.
  void _onChanged(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () => _send(text));
  }

  Future<void> _send(String text) async {
    final previous = _sent;
    _sent = text;
    try {
      await widget.driver.sendText(text, previous);
      if (_error != null && mounted) setState(() => _error = null);
    } on NotConnectedException {
      AppLog.add('Keyboard', 'not connected');
      if (mounted) setState(() => _error = 'Not connected to the TV');
    } catch (e) {
      AppLog.add('Keyboard', 'error: $e');
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    }
  }

  Future<void> _submit() async {
    _debounce?.cancel();
    if (_ctrl.text != _sent) await _send(_ctrl.text);
    try {
      await widget.driver.submitText();
    } catch (_) {}
    if (mounted) Navigator.pop(context);
  }

  Future<void> _clear() async {
    _debounce?.cancel();
    _ctrl.clear();
    await _send('');
  }

  Future<void> _voice() async {
    if (_listening) {
      await _speech.stop();
      setState(() => _listening = false);
      return;
    }
    if (!_speechReady) {
      _speechReady = await _speech.initialize(
        onStatus: (status) {
          AppLog.add('Voice', 'status: $status');
          if ((status == 'done' || status == 'notListening') && mounted) {
            setState(() => _listening = false);
          }
        },
        onError: (e) {
          AppLog.add('Voice', 'error: ${e.errorMsg} (permanent: ${e.permanent})');
          if (mounted) setState(() => _listening = false);
        },
      );
      AppLog.add('Voice', 'speech recognition available: $_speechReady');
    }
    if (!_speechReady) {
      setState(() => _error =
          'Voice recognition is not available (check the microphone permission).');
      return;
    }
    setState(() {
      _listening = true;
      _error = null;
    });
    await _speech.listen(onResult: _onSpeech);
  }

  void _onSpeech(SpeechRecognitionResult result) {
    final words = result.recognizedWords;
    _ctrl.value = TextEditingValue(
      text: words,
      selection: TextSelection.collapsed(offset: words.length),
    );
    if (result.finalResult) {
      AppLog.add('Voice', 'heard "${words}"');
      if (mounted) setState(() => _listening = false);
      _debounce?.cancel();
      _send(words);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Type on the TV', style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            'First open a search box on the TV (e.g. in YouTube or Netflix).',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  autofocus: !widget.startWithVoice,
                  textInputAction: TextInputAction.search,
                  onChanged: _onChanged,
                  onSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    hintText: _listening ? 'Listening…' : 'Search…',
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                tooltip: 'Voice search',
                onPressed: _voice,
                icon: Icon(_listening ? Icons.stop : Icons.mic),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              TextButton.icon(
                onPressed: _clear,
                icon: const Icon(Icons.backspace_outlined),
                label: const Text('Clear'),
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.search),
                label: const Text('Search'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
