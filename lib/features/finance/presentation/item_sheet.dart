import 'package:flutter/material.dart';

import '../../../app/translations/strings.dart';
import '../../../core/layout/scale.dart';
import '../../../shared/format/current_language.dart';
import '../../../shared/format/number_text.dart';
import '../../../shared/widgets/form_parts.dart';
import '../../../shared/widgets/option_sheet.dart';
import '../../profile/domain/currency.dart';
import '../domain/finance_rules.dart';
import '../domain/item_unit.dart';
import '../domain/transaction.dart';
import '../domain/transaction_rules.dart';
import 'finance_labels.dart';
import 'ledger_line.dart';

/// What the item sheet gives back: a product to keep, or a request to remove
/// the one being changed.
class ItemSheetResult {
  const ItemSheetResult.save(TransactionItem this.item) : remove = false;
  const ItemSheetResult.remove() : item = null, remove = true;

  final TransactionItem? item;
  final bool remove;
}

/// A bottom sheet to add a product to an expense, or change one: name,
/// quantity with its unit, and price. Only the name is needed.
Future<ItemSheetResult?> showItemSheet(
  BuildContext context, {
  required Currency currency,
  bool showCurrency = false,
  TransactionItem? existing,
}) {
  return showModalBottomSheet<ItemSheetResult>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => _ItemSheet(
      currency: currency,
      showCurrency: showCurrency,
      existing: existing,
    ),
  );
}

class _ItemSheet extends StatefulWidget {
  const _ItemSheet({
    required this.currency,
    required this.showCurrency,
    this.existing,
  });

  final Currency currency;

  /// Name the currency in the price label (only when it is not the user's own).
  final bool showCurrency;
  final TransactionItem? existing;

  @override
  State<_ItemSheet> createState() => _ItemSheetState();
}

class _ItemSheetState extends State<_ItemSheet> {
  late final TextEditingController _name;
  late final TextEditingController _quantity;
  late final TextEditingController _price;
  ItemUnit? _unit;
  FinanceError? _nameError;
  String? _quantityError;
  Object? _priceError;

  @override
  void initState() {
    super.initState();
    final item = widget.existing;
    final language = currentLanguage();
    _name = TextEditingController(text: item?.name ?? '');
    _quantity = TextEditingController(
      text: item?.quantityMilli == null
          ? ''
          : NumberText.plainAmount(
              item!.quantityMilli!,
              3,
              language: language,
            ).replaceFirst(RegExp(r'\.?0+$'), ''),
    );
    _price = TextEditingController(
      text: item?.amountMinor == null
          ? ''
          : NumberText.plainAmount(
              item!.amountMinor!,
              widget.currency.minorUnitDigits,
              language: language,
            ),
    );
    _unit = item?.unit;
  }

  @override
  void dispose() {
    _name.dispose();
    _quantity.dispose();
    _price.dispose();
    super.dispose();
  }

  void _save() {
    setState(() {
      _nameError = null;
      _quantityError = null;
      _priceError = null;
    });

    final name = FinanceRules.normalizeName(_name.text);
    if (name.isEmpty) {
      setState(() => _nameError = FinanceError.nameEmpty);
      return;
    }
    if (name.length > TransactionRules.maxItemNameLength) {
      setState(() => _nameError = FinanceError.nameTooLong);
      return;
    }

    int? quantityMilli;
    if (_quantity.text.trim().isNotEmpty) {
      final parsed = AmountParser.parse(_quantity.text, fractionDigits: 3);
      if (!parsed.isValid ||
          parsed.minor! <= 0 ||
          parsed.minor! > TransactionRules.maxQuantityMilli) {
        setState(() => _quantityError = Strings.itemQuantityInvalid.text);
        return;
      }
      quantityMilli = parsed.minor;
    }

    int? amountMinor;
    if (_price.text.trim().isNotEmpty) {
      final parsed = AmountParser.parse(
        _price.text,
        fractionDigits: widget.currency.minorUnitDigits,
      );
      if (!parsed.isValid || parsed.minor! <= 0) {
        setState(() => _priceError = parsed.error ?? AmountError.notANumber);
        return;
      }
      amountMinor = parsed.minor;
    }

    // A quantity needs a unit, and a unit means nothing without a quantity.
    final unit = quantityMilli == null ? null : (_unit ?? ItemUnit.pcs);
    Navigator.of(context).pop(
      ItemSheetResult.save(
        TransactionItem(
          name: name,
          quantityMilli: quantityMilli,
          unit: unit,
          amountMinor: amountMinor,
        ),
      ),
    );
  }

  Future<void> _pickUnit() async {
    final picked = await showOptionSheet<ItemUnit>(
      context,
      title: Strings.itemFieldUnit.text,
      selected: _unit ?? ItemUnit.pcs,
      options: [
        for (final u in ItemUnit.values)
          OptionItem(value: u, title: itemUnitLabel(u).text),
      ],
    );
    if (picked != null) setState(() => _unit = picked);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final media = MediaQuery.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: media.size.height * 0.9),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20.w,
          4.w,
          20.w,
          20.w + media.viewInsets.bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              header: true,
              child: Text(
                widget.existing == null
                    ? Strings.itemsAddTitle.text
                    : Strings.itemsEditTitle.text,
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ),
            SizedBox(height: 14.w),
            LabeledTextField(
              label: Strings.itemFieldName.text,
              hint: Strings.itemHintName.text,
              controller: _name,
              onChanged: (_) => setState(() => _nameError = null),
              textCapitalization: TextCapitalization.words,
              error: _nameError == null
                  ? null
                  : financeErrorMessage(_nameError!),
            ),
            SizedBox(height: 12.w),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: LabeledTextField(
                    label: Strings.itemFieldQuantity.text,
                    hint: NumberText.digits('1', currentLanguage()),
                    controller: _quantity,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => setState(() => _quantityError = null),
                    error: _quantityError,
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FieldLabel(Strings.itemFieldUnit.text),
                      Semantics(
                        button: true,
                        label: Strings.itemFieldUnit.text,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14.w),
                          onTap: _pickUnit,
                          child: FieldBox(
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    itemUnitLabel(_unit ?? ItemUnit.pcs).text,
                                    style: fieldTextStyle(context),
                                  ),
                                ),
                                Icon(
                                  Icons.expand_more,
                                  size: 20.w,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.w),
            LabeledTextField(
              label: widget.showCurrency
                  ? '${Strings.itemFieldPrice.text} (${widget.currency.code})'
                  : Strings.itemFieldPrice.text,
              hint: Strings.hintOpening.text,
              controller: _price,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => setState(() => _priceError = null),
              error: _priceError == null
                  ? null
                  : (_priceError is AmountError
                        ? amountErrorText(_priceError! as AmountError).text
                        : Strings.errAmountInvalid.text),
            ),
            SizedBox(height: 18.w),
            FilledButton(onPressed: _save, child: Text(Strings.save.text)),
            if (widget.existing != null) ...[
              SizedBox(height: 8.w),
              OutlinedButton(
                onPressed: () =>
                    Navigator.of(context).pop(const ItemSheetResult.remove()),
                child: Text(Strings.itemRemove.text),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
