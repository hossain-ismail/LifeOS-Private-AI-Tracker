import '../../../../app/edition.dart';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/translations/strings.dart';
import '../../../../core/layout/scale.dart';
import '../../../../shared/format/current_language.dart';
import '../../../../shared/widgets/content_width.dart';
import '../../../../shared/widgets/option_sheet.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../../../shared/widgets/soft_card.dart';
import '../../../finance/domain/account_type.dart';
import '../../../finance/domain/category.dart';
import '../../../finance/presentation/finance_labels.dart';
import '../../guardrails/domain/guardrail_pipeline.dart';
import '../../guardrails/domain/text_normalizer.dart';
import '../domain/quick_add_card.dart';
import '../domain/quick_add_item.dart';
import '../domain/quick_add_parser.dart';
import 'quick_add_controller.dart';
import 'quick_add_labels.dart';

/// S05: write what you did; check the cards; press Save on the ones you want.
/// The page on its own; the assistant shows [QuickAddView] as its Add tab.
class QuickAddPage extends StatelessWidget {
  const QuickAddPage({super.key});

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: SafeArea(child: QuickAddView(showHeader: true)));
}

class QuickAddView extends StatefulWidget {
  const QuickAddView({super.key, this.showHeader = false});

  /// The title with a back button (not needed inside the assistant).
  final bool showHeader;

  @override
  State<QuickAddView> createState() => _QuickAddViewState();
}

class _QuickAddViewState extends State<QuickAddView> {
  final TextEditingController _text = TextEditingController();
  final QuickAddController _c = Get.find<QuickAddController>();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  /// The message just sent. It leaves the box and is shown faded as the hint,
  /// so pressing Add again cannot send it twice by accident. It is forgotten
  /// when the screen closes.
  String _previous = '';

  Future<void> _send() async {
    FocusScope.of(context).unfocus();
    final message = _text.text;
    if (message.trim().isEmpty) {
      await _c.submit(message);
      return;
    }
    setState(() {
      _previous = message.trim();
      _text.clear();
    });
    await _c.submit(message);
  }

  @override
  Widget build(BuildContext context) {
    final side = ContentWidth.sidePadding(context);
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(side, 16.w, side, 16.w),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              if (widget.showHeader) ...[
                PageHeader(title: Strings.quickTitle.text),
                SizedBox(height: 10.w),
              ],
              Text(
                Strings.quickIntro.text,
                style: TextStyle(
                  fontSize: 13.sp,
                  height: 1.4,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              SizedBox(height: 14.w),
              QuickAddResults(
                controller: _c,
                onTopic: (example) => _text.text = example,
              ),
              SizedBox(height: 12.w),
              const QuickAddModelNote(),
            ],
          ),
        ),
        _InputBar(text: _text, previous: _previous, onSend: _send),
      ],
    );
  }
}

/// The bottom bar of the chat (the design's input bar): a rounded box to
/// write in, and Add.
class _InputBar extends StatelessWidget {
  const _InputBar({
    required this.text,
    required this.previous,
    required this.onSend,
  });

  final TextEditingController text;
  final String previous;
  final Future<void> Function() onSend;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = Get.find<QuickAddController>();
    final side = ContentWidth.sidePadding(context);
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outline)),
      ),
      padding: EdgeInsets.fromLTRB(side, 10.w, side, 10.w),
      // On a small phone, or with large text, the bar scrolls inside itself
      // instead of pushing the answers off the screen.
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.45,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const Key('quick_input'),
              controller: text,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.newline,
              style: TextStyle(fontSize: 15.sp),
              decoration: InputDecoration(
                hintText: previous.isEmpty
                    ? (Edition.medical
                              ? Strings.quickHint
                              : Strings.quickHintPlay)
                          .text
                    : previous,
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
            SizedBox(height: 8.w),
            Obx(
              () => Align(
                alignment: AlignmentDirectional.centerEnd,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: Size(tapSize(), tapSize()),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16.w),
                    ),
                  ),
                  onPressed: c.busy.value ? null : onSend,
                  icon: Icon(Icons.auto_awesome, size: 18.w),
                  label: Text(
                    c.busy.value
                        ? Strings.quickWorking.text
                        : Strings.quickSend.text,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The records, questions and answers for the last message. Used by the Add
/// page and inside the chat.
class QuickAddResults extends StatelessWidget {
  const QuickAddResults({required this.controller, required this.onTopic});

  final QuickAddController controller;
  final void Function(String example) onTopic;

  @override
  Widget build(BuildContext context) => Obx(() {
    final c = controller;
    final scheme = Theme.of(context).colorScheme;
    final reply = c.reply.value;
    final cards = c.cards.toList();
    final questions = c.questions.toList();
    final unclear = c.unclear.toList();
    final answer = c.askAnswer.value;
    final nothing =
        c.searched.value &&
        cards.isEmpty &&
        questions.isEmpty &&
        unclear.isEmpty &&
        reply == null &&
        answer == null &&
        !c.notUnderstood.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (reply != null)
          Padding(
            padding: EdgeInsets.only(bottom: 12.w),
            child: SoftCard(
              padding: EdgeInsets.all(14.w),
              child: Text(
                reply,
                style: TextStyle(
                  fontSize: 14.sp,
                  height: 1.4,
                  color: scheme.onSurface,
                ),
              ),
            ),
          ),
        if (answer != null)
          Padding(
            padding: EdgeInsets.only(bottom: 12.w),
            child: SoftCard(
              padding: EdgeInsets.all(14.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    answer.text,
                    style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w700,
                      height: 1.4,
                      color: scheme.onSurface,
                    ),
                  ),
                  for (final line in answer.lines)
                    Padding(
                      padding: EdgeInsets.only(top: 6.w),
                      child: Text(
                        line,
                        style: TextStyle(
                          fontSize: 13.5.sp,
                          height: 1.35,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        if (c.notUnderstood.value)
          Padding(
            padding: EdgeInsets.only(bottom: 12.w),
            child: Text(
              Strings.askNotUnderstood.text,
              style: TextStyle(
                fontSize: 13.sp,
                height: 1.4,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        if (c.showTopics.value)
          Padding(
            padding: EdgeInsets.only(bottom: 12.w),
            child: Wrap(
              spacing: 8.w,
              runSpacing: 8.w,
              children: [
                for (final t in Topic.values)
                  ActionChip(
                    label: Text(c.topic(t).label),
                    onPressed: () => onTopic(c.topic(t).example),
                  ),
              ],
            ),
          ),
        for (var i = 0; i < cards.length; i++) ...[
          _CardTile(index: i, state: cards[i]),
          SizedBox(height: 12.w),
        ],
        for (var i = 0; i < questions.length; i++) ...[
          _QuestionTile(index: i, question: questions[i]),
          SizedBox(height: 12.w),
        ],
        for (final u in unclear)
          Padding(
            padding: EdgeInsets.only(bottom: 8.w),
            child: Text(
              Strings.quickUnclear.withParams({'text': u}),
              style: TextStyle(fontSize: 13.sp, color: scheme.onSurfaceVariant),
            ),
          ),
        if (nothing)
          Text(
            Strings.quickNothing.text,
            style: TextStyle(
              fontSize: 13.sp,
              height: 1.4,
              color: scheme.onSurfaceVariant,
            ),
          ),
        if (cards.where((s) => s.canSave).length > 1)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: Size(tapSize(), tapSize()),
              ),
              onPressed: c.saveAll,
              child: Text(Strings.quickSaveAll.text),
            ),
          ),
      ],
    );
  });
}

IconData _icon(QuickAddKind k) => switch (k) {
  QuickAddKind.expense => Icons.south_west,
  QuickAddKind.income => Icons.north_east,
  QuickAddKind.transfer => Icons.swap_horiz,
  QuickAddKind.time => Icons.schedule,
  QuickAddKind.sleep => Icons.bedtime_outlined,
  QuickAddKind.bp => Icons.favorite_border,
  QuickAddKind.glucose => Icons.water_drop_outlined,
  QuickAddKind.weight => Icons.monitor_weight_outlined,
  QuickAddKind.exercise => Icons.directions_walk,
  QuickAddKind.medicine => Icons.medication_outlined,
};

class _CardTile extends StatelessWidget {
  const _CardTile({required this.index, required this.state});

  final int index;
  final CardState state;

  @override
  Widget build(BuildContext context) {
    final c = Get.find<QuickAddController>();
    final scheme = Theme.of(context).colorScheme;
    final card = state.card;
    final language = currentLanguage();
    final saved = state.status == CardStatus.saved;
    final saving = state.status == CardStatus.saving;
    final details = QuickAddLabels.details(
      card,
      language,
      c.context.clock.value.today(),
    );
    return Semantics(
      container: true,
      child: SoftCard(
        padding: EdgeInsets.all(14.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  _icon(card.source.kind),
                  size: 18.w,
                  color: saved ? scheme.primary : AppColors.indigo,
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    QuickAddLabels.kind(card.source.kind),
                    style: TextStyle(
                      fontSize: 12.5.sp,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                if (saved)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_circle,
                        size: 18.w,
                        color: scheme.primary,
                      ),
                      SizedBox(width: 4.w),
                      Text(
                        Strings.quickSaved.text,
                        style: TextStyle(
                          fontSize: 12.5.sp,
                          fontWeight: FontWeight.w800,
                          color: scheme.primary,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            SizedBox(height: 6.w),
            Text(
              QuickAddLabels.headline(card, c.context.currency.value, language),
              style: TextStyle(
                fontSize: 20.sp,
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
            ),
            SizedBox(height: 4.w),
            Text(
              details.join(' · '),
              style: TextStyle(fontSize: 13.sp, color: scheme.onSurfaceVariant),
            ),
            for (final w in card.warnings)
              Padding(
                padding: EdgeInsets.only(top: 8.w),
                child: Text(
                  QuickAddLabels.warning(w).text,
                  style: TextStyle(
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.amber,
                  ),
                ),
              ),
            for (final p in card.problems)
              Padding(
                padding: EdgeInsets.only(top: 8.w),
                child: Text(
                  QuickAddLabels.problem(p).text,
                  style: TextStyle(
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w700,
                    color: scheme.error,
                  ),
                ),
              ),
            if (state.status == CardStatus.failed)
              Padding(
                padding: EdgeInsets.only(top: 8.w),
                child: Text(
                  Strings.quickSaveFailed.text,
                  style: TextStyle(
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w700,
                    color: scheme.error,
                  ),
                ),
              ),
            if (!saved) ...[
              SizedBox(height: 10.w),
              Wrap(
                spacing: 8.w,
                runSpacing: 8.w,
                children: [
                  ..._fixes(context, c, state),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: Size(tapSize(), tapSize()),
                    ),
                    onPressed: state.canSave ? () => c.save(index) : null,
                    child: Text(
                      saving
                          ? Strings.quickSaving.text
                          : Strings.quickSave.text,
                    ),
                  ),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: Size(tapSize(), tapSize()),
                    ),
                    onPressed: saving ? null : () => c.remove(index),
                    child: Text(Strings.quickRemove.text),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Buttons that settle what the card is missing or got wrong.
  List<Widget> _fixes(BuildContext context, QuickAddController c, CardState s) {
    final card = s.card;
    final problems = card.problems;
    final kind = card.source.kind;
    Widget button(String label, VoidCallback onTap) => OutlinedButton(
      style: OutlinedButton.styleFrom(minimumSize: Size(tapSize(), tapSize())),
      onPressed: onTap,
      child: Text(label),
    );
    final out = <Widget>[];
    final isMoney =
        kind == QuickAddKind.expense ||
        kind == QuickAddKind.income ||
        kind == QuickAddKind.transfer;
    if (isMoney &&
        (problems.contains(CardProblem.unknownAccount) ||
            problems.contains(CardProblem.sameAccount) ||
            card.canSave)) {
      final label = kind == QuickAddKind.transfer
          ? Strings.quickChooseAccount.text
          : Strings.quickChooseAccount.text;
      out.add(
        button(label, () async {
          final id = await _pickAccount(
            context,
            c,
            Strings.quickChooseAccount.text,
          );
          if (id != null) c.chooseAccount(index, id);
        }),
      );
      if (kind == QuickAddKind.transfer) {
        out.add(
          button(Strings.quickChooseToAccount.text, () async {
            final id = await _pickAccount(
              context,
              c,
              Strings.quickChooseToAccount.text,
            );
            if (id != null) c.chooseToAccount(index, id);
          }),
        );
      }
    }
    if ((kind == QuickAddKind.expense || kind == QuickAddKind.income) &&
        card.canSave) {
      out.add(
        button(
          Strings.quickKindExpense.text == ''
              ? ''
              : categoryLabelOrDefault(card),
          () async {
            final type = kind == QuickAddKind.income
                ? CategoryType.income
                : CategoryType.expense;
            final cats = (c.data?.categories ?? const <Category>[])
                .where((x) => x.type == type && !x.archived)
                .toList();
            final id = await showOptionSheet<String>(
              context,
              title: Strings.quickChooseCategory.text,
              options: [
                for (final x in cats)
                  OptionItem(
                    value: x.id,
                    title: categoryLabel(x),
                    icon: categoryIcon(x.iconKey),
                    color: Color(x.colorValue),
                  ),
              ],
              selected: card.category?.id,
            );
            if (id != null) c.chooseCategory(index, id);
          },
        ),
      );
    }
    if (problems.contains(CardProblem.needsMinutes)) {
      out.add(
        button(Strings.quickMinutesLabel.text, () async {
          final v = await _askNumber(
            context,
            Strings.quickProbNeedsMinutes.text,
          );
          if (v != null && v > 0) c.setMinutes(index, v.round());
        }),
      );
    }
    return out;
  }

  String categoryLabelOrDefault(QuickAddCard card) => card.category == null
      ? Strings.quickKindExpense.text
      : categoryLabel(card.category!);

  Future<String?> _pickAccount(
    BuildContext context,
    QuickAddController c,
    String title,
  ) {
    final accounts = (c.data?.accounts ?? const [])
        .where((a) => !a.archived)
        .toList();
    return showOptionSheet<String>(
      context,
      title: title,
      options: [
        for (final a in accounts)
          OptionItem(value: a.id, title: a.name, icon: accountTypeIcon(a.type)),
      ],
    );
  }
}

/// Asks for a number in a small dialog that owns its text box.
Future<double?> _askNumber(BuildContext context, String title) =>
    showDialog<double>(
      context: context,
      builder: (_) => _NumberDialog(title: title),
    );

class _NumberDialog extends StatefulWidget {
  const _NumberDialog({required this.title});
  final String title;

  @override
  State<_NumberDialog> createState() => _NumberDialogState();
}

class _NumberDialogState extends State<_NumberDialog> {
  final TextEditingController _t = TextEditingController();

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(widget.title),
    content: TextField(
      controller: _t,
      autofocus: true,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: Text(Strings.cancel.text),
      ),
      FilledButton(
        onPressed: () => Navigator.of(context).pop(_parse(_t.text)),
        child: Text(Strings.quickAnswer.text),
      ),
    ],
  );
}

double? _parse(String raw) {
  final t = TextNormalizer.normalize(raw).replaceAll(',', '.');
  final v = double.tryParse(t);
  return v != null && v.isFinite && v > 0 ? v : null;
}

/// A record the message hinted at but could not finish: ask for what is missing.
class _QuestionTile extends StatefulWidget {
  const _QuestionTile({required this.index, required this.question});

  final int index;
  final IncompleteItem question;

  @override
  State<_QuestionTile> createState() => _QuestionTileState();
}

class _QuestionTileState extends State<_QuestionTile> {
  final TextEditingController _t = TextEditingController();

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = Get.find<QuickAddController>();
    final scheme = Theme.of(context).colorScheme;
    final q = widget.question;
    final field = q.missing.first;
    final isText = field == QuickAddField.what;
    final isAccount =
        field == QuickAddField.account || field == QuickAddField.toAccount;
    final src = q.item;
    final known = [
      QuickAddLabels.kind(src.kind),
      if (src.what != null) src.what!,
      QuickAddLabels.day(src.dayOffset, c.context.clock.value.today()),
    ].join(' · ');
    return SoftCard(
      padding: EdgeInsets.all(14.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            known,
            style: TextStyle(
              fontSize: 12.5.sp,
              fontWeight: FontWeight.w700,
              color: scheme.onSurfaceVariant,
            ),
          ),
          SizedBox(height: 6.w),
          Text(
            QuickAddLabels.question(field).text,
            style: TextStyle(
              fontSize: 15.sp,
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
            ),
          ),
          SizedBox(height: 8.w),
          if (isAccount)
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: Size(tapSize(), tapSize()),
              ),
              onPressed: () async {
                final accounts = (c.data?.accounts ?? const [])
                    .where((a) => !a.archived)
                    .toList();
                final id = await showOptionSheet<String>(
                  context,
                  title: Strings.quickChooseAccount.text,
                  options: [
                    for (final a in accounts)
                      OptionItem(
                        value: a.id,
                        title: a.name,
                        icon: accountTypeIcon(a.type),
                      ),
                  ],
                );
                if (id != null) {
                  final name = accounts.firstWhere((a) => a.id == id).name;
                  c.answer(widget.index, field, text: name);
                }
              },
              child: Text(Strings.quickChooseAccount.text),
            )
          else
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _t,
                    keyboardType: isText
                        ? TextInputType.text
                        : const TextInputType.numberWithOptions(decimal: true),
                    style: TextStyle(fontSize: 15.sp),
                    decoration: InputDecoration(
                      filled: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14.w),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: Size(tapSize(), tapSize()),
                  ),
                  onPressed: () {
                    if (isText) {
                      final t = _t.text.trim();
                      if (t.isNotEmpty) c.answer(widget.index, field, text: t);
                    } else {
                      final v = _parse(_t.text);
                      if (v != null) c.answer(widget.index, field, number: v);
                    }
                  },
                  child: Text(Strings.quickAnswer.text),
                ),
              ],
            ),
          SizedBox(height: 8.w),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              style: TextButton.styleFrom(
                minimumSize: Size(tapSize(), tapSize()),
              ),
              onPressed: () => c.removeQuestion(widget.index),
              child: Text(Strings.quickRemove.text),
            ),
          ),
        ],
      ),
    );
  }
}

/// Says the screen works without a model, and links to the model screen.
/// Says whether an AI model is helping, with a link to install one.
class QuickAddModelNote extends StatelessWidget {
  const QuickAddModelNote();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          Strings.quickModelNote.text,
          style: TextStyle(
            fontSize: 12.5.sp,
            height: 1.4,
            color: scheme.onSurfaceVariant,
          ),
        ),
        if (Get.isRegistered<QuickAddController>())
          TextButton(
            style: TextButton.styleFrom(
              minimumSize: Size(tapSize(), tapSize()),
              padding: EdgeInsets.zero,
            ),
            onPressed: () => Get.toNamed<void>(AppRoutes.aiModels),
            child: Text(Strings.aiModelsTitle.text),
          ),
      ],
    );
  }
}
