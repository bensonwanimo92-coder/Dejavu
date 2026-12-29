import 'dart:convert';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const _forest = Color(0xFF205D3B);
const _cream = Color(0xFFF8F6EE);
const _ink = Color(0xFF203B2C);
const _muted = Color(0xFF718071);

class AskBensonScreen extends StatefulWidget {
  const AskBensonScreen({super.key});

  @override
  State<AskBensonScreen> createState() => _AskBensonScreenState();
}

class _AskBensonScreenState extends State<AskBensonScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final _messages = <_AssistantMessage>[];
  bool _sending = false;

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send([String? suggested]) async {
    final text = (suggested ?? _controller.text).trim();
    if (text.isEmpty || _sending) return;
    setState(() {
      _messages.add(_AssistantMessage(role: 'user', text: text));
      _sending = true;
      _controller.clear();
    });
    _jumpToEnd();
    try {
      final history = _messages.length > 1
          ? _messages.take(_messages.length - 1).toList().take(8).map((m) => {
                'role': m.role == 'assistant' ? 'model' : 'user',
                'text': m.text,
              }).toList()
          : <Map<String, String>>[];
      final callable = FirebaseFunctions.instance.httpsCallable(
        'askBenson',
        options: HttpsCallableOptions(timeout: const Duration(seconds: 65)),
      );
      final result = await callable.call(<String, dynamic>{
        'message': text,
        'history': history,
      });
      final data = Map<String, dynamic>.from(result.data as Map);
      final answer = data['answer'];
      if (answer is! String || answer.trim().isEmpty) {
        throw StateError('Ask Benson returned an empty response.');
      }
      if (!mounted) return;
      setState(() => _messages.add(
        _AssistantMessage(role: 'assistant', text: answer.trim()),
      ));
    } on FirebaseFunctionsException catch (error) {
      if (!mounted) return;
      final message = error.code == 'failed-precondition'
          ? "Ask Wanimoo's planning service is not reachable yet. Your plans remain saved safely in Dejavu."
          : error.message ?? 'I could not connect just now. Please try again.';
      setState(() => _messages.add(
        _AssistantMessage(role: 'assistant', text: message),
      ));
    } catch (_) {
      if (!mounted) return;
      setState(() => _messages.add(const _AssistantMessage(
        role: 'assistant',
        text: 'Something went wrong while contacting Ask Benson. Please try again.',
      )));
    } finally {
      if (mounted) {
        setState(() => _sending = false);
        _jumpToEnd();
      }
    }
  }

  Future<void> _exportPrivateTrainingData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Prepare private AI training export?'),
        content: const Text(
          'This copies your own Dejavu project and plot details to the clipboard '
          'so you can upload them to your private Ask Wanimoo Colab session. '
          'Location, account IDs and private messages are excluded. Review project descriptions for personal details before uploading. Do not share the export.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Prepare export'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      final callable = FirebaseFunctions.instance.httpsCallable(
        'exportAskWanimooPlans',
        options: HttpsCallableOptions(timeout: const Duration(seconds: 30)),
      );
      final result = await callable.call(<String, dynamic>{
        'confirmTrainingData': true,
      });
      final data = Map<String, dynamic>.from(result.data as Map);
      final plans = data['plans'];
      if (plans is! List) throw StateError('Invalid training export.');
      final truncated = data['truncated'] == true;
      await Clipboard.setData(ClipboardData(
        text: const JsonEncoder.withIndent('  ').convert(plans),
      ));
      if (!mounted) return;
      final message = truncated
          ? 'Copied the first ${plans.length} plans. Export is capped; some plans were not included.'
          : 'Copied ${plans.length} private plan records. Paste into dejavu-plans.json in Colab.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 7),
      ));
    } on FirebaseFunctionsException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(error.message ?? 'Could not prepare the training export.'),
      ));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Could not prepare the training export. Please try again.'),
      ));
    }
  }

  void _jumpToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _cream,
      appBar: AppBar(
        backgroundColor: _cream,
        actions: [
          IconButton(
            tooltip: 'Prepare private AI training export',
            onPressed: _sending ? null : _exportPrivateTrainingData,
            icon: const Icon(Icons.file_download_outlined, color: _forest),
          ),
        ],
        title: const Row(children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: Color(0xFFE8EEDC),
            child: Icon(Icons.auto_awesome, color: _forest, size: 19),
          ),
          SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Ask Wanimoo', style: TextStyle(
              color: _ink, fontSize: 17, fontWeight: FontWeight.bold,
            )),
            Text('Private planning assistant · early mode', style: TextStyle(
              color: _muted, fontSize: 11,
            )),
          ]),
        ]),
      ),
      body: Column(children: [
        Expanded(
          child: _messages.isEmpty
              ? _welcome()
              : ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                  itemCount: _messages.length + (_sending ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == _messages.length) {
                      return const Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: EdgeInsets.all(12),
                          child: Text('Ask Benson is thinking…',
                            style: TextStyle(color: _muted, fontSize: 12)),
                        ),
                      );
                    }
                    final item = _messages[index];
                    final mine = item.role == 'user';
                    return Align(
                      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.sizeOf(context).width * .84,
                        ),
                        margin: const EdgeInsets.symmetric(vertical: 5),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: mine ? _forest : Colors.white,
                          borderRadius: BorderRadius.circular(17),
                        ),
                        child: SelectableText(item.text, style: TextStyle(
                          color: mine ? Colors.white : _ink,
                          height: 1.42, fontSize: 14,
                        )),
                      ),
                    );
                  },
                ),
        ),
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 9, 12, 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFEAE8DE))),
            ),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  minLines: 1,
                  maxLines: 5,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  decoration: const InputDecoration(
                    hintText: 'Ask about your plans…',
                    filled: true,
                    fillColor: _cream,
                    contentPadding: EdgeInsets.symmetric(horizontal: 15, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(22)),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _sending ? null : () => _send(),
                style: IconButton.styleFrom(
                  backgroundColor: _forest, foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.arrow_upward_rounded),
              ),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _welcome() => ListView(
    padding: const EdgeInsets.fromLTRB(22, 32, 22, 20),
    children: [
      const CircleAvatar(
        radius: 31,
        backgroundColor: Color(0xFFE8EEDC),
        child: Icon(Icons.auto_awesome, color: _forest, size: 30),
      ),
      const SizedBox(height: 18),
      const Text('Hello. I’m Ask Wanimoo.',
        style: TextStyle(color: _ink, fontSize: 25, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      const Text(
        'Let’s turn your ideas into a clear plan. I can help you think through projects, land, farming, house designs and budgets.',
        style: TextStyle(color: _muted, height: 1.5, fontSize: 14),
      ),
      const SizedBox(height: 25),
      const Text('TRY ASKING', style: TextStyle(
        color: _muted, fontSize: 10, letterSpacing: 1.5, fontWeight: FontWeight.bold,
      )),
      const SizedBox(height: 10),
      _suggestion('Help me organise my current projects.'),
      _suggestion('Calculate the area of a 30 by 40 metre plot.'),
      _suggestion('Help me create a planting plan for this season.'),
      _suggestion('What should I prioritise next?'),
      const SizedBox(height: 18),
      const Text(
        'Early mode can calculate plot areas and review your saved projects and notebook pages. It cannot change or delete your records. The trained from-scratch language model is still being prepared.',
        style: TextStyle(color: _muted, fontSize: 11, height: 1.4),
      ),
    ],
  );

  Widget _suggestion(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: OutlinedButton(
      onPressed: _sending ? null : () => _send(text),
      style: OutlinedButton.styleFrom(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        foregroundColor: _ink,
        side: const BorderSide(color: Color(0xFFDCE3D5)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
      child: Text(text),
    ),
  );
}

class _AssistantMessage {
  const _AssistantMessage({required this.role, required this.text});
  final String role;
  final String text;
}
