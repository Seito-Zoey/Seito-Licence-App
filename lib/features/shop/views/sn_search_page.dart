import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:image_picker/image_picker.dart';

import '../../../shared/barcode/barcode_photo_analyzer.dart';
import '../../../shared/l10n/failure_l10n.dart';
import '../../../shared/logging/app_logger.dart';
import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_palette.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../bloc/sn_search_bloc.dart';
import '../domain/entities/hardware.dart';
import '../domain/repositories/shop_repository.dart';
import '../widgets/hardware_context_line.dart';
import '../widgets/repair_record_list.dart';
import '../../../shared/widgets/settings_menu_button.dart';
import '../../../shared/widgets/app_back_button.dart';

/// P08：相机扫码或手动输 SN → 最近 5 条维修记录。
/// `hardware`：P07 硬件卡片点入时传该设备——变记录页形态
/// （无扫码 UI/输入框，页首展示名称+型号+SN，进页自动查询）。
class SnSearchPage extends StatelessWidget {
  const SnSearchPage({super.key, this.jobId, this.hardware});

  final String? jobId;
  final ShopHardware? hardware;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          SnSearchBloc(shopRepository: context.read<ShopRepository>()),
      child: _SnSearchView(jobId: jobId, hardware: hardware),
    );
  }
}

class _SnSearchView extends StatefulWidget {
  const _SnSearchView({this.jobId, this.hardware});

  final String? jobId;
  final ShopHardware? hardware;

  @override
  State<_SnSearchView> createState() => _SnSearchViewState();
}

class _SnSearchViewState extends State<_SnSearchView> {
  static const _log = DevAppLogger();
  final _controller = TextEditingController();
  // 输入框边框自绘：聚焦态高亮主题色（同 UnderlineTextField 的模式）
  final _fieldFocus = FocusNode();
  // 扫码区最小高度；_reservedH ≈ 输入区(~90) + 结果区最小可用(~80)
  static const _scannerMinH = 100.0;
  static const _reservedH = 120.0;
  // ZXing-C++ 相机扫码：可控停启（扫到即停释放相机）+ 手电筒。
  // camera 预设关 tryInvert——设备铭牌多为白条码黑底，这里显式打开；
  // 代价是无码帧多一次反相检测（毫秒级），换来 live 直扫反相铭牌
  final _scanner = ScannerController(
    detection: DetectionMode.distinct,
    // 宽扁框贴合一维条码形态（SN 多为 Code128）：0.9 宽 × 2:1。
    // 注意：只有整条码完整落进框内才解码
    scanWindow: const ScanWindow.centered(width: 0.9, aspectRatio: 2),
    // 1080p：铭牌密排条码（~2px/模块）在 720p 下糊成一片；
    // 解码仍在后台线程，帧处理多花几毫秒不影响预览
    resolution: CameraResolution.fullHd,
    options: const ReaderOptions.camera().copyWith(tryInvert: true),
  );
  bool _scanned = false;
  // 相机按需启动：默认占位图，点「掃描條碼」才开（省电+不弹权限吓用户）
  bool _cameraOn = false;
  bool _photoScanning = false; // 拍照识别中（切块重试可能耗时数秒）
  bool _photoFailed = false; // 拍照识别未命中 → 扫码区中央错误卡

  @override
  void initState() {
    super.initState();
    // 诊断：相机状态迁移落日志（idle→starting→running/error）
    _scanner.addListener(() {
      final s = _scanner.value;
      _log.info('shop.sn_scanner_state', {
        'status': '${s.status}',
        if (s.error != null) 'err': '${s.error}',
      });
    });
    final sn = widget.hardware?.sn;
    if (sn != null) {
      _controller.text = sn;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.read<SnSearchBloc>().add(SnSearchSubmitted(sn));
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _fieldFocus.dispose();
    _scanner.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        // 硬件卡进入 = 记录页语义；SN 入口进入 = 扫码查询语义
        title: Text(
          widget.hardware == null
              ? context.l10n.shopSnTitle
              : context.l10n.shopRecordsTitle,
        ),
        actions: const [SettingsMenuButton()],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, c) {
            // 扫码区 = max(可用高 / 4, 最小高度)；可用空间不足
            // （键盘弹起/横屏矮屏）时保底自动让位退回比例高度，防溢出
            final scannerH = math.max(
              c.maxHeight / 4,
              math.min(_scannerMinH, c.maxHeight - _reservedH),
            );
            return Column(
              children: [
                // 扫码区：弹性吃上半屏，圆角裁切 + 居中方形取景框引导对准。
                // 识别到 SN → 停相机 + 覆盖输入框旧值并直接查询；
                // 输入框与结果列表成对：只在新 SN 命中时一起换，动作开始不清。
                // P07 硬件卡进（hardware 非空）= 只看该设备记录，扫码 UI 不展示
                if (widget.hardware == null)
                  SizedBox(
                    height: scannerH,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Insets.lg,
                        vertical: Insets.sm,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(Radii.md),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (_cameraOn)
                              Stack(
                                fit: StackFit.expand,
                                children: [
                                  BarcodeScanner(
                                    controller: _scanner,
                                    // 扫描线动画（默认关）：sweep 扫过 + 呼吸角框，
                                    // 用户能直观看到「正在扫描」；色取主题 accent
                                    theme: const ScannerTheme(
                                      scanLine: ScanLine(),
                                    ),
                                    // 相机失败显式 errorBuilder 提示改手动输入 SN；
                                    // 真实异常落日志（权限拒绝/占用/引擎失败）
                                    errorBuilder: (context, error) {
                                      _log.warn('shop.sn_camera_error', {
                                        'err': '$error',
                                      });
                                      return Center(
                                        child: Padding(
                                          padding: const EdgeInsets.all(
                                            Insets.lg,
                                          ),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.videocam_off_outlined,
                                                color: AppPalette.white,
                                                size: 32,
                                              ),
                                              const SizedBox(height: Insets.sm),
                                              Text(
                                                context
                                                    .l10n
                                                    .shopSnCameraUnavailable,
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                  color: AppPalette.white,
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                    onDetect: (capture) {
                                      if (_scanned) return;
                                      final code =
                                          capture.barcodes.firstOrNull?.text;
                                      if (code == null || code.isEmpty) return;
                                      _scanned = true;
                                      // 相机回调会落在布局阶段：同步 setState 触发
                                      // !_debugDoingThisLayout → 整帧布局中断 → 返回键命中失效，
                                      // 回填推迟到帧末；防抖标志是普通字段，可同步置位。
                                      // 识别成功即停相机释放 SurfaceView（常驻平台视图
                                      // 有吞触摸风险），输入框「重掃」可恢复
                                      unawaited(_scanner.stop());
                                      WidgetsBinding.instance
                                          .addPostFrameCallback((_) {
                                            if (mounted) {
                                              setState(() {
                                                _controller.text = code;
                                                _cameraOn = false;
                                              });
                                              // 与拍照路径一致：命中即查询
                                              _submit(code);
                                            }
                                          });
                                    },
                                  ),
                                  // 手电筒：暗处条码识别必需（POS 店铺环境）
                                  Positioned(
                                    top: Insets.xs,
                                    right: Insets.xs,
                                    child: ValueListenableBuilder<ScannerState>(
                                      valueListenable: _scanner,
                                      builder: (context, s, _) => IconButton(
                                        onPressed:
                                            s.torch == TorchState.unavailable
                                            ? null
                                            : _scanner.toggleTorch,
                                        icon: Icon(
                                          s.torch == TorchState.on
                                              ? Icons.flash_on
                                              : Icons.flash_off,
                                          color: AppPalette.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            else
                              // 相机未开占位：引导点「掃描條碼」
                              ColoredBox(
                                color: AppPalette.black,
                                child: Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.qr_code_scanner,
                                        color: AppPalette.white.withValues(
                                          alpha: 0.7,
                                        ),
                                        size: 36,
                                      ),
                                      const SizedBox(height: Insets.sm),
                                      Text(
                                        context.l10n.shopSnTapToScan,
                                        style: TextStyle(
                                          color: AppPalette.white.withValues(
                                            alpha: 0.7,
                                          ),
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            // 拍照识别中遮罩：切块重试数秒内防误触
                            if (_photoScanning)
                              ColoredBox(
                                color: AppPalette.black.withValues(alpha: 0.55),
                                child: Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child:
                                            CircularProgressIndicator.adaptive(
                                              strokeWidth: 2,
                                            ),
                                      ),
                                      const SizedBox(height: Insets.sm),
                                      Text(
                                        context.l10n.shopSnPhotoRecognizing,
                                        style: const TextStyle(
                                          color: AppPalette.white,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            // 识别失败卡：错误放扫码区中央（底部 SnackBar 不易察觉），
                            // 点 ✕ 关闭或「重試」直接再拍
                            if (_photoFailed)
                              ColoredBox(
                                color: AppPalette.black.withValues(alpha: 0.55),
                                child: Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(Insets.lg),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.error_outline,
                                          color: AppPalette.white,
                                          size: 24,
                                        ),
                                        const SizedBox(height: Insets.xs),
                                        Text(
                                          context.l10n.shopSnPhotoNotDetected,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            color: AppPalette.white,
                                            fontSize: 13,
                                          ),
                                        ),
                                        const SizedBox(height: Insets.sm),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            OutlinedButton(
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor:
                                                    AppPalette.white,
                                                side: const BorderSide(
                                                  color: AppPalette.white,
                                                ),
                                                minimumSize: const Size(0, 32),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: Insets.md,
                                                    ),
                                                tapTargetSize:
                                                    MaterialTapTargetSize
                                                        .shrinkWrap,
                                              ),
                                              onPressed: () => setState(
                                                () => _photoFailed = false,
                                              ),
                                              child: Text(
                                                context.l10n.btnCancel,
                                              ),
                                            ),
                                            const SizedBox(width: Insets.sm),
                                            FilledButton(
                                              // 主题 FilledButton 是宽∞——Row 里
                                              // 必须给有限宽否则挤掉旁边按钮
                                              style: FilledButton.styleFrom(
                                                minimumSize: const Size(0, 32),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: Insets.md,
                                                    ),
                                                tapTargetSize:
                                                    MaterialTapTargetSize
                                                        .shrinkWrap,
                                              ),
                                              onPressed: _scanPhoto,
                                              child: Text(
                                                context.l10n.btnRetry,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                // 双入口（平级）：live 扫码 + 拍照识别（OCR 兜底非标码/白条码）。
                // 同扫码区：仅 SN 搜索入口进才显示
                if (widget.hardware == null)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Insets.lg,
                      vertical: Insets.xs,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, ControlSize.buttonMd),
                            ),
                            // 拍照识别中同样置灰：两条路径不同时进行
                            onPressed: _photoScanning ? null : _toggleCamera,
                            icon: Icon(
                              _cameraOn ? Icons.stop : Icons.qr_code_scanner,
                              size: 18,
                            ),
                            label: Text(
                              _cameraOn
                                  ? context.l10n.shopSnRescan
                                  : context.l10n.shopSnScanBarcode,
                            ),
                          ),
                        ),
                        const SizedBox(width: Insets.sm),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, ControlSize.buttonMd),
                            ),
                            // 识别中：中央遮罩已经说「識別中…」，按钮只需置灰
                            onPressed: _photoScanning ? null : _scanPhoto,
                            icon: const Icon(
                              Icons.photo_camera_outlined,
                              size: 18,
                            ),
                            label: Text(context.l10n.shopSnPhotoScan),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (widget.hardware == null)
                  Padding(
                    padding: const EdgeInsets.all(Insets.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.l10n.shopSnHint,
                          style: TextStyle(
                            color: colors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: Insets.sm),
                        Row(
                          // 全局约定：输入框与图标/按钮一律垂直居中
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: AnimatedBuilder(
                                animation: _fieldFocus,
                                builder: (context, _) => Container(
                                  // 与右侧 FilledButton（buttonMd）同高
                                  height: ControlSize.buttonMd,
                                  decoration: BoxDecoration(
                                    color: colors.surface,
                                    border: Border.all(
                                      color: _fieldFocus.hasFocus
                                          ? colors.primary
                                          : colors.border,
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      Radii.sm,
                                    ),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: Insets.sm,
                                  ),
                                  child: Row(
                                    // 图标放 Row 里由布局居中——不用 suffixIcon：
                                    // InputDecorator 对 suffixIcon 的对齐随
                                    // isDense/padding 变，稳定居中只能自绘
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      Expanded(
                                        child: TextField(
                                          controller: _controller,
                                          focusNode: _fieldFocus,
                                          decoration: InputDecoration(
                                            hintText:
                                                context.l10n.shopSnInputHint,
                                            isCollapsed: true,
                                            border: InputBorder.none,
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                                  vertical: Insets.xs,
                                                ),
                                          ),
                                          onSubmitted: _submit,
                                        ),
                                      ),
                                      // 扫码/拍照入口已移到上方双按钮行
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: Insets.sm),
                            FilledButton(
                              // 主题 FilledButton 是 Size.fromHeight（宽∞），Row 无界宽
                              // 里必须给有限 minimumSize（同 outlinedButtonTheme 的口径）
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(
                                  0,
                                  ControlSize.buttonMd,
                                ),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: () => _submit(_controller.text),
                              child: Text(context.l10n.btnConfirm),
                            ),
                          ],
                        ),
                      ],
                    ),
                  )
                else
                  // 硬件卡进入：硬件是上下文不是输入——只读展示。
                  // 条数跟随服务端 /hardware/{sn} 响应（当前 5 条）；
                  // API 支持 limit 参数后在此透传
                  Padding(
                    // 左右与下方记录列表（Insets.lg）对齐
                    padding: const EdgeInsets.symmetric(
                      horizontal: Insets.lg,
                      vertical: Insets.md,
                    ),
                    child: HardwareContextLine(hardware: widget.hardware!),
                  ),
                Expanded(
                  child: BlocBuilder<SnSearchBloc, SnSearchState>(
                    builder: (context, state) => switch (state) {
                      SnSearchIdle() => const SizedBox.shrink(),
                      SnSearchInProgress() => const Center(
                        child: CircularProgressIndicator.adaptive(),
                      ),
                      SnSearchNotFound() => Center(
                        child: Text(
                          context.l10n.shopSnNotFound,
                          style: TextStyle(
                            color: colors.textSecondary,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      SnSearchFailure(:final failure) => Center(
                        child: Text(
                          context.messageForFailure(failure),
                          style: TextStyle(
                            color: colors.textRegular,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      SnSearchSuccess(:final records) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: Insets.lg,
                            ),
                            child: Text(
                              context.l10n.shopSnResults,
                              style: TextStyle(
                                color: colors.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Expanded(
                            child: RepairRecordList(
                              records: records,
                              jobId: widget.jobId,
                              emptyText: context.l10n.shopSnNotFound,
                            ),
                          ),
                        ],
                      ),
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _submit(String sn) =>
      context.read<SnSearchBloc>().add(SnSearchSubmitted(sn));

  /// 「掃描條碼」按钮：相机关→开相机扫描；相机开→重启扫描（重掃）。
  /// 输入框与记录均不清——命中才覆盖，避免误点丢掉手输 SN
  void _toggleCamera() {
    if (!_cameraOn) {
      setState(() {
        _scanned = false;
        _cameraOn = true;
        _photoFailed = false;
      });
      unawaited(_scanner.start());
    } else {
      _rescan();
    }
  }

  void _rescan() {
    setState(() {
      _scanned = false;
      _photoFailed = false;
    });
    unawaited(_scanner.start());
  }

  /// 拍照识别：设备铭牌白条码/非标码 live 解不出时，走静态照片
  /// 管线（整图→OCR 读 SN 明文→切块）。命中即填框并直接查询。
  Future<void> _scanPhoto() async {
    final file = await ImagePicker().pickImage(source: ImageSource.camera);
    if (file == null || !mounted) return;
    setState(() {
      _photoScanning = true;
      _photoFailed = false;
    });
    String? sn;
    try {
      sn = await BarcodePhotoAnalyzer.analyze(file.path);
    } catch (e) {
      _log.warn('shop.sn_photo_error', {'err': '$e'});
    }
    if (!mounted) return;
    setState(() {
      _photoScanning = false;
      _photoFailed = sn == null || sn.isEmpty;
    });
    if (sn == null || sn.isEmpty) return;
    _scanned = true;
    unawaited(_scanner.stop());
    setState(() {
      _controller.text = sn!;
      _cameraOn = false;
    });
    _submit(sn);
  }
}
