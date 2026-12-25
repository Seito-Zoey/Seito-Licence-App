import 'package:flutter/material.dart';

import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../../shared/widgets/header_actions.dart';
import '../../../shared/widgets/common_app_bar.dart';
import '../bloc/otp_login_state.dart';
import 'otp_login_form.dart';

/// OTP 登录纯展示：PRD 主背景 + 白卡，两步（工号 → 验证码）。
/// 表单主体为共享的 [OtpLoginForm]（登录页分段选择器内嵌同一实现）。
class OtpLoginView extends StatelessWidget {
  const OtpLoginView({
    super.key,
    required this.state,
    required this.onSendOtp,
    required this.onVerify,
    required this.onResend,
    required this.onEditStaffCode,
    required this.onUseMicrosoft,
    this.errorText,
  });

  final OtpLoginState state;

  /// 最近一次提交失败的服务端/网络错误提示（page 持有，内联展示）
  final String? errorText;
  final ValueChanged<String> onSendOtp;
  final ValueChanged<String> onVerify;
  final VoidCallback onResend;
  final VoidCallback onEditStaffCode;
  final VoidCallback onUseMicrosoft;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    // TODO(microsoft-auth): 恢复 Microsoft 入口时启用
    // final busy = state is OtpSending || state is OtpVerifying;

    return Scaffold(
      // navy 横幅(顶部 ~1/3) + 灰底 + 白卡骑跨色块下缘
      backgroundColor: colors.background,
      appBar: CommonAppBar(
        title: context.l10n.appName,
        showBack: false,
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: Insets.sm),
            child: HeaderActions(),
          ),
        ],
      ),
      body: SafeArea(
        // 矮屏/横屏/键盘弹出时卡片可滚动
        child: LayoutBuilder(
          builder: (context, outer) {
            // 整页（navy 横幅 + 卡片）同一个滚动容器——矮屏
            // 一起滚，不像之前 Expanded 把灰区锁成独立视口、
            // 只有表单在滚；bandH 设下限防止矮屏时品牌区被压没
            final bandH = outer.maxHeight * 0.3 < 168
                ? 168.0
                : outer.maxHeight * 0.3;
            const overlap = 36.0;
            return SingleChildScrollView(
              child: Column(
                children: [
                  Container(
                    height: bandH,
                    width: double.infinity,
                    color: colors.headerBackground,
                    // PRD 主副标题放在品牌区：主=平台名、副=平台定位
                    // （避开卡片骑跨的 overlap 区）
                    padding: const EdgeInsets.only(bottom: overlap + Insets.sm),
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          context.l10n.appName,
                          style: TextStyle(
                            color: colors.textInverse,
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 2,
                          ),
                        ),
                        const SizedBox(height: Insets.xs),
                        Text(
                          context.l10n.loginTagline,
                          style: TextStyle(
                            color: colors.textInverse,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // 卡片顶边锚在分界线上方 overlap 处——骑跨 navy/灰
                  // 两色边界；与横幅同一份滚动内容，无需 Clip.none。
                  // translate 留下的占位空隙正好当卡片底部边距
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Insets.xl),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Transform.translate(
                          offset: const Offset(0, -overlap),
                          child: Card(
                            margin: EdgeInsets.zero,
                            // 浮卡质感：浅阴影（cardTheme 全局是 0，这里单独给）；
                            // 暗色下卡面提一档（gray850→800）拉开与 gray950
                            // 背景的层次，描边再补一道边界；浅色不变
                            color:
                                Theme.of(context).brightness == Brightness.dark
                                ? colors.surfaceMuted
                                : null,
                            elevation: 2,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(Radii.lg),
                              side: BorderSide(color: colors.border),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(Insets.xl),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // 卡片只留方式标题——平台名移到 navy
                                  // 品牌区，不再三处重复
                                  Text(
                                    context.l10n.otpLoginTitle,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: colors.primary,
                                      fontSize: 20,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: Insets.xl),
                                  OtpLoginForm(
                                    state: state,
                                    errorText: errorText,
                                    onSendOtp: onSendOtp,
                                    onVerify: onVerify,
                                    onResend: onResend,
                                    onEditStaffCode: onEditStaffCode,
                                  ),
                                  const SizedBox(height: Insets.md),
                                  // TODO(microsoft-auth): 后端无 Entra 接口，入口暂时下线；
                                  // 恢复时取消注释（onUseMicrosoft 参数已保留）。
                                  // TextButton(
                                  //   onPressed: busy ? null : onUseMicrosoft,
                                  //   child: Text(context.l10n.loginUseMicrosoft),
                                  // ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
