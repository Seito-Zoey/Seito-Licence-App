import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/failure_snack_bar.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import 'login_view.dart';

/// P01 登录页（Microsoft + OTP 入口选择页）。
/// TODO(microsoft-auth): 后端无 Entra 接口，当前 /login 直接挂 OtpLoginPage，
/// 本页暂时未挂路由；恢复时把 router.dart 的 /login builder 换回 LoginPage。
/// 失败 SnackBar 走 messageForFailure；跳转由 router redirect 负责。
class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listenWhen: (_, current) => current is AuthSubmitFailure,
      listener: (context, state) {
        final failure = (state as AuthSubmitFailure).failure;
        showFailureSnackBar(context, failure);
      },
      builder: (context, state) => LoginView(
        isSubmitting: state is AuthSubmitInProgress,
        onUseOtp: () => context.go('/login/otp'),
        onLogin: () => context.read<AuthBloc>().add(const AuthLoginSubmitted()),
      ),
    );
  }
}
