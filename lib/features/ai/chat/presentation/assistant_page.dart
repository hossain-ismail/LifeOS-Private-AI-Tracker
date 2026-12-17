import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/translations/strings.dart';
import '../../../../core/layout/scale.dart';
import '../../../../shared/widgets/content_width.dart';
import '../../../../shared/widgets/page_header.dart';
import 'chat_controller.dart';
import 'chat_view.dart';

class AssistantPage extends StatefulWidget {
  const AssistantPage({super.key});

  @override
  State<AssistantPage> createState() => _AssistantPageState();
}

class _AssistantPageState extends State<AssistantPage> {
  /// Home can open the assistant with a question already asked ('ask': the
  /// question).
  @override
  void initState() {
    super.initState();
    final args = Get.arguments;
    if (args is! Map) return;
    final question = args['ask'];
    if (question is String) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Get.find<ChatController>().send(question);
      });
    }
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
            const Expanded(child: ChatView()),
          ],
        ),
      ),
    );
  }
}
