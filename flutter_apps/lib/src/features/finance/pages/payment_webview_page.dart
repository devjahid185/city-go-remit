import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_apps/src/core/app_colors.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

class PaymentWebViewPage extends StatefulWidget {
  const PaymentWebViewPage({
    required this.url,
    required this.title,
    super.key,
  });

  final String url;
  final String title;

  @override
  State<PaymentWebViewPage> createState() => _PaymentWebViewPageState();
}

class _PaymentWebViewPageState extends State<PaymentWebViewPage> {
  late final WebViewController _controller;
  int _progress = 0;
  double _webScrollY = 0;
  String _currentUrl = '';
  String _pageTitle = '';
  String _pageSignal = '';
  bool _gatewayReady = false;
  bool _finished = false;
  bool _exitDialogOpen = false;
  bool _allowPop = false;

  static const MethodChannel _layoutChannel = MethodChannel(
    'city_go_remit/layout',
  );
  static const double _topMaskHeight = 78;
  static const double _bottomMaskHeight = 220;
  static const double _bottomPrivacyCoverHeight = 130;
  static const double _middleMaskHeight = 100;
  static const bool _showGatewayMasks = false;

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
          onPageStarted: (url) {
            if (!mounted) return;
            _handleTerminalUrl(url);
            setState(() {
              _currentUrl = url;
              _gatewayReady = false;
            });
          },
          onNavigationRequest: (request) {
            _updateCurrentUrl(request.url);
            _handleTerminalUrl(request.url);
            return NavigationDecision.navigate;
          },
          onUrlChange: (change) {
            final url = change.url;
            if (url != null) {
              _updateCurrentUrl(url);
              _handleTerminalUrl(url);
              unawaited(_refreshPageSignals());
            }
          },
          onPageFinished: (url) async {
            if (!mounted) return;
            setState(() {
              _progress = 100;
              _currentUrl = url;
            });
            unawaited(_refreshPageSignals());
            _schedulePageSignalRefreshes();
            unawaited(_prepareGatewayForReveal());
          },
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

  void _updateCurrentUrl(String url) {
    if (!mounted || _currentUrl == url) return;
    setState(() => _currentUrl = url);
  }

  void _handleTerminalUrl(String url) {
    final lowered = url.toLowerCase();
    final successful = lowered.contains('/success') || lowered.contains('payment-success') || lowered.contains('flag=success') || lowered.contains('status=success');
    final failed = lowered.contains('/failed') || lowered.contains('/fail') || lowered.contains('payment-fail') || lowered.contains('/canceled') || lowered.contains('/cancel') || lowered.contains('flag=fail') || lowered.contains('flag=cancel');

    if (_finished || (!successful && !failed)) return;
    _finished = true;
    _closePayment(successful);
  }

  Future<String> _paymentPageSignal() async {
    try {
      final value = await _controller.runJavaScriptReturningResult(
        r"`${location.href} ${document.title} ${document.body ? document.body.innerText : ''}`.slice(0, 2500)",
      );
      return value.toString();
    } catch (_) {
      return '';
    }
  }

  Future<void> _refreshPageSignals() async {
    try {
      final title = await _controller.getTitle();
      final pageSignal = await _paymentPageSignal();
      if (!mounted) return;
      setState(() {
        _pageTitle = title ?? '';
        _pageSignal = pageSignal;
      });
      _handleTerminalSignal('$_currentUrl ${title ?? ''} $pageSignal');
    } catch (_) {}
  }

  void _schedulePageSignalRefreshes() {
    for (final delay in const [
      Duration(milliseconds: 350),
      Duration(milliseconds: 900),
      Duration(milliseconds: 1600),
      Duration(milliseconds: 2600),
      Duration(milliseconds: 4200),
      Duration(milliseconds: 6500),
    ]) {
      Future<void>.delayed(delay, () {
        if (!mounted || _finished) return;
        unawaited(_refreshPageSignals());
      });
    }
  }

  void _handleTerminalSignal(String signal) {
    final haystack = signal.toLowerCase();
    final successful = haystack.contains('thanks for your order') ||
        haystack.contains('payment successful') ||
        haystack.contains('payment success') ||
        haystack.contains('successfully paid') ||
        haystack.contains('transaction successful') ||
        (haystack.contains('payment amount') &&
            haystack.contains('complete') &&
            haystack.contains('reference id'));
    final failed = haystack.contains('payment failed') ||
        haystack.contains('transaction failed') ||
        haystack.contains('payment cancelled') ||
        haystack.contains('payment canceled') ||
        haystack.contains('transaction cancelled') ||
        haystack.contains('transaction canceled');

    if (_finished || (!successful && !failed)) return;
    _finished = true;
    _closePayment(successful);
  }

  Future<void> _prepareGatewayForReveal() async {
    await _replaceGatewayBrandText();
    await Future<void>.delayed(const Duration(milliseconds: 160));
    await _replaceGatewayBrandText();
    if (!mounted) return;
    setState(() => _gatewayReady = true);
  }

  Future<void> _replaceGatewayBrandText() async {
    try {
      await _controller.runJavaScript(r"""
        (() => {
          const replacements = [
            [/sokherbazarshop/gi, 'Trust Remit'],
            [/sokherbazar shop/gi, 'Trust Remit'],
            [/sokher bazar/gi, 'Trust Remit'],
            [/sokherbazar\.shop/gi, 'Trust Remit'],
            [/sohoj bazar/gi, 'Trust Remit'],
            [/sohojbazar/gi, 'Trust Remit'],
            [/sohoj it/gi, 'Trust Remit'],
            [/sohojbazar\.com/gi, 'Trust Remit'],
            [/gadget store/gi, 'Trust Remit'],
            [/store gadget/gi, 'Trust Remit'],
            [/gadgetstore/gi, 'Trust Remit'],
            [/storegadget\.online/gi, 'Trust Remit']
          ];

          const applyReplacements = (value) => {
            let text = value || '';
            replacements.forEach(([pattern, replacement]) => {
              text = text.replace(pattern, replacement);
            });
            return text;
          };

          const replaceText = (root) => {
            if (!root || !root.body) return;
            const walker = document.createTreeWalker(
              root.body,
              NodeFilter.SHOW_TEXT,
              {
                acceptNode: (node) => {
                  const parent = node.parentElement;
                  if (!parent) return NodeFilter.FILTER_REJECT;
                  const tag = parent.tagName.toLowerCase();
                  if (['script', 'style', 'textarea', 'input', 'select', 'option'].includes(tag)) {
                    return NodeFilter.FILTER_REJECT;
                  }
                  return NodeFilter.FILTER_ACCEPT;
                }
              }
            );

            const nodes = [];
            while (walker.nextNode()) nodes.push(walker.currentNode);
            nodes.forEach((node) => {
              const original = node.nodeValue || '';
              const text = applyReplacements(original);
              if (text !== original) node.nodeValue = text;
            });

            document.title = applyReplacements(document.title);
            root.body.querySelectorAll('[title],[alt],[aria-label],[placeholder],input[value],meta[name="description"]').forEach((element) => {
              ['title', 'alt', 'aria-label', 'placeholder', 'value', 'content'].forEach((attribute) => {
                if (!element.hasAttribute(attribute)) return;
                const original = element.getAttribute(attribute) || '';
                const text = applyReplacements(original);
                if (text !== original) element.setAttribute(attribute, text);
              });
            });
          };

          const hideNode = (node) => {
            if (!node || !node.style) return;
            node.style.setProperty('display', 'none', 'important');
            node.style.setProperty('visibility', 'hidden', 'important');
            node.style.setProperty('height', '0px', 'important');
            node.style.setProperty('min-height', '0px', 'important');
            node.style.setProperty('margin', '0px', 'important');
            node.style.setProperty('padding', '0px', 'important');
            node.style.setProperty('overflow', 'hidden', 'important');
          };

          const cleanText = (value) => (value || '').replace(/\s+/g, ' ').trim().toLowerCase();

          const hideSelfOrAction = (element) => {
            const action = element.closest('a,button,label,[role="button"]');
            hideNode(action || element);
          };

          const hideRememberCard = (element) => {
            let target = element.closest('label') || element;
            for (let i = 0; i < 2; i += 1) {
              const parent = target.parentElement;
              if (!parent || parent === document.body) break;
              const rect = parent.getBoundingClientRect();
              const text = cleanText(parent.innerText);
              if (rect.height <= 70 && text.includes('remember this card')) {
                target = parent;
              }
            }
            hideNode(target);
          };

          const hideTextItems = () => {
            const shortLabels = ['offers', 'login', 'support', 'faq'];
            document.body.querySelectorAll('a,button,span,p,label').forEach((element) => {
              const text = cleanText(element.innerText);
              if (shortLabels.includes(text)) {
                hideSelfOrAction(element);
              }
              if (text.includes('remember this card')) {
                hideRememberCard(element);
              }
            });
          };

          const hideSslCommerzBadges = () => {
            document.body.querySelectorAll('img,svg').forEach((element) => {
              const source = cleanText(`${element.getAttribute('src') || ''} ${element.getAttribute('alt') || ''} ${element.getAttribute('title') || ''} ${element.outerHTML || ''}`);
              if (
                source.includes('sslcommerz') ||
                source.includes('ssl commerz') ||
                source.includes('pci') ||
                source.includes('payment systems operator')
              ) {
                hideNode(element);
              }
            });

            document.body.querySelectorAll('a,button,span,p').forEach((element) => {
              const text = cleanText(element.innerText);
              if (text === 'powered by' || text.includes('sslcommerz')) {
                hideSelfOrAction(element);
              }
            });
          };

          const hideEpsMerchantId = () => {
            const merchantIdPattern = /^mid\s*:\s*em[a-z0-9-]*$/i;

            document.body.querySelectorAll('*').forEach((element) => {
              const text = (element.innerText || element.textContent || '')
                .replace(/\s+/g, ' ')
                .trim();

              if (!merchantIdPattern.test(text)) return;

              const hasMatchingChild = Array.from(element.children).some((child) => {
                const childText = (child.innerText || child.textContent || '')
                  .replace(/\s+/g, ' ')
                  .trim();
                return merchantIdPattern.test(childText);
              });

              if (!hasMatchingChild) hideNode(element);
            });
          };

          const hideSslTransactionId = () => {
            const transactionIdPattern = /^trx\s*id\s*:\s*\S*$/i;

            document.body.querySelectorAll('*').forEach((element) => {
              const text = (element.innerText || element.textContent || '')
                .replace(/\s+/g, ' ')
                .trim();

              if (!transactionIdPattern.test(text)) return;

              const hasMatchingChild = Array.from(element.children).some((child) => {
                const childText = (child.innerText || child.textContent || '')
                  .replace(/\s+/g, ' ')
                  .trim();
                return transactionIdPattern.test(childText);
              });

              if (!hasMatchingChild) hideNode(element);
            });
          };

          const breakProviderLogos = () => {
            document.body.querySelectorAll('img').forEach((element) => {
              const source = cleanText(`${element.getAttribute('src') || ''} ${element.getAttribute('alt') || ''} ${element.getAttribute('title') || ''} ${element.outerHTML || ''}`);
              const nearby = cleanText(element.closest('header,nav,.header,.navbar,.merchant,.brand,.logo,[class*="header"],[class*="merchant"],[class*="brand"],[class*="logo"]')?.innerText || '');
              const rect = element.getBoundingClientRect();
              const isProviderLogo =
                source.includes('sohoj') ||
                source.includes('gadget') ||
                source.includes('store') ||
                nearby.includes('trust remit') ||
                nearby.includes('sohoj') ||
                nearby.includes('gadget') ||
                (rect.top < 220 && rect.width <= 130 && rect.height <= 90);

              if (!isProviderLogo) return;

              element.removeAttribute('src');
              element.removeAttribute('srcset');
              element.style.setProperty('opacity', '0', 'important');
              element.style.setProperty('visibility', 'hidden', 'important');
            });
          };

          const run = () => {
            try {
              replaceText(document);
              hideTextItems();
              hideSslCommerzBadges();
              hideEpsMerchantId();
              hideSslTransactionId();
              breakProviderLogos();
            } catch (_) {}
          };

          [100, 350, 800, 1500, 2600, 4200, 6500, 9000].forEach((delay) => {
            setTimeout(run, delay);
          });

          const attachObserver = () => {
            if (!document.body) {
              setTimeout(attachObserver, 250);
              return;
            }

            if (window.__trustRemitBrandObserver) return;

            let pending = false;
            window.__trustRemitBrandObserver = new MutationObserver(() => {
              if (pending) return;
              pending = true;
              setTimeout(() => {
                pending = false;
                run();
              }, 250);
            });

            window.__trustRemitBrandObserver.observe(document.body, {
              childList: true,
              subtree: true
            });
          };

          attachObserver();
        })();
      """);
    } catch (_) {}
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
    final showMiddleMask = !_isOtpPage;

    return PopScope(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) unawaited(_confirmExit());
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          foregroundColor: AppColors.ink,
          title: Text(
            widget.title,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          actions: [
            IconButton(
              onPressed: () => _controller.reload(),
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        body: MediaQuery(
          data: MediaQuery.of(context).copyWith(viewInsets: EdgeInsets.zero),
          child: Column(
            children: [
              if (_progress < 100)
                LinearProgressIndicator(
                  value: _progress <= 0 ? null : _progress / 100,
                  minHeight: 3,
                  color: AppColors.financePrimary,
                  backgroundColor: AppColors.financeLine,
                ),
              const _PaymentSafetyNotice(),
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AnimatedOpacity(
                      opacity: _gatewayReady ? 1 : 0,
                      duration: const Duration(milliseconds: 160),
                      child: WebViewWidget(controller: _controller),
                    ),
                    if (!_gatewayReady)
                      _GatewayLoadingCover(progress: _progress),
                    if (_showGatewayMasks) ...[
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
                      if (showMiddleMask)
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: bottomMaskOffset + _bottomMaskHeight - 1,
                          height: _middleMaskHeight,
                          child: const IgnorePointer(
                            child: _GatewayMiddleMask(),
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
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmExit() async {
    if (_finished || _exitDialogOpen || !mounted) return;
    _exitDialogOpen = true;
    final shouldExit = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(
          Icons.warning_amber_rounded,
          color: AppColors.financePrimary,
          size: 34,
        ),
        title: const Text('Leave payment?'),
        content: const Text(
          'Leaving before the payment is completed may interrupt the transaction. Please stay on this screen until you see the payment result.',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Continue Payment'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    _exitDialogOpen = false;
    if (shouldExit == true && mounted) {
      _finished = true;
      _closePayment(false);
    }
  }

  void _closePayment(bool result) {
    if (!mounted) return;
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).pop(result);
    });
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

  bool get _isOtpPage {
    final haystack = '$_currentUrl $_pageTitle $_pageSignal'.toLowerCase();
    return haystack.contains('otp') ||
        haystack.contains('one-time') ||
        haystack.contains('one time') ||
        haystack.contains('3ds') ||
        haystack.contains('3dsecure') ||
        haystack.contains('3d-secure') ||
        haystack.contains('three-d') ||
        haystack.contains('threedsecure') ||
        haystack.contains('cardinalcommerce') ||
        haystack.contains('centinelapi') ||
        haystack.contains('stepup') ||
        haystack.contains('/creq') ||
        haystack.contains('acs iframe') ||
        haystack.contains('authentication') ||
        haystack.contains('authenticator') ||
        haystack.contains('challenge') ||
        haystack.contains('authorize') ||
        haystack.contains('verification');
  }
}

class _PaymentSafetyNotice extends StatelessWidget {
  const _PaymentSafetyNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.financePrimary.withValues(alpha: .07),
        border: const Border(
          bottom: BorderSide(color: AppColors.financeLine),
        ),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.lock_clock_rounded,
            color: AppColors.financePrimary,
            size: 20,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Do not press Back until the payment is complete.',
              style: TextStyle(
                color: AppColors.ink,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GatewayLoadingCover extends StatelessWidget {
  const _GatewayLoadingCover({required this.progress});

  final int progress;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.white,
      child: Center(
        child: Container(
          width: 220,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
          decoration: BoxDecoration(
            color: AppColors.financeSurfaceLow,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.financeLine),
            boxShadow: [
              BoxShadow(
                color: AppColors.ink.withValues(alpha: .06),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: AppColors.financePrimary.withValues(alpha: .08),
                  shape: BoxShape.circle,
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 58,
                      height: 58,
                      child: CircularProgressIndicator(
                        value: progress <= 0 ? null : progress / 100,
                        strokeWidth: 3,
                        color: AppColors.financePrimary,
                        backgroundColor: AppColors.financeLine,
                      ),
                    ),
                    const Icon(
                      Icons.shield_rounded,
                      color: AppColors.financePrimary,
                      size: 26,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Trust Remit',
                style: TextStyle(
                  color: AppColors.ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                progress > 0 && progress < 100
                    ? 'Preparing secure payment  $progress%'
                    : 'Preparing secure payment',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.financeMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Please wait and do not press Back.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.financePrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GatewayPrivacyCover extends StatelessWidget {
  const _GatewayPrivacyCover();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: .92),
            Colors.white,
          ],
        ),
      ),
    );
  }
}

class _GatewayTopMask extends StatelessWidget {
  const _GatewayTopMask({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: AppColors.financeLine),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.financePrimary.withValues(alpha: .08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.financePrimary.withValues(alpha: .16),
                ),
              ),
              child: const Icon(
                Icons.lock_rounded,
                color: AppColors.financePrimary,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Secure Checkout',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.financeMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.financeSurfaceLow,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.financeLine),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.verified_user_rounded,
                    color: AppColors.financePrimary,
                    size: 15,
                  ),
                  SizedBox(width: 5),
                  Text(
                    'Protected',
                    style: TextStyle(
                      color: AppColors.ink,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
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

class _GatewayMiddleMask extends StatelessWidget {
  const _GatewayMiddleMask();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(
          top: BorderSide(color: AppColors.financeLine),
          bottom: BorderSide(color: AppColors.financeLine),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: .04),
            blurRadius: 14,
            offset: const Offset(0, -4),
          ),
        ],
      ),
    );
  }
}

class _GatewayBottomMask extends StatelessWidget {
  const _GatewayBottomMask();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(
          top: BorderSide(color: AppColors.financeLine),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: .05),
            blurRadius: 18,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Row(
              children: [
                _TrustPill(
                  icon: Icons.https_rounded,
                  label: 'SSL Secure',
                ),
                SizedBox(width: 8),
                _TrustPill(
                  icon: Icons.payments_rounded,
                  label: 'Verified Gateway',
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.financeSurfaceLow,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.financeLine),
              ),
              child: const Text(
                'TrustRemit Payment',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Keep this screen open until payment is complete.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.financeMuted,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrustPill extends StatelessWidget {
  const _TrustPill({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.financePrimary.withValues(alpha: .06),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: AppColors.financePrimary.withValues(alpha: .12),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: AppColors.financePrimary, size: 16),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.financePrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
