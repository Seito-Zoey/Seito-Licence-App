import 'package:amap_flutter_location/amap_flutter_location.dart';
import 'package:flutter/material.dart';

import '../../features/arrival/data/amap_privacy.dart';
import '../l10n/l10n_x.dart';
import '../logging/app_logger.dart';

/// 高德隐私授权层（MaterialApp builder 挂载）：配了 `AMAP_ANDROID_KEY`
/// 且未授权过 → 在 Navigator 之上叠一层授权弹层。同意 → `AmapPrivacy.agree()`
/// + SDK 合规声明；取消 → 本次不用高德通道（竞速源退化为单 Geolocator），
/// 下次启动再问。未配置 key 时零开销。
///
/// 不用 showDialog：启动期 go_router redirect 重建页面栈会把命令式
/// 推入的 DialogRoute 一并清掉（弹窗一闪即失），叠层方案免疫该问题。
class AmapConsentGate extends StatefulWidget {
  const AmapConsentGate({super.key, required this.child});

  final Widget child;

  @override
  State<AmapConsentGate> createState() => _AmapConsentGateState();
}

class _AmapConsentGateState extends State<AmapConsentGate> {
  static const _configured =
      String.fromEnvironment('AMAP_ANDROID_KEY') != '';
  static const _logger = DevAppLogger();
  bool _show = _configured && !AmapPrivacy.agreed;

  @override
  void initState() {
    super.initState();
    if (_show) {
      _logger.info('amap.consent_show', {});
    }
  }

  Future<void> _answer({required bool agreed}) async {
    _logger.info('amap.consent_result', {'agreed': agreed});
    if (agreed) {
      await AmapPrivacy.agree();
      // 授权后立即下发合规声明（AmapPositionSource 首次定位前还会再下发一遍）
      AMapFlutterLocation.updatePrivacyShow(true, true);
      AMapFlutterLocation.updatePrivacyAgree(true);
    }
    if (mounted) {
      setState(() => _show = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_show) return widget.child;
    final l10n = context.l10n;
    return Stack(
      children: [
        widget.child,
        const ModalBarrier(dismissible: false, color: Colors.black54),
        Center(
          child: AlertDialog(
            title: Text(l10n.amapPrivacyTitle),
            content: Text(l10n.amapPrivacyBody),
            actions: [
              TextButton(
                onPressed: () => _answer(agreed: false),
                child: Text(l10n.btnCancel),
              ),
              FilledButton(
                onPressed: () => _answer(agreed: true),
                child: Text(l10n.btnConfirm),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
