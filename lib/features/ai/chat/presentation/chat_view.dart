import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/translations/strings.dart';
import '../../../../core/layout/scale.dart';
import '../../../../shared/widgets/content_width.dart';
import '../../voice/presentation/voice_bar.dart';
import '../../voice/presentation/voice_controller.dart';
import 'chat_controller.dart';
import '../../quickadd/presentation/quick_add_controller.dart';
import '../../quickadd/presentation/quick_add_page.dart';

/// The conversation: three example questions on top, bubbles, and the box.
class ChatView extends StatefulWidget {
  const ChatView({super.key});

  @override
  State<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<ChatView> {
  final ChatController _c = Get.find<ChatController>();
  final TextEditingController _text = TextEditingController();
  final ScrollController _scroll = ScrollController();
  late final Worker _follow;

  @override
  void initState() {
    super.initState();
    // Keep the newest bubble in view.
    _follow = ever(_c.messages, (_) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scroll.hasClients) return;
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      });
    });
  }

  @override
  void dispose() {
    _follow.dispose();
    _scroll.dispose();
    _text.dispose();
    super.dispose();
  }

  Future<void> _send([String? example]) async {
    final message = (example ?? _text.text).trim();
    if (message.isEmpty || _c.busy.value) return;
    if (example == null) _text.clear();
    await _c.send(message);
  }

  @override
  Widget build(BuildContext context) {
    final side = ContentWidth.sidePadding(context);
    final scheme = Theme.of(context).colorScheme;
    // One each for money, time and health, always at the top.
    final examples = [
      Strings.chatExampleSpent.text,
      Strings.chatExampleWork.text,
      Strings.chatExampleSleep.text,
    ];
    // One sideways row, so it never pushes the conversation off screen.
    final row = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.fromLTRB(side, 4.w, side, 6.w),
      child: Row(
        children: [
          for (final e in examples)
            Padding(
              padding: EdgeInsetsDirectional.only(end: 8.w),
              child: ActionChip(
                label: Text(e),
                side: BorderSide(color: scheme.outline),
                backgroundColor: scheme.surface,
                onPressed: () => _send(e),
              ),
            ),
        ],
      ),
    );
    // On a very short screen (a phone held sideways) there is no room to pin
    // it: it scrolls with the conversation instead.
    final pinned = MediaQuery.sizeOf(context).height >= 500;
    return Column(
      children: [
        if (pinned) row,
        Expanded(
          child: Obx(() {
            final messages = _c.messages.toList();
            final busy = _c.busy.value;
            return ListView(
              controller: _scroll,
              padding: EdgeInsets.fromLTRB(side, 8.w, side, 12.w),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                if (!pinned) row,
                if (messages.isEmpty) ...[
                  Text(
                    Strings.chatIntro.text,
                    style: TextStyle(
                      fontSize: 13.sp,
                      height: 1.4,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                for (var i = 0; i < messages.length; i++) ...[
                  _Bubble(message: messages[i]),
                  // The cards belong to the newest record only; the Add
                  // controller holds one message at a time.
                  if (messages[i].addText != null &&
                      i == messages.lastIndexWhere((m) => m.addText != null))
                    _RecordPanel(onTopic: (example) => _text.text = example),
                ],
                if (busy)
                  _Bubble(
                    message: ChatMessage(text: Strings.chatThinking.text),
                  ),
              ],
            );
          }),
        ),
        _Bar(text: _text, onSend: _send),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final mine = message.fromUser;
    final color = mine ? scheme.onPrimary : scheme.onSurface;
    final round = Radius.circular(18.w);
    final sharp = Radius.circular(5.w);
    final style = TextStyle(fontSize: 14.sp, height: 1.4, color: color);
    return Align(
      alignment: mine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Container(
        constraints: BoxConstraints(
          maxWidth:
              (MediaQuery.sizeOf(context).width -
                  2 * ContentWidth.sidePadding(context)) *
              0.86,
        ),
        margin: EdgeInsets.only(bottom: 10.w),
        padding: EdgeInsets.symmetric(horizontal: 15.w, vertical: 11.w),
        decoration: BoxDecoration(
          color: mine ? scheme.primary : scheme.surface,
          border: mine ? null : Border.all(color: scheme.outline),
          borderRadius: BorderRadiusDirectional.only(
            topStart: round,
            topEnd: round,
            bottomStart: mine ? round : sharp,
            bottomEnd: mine ? sharp : round,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message.text, style: style),
            for (final line in message.lines)
              Padding(
                padding: EdgeInsets.only(top: 5.w),
                child: Text(line, style: style),
              ),
          ],
        ),
      ),
    );
  }
}

/// The cards for the record just written, with their Save buttons.
class _RecordPanel extends StatelessWidget {
  const _RecordPanel({required this.onTopic});

  final void Function(String example) onTopic;

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<QuickAddController>()) return const SizedBox.shrink();
    final c = Get.find<QuickAddController>();
    return Padding(
      padding: EdgeInsets.only(bottom: 10.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Obx(
            () => c.busy.value
                ? Padding(
                    padding: EdgeInsets.only(bottom: 8.w),
                    child: Text(Strings.chatThinking.text),
                  )
                : const SizedBox.shrink(),
          ),
          QuickAddResults(controller: c, onTopic: onTopic),
          SizedBox(height: 8.w),
          const QuickAddModelNote(),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.text, required this.onSend});

  final TextEditingController text;
  final Future<void> Function() onSend;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = Get.find<ChatController>();
    final side = ContentWidth.sidePadding(context);
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outline)),
      ),
      padding: EdgeInsets.fromLTRB(side, 10.w, side, 10.w),
      // Scrolls inside itself on a small phone or with large text.
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.4,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const Key('chat_input'),
              controller: text,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              style: TextStyle(fontSize: 15.sp),
              decoration: InputDecoration(
                hintText: Strings.chatHint.text,
                hintMaxLines: 2,
                filled: true,
                fillColor: scheme.onSurface.withValues(alpha: 0.05),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 16.w,
                  vertical: 12.w,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18.w),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            if (Get.isRegistered<VoiceController>()) ...[
              SizedBox(height: 8.w),
              VoiceBar(text: text),
            ],
            SizedBox(height: 8.w),
            Obx(
              () => Align(
                alignment: AlignmentDirectional.centerEnd,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: Size(tapSize(), tapSize()),
                  ),
                  onPressed: c.busy.value ? null : onSend,
                  icon: Icon(Icons.send_rounded, size: 18.w),
                  label: Text(Strings.chatSend.text),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
