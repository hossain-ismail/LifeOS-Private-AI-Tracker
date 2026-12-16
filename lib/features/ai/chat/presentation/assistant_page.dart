import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/translations/strings.dart';
import '../../../../core/layout/scale.dart';
import '../../../../shared/widgets/content_width.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../../../shared/widgets/segmented_choice.dart';
import '../../quickadd/presentation/quick_add_controller.dart';
import '../../quickadd/presentation/quick_add_page.dart';
import '../../voice/presentation/voice_controller.dart';
import 'chat_controller.dart';
import 'chat_view.dart';

enum AssistantTab { chat, add }

/// S05: the assistant behind the middle button. Chat to ask about your own
/// records, Add to write what you did.
class AssistantPage extends StatefulWidget {
  const AssistantPage({super.key});

  @override
  State<AssistantPage> createState() => _AssistantPageState();
}

class _AssistantPageState extends State<AssistantPage> {
  AssistantTab _tab = AssistantTab.chat;

  /// Home can open the assistant on the Add tab ('tab': 'add'), or with a
  /// question already asked ('ask': the question).
  @override
  void initState() {
    super.initState();
    final args = Get.arguments;
    if (args is! Map) return;
    if (args['tab'] == 'add') _tab = AssistantTab.add;
    final question = args['ask'];
    if (question is String) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Get.find<ChatController>().send(question);
      });
    }
  }

  void _show(AssistantTab tab) {
    if (tab == _tab) return;
    // Never keep listening on a box that is no longer in view.
    if (Get.isRegistered<VoiceController>()) {
      Get.find<VoiceController>().stop();
    }
    FocusScope.of(context).unfocus();
    setState(() => _tab = tab);
  }

  void _addFromChat(String text) {
    _show(AssistantTab.add);
    Get.find<QuickAddController>().submit(text);
  }

  @override
  Widget build(BuildContext context) {
    final side = ContentWidth.sidePadding(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(side, 12.w, side, 0),
              child: PageHeader(
                title: Strings.assistantTitle.text,
                subtitle: Strings.assistantSubtitle.text,
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(side, 10.w, side, 4.w),
              child: SegmentedChoice<AssistantTab>(
                options: [
                  (AssistantTab.chat, Strings.assistantTabChat.text),
                  (AssistantTab.add, Strings.assistantTabAdd.text),
                ],
                selected: _tab,
                onChanged: _show,
              ),
            ),
            Expanded(
              // Both stay alive, so switching loses nothing.
              child: IndexedStack(
                index: _tab.index,
                children: [
                  ChatView(onAdd: _addFromChat),
                  const QuickAddView(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
