import 'package:flutter/material.dart';

import '../../app/translations/strings.dart';
import '../../core/layout/scale.dart';
import 'soft_card.dart';

/// One choice in [showOptionSheet].
class OptionItem<T> {
  const OptionItem({
    required this.value,
    required this.title,
    this.subtitle,
    this.searchText,
    this.icon,
    this.color,
  });

  final T value;
  final String title;
  final String? subtitle;

  /// Extra words the search also matches (for example a name in another
  /// language). Title and subtitle are always searched.
  final String? searchText;

  /// An icon on a faint tint of [color], drawn before the title.
  final IconData? icon;
  final Color? color;

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    final haystack = '$title ${subtitle ?? ''} ${searchText ?? ''}'
        .toLowerCase()
        .replaceAll('_', ' ');
    return haystack.contains(q.replaceAll('_', ' '));
  }
}

/// Shows a bottom sheet to pick one of [options]. Returns the chosen value,
/// or null if the sheet is closed without choosing. With [searchable], a
/// search box filters long lists (for example time zones).
Future<T?> showOptionSheet<T>(
  BuildContext context, {
  required String title,
  required List<OptionItem<T>> options,
  T? selected,
  bool searchable = false,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => _OptionSheet<T>(
      title: title,
      options: options,
      selected: selected,
      searchable: searchable,
    ),
  );
}

class _OptionSheet<T> extends StatefulWidget {
  const _OptionSheet({
    required this.title,
    required this.options,
    required this.selected,
    required this.searchable,
  });

  final String title;
  final List<OptionItem<T>> options;
  final T? selected;
  final bool searchable;

  @override
  State<_OptionSheet<T>> createState() => _OptionSheetState<T>();
}

class _OptionSheetState<T> extends State<_OptionSheet<T>> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final media = MediaQuery.of(context);
    final shown = widget.options.where((o) => o.matches(_query)).toList();

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: media.size.height * 0.8),
      child: Padding(
        // Keep the list above the keyboard.
        padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 8.w),
              child: Semantics(
                header: true,
                child: Text(
                  widget.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            if (widget.searchable)
              Padding(
                padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 8.w),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: Strings.searchHint.text,
                    prefixIcon: const Icon(Icons.search),
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14.w),
                    ),
                  ),
                  onChanged: (value) => setState(() => _query = value),
                ),
              ),
            Flexible(
              child: shown.isEmpty
                  ? Padding(
                      padding: EdgeInsets.all(24.w),
                      child: Center(child: Text(Strings.noResults.text)),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      itemCount: shown.length,
                      itemBuilder: (context, index) {
                        final option = shown[index];
                        final isSelected = option.value == widget.selected;
                        return ListTile(
                          leading: option.icon == null
                              ? null
                              : ToneIcon(
                                  icon: option.icon!,
                                  color:
                                      option.color ?? theme.colorScheme.primary,
                                ),
                          selected: isSelected,
                          title: Text(option.title),
                          subtitle: option.subtitle == null
                              ? null
                              : Text(option.subtitle!),
                          trailing: isSelected ? const Icon(Icons.check) : null,
                          onTap: () => Navigator.of(context).pop(option.value),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
