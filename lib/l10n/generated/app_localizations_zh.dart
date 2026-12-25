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
  String get listFilterAll => '全部';

  @override
  String jobEventCreated(String jobNo) {
    return '新工單 $jobNo 已送達';
  }

  @override
  String jobEventUpdated(String jobNo) {
    return '工单 $jobNo 内容已变更';
  }

  @override
  String jobEventCancelled(String jobNo) {
    return '工单 $jobNo 已删除';
  }

  @override
  String jobEventReassigned(String jobNo) {
    return '工单 $jobNo 已转派给其他同事';
  }

  @override
  String jobEventCompleted(String jobNo) {
    return '工单 $jobNo 已完成';
  }

  @override
  String jobEventReopened(String jobNo) {
    return '工单 $jobNo 已重新开放';
  }

  @override
  String get btnLogout => '登出';

  @override
  String get btnBack => '返回';

  @override
  String get errorUnknown => '未知錯誤';

  @override
  String get errorNetwork => '網絡不可用，請檢查連線後重試。';

  @override
  String get errorUnsupportedMediaType => '只支援圖片檔（PNG / JPG / WEBP / GIF）。';

  @override
  String get errorFileTooLarge => '檔案超過 5MB，請壓縮後再上傳。';

  @override
  String get errorRateLimited => '操作過於頻繁，請稍後再試。';

  @override
  String get errorForbidden => '沒有權限執行此操作。';

  @override
  String get errorTimeout => '請求逾時，請稍後重試。';

  @override
  String get errorOffline => '裝置未連線，請開啟網絡後重試。';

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
  String get errorSessionOccupied => '此工號已在其他裝置登入。';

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
  String get errorNotFound => 'SN / SR 單不存在。';

  @override
  String get errorNotImplemented => '此功能暫未開放。';

  @override
  String get amapPrivacyTitle => '位置資訊授權';

  @override
  String get amapPrivacyBody =>
      '為提供工單距離計算與到店圍欄校驗，本應用會使用高德定位 SDK 獲取您的裝置位置資訊。\n\n點擊「確定」即表示您已閱讀並同意高德《隱私權政策》，授權收集位置資訊；點擊「取消」則本次僅使用系統定位。';

  @override
  String get errorNoEmailBound => '此員工未綁定電郵，請聯絡管理員。';

  @override
  String get errorOtpInvalid => '驗證碼錯誤，請重新輸入。';

  @override
  String errorOtpInvalidAttempts(Object n) {
    return '驗證碼錯誤，還可再試 $n 次。';
  }

  @override
  String get errorOtpExpired => '驗證碼已過期或未申請，請重新獲取。';

  @override
  String get errorOtpAttemptsExceeded => '錯誤次數過多，請重新獲取驗證碼。';

  @override
  String get errorStaffNotFound => '找不到此員工編號，請檢查後重試。';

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
  String get sessionExpired => '工作階段已過期，請重新登入。';

  @override
  String get sessionNote => '已成功儲存的維修資料會保留，重新登入後同步最新狀態。';

  @override
  String get sessionRelogin => '重新登入';

  @override
  String get tabHome => '主頁';

  @override
  String get tabOrders => '工單';

  @override
  String get tabParts => '零件';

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
  String get jobOverdue => '已逾期';

  @override
  String get jobRemoved => '已移除';

  @override
  String jobBookingIn(int minutes) {
    return '$minutes 分鐘後預約';
  }

  @override
  String get jobDetailTitle => '工單詳情';

  @override
  String get detailReadOnly => '唯讀';

  @override
  String get detailGoNow => '我現在過去';

  @override
  String get detailGoConfirmTitle => '確認前往';

  @override
  String get detailGoConfirmMessage => '確認現在前往此工單？';

  @override
  String get detailGoConfirm => '確定前往';

  @override
  String get detailCancelDepart => '取消前往';

  @override
  String get detailConflictTitle => '預訂時間提醒';

  @override
  String get detailConflictMessage => '您於 1 小時內有預訂工單，確定仍要先前往此工單？';

  @override
  String get activeJobTitle => '已有進行中的工單';

  @override
  String get activeJobMessage => '您有一張正在進行的工單，完成或取消後才能開始本單。';

  @override
  String get activeJobGoTo => '前往該單';

  @override
  String get arrivalTitle => '到場確認';

  @override
  String get arrivalConfirm => '確認到達';

  @override
  String get arrivalImHere => '我已到場';

  @override
  String get arrivalCancelArrive => '取消到達';

  @override
  String get arrivalCancelArriveMessage => '確定取消到場？將退回前往中狀態。';

  @override
  String get arrivalOutOfFence => '目前位於100米範圍外';

  @override
  String get arrivalWithinFence => '已進入店舖100米範圍內';

  @override
  String arrivalDistance(int m) {
    return '目前距離店舖 $m 米';
  }

  @override
  String arrivalDialogMessage(int m) {
    return '目前距離店舖 $m 米';
  }

  @override
  String get arrivalLocating => '定位中…';

  @override
  String get arrivalLowAccuracy => '定位精度不足，請移動到開闊位置後重試';

  @override
  String get arrivalGpsDenied => '無法取得定位，請檢查定位權限與定位服務';

  @override
  String get mapUnavailable => '地圖暫不可用';

  @override
  String get mapMarkerShop => '店舖';

  @override
  String get mapMarkerMe => '我的位置';

  @override
  String get arrivalOpenSettings => '去設定';

  @override
  String get arrivalArrived => '已到達';

  @override
  String get arrivalNoShopLocation => '門店暫無座標，已略過距離校驗';

  @override
  String get arrivalDialogMessageNoCoords => '門店暫無座標，確認以當前定位到場？';

  @override
  String get arrivalEnterShop => '進入店舖';

  @override
  String get shopTitle => '門店設備';

  @override
  String get shopOwnershipCustomer => '客戶設備';

  @override
  String get shopOwnershipSeito => 'Seito 設備';

  @override
  String get shopWarrantyPartsAndLabour => '人工及零件';

  @override
  String get shopWarrantyLabourOnly => '只包人工';

  @override
  String get shopHardwareEmpty => '此門店暫無登記設備';

  @override
  String get shopSnTitle => '掃描 SN';

  @override
  String get shopSnHint => '掃描 Barcode / QR Code，或拍照識別、手動輸入 SN';

  @override
  String get shopSnCameraUnavailable => '相機不可用，請改用下方手動輸入 SN';

  @override
  String get shopSnInputHint => '輸入 SN，例如 XD7R005035';

  @override
  String get shopSnRescan => '重掃';

  @override
  String get shopSnScanBarcode => '掃描條碼';

  @override
  String get shopSnTapToScan => '點「掃描條碼」對準標籤';

  @override
  String get shopSnPhotoScan => '拍照識別';

  @override
  String get shopSnPhotoRecognizing => '識別中…';

  @override
  String get shopSnPhotoNotDetected => '未能識別條碼，請湊近後再試或手動輸入';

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
  String get shopRecordsTabField => '現場';

  @override
  String get shopRecordsTabRemote => '遙控';

  @override
  String get shopRecordsEmpty => '暫無記錄';

  @override
  String get shopPartsTitle => '零件搜索';

  @override
  String get shopPartsHint => '輸入中/英文零件名稱或零件號';

  @override
  String get shopPartsLoadMore => '載入更多';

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
  String get shopPartsCompatible => '合用零件';

  @override
  String shopPartsModelFilter(String model) {
    return '適用型號：$model';
  }

  @override
  String get shopStartRepair => '開始維修';

  @override
  String get repairTitle => '維修';

  @override
  String get repairHardwareList => '已維修硬件清單';

  @override
  String get repairAddHardware => '+ 加入另一件硬件';

  @override
  String get repairStatusFinished => '已完成';

  @override
  String get repairStatusUnfinished => '未完成';

  @override
  String get repairFees => '特別費用';

  @override
  String get repairAddFee => '新增費用';

  @override
  String get repairFeeCatMaClient => '非保養客戶費用';

  @override
  String get repairFeeCatMaTime => '非保養時間費用';

  @override
  String get repairFeeCatTransport => '運輸費';

  @override
  String get repairFeeCatLoan => '借機費';

  @override
  String get repairFeeCatMisc => '其他';

  @override
  String get repairFeeAmount => '金額';

  @override
  String get repairDeliveryNoteNo => '送貨單號碼';

  @override
  String get repairSave => '儲存';

  @override
  String get repairHwWorkTitle => '機器維修';

  @override
  String get repairPrevPage => '< 上一頁';

  @override
  String get repairTabPhotos => '相片';

  @override
  String get repairTabProblem => '問題';

  @override
  String get repairTabLendOrParts => '借機或零件';

  @override
  String get repairPhotoCatMachine => '機器';

  @override
  String get repairPhotoCatBefore => '維修前';

  @override
  String get repairPhotoCatAfter => '維修後';

  @override
  String get repairPhotoCatNote => '備註';

  @override
  String get repairPhotoRequired => '*必需輸入';

  @override
  String get repairPhotoAddTitle => '新增相片';

  @override
  String get repairPhotoOnlyHint => '只支援相片';

  @override
  String get repairPhotoCamera => '相機拍照';

  @override
  String get repairPhotoGallery => '從相簿讀取';

  @override
  String get repairPhotoCloseHint => '請湊近條碼，讓條碼佔滿取景框';

  @override
  String get repairPhotoDeleteTitle => '確定刪除此相片？';

  @override
  String get repairPhotoDeleteMessage => '刪除後相片將從此項目移除';

  @override
  String get repairPhotoDeleteConfirm => '確定刪除';

  @override
  String get repairCancelRepair => '取消維修';

  @override
  String get repairCancelRepairMessage => '將移除此硬件及其維修內容，確定取消？';

  @override
  String get repairFinish => '維修完成';

  @override
  String get repairNoteText => '文字備註';

  @override
  String get repairNoteSave => '儲存備註';

  @override
  String get repairLendAdd => '增加借機';

  @override
  String get repairLendReplace => '替換另一台借機';

  @override
  String get repairLendTakeBack => '收回客人機器';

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
  String get repairPartsSelected => '已選零件';

  @override
  String get repairPartsAdd => '增加零件';

  @override
  String get repairPartsAddOther => '+ 加其他零件';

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
  String get repairAddHwRecognizing => '識別中…';

  @override
  String get repairAddHwSnRequired => '請輸入 SN';

  @override
  String get repairAddHwDuplicate => '此 SN 已在硬件清單中';

  @override
  String get repairAddHwModelNo => '設備型號';

  @override
  String get repairAddHwName => '設備名稱';

  @override
  String get repairAddHwSn => 'SN';

  @override
  String get repairAddHwRecord => '儲存到硬件清單';

  @override
  String get repairAddHwSeito => 'Seito 設備';

  @override
  String get repairSeitoQuestion => '是否需要收回借機？';

  @override
  String get repairSeitoRepairLend => '開始維修借機';

  @override
  String get repairSeitoTakeBack => '需要收回借機';

  @override
  String get detailFieldClientName => '客戶名稱';

  @override
  String get detailFieldShopName => '門店名稱';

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
  String get ordersTitle => '工單';

  @override
  String get ordersRecent10 => '最近 10 張維修單';

  @override
  String get ordersArriveAt => '到場時間';

  @override
  String get ordersLeftAt => '離場時間';

  @override
  String get ordersStaff => '負責員工';

  @override
  String get ordersSheetTitle => '維修單詳情';

  @override
  String get signPreviewTitle => '世通系統 - 臨時維修工作單';

  @override
  String get signPreviewReadonly => '以下內容確認無誤後，請客戶簽署';

  @override
  String signPreviewHardwareCount(String n) {
    return '維修硬件 $n 件';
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
  String get signTitle => '客戶簽署確認';

  @override
  String get signName => '負責人姓名';

  @override
  String get signRole => '崗位';

  @override
  String get signPadHint => '請在框內簽署';

  @override
  String get signClear => '清除重簽';

  @override
  String get signSubmit => '確認提交';

  @override
  String get signNeedName => '請填寫負責人姓名';

  @override
  String get signNeedSignature => '請客戶簽名';

  @override
  String get signOutOfRange => '目前位於店舖 100 米範圍外，無法進行客戶簽署提交';

  @override
  String get signLocating => '定位中…';

  @override
  String get signDoneTitle => '提交成功';

  @override
  String get signDoneMessage => '維修單已完成，回今日Call';

  @override
  String get dlvTitle => '發送維修單';

  @override
  String get dlvSendThis => '發送本次維修單';

  @override
  String get dlvPastSection => '發送以往維修單';

  @override
  String get dlvPastList => '選擇以往維修單';

  @override
  String get dlvQrTitle => '下載 QR Code';

  @override
  String dlvQrExpiresIn(int m, String s) {
    return '有效期 $m 分 $s 秒';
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
  String otpResendIn(Object sec) {
    return '$sec 秒后可重发';
  }

  @override
  String get loginUseMicrosoft => '使用 Microsoft 账户登录';

  @override
  String get otpChangeStaffCode => '更改員工編號';

  @override
  String get otpConflictTitle => '此工號已在其他裝置登入';

  @override
  String otpConflictBody(Object staffId) {
    return '工號 $staffId 目前已在其他裝置登入。繼續登入將使原裝置登出，是否繼續？';
  }

  @override
  String get otpForceLogin => '強制登入';

  @override
  String get otpSend => '发送验证码';

  @override
  String get otpStaffCodeInvalid => '请输入 1–7 位员工编号';

  @override
  String get otpStaffCodeHint => '请输入员工编号';

  @override
  String get loginUseOtp => '使用邮箱验证码登录';

  @override
  String get otpResend => '重发验证码';

  @override
  String get loginTagline => '維修服務管理平台';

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
  String get listFilterAll => '全部';

  @override
  String jobEventCreated(String jobNo) {
    return '新工单 $jobNo 已送达';
  }

  @override
  String jobEventUpdated(String jobNo) {
    return '工单 $jobNo 内容已变更';
  }

  @override
  String jobEventCancelled(String jobNo) {
    return '工单 $jobNo 已删除';
  }

  @override
  String jobEventReassigned(String jobNo) {
    return '工单 $jobNo 已转派给其他同事';
  }

  @override
  String jobEventCompleted(String jobNo) {
    return '工单 $jobNo 已完成';
  }

  @override
  String jobEventReopened(String jobNo) {
    return '工单 $jobNo 已重新开放';
  }

  @override
  String get btnLogout => '登出';

  @override
  String get btnBack => '返回';

  @override
  String get errorUnknown => '未知错误';

  @override
  String get errorNetwork => '网络不可用，请检查连接后重试。';

  @override
  String get errorUnsupportedMediaType => '只支持图片文件（PNG / JPG / WEBP / GIF）。';

  @override
  String get errorFileTooLarge => '文件超过 5MB，请压缩后再上传。';

  @override
  String get errorRateLimited => '操作过于频繁，请稍后再试。';

  @override
  String get errorForbidden => '没有权限执行此操作。';

  @override
  String get errorTimeout => '请求超时，请稍后重试。';

  @override
  String get errorOffline => '设备未联网，请开启网络后重试。';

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
  String get errorSessionOccupied => '此工号已在其他设备登录。';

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
  String get errorNotFound => 'SN / SR 单不存在。';

  @override
  String get errorNotImplemented => '此功能暂未开放。';

  @override
  String get amapPrivacyTitle => '位置信息授权';

  @override
  String get amapPrivacyBody =>
      '为提供工单距离计算与到店围栏校验，本应用会使用高德定位 SDK 获取您的设备位置信息。\n\n点击「确定」即表示您已阅读并同意高德《隐私权政策》，授权收集位置信息；点击「取消」则本次仅使用系统定位。';

  @override
  String get errorNoEmailBound => '此员工未绑定邮箱，请联系管理员。';

  @override
  String get errorOtpInvalid => '验证码错误，请重新输入。';

  @override
  String errorOtpInvalidAttempts(Object n) {
    return '验证码错误，还可再试 $n 次。';
  }

  @override
  String get errorOtpExpired => '验证码已过期或未申请，请重新获取。';

  @override
  String get errorOtpAttemptsExceeded => '错误次数过多，请重新获取验证码。';

  @override
  String get errorStaffNotFound => '找不到此员工编号，请检查后重试。';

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
  String get sessionExpired => '会话已过期，请重新登录。';

  @override
  String get sessionNote => '已成功保存的维修资料会保留，重新登录后同步最新状态。';

  @override
  String get sessionRelogin => '重新登录';

  @override
  String get tabHome => '主页';

  @override
  String get tabOrders => '工单';

  @override
  String get tabParts => '零件';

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
  String get jobOverdue => '已逾期';

  @override
  String get jobRemoved => '已移除';

  @override
  String jobBookingIn(int minutes) {
    return '$minutes 分钟后预约';
  }

  @override
  String get jobDetailTitle => '工单详情';

  @override
  String get detailReadOnly => '只读';

  @override
  String get detailGoNow => '我现在过去';

  @override
  String get detailGoConfirmTitle => '确认前往';

  @override
  String get detailGoConfirmMessage => '确认现在前往此工单？';

  @override
  String get detailGoConfirm => '确定前往';

  @override
  String get detailCancelDepart => '取消前往';

  @override
  String get detailConflictTitle => '预订时间提醒';

  @override
  String get detailConflictMessage => '您于 1 小时内有预订工单，确定仍要先前往此工单？';

  @override
  String get activeJobTitle => '已有进行中的工单';

  @override
  String get activeJobMessage => '您有一张正在进行的工单，完成或取消后才能开始本单。';

  @override
  String get activeJobGoTo => '前往该单';

  @override
  String get arrivalTitle => '到场确认';

  @override
  String get arrivalConfirm => '确认到达';

  @override
  String get arrivalImHere => '我已到场';

  @override
  String get arrivalCancelArrive => '取消到达';

  @override
  String get arrivalCancelArriveMessage => '确定取消到场？将退回前往中状态。';

  @override
  String get arrivalOutOfFence => '目前位于100米范围外';

  @override
  String get arrivalWithinFence => '已进入店铺100米范围内';

  @override
  String arrivalDistance(int m) {
    return '目前距离店铺 $m 米';
  }

  @override
  String arrivalDialogMessage(int m) {
    return '目前距离店铺 $m 米';
  }

  @override
  String get arrivalLocating => '定位中…';

  @override
  String get arrivalLowAccuracy => '定位精度不足，请移动到开阔位置后重试';

  @override
  String get arrivalGpsDenied => '无法取得定位，请检查定位权限与定位服务';

  @override
  String get mapUnavailable => '地图暂不可用';

  @override
  String get mapMarkerShop => '店铺';

  @override
  String get mapMarkerMe => '我的位置';

  @override
  String get arrivalOpenSettings => '去设置';

  @override
  String get arrivalArrived => '已到达';

  @override
  String get arrivalNoShopLocation => '门店暂无坐标，已跳过距离校验';

  @override
  String get arrivalDialogMessageNoCoords => '门店暂无坐标，确认以当前定位到场？';

  @override
  String get arrivalEnterShop => '进入店铺';

  @override
  String get shopTitle => '门店设备';

  @override
  String get shopOwnershipCustomer => '客户设备';

  @override
  String get shopOwnershipSeito => 'Seito 设备';

  @override
  String get shopWarrantyPartsAndLabour => '人工及零件';

  @override
  String get shopWarrantyLabourOnly => '只包人工';

  @override
  String get shopHardwareEmpty => '此门店暂无登记设备';

  @override
  String get shopSnTitle => '扫描 SN';

  @override
  String get shopSnHint => '扫描 Barcode / QR Code，或拍照识别、手动输入 SN';

  @override
  String get shopSnCameraUnavailable => '相机不可用，请改用下方手动输入 SN';

  @override
  String get shopSnInputHint => '输入 SN，例如 XD7R005035';

  @override
  String get shopSnRescan => '重扫';

  @override
  String get shopSnScanBarcode => '扫描条码';

  @override
  String get shopSnTapToScan => '点「扫描条码」对准标签';

  @override
  String get shopSnPhotoScan => '拍照识别';

  @override
  String get shopSnPhotoRecognizing => '识别中…';

  @override
  String get shopSnPhotoNotDetected => '未能识别条码，请凑近后再试或手动输入';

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
  String get shopRecordsTabField => '现场';

  @override
  String get shopRecordsTabRemote => '遥控';

  @override
  String get shopRecordsEmpty => '暂无记录';

  @override
  String get shopPartsTitle => '零件搜索';

  @override
  String get shopPartsHint => '输入中/英文零件名称或零件号';

  @override
  String get shopPartsLoadMore => '加载更多';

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
  String get shopPartsCompatible => '合用零件';

  @override
  String shopPartsModelFilter(String model) {
    return '适用型号：$model';
  }

  @override
  String get shopStartRepair => '开始维修';

  @override
  String get repairTitle => '维修';

  @override
  String get repairHardwareList => '已维修硬件清单';

  @override
  String get repairAddHardware => '+ 加入另一件硬件';

  @override
  String get repairStatusFinished => '已完成';

  @override
  String get repairStatusUnfinished => '未完成';

  @override
  String get repairFees => '特别费用';

  @override
  String get repairAddFee => '新增费用';

  @override
  String get repairFeeCatMaClient => '非保养客户费用';

  @override
  String get repairFeeCatMaTime => '非保养时间费用';

  @override
  String get repairFeeCatTransport => '运输费';

  @override
  String get repairFeeCatLoan => '借机费';

  @override
  String get repairFeeCatMisc => '其他';

  @override
  String get repairFeeAmount => '金额';

  @override
  String get repairDeliveryNoteNo => '送货单号码';

  @override
  String get repairSave => '保存';

  @override
  String get repairHwWorkTitle => '机器维修';

  @override
  String get repairPrevPage => '< 上一页';

  @override
  String get repairTabPhotos => '相片';

  @override
  String get repairTabProblem => '问题';

  @override
  String get repairTabLendOrParts => '借机或零件';

  @override
  String get repairPhotoCatMachine => '机器';

  @override
  String get repairPhotoCatBefore => '维修前';

  @override
  String get repairPhotoCatAfter => '维修后';

  @override
  String get repairPhotoCatNote => '备注';

  @override
  String get repairPhotoRequired => '*必需输入';

  @override
  String get repairPhotoAddTitle => '新增照片';

  @override
  String get repairPhotoOnlyHint => '仅支持照片';

  @override
  String get repairPhotoCamera => '相机拍照';

  @override
  String get repairPhotoGallery => '从相册读取';

  @override
  String get repairPhotoCloseHint => '请凑近条码，让条码占满取景框';

  @override
  String get repairPhotoDeleteTitle => '确定删除此照片？';

  @override
  String get repairPhotoDeleteMessage => '删除后照片将从此项目移除';

  @override
  String get repairPhotoDeleteConfirm => '确定删除';

  @override
  String get repairCancelRepair => '取消维修';

  @override
  String get repairCancelRepairMessage => '将移除此硬件及其维修内容，确定取消？';

  @override
  String get repairFinish => '维修完成';

  @override
  String get repairNoteText => '文字备注';

  @override
  String get repairNoteSave => '保存备注';

  @override
  String get repairLendAdd => '增加借机';

  @override
  String get repairLendReplace => '替换另一台借机';

  @override
  String get repairLendTakeBack => '收回客人机器';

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
  String get repairPartsSelected => '已选零件';

  @override
  String get repairPartsAdd => '增加零件';

  @override
  String get repairPartsAddOther => '+ 加其他零件';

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
  String get repairAddHwRecognizing => '识别中…';

  @override
  String get repairAddHwSnRequired => '请输入 SN';

  @override
  String get repairAddHwDuplicate => '此 SN 已在硬件清单中';

  @override
  String get repairAddHwModelNo => '设备型号';

  @override
  String get repairAddHwName => '设备名称';

  @override
  String get repairAddHwSn => 'SN';

  @override
  String get repairAddHwRecord => '保存到硬件清单';

  @override
  String get repairAddHwSeito => 'Seito 设备';

  @override
  String get repairSeitoQuestion => '是否需要收回借机？';

  @override
  String get repairSeitoRepairLend => '开始维修借机';

  @override
  String get repairSeitoTakeBack => '需要收回借机';

  @override
  String get detailFieldClientName => '客户名称';

  @override
  String get detailFieldShopName => '门店名称';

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
  String get ordersTitle => '工单';

  @override
  String get ordersRecent10 => '最近 10 张维修单';

  @override
  String get ordersArriveAt => '到场时间';

  @override
  String get ordersLeftAt => '离场时间';

  @override
  String get ordersStaff => '负责员工';

  @override
  String get ordersSheetTitle => '维修单详情';

  @override
  String get signPreviewTitle => '世通系统 - 临时维修工作单';

  @override
  String get signPreviewReadonly => '以下内容确认无误后，请客户签署';

  @override
  String signPreviewHardwareCount(String n) {
    return '维修硬件 $n 件';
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
  String get signTitle => '客户签署确认';

  @override
  String get signName => '负责人姓名';

  @override
  String get signRole => '岗位';

  @override
  String get signPadHint => '请在框内签署';

  @override
  String get signClear => '清除重签';

  @override
  String get signSubmit => '确认提交';

  @override
  String get signNeedName => '请填写负责人姓名';

  @override
  String get signNeedSignature => '请客户签名';

  @override
  String get signOutOfRange => '目前位于店铺 100 米范围外，无法进行客户签署提交';

  @override
  String get signLocating => '定位中…';

  @override
  String get signDoneTitle => '提交成功';

  @override
  String get signDoneMessage => '维修单已完成，回今日Call';

  @override
  String get dlvTitle => '发送维修单';

  @override
  String get dlvSendThis => '发送本次维修单';

  @override
  String get dlvPastSection => '发送以往维修单';

  @override
  String get dlvPastList => '选择以往维修单';

  @override
  String get dlvQrTitle => '下载 QR Code';

  @override
  String dlvQrExpiresIn(int m, String s) {
    return '有效期 $m 分 $s 秒';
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
  String otpResendIn(Object sec) {
    return '$sec 秒后可重发';
  }

  @override
  String get loginUseMicrosoft => '使用 Microsoft 账户登录';

  @override
  String get otpChangeStaffCode => '更改员工编号';

  @override
  String get otpConflictTitle => '此工号已在其他设备登录';

  @override
  String otpConflictBody(Object staffId) {
    return '工号 $staffId 目前已在其他设备登录。继续登录将使原设备登出，是否继续？';
  }

  @override
  String get otpForceLogin => '强制登录';

  @override
  String get otpSend => '发送验证码';

  @override
  String get otpStaffCodeInvalid => '请输入 1–7 位员工编号';

  @override
  String get otpStaffCodeHint => '请输入员工编号';

  @override
  String get loginUseOtp => '使用邮箱验证码登录';

  @override
  String get otpResend => '重发验证码';

  @override
  String get loginTagline => '维修服务管理平台';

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
  String get listFilterAll => '全部';

  @override
  String jobEventCreated(String jobNo) {
    return '新工單 $jobNo 已送達';
  }

  @override
  String jobEventUpdated(String jobNo) {
    return '工單 $jobNo 內容已變更';
  }

  @override
  String jobEventCancelled(String jobNo) {
    return '工單 $jobNo 已刪除';
  }

  @override
  String jobEventReassigned(String jobNo) {
    return '工單 $jobNo 已轉派給其他同事';
  }

  @override
  String jobEventCompleted(String jobNo) {
    return '工單 $jobNo 已完成';
  }

  @override
  String jobEventReopened(String jobNo) {
    return '工單 $jobNo 已重新開放';
  }

  @override
  String get btnLogout => '登出';

  @override
  String get btnBack => '返回';

  @override
  String get errorUnknown => '未知錯誤';

  @override
  String get errorNetwork => '網絡不可用，請檢查連線後重試。';

  @override
  String get errorUnsupportedMediaType => '只支援圖片檔（PNG / JPG / WEBP / GIF）。';

  @override
  String get errorFileTooLarge => '檔案超過 5MB，請壓縮後再上傳。';

  @override
  String get errorRateLimited => '操作過於頻繁，請稍後再試。';

  @override
  String get errorForbidden => '沒有權限執行此操作。';

  @override
  String get errorTimeout => '請求逾時，請稍後重試。';

  @override
  String get errorOffline => '裝置未連線，請開啟網絡後重試。';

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
  String get errorSessionOccupied => '此工號已在其他裝置登入。';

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
  String get errorNotFound => 'SN / SR 單不存在。';

  @override
  String get errorNotImplemented => '此功能暫未開放。';

  @override
  String get amapPrivacyTitle => '位置資訊授權';

  @override
  String get amapPrivacyBody =>
      '為提供工單距離計算與到店圍欄校驗，本應用會使用高德定位 SDK 獲取您的裝置位置資訊。\n\n點擊「確定」即表示您已閱讀並同意高德《隱私權政策》，授權收集位置資訊；點擊「取消」則本次僅使用系統定位。';

  @override
  String get errorNoEmailBound => '此員工未綁定電郵，請聯絡管理員。';

  @override
  String get errorOtpInvalid => '驗證碼錯誤，請重新輸入。';

  @override
  String errorOtpInvalidAttempts(Object n) {
    return '驗證碼錯誤，還可再試 $n 次。';
  }

  @override
  String get errorOtpExpired => '驗證碼已過期或未申請，請重新獲取。';

  @override
  String get errorOtpAttemptsExceeded => '錯誤次數過多，請重新獲取驗證碼。';

  @override
  String get errorStaffNotFound => '找不到此員工編號，請檢查後重試。';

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
  String get sessionExpired => '工作階段已過期，請重新登入。';

  @override
  String get sessionNote => '已成功儲存的維修資料會保留，重新登入後同步最新狀態。';

  @override
  String get sessionRelogin => '重新登入';

  @override
  String get tabHome => '主頁';

  @override
  String get tabOrders => '工單';

  @override
  String get tabParts => '零件';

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
  String get jobOverdue => '已逾期';

  @override
  String get jobRemoved => '已移除';

  @override
  String jobBookingIn(int minutes) {
    return '$minutes 分鐘後預約';
  }

  @override
  String get jobDetailTitle => '工單詳情';

  @override
  String get detailReadOnly => '唯讀';

  @override
  String get detailGoNow => '我現在過去';

  @override
  String get detailGoConfirmTitle => '確認前往';

  @override
  String get detailGoConfirmMessage => '確認現在前往此工單？';

  @override
  String get detailGoConfirm => '確定前往';

  @override
  String get detailCancelDepart => '取消前往';

  @override
  String get detailConflictTitle => '預訂時間提醒';

  @override
  String get detailConflictMessage => '您於 1 小時內有預訂工單，確定仍要先前往此工單？';

  @override
  String get activeJobTitle => '已有進行中的工單';

  @override
  String get activeJobMessage => '您有一張正在進行的工單，完成或取消後才能開始本單。';

  @override
  String get activeJobGoTo => '前往該單';

  @override
  String get arrivalTitle => '到場確認';

  @override
  String get arrivalConfirm => '確認到達';

  @override
  String get arrivalImHere => '我已到場';

  @override
  String get arrivalCancelArrive => '取消到達';

  @override
  String get arrivalCancelArriveMessage => '確定取消到場？將退回前往中狀態。';

  @override
  String get arrivalOutOfFence => '目前位於100米範圍外';

  @override
  String get arrivalWithinFence => '已進入店舖100米範圍內';

  @override
  String arrivalDistance(int m) {
    return '目前距離店舖 $m 米';
  }

  @override
  String arrivalDialogMessage(int m) {
    return '目前距離店舖 $m 米';
  }

  @override
  String get arrivalLocating => '定位中…';

  @override
  String get arrivalLowAccuracy => '定位精度不足，請移動到開闊位置後重試';

  @override
  String get arrivalGpsDenied => '無法取得定位，請檢查定位權限與定位服務';

  @override
  String get mapUnavailable => '地圖暫不可用';

  @override
  String get mapMarkerShop => '店舖';

  @override
  String get mapMarkerMe => '我的位置';

  @override
  String get arrivalOpenSettings => '去設定';

  @override
  String get arrivalArrived => '已到達';

  @override
  String get arrivalNoShopLocation => '門店暫無座標，已略過距離校驗';

  @override
  String get arrivalDialogMessageNoCoords => '門店暫無座標，確認以當前定位到場？';

  @override
  String get arrivalEnterShop => '進入店舖';

  @override
  String get shopTitle => '門店設備';

  @override
  String get shopOwnershipCustomer => '客戶設備';

  @override
  String get shopOwnershipSeito => 'Seito 設備';

  @override
  String get shopWarrantyPartsAndLabour => '人工及零件';

  @override
  String get shopWarrantyLabourOnly => '只包人工';

  @override
  String get shopHardwareEmpty => '此門店暫無登記設備';

  @override
  String get shopSnTitle => '掃描 SN';

  @override
  String get shopSnHint => '掃描 Barcode / QR Code，或拍照識別、手動輸入 SN';

  @override
  String get shopSnCameraUnavailable => '相機不可用，請改用下方手動輸入 SN';

  @override
  String get shopSnInputHint => '輸入 SN，例如 XD7R005035';

  @override
  String get shopSnRescan => '重掃';

  @override
  String get shopSnScanBarcode => '掃描條碼';

  @override
  String get shopSnTapToScan => '點「掃描條碼」對準標籤';

  @override
  String get shopSnPhotoScan => '拍照識別';

  @override
  String get shopSnPhotoRecognizing => '識別中…';

  @override
  String get shopSnPhotoNotDetected => '未能識別條碼，請湊近後再試或手動輸入';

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
  String get shopRecordsTabField => '現場';

  @override
  String get shopRecordsTabRemote => '遙控';

  @override
  String get shopRecordsEmpty => '暫無記錄';

  @override
  String get shopPartsTitle => '零件搜索';

  @override
  String get shopPartsHint => '輸入中/英文零件名稱或零件號';

  @override
  String get shopPartsLoadMore => '載入更多';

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
  String get shopPartsCompatible => '合用零件';

  @override
  String shopPartsModelFilter(String model) {
    return '適用型號：$model';
  }

  @override
  String get shopStartRepair => '開始維修';

  @override
  String get repairTitle => '維修';

  @override
  String get repairHardwareList => '已維修硬件清單';

  @override
  String get repairAddHardware => '+ 加入另一件硬件';

  @override
  String get repairStatusFinished => '已完成';

  @override
  String get repairStatusUnfinished => '未完成';

  @override
  String get repairFees => '特別費用';

  @override
  String get repairAddFee => '新增費用';

  @override
  String get repairFeeCatMaClient => '非保養客戶費用';

  @override
  String get repairFeeCatMaTime => '非保養時間費用';

  @override
  String get repairFeeCatTransport => '運輸費';

  @override
  String get repairFeeCatLoan => '借機費';

  @override
  String get repairFeeCatMisc => '其他';

  @override
  String get repairFeeAmount => '金額';

  @override
  String get repairDeliveryNoteNo => '送貨單號碼';

  @override
  String get repairSave => '儲存';

  @override
  String get repairHwWorkTitle => '機器維修';

  @override
  String get repairPrevPage => '< 上一頁';

  @override
  String get repairTabPhotos => '相片';

  @override
  String get repairTabProblem => '問題';

  @override
  String get repairTabLendOrParts => '借機或零件';

  @override
  String get repairPhotoCatMachine => '機器';

  @override
  String get repairPhotoCatBefore => '維修前';

  @override
  String get repairPhotoCatAfter => '維修後';

  @override
  String get repairPhotoCatNote => '備註';

  @override
  String get repairPhotoRequired => '*必需輸入';

  @override
  String get repairPhotoAddTitle => '新增相片';

  @override
  String get repairPhotoOnlyHint => '只支援相片';

  @override
  String get repairPhotoCamera => '相機拍照';

  @override
  String get repairPhotoGallery => '從相簿讀取';

  @override
  String get repairPhotoCloseHint => '請湊近條碼，讓條碼佔滿取景框';

  @override
  String get repairPhotoDeleteTitle => '確定刪除此相片？';

  @override
  String get repairPhotoDeleteMessage => '刪除後相片將從此項目移除';

  @override
  String get repairPhotoDeleteConfirm => '確定刪除';

  @override
  String get repairCancelRepair => '取消維修';

  @override
  String get repairCancelRepairMessage => '將移除此硬件及其維修內容，確定取消？';

  @override
  String get repairFinish => '維修完成';

  @override
  String get repairNoteText => '文字備註';

  @override
  String get repairNoteSave => '儲存備註';

  @override
  String get repairLendAdd => '增加借機';

  @override
  String get repairLendReplace => '替換另一台借機';

  @override
  String get repairLendTakeBack => '收回客人機器';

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
  String get repairPartsSelected => '已選零件';

  @override
  String get repairPartsAdd => '增加零件';

  @override
  String get repairPartsAddOther => '+ 加其他零件';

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
  String get repairAddHwRecognizing => '識別中…';

  @override
  String get repairAddHwSnRequired => '請輸入 SN';

  @override
  String get repairAddHwDuplicate => '此 SN 已在硬件清單中';

  @override
  String get repairAddHwModelNo => '設備型號';

  @override
  String get repairAddHwName => '設備名稱';

  @override
  String get repairAddHwSn => 'SN';

  @override
  String get repairAddHwRecord => '儲存到硬件清單';

  @override
  String get repairAddHwSeito => 'Seito 設備';

  @override
  String get repairSeitoQuestion => '是否需要收回借機？';

  @override
  String get repairSeitoRepairLend => '開始維修借機';

  @override
  String get repairSeitoTakeBack => '需要收回借機';

  @override
  String get detailFieldClientName => '客戶名稱';

  @override
  String get detailFieldShopName => '門店名稱';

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
  String get ordersTitle => '工單';

  @override
  String get ordersRecent10 => '最近 10 張維修單';

  @override
  String get ordersArriveAt => '到場時間';

  @override
  String get ordersLeftAt => '離場時間';

  @override
  String get ordersStaff => '負責員工';

  @override
  String get ordersSheetTitle => '維修單詳情';

  @override
  String get signPreviewTitle => '世通系統 - 臨時維修工作單';

  @override
  String get signPreviewReadonly => '以下內容確認無誤後，請客戶簽署';

  @override
  String signPreviewHardwareCount(String n) {
    return '維修硬件 $n 件';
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
  String get signTitle => '客戶簽署確認';

  @override
  String get signName => '負責人姓名';

  @override
  String get signRole => '崗位';

  @override
  String get signPadHint => '請在框內簽署';

  @override
  String get signClear => '清除重簽';

  @override
  String get signSubmit => '確認提交';

  @override
  String get signNeedName => '請填寫負責人姓名';

  @override
  String get signNeedSignature => '請客戶簽名';

  @override
  String get signOutOfRange => '目前位於店舖 100 米範圍外，無法進行客戶簽署提交';

  @override
  String get signLocating => '定位中…';

  @override
  String get signDoneTitle => '提交成功';

  @override
  String get signDoneMessage => '維修單已完成，回今日Call';

  @override
  String get dlvTitle => '發送維修單';

  @override
  String get dlvSendThis => '發送本次維修單';

  @override
  String get dlvPastSection => '發送以往維修單';

  @override
  String get dlvPastList => '選擇以往維修單';

  @override
  String get dlvQrTitle => '下載 QR Code';

  @override
  String dlvQrExpiresIn(int m, String s) {
    return '有效期 $m 分 $s 秒';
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
  String otpResendIn(Object sec) {
    return '$sec 秒後可重發';
  }

  @override
  String get loginUseMicrosoft => '使用 Microsoft 帳戶登入';

  @override
  String get otpChangeStaffCode => '更改員工編號';

  @override
  String get otpConflictTitle => '此工號已在其他裝置登入';

  @override
  String otpConflictBody(Object staffId) {
    return '工號 $staffId 目前已在其他裝置登入。繼續登入將使原裝置登出，是否繼續？';
  }

  @override
  String get otpForceLogin => '強制登入';

  @override
  String get otpSend => '發送驗證碼';

  @override
  String get otpStaffCodeInvalid => '請輸入 1–7 位員工編號';

  @override
  String get otpStaffCodeHint => '請輸入員工編號';

  @override
  String get loginUseOtp => '使用電郵驗證碼登入';

  @override
  String get otpResend => '重發驗證碼';

  @override
  String get loginTagline => '維修服務管理平台';

  @override
  String get otpLoginTitle => '電郵驗證碼登入';
}
