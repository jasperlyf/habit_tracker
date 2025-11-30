import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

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
        data: const CupertinoThemeData(
          brightness: Brightness.dark,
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
        data: const CupertinoThemeData(
          brightness: Brightness.dark,
        ),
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
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFF2C2F3A),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const Spacer(),
            const Icon(
              CupertinoIcons.chevron_down,
              color: Colors.white54,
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
    return Container(
      height: 320,
      decoration: const BoxDecoration(
        color: Color(0xFF1C1F25),
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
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
                  child: const Text('Cancel'),
                ),
                const Spacer(),
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: onDone,
                  child: const Text(
                    'Done',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 0, color: Colors.white10),
          Expanded(child: child),
        ],
      ),
    );
  }
}
