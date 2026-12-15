import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/auth/bloc/auth_bloc.dart';
import '../../features/auth/bloc/auth_event.dart';
import '../../features/auth/bloc/auth_state.dart';
import '../l10n/l10n_x.dart';
import '../theme/app_theme_colors.dart';
import '../theme/app_tokens.dart';

/// PRD 顶栏右侧：当前员工姓名 + 设置图标，点击开账户菜单
///（头像缩写 / 姓名 / 职位 / 登出）。未认证态渲染空盒。
class AccountActions extends StatelessWidget {
  const AccountActions({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final staff = context.select<AuthBloc, String?>((bloc) {
      final state = bloc.state;
      return state is AuthAuthenticated ? state.session.staff.name : null;
    });
    if (staff == null) return const SizedBox.shrink();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(staff, style: TextStyle(color: colors.textInverse, fontSize: 13)),
        PopupMenuButton<String>(
          tooltip: '',
          position: PopupMenuPosition.under,
          icon: Icon(Icons.settings_outlined, color: colors.textInverse),
          onSelected: (value) {
            if (value == 'logout') {
              context.read<AuthBloc>().add(const AuthLogoutRequested());
            }
          },
          itemBuilder: (context) {
            final state = context.read<AuthBloc>().state;
            final s = state is AuthAuthenticated ? state.session.staff : null;
            return [
              PopupMenuItem<String>(
                enabled: false,
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: colors.primary,
                      child: Text(
                        s?.initials ?? '',
                        style: TextStyle(
                          color: colors.textInverse,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: Insets.md),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s?.name ?? '',
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          s?.position ?? '',
                          style: TextStyle(
                            color: colors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem<String>(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout, size: 18, color: colors.danger),
                    const SizedBox(width: Insets.sm),
                    Text(
                      context.l10n.btnLogout,
                      style: TextStyle(color: colors.danger),
                    ),
                  ],
                ),
              ),
            ];
          },
        ),
      ],
    );
  }
}
