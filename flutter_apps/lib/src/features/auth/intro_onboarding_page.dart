import 'package:flutter/material.dart';
import 'package:flutter_apps/src/shared/widgets/auth_shell.dart';
import 'package:flutter_apps/src/shared/widgets/app_surfaces.dart';
import 'package:flutter_apps/src/core/app_theme.dart';
import 'package:flutter_apps/src/core/app_colors.dart';
import 'package:flutter_apps/src/features/auth/login_page.dart';
import 'package:flutter_apps/src/features/auth/models/geo_location.dart';
import 'package:flutter_apps/src/services/session_store.dart';
import 'package:flutter_apps/src/shared/widgets/app_button.dart';

class IntroOnboardingPage extends StatefulWidget {
  const IntroOnboardingPage({required this.location, super.key});

  final GeoLocation location;

  @override
  State<IntroOnboardingPage> createState() => _IntroOnboardingPageState();
}

class _IntroOnboardingPageState extends State<IntroOnboardingPage> {
  final _controller = PageController();
  int _index = 0;

  static const _pages = [
    _IntroSlide(
      title: 'Secure Digital Banking',
      highlight: 'Banking',
      description:
          'Manage your wealth with bank-grade security, encrypted access, and trusted account protection.',
      badge: '256-bit AES',
      icon: Icons.verified_user_rounded,
      illustration: _IllustrationType.vault,
      chips: ['Encrypted', 'Insured', 'Biometric'],
    ),
    _IntroSlide(
      title: 'Instant Global Payments',
      highlight: 'Payments',
      description:
          'Send and receive money across banks and wallets with fast settlement and transparent fees.',
      badge: '< 1s Transfer',
      icon: Icons.bolt_rounded,
      illustration: _IllustrationType.global,
      chips: ['180+ Countries', 'AES-256', 'Zero Hidden Fees'],
    ),
    _IntroSlide(
      title: 'Track & Grow',
      highlight: 'Grow',
      description:
          'Get smart insights on spending, savings, and growth so every financial move feels clear.',
      badge: '+24.8%',
      icon: Icons.trending_up_rounded,
      illustration: _IllustrationType.insights,
      chips: ['Smart Tips', 'Live Insights', 'Savings Goals'],
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openLogin() async {
    await const SessionStore().markOnboardingSeen();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => LoginPage(location: widget.location)),
    );
  }

  Future<void> _next() async {
    if (_index == _pages.length - 1) {
      await _openLogin();
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paper,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
              child: Row(
                children: [
                  const AppLogoMark(size: 36),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Trust Remit',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _openLogin,
                    style: TextButton.styleFrom(foregroundColor: AppColors.ink),
                    child: const Text('Skip'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _pages.length,
                onPageChanged: (value) => setState(() => _index = value),
                itemBuilder: (context, index) =>
                    _OnboardingSlideView(slide: _pages[index]),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.line)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _ProgressBars(activeIndex: _index, total: _pages.length),
                  const SizedBox(height: 14),
                  AppButton(
                    label: _index == _pages.length - 1 ? 'Get Started' : 'Next',
                    icon: _index == _pages.length - 1
                        ? Icons.login_rounded
                        : Icons.arrow_forward_rounded,
                    onPressed: _next,
                  ),
                  const SizedBox(height: 14),
                  GestureDetector(
                    onTap: _openLogin,
                    child: const Text.rich(
                      TextSpan(
                        text: 'Already have an account? ',
                        style: TextStyle(
                          color: AppColors.muted,
                          fontWeight: FontWeight.w500,
                        ),
                        children: [
                          TextSpan(
                            text: 'Log In',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One slide: a full-width colour block of facts, then the headline.
class _OnboardingSlideView extends StatelessWidget {
  const _OnboardingSlideView({required this.slide});

  final _IntroSlide slide;

  @override
  Widget build(BuildContext context) {
    final (block, tile) = switch (slide.illustration) {
      _IllustrationType.vault => (AppColors.primary, AppColors.primaryDeep),
      _IllustrationType.global => (AppColors.brand, AppColors.brandRaised),
      _IllustrationType.insights => (AppColors.primary, AppColors.primaryDeep),
    };

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: block,
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Headline(icon: slide.icon, label: slide.badge, color: block),
                const SizedBox(height: 20),
                _SlideFacts(type: slide.illustration, tile: tile),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _TitleText(title: slide.title, highlight: slide.highlight),
                const SizedBox(height: 12),
                Text(
                  slide.description,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 16,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final chip in slide.chips)
                      AppStatusTag(
                        label: chip,
                        color: AppColors.surface,
                        textColor: AppColors.ink,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Headline extends StatelessWidget {
  const _Headline({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        AppIconBox(icon: icon, color: Colors.white, iconColor: color, size: 52),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.w700,
              height: 1.15,
            ),
          ),
        ),
      ],
    );
  }
}

class _SlideFacts extends StatelessWidget {
  const _SlideFacts({required this.type, required this.tile});

  final _IllustrationType type;
  final Color tile;

  @override
  Widget build(BuildContext context) {
    return switch (type) {
      _IllustrationType.vault => _TileRow(
        children: [
          _FactTile(color: tile, icon: Icons.lock_rounded),
          _FactTile(color: tile, icon: Icons.fingerprint_rounded, label: 'Bio'),
        ],
      ),
      _IllustrationType.global => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _TileRow(
            children: [
              _FactTile(color: tile, label: 'USD'),
              _FactTile(color: tile, label: 'EUR'),
              _FactTile(color: tile, label: 'GBP'),
            ],
          ),
          const SizedBox(height: 8),
          _TileRow(
            children: [
              _FactTile(color: tile, icon: Icons.public_rounded),
              _FactTile(
                color: tile,
                icon: Icons.sync_alt_rounded,
                label: 'Fast',
              ),
            ],
          ),
        ],
      ),
      _IllustrationType.insights => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _GrowthBlock(color: tile),
          const SizedBox(height: 8),
          _TileRow(
            children: [
              _FactTile(color: tile, icon: Icons.savings_rounded, label: '85%'),
              _FactTile(
                color: tile,
                icon: Icons.restaurant_rounded,
                label: '-\$120',
              ),
            ],
          ),
          const SizedBox(height: 8),
          _TileRow(
            children: [
              _FactTile(color: tile, label: 'Insights'),
              _FactTile(
                color: Colors.white,
                foreground: tile,
                label: 'Smart Tip',
              ),
            ],
          ),
        ],
      ),
    };
  }
}

class _TileRow extends StatelessWidget {
  const _TileRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(child: children[i]),
        ],
      ],
    );
  }
}

class _FactTile extends StatelessWidget {
  const _FactTile({
    required this.color,
    this.icon,
    this.label,
    this.foreground = Colors.white,
  });

  final Color color;
  final IconData? icon;
  final String? label;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Row(
        children: [
          if (icon != null) Icon(icon, color: foreground, size: 24),
          if (icon != null && label != null) const SizedBox(width: 10),
          if (label != null)
            Expanded(
              child: Text(
                label!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: foreground,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _GrowthBlock extends StatelessWidget {
  const _GrowthBlock({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Net Growth',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  '+24.8%',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SizedBox(
              height: 48,
              child: CustomPaint(painter: _ChartPainter()),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.square;

    final path = Path()
      ..moveTo(0, size.height * .82)
      ..lineTo(size.width * .30, size.height * .52)
      ..lineTo(size.width * .60, size.height * .62)
      ..lineTo(size.width, size.height * .10);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _TitleText extends StatelessWidget {
  const _TitleText({required this.title, required this.highlight});

  final String title;
  final String highlight;

  @override
  Widget build(BuildContext context) {
    final parts = title.split(highlight);
    return Text.rich(
      TextSpan(
        style: const TextStyle(
          color: AppColors.ink,
          fontSize: 36,
          height: 1.12,
          fontWeight: FontWeight.w700,
          letterSpacing: -.5,
        ),
        children: [
          TextSpan(text: parts.first),
          TextSpan(
            text: highlight,
            style: const TextStyle(color: AppColors.primary),
          ),
          if (parts.length > 1) TextSpan(text: parts.last),
        ],
      ),
    );
  }
}

class _ProgressBars extends StatelessWidget {
  const _ProgressBars({required this.activeIndex, required this.total});

  final int activeIndex;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (int index = 0; index < total; index++) ...[
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: activeIndex == index ? 48 : 16,
            height: 4,
            color: activeIndex == index ? AppColors.primary : AppColors.line,
          ),
          if (index != total - 1) const SizedBox(width: 6),
        ],
      ],
    );
  }
}

class _IntroSlide {
  const _IntroSlide({
    required this.title,
    required this.highlight,
    required this.description,
    required this.badge,
    required this.icon,
    required this.illustration,
    required this.chips,
  });

  final String title;
  final String highlight;
  final String description;
  final String badge;
  final IconData icon;
  final _IllustrationType illustration;
  final List<String> chips;
}

enum _IllustrationType { vault, global, insights }
