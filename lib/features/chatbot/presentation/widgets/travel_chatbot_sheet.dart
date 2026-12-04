import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/travel_chat_api.dart';
import '../../domain/chatbot_kind.dart';

class TravelChatbotSheet extends StatefulWidget {
  const TravelChatbotSheet({
    super.key,
    required this.kind,
    this.api,
  });

  final ChatbotKind kind;
  final TravelChatApi? api;

  /// Panel / FAB / menü düğmesinden tek giriş noktası.
  static Future<void> show(
    BuildContext context, {
    required ChatbotKind kind,
    TravelChatApi? api,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      barrierColor: Colors.black38,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
          child: FractionallySizedBox(
            heightFactor: 0.92,
            child: TravelChatbotSheet(kind: kind, api: api),
          ),
        );
      },
    );
  }

  @override
  State<TravelChatbotSheet> createState() => _TravelChatbotSheetState();
}

class _Line {
  const _Line({required this.isUser, required this.text});

  final bool isUser;
  final String text;
}

class _TravelChatbotSheetState extends State<TravelChatbotSheet> {
  late final TravelChatApi _api;
  late final bool _ownApiInstance;

  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final List<_Line> _lines = [];
  final List<Map<String, String>> _simpleHistory = [];

  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _ownApiInstance = widget.api == null;
    _api = widget.api ?? TravelChatApi();
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    if (_ownApiInstance) {
      _api.close();
    }
    super.dispose();
  }

  Future<void> _send(String raw) async {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || _busy) {
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
      _lines.add(_Line(isUser: true, text: trimmed));
      _input.clear();
    });

    _scrollNearEnd();

    try {
      final reply = await _api.chat(
        widget.kind,
        trimmed,
        simpleHistory:
            widget.kind == ChatbotKind.level1Basit ? List.from(_simpleHistory) : const [],
      );

      setState(() {
        _lines.add(_Line(isUser: false, text: reply));

        if (widget.kind == ChatbotKind.level1Basit) {
          _simpleHistory
            ..add({'role': 'user', 'content': trimmed})
            ..add({'role': 'assistant', 'content': reply});
          while (_simpleHistory.length > 20) {
            _simpleHistory.removeAt(0);
          }
        }
      });

      _scrollNearEnd();
    } on TravelChatApiException catch (e) {
      setState(() {
        _error = e.message;
        _lines.add(_Line(isUser: false, text: '[Hata] ${e.message}'));
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _lines.add(_Line(isUser: false, text: '[Hata] $e'));
      });
    } finally {
      setState(() => _busy = false);
      _scrollNearEnd();
    }
  }

  void _scrollNearEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!_scroll.hasClients) {
        return;
      }
      await _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundColor: AppColors.mint.withValues(alpha: .4),
              child: Icon(widget.kind.icon, color: AppColors.ink),
            ),
            title: Text(
              widget.kind.title,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              widget.kind.description,
              style: theme.textTheme.bodySmall?.copyWith(color: AppColors.slate),
            ),
            trailing: IconButton(
              tooltip: 'Kapat',
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.close_rounded),
            ),
          ),
          Divider(height: 1, color: AppColors.border.withValues(alpha: .85)),
          if (_error != null)
            Material(
              color: AppColors.saffron.withValues(alpha: .15),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                child: Row(
                  children: [
                    const Icon(Icons.wifi_find_rounded, size: 20, color: AppColors.slate),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _error!,
                        style: theme.textTheme.bodySmall?.copyWith(color: AppColors.ink),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              itemCount: _lines.length + (_busy ? 1 : 0),
              itemBuilder: (context, i) {
                if (_busy && i == _lines.length) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        ),
                        SizedBox(width: 12),
                        Text('Yanıt hazırlanıyor…'),
                      ],
                    ),
                  );
                }
                final line = _lines[i];
                final align =
                    line.isUser ? Alignment.centerRight : Alignment.centerLeft;
                final bg = line.isUser
                    ? AppColors.teal.withValues(alpha: .2)
                    : AppColors.paper;
                final radius = BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(line.isUser ? 16 : 4),
                  bottomRight: Radius.circular(line.isUser ? 4 : 16),
                );

                return Align(
                  alignment: align,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: radius,
                        border: Border.all(color: Colors.black.withValues(alpha: .04)),
                      ),
                      child: SelectableText(
                        line.text,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      minLines: 1,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText:
                            widget.kind == ChatbotKind.level3Agent
                                ? 'Örn: İstanbul için 3 günlük plan, hava ve etkinlikler…'
                                : 'Sorunu yazın…',
                        filled: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onSubmitted: _send,
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: _busy ? null : () => _send(_input.text),
                    child: const Icon(Icons.send_rounded, size: 22),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
