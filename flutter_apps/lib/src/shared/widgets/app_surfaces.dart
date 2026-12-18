import 'package:flutter/material.dart';
import 'package:flutter_apps/src/shared/widgets/app_motion.dart';
import 'package:flutter/services.dart';
import 'package:flutter_apps/src/core/app_colors.dart';
import 'package:flutter_apps/src/core/app_theme.dart';

/// Flat container with a hairline border. No shadows anywhere in the app.
class AppPanel extends StatelessWidget {
  const AppPanel({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = AppColors.surface,
    this.borderColor = AppColors.line,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Reveal(
      child: Material(
        color: color,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.panel),
          side: BorderSide(color: borderColor),
        ),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Slate page header: back button, then a large left-aligned title.
/// Put it first in a Column above the scrolling content. It adds the top
/// safe-area inset itself, so do not wrap it in a SafeArea.
class AppPageHeader extends StatelessWidget {
  const AppPageHeader({
    required this.title,
    this.subtitle,
    this.onBack,
    this.showBack = true,
    this.trailing,
    this.bottom,
    super.key,
  });

  final String title;
  final String? subtitle;

  /// Defaults to `Navigator.maybePop`.
  final VoidCallback? onBack;
  final bool showBack;
  final Widget? trailing;

  /// Extra content inside the slate block, under the title.
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Material(
        color: AppColors.brand,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    if (showBack) ...[
                      AppHeaderButton(
                        icon: Icons.arrow_back_rounded,
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).backButtonTooltip,
                        onTap: onBack ?? () => Navigator.of(context).maybePop(),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Reveal(
                        from: const Offset(36, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                height: 1.2,
                              ),
                            ),
                            if (subtitle != null)
                              Text(
                                subtitle!,
                                style: const TextStyle(
                                  color: AppColors.onBrandMuted,
                                  fontSize: 13.5,
                                  height: 1.3,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    if (trailing != null) ...[
                      const SizedBox(width: 12),
                      trailing!,
                    ],
                  ],
                ),
                if (bottom != null) ...[const SizedBox(height: 16), bottom!],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Square icon button for use on slate.
class AppHeaderButton extends StatelessWidget {
  const AppHeaderButton({
    required this.icon,
    required this.onTap,
    this.tooltip,
    super.key,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: AppColors.brandRaised,
      borderRadius: BorderRadius.circular(AppRadius.control),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, color: Colors.white, size: 22),
        ),
      ),
    );
    final pressable = Pressable(child: button);
    return tooltip == null
        ? pressable
        : Tooltip(message: tooltip!, child: pressable);
  }
}

/// The app's signature shape: a money slip with a tear line. [top] carries the
/// amount or main fact, [stub] carries actions or supporting details.
/// [behind] must be the colour of whatever the slip sits on (it fills the
/// punched notches).
class TicketCard extends StatelessWidget {
  const TicketCard({
    required this.top,
    required this.stub,
    this.color = AppColors.surface,
    this.stubColor,
    this.behind = AppColors.paper,
    this.perforation = AppColors.line,
    this.padding = const EdgeInsets.all(18),
    this.topPadding,
    this.stubPadding,
    this.tearHeight = 20,
    super.key,
  });

  final Widget top;
  final Widget stub;
  final Color color;
  final Color? stubColor;
  final Color behind;
  final Color perforation;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? topPadding;
  final EdgeInsetsGeometry? stubPadding;
  final double tearHeight;

  @override
  Widget build(BuildContext context) {
    return Reveal(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.panel),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Material(
              color: color,
              child: Padding(padding: topPadding ?? padding, child: top),
            ),
            SizedBox(
              height: tearHeight,
              child: CustomPaint(
                painter: _TearPainter(
                  top: color,
                  bottom: stubColor ?? color,
                  behind: behind,
                  dash: perforation,
                ),
              ),
            ),
            Material(
              color: stubColor ?? color,
              child: Padding(padding: stubPadding ?? padding, child: stub),
            ),
          ],
        ),
      ),
    );
  }
}

class _TearPainter extends CustomPainter {
  const _TearPainter({
    required this.top,
    required this.bottom,
    required this.behind,
    required this.dash,
  });

  final Color top;
  final Color bottom;
  final Color behind;
  final Color dash;

  @override
  void paint(Canvas canvas, Size size) {
    final half = size.height / 2;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, half),
      Paint()..color = top,
    );
    canvas.drawRect(
      Rect.fromLTWH(0, half, size.width, half),
      Paint()..color = bottom,
    );
    final stroke = Paint()
      ..color = dash
      ..strokeWidth = 1.5;
    for (var x = half + 8; x < size.width - half - 8; x += 11) {
      canvas.drawLine(Offset(x, half), Offset(x + 5, half), stroke);
    }
    final hole = Paint()..color = behind;
    canvas.drawCircle(Offset(0, half), half, hole);
    canvas.drawCircle(Offset(size.width, half), half, hole);
  }

  @override
  bool shouldRepaint(_TearPainter old) =>
      old.top != top ||
      old.bottom != bottom ||
      old.behind != behind ||
      old.dash != dash;
}

/// Solid square holding an icon.
class AppIconBox extends StatelessWidget {
  const AppIconBox({
    required this.icon,
    this.color = AppColors.primarySoft,
    this.iconColor = AppColors.primary,
    this.size = 44,
    super.key,
  });

  final IconData icon;
  final Color color;
  final Color iconColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    return PopIn(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(AppRadius.control),
        ),
        child: Icon(icon, color: iconColor, size: size * .52),
      ),
    );
  }
}

class AppSectionTitle extends StatelessWidget {
  const AppSectionTitle(this.title, {this.trailing, super.key});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Small solid status tag.
class AppStatusTag extends StatelessWidget {
  const AppStatusTag({
    required this.label,
    this.color = AppColors.successSoft,
    this.textColor = AppColors.success,
    super.key,
  });

  final String label;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Left-aligned empty / unavailable state.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    required this.icon,
    required this.title,
    this.body,
    this.action,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return AppPanel(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIconBox(icon: icon),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (body != null) ...[
            const SizedBox(height: 4),
            Text(
              body!,
              style: const TextStyle(color: AppColors.muted, height: 1.4),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 14), action!],
        ],
      ),
    );
  }
}
