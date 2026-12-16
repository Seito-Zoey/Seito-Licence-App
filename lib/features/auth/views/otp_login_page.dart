import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/l10n/failure_l10n.dart';
import '../../../shared/logging/app_logger.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/otp_login_cubit.dart';
import '../bloc/otp_login_state.dart';
import '../domain/repositories/auth_repository.dart';
import 'otp_login_view.dart';

/// 電郵 OTP 登录页。OtpLoginCubit 页面级持有；
/// 验码成功把 session 交给全局 AuthBloc，跳转由 router redirect 负责。
class OtpLoginPage extends StatelessWidget {
  const OtpLoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => OtpLoginCubit(
        authRepository: context.read<AuthRepository>(),
        logger: context.read<AppLogger>(),
      ),
      child: BlocConsumer<OtpLoginCubit, OtpLoginState>(
        listenWhen: (_, current) =>
            current is OtpLoginFailed || current is OtpVerified,
        listener: (context, state) {
          switch (state) {
            case OtpLoginFailed(:final failure):
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(context.messageForFailure(failure))),
              );
            case OtpVerified(:final session):
              context.read<AuthBloc>().add(AuthSessionEstablished(session));
            case _:
              break;
          }
        },
        builder: (context, state) => OtpLoginView(
          state: state,
          onSendOtp: (email) => context.read<OtpLoginCubit>().sendOtp(email),
          onVerify: (code) => context.read<OtpLoginCubit>().verify(code),
          onResend: () => context.read<OtpLoginCubit>().resend(),
          onEditEmail: () => context.read<OtpLoginCubit>().editEmail(),
          onUseMicrosoft: () => context.go('/login'),
        ),
      ),
    );
  }
}
