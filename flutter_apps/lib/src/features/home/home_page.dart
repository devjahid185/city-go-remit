import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_apps/src/core/app_colors.dart';
import 'package:flutter_apps/src/core/app_language.dart';
import 'package:flutter_apps/src/core/app_theme.dart';
import 'package:flutter_apps/src/features/auth/account_blocked_page.dart';
import 'package:flutter_apps/src/features/finance/pages/finance_history_tab.dart';
import 'package:flutter_apps/src/features/finance/pages/finance_home_tab.dart';
import 'package:flutter_apps/src/features/finance/pages/finance_services_tab.dart';
import 'package:flutter_apps/src/features/finance/pages/finance_settings_tab.dart';
import 'package:flutter_apps/src/features/finance/widgets/finance_bottom_nav.dart';
import 'package:flutter_apps/src/services/auth_api.dart';
import 'package:flutter_apps/src/services/session_store.dart';
import 'package:flutter_apps/src/shared/widgets/app_surfaces.dart';

class HomePage extends StatefulWidget {
  const HomePage({required this.name, super.key});

  final String name;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  static bool _homePopupShownThisLaunch = false;

  final _api = AuthApi();
  int _currentIndex = 0;
  late final PageController _pageController;
  late List<Widget> _pages;
  OverlayEntry? _swipeHintEntry;
  Timer? _accessCheckTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AppLanguageController.notifier.addListener(_handleLanguageChanged);
    _pageController = PageController();
    _pages = _buildPages();
    _verifyAccountAccess();
    _accessCheckTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _verifyAccountAccess(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showHomePopupOncePerLaunch();
      _showSwipeHintOnce();
    });
  }

  @override
  void didUpdateWidget(covariant HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.name != widget.name) {
      _pages = _buildPages();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    AppLanguageController.notifier.removeListener(_handleLanguageChanged);
    _accessCheckTimer?.cancel();
    _removeSwipeHint();
    _pageController.dispose();
    super.dispose();
  }

  void _handleLanguageChanged() {
    if (!mounted) return;
    setState(() => _pages = _buildPages());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _verifyAccountAccess();
    }
  }

  Future<void> _showSwipeHintOnce() async {
    final store = const SessionStore();
    final session = await store.load();
    if (!mounted || session.homeSwipeHintSeen) return;

    await store.markHomeSwipeHintSeen();
    if (!mounted) return;
    _swipeHintEntry = OverlayEntry(
      builder: (context) => _SwipeCoachmark(onClose: _removeSwipeHint),
    );
    Overlay.of(context).insert(_swipeHintEntry!);
  }

  Future<void> _showHomePopupOncePerLaunch() async {
    if (_homePopupShownThisLaunch || !mounted) return;
    _homePopupShownThisLaunch = true;

    final result = await _api.appSettings();
    if (!mounted || !result.ok) return;

    final settings = result.data['settings'] as Map<String, dynamic>? ?? {};
    if (settings['home_popup_enabled'] == false) return;

    final title = settings['home_popup_title']?.toString().trim() ?? '';
    final body = settings['home_popup_body']?.toString().trim() ?? '';
    final buttonText =
        settings['home_popup_button_text']?.toString().trim() ?? '';
    final imageUrl = settings['home_popup_image_url']?.toString().trim() ?? '';

    if (title.isEmpty && body.isEmpty && imageUrl.isEmpty) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (context) => _HomePopupDialog(
        title: title.isEmpty ? 'TrustRemit' : title,
        body: body,
        buttonText: buttonText.isEmpty ? 'Continue' : buttonText,
        imageUrl: imageUrl,
      ),
    );
  }

  void _removeSwipeHint() {
    _swipeHintEntry?.remove();
    _swipeHintEntry = null;
  }

  void _changePage(int index) {
    if (_currentIndex == index) return;
    setState(() => _currentIndex = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _verifyAccountAccess() async {
    final store = const SessionStore();
    final session = await store.load();
    if (!mounted || !session.loggedIn || session.userEmail.trim().isEmpty) {
      return;
    }

    final result = await _api.profile(email: session.userEmail);
    if (!mounted || result.ok || result.data['account_banned'] != true) return;

    await store.signOut();
    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AccountBlockedPage()),
      (_) => false,
    );
  }

  List<Widget> _buildPages() {
    return [
      _KeepAlivePage(
        child: FinanceHomeTab(
          name: widget.name,
          onOpenServices: () => _changePage(1),
        ),
      ),
      _KeepAlivePage(child: FinanceServicesTab()),
      _KeepAlivePage(child: FinanceHistoryTab()),
      _KeepAlivePage(child: FinanceSettingsTab(name: widget.name)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    // Every tab opens with a slate header, so status bar icons stay light.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.paper,
        extendBody: false,
        body: PageView(
          controller: _pageController,
          onPageChanged: (index) => setState(() => _currentIndex = index),
          allowImplicitScrolling: false,
          children: _pages,
        ),
        bottomNavigationBar: FinanceBottomNav(
          currentIndex: _currentIndex,
          onTap: _changePage,
        ),
      ),
    );
  }
}

class _HomePopupDialog extends StatelessWidget {
  const _HomePopupDialog({
    required this.title,
    required this.body,
    required this.buttonText,
    required this.imageUrl,
  });

  final String title;
  final String body;
  final String buttonText;
  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                color: AppColors.brand,
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
                ),
              ),
              if (imageUrl.isNotEmpty)
                AspectRatio(
                  aspectRatio: 16 / 7,
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        const _PopupImageFallback(),
                  ),
                )
              else
                const _PopupImageFallback(),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (body.isNotEmpty) ...[
                      Text(
                        body,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 14.5,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                    FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(buttonText, textAlign: TextAlign.center),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PopupImageFallback extends StatelessWidget {
  const _PopupImageFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 112,
      width: double.infinity,
      color: AppColors.primarySoft,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      alignment: Alignment.centerLeft,
      child: const Icon(
        Icons.campaign_rounded,
        color: AppColors.primary,
        size: 52,
      ),
    );
  }
}

class _KeepAlivePage extends StatefulWidget {
  const _KeepAlivePage({required this.child});

  final Widget child;

  @override
  State<_KeepAlivePage> createState() => _KeepAlivePageState();
}

class _KeepAlivePageState extends State<_KeepAlivePage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return RepaintBoundary(child: widget.child);
  }
}

class _SwipeCoachmark extends StatelessWidget {
  const _SwipeCoachmark({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: onClose,
              child: Container(color: AppColors.brand.withValues(alpha: .72)),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 18, end: 0),
              duration: const Duration(milliseconds: 360),
              curve: Curves.easeOutCubic,
              builder: (context, offset, child) {
                return Transform.translate(
                  offset: Offset(0, offset),
                  child: child,
                );
              },
              child: _CoachmarkCard(onClose: onClose),
            ),
          ),
        ],
      ),
    );
  }
}

class _SwipePreviewCard extends StatelessWidget {
  const _SwipePreviewCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: const Row(
        children: [
          Icon(Icons.chevron_left_rounded, color: AppColors.primary, size: 30),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.swipe_rounded, color: AppColors.ink),
                SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Swipe pages',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: AppColors.primary, size: 30),
        ],
      ),
    );
  }
}

/// Bottom sheet style tip with the skip and confirm actions side by side.
class _CoachmarkCard extends StatelessWidget {
  const _CoachmarkCard({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppRadius.sheet),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(
                children: [
                  AppIconBox(icon: Icons.touch_app_rounded),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Quick Navigation Tip',
                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Swipe left or right anywhere on the page to move between Home, Services, History and Settings.',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 14),
              const _SwipePreviewCard(),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: onClose,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.muted,
                      ),
                      child: const Text('Skip tip'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: onClose,
                      child: const Text('Got it'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
