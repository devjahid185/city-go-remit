import 'package:flutter/material.dart';
import 'package:flutter_apps/src/shared/widgets/app_motion.dart';
import 'package:flutter_apps/src/core/app_colors.dart';

class AppButton extends StatelessWidget {
  const AppButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    super.key,
  });

  final String label;
  final IconData? icon;
  final VoidCallback onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final labelWidget = Text(
      loading ? 'Please wait...' : label,
      textAlign: TextAlign.center,
    );

    return Pressable(
      child: SizedBox(
        height: 56,
        child: icon == null && !loading
            ? FilledButton(
                onPressed: onPressed,
                style: _style(),
                child: labelWidget,
              )
            : FilledButton.icon(
                onPressed: loading ? null : onPressed,
                style: _style(),
                icon: loading
                    ? const AppLoader(color: Colors.white, size: 20)
                    : Icon(icon),
                label: labelWidget,
              ),
      ),
    );
  }

  ButtonStyle _style() {
    return FilledButton.styleFrom(
      disabledBackgroundColor: AppColors.primaryDeep,
      disabledForegroundColor: Colors.white,
    );
  }
}
