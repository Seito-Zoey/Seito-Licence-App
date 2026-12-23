import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

/// 运行时渲染的地图 marker 图标（Google/高德两通道共用同一字节串）。
/// 底图直接复用高德插件 res/ 内置水滴 Pin，只在头部圆区画业务图标。
/// 高德 `fromBytes` 按屏幕密度解码位图 → 生成像素 = 逻辑尺寸 × dpr 即显示为逻辑尺寸；
/// Google 端把同一字节串配 `imagePixelRatio` 传入。
class MapMarkerIcons {
  MapMarkerIcons._();

  static final Map<String, Future<Uint8List>> _cache = {};

  /// 门店 Pin：插件内置红色水滴 + 白色店铺图标；锚点底边中心 (0.5, 1.0)。
  static Future<Uint8List> shop(double devicePixelRatio) => _cache.putIfAbsent(
        'shop@$devicePixelRatio',
        () => _renderPin(
          'packages/amap_flutter_map/res/RED.png',
          Icons.storefront,
          const Color(0xFFD93025),
          devicePixelRatio,
        ),
      );

  /// 工程师位置：插件内置蓝色水滴 + 步行图标；锚点底边中心 (0.5, 1.0)。
  static Future<Uint8List> engineer(double devicePixelRatio) =>
      _cache.putIfAbsent(
        'me@$devicePixelRatio',
        () => _renderPin(
          'packages/amap_flutter_map/res/AZURE.png',
          Icons.directions_walk,
          const Color(0xFF1A73E8),
          devicePixelRatio,
        ),
      );

  /// 内置 Pin 源图 54×74，按等比缩到逻辑尺寸
  static const Size _pinSize = Size(36, 49.33);

  static Future<Uint8List> _renderPin(
    String asset,
    IconData icon,
    Color fallbackColor,
    double dpr,
  ) async {
    ui.Image? pin;
    try {
      final bytes = await rootBundle.load(asset);
      final codec = await ui.instantiateImageCodec(
        bytes.buffer.asUint8List(),
      );
      pin = (await codec.getNextFrame()).image;
    } catch (_) {
      pin = null; // 资源缺失时退回到矢量画法
    }
    try {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)..scale(dpr);
      if (pin != null) {
        canvas.drawImageRect(
          pin,
          Rect.fromLTWH(0, 0, pin.width.toDouble(), pin.height.toDouble()),
          Offset.zero & _pinSize,
          Paint(),
        );
        // 头部圆心 ≈ (50%w, 36%h)，白图标塞头圆内
        _paintGlyph(
          canvas,
          Offset(_pinSize.width / 2, _pinSize.height * 0.36),
          icon,
          _pinSize.width * 0.4,
          Colors.white,
        );
      } else {
        _paintPin(canvas, _pinSize, fallbackColor, icon);
      }
      final image = await recorder
          .endRecording()
          .toImage(
            (_pinSize.width * dpr).round(),
            (_pinSize.height * dpr).round(),
          );
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      return data!.buffer.asUint8List();
    } finally {
      pin?.dispose();
    }
  }

  static void _paintPin(Canvas canvas, Size size, Color color, IconData icon) {
    final headR = size.width * 0.375;
    final center = Offset(size.width / 2, headR + 2);
    final fill = Paint()..color = color;
    final tip = Offset(size.width / 2, size.height - 1);
    final baseY = center.dy + headR * 0.7;
    final halfW = headR * 0.7;
    canvas.drawPath(
      Path()
        ..moveTo(center.dx - halfW, baseY)
        ..lineTo(tip.dx, tip.dy)
        ..lineTo(center.dx + halfW, baseY)
        ..close(),
      fill,
    );
    canvas.drawCircle(center, headR, fill);
    _paintGlyph(canvas, center, icon, headR * 1.15, Colors.white);
  }

  static void _paintGlyph(
    Canvas canvas,
    Offset center,
    IconData icon,
    double size,
    Color color,
  ) {
    final tp = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontSize: size,
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          color: color,
        ),
      ),
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }
}
