import 'package:flutter/material.dart';

import '../error/failure.dart';
import '../l10n/failure_l10n.dart';

/// 统一的失败提示入口：非阻塞 SnackBar。
/// 页面只调用它，不要各自拼 `ScaffoldMessenger` + `SnackBar`。
void showFailureSnackBar(BuildContext context, Failure failure) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(context.messageForFailure(failure))));
}
