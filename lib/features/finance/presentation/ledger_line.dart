import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/translations/app_string.dart';
import '../../../app/translations/strings.dart';
import '../../../shared/format/number_text.dart';
import '../../profile/domain/app_language.dart';
import '../domain/account.dart';
import '../domain/category.dart';
import '../domain/item_unit.dart';
import '../domain/transaction.dart';
import '../domain/transaction_type.dart';
import 'finance_labels.dart';

/// Which way an amount is coloured on the screen.
enum AmountTone { expense, income, neutral }

/// How one line of the money list reads: its words, icon, colour and amount.
/// Pure: give it the entry and the accounts and categories, get text back.
class LedgerLine {
  LedgerLine({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.amount,
    required this.tone,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final Color color;
  final String amount;
  final AmountTone tone;

  factory LedgerLine.of(
    LedgerEntry entry, {
    required List<Account> accounts,
    required List<Category> categories,
    required AppLanguage language,
    String? homeCurrencyCode,
  }) {
    Account? account(String? id) {
      for (final a in accounts) {
        if (a.id == id) return a;
      }
      return null;
    }

    final t = entry.transaction;
    final from = account(t.accountId);
    final currency = from?.currency;
    // An amount has no currency symbol. When the account is not in the
    // user's own currency, its code follows the number so a bare "12" is
    // never mistaken for taka.
    String money(int minor, {bool plus = false}) {
      if (currency == null) {
        return NumberText.decimal(minor / 100, language: language);
      }
      final text = NumberText.money(
        minor,
        currency,
        language: language,
        showPlus: plus,
      );
      final foreign =
          homeCurrencyCode != null && currency.code != homeCurrencyCode;
      return foreign ? '$text ${currency.code}' : text;
    }

    if (t.isTransfer) {
      final to = account(entry.toAccountId);
      final fromName = from?.name ?? '?';
      final title = to == null ? fromName : '$fromName → ${to.name}';
      return LedgerLine(
        title: title,
        subtitle: t.note ?? Strings.moneyTransferNote.text,
        icon: Icons.swap_horiz,
        color: AppColors.violet,
        amount: money(t.amountMinor),
        tone: AmountTone.neutral,
      );
    }

    Category? category;
    for (final c in categories) {
      if (c.id == t.categoryId) category = c;
    }
    final categoryName = category == null ? null : categoryLabel(category);
    final isExpense = t.type == TransactionType.expense;
    final note = t.note;

    final String subtitle;
    if (t.items.isNotEmpty) {
      subtitle = itemsSummary(t.items, language);
    } else {
      subtitle = [
        // Do not repeat the category when the note already says it.
        if (note != null &&
            categoryName != null &&
            note.toLowerCase() != categoryName.toLowerCase())
          categoryName,
        if (from != null) from.name,
      ].join(' · ');
    }

    return LedgerLine(
      title: note ?? categoryName ?? '?',
      subtitle: subtitle.isEmpty ? null : subtitle,
      icon: category == null
          ? Icons.category_outlined
          : categoryIcon(category.iconKey),
      color: category == null ? AppColors.indigo : Color(category.colorValue),
      amount: isExpense
          ? money(-t.amountMinor)
          : money(t.amountMinor, plus: true),
      tone: isExpense ? AmountTone.expense : AmountTone.income,
    );
  }

  /// "2 hali Eggs, 1 kg Onion".
  static String itemsSummary(
    List<TransactionItem> items,
    AppLanguage language,
  ) => items
      .map((item) {
        final q = item.quantityMilli;
        if (q == null || item.unit == null) return item.name;
        return '${quantityText(q, language)} ${itemUnitLabel(item.unit!).text} '
            '${item.name}';
      })
      .join(', ');

  /// A quantity kept in thousandths, for reading: whole numbers as they are
  /// ("2"), anything with a fraction with two decimals ("2.50").
  static String quantityText(int quantityMilli, AppLanguage language) {
    if (quantityMilli % 1000 == 0) {
      return NumberText.digits('${quantityMilli ~/ 1000}', language);
    }
    return NumberText.decimal(
      quantityMilli / 1000,
      language: language,
      group: false,
    );
  }
}

/// The word for a unit, in the app language.
AppString itemUnitLabel(ItemUnit unit) => switch (unit) {
  ItemUnit.pcs => Strings.unitPcs,
  ItemUnit.hali => Strings.unitHali,
  ItemUnit.dozen => Strings.unitDozen,
  ItemUnit.tray => Strings.unitTray,
  ItemUnit.kg => Strings.unitKg,
  ItemUnit.gram => Strings.unitGram,
  ItemUnit.pao => Strings.unitPao,
  ItemUnit.litre => Strings.unitLitre,
  ItemUnit.ml => Strings.unitMl,
  ItemUnit.packet => Strings.unitPacket,
  ItemUnit.other => Strings.unitOther,
};
