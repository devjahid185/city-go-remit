import 'package:flutter/material.dart';
import 'package:flutter_apps/src/core/app_colors.dart';
import 'package:flutter_apps/src/features/auth/forgot_page.dart';
import 'package:flutter_apps/src/features/auth/models/geo_location.dart';
import 'package:flutter_apps/src/features/auth/onboarding_page.dart';
import 'package:flutter_apps/src/features/home/home_page.dart';
import 'package:flutter_apps/src/services/api_result.dart';
import 'package:flutter_apps/src/services/auth_api.dart';
import 'package:flutter_apps/src/services/google_auth_service.dart';
import 'package:flutter_apps/src/services/meta_app_events_service.dart';
import 'package:flutter_apps/src/services/push_notification_service.dart';
import 'package:flutter_apps/src/services/session_store.dart';
import 'package:flutter_apps/src/shared/utils/snackbars.dart';
import 'package:flutter_apps/src/shared/utils/validators.dart';
import 'package:flutter_apps/src/shared/widgets/app_button.dart';
import 'package:flutter_apps/src/shared/widgets/app_text_field.dart';
import 'package:flutter_apps/src/shared/widgets/auth_shell.dart';
import 'package:flutter_apps/src/shared/widgets/auth_switch.dart';
import 'package:video_player/video_player.dart';

class LoginPage extends StatefulWidget {
  LoginPage({GeoLocation? location, super.key})
      : location = location ?? GeoLocation.fallback();

  final GeoLocation location;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> with SingleTickerProviderStateMixin {
  static const bool _showGoogleAuth = true;

  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _api = AuthApi();
  final _googleAuth = GoogleAuthService();
  late final AnimationController _videoPulseController;
  late final Animation<double> _videoPulse;
  bool _loading = false;
  bool _googleLoading = false;
  bool _obscure = true;
  String _signupVideoUrl = '';

  @override
  void initState() {
    super.initState();
    _videoPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _videoPulse = Tween<double>(begin: .96, end: 1.06).animate(
      CurvedAnimation(parent: _videoPulseController, curve: Curves.easeInOut),
    );
    _loadSocialLinks();
  }

  @override
  void dispose() {
    _videoPulseController.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _loadSocialLinks() async {
    final result = await _api.appSettings();
    if (!mounted || !result.ok) return;

    final settings = result.data['settings'] as Map<String, dynamic>? ?? {};
    setState(() {
      _signupVideoUrl = settings['signup_video_url']?.toString().trim() ?? '';
    });
  }

  Future<void> _openSignupVideo() async {
    if (_signupVideoUrl.isEmpty) return;

    await showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: .72),
      builder: (_) => _SignupVideoDialog(videoUrl: _signupVideoUrl),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);

    final result = await _api.login(
      email: _email.text.trim(),
      password: _password.text,
    );

    if (!mounted) return;
    setState(() => _loading = false);

    if (result.ok) {
      await _saveLoginAndOpenHome(result, method: 'email');
    } else {
      showAppMessage(context, result.message);
    }
  }

  void _startSignup({required String source, String? email}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OnboardingPage(
          location: widget.location,
          source: source,
          email: email,
        ),
      ),
    );
  }

  Future<void> _continueWithGoogle() async {
    setState(() => _googleLoading = true);
    try {
      final account = await _googleAuth.signIn();
      if (!mounted) return;

      if (account == null) {
        setState(() => _googleLoading = false);
        return;
      }

      final result = await _api.googleLogin(idToken: account.idToken);
      if (!mounted) return;
      setState(() => _googleLoading = false);

      if (result.ok) {
        await _saveLoginAndOpenHome(result, method: 'google');
      } else {
        showAppMessage(context, result.message);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _googleLoading = false);
      showAppMessage(context, 'Google sign-in setup is incomplete. Please try again later.');
    }
  }

  Future<void> _saveLoginAndOpenHome(ApiResult result, {required String method}) async {
    final user = result.data['user'] as Map<String, dynamic>? ?? {};
    final name = user['name']?.toString() ?? 'User';
    final token = result.data['token']?.toString();
    await const SessionStore().saveLogin(
      userName: name,
      userEmail: user['email']?.toString() ?? '',
      userPhone: user['phone']?.toString() ?? '',
      userAddress: user['address']?.toString() ?? '',
      userBalance: double.tryParse(user['balance']?.toString() ?? '') ?? 0,
      referralCode: user['referral_code']?.toString() ?? '',
      referralBonusEarned: double.tryParse(user['referral_bonus_earned']?.toString() ?? '') ?? 0,
      authToken: token,
    );
    await MetaAppEventsService.instance.identifyUser(
      email: user['email']?.toString() ?? '',
      phone: user['phone']?.toString() ?? '',
      name: name,
    );
    await MetaAppEventsService.instance.logLogin(method: method);
    await PushNotificationService.instance.registerSavedUserToken();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => HomePage(name: name),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      title: 'Welcome Back',
      subtitle: 'Sign in securely to manage your wallet.',
      footer: AuthSwitch(
        text: "Don't have an account?",
        action: 'Create account',
        onTap: () => _startSignup(
          source: 'email',
          email: _email.text.trim().contains('@') ? _email.text.trim() : null,
        ),
      ),
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                controller: _email,
                label: 'Email Address',
                hint: 'you@example.com',
                keyboardType: TextInputType.emailAddress,
                validator: requiredEmail,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 20),
              AppTextField(
                controller: _password,
                label: 'Password',
                hint: '••••••••',
                obscureText: _obscure,
                validator: requiredField,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                suffix: IconButton(
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: Colors.grey.shade500,
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ForgotPage()),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.financePrimary,
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Forgot password?',
                    style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
                  ),
                ),
              ),
              const SizedBox(height: 28),
              AppButton(
                label: 'Sign In',
                loading: _loading,
                onPressed: _submit,
              ),
              if (_signupVideoUrl.isNotEmpty) ...[
                const SizedBox(height: 18),
                _SignupVideoCard(
                  animation: _videoPulse,
                  onTap: _openSignupVideo,
                ),
              ],
              if (_showGoogleAuth) ...[
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(child: Divider(color: Colors.grey.shade300)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Text(
                        'Or continue with',
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Expanded(child: Divider(color: Colors.grey.shade300)),
                  ],
                ),
                const SizedBox(height: 20),
                _GoogleButton(loading: _googleLoading, onPressed: _continueWithGoogle),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SignupVideoCard extends StatelessWidget {
  const _SignupVideoCard({
    required this.animation,
    required this.onTap,
  });

  final Animation<double> animation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFFFF5F5),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFFFD6D6)),
          ),
          child: Row(
            children: [
              AnimatedBuilder(
                animation: animation,
                builder: (context, child) {
                  return Transform.scale(
                    scale: animation.value,
                    child: child,
                  );
                },
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF0033),
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFF0033).withValues(alpha: .28),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'একাউন্ট খোলার জন্য ভিডিওটি দেখুন',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                color: AppColors.muted,
                size: 13,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SignupVideoDialog extends StatefulWidget {
  const _SignupVideoDialog({required this.videoUrl});

  final String videoUrl;

  @override
  State<_SignupVideoDialog> createState() => _SignupVideoDialogState();
}

class _SignupVideoDialogState extends State<_SignupVideoDialog> {
  late final VideoPlayerController _controller;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl))
      ..initialize().then((_) {
        if (!mounted) return;
        setState(() {});
        _controller.play();
      }).catchError((_) {
        if (!mounted) return;
        setState(() => _failed = true);
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
      backgroundColor: Colors.transparent,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 390),
          child: AspectRatio(
            aspectRatio: 9 / 16,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Container(
                      color: Colors.black,
                      child: _failed
                          ? const _SignupVideoError()
                          : _controller.value.isInitialized
                              ? GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      _controller.value.isPlaying
                                          ? _controller.pause()
                                          : _controller.play();
                                    });
                                  },
                                  child: FittedBox(
                                    fit: BoxFit.cover,
                                    child: SizedBox(
                                      width: _controller.value.size.width,
                                      height: _controller.value.size.height,
                                      child: VideoPlayer(_controller),
                                    ),
                                  ),
                                )
                              : const Center(
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2.4,
                                  ),
                                ),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Material(
                      color: Colors.black.withValues(alpha: .52),
                      borderRadius: BorderRadius.circular(999),
                      child: InkWell(
                        onTap: () => Navigator.of(context).pop(),
                        borderRadius: BorderRadius.circular(999),
                        child: const SizedBox(
                          width: 40,
                          height: 40,
                          child: Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (_controller.value.isInitialized && !_failed)
                    Positioned(
                      left: 14,
                      right: 14,
                      bottom: 14,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: VideoProgressIndicator(
                          _controller,
                          allowScrubbing: true,
                          colors: const VideoProgressColors(
                            playedColor: AppColors.financePrimary,
                            bufferedColor: Colors.white38,
                            backgroundColor: Colors.white24,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SignupVideoError extends StatelessWidget {
  const _SignupVideoError();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Video could not be loaded. Please try again later.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w600,
            height: 1.35,
          ),
        ),
      ),
    );
  }
}

class _GoogleButton extends StatelessWidget {
  const _GoogleButton({required this.onPressed, required this.loading});

  final VoidCallback onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      width: double.infinity,
      child: OutlinedButton(
        onPressed: loading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: AppColors.ink,
          side: const BorderSide(color: AppColors.financeLine, width: 1.5),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: loading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.financePrimary,
                ),
              )
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'G',
                    style: TextStyle(
                      color: AppColors.financePrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(width: 12),
                  Text(
                    'Continue with Google',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      letterSpacing: .2,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
