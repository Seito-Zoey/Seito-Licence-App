import 'package:equatable/equatable.dart';

/// P22-24 交付信息：服务端渲染的维修单 JPG + 带时效的 QR payload。
/// QR 失效后可调 regenerate 换新（服务端重新签发 opId 幂等）。
class DeliveryInfo extends Equatable {
  const DeliveryInfo({
    required this.jobId,
    required this.jpgUrl,
    required this.qrPayload,
    required this.qrExpiresAt,
    this.recipientPhone,
    this.recipientEmail,
  });

  final String jobId;

  /// 服务端 JPG 下载地址（P24：compact layout 由后端渲染）。
  final String jpgUrl;

  /// QR 编码内容（时效下载链接）。
  final String qrPayload;
  final DateTime qrExpiresAt;

  /// 工单登记的客户联系方式（WhatsApp/Email 预填）。
  final String? recipientPhone;
  final String? recipientEmail;

  bool get qrExpired => DateTime.now().isAfter(qrExpiresAt);

  @override
  List<Object?> get props => [jobId, jpgUrl, qrPayload, qrExpiresAt];
}
