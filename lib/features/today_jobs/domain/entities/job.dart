import 'package:equatable/equatable.dart';

import 'job_category.dart';
import 'job_status.dart';

/// 门店区域（服务端 region 字段）：HK/MO 用 Google Maps(WGS-84)，
/// 内地用高德(GCJ-02)。见 docs/01-architecture.md §双地图通道。
enum ShopRegion { hk, mo, mainland }

/// 今日 Call 工单（PRD P04 卡片 + P05 详情字段的超集）。
/// 详情字段（地址/聯絡人/保養類別…）为可空：列表接口未必下发，详情页再补。
class Job extends Equatable {
  const Job({
    required this.jobId,
    required this.jobNo,
    required this.shopName,
    required this.problem,
    required this.createdAt,
    required this.expectedArriveAt,
    required this.assigneeName,
    required this.category,
    this.createStaff,
    required this.distanceMeters,
    required this.myStatus,
    this.shopCode,
    this.clientCode,
    this.clientName,
    this.shopAddress,
    this.contactName,
    this.contactTel,
    this.warrantyType,
    this.repairNote,
    this.serviceTime,
    this.shopLat,
    this.shopLng,
    this.shopCoordsVerified = false,
    this.region,
  });

  final String jobId;
  final String jobNo;
  final String shopName;
  final String problem;
  final DateTime createdAt;

  /// 预订到场时间；非预订工单为 null（卡片保留 `Expected arrive:` 标签、内容留空）。
  final DateTime? expectedArriveAt;
  final String assigneeName;
  final JobCategory category;

  /// 建单负责人姓名（服务端 `create_staff`）：接口暂未下发，预留展示位。
  final String? createStaff;

  /// 客户端本地算出的距离（米）；无定位时为 null。
  final int? distanceMeters;
  final JobStatus myStatus;

  /// 门店编号（P07/P08/P11 用）
  final String? shopCode;

  /// 服务主体（客户）编号
  final String? clientCode;

  /// 服务主体（客户）名称
  final String? clientName;
  final String? shopAddress;
  final String? contactName;
  final String? contactTel;
  final String? warrantyType;
  final String? repairNote;
  final String? serviceTime;

  /// 店舖坐标（WGS-84，服务端下发）：P06 围栏与地图渲染用。
  /// 若为 null，P06 无法计算距离（按「无法定位」处理）。
  final double? shopLat;
  final double? shopLng;

  /// shop 坐标已过 `/shops/{code}/location` 校验（带 coordSystem 声明、
  /// 已归一 WGS-84）。载荷坐标坐标系不可信（mainland 店服务端存 GCJ-02），
  /// 列表距离只在 verified 后才显示实时值，避免错值闪动。
  final bool shopCoordsVerified;

  /// 门店区域：决定地图通道（hk/mo→Google WGS-84；mainland→高德 GCJ-02）。
  final ShopRegion? region;

  Job copyWith({
    JobStatus? myStatus,
    int? distanceMeters,
    double? shopLat,
    double? shopLng,
    bool? shopCoordsVerified,
  }) {
    return Job(
      jobId: jobId,
      jobNo: jobNo,
      shopName: shopName,
      problem: problem,
      createdAt: createdAt,
      expectedArriveAt: expectedArriveAt,
      assigneeName: assigneeName,
      category: category,
      createStaff: createStaff,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      myStatus: myStatus ?? this.myStatus,
      shopCode: shopCode,
      clientCode: clientCode,
      clientName: clientName,
      shopAddress: shopAddress,
      contactName: contactName,
      contactTel: contactTel,
      warrantyType: warrantyType,
      repairNote: repairNote,
      serviceTime: serviceTime,
      shopLat: shopLat ?? this.shopLat,
      shopLng: shopLng ?? this.shopLng,
      shopCoordsVerified: shopCoordsVerified ?? this.shopCoordsVerified,
      region: region,
    );
  }

  @override
  List<Object?> get props => [
    jobId,
    jobNo,
    shopName,
    problem,
    createdAt,
    expectedArriveAt,
    assigneeName,
    category,
    distanceMeters,
    myStatus,
  ];
}
