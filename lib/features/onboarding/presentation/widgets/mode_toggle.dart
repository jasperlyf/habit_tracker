import 'package:flutter/material.dart';
import 'mode_button.dart';

class ModeToggle extends StatelessWidget {
  const ModeToggle({super.key, required this.isLogin, required this.onChanged});

  final bool isLogin;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final borderColor = theme.colorScheme.onBackground.withOpacity(0.1);
    final surface = theme.colorScheme.surface;

    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          ModeButton(
            label: 'Log In',
            selected: isLogin,
            onTap: onChanged == null ? null : () => onChanged!(true),
          ),
          ModeButton(
            label: 'Sign Up',
            selected: !isLogin,
            onTap: onChanged == null ? null : () => onChanged!(false),
          ),
        ],
      ),
    );
  }
}
