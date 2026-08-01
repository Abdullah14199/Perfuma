import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/services/version_check_service.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../auth/presentation/bloc/auth_state.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnim;
  late Animation<double> _scaleAnim;

  AuthState? _pendingAuthState;
  bool _versionCheckDone = false;
  bool _forceUpdateActive = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeIn),
    );
    _scaleAnim = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );
    _controller.forward();

    context.read<AuthBloc>().add(const AuthCheckRequested());
    _runVersionCheck();
  }

  Future<void> _runVersionCheck() async {
    final info = await VersionCheckService.check();

    if (!mounted) return;

    if (info != null && info.hasUpdate) {
      if (info.forceUpdate) {
        setState(() => _forceUpdateActive = true);
      }
      // Show dialog — awaiting it only matters for soft updates (forceUpdate=false)
      // For force updates this never resolves, which is intentional
      await VersionCheckService.showDialog(context, info);
    }

    if (!mounted) return;
    setState(() => _versionCheckDone = true);
    _tryNavigate();
  }

  void _tryNavigate() {
    if (!_versionCheckDone) return;
    if (_forceUpdateActive) return;
    if (_pendingAuthState == null) return;

    final state = _pendingAuthState!;
    Future.delayed(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      if (state is AuthAuthenticated) {
        context.go('/home');
      } else if (state is AuthUnauthenticated) {
        context.go(state.toRegister ? '/register' : '/login');
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthAuthenticated || state is AuthUnauthenticated) {
          _pendingAuthState = state;
          _tryNavigate();
        }
      },
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(gradient: AppColors.darkGradient),
          child: Center(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: ScaleTransition(
                scale: _scaleAnim,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 100,
                      height: 100,
                      decoration: const BoxDecoration(
                        gradient: AppColors.goldGradient,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.spa,
                        color: AppColors.white,
                        size: 52,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      AppStrings.appName,
                      style: GoogleFonts.cormorantGaramond(
                        fontSize: 48,
                        fontWeight: FontWeight.w700,
                        color: AppColors.goldLight,
                        letterSpacing: 8,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      AppStrings.tagline,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: AppColors.white.withValues(alpha: 0.6),
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
