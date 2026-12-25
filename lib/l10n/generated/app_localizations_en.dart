// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Seito Licence';

  @override
  String get appSubtitle => 'Repair Service Management Platform';

  @override
  String get langTitle => 'Language / 語言 / 语言';

  @override
  String get langEn => 'English';

  @override
  String get langZhTw => '繁體中文';

  @override
  String get langZhCn => '简体中文';

  @override
  String get themeToggle => 'Toggle dark / light mode';

  @override
  String get themeTitle => 'Theme / 主題 / 主题';

  @override
  String get todayJobsDateFmt => 'EEE, MMM d, yyyy';

  @override
  String get btnConfirm => 'Confirm';

  @override
  String get btnCancel => 'Cancel';

  @override
  String get btnRetry => 'Retry';

  @override
  String get btnSync => 'Sync';

  @override
  String get listFilterAll => 'All';

  @override
  String jobEventCreated(String jobNo) {
    return 'New job $jobNo received';
  }

  @override
  String jobEventUpdated(String jobNo) {
    return 'Job $jobNo updated';
  }

  @override
  String jobEventCancelled(String jobNo) {
    return 'Job $jobNo cancelled';
  }

  @override
  String jobEventReassigned(String jobNo) {
    return 'Job $jobNo reassigned to another staff';
  }

  @override
  String jobEventCompleted(String jobNo) {
    return 'Job $jobNo completed';
  }

  @override
  String jobEventReopened(String jobNo) {
    return 'Job $jobNo reopened';
  }

  @override
  String get btnLogout => 'Sign out';

  @override
  String get btnBack => 'Back';

  @override
  String get errorUnknown => 'Unknown error';

  @override
  String get errorNetwork =>
      'Network unavailable. Please check your connection and retry.';

  @override
  String get errorUnsupportedMediaType =>
      'Only image files (PNG / JPG / WEBP / GIF) are supported.';

  @override
  String get errorFileTooLarge => 'File exceeds 5 MB. Compress it and retry.';

  @override
  String get errorRateLimited => 'Too many requests. Please try again later.';

  @override
  String get errorForbidden => 'You do not have permission to do that.';

  @override
  String get errorTimeout => 'The request timed out. Please try again.';

  @override
  String get errorOffline =>
      'Your device is offline. Turn on networking and retry.';

  @override
  String get errorUnauthorized => 'Session expired. Please sign in again.';

  @override
  String get errorServer => 'Server error. Please try again later.';

  @override
  String get errorPhotoRequired =>
      'Take the Machine and After-repair photos first (at least one each)';

  @override
  String get errorBadRequest => 'Invalid request. Please try again.';

  @override
  String get errorSessionRevoked =>
      'This account signed in on another device. Please sign in again.';

  @override
  String get errorSessionExpired => 'Session expired. Please sign in again.';

  @override
  String get errorSessionOccupied =>
      'This staff ID is signed in on another device.';

  @override
  String get errorGeofenceReject => 'You are not within 100m of the shop.';

  @override
  String get errorJobReassigned =>
      'This job has been reassigned to another technician.';

  @override
  String get errorJobNotFound => 'Job not found.';

  @override
  String get errorIllegalTransition =>
      'This action is not allowed in the current status.';

  @override
  String get errorIdempotentConflict =>
      'Data conflict. Please refresh and try again.';

  @override
  String get errorNotFound => 'SN / SR record not found.';

  @override
  String get errorNotImplemented => 'This feature is not available yet.';

  @override
  String get amapPrivacyTitle => 'Location Authorization';

  @override
  String get amapPrivacyBody =>
      'To provide job distance calculation and on-site geofence checks, this app uses the AMap (AutoNavi) Location SDK to obtain your device location.\n\nTap OK to agree to the AMap Privacy Policy and authorize location collection; tap Cancel to use system location only.';

  @override
  String get errorNoEmailBound =>
      'This staff account has no bound email. Please contact your administrator.';

  @override
  String get errorOtpInvalid => 'Incorrect code. Please check and try again.';

  @override
  String errorOtpInvalidAttempts(Object n) {
    return 'Incorrect code. $n attempt(s) remaining.';
  }

  @override
  String get errorOtpExpired =>
      'The code has expired or was not requested. Please request a new one.';

  @override
  String get errorOtpAttemptsExceeded =>
      'Too many incorrect attempts. Please request a new code.';

  @override
  String get errorStaffNotFound =>
      'Staff ID not found. Please check and retry.';

  @override
  String errorUnknownWithCode(String code) {
    return 'Something went wrong. Please try again later. ($code)';
  }

  @override
  String get loginSubmit => 'Sign in with Microsoft account';

  @override
  String get loginHint => 'Please use your company Microsoft account';

  @override
  String get loginFooter =>
      'Seito Licence — Repair Service Management Platform';

  @override
  String get sessionTitle => 'Session expired';

  @override
  String get sessionKicked =>
      'One account per device only. A new device has signed in, so this device\'s session is no longer valid.';

  @override
  String get sessionExpired =>
      'Your session has expired. Please sign in again.';

  @override
  String get sessionNote =>
      'Saved repair data is kept and will sync after you sign in again.';

  @override
  String get sessionRelogin => 'Sign in again';

  @override
  String get tabHome => 'Home';

  @override
  String get tabOrders => 'Orders';

  @override
  String get tabParts => 'Parts';

  @override
  String listTitle(String date) {
    return '$date Work List';
  }

  @override
  String listUpdatedAt(String time) {
    return 'Updated $time';
  }

  @override
  String get listSyncConfirm => 'Refresh work list?';

  @override
  String listPendingCount(int count) {
    return 'Pending $count';
  }

  @override
  String listCompletedCount(int count) {
    return 'Done $count';
  }

  @override
  String get listEmpty => 'No jobs today';

  @override
  String listPendingSync(int count) {
    return '$count pending upload';
  }

  @override
  String get jobExpectedArrive => 'Expected arrive:';

  @override
  String jobCreatedAt(String time) {
    return 'Job create time $time';
  }

  @override
  String jobDistanceM(int m) {
    return '$m m away';
  }

  @override
  String jobDistanceKm(String km) {
    return '$km km away';
  }

  @override
  String get jobEnRoute => 'En route';

  @override
  String get jobCompleted => 'Completed';

  @override
  String get jobCatUrgent => 'Urgent';

  @override
  String get jobCatBookedToday => 'Booked';

  @override
  String get jobCatNoMa => 'No MA';

  @override
  String get jobCatBookedFuture => 'Booked later';

  @override
  String get jobCatNormal => 'Normal';

  @override
  String get jobOverdue => 'Overdue';

  @override
  String get jobRemoved => 'Removed';

  @override
  String jobBookingIn(int minutes) {
    return 'Booking in $minutes min';
  }

  @override
  String get jobDetailTitle => 'Job detail';

  @override
  String get detailReadOnly => 'READ ONLY';

  @override
  String get detailGoNow => 'I\'m heading there now';

  @override
  String get detailGoConfirmTitle => 'Confirm departure';

  @override
  String get detailGoConfirmMessage => 'Head to this job now?';

  @override
  String get detailGoConfirm => 'Confirm & Go';

  @override
  String get detailCancelDepart => 'Cancel departure';

  @override
  String get detailConflictTitle => 'Upcoming booking';

  @override
  String get detailConflictMessage =>
      'You have a booking within 1 hour. Still head to this job first?';

  @override
  String get activeJobTitle => 'Job in progress';

  @override
  String get activeJobMessage =>
      'You have a job in progress — finish or cancel it before starting this one.';

  @override
  String get activeJobGoTo => 'Open that job';

  @override
  String get arrivalTitle => 'Arrival check-in';

  @override
  String get arrivalConfirm => 'Confirm arrival';

  @override
  String get arrivalImHere => 'I\'m Here';

  @override
  String get arrivalCancelArrive => 'Cancel arrival';

  @override
  String get arrivalCancelArriveMessage =>
      'Cancel your on-site check-in and return to en-route?';

  @override
  String get arrivalOutOfFence => 'Currently outside the 100m range';

  @override
  String get arrivalWithinFence => 'Within 100m of the shop';

  @override
  String arrivalDistance(int m) {
    return 'Currently ${m}m from the shop';
  }

  @override
  String arrivalDialogMessage(int m) {
    return 'You are $m m from the shop';
  }

  @override
  String get arrivalLocating => 'Locating…';

  @override
  String get arrivalLowAccuracy =>
      'GPS accuracy too low — move to an open area';

  @override
  String get arrivalGpsDenied =>
      'Location unavailable — check permission & service';

  @override
  String get mapUnavailable => 'Map unavailable';

  @override
  String get mapMarkerShop => 'Shop';

  @override
  String get mapMarkerMe => 'My location';

  @override
  String get arrivalOpenSettings => 'Open settings';

  @override
  String get arrivalArrived => 'Arrived';

  @override
  String get arrivalNoShopLocation =>
      'No shop coordinates — distance check skipped';

  @override
  String get arrivalDialogMessageNoCoords =>
      'Shop coordinates unavailable — confirm arrival with current location?';

  @override
  String get arrivalEnterShop => 'Enter shop';

  @override
  String get shopTitle => 'Shop hardware';

  @override
  String get shopOwnershipCustomer => 'Customer device';

  @override
  String get shopOwnershipSeito => 'Seito Equipment';

  @override
  String get shopWarrantyPartsAndLabour => 'Parts & labour';

  @override
  String get shopWarrantyLabourOnly => 'Labour only';

  @override
  String get shopHardwareEmpty => 'No registered devices at this shop';

  @override
  String get shopSnTitle => 'Scan SN';

  @override
  String get shopSnHint =>
      'Scan a Barcode / QR Code, photo-scan or enter the SN manually';

  @override
  String get shopSnCameraUnavailable =>
      'Camera unavailable — enter the SN manually below';

  @override
  String get shopSnInputHint => 'Enter SN, e.g. XD7R005035';

  @override
  String get shopSnRescan => 'Rescan';

  @override
  String get shopSnScanBarcode => 'Scan barcode';

  @override
  String get shopSnTapToScan => 'Tap \"Scan barcode\" and aim at the label';

  @override
  String get shopSnPhotoScan => 'Photo scan';

  @override
  String get shopSnPhotoRecognizing => 'Recognizing…';

  @override
  String get shopSnPhotoNotDetected =>
      'Barcode not detected — move closer or enter the SN manually';

  @override
  String get shopSnResults => 'Recent repair records';

  @override
  String get shopSnNotFound => 'No repair records found for this SN';

  @override
  String get shopRecordTitle => 'Repair record';

  @override
  String get shopRecordFieldModel => 'Model';

  @override
  String get shopRecordFieldSn => 'SN';

  @override
  String get shopRecordFieldProblem => 'Problem';

  @override
  String get shopRecordFieldProblemSet => 'Problem set';

  @override
  String get shopRecordFieldProblemCause => 'Problem cause';

  @override
  String get shopRecordFieldSolution => 'Solution';

  @override
  String get shopRecordFieldRemark => 'Remark';

  @override
  String get shopRecordViewRecords => 'View repair records';

  @override
  String get shopRecordsTitle => 'Repair records';

  @override
  String get shopRecordsTabField => 'On-site';

  @override
  String get shopRecordsTabRemote => 'Remote';

  @override
  String get shopRecordsEmpty => 'No records';

  @override
  String get shopPartsTitle => 'Parts search';

  @override
  String get shopPartsHint => 'Search by Chinese / English name or part no.';

  @override
  String get shopPartsLoadMore => 'Load more';

  @override
  String shopPartsMinStock(String n) {
    return 'Min. stock $n';
  }

  @override
  String shopPartsPrice(String price) {
    return 'Price \$$price';
  }

  @override
  String get shopPartsEmpty => 'No matching parts';

  @override
  String get shopPartsCompatible => 'Compatible parts';

  @override
  String shopPartsModelFilter(String model) {
    return 'For model: $model';
  }

  @override
  String get shopStartRepair => 'Start repair';

  @override
  String get repairTitle => 'Repair';

  @override
  String get repairHardwareList => 'Hardware under repair';

  @override
  String get repairAddHardware => '+ Add another hardware';

  @override
  String get repairStatusFinished => 'Done';

  @override
  String get repairStatusUnfinished => 'Pending';

  @override
  String get repairFees => 'Special fees';

  @override
  String get repairAddFee => 'Add fee';

  @override
  String get repairFeeCatMaClient => 'Non-MA client fee';

  @override
  String get repairFeeCatMaTime => 'Non-MA time fee';

  @override
  String get repairFeeCatTransport => 'Transport';

  @override
  String get repairFeeCatLoan => 'Loan fee';

  @override
  String get repairFeeCatMisc => 'Other';

  @override
  String get repairFeeAmount => 'Amount';

  @override
  String get repairDeliveryNoteNo => 'Delivery note no.';

  @override
  String get repairSave => 'Save';

  @override
  String get repairHwWorkTitle => 'Machine repair';

  @override
  String get repairPrevPage => '< Back';

  @override
  String get repairTabPhotos => 'Photos';

  @override
  String get repairTabProblem => 'Problem';

  @override
  String get repairTabLendOrParts => 'Lend / Parts';

  @override
  String get repairPhotoCatMachine => 'Machine';

  @override
  String get repairPhotoCatBefore => 'Before';

  @override
  String get repairPhotoCatAfter => 'After';

  @override
  String get repairPhotoCatNote => 'Note';

  @override
  String get repairPhotoRequired => '*required';

  @override
  String get repairPhotoAddTitle => 'Add photo';

  @override
  String get repairPhotoOnlyHint => 'Photos only';

  @override
  String get repairPhotoCamera => 'Take photo';

  @override
  String get repairPhotoGallery => 'Pick from gallery';

  @override
  String get repairPhotoCloseHint =>
      'Move closer — fill the viewfinder with the barcode';

  @override
  String get repairPhotoDeleteTitle => 'Delete this photo?';

  @override
  String get repairPhotoDeleteMessage =>
      'The photo will be removed from this item.';

  @override
  String get repairPhotoDeleteConfirm => 'Delete';

  @override
  String get repairCancelRepair => 'Cancel repair';

  @override
  String get repairCancelRepairMessage =>
      'This hardware and its repair content will be removed. Continue?';

  @override
  String get repairFinish => 'Finish repair';

  @override
  String get repairNoteText => 'Text note';

  @override
  String get repairNoteSave => 'Save note';

  @override
  String get repairLendAdd => 'Add lend';

  @override
  String get repairLendReplace => 'Swap lend unit';

  @override
  String get repairLendTakeBack => 'Take back customer unit';

  @override
  String get repairLendLentAt => 'Lent on';

  @override
  String get repairLendExpectedReturn => 'Expected return';

  @override
  String get repairLendStatus => 'Status';

  @override
  String get repairLendReturned => 'Returned';

  @override
  String get repairLendLending => 'On loan';

  @override
  String get repairLendEmpty => 'No lend records';

  @override
  String get repairPartsSelected => 'Selected parts';

  @override
  String get repairPartsAdd => 'Add part';

  @override
  String get repairPartsAddOther => '+ Add another part';

  @override
  String get repairPartsRemove => 'Remove part';

  @override
  String get repairPartsPickTitle => 'Pick a part';

  @override
  String repairPartsQty(String n) {
    return 'Qty $n';
  }

  @override
  String get repairAddHwTitle => 'Add hardware';

  @override
  String get repairAddHwHint =>
      'Take or pick a Barcode photo — SN is detected automatically';

  @override
  String get repairAddHwSnDetected => 'SN detected';

  @override
  String get repairAddHwNotDetected =>
      'Barcode not detected — enter the SN manually';

  @override
  String get repairAddHwRecognizing => 'Recognizing…';

  @override
  String get repairAddHwSnRequired => 'Enter the SN';

  @override
  String get repairAddHwDuplicate => 'This SN is already in the hardware list';

  @override
  String get repairAddHwModelNo => 'Model no.';

  @override
  String get repairAddHwName => 'Device name';

  @override
  String get repairAddHwSn => 'SN';

  @override
  String get repairAddHwRecord => 'Save to hardware list';

  @override
  String get repairAddHwSeito => 'Seito Equipment';

  @override
  String get repairSeitoQuestion => 'Take back the lend unit?';

  @override
  String get repairSeitoRepairLend => 'Repair lend unit';

  @override
  String get repairSeitoTakeBack => 'Take back lend';

  @override
  String get detailFieldClientName => 'Client Name';

  @override
  String get detailFieldShopName => 'Shop Name';

  @override
  String get detailFieldAddress => 'Shop Address';

  @override
  String get detailFieldContact => 'Contact / Tel';

  @override
  String get detailFieldOrderTime => 'Order Time';

  @override
  String get detailFieldProblem => 'Reported Problem';

  @override
  String get detailFieldWarranty => 'Warranty Type';

  @override
  String get detailFieldRepairNote => 'Repair Note';

  @override
  String get detailFieldServiceTime => 'Service Time';

  @override
  String get ordersEmpty => 'No completed orders yet';

  @override
  String get ordersTitle => 'Orders';

  @override
  String get ordersRecent10 => 'Last 10 service sheets';

  @override
  String get ordersArriveAt => 'Arrived';

  @override
  String get ordersLeftAt => 'Left';

  @override
  String get ordersStaff => 'Staff';

  @override
  String get ordersSheetTitle => 'Service sheet';

  @override
  String get signPreviewTitle => 'Seito System - Interim Service Sheet';

  @override
  String get signPreviewReadonly =>
      'Please confirm the details, then proceed to signing';

  @override
  String signPreviewHardwareCount(String n) {
    return '$n hardware item(s)';
  }

  @override
  String get signPreviewFees => 'Special fees';

  @override
  String signPreviewFeeTotal(String total) {
    return 'Total \$$total';
  }

  @override
  String get signPreviewBack => 'Back to edit';

  @override
  String get signPreviewNext => 'Go to signing';

  @override
  String get signTitle => 'Customer sign-off';

  @override
  String get signName => 'Contact name';

  @override
  String get signRole => 'Position';

  @override
  String get signPadHint => 'Sign inside the box';

  @override
  String get signClear => 'Clear & re-sign';

  @override
  String get signSubmit => 'Confirm & submit';

  @override
  String get signNeedName => 'Please fill in the contact name';

  @override
  String get signNeedSignature => 'Customer signature required';

  @override
  String get signOutOfRange =>
      'Outside the 100 m shop range — customer sign-off cannot be submitted';

  @override
  String get signLocating => 'Locating…';

  @override
  String get signDoneTitle => 'Submitted';

  @override
  String get signDoneMessage => 'Repair completed. Back to today\'s calls';

  @override
  String get dlvTitle => 'Send service sheet';

  @override
  String get dlvSendThis => 'Send this service sheet';

  @override
  String get dlvPastSection => 'Send a previous sheet';

  @override
  String get dlvPastList => 'Choose a previous sheet';

  @override
  String get dlvQrTitle => 'Download QR Code';

  @override
  String dlvQrExpiresIn(int m, String s) {
    return 'Valid for ${m}m ${s}s';
  }

  @override
  String get dlvQrExpired => 'QR Code expired';

  @override
  String get dlvQrRegen => 'Regenerate QR Code';

  @override
  String get dlvSendWhatsapp => 'Send via WhatsApp';

  @override
  String get dlvSendEmail => 'Send via Email';

  @override
  String get dlvShareSheet => 'Share sheet';

  @override
  String get dlvDone => 'Done';

  @override
  String get dlvBackHome => 'Back to today\'s calls';

  @override
  String get otpVerify => 'Verify & sign in';

  @override
  String otpSentTo(Object email) {
    return 'Code sent to $email';
  }

  @override
  String otpResendIn(Object sec) {
    return 'Resend in ${sec}s';
  }

  @override
  String get loginUseMicrosoft => 'Sign in with Microsoft';

  @override
  String get otpChangeStaffCode => 'Change staff code';

  @override
  String get otpConflictTitle => 'Already signed in on another device';

  @override
  String otpConflictBody(Object staffId) {
    return 'Staff ID $staffId is currently signed in on another device. Signing in here will sign that device out. Continue?';
  }

  @override
  String get otpForceLogin => 'Sign in anyway';

  @override
  String get otpSend => 'Send OTP';

  @override
  String get otpStaffCodeInvalid => 'Enter a 1–7 digit staff code';

  @override
  String get otpStaffCodeHint => 'Enter staff code';

  @override
  String get loginUseOtp => 'Sign in with email code';

  @override
  String get otpResend => 'Resend code';

  @override
  String get loginTagline => 'Repair Service Management Platform';

  @override
  String get otpLoginTitle => 'Sign in with email code';
}
