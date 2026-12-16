import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../bloc/otp_login_state.dart';

/// 電郵 OTP 两步表单（员工编号 → 验证码），不含 Scaffold/卡片框架：
/// 供登录页分段选择器与 `/login/otp` 独立页共用。
class OtpLoginForm extends StatefulWidget {
  const OtpLoginForm({
    super.key,
    required this.state,
    required this.onSendOtp,
    required this.onVerify,
    required this.onResend,
    required this.onEditEmail,
  });

  final OtpLoginState state;
  final ValueChanged<String> onSendOtp;
  final ValueChanged<String> onVerify;
  final VoidCallback onResend;
  final VoidCallback onEditEmail;

  @override
  State<OtpLoginForm> createState() => _OtpLoginFormState();
}

class _OtpLoginFormState extends State<OtpLoginForm> {
  final _codeCtrl = TextEditingController();
  final _staffCodeCtrl = TextEditingController();
  Timer? _tick;
  DateTime? _resendAt;

  @override
  void initState() {
    super.initState();
    _syncFromState(widget.state);
  }

  /// 倒计时计时器懒启动：仅重发冷却期每秒刷新，归零即停（不常驻空转）。
  void _ensureTick() {
    _tick ??= Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_resendAt == null || !DateTime.now().isBefore(_resendAt!)) {
        t.cancel();
        _tick = null;
      }
      setState(() {});
    });
  }

  @override
  void didUpdateWidget(OtpLoginForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state) _syncFromState(widget.state);
  }

  void _syncFromState(OtpLoginState state) {
    switch (state) {
      case OtpEnteringEmail(:final staffCode):
        if (_staffCodeCtrl.text != staffCode) _staffCodeCtrl.text = staffCode;
      case OtpAwaitingCode(:final challenge):
        _resendAt = DateTime.now().add(
          Duration(seconds: challenge.resendAfterSec),
        );
        _ensureTick();
      case _:
        break;
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    _staffCodeCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  /// mn_staff.code 为 char(7)：非空且 ≤7 位数字；不足 7 位由 repo 前缀补零。
  bool _validCode(String v) => v.isNotEmpty && v.length <= 7;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final enteringEmail = state is OtpEnteringEmail || state is OtpSending;
    final busy = state is OtpSending || state is OtpVerifying;

    if (enteringEmail) {
      return _EmailStep(
        staffCodeCtrl: _staffCodeCtrl,
        sending: state is OtpSending,
        validCode: _validCode,
        onSend: widget.onSendOtp,
      );
    }
    return _CodeStep(
      state: state,
      codeCtrl: _codeCtrl,
      resendAt: _resendAt,
      busy: busy,
      onVerify: widget.onVerify,
      onResend: widget.onResend,
      onEditEmail: widget.onEditEmail,
    );
  }
}

class _EmailStep extends StatelessWidget {
  const _EmailStep({
    required this.staffCodeCtrl,
    required this.sending,
    required this.validCode,
    required this.onSend,
  });

  final TextEditingController staffCodeCtrl;
  final bool sending;
  final bool Function(String) validCode;
  final ValueChanged<String> onSend;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: staffCodeCtrl,
          enabled: !sending,
          keyboardType: TextInputType.number,
          maxLength: 7,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            counterText: '',
            labelText: l10n.otpStaffCodeLabel,
            hintText: l10n.otpStaffCodeHint,
            prefixIcon: const Icon(Icons.badge_outlined),
          ),
          onSubmitted: sending
              ? null
              : (v) {
                  if (validCode(v.trim())) onSend(v.trim());
                },
        ),
        const SizedBox(height: Insets.lg),
        FilledButton.icon(
          onPressed: sending
              ? null
              : () {
                  final code = staffCodeCtrl.text.trim();
                  if (validCode(code)) {
                    onSend(code);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.otpStaffCodeInvalid)),
                    );
                  }
                },
          icon: sending
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator.adaptive(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation(colors.textInverse),
                  ),
                )
              : Icon(Icons.mail_outline, color: colors.textInverse),
          label: Text(
            l10n.otpSend,
            style: TextStyle(color: colors.textInverse, fontSize: 16),
          ),
        ),
      ],
    );
  }
}

class _CodeStep extends StatelessWidget {
  const _CodeStep({
    required this.state,
    required this.codeCtrl,
    required this.resendAt,
    required this.busy,
    required this.onVerify,
    required this.onResend,
    required this.onEditEmail,
  });

  final OtpLoginState state;
  final TextEditingController codeCtrl;
  final DateTime? resendAt;
  final bool busy;
  final ValueChanged<String> onVerify;
  final VoidCallback onResend;
  final VoidCallback onEditEmail;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final l10n = context.l10n;
    final challenge = switch (state) {
      OtpAwaitingCode(:final challenge) => challenge,
      OtpVerifying(:final challenge) => challenge,
      _ => null,
    };
    if (challenge == null) return const SizedBox.shrink();

    final remain = resendAt == null
        ? 0
        : resendAt!.difference(DateTime.now()).inSeconds.clamp(0, 999);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.otpSentTo(challenge.email),
          textAlign: TextAlign.center,
          style: TextStyle(color: colors.textSecondary, fontSize: 14),
        ),
        const SizedBox(height: Insets.lg),
        TextField(
          controller: codeCtrl,
          enabled: !busy,
          autofocus: true,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          maxLength: 6,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: const TextStyle(fontSize: 22, letterSpacing: 8),
          decoration: InputDecoration(
            counterText: '',
            labelText: l10n.otpCodeLabel,
          ),
          onSubmitted: busy
              ? null
              : (v) {
                  if (v.length == 6) onVerify(v);
                },
        ),
        if (challenge.devCode != null)
          Padding(
            padding: const EdgeInsets.only(top: Insets.xs),
            child: Text(
              l10n.otpDevHint(challenge.devCode!),
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.warning, fontSize: 12),
            ),
          ),
        const SizedBox(height: Insets.lg),
        FilledButton.icon(
          onPressed: busy
              ? null
              : () {
                  final code = codeCtrl.text;
                  if (code.length == 6) onVerify(code);
                },
          icon: busy
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator.adaptive(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation(colors.textInverse),
                  ),
                )
              : Icon(Icons.verified_user_outlined, color: colors.textInverse),
          label: Text(
            l10n.otpVerify,
            style: TextStyle(color: colors.textInverse, fontSize: 16),
          ),
        ),
        const SizedBox(height: Insets.sm),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextButton(
              onPressed: busy ? null : onEditEmail,
              child: Text(l10n.otpChangeEmail),
            ),
            TextButton(
              onPressed: busy || remain > 0 ? null : onResend,
              child: Text(
                remain > 0 ? l10n.otpResendIn(remain) : l10n.otpResend,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
