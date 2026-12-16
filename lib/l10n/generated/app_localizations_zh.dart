// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appName => 'Seito Licence';

  @override
  String get appSubtitle => '維修服務管理平台';

  @override
  String get langTitle => '語言 / Language';

  @override
  String get langEn => 'English';

  @override
  String get langZhTw => '繁體中文';

  @override
  String get langZhCn => '简体中文';

  @override
  String get themeToggle => '切換深色 / 淺色模式';

  @override
  String get themeTitle => '主題 / Theme';

  @override
  String get todayJobsDateFmt => 'yyyy年MM月dd日(EEE)';

  @override
  String get btnConfirm => '確定';

  @override
  String get btnCancel => '取消';

  @override
  String get btnRetry => '重試';

  @override
  String get btnSync => '同步';

  @override
  String get btnLogout => '登出';

  @override
  String get btnBack => '返回';

  @override
  String get errorUnknown => '未知錯誤';

  @override
  String get errorNetwork => '網絡不可用，請檢查連線後重試。';

  @override
  String get errorUnauthorized => '工作階段已失效，請重新登入。';

  @override
  String get errorServer => '伺服器錯誤，請稍後再試。';

  @override
  String get errorPhotoRequired => '請先拍攝「機器」與「維修後」相片（各至少一張）';

  @override
  String get errorBadRequest => '請求無效，請重試。';

  @override
  String get errorSessionRevoked => '帳號已在其他裝置登入，請重新登入。';

  @override
  String get errorSessionExpired => '工作階段已過期，請重新登入。';

  @override
  String get errorGeofenceReject => '您不在店舖 100 米範圍內。';

  @override
  String get errorJobReassigned => '此單已轉派其他師傅。';

  @override
  String get errorJobNotFound => '找不到此工單。';

  @override
  String get errorIllegalTransition => '目前狀態不允許此操作。';

  @override
  String get errorIdempotentConflict => '資料衝突，請刷新後重試。';

  @override
  String get errorNotFound => '找不到資料。';

  @override
  String errorUnknownWithCode(String code) {
    return '發生錯誤，請稍後再試。（$code）';
  }

  @override
  String get loginSubmit => '使用 Microsoft 帳戶 登入';

  @override
  String get loginHint => '請使用公司 Microsoft 帳戶';

  @override
  String get loginFooter => 'Seito Licence — 維修服務管理平台';

  @override
  String get sessionTitle => '登入已失效';

  @override
  String get sessionKicked => '同一帳戶只限一部裝置 — 新裝置已登入，此裝置的工作階段已失效。';

  @override
  String get sessionExpired0200 => '所有登入工作階段於每日 02:00 失效，請重新登入。';

  @override
  String get sessionNote => '已成功儲存的維修資料會保留，重新登入後同步最新狀態。';

  @override
  String get sessionRelogin => '重新登入';

  @override
  String get tabHome => '主頁';

  @override
  String get tabOrders => '工單';

  @override
  String listTitle(String date) {
    return '$date工作清單';
  }

  @override
  String listUpdatedAt(String time) {
    return '更新時間 $time';
  }

  @override
  String get listSyncConfirm => '更新工作清單？';

  @override
  String listPendingCount(int count) {
    return '待處理 $count';
  }

  @override
  String listCompletedCount(int count) {
    return '已完成 $count';
  }

  @override
  String get listEmpty => '今日暫無工單';

  @override
  String listPendingSync(int count) {
    return '待上傳 $count 項';
  }

  @override
  String get jobExpectedArrive => '預計到達：';

  @override
  String jobCreatedAt(String time) {
    return '建立時間 $time';
  }

  @override
  String jobDistanceM(int m) {
    return '距離 ${m}m';
  }

  @override
  String jobDistanceKm(String km) {
    return '距離 ${km}km';
  }

  @override
  String get jobEnRoute => '前往途中';

  @override
  String get jobCompleted => '已完成';

  @override
  String get jobCatUrgent => '緊急';

  @override
  String get jobCatBookedToday => '有預訂時間';

  @override
  String get jobCatNoMa => '沒有保養客戶';

  @override
  String get jobCatBookedFuture => '有預訂時間但不是今天';

  @override
  String get jobCatNormal => '普通維修項目';

  @override
  String get detailReadOnly => '唯讀';

  @override
  String get detailGoNow => '我現在過去';

  @override
  String get detailGoConfirmTitle => '確認前往';

  @override
  String get detailGoConfirmMessage => '確認現在前往此工單？';

  @override
  String get detailGoConfirm => '確認前往';

  @override
  String get detailCancelDepart => '取消前往';

  @override
  String get detailConflictTitle => '預訂時間提醒';

  @override
  String get detailConflictMessage => '您還有 1 小時內開始的預訂單：';

  @override
  String get arrivalTitle => '到場確認';

  @override
  String get arrivalConfirm => '確認到達';

  @override
  String get arrivalCancelArrive => '取消到達';

  @override
  String get arrivalOutOfFence => '目前位於100米範圍外';

  @override
  String arrivalDistance(int m) {
    return '目前距離店舖 $m 米';
  }

  @override
  String arrivalDialogMessage(int m) {
    return '目前距離店舖 $m 米，確認到達？';
  }

  @override
  String get arrivalLocating => '定位中…';

  @override
  String get arrivalLowAccuracy => '定位精度不足，請移動到開闊位置後重試';

  @override
  String get arrivalGpsDenied => '無法取得定位，請檢查定位權限與定位服務';

  @override
  String get arrivalArrived => '已到達';

  @override
  String get arrivalNoShopLocation => '此工單缺少店舖座標，無法確認到達';

  @override
  String get arrivalEnterShop => '進入店舖';

  @override
  String get shopTitle => '店舖設備';

  @override
  String get shopOwnershipCustomer => '客戶設備';

  @override
  String get shopOwnershipSeito => 'Seito 設備';

  @override
  String get shopHardwareEmpty => '此店舖暫無登記設備';

  @override
  String get shopSnTitle => '掃描 SN';

  @override
  String get shopSnHint => '掃描 Barcode / QR Code，或手動輸入 SN';

  @override
  String get shopSnInputHint => '輸入 SN，例如 XD7R005035';

  @override
  String get shopSnResults => '最近維修記錄';

  @override
  String get shopSnNotFound => '找不到此 SN 的維修記錄';

  @override
  String get shopRecordTitle => '維修單詳情';

  @override
  String get shopRecordFieldModel => '設備型號';

  @override
  String get shopRecordFieldSn => 'SN';

  @override
  String get shopRecordFieldProblem => '問題';

  @override
  String get shopRecordFieldProblemSet => '問題集';

  @override
  String get shopRecordFieldProblemCause => '問題成因';

  @override
  String get shopRecordFieldSolution => '解決方案';

  @override
  String get shopRecordFieldRemark => '備註';

  @override
  String get shopRecordViewRecords => '查看維修記錄';

  @override
  String get shopRecordsTitle => '維修記錄';

  @override
  String get shopRecordsTabRepair => '維修';

  @override
  String get shopRecordsTabInstall => '裝機';

  @override
  String get shopRecordsEmpty => '暫無記錄';

  @override
  String get shopPartsTitle => '零件搜索';

  @override
  String get shopPartsHint => '輸入中/英文零件名稱或零件號';

  @override
  String shopPartsMinStock(String n) {
    return '最少存量 $n';
  }

  @override
  String shopPartsPrice(String price) {
    return '售價 \$$price';
  }

  @override
  String get shopPartsEmpty => '沒有符合的零件';

  @override
  String get shopStartRepair => '開始維修';

  @override
  String get repairTitle => '維修';

  @override
  String get repairHardwareList => '已維修硬件清單';

  @override
  String get repairAddHardware => '+ 新增維修硬件';

  @override
  String get repairStatusFinished => '已完';

  @override
  String get repairStatusUnfinished => '未完';

  @override
  String get repairFees => '特別費用';

  @override
  String get repairAddFee => '+ 新增費用';

  @override
  String get repairFeeCatMaClient => '保養客戶費用';

  @override
  String get repairFeeCatMaTime => '保養時間費用';

  @override
  String get repairFeeCatTransport => '運輸費';

  @override
  String get repairFeeCatMisc => '雜費';

  @override
  String get repairFeeAmount => '金額';

  @override
  String get repairSignee => '負責人姓名';

  @override
  String get repairSigneeRole => '崗位';

  @override
  String get repairNext => '下一步';

  @override
  String get repairPrevPage => '< 上一頁';

  @override
  String get repairTabPhotos => '相片';

  @override
  String get repairTabProblem => '問題';

  @override
  String get repairTabLends => '借機記錄';

  @override
  String get repairPhotoCatMachine => '機器';

  @override
  String get repairPhotoCatBefore => '維修前';

  @override
  String get repairPhotoCatAfter => '維修後';

  @override
  String get repairPhotoCatParts => '備件';

  @override
  String get repairPhotoRequired => '*必須輸入';

  @override
  String get repairPhotoCamera => '開啟手機拍攝';

  @override
  String get repairPhotoGallery => '從相簿選取';

  @override
  String get repairPhotoDeleteTitle => '確認刪除照片';

  @override
  String get repairPhotoDeleteMessage => '確定要刪除這張照片嗎？刪除後將從草稿移除。';

  @override
  String get repairCancelRepair => '取消維修';

  @override
  String get repairFinish => '維修完成';

  @override
  String get repairProblemSave => '記錄問題';

  @override
  String get repairLendAdd => '+ 添加借機';

  @override
  String get repairLendReplace => '更換另一台借機';

  @override
  String get repairLendTakeBack => '收回客戶機器';

  @override
  String get repairLendLentAt => '借出日期';

  @override
  String get repairLendExpectedReturn => '預計歸還';

  @override
  String get repairLendStatus => '狀態';

  @override
  String get repairLendReturned => '已歸還';

  @override
  String get repairLendLending => '借出中';

  @override
  String get repairLendEmpty => '暫無借機記錄';

  @override
  String get repairPartsSelected => '選擇零件';

  @override
  String get repairPartsAdd => '+ 添加零件';

  @override
  String get repairPartsRemove => '取消零件';

  @override
  String get repairPartsPickTitle => '選擇零件';

  @override
  String repairPartsQty(String n) {
    return '數量 $n';
  }

  @override
  String get repairAddHwTitle => '新增維修硬件';

  @override
  String get repairAddHwHint => '拍攝或從相簿選取 Barcode 照片，系統自動識別 SN';

  @override
  String get repairAddHwSnDetected => '識別到 SN';

  @override
  String get repairAddHwNotDetected => '未能識別條碼，請手動輸入';

  @override
  String get repairAddHwModelNo => '設備型號';

  @override
  String get repairAddHwName => '設備名稱';

  @override
  String get repairAddHwSn => 'SN';

  @override
  String get repairAddHwRecord => '記錄到硬件清單';

  @override
  String get repairAddHwSeito => 'Seito 設備';

  @override
  String get repairSeitoQuestion => '是否需要收回借機？';

  @override
  String get repairSeitoRepairLend => '開始維修借機';

  @override
  String get repairSeitoTakeBack => '需要收回借機';

  @override
  String get detailFieldShopName => '店舖名稱';

  @override
  String get detailFieldAddress => '店舖地址';

  @override
  String get detailFieldContact => '聯絡人 / 電話';

  @override
  String get detailFieldOrderTime => '落單時間';

  @override
  String get detailFieldProblem => '報修問題';

  @override
  String get detailFieldWarranty => '保養類別';

  @override
  String get detailFieldRepairNote => '維修備註';

  @override
  String get detailFieldServiceTime => '保養時間';

  @override
  String get ordersEmpty => '暫無已完成工單';

  @override
  String get signPreviewTitle => '臨時維修單';

  @override
  String get signPreviewReadonly => '以下內容確認無誤後，請客戶簽署';

  @override
  String signPreviewHardwareCount(String n) {
    return '維修硬件 $n 件';
  }

  @override
  String signPreviewPhotos(String n) {
    return '相片 $n 張';
  }

  @override
  String get signPreviewFees => '特別費用';

  @override
  String signPreviewFeeTotal(String total) {
    return '合計 \$$total';
  }

  @override
  String get signPreviewBack => '返回修改';

  @override
  String get signPreviewNext => '前往簽署';

  @override
  String get signTitle => '客戶簽署';

  @override
  String get signName => '負責人姓名';

  @override
  String get signRole => '崗位';

  @override
  String get signPadHint => '請在此簽名';

  @override
  String get signClear => '清除';

  @override
  String get signSubmit => '提交';

  @override
  String get signNeedName => '請填寫負責人姓名';

  @override
  String get signNeedSignature => '請客戶簽名';

  @override
  String signOutOfRange(int m) {
    return '需回到店舖 ${m}m 內才可提交';
  }

  @override
  String get signLocating => '定位中…';

  @override
  String get signDoneTitle => '提交成功';

  @override
  String get signDoneMessage => '維修單已完成，回今日Call';

  @override
  String get dlvTitle => '發送維修單';

  @override
  String get dlvSheet => '維修單 JPG';

  @override
  String get dlvQrTitle => '下載 QR Code';

  @override
  String dlvQrExpiresIn(int m, String s) {
    return '有效：$m 分 $s 秒';
  }

  @override
  String get dlvQrExpired => 'QR Code 已過期';

  @override
  String get dlvQrRegen => '重新產生 QR Code';

  @override
  String get dlvSendWhatsapp => 'WhatsApp 發送';

  @override
  String get dlvSendEmail => 'Email 發送';

  @override
  String get dlvShareSheet => '分享維修單';

  @override
  String get dlvDone => '完成';

  @override
  String get dlvBackHome => '回今日Call';

  @override
  String get otpVerify => '验证并登录';

  @override
  String otpSentTo(Object email) {
    return '验证码已发送至 $email';
  }

  @override
  String get otpCodeLabel => '6 位验证码';

  @override
  String otpResendIn(Object sec) {
    return '$sec 秒后可重发';
  }

  @override
  String get loginUseMicrosoft => '使用 Microsoft 账户登录';

  @override
  String get otpChangeEmail => '更改邮箱';

  @override
  String otpDevHint(Object code) {
    return '开发验证码：$code';
  }

  @override
  String get otpSend => '发送验证码';

  @override
  String get otpStaffCodeInvalid => '请输入 1–7 位员工编号';

  @override
  String get otpStaffCodeHint => '请输入员工编号';

  @override
  String get otpStaffCodeLabel => '员工编号';

  @override
  String get loginUseOtp => '使用邮箱验证码登录';

  @override
  String get otpResend => '重新发送验证码';

  @override
  String get otpLoginTitle => '邮箱验证码登录';
}

/// The translations for Chinese, as used in China (`zh_CN`).
class AppLocalizationsZhCn extends AppLocalizationsZh {
  AppLocalizationsZhCn() : super('zh_CN');

  @override
  String get appName => 'Seito Licence';

  @override
  String get appSubtitle => '维修服务管理平台';

  @override
  String get langTitle => '语言 / Language';

  @override
  String get langEn => 'English';

  @override
  String get langZhTw => '繁體中文';

  @override
  String get langZhCn => '简体中文';

  @override
  String get themeToggle => '切换深色 / 浅色模式';

  @override
  String get themeTitle => '主题 / Theme';

  @override
  String get todayJobsDateFmt => 'yyyy年MM月dd日(EEE)';

  @override
  String get btnConfirm => '确定';

  @override
  String get btnCancel => '取消';

  @override
  String get btnRetry => '重试';

  @override
  String get btnSync => '同步';

  @override
  String get btnLogout => '登出';

  @override
  String get btnBack => '返回';

  @override
  String get errorUnknown => '未知错误';

  @override
  String get errorNetwork => '网络不可用，请检查连接后重试。';

  @override
  String get errorUnauthorized => '会话已失效，请重新登录。';

  @override
  String get errorServer => '服务器错误，请稍后再试。';

  @override
  String get errorPhotoRequired => '请先拍摄「机器」与「维修后」相片（各至少一张）';

  @override
  String get errorBadRequest => '请求无效，请重试。';

  @override
  String get errorSessionRevoked => '帐号已在其他设备登录，请重新登录。';

  @override
  String get errorSessionExpired => '会话已过期，请重新登录。';

  @override
  String get errorGeofenceReject => '您不在店铺 100 米范围内。';

  @override
  String get errorJobReassigned => '此单已转派其他师傅。';

  @override
  String get errorJobNotFound => '找不到此工单。';

  @override
  String get errorIllegalTransition => '当前状态不允许此操作。';

  @override
  String get errorIdempotentConflict => '数据冲突，请刷新后重试。';

  @override
  String get errorNotFound => '找不到资料。';

  @override
  String errorUnknownWithCode(String code) {
    return '发生错误，请稍后再试。（$code）';
  }

  @override
  String get loginSubmit => '使用 Microsoft 帐户 登录';

  @override
  String get loginHint => '请使用公司 Microsoft 帐户';

  @override
  String get loginFooter => 'Seito Licence — 维修服务管理平台';

  @override
  String get sessionTitle => '登录已失效';

  @override
  String get sessionKicked => '同一帐户只限一部设备 — 新设备已登录，此设备的会话已失效。';

  @override
  String get sessionExpired0200 => '所有登录会话于每日 02:00 失效，请重新登录。';

  @override
  String get sessionNote => '已成功保存的维修资料会保留，重新登录后同步最新状态。';

  @override
  String get sessionRelogin => '重新登录';

  @override
  String get tabHome => '主页';

  @override
  String get tabOrders => '工单';

  @override
  String listTitle(String date) {
    return '$date工作清单';
  }

  @override
  String listUpdatedAt(String time) {
    return '更新时间 $time';
  }

  @override
  String get listSyncConfirm => '更新工作清单？';

  @override
  String listPendingCount(int count) {
    return '待处理 $count';
  }

  @override
  String listCompletedCount(int count) {
    return '已完成 $count';
  }

  @override
  String get listEmpty => '今日暂无工单';

  @override
  String listPendingSync(int count) {
    return '待上传 $count 项';
  }

  @override
  String get jobExpectedArrive => '预计到达：';

  @override
  String jobCreatedAt(String time) {
    return '创建时间 $time';
  }

  @override
  String jobDistanceM(int m) {
    return '距离 ${m}m';
  }

  @override
  String jobDistanceKm(String km) {
    return '距离 ${km}km';
  }

  @override
  String get jobEnRoute => '前往途中';

  @override
  String get jobCompleted => '已完成';

  @override
  String get jobCatUrgent => '紧急';

  @override
  String get jobCatBookedToday => '有预订时间';

  @override
  String get jobCatNoMa => '没有保养客户';

  @override
  String get jobCatBookedFuture => '有预订时间但不是今天';

  @override
  String get jobCatNormal => '普通维修项目';

  @override
  String get detailReadOnly => '只读';

  @override
  String get detailGoNow => '我现在过去';

  @override
  String get detailGoConfirmTitle => '确认前往';

  @override
  String get detailGoConfirmMessage => '确认现在前往此工单？';

  @override
  String get detailGoConfirm => '确认前往';

  @override
  String get detailCancelDepart => '取消前往';

  @override
  String get detailConflictTitle => '预订时间提醒';

  @override
  String get detailConflictMessage => '您还有 1 小时内开始的预订单：';

  @override
  String get arrivalTitle => '到场确认';

  @override
  String get arrivalConfirm => '确认到达';

  @override
  String get arrivalCancelArrive => '取消到达';

  @override
  String get arrivalOutOfFence => '目前位于100米范围外';

  @override
  String arrivalDistance(int m) {
    return '目前距离店铺 $m 米';
  }

  @override
  String arrivalDialogMessage(int m) {
    return '目前距离店铺 $m 米，确认到达？';
  }

  @override
  String get arrivalLocating => '定位中…';

  @override
  String get arrivalLowAccuracy => '定位精度不足，请移动到开阔位置后重试';

  @override
  String get arrivalGpsDenied => '无法取得定位，请检查定位权限与定位服务';

  @override
  String get arrivalArrived => '已到达';

  @override
  String get arrivalNoShopLocation => '此工单缺少店铺坐标，无法确认到达';

  @override
  String get arrivalEnterShop => '进入店铺';

  @override
  String get shopTitle => '店铺设备';

  @override
  String get shopOwnershipCustomer => '客户设备';

  @override
  String get shopOwnershipSeito => 'Seito 设备';

  @override
  String get shopHardwareEmpty => '此店铺暂无登记设备';

  @override
  String get shopSnTitle => '扫描 SN';

  @override
  String get shopSnHint => '扫描 Barcode / QR Code，或手动输入 SN';

  @override
  String get shopSnInputHint => '输入 SN，例如 XD7R005035';

  @override
  String get shopSnResults => '最近维修记录';

  @override
  String get shopSnNotFound => '找不到此 SN 的维修记录';

  @override
  String get shopRecordTitle => '维修单详情';

  @override
  String get shopRecordFieldModel => '设备型号';

  @override
  String get shopRecordFieldSn => 'SN';

  @override
  String get shopRecordFieldProblem => '问题';

  @override
  String get shopRecordFieldProblemSet => '问题集';

  @override
  String get shopRecordFieldProblemCause => '问题成因';

  @override
  String get shopRecordFieldSolution => '解决方案';

  @override
  String get shopRecordFieldRemark => '备注';

  @override
  String get shopRecordViewRecords => '查看维修记录';

  @override
  String get shopRecordsTitle => '维修记录';

  @override
  String get shopRecordsTabRepair => '维修';

  @override
  String get shopRecordsTabInstall => '装机';

  @override
  String get shopRecordsEmpty => '暂无记录';

  @override
  String get shopPartsTitle => '零件搜索';

  @override
  String get shopPartsHint => '输入中/英文零件名称或零件号';

  @override
  String shopPartsMinStock(String n) {
    return '最少存量 $n';
  }

  @override
  String shopPartsPrice(String price) {
    return '售价 \$$price';
  }

  @override
  String get shopPartsEmpty => '没有符合的零件';

  @override
  String get shopStartRepair => '开始维修';

  @override
  String get repairTitle => '维修';

  @override
  String get repairHardwareList => '已维修硬件清单';

  @override
  String get repairAddHardware => '+ 新增维修硬件';

  @override
  String get repairStatusFinished => '已完';

  @override
  String get repairStatusUnfinished => '未完';

  @override
  String get repairFees => '特别费用';

  @override
  String get repairAddFee => '+ 新增费用';

  @override
  String get repairFeeCatMaClient => '保养客户费用';

  @override
  String get repairFeeCatMaTime => '保养时间费用';

  @override
  String get repairFeeCatTransport => '运输费';

  @override
  String get repairFeeCatMisc => '杂费';

  @override
  String get repairFeeAmount => '金额';

  @override
  String get repairSignee => '负责人姓名';

  @override
  String get repairSigneeRole => '岗位';

  @override
  String get repairNext => '下一步';

  @override
  String get repairPrevPage => '< 上一页';

  @override
  String get repairTabPhotos => '相片';

  @override
  String get repairTabProblem => '问题';

  @override
  String get repairTabLends => '借机记录';

  @override
  String get repairPhotoCatMachine => '机器';

  @override
  String get repairPhotoCatBefore => '维修前';

  @override
  String get repairPhotoCatAfter => '维修后';

  @override
  String get repairPhotoCatParts => '备件';

  @override
  String get repairPhotoRequired => '*必须输入';

  @override
  String get repairPhotoCamera => '开启手机拍摄';

  @override
  String get repairPhotoGallery => '从相簿选取';

  @override
  String get repairPhotoDeleteTitle => '确认删除照片';

  @override
  String get repairPhotoDeleteMessage => '确定要删除这张照片吗？删除后将从草稿移除。';

  @override
  String get repairCancelRepair => '取消维修';

  @override
  String get repairFinish => '维修完成';

  @override
  String get repairProblemSave => '记录问题';

  @override
  String get repairLendAdd => '+ 添加借机';

  @override
  String get repairLendReplace => '更换另一台借机';

  @override
  String get repairLendTakeBack => '收回客户机器';

  @override
  String get repairLendLentAt => '借出日期';

  @override
  String get repairLendExpectedReturn => '预计归还';

  @override
  String get repairLendStatus => '状态';

  @override
  String get repairLendReturned => '已归还';

  @override
  String get repairLendLending => '借出中';

  @override
  String get repairLendEmpty => '暂无借机记录';

  @override
  String get repairPartsSelected => '选择零件';

  @override
  String get repairPartsAdd => '+ 添加零件';

  @override
  String get repairPartsRemove => '取消零件';

  @override
  String get repairPartsPickTitle => '选择零件';

  @override
  String repairPartsQty(String n) {
    return '数量 $n';
  }

  @override
  String get repairAddHwTitle => '新增维修硬件';

  @override
  String get repairAddHwHint => '拍摄或从相簿选取 Barcode 照片，系统自动识别 SN';

  @override
  String get repairAddHwSnDetected => '识别到 SN';

  @override
  String get repairAddHwNotDetected => '未能识别条码，请手动输入';

  @override
  String get repairAddHwModelNo => '设备型号';

  @override
  String get repairAddHwName => '设备名称';

  @override
  String get repairAddHwSn => 'SN';

  @override
  String get repairAddHwRecord => '记录到硬件清单';

  @override
  String get repairAddHwSeito => 'Seito 设备';

  @override
  String get repairSeitoQuestion => '是否需要收回借机？';

  @override
  String get repairSeitoRepairLend => '开始维修借机';

  @override
  String get repairSeitoTakeBack => '需要收回借机';

  @override
  String get detailFieldShopName => '店铺名称';

  @override
  String get detailFieldAddress => '店铺地址';

  @override
  String get detailFieldContact => '联系人 / 电话';

  @override
  String get detailFieldOrderTime => '落单时间';

  @override
  String get detailFieldProblem => '报修问题';

  @override
  String get detailFieldWarranty => '保养类别';

  @override
  String get detailFieldRepairNote => '维修备注';

  @override
  String get detailFieldServiceTime => '保养时间';

  @override
  String get ordersEmpty => '暂无已完成工单';

  @override
  String get signPreviewTitle => '临时维修单';

  @override
  String get signPreviewReadonly => '以下内容确认无误后，请客户签署';

  @override
  String signPreviewHardwareCount(String n) {
    return '维修硬件 $n 件';
  }

  @override
  String signPreviewPhotos(String n) {
    return '相片 $n 张';
  }

  @override
  String get signPreviewFees => '特别费用';

  @override
  String signPreviewFeeTotal(String total) {
    return '合计 \$$total';
  }

  @override
  String get signPreviewBack => '返回修改';

  @override
  String get signPreviewNext => '前往签署';

  @override
  String get signTitle => '客户签署';

  @override
  String get signName => '负责人姓名';

  @override
  String get signRole => '岗位';

  @override
  String get signPadHint => '请在此签名';

  @override
  String get signClear => '清除';

  @override
  String get signSubmit => '提交';

  @override
  String get signNeedName => '请填写负责人姓名';

  @override
  String get signNeedSignature => '请客户签名';

  @override
  String signOutOfRange(int m) {
    return '需回到店铺 ${m}m 内才可提交';
  }

  @override
  String get signLocating => '定位中…';

  @override
  String get signDoneTitle => '提交成功';

  @override
  String get signDoneMessage => '维修单已完成，回今日Call';

  @override
  String get dlvTitle => '发送维修单';

  @override
  String get dlvSheet => '维修单 JPG';

  @override
  String get dlvQrTitle => '下载 QR Code';

  @override
  String dlvQrExpiresIn(int m, String s) {
    return '有效：$m 分 $s 秒';
  }

  @override
  String get dlvQrExpired => 'QR Code 已过期';

  @override
  String get dlvQrRegen => '重新生成 QR Code';

  @override
  String get dlvSendWhatsapp => 'WhatsApp 发送';

  @override
  String get dlvSendEmail => 'Email 发送';

  @override
  String get dlvShareSheet => '分享维修单';

  @override
  String get dlvDone => '完成';

  @override
  String get dlvBackHome => '回今日Call';

  @override
  String get otpVerify => '验证并登录';

  @override
  String otpSentTo(Object email) {
    return '验证码已发送至 $email';
  }

  @override
  String get otpCodeLabel => '6 位验证码';

  @override
  String otpResendIn(Object sec) {
    return '$sec 秒后可重发';
  }

  @override
  String get loginUseMicrosoft => '使用 Microsoft 账户登录';

  @override
  String get otpChangeEmail => '更改邮箱';

  @override
  String otpDevHint(Object code) {
    return '开发验证码：$code';
  }

  @override
  String get otpSend => '发送验证码';

  @override
  String get otpStaffCodeInvalid => '请输入 1–7 位员工编号';

  @override
  String get otpStaffCodeHint => '请输入员工编号';

  @override
  String get otpStaffCodeLabel => '员工编号';

  @override
  String get loginUseOtp => '使用邮箱验证码登录';

  @override
  String get otpResend => '重新发送验证码';

  @override
  String get otpLoginTitle => '邮箱验证码登录';
}

/// The translations for Chinese, as used in Taiwan (`zh_TW`).
class AppLocalizationsZhTw extends AppLocalizationsZh {
  AppLocalizationsZhTw() : super('zh_TW');

  @override
  String get appName => 'Seito Licence';

  @override
  String get appSubtitle => '維修服務管理平台';

  @override
  String get langTitle => '語言 / Language';

  @override
  String get langEn => 'English';

  @override
  String get langZhTw => '繁體中文';

  @override
  String get langZhCn => '简体中文';

  @override
  String get themeToggle => '切換深色 / 淺色模式';

  @override
  String get themeTitle => '主題 / Theme';

  @override
  String get todayJobsDateFmt => 'yyyy年MM月dd日(EEE)';

  @override
  String get btnConfirm => '確定';

  @override
  String get btnCancel => '取消';

  @override
  String get btnRetry => '重試';

  @override
  String get btnSync => '同步';

  @override
  String get btnLogout => '登出';

  @override
  String get btnBack => '返回';

  @override
  String get errorUnknown => '未知錯誤';

  @override
  String get errorNetwork => '網絡不可用，請檢查連線後重試。';

  @override
  String get errorUnauthorized => '工作階段已失效，請重新登入。';

  @override
  String get errorServer => '伺服器錯誤，請稍後再試。';

  @override
  String get errorPhotoRequired => '請先拍攝「機器」與「維修後」相片（各至少一張）';

  @override
  String get errorBadRequest => '請求無效，請重試。';

  @override
  String get errorSessionRevoked => '帳號已在其他裝置登入，請重新登入。';

  @override
  String get errorSessionExpired => '工作階段已過期，請重新登入。';

  @override
  String get errorGeofenceReject => '您不在店舖 100 米範圍內。';

  @override
  String get errorJobReassigned => '此單已轉派其他師傅。';

  @override
  String get errorJobNotFound => '找不到此工單。';

  @override
  String get errorIllegalTransition => '目前狀態不允許此操作。';

  @override
  String get errorIdempotentConflict => '資料衝突，請刷新後重試。';

  @override
  String get errorNotFound => '找不到資料。';

  @override
  String errorUnknownWithCode(String code) {
    return '發生錯誤，請稍後再試。（$code）';
  }

  @override
  String get loginSubmit => '使用 Microsoft 帳戶 登入';

  @override
  String get loginHint => '請使用公司 Microsoft 帳戶';

  @override
  String get loginFooter => 'Seito Licence — 維修服務管理平台';

  @override
  String get sessionTitle => '登入已失效';

  @override
  String get sessionKicked => '同一帳戶只限一部裝置 — 新裝置已登入，此裝置的工作階段已失效。';

  @override
  String get sessionExpired0200 => '所有登入工作階段於每日 02:00 失效，請重新登入。';

  @override
  String get sessionNote => '已成功儲存的維修資料會保留，重新登入後同步最新狀態。';

  @override
  String get sessionRelogin => '重新登入';

  @override
  String get tabHome => '主頁';

  @override
  String get tabOrders => '工單';

  @override
  String listTitle(String date) {
    return '$date工作清單';
  }

  @override
  String listUpdatedAt(String time) {
    return '更新時間 $time';
  }

  @override
  String get listSyncConfirm => '更新工作清單？';

  @override
  String listPendingCount(int count) {
    return '待處理 $count';
  }

  @override
  String listCompletedCount(int count) {
    return '已完成 $count';
  }

  @override
  String get listEmpty => '今日暫無工單';

  @override
  String listPendingSync(int count) {
    return '待上傳 $count 項';
  }

  @override
  String get jobExpectedArrive => '預計到達：';

  @override
  String jobCreatedAt(String time) {
    return '建立時間 $time';
  }

  @override
  String jobDistanceM(int m) {
    return '距離 ${m}m';
  }

  @override
  String jobDistanceKm(String km) {
    return '距離 ${km}km';
  }

  @override
  String get jobEnRoute => '前往途中';

  @override
  String get jobCompleted => '已完成';

  @override
  String get jobCatUrgent => '緊急';

  @override
  String get jobCatBookedToday => '有預訂時間';

  @override
  String get jobCatNoMa => '沒有保養客戶';

  @override
  String get jobCatBookedFuture => '有預訂時間但不是今天';

  @override
  String get jobCatNormal => '普通維修項目';

  @override
  String get detailReadOnly => '唯讀';

  @override
  String get detailGoNow => '我現在過去';

  @override
  String get detailGoConfirmTitle => '確認前往';

  @override
  String get detailGoConfirmMessage => '確認現在前往此工單？';

  @override
  String get detailGoConfirm => '確認前往';

  @override
  String get detailCancelDepart => '取消前往';

  @override
  String get detailConflictTitle => '預訂時間提醒';

  @override
  String get detailConflictMessage => '您還有 1 小時內開始的預訂單：';

  @override
  String get arrivalTitle => '到場確認';

  @override
  String get arrivalConfirm => '確認到達';

  @override
  String get arrivalCancelArrive => '取消到達';

  @override
  String get arrivalOutOfFence => '目前位於100米範圍外';

  @override
  String arrivalDistance(int m) {
    return '目前距離店舖 $m 米';
  }

  @override
  String arrivalDialogMessage(int m) {
    return '目前距離店舖 $m 米，確認到達？';
  }

  @override
  String get arrivalLocating => '定位中…';

  @override
  String get arrivalLowAccuracy => '定位精度不足，請移動到開闊位置後重試';

  @override
  String get arrivalGpsDenied => '無法取得定位，請檢查定位權限與定位服務';

  @override
  String get arrivalArrived => '已到達';

  @override
  String get arrivalNoShopLocation => '此工單缺少店舖座標，無法確認到達';

  @override
  String get arrivalEnterShop => '進入店舖';

  @override
  String get shopTitle => '店舖設備';

  @override
  String get shopOwnershipCustomer => '客戶設備';

  @override
  String get shopOwnershipSeito => 'Seito 設備';

  @override
  String get shopHardwareEmpty => '此店舖暫無登記設備';

  @override
  String get shopSnTitle => '掃描 SN';

  @override
  String get shopSnHint => '掃描 Barcode / QR Code，或手動輸入 SN';

  @override
  String get shopSnInputHint => '輸入 SN，例如 XD7R005035';

  @override
  String get shopSnResults => '最近維修記錄';

  @override
  String get shopSnNotFound => '找不到此 SN 的維修記錄';

  @override
  String get shopRecordTitle => '維修單詳情';

  @override
  String get shopRecordFieldModel => '設備型號';

  @override
  String get shopRecordFieldSn => 'SN';

  @override
  String get shopRecordFieldProblem => '問題';

  @override
  String get shopRecordFieldProblemSet => '問題集';

  @override
  String get shopRecordFieldProblemCause => '問題成因';

  @override
  String get shopRecordFieldSolution => '解決方案';

  @override
  String get shopRecordFieldRemark => '備註';

  @override
  String get shopRecordViewRecords => '查看維修記錄';

  @override
  String get shopRecordsTitle => '維修記錄';

  @override
  String get shopRecordsTabRepair => '維修';

  @override
  String get shopRecordsTabInstall => '裝機';

  @override
  String get shopRecordsEmpty => '暫無記錄';

  @override
  String get shopPartsTitle => '零件搜索';

  @override
  String get shopPartsHint => '輸入中/英文零件名稱或零件號';

  @override
  String shopPartsMinStock(String n) {
    return '最少存量 $n';
  }

  @override
  String shopPartsPrice(String price) {
    return '售價 \$$price';
  }

  @override
  String get shopPartsEmpty => '沒有符合的零件';

  @override
  String get shopStartRepair => '開始維修';

  @override
  String get repairTitle => '維修';

  @override
  String get repairHardwareList => '已維修硬件清單';

  @override
  String get repairAddHardware => '+ 新增維修硬件';

  @override
  String get repairStatusFinished => '已完';

  @override
  String get repairStatusUnfinished => '未完';

  @override
  String get repairFees => '特別費用';

  @override
  String get repairAddFee => '+ 新增費用';

  @override
  String get repairFeeCatMaClient => '保養客戶費用';

  @override
  String get repairFeeCatMaTime => '保養時間費用';

  @override
  String get repairFeeCatTransport => '運輸費';

  @override
  String get repairFeeCatMisc => '雜費';

  @override
  String get repairFeeAmount => '金額';

  @override
  String get repairSignee => '負責人姓名';

  @override
  String get repairSigneeRole => '崗位';

  @override
  String get repairNext => '下一步';

  @override
  String get repairPrevPage => '< 上一頁';

  @override
  String get repairTabPhotos => '相片';

  @override
  String get repairTabProblem => '問題';

  @override
  String get repairTabLends => '借機記錄';

  @override
  String get repairPhotoCatMachine => '機器';

  @override
  String get repairPhotoCatBefore => '維修前';

  @override
  String get repairPhotoCatAfter => '維修後';

  @override
  String get repairPhotoCatParts => '備件';

  @override
  String get repairPhotoRequired => '*必須輸入';

  @override
  String get repairPhotoCamera => '開啟手機拍攝';

  @override
  String get repairPhotoGallery => '從相簿選取';

  @override
  String get repairPhotoDeleteTitle => '確認刪除照片';

  @override
  String get repairPhotoDeleteMessage => '確定要刪除這張照片嗎？刪除後將從草稿移除。';

  @override
  String get repairCancelRepair => '取消維修';

  @override
  String get repairFinish => '維修完成';

  @override
  String get repairProblemSave => '記錄問題';

  @override
  String get repairLendAdd => '+ 添加借機';

  @override
  String get repairLendReplace => '更換另一台借機';

  @override
  String get repairLendTakeBack => '收回客戶機器';

  @override
  String get repairLendLentAt => '借出日期';

  @override
  String get repairLendExpectedReturn => '預計歸還';

  @override
  String get repairLendStatus => '狀態';

  @override
  String get repairLendReturned => '已歸還';

  @override
  String get repairLendLending => '借出中';

  @override
  String get repairLendEmpty => '暫無借機記錄';

  @override
  String get repairPartsSelected => '選擇零件';

  @override
  String get repairPartsAdd => '+ 添加零件';

  @override
  String get repairPartsRemove => '取消零件';

  @override
  String get repairPartsPickTitle => '選擇零件';

  @override
  String repairPartsQty(String n) {
    return '數量 $n';
  }

  @override
  String get repairAddHwTitle => '新增維修硬件';

  @override
  String get repairAddHwHint => '拍攝或從相簿選取 Barcode 照片，系統自動識別 SN';

  @override
  String get repairAddHwSnDetected => '識別到 SN';

  @override
  String get repairAddHwNotDetected => '未能識別條碼，請手動輸入';

  @override
  String get repairAddHwModelNo => '設備型號';

  @override
  String get repairAddHwName => '設備名稱';

  @override
  String get repairAddHwSn => 'SN';

  @override
  String get repairAddHwRecord => '記錄到硬件清單';

  @override
  String get repairAddHwSeito => 'Seito 設備';

  @override
  String get repairSeitoQuestion => '是否需要收回借機？';

  @override
  String get repairSeitoRepairLend => '開始維修借機';

  @override
  String get repairSeitoTakeBack => '需要收回借機';

  @override
  String get detailFieldShopName => '店舖名稱';

  @override
  String get detailFieldAddress => '店舖地址';

  @override
  String get detailFieldContact => '聯絡人 / 電話';

  @override
  String get detailFieldOrderTime => '落單時間';

  @override
  String get detailFieldProblem => '報修問題';

  @override
  String get detailFieldWarranty => '保養類別';

  @override
  String get detailFieldRepairNote => '維修備註';

  @override
  String get detailFieldServiceTime => '保養時間';

  @override
  String get ordersEmpty => '暫無已完成工單';

  @override
  String get signPreviewTitle => '臨時維修單';

  @override
  String get signPreviewReadonly => '以下內容確認無誤後，請客戶簽署';

  @override
  String signPreviewHardwareCount(String n) {
    return '維修硬件 $n 件';
  }

  @override
  String signPreviewPhotos(String n) {
    return '相片 $n 張';
  }

  @override
  String get signPreviewFees => '特別費用';

  @override
  String signPreviewFeeTotal(String total) {
    return '合計 \$$total';
  }

  @override
  String get signPreviewBack => '返回修改';

  @override
  String get signPreviewNext => '前往簽署';

  @override
  String get signTitle => '客戶簽署';

  @override
  String get signName => '負責人姓名';

  @override
  String get signRole => '崗位';

  @override
  String get signPadHint => '請在此簽名';

  @override
  String get signClear => '清除';

  @override
  String get signSubmit => '提交';

  @override
  String get signNeedName => '請填寫負責人姓名';

  @override
  String get signNeedSignature => '請客戶簽名';

  @override
  String signOutOfRange(int m) {
    return '需回到店舖 ${m}m 內才可提交';
  }

  @override
  String get signLocating => '定位中…';

  @override
  String get signDoneTitle => '提交成功';

  @override
  String get signDoneMessage => '維修單已完成，回今日Call';

  @override
  String get dlvTitle => '發送維修單';

  @override
  String get dlvSheet => '維修單 JPG';

  @override
  String get dlvQrTitle => '下載 QR Code';

  @override
  String dlvQrExpiresIn(int m, String s) {
    return '有效：$m 分 $s 秒';
  }

  @override
  String get dlvQrExpired => 'QR Code 已過期';

  @override
  String get dlvQrRegen => '重新產生 QR Code';

  @override
  String get dlvSendWhatsapp => 'WhatsApp 發送';

  @override
  String get dlvSendEmail => 'Email 發送';

  @override
  String get dlvShareSheet => '分享維修單';

  @override
  String get dlvDone => '完成';

  @override
  String get dlvBackHome => '回今日Call';

  @override
  String get otpVerify => '驗證並登入';

  @override
  String otpSentTo(Object email) {
    return '驗證碼已發送至 $email';
  }

  @override
  String get otpCodeLabel => '6 位數驗證碼';

  @override
  String otpResendIn(Object sec) {
    return '$sec 秒後可重發';
  }

  @override
  String get loginUseMicrosoft => '使用 Microsoft 帳戶登入';

  @override
  String get otpChangeEmail => '更改電郵';

  @override
  String otpDevHint(Object code) {
    return '開發驗證碼：$code';
  }

  @override
  String get otpSend => '發送驗證碼';

  @override
  String get otpStaffCodeInvalid => '請輸入 1–7 位員工編號';

  @override
  String get otpStaffCodeHint => '請輸入員工編號';

  @override
  String get otpStaffCodeLabel => '員工編號';

  @override
  String get loginUseOtp => '使用電郵驗證碼登入';

  @override
  String get otpResend => '重新發送驗證碼';

  @override
  String get otpLoginTitle => '電郵驗證碼登入';
}
