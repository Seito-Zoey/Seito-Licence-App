import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../shared/error/failure.dart';
import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../../shared/widgets/underline_text_field.dart';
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

  /// 输入行左右占比：字段 7 / 侧按钮 3（不写死宽度，窄屏自动缩）
  static const _fieldFlex = 7;
  static const _btnFlex = 3;

  /// 侧按钮高对齐下划线输入框渲染高（icon 24 + 下边距 12 = 36），
  /// 比主题按钮（button=48）矮——不然同行会比输入框上下突出
  static const _rowH = 36.0;

  final _codeCtrl = TextEditingController();
  final _staffCodeCtrl = TextEditingController();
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
              flex: _fieldFlex,
              child: UnderlineTextField(
                icon: Icons.badge_outlined,
                controller: _staffCodeCtrl,
                // 码已发出后工号锁定，「修改工號」解锁；
                // 防止工号与验证码错配
                enabled: challenge == null && !sending,
                keyboardType: TextInputType.number,
                maxLength: 7,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                hintText: l10n.otpStaffCodeHint,
                onSubmitted: challenge != null || sending
                    ? null
                    : (_) => send(),
              ),
            ),
            const SizedBox(width: Insets.xs),
            // 「發送」/「重發」同一动作同一样式：全描边；
            // 页面唯一主按钮 = 底部「驗證/登入」
            Expanded(
              flex: _btnFlex,
              child: challenge == null
                  ? OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, _rowH),
                        padding: const EdgeInsets.symmetric(
                          horizontal: Insets.xs,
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
                                  colors.primary,
                                ),
                              ),
                            )
                          : Text(
                              l10n.otpSend,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.1,
                              ),
                            ),
                    )
                  : OutlinedButton(
                      // 次操作降一档用描边按钮，冷却倒计时期间禁用态由主题呈现
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, _rowH),
                        padding: const EdgeInsets.symmetric(
                          horizontal: Insets.xs,
                        ),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: busy || remain > 0 ? null : widget.onResend,
                      child: Text(
                        remain > 0 ? l10n.otpResendIn(remain) : l10n.otpResend,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        style: const TextStyle(fontSize: 13, height: 1.1),
                      ),
                    ),
            ),
          ],
        ),
        if (challenge != null) ...[
          const SizedBox(height: Insets.md),
          // 送达信息条与上行输入框等宽；「更改員工編號」独立在右，
          // 与「發送/重發」同槽位——两行左右缘完全对齐
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                flex: _fieldFlex,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Insets.sm,
                    vertical: Insets.xs,
                  ),
                  decoration: BoxDecoration(
                    color: colors.successSurface,
                    borderRadius: BorderRadius.circular(Radii.sm),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.forward_to_inbox_outlined,
                        size: 18,
                        color: colors.success,
                      ),
                      const SizedBox(width: Insets.xs),
                      Expanded(
                        child: Text(
                          l10n.otpSentTo(challenge.emailMasked),
                          style: TextStyle(
                            color: colors.success,
                            fontSize: 13,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: Insets.xs),
              Expanded(
                flex: _btnFlex,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, _rowH),
                    padding: const EdgeInsets.symmetric(horizontal: Insets.xs),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: busy ? null : widget.onEditStaffCode,
                  child: Text(
                    l10n.otpChangeStaffCode,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    style: const TextStyle(fontSize: 13, height: 1.1),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Insets.xs),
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
            // 与送达信息条同结构：一绿（成功送达）一红（提交失败）语义配对
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: Insets.sm,
                vertical: Insets.xs,
              ),
              decoration: BoxDecoration(
                color: colors.dangerSurface,
                borderRadius: BorderRadius.circular(Radii.sm),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 18,
                    color: colors.danger,
                  ),
                  const SizedBox(width: Insets.xs),
                  Expanded(
                    child: Text(
                      shownError,
                      style: TextStyle(
                        color: colors.danger,
                        fontSize: 13,
                        height: 1.1,
                      ),
                    ),
                  ),
                ],
              ),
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
