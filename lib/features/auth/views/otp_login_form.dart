import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../shared/error/failure.dart';
import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../bloc/otp_login_state.dart';
import '../domain/entities/otp_challenge.dart';

/// OTP 登录表单（工号 + 验证码单屏布局），不含 Scaffold/卡片框架。
/// 工号发出验证码后锁定，点「修改工號」回到可编辑态；验证码为拆分数位下划线样式。
class OtpLoginForm extends StatefulWidget {
  const OtpLoginForm({
    super.key,
    required this.state,
    required this.onSendOtp,
    required this.onVerify,
    required this.onResend,
    required this.onEditStaffCode,
    this.errorText,
  });

  final OtpLoginState state;

  /// 服务端/网络提交失败提示（page 持有）；本地校验错误优先于它展示
  final String? errorText;
  final ValueChanged<String> onSendOtp;
  final ValueChanged<String> onVerify;
  final VoidCallback onResend;
  final VoidCallback onEditStaffCode;

  @override
  State<OtpLoginForm> createState() => _OtpLoginFormState();
}

class _OtpLoginFormState extends State<OtpLoginForm> {
  static const _codeLength = 6;

  final _codeCtrl = TextEditingController();
  final _staffCodeCtrl = TextEditingController();
  final _staffCodeFocus = FocusNode();
  Timer? _tick;
  DateTime? _resendAt;

  /// 表单内校验提示（工号非法等），展示在登录按钮下方而非屏幕底部 SnackBar
  String? _errorText;

  /// 上一个生效的 challenge：同一对象重发（验码失败回等待态）不重置倒计时，
  /// 只有换新码（resend/重发）才重新起 60s。
  OtpChallenge? _lastChallenge;

  @override
  void initState() {
    super.initState();
    _codeCtrl.addListener(_onCodeChanged);
    // 聚焦时下划线变 primary
    _staffCodeFocus.addListener(() => setState(() {}));
    _staffCodeCtrl.addListener(() {
      if (_errorText != null) setState(() => _errorText = null);
    });
    _syncFromState(widget.state);
  }

  /// 验证码输满自动提交（验码中不重复触发）。
  void _onCodeChanged() {
    setState(() {});
    if (_codeCtrl.text.length == _codeLength && widget.state is! OtpVerifying) {
      widget.onVerify(_codeCtrl.text);
    }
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
      case OtpEnteringStaffCode(:final staffCode):
        if (_staffCodeCtrl.text != staffCode) _staffCodeCtrl.text = staffCode;
        // 回到改工号态时清掉旧码，防止拿新工号配旧验证码提交
        _codeCtrl.clear();
        _resendAt = null;
        _lastChallenge = null;
      case OtpAwaitingCode(:final challenge):
        // 工号回显以规范化值为准（服务端/repo 已补零至 7 位）
        if (_staffCodeCtrl.text != challenge.staffCode) {
          _staffCodeCtrl.text = challenge.staffCode;
        }
        if (!identical(challenge, _lastChallenge)) {
          _lastChallenge = challenge;
          _resendAt = DateTime.now().add(
            Duration(seconds: challenge.resendAfterSec),
          );
          _ensureTick();
        }
      // 验码类失败：清掉错码让用户重输，并解锁重发按钮（可立即取新码）；
      // 409200 走 OtpSessionConflict 不经此分支，force 重试的码不受影响
      case OtpLoginFailed(:final failure):
        if (failure.code == FailureCode.otpInvalid ||
            failure.code == FailureCode.otpExpired ||
            failure.code == FailureCode.otpAttemptsExceeded) {
          _codeCtrl.clear();
          _resendAt = null;
        }
        // 429200 服务端重发冷却：已发的码仍有效，按 retryAfterSec 倒数
        // （恢复回 OtpAwaitingCode 时同 challenge 不会重置 _resendAt）
        final retry = failure.retryAfterSec;
        if (retry != null && retry > 0) {
          _resendAt = DateTime.now().add(Duration(seconds: retry));
          _ensureTick();
        }
      case _:
        break;
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    _staffCodeFocus.dispose();
    _staffCodeCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  /// staffId 为 7 位纯数字：非空且 ≤7 位数字；不足 7 位由 repo 前缀补零。
  bool _validCode(String v) => v.isNotEmpty && v.length <= 7;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final l10n = context.l10n;
    final state = widget.state;
    final challenge = switch (state) {
      OtpAwaitingCode(:final challenge) => challenge,
      OtpVerifying(:final challenge) => challenge,
      OtpSessionConflict(:final challenge) => challenge,
      _ => null,
    };
    final sending = state is OtpSending;
    final busy = sending || state is OtpVerifying;
    final remain = _resendAt == null
        ? 0
        : _resendAt!.difference(DateTime.now()).inSeconds.clamp(0, 999);
    final canLogin =
        challenge != null && _codeCtrl.text.length == _codeLength && !busy;
    // 本地校验错误（刚触发）优先，其次最近一次服务端提交失败
    final shownError = _errorText ?? widget.errorText;

    void send() {
      final code = _staffCodeCtrl.text.trim();
      if (_validCode(code)) {
        // 7 位工号：输入不足位时展示层同步补零（repo 发请求前也会再补一次）
        final normalized = code.padLeft(7, '0');
        _staffCodeCtrl.text = normalized;
        widget.onSendOtp(normalized);
      } else {
        setState(() => _errorText = l10n.otpStaffCodeInvalid);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          // 按钮与输入框垂直居中对齐（字段高度随 label/错误态变化，不要手写偏移）
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              // 自绘下划线 + Row 底边对齐：图标与文字底边由布局保证对齐，
              // 不用 InputDecorator 的 prefixIcon（它按「文字+padding」区域
              // 居中，padding 一变图标文字就错位）
              child: Container(
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      // 聚焦输入时下划线高亮主题色
                      color: _staffCodeFocus.hasFocus
                          ? colors.primary
                          : colors.border,
                    ),
                  ),
                ),
                padding: const EdgeInsets.only(bottom: Insets.md),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Icon(
                      Icons.badge_outlined,
                      size: ControlSize.icon,
                      color: colors.textSecondary,
                    ),
                    const SizedBox(width: Insets.sm),
                    Expanded(
                      child: TextField(
                        controller: _staffCodeCtrl,
                        focusNode: _staffCodeFocus,
                        // 码已发出后工号锁定，「修改工號」解锁；
                        // 防止工号与验证码错配
                        enabled: challenge == null && !sending,
                        keyboardType: TextInputType.number,
                        maxLength: 7,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: InputDecoration(
                          isCollapsed: true,
                          border: InputBorder.none,
                          counterText: '',
                          hintText: l10n.otpStaffCodeHint,
                        ),
                        onSubmitted: challenge != null || sending
                            ? null
                            : (_) => send(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: Insets.xs),
            challenge == null
                ? FilledButton(
                    // 主题 FilledButton 是 Size.fromHeight（宽∞），Row 无界宽
                    // 里必须给有限 minimumSize（同 outlinedButtonTheme 的口径）；
                    // 收紧横向 padding，把宽度留给工号输入框
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, ControlSize.buttonMd),
                      padding: const EdgeInsets.symmetric(
                        horizontal: Insets.sm,
                      ),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: sending ? null : send,
                    child: sending
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator.adaptive(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation(
                                colors.onPrimary,
                              ),
                            ),
                          )
                        : Text(l10n.otpSend),
                  )
                : TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: Size.zero,
                      padding: const EdgeInsets.symmetric(
                        horizontal: Insets.xs,
                      ),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: busy || remain > 0 ? null : widget.onResend,
                    child: Text(
                      remain > 0 ? l10n.otpResendIn(remain) : l10n.otpResend,
                    ),
                  ),
          ],
        ),
        if (challenge != null) ...[
          const SizedBox(height: Insets.sm),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.otpSentTo(challenge.emailMasked),
                  style: TextStyle(color: colors.textSecondary, fontSize: 13),
                ),
              ),
              TextButton(
                // TextButton 默认最小高 48 会把提示行撑高，收紧成文字高度
                style: TextButton.styleFrom(
                  minimumSize: Size.zero,
                  padding: const EdgeInsets.symmetric(horizontal: Insets.xs),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: busy ? null : widget.onEditStaffCode,
                child: Text(l10n.otpChangeStaffCode),
              ),
            ],
          ),
          _PinCodeField(controller: _codeCtrl, enabled: !busy),
        ],
        const SizedBox(height: Insets.lg),
        FilledButton.icon(
          onPressed: canLogin ? () => widget.onVerify(_codeCtrl.text) : null,
          icon: busy && challenge != null
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator.adaptive(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation(colors.onPrimary),
                  ),
                )
              : Icon(Icons.login, color: canLogin ? colors.onPrimary : null),
          label: Text(
            l10n.otpVerify,
            style: TextStyle(
              color: canLogin ? colors.onPrimary : null,
              fontSize: 16,
            ),
          ),
        ),
        if (shownError != null)
          Padding(
            padding: const EdgeInsets.only(top: Insets.sm),
            child: Text(
              shownError,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.danger, fontSize: 13),
            ),
          ),
      ],
    );
  }
}

/// 拆分数位验证码输入：6 个下划线格 + 叠在上面的透明 TextField 承接输入。
/// 当前格高亮主色；支持 oneTimeCode 自动填充，输满由调用方监听器提交。
class _PinCodeField extends StatefulWidget {
  const _PinCodeField({required this.controller, required this.enabled});

  final TextEditingController controller;
  final bool enabled;

  @override
  State<_PinCodeField> createState() => _PinCodeFieldState();
}

class _PinCodeFieldState extends State<_PinCodeField> {
  static const _cells = 6;

  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_rebuild);
    widget.controller.addListener(_rebuild);
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final text = widget.controller.text;
    return GestureDetector(
      onTap: widget.enabled ? _focusNode.requestFocus : null,
      child: Center(
        // 宽度上限 336：窄屏内 Expanded 等比收缩，不再按固定 44 溢出卡片
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 336),
          child: Stack(
            children: [
              Row(
                children: [
                  for (var i = 0; i < _cells; i++) ...[
                    if (i > 0) const SizedBox(width: Insets.sm),
                    Expanded(child: _cell(colors, text, i)),
                  ],
                ],
              ),
              Positioned.fill(
                child: Opacity(
                  opacity: 0,
                  child: TextField(
                    controller: widget.controller,
                    focusNode: _focusNode,
                    enabled: widget.enabled,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    maxLength: _cells,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    autofillHints: const [AutofillHints.oneTimeCode],
                    enableInteractiveSelection: false,
                    contextMenuBuilder: (_, _) => const SizedBox.shrink(),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      counterText: '',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cell(AppThemeColors colors, String text, int i) {
    final filled = i < text.length;
    final active = i == text.length && _focusNode.hasFocus;
    return Container(
      // 与输入框同高；数字贴近下划线（参考样式），不是整格垂直居中
      height: ControlSize.input,
      alignment: Alignment.bottomCenter,
      padding: const EdgeInsets.only(bottom: Insets.xs),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            width: active ? 2 : 1.5,
            color: filled || active ? colors.primary : colors.border,
          ),
        ),
      ),
      child: Text(
        filled ? text[i] : '',
        style: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: colors.textPrimary,
        ),
      ),
    );
  }
}
