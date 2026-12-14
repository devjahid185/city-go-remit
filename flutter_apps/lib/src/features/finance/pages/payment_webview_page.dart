import 'package:flutter/material.dart';
import 'package:flutter_apps/src/core/app_colors.dart';
import 'package:flutter_apps/src/core/app_theme.dart';
import 'package:flutter_apps/src/shared/widgets/app_surfaces.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

class PaymentWebViewPage extends StatefulWidget {
  const PaymentWebViewPage({required this.url, required this.title, super.key});

  final String url;
  final String title;

  @override
  State<PaymentWebViewPage> createState() => _PaymentWebViewPageState();
}

class _PaymentWebViewPageState extends State<PaymentWebViewPage> {
  late final WebViewController _controller;
  int _progress = 0;
  double _webScrollY = 0;

  static const MethodChannel _layoutChannel = MethodChannel(
    'city_go_remit/layout',
  );
  static const double _topMaskHeight = 78;
  static const double _bottomMaskHeight = 220;
  static const double _bottomPrivacyCoverHeight = 69;

  @override
  void initState() {
    super.initState();
    _lockKeyboardOverlay();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) => setState(() => _progress = progress),
          onPageFinished: (_) => setState(() => _progress = 100),
        ),
      )
      ..setOnScrollPositionChange((change) {
        if (!mounted) return;
        final nextScrollY = change.y.clamp(0, _bottomMaskHeight).toDouble();
        if ((nextScrollY - _webScrollY).abs() < 1) return;
        setState(() => _webScrollY = nextScrollY);
      })
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  void dispose() {
    _restoreKeyboardResize();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 80;
    final topMaskOffset = keyboardVisible
        ? -_webScrollY.clamp(0, _topMaskHeight).toDouble()
        : 0.0;
    final bottomMaskOffset = keyboardVisible ? _webScrollY : 0.0;
    final bottomCoverOpacity = keyboardVisible && _webScrollY > 10 ? 1.0 : 0.0;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: AppColors.surface,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppPageHeader(
            title: widget.title,
            trailing: AppHeaderButton(
              icon: Icons.refresh_rounded,
              onTap: () => _controller.reload(),
            ),
          ),
          Expanded(
            child: MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(viewInsets: EdgeInsets.zero),
              child: Column(
                children: [
                  if (_progress < 100)
                    LinearProgressIndicator(
                      value: _progress <= 0 ? null : _progress / 100,
                      minHeight: 3,
                      color: AppColors.primary,
                      backgroundColor: AppColors.line,
                    ),
                  Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        WebViewWidget(controller: _controller),
                        Positioned(
                          left: 0,
                          top: topMaskOffset,
                          right: 0,
                          height: _topMaskHeight,
                          child: _GatewayTopMask(title: widget.title),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: bottomMaskOffset + _bottomMaskHeight - 1,
                          height: _bottomPrivacyCoverHeight,
                          child: IgnorePointer(
                            child: AnimatedOpacity(
                              duration: const Duration(milliseconds: 120),
                              opacity: bottomCoverOpacity,
                              child: const _GatewayPrivacyCover(),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: bottomMaskOffset,
                          height: _bottomMaskHeight,
                          child: const _GatewayBottomMask(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _lockKeyboardOverlay() async {
    try {
      await _layoutChannel.invokeMethod('lockKeyboardOverlay');
    } catch (_) {}
  }

  Future<void> _restoreKeyboardResize() async {
    try {
      await _layoutChannel.invokeMethod('restoreKeyboardResize');
    } catch (_) {}
  }
}

class _GatewayPrivacyCover extends StatelessWidget {
  const _GatewayPrivacyCover();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(color: AppColors.surface);
  }
}

class _GatewayTopMask extends StatelessWidget {
  const _GatewayTopMask({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.brand, width: 2)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.lock_rounded,
                        color: AppColors.primary,
                        size: 18,
                      ),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Secure Checkout',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.ink,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            const AppStatusTag(
              label: 'Protected',
              color: AppColors.brand,
              textColor: Colors.white,
            ),
          ],
        ),
      ),
    );
  }
}

class _GatewayBottomMask extends StatelessWidget {
  const _GatewayBottomMask();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 18),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.brand,
                borderRadius: BorderRadius.all(
                  Radius.circular(AppRadius.control),
                ),
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Text(
                  'TrustRemit Payment',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            SizedBox(height: 12),
            Row(
              children: [
                _TrustItem(icon: Icons.https_rounded, label: 'SSL Secure'),
                SizedBox(width: 10),
                _TrustItem(
                  icon: Icons.payments_rounded,
                  label: 'Verified Gateway',
                ),
              ],
            ),
            SizedBox(height: 12),
            Text(
              'Keep this screen open until payment is complete.',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrustItem extends StatelessWidget {
  const _TrustItem({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 18),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
