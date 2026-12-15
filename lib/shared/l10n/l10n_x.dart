import 'package:flutter/widgets.dart';

import '../../l10n/generated/app_localizations.dart';

/// 强类型文案入口：Widget 层统一用 `context.l10n.xxx`。
/// （动态 key / 非 Widget 层用 `translate.dart` 的 `t('a.b')`。）
extension L10nX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
