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
    this.shopAddress1,
    this.shopAddress2,
    this.shopAddress3,
    this.contactName,
    this.contactTel,
    this.warrantyType,
    this.repairNote,
    this.serviceTime,
    this.shopLat,
    this.shopLng,
    this.shopCoordsVerified = false,
    this.region,
    this.bookingStartInMin,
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
  /// 门店地址三段（li_client.address1/2/3）：不是同一地址的分行，
  /// 是语言变体——世通约定 address1=简体 address2=繁体 address3=英文
  /// （与 POS add_1/2/3 同口径）。按界面语言经 [shopAddressFor] 选用，
  /// 空段兜底其余有值段。
  final String? shopAddress1;
  final String? shopAddress2;
  final String? shopAddress3;

  /// 按界面语言取门店地址：en → address3；zh 简体区/书写（CN/SG/Hans）
  /// → address1；其余 zh → address2；其他语言 → 不设首选直接兜底。
  /// 首选段为空时兜底顺序 address2 → address1 → address3（主用户是繁体区）。
  String? shopAddressFor(
    String languageCode, {
    String? countryCode,
    String? scriptCode,
  }) {
    final preferred = switch (languageCode) {
      'en' => shopAddress3,
      'zh'
          when countryCode == 'CN' ||
              countryCode == 'SG' ||
              scriptCode == 'Hans' =>
        shopAddress1,
      'zh' => shopAddress2,
      _ => null,
    };
    for (final a in [preferred, shopAddress2, shopAddress1, shopAddress3]) {
      if (a != null && a.isNotEmpty) return a;
    }
    return null;
  }
  final String? contactName;
  final String? contactTel;
  final String? warrantyType;
  final String? repairNote;
  final String? serviceTime;

  /// 店舖坐标（WGS-84，服务端下发）：P06 围栏与地图渲染用。
  /// 若为 null，P06 无法计算距离（按「无法定位」处理）。
  final double? shopLat;
  final double? shopLng;

  /// shop 坐标已确认坐标系并归一 WGS-84：载荷带 coordSystem 声明时
  /// parse 即 verified；未声明的老载荷等 `/shops/{code}/location` 校验。
  /// 列表距离只在 verified 后才显示实时值，避免错值闪动。
  final bool shopCoordsVerified;

  /// 门店区域：决定地图通道（hk/mo→Google WGS-84；mainland→高德 GCJ-02）。
  final ShopRegion? region;

  /// 距预订到场剩余分钟数：服务端只在预订前 1–60 分钟下发，其余为 null
  /// （guide §6.1）。卡片用做「即将到预订」提醒，超时自动消失。
  final int? bookingStartInMin;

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
      shopAddress1: shopAddress1,
      shopAddress2: shopAddress2,
      shopAddress3: shopAddress3,
      contactName: contactName,
      contactTel: contactTel,
      warrantyType: warrantyType,
      repairNote: repairNote,
      serviceTime: serviceTime,
      shopLat: shopLat ?? this.shopLat,
      shopLng: shopLng ?? this.shopLng,
      shopCoordsVerified: shopCoordsVerified ?? this.shopCoordsVerified,
      region: region,
      bookingStartInMin: bookingStartInMin,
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
    bookingStartInMin,
  ];
}
