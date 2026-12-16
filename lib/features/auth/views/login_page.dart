import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/l10n/failure_l10n.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import 'login_view.dart';

/// P01 登录页。默认方式電郵 OTP → `/login/otp`；Microsoft 为次选。
/// 失败 SnackBar 走 messageForFailure；跳转由 router redirect 负责。
class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listenWhen: (_, current) => current is AuthSubmitFailure,
      listener: (context, state) {
        final failure = (state as AuthSubmitFailure).failure;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.messageForFailure(failure))),
        );
      },
      builder: (context, state) => LoginView(
        isSubmitting: state is AuthSubmitInProgress,
        onUseOtp: () => context.go('/login/otp'),
        onLogin: () => context.read<AuthBloc>().add(const AuthLoginSubmitted()),
      ),
    );
  }
}
