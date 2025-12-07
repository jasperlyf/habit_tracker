import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:habit_tracker/app/theme.dart';

Future<TimeOfDay?> showAppCupertinoTimePicker(
  BuildContext context, {
  required TimeOfDay initialTime,
}) async {
  TimeOfDay temp = initialTime;
  final now = DateTime.now();
  final initialDate = DateTime(
    now.year,
    now.month,
    now.day,
    initialTime.hour,
    initialTime.minute,
  );
  return showCupertinoModalPopup<TimeOfDay>(
    context: context,
    builder: (ctx) => _AppPickerSheet(
      onCancel: () => Navigator.of(ctx).pop(),
      onDone: () => Navigator.of(ctx).pop(temp),
      child: CupertinoTheme(
        data: CupertinoThemeData(
          brightness: Theme.of(context).brightness,
        ),
        child: CupertinoDatePicker(
          mode: CupertinoDatePickerMode.time,
          initialDateTime: initialDate,
          use24hFormat: MediaQuery.of(context).alwaysUse24HourFormat,
          onDateTimeChanged: (value) {
            temp = TimeOfDay(hour: value.hour, minute: value.minute);
          },
        ),
      ),
    ),
  );
}

Future<DateTime?> showAppCupertinoDatePicker(
  BuildContext context, {
  required DateTime initialDate,
  DateTime? minimumDate,
  DateTime? maximumDate,
}) async {
  DateTime temp = initialDate;
  return showCupertinoModalPopup<DateTime>(
    context: context,
    builder: (ctx) => _AppPickerSheet(
      onCancel: () => Navigator.of(ctx).pop(),
      onDone: () => Navigator.of(ctx).pop(temp),
      child: CupertinoTheme(
        data: const CupertinoThemeData(brightness: Brightness.dark),
        child: CupertinoDatePicker(
          mode: CupertinoDatePickerMode.date,
          initialDateTime: initialDate,
          minimumDate: minimumDate,
          maximumDate: maximumDate,
          onDateTimeChanged: (value) => temp = value,
        ),
      ),
    ),
  );
}

class AppTimeField extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;

  const AppTimeField({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = AppTheme.of(context);
    final onBackground = theme.colorScheme.onBackground;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: tokens.accent.withOpacity(0.2)),
        ),
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: onBackground.withOpacity(0.6),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: onBackground,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const Spacer(),
            Icon(
              CupertinoIcons.chevron_down,
              color: onBackground.withOpacity(0.5),
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}

class _AppPickerSheet extends StatelessWidget {
  final VoidCallback onCancel;
  final VoidCallback onDone;
  final Widget child;

  const _AppPickerSheet({
    required this.onCancel,
    required this.onDone,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppTheme.of(context);
    final onBackground = Theme.of(context).colorScheme.onBackground;
    return Container(
      height: 320,
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        children: [
          Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.centerRight,
            child: Row(
              children: [
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: onCancel,
                  child: Text(
                    'Cancel',
                    style: TextStyle(color: onBackground.withOpacity(0.7)),
                  ),
                ),
                const Spacer(),
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: onDone,
                  child: Text(
                    'Done',
                    style: TextStyle(
                      color: tokens.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 0, color: onBackground.withOpacity(0.08)),
          Expanded(child: child),
        ],
      ),
    );
  }
}
