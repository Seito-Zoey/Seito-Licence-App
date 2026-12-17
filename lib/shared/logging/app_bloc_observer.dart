import 'package:bloc/bloc.dart';

import 'app_logger.dart';

/// 全局兜底：任何没有被 Bloc handler 捕获的异常都会流到这里。
///
/// 只做记录——不改状态、不弹提示。用户可见提示仍由各 Bloc 的 `onFailure`
/// 与页面的 `showFailureSnackBar` 负责，这里保证「漏网的异常不会静默」。
class AppBlocObserver extends BlocObserver {
  AppBlocObserver({AppLogger logger = const DevAppLogger()}) : _logger = logger;

  final AppLogger _logger;

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    _logger.error(
      'bloc.unhandled_error',
      {'bloc': bloc.runtimeType.toString()},
      error,
      stackTrace,
    );
    super.onError(bloc, error, stackTrace);
  }
}
