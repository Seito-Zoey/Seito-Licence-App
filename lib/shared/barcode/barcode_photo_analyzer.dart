import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_zxing/core.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../logging/app_logger.dart';

/// 静态照片条码识别：zxing-cpp 引擎（原生，后台 isolate 跑，不阻塞 UI）。
/// tryInvert/tryHarder/tryRotate/tryDownscale 默认全开——白条码黑底铭牌、
/// 旋转/倾斜条码引擎内建处理，不需要自写反相/二值化预处理。
/// 识别链：整图 → OCR「SN: XXX」明文 → 内存切块（RGBA crop，零文件 I/O）
/// → 放大切块（远景小条码）。
/// P08 扫码页 / P13 新增硬件共用。
abstract final class BarcodePhotoAnalyzer {
  static const _log = DevAppLogger();

  /// 共享 reader：engine 首次用时启动，常量配置可复用
  static const _reader = BarcodeReader();

  /// 返回首个命中的条码/SN；全部尝试失败返回 null。
  static Future<String?> analyze(String path) async {
    // 1. 整图（引擎原生解码 JPEG/PNG，12MP ~0.2s，含反相尝试）
    try {
      final bytes = await File(path).readAsBytes();
      final hit = await _reader.read(bytes);
      if (hit != null) return _hit('whole', hit.text);
    } catch (e) {
      _log.warn('barcode.read_error', {'err': '$e'});
    }

    // 2. OCR 读「SN: XXX」明文行——铭牌条码下都印着 SN 文本，
    // 条码全灭时的另一条路（单次调用）
    final ocr = await _scanSnText(path);
    if (ocr != null) {
      _log.info('barcode.ocr_hit', {'sn': ocr});
      return ocr;
    }

    // 3+4. 单次解码同时喂「内存切块」和「放大切块」两轮：
    // 12MP 一帧 RGBA ~48MB，解码两次既慢又占双份原生内存
    final image = await _decodeImage(path);
    if (image == null) return null;
    try {
      // 3. 内存切块：整帧 RGBA，每块只传 crop 矩形——不写临时文件
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (data == null) return null;
      final bytes = data.buffer.asUint8List();
      for (var i = 0; i < _tiles.length; i++) {
        final hit = await _readCrop(bytes, image.width, image.height, _tiles[i]);
        if (hit != null) return _hit('tile:$i', hit);
      }

      // 4. 放大切块：远景小条码（~2px/模块）裁出来放大到 ~1400px 长边再读
      for (var i = 0; i < _tiles.length; i++) {
        final hit = await _readTileUpscaled(image, i);
        if (hit != null) return _hit('zoom:$i', hit);
      }
    } finally {
      image.dispose();
    }

    _log.warn('barcode.not_detected', {'tries': _tiles.length * 2 + 2});
    return null;
  }

  static String _hit(String where, String sn) {
    _log.info('barcode.tile_hit', {'tile': where, 'sn': sn});
    return sn;
  }

  /// (x, y, w, h) 分数块：粗网（60%，相邻叠 40%）+ 细网（40%）
  /// + 全宽/全高条带（横跨大半张图的长条码）
  static const _tiles = [
    (0.0, 0.0, 0.6, 0.6),
    (0.2, 0.0, 0.6, 0.6),
    (0.4, 0.0, 0.6, 0.6),
    (0.0, 0.2, 0.6, 0.6),
    (0.2, 0.2, 0.6, 0.6),
    (0.4, 0.2, 0.6, 0.6),
    (0.0, 0.4, 0.6, 0.6),
    (0.2, 0.4, 0.6, 0.6),
    (0.4, 0.4, 0.6, 0.6),
    (0.0, 0.0, 0.4, 0.4),
    (0.3, 0.0, 0.4, 0.4),
    (0.6, 0.0, 0.4, 0.4),
    (0.0, 0.3, 0.4, 0.4),
    (0.3, 0.3, 0.4, 0.4),
    (0.6, 0.3, 0.4, 0.4),
    (0.0, 0.6, 0.4, 0.4),
    (0.3, 0.6, 0.4, 0.4),
    (0.6, 0.6, 0.4, 0.4),
    (0.0, 0.0, 1.0, 0.6),
    (0.0, 0.4, 1.0, 0.6),
    (0.0, 0.0, 0.6, 1.0),
    (0.4, 0.0, 0.6, 1.0),
  ];

  /// 在整块 RGBA buffer 上按分数矩形 crop 读取（不复制像素）。
  static Future<String?> _readCrop(
    Uint8List bytes,
    int width,
    int height,
    (double, double, double, double) tile,
  ) async {
    final (fx, fy, fw, fh) = tile;
    try {
      final barcode = await _reader.readPixels(
        PixelBuffer(
          bytes,
          width: width,
          height: height,
          layout: PixelLayout.rgba,
          crop: Rect.fromLTWH(
            width * fx,
            height * fy,
            width * fw,
            height * fh,
          ),
        ),
      );
      return barcode?.text;
    } catch (e) {
      _log.warn('barcode.crop_error', {'err': '$e'});
      return null;
    }
  }

  /// 把分数块区域放大渲染到 ~1400px 长边，取 RGBA 喂引擎。
  static Future<String?> _readTileUpscaled(ui.Image image, int index) async {
    try {
      final (fx, fy, fw, fh) = _tiles[index];
      final w = (image.width * fw).round();
      final h = (image.height * fh).round();
      final scale = (1400.0 / (w > h ? w : h)).clamp(1.0, 3.0);
      final ow = (w * scale).round();
      final oh = (h * scale).round();
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawImageRect(
        image,
        Rect.fromLTWH(image.width * fx, image.height * fy, w * 1.0, h * 1.0),
        Rect.fromLTWH(0, 0, ow * 1.0, oh * 1.0),
        Paint(),
      );
      final tile = await recorder.endRecording().toImage(ow, oh);
      final data = await tile.toByteData(format: ui.ImageByteFormat.rawRgba);
      tile.dispose();
      if (data == null) return null;
      final barcode = await _reader.readPixels(
        PixelBuffer(
          data.buffer.asUint8List(),
          width: ow,
          height: oh,
          layout: PixelLayout.rgba,
        ),
      );
      return barcode?.text;
    } catch (e) {
      _log.warn('barcode.zoom_error', {'err': '$e'});
      return null;
    }
  }

  /// 照片 → ui.Image（调用方负责 dispose）。
  static Future<ui.Image?> _decodeImage(String path) async {
    try {
      final bytes = await File(path).readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      codec.dispose();
      return frame.image;
    } catch (_) {
      return null;
    }
  }

  /// OCR 读铭牌上的「SN: XXX」明文行（拉丁字符 bundled 模型，单次调用）。
  static Future<String?> _scanSnText(String path) async {
    final recognizer = TextRecognizer();
    try {
      final recognized = await recognizer.processImage(
        InputImage.fromFilePath(path),
      );
      return _extractSn(recognized);
    } catch (e) {
      _log.warn('barcode.ocr_error', {'err': '$e'});
      return null;
    } finally {
      unawaited(recognizer.close());
    }
  }

  /// 行内「SN 前缀 + 码值」：SN / S/N / Serial(No) 后跟 ≥5 位字母数字。
  static final _snInline = RegExp(
    r'\b(?:sn|s\s*/\s*n|serial(?:\s*no)?)\b\s*[:：#.\-]*\s*'
    r'([a-z0-9][a-z0-9\-]{4,28}[a-z0-9])',
    caseSensitive: false,
  );

  /// 行尾只剩标签（「SN:」独占一行）：码值在下一两行。
  static final _snLabelOnly = RegExp(
    r'\b(?:sn|s\s*/\s*n|serial(?:\s*no)?)\b\s*[:：#.\-]*\s*$',
    caseSensitive: false,
  );

  /// 下一行里的码值 token：≥6 位字母数字（允许中间连字符）。
  static final _snToken = RegExp(
    r'([a-z0-9][a-z0-9\-]{4,28}[a-z0-9])',
    caseSensitive: false,
  );

  static String? _normalizeSn(String raw) {
    final sn = raw.replaceAll(RegExp('[^A-Za-z0-9]'), '').toUpperCase();
    return sn.length >= 6 && sn.length <= 30 ? sn : null;
  }

  static String? _extractSn(RecognizedText recognized) {
    // 按 (top, left) 排序：左右栏布局里标签与码值同高时自然相邻
    final lines = [for (final b in recognized.blocks) ...b.lines]
      ..sort((a, b) {
        final dy = a.boundingBox.top.compareTo(b.boundingBox.top);
        return dy != 0 ? dy : a.boundingBox.left.compareTo(b.boundingBox.left);
      });
    for (var i = 0; i < lines.length; i++) {
      final inline = _snInline.firstMatch(lines[i].text);
      if (inline != null) {
        final sn = _normalizeSn(inline.group(1)!);
        if (sn != null) return sn;
      }
      if (_snLabelOnly.hasMatch(lines[i].text)) {
        for (var j = i + 1; j < lines.length && j <= i + 2; j++) {
          final token = _snToken.firstMatch(lines[j].text);
          if (token == null) continue;
          final sn = _normalizeSn(token.group(1)!);
          if (sn != null) return sn;
        }
      }
    }
    return null;
  }
}
