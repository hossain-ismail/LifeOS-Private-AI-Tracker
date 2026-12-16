import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/translations/strings.dart';
import '../../../core/layout/scale.dart';
import '../../../shared/format/current_language.dart';
import '../../../shared/format/date_text.dart';
import '../../../shared/time/user_clock.dart';
import '../../../shared/widgets/content_width.dart';
import '../../../shared/widgets/page_header.dart';
import '../../../shared/widgets/soft_card.dart';
import '../domain/backup_service.dart';
import 'backup_controller.dart';
import 'spreadsheets.dart';

/// Saving everything to one locked file, and bringing it back.
class BackupPage extends GetView<BackupController> {
  const BackupPage({super.key});

  Future<void> _save(BuildContext context) async {
    final password = await _askPassword(context, creating: true);
    if (password != null) await controller.save(password);
  }

  Future<void> _restore(BuildContext context) async {
    final file = await controller.choose();
    if (file == null) return;
    var wrong = false;
    while (context.mounted) {
      final password = await _askPassword(
        context,
        creating: false,
        wrong: wrong,
      );
      if (password == null) return;
      if (await controller.restore(file, password)) return;
      wrong = true;
    }
  }

  Future<String?> _askPassword(
    BuildContext context, {
    required bool creating,
    bool wrong = false,
  }) => showDialog<String>(
    context: context,
    builder: (_) => _PasswordDialog(creating: creating, wrong: wrong),
  );

  @override
  Widget build(BuildContext context) {
    final side = ContentWidth.sidePadding(context);
    final scheme = Theme.of(context).colorScheme;
    final soft = TextStyle(
      fontSize: 12.5.sp,
      height: 1.45,
      color: scheme.onSurfaceVariant,
    );
    return Obx(() {
      final busy = controller.busy.value;
      final last = controller.lastSaved.value;
      final message = controller.message.value;
      final language = currentLanguage();
      final today = CalendarDay.fromWall(DateTime.now());
      return PopScope(
        canPop: !busy,
        child: Scaffold(
          body: SafeArea(
            child: ListView(
              padding: EdgeInsets.fromLTRB(side, 16.w, side, 24.w),
              children: [
                PageHeader(
                  title: Strings.backupTitle.text,
                  subtitle: Strings.backupSubtitle.text,
                ),
                SizedBox(height: 14.w),
                Text(Strings.backupIntro.text, style: soft),
                SizedBox(height: 8.w),
                Text(
                  last == null
                      ? Strings.backupNever.text
                      : Strings.backupLast.withParams({
                          'date': DateText.dayMonth(
                            CalendarDay.fromWall(last),
                            today,
                            language,
                          ),
                        }),
                  style: soft.copyWith(
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                SizedBox(height: 12.w),
                SoftCard(
                  child: Column(
                    children: [
                      RowTile(
                        icon: Icons.save_alt,
                        color: AppColors.primary,
                        title: Strings.backupSave.text,
                        subtitle: Strings.backupSaveDesc.text,
                        onTap: busy ? null : () => _save(context),
                      ),
                      Divider(height: 1, color: scheme.outline),
                      RowTile(
                        icon: Icons.settings_backup_restore,
                        color: AppColors.indigo,
                        title: Strings.backupRestore.text,
                        subtitle: Strings.backupRestoreDesc.text,
                        onTap: busy ? null : () => _restore(context),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 16.w),
                SectionLabel(Strings.exportSection.text),
                Padding(
                  padding: EdgeInsets.only(bottom: 8.w),
                  child: Text(Strings.exportIntro.text, style: soft),
                ),
                SoftCard(
                  child: Column(
                    children: [
                      for (final (kind, icon, color, title) in [
                        (
                          SheetKind.money,
                          Icons.payments_outlined,
                          AppColors.money,
                          Strings.exportMoney,
                        ),
                        (
                          SheetKind.time,
                          Icons.schedule_outlined,
                          AppColors.time,
                          Strings.exportTimeLog,
                        ),
                        (
                          SheetKind.health,
                          Icons.favorite_border,
                          AppColors.health,
                          Strings.exportHealth,
                        ),
                      ]) ...[
                        if (kind != SheetKind.money)
                          Divider(height: 1, color: scheme.outline),
                        RowTile(
                          icon: icon,
                          color: color,
                          title: title.text,
                          onTap: busy ? null : () => controller.export(kind),
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(height: 14.w),
                if (busy) ...[
                  const LinearProgressIndicator(),
                  SizedBox(height: 8.w),
                  Text(Strings.backupWorking.text, style: soft),
                ] else if (message != null)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      message.text,
                      style: soft.copyWith(color: scheme.onSurface),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

/// Asks for a new password twice, or for the one a file was saved with.
class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog({required this.creating, required this.wrong});

  final bool creating;

  /// The password just tried did not open the file.
  final bool wrong;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _first = TextEditingController();
  final _second = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.wrong) _error = Strings.restoreWrongPassword.text;
  }

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    super.dispose();
  }

  void _done() {
    final password = _first.text;
    String? error;
    if (widget.creating) {
      if (password.length < BackupService.minPasswordLength) {
        error = Strings.backupPasswordShort.text;
      } else if (password != _second.text) {
        error = Strings.backupPasswordMismatch.text;
      }
    } else if (password.isEmpty) {
      return;
    }
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(context, password);
  }

  Widget _field(Key key, TextEditingController text, String label) => TextField(
    key: key,
    controller: text,
    obscureText: true,
    autocorrect: false,
    enableSuggestions: false,
    decoration: InputDecoration(labelText: label),
    onSubmitted: (_) => _done(),
  );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      scrollable: true,
      title: Text(
        (widget.creating ? Strings.backupSave : Strings.backupRestore).text,
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            (widget.creating
                    ? Strings.backupForgetWarning
                    : Strings.restoreWarning)
                .text,
          ),
          _field(
            const Key('backup_password'),
            _first,
            Strings.backupPassword.text,
          ),
          if (widget.creating)
            _field(
              const Key('backup_password_again'),
              _second,
              Strings.backupPasswordAgain.text,
            ),
          if (_error != null)
            Padding(
              padding: EdgeInsets.only(top: 8.w),
              child: Text(_error!, style: TextStyle(color: scheme.error)),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(Strings.cancel.text),
        ),
        TextButton(
          onPressed: _done,
          child: Text(
            (widget.creating ? Strings.backupContinue : Strings.restoreNow)
                .text,
          ),
        ),
      ],
    );
  }
}
