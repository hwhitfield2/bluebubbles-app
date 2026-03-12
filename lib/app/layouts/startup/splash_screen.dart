import 'package:bluebubbles/app/layouts/setup/setup_view.dart';
import 'package:bluebubbles/app/wrappers/stateful_boilerplate.dart';
import 'package:bluebubbles/app/wrappers/titlebar_wrapper.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SplashScreen extends StatefulWidget {
  SplashScreen({super.key, required this.shouldNavigate});

  final bool shouldNavigate;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends OptimizedState<SplashScreen> with SingleTickerProviderStateMixin {
  bool didNavigate = false;
  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeIn,
    );
    _fadeController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  void navigate() async {
    if (widget.shouldNavigate && !didNavigate) {
      didNavigate = true;
      await Future.delayed(const Duration(milliseconds: 100));
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(PageRouteBuilder(
          transitionDuration: const Duration(seconds: 1),
          pageBuilder: (_, __, ___) => TitleBarWrapper(child: SetupView())), (route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.theme.colorScheme.background,
      body: Center(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Hero(
                tag: "setup-icon",
                child: Image.asset(
                  "assets/icon/icon.png",
                  width: 150,
                  fit: BoxFit.contain,
                  frameBuilder: (context, child, frame, _) {
                    if (frame != null) {
                      navigate();
                    }
                    return child;
                  },
                ),
              ),
              const SizedBox(height: 24),
              Text(
                "BlueBubbles",
                style: context.theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: context.theme.colorScheme.onBackground,
                ) ?? TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: context.theme.colorScheme.onBackground,
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    context.theme.colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
