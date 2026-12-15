import '../entities/draft_hardware.dart';

/// 非法硬件流转（如照片不齐就点「維修完成」）。
class IllegalHardwareTransition implements Exception {
  const IllegalHardwareTransition(this.reason);
  final String reason;
}

/// per-hardware 状态机（docs/02 §2）：unfinished → finished。
/// Guard：機器 + 維修後 两类照片各 ≥1 张。
abstract final class HardwareStateMachine {
  static bool canFinish(DraftHardware hw) => !hw.finished && hw.canFinish;

  /// 校验并返回 finished=true 的新对象；不合法抛异常。
  static DraftHardware finish(DraftHardware hw) {
    if (hw.finished) {
      throw const IllegalHardwareTransition('already_finished');
    }
    if (!hw.canFinish) {
      throw const IllegalHardwareTransition('missing_required_photos');
    }
    return hw.copyWith(finished: true);
  }
}
