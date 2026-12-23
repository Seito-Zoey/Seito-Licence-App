import 'package:flutter/widgets.dart';

import '../error/failure.dart';
import 'l10n_x.dart';

/// FailureCode → 用户可见文案。
/// switch 穷举所有 code，新增 code 会编译报错逼补映射（编译期兜底）；
/// 运行期兜底见 [messageForFailure]：未识别信封码附原始码展示便于报障。
extension FailureL10n on BuildContext {
  String messageFor(FailureCode code) => switch (code) {
    FailureCode.offline => l10n.errorOffline,
    FailureCode.network => l10n.errorNetwork,
    FailureCode.timeout => l10n.errorTimeout,
    FailureCode.badRequest => l10n.errorBadRequest,
    FailureCode.noEmailBound => l10n.errorNoEmailBound,
    FailureCode.forbidden => l10n.errorForbidden,
    FailureCode.unauthorized => l10n.errorUnauthorized,
    FailureCode.sessionRevoked => l10n.errorSessionRevoked,
    FailureCode.sessionExpired => l10n.errorSessionExpired,
    FailureCode.otpInvalid => l10n.errorOtpInvalid,
    FailureCode.otpExpired => l10n.errorOtpExpired,
    FailureCode.otpAttemptsExceeded => l10n.errorOtpAttemptsExceeded,
    FailureCode.sessionOccupied => l10n.errorSessionOccupied,
    FailureCode.geofenceReject => l10n.errorGeofenceReject,
    FailureCode.jobReassigned => l10n.errorJobReassigned,
    FailureCode.jobNotFound => l10n.errorJobNotFound,
    FailureCode.staffNotFound => l10n.errorStaffNotFound,
    FailureCode.illegalTransition => l10n.errorIllegalTransition,
    FailureCode.requiredPhotoMissing => l10n.errorPhotoRequired,
    FailureCode.idempotentConflict => l10n.errorIdempotentConflict,
    FailureCode.rateLimited => l10n.errorRateLimited,
    FailureCode.fileTooLarge => l10n.errorFileTooLarge,
    FailureCode.unsupportedMediaType => l10n.errorUnsupportedMediaType,
    FailureCode.notFound => l10n.errorNotFound,
    FailureCode.notImplemented => l10n.errorNotImplemented,
    FailureCode.server => l10n.errorServer,
    FailureCode.unknown => l10n.errorUnknown,
  };

  /// 推荐入口：未知错误带 [Failure.rawCode]（信封原始码）便于报障；
  /// 401103 验证码错误带剩余次数时拼进提示。
  String messageForFailure(Failure failure) {
    final attempts = failure.remainingAttempts;
    if (failure.code == FailureCode.otpInvalid && attempts != null) {
      return l10n.errorOtpInvalidAttempts(attempts);
    }
    return switch (failure.rawCode) {
      final int raw when failure.code == FailureCode.unknown =>
        l10n.errorUnknownWithCode('$raw'),
      _ => messageFor(failure.code),
    };
  }
}
