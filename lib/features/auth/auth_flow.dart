import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import 'login_screen.dart';
import 'onboarding_screen.dart';
import 'register_screen.dart';

enum _Stage { onboarding, login, register }

class AuthFlow extends StatefulWidget {
  const AuthFlow({required this.api, super.key});
  final ApiClient api;
  @override
  State<AuthFlow> createState() => _AuthFlowState();
}

class _AuthFlowState extends State<AuthFlow> {
  _Stage _stage = _Stage.onboarding;

  @override
  Widget build(BuildContext context) => switch (_stage) {
    _Stage.onboarding => OnboardingScreen(
      onStart: () => setState(() => _stage = _Stage.login),
    ),
    _Stage.login => LoginScreen(
      api: widget.api,
      onBack: () => setState(() => _stage = _Stage.onboarding),
      onRegister: () => setState(() => _stage = _Stage.register),
    ),
    _Stage.register => RegisterScreen(
      api: widget.api,
      onBack: () => setState(() => _stage = _Stage.login),
      onLogin: () => setState(() => _stage = _Stage.login),
    ),
  };
}
