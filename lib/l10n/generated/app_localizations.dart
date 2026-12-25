// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
    Locale('zh', 'CN'),
    Locale('zh', 'TW'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Seito Licence'**
  String get appName;

  /// No description provided for @appSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Repair Service Management Platform'**
  String get appSubtitle;

  /// No description provided for @langTitle.
  ///
  /// In en, this message translates to:
  /// **'Language / 語言 / 语言'**
  String get langTitle;

  /// No description provided for @langEn.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get langEn;

  /// No description provided for @langZhTw.
  ///
  /// In en, this message translates to:
  /// **'繁體中文'**
  String get langZhTw;

  /// No description provided for @langZhCn.
  ///
  /// In en, this message translates to:
  /// **'简体中文'**
  String get langZhCn;

  /// No description provided for @themeToggle.
  ///
  /// In en, this message translates to:
  /// **'Toggle dark / light mode'**
  String get themeToggle;

  /// No description provided for @themeTitle.
  ///
  /// In en, this message translates to:
  /// **'Theme / 主題 / 主题'**
  String get themeTitle;

  /// No description provided for @todayJobsDateFmt.
  ///
  /// In en, this message translates to:
  /// **'EEE, MMM d, yyyy'**
  String get todayJobsDateFmt;

  /// No description provided for @btnConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get btnConfirm;

  /// No description provided for @btnCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get btnCancel;

  /// No description provided for @btnRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get btnRetry;

  /// No description provided for @btnSync.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get btnSync;

  /// No description provided for @listFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get listFilterAll;

  /// No description provided for @jobEventCreated.
  ///
  /// In en, this message translates to:
  /// **'New job {jobNo} received'**
  String jobEventCreated(String jobNo);

  /// No description provided for @jobEventUpdated.
  ///
  /// In en, this message translates to:
  /// **'Job {jobNo} updated'**
  String jobEventUpdated(String jobNo);

  /// No description provided for @jobEventCancelled.
  ///
  /// In en, this message translates to:
  /// **'Job {jobNo} cancelled'**
  String jobEventCancelled(String jobNo);

  /// No description provided for @jobEventReassigned.
  ///
  /// In en, this message translates to:
  /// **'Job {jobNo} reassigned to another staff'**
  String jobEventReassigned(String jobNo);

  /// No description provided for @jobEventCompleted.
  ///
  /// In en, this message translates to:
  /// **'Job {jobNo} completed'**
  String jobEventCompleted(String jobNo);

  /// No description provided for @jobEventReopened.
  ///
  /// In en, this message translates to:
  /// **'Job {jobNo} reopened'**
  String jobEventReopened(String jobNo);

  /// No description provided for @btnLogout.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get btnLogout;

  /// No description provided for @btnBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get btnBack;

  /// No description provided for @errorUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown error'**
  String get errorUnknown;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network unavailable. Please check your connection and retry.'**
  String get errorNetwork;

  /// No description provided for @errorUnsupportedMediaType.
  ///
  /// In en, this message translates to:
  /// **'Only image files (PNG / JPG / WEBP / GIF) are supported.'**
  String get errorUnsupportedMediaType;

  /// No description provided for @errorFileTooLarge.
  ///
  /// In en, this message translates to:
  /// **'File exceeds 5 MB. Compress it and retry.'**
  String get errorFileTooLarge;

  /// No description provided for @errorRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many requests. Please try again later.'**
  String get errorRateLimited;

  /// No description provided for @errorForbidden.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to do that.'**
  String get errorForbidden;

  /// No description provided for @errorTimeout.
  ///
  /// In en, this message translates to:
  /// **'The request timed out. Please try again.'**
  String get errorTimeout;

  /// No description provided for @errorOffline.
  ///
  /// In en, this message translates to:
  /// **'Your device is offline. Turn on networking and retry.'**
  String get errorOffline;

  /// No description provided for @errorUnauthorized.
  ///
  /// In en, this message translates to:
  /// **'Session expired. Please sign in again.'**
  String get errorUnauthorized;

  /// No description provided for @errorServer.
  ///
  /// In en, this message translates to:
  /// **'Server error. Please try again later.'**
  String get errorServer;

  /// No description provided for @errorPhotoRequired.
  ///
  /// In en, this message translates to:
  /// **'Take the Machine and After-repair photos first (at least one each)'**
  String get errorPhotoRequired;

  /// No description provided for @errorBadRequest.
  ///
  /// In en, this message translates to:
  /// **'Invalid request. Please try again.'**
  String get errorBadRequest;

  /// No description provided for @errorSessionRevoked.
  ///
  /// In en, this message translates to:
  /// **'This account signed in on another device. Please sign in again.'**
  String get errorSessionRevoked;

  /// No description provided for @errorSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Session expired. Please sign in again.'**
  String get errorSessionExpired;

  /// No description provided for @errorSessionOccupied.
  ///
  /// In en, this message translates to:
  /// **'This staff ID is signed in on another device.'**
  String get errorSessionOccupied;

  /// No description provided for @errorGeofenceReject.
  ///
  /// In en, this message translates to:
  /// **'You are not within 100m of the shop.'**
  String get errorGeofenceReject;

  /// No description provided for @errorJobReassigned.
  ///
  /// In en, this message translates to:
  /// **'This job has been reassigned to another technician.'**
  String get errorJobReassigned;

  /// No description provided for @errorJobNotFound.
  ///
  /// In en, this message translates to:
  /// **'Job not found.'**
  String get errorJobNotFound;

  /// No description provided for @errorIllegalTransition.
  ///
  /// In en, this message translates to:
  /// **'This action is not allowed in the current status.'**
  String get errorIllegalTransition;

  /// No description provided for @errorIdempotentConflict.
  ///
  /// In en, this message translates to:
  /// **'Data conflict. Please refresh and try again.'**
  String get errorIdempotentConflict;

  /// No description provided for @errorNotFound.
  ///
  /// In en, this message translates to:
  /// **'SN / SR record not found.'**
  String get errorNotFound;

  /// No description provided for @errorNotImplemented.
  ///
  /// In en, this message translates to:
  /// **'This feature is not available yet.'**
  String get errorNotImplemented;

  /// No description provided for @amapPrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Location Authorization'**
  String get amapPrivacyTitle;

  /// No description provided for @amapPrivacyBody.
  ///
  /// In en, this message translates to:
  /// **'To provide job distance calculation and on-site geofence checks, this app uses the AMap (AutoNavi) Location SDK to obtain your device location.\n\nTap OK to agree to the AMap Privacy Policy and authorize location collection; tap Cancel to use system location only.'**
  String get amapPrivacyBody;

  /// No description provided for @errorNoEmailBound.
  ///
  /// In en, this message translates to:
  /// **'This staff account has no bound email. Please contact your administrator.'**
  String get errorNoEmailBound;

  /// No description provided for @errorOtpInvalid.
  ///
  /// In en, this message translates to:
  /// **'Incorrect code. Please check and try again.'**
  String get errorOtpInvalid;

  /// No description provided for @errorOtpInvalidAttempts.
  ///
  /// In en, this message translates to:
  /// **'Incorrect code. {n} attempt(s) remaining.'**
  String errorOtpInvalidAttempts(Object n);

  /// No description provided for @errorOtpExpired.
  ///
  /// In en, this message translates to:
  /// **'The code has expired or was not requested. Please request a new one.'**
  String get errorOtpExpired;

  /// No description provided for @errorOtpAttemptsExceeded.
  ///
  /// In en, this message translates to:
  /// **'Too many incorrect attempts. Please request a new code.'**
  String get errorOtpAttemptsExceeded;

  /// No description provided for @errorStaffNotFound.
  ///
  /// In en, this message translates to:
  /// **'Staff ID not found. Please check and retry.'**
  String get errorStaffNotFound;

  /// No description provided for @errorUnknownWithCode.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again later. ({code})'**
  String errorUnknownWithCode(String code);

  /// No description provided for @loginSubmit.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Microsoft account'**
  String get loginSubmit;

  /// No description provided for @loginHint.
  ///
  /// In en, this message translates to:
  /// **'Please use your company Microsoft account'**
  String get loginHint;

  /// No description provided for @loginFooter.
  ///
  /// In en, this message translates to:
  /// **'Seito Licence — Repair Service Management Platform'**
  String get loginFooter;

  /// No description provided for @sessionTitle.
  ///
  /// In en, this message translates to:
  /// **'Session expired'**
  String get sessionTitle;

  /// No description provided for @sessionKicked.
  ///
  /// In en, this message translates to:
  /// **'One account per device only. A new device has signed in, so this device\'s session is no longer valid.'**
  String get sessionKicked;

  /// No description provided for @sessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session has expired. Please sign in again.'**
  String get sessionExpired;

  /// No description provided for @sessionNote.
  ///
  /// In en, this message translates to:
  /// **'Saved repair data is kept and will sync after you sign in again.'**
  String get sessionNote;

  /// No description provided for @sessionRelogin.
  ///
  /// In en, this message translates to:
  /// **'Sign in again'**
  String get sessionRelogin;

  /// No description provided for @tabHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get tabHome;

  /// No description provided for @tabOrders.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get tabOrders;

  /// No description provided for @tabParts.
  ///
  /// In en, this message translates to:
  /// **'Parts'**
  String get tabParts;

  /// No description provided for @listTitle.
  ///
  /// In en, this message translates to:
  /// **'{date} Work List'**
  String listTitle(String date);

  /// No description provided for @listUpdatedAt.
  ///
  /// In en, this message translates to:
  /// **'Updated {time}'**
  String listUpdatedAt(String time);

  /// No description provided for @listSyncConfirm.
  ///
  /// In en, this message translates to:
  /// **'Refresh work list?'**
  String get listSyncConfirm;

  /// No description provided for @listPendingCount.
  ///
  /// In en, this message translates to:
  /// **'Pending {count}'**
  String listPendingCount(int count);

  /// No description provided for @listCompletedCount.
  ///
  /// In en, this message translates to:
  /// **'Done {count}'**
  String listCompletedCount(int count);

  /// No description provided for @listEmpty.
  ///
  /// In en, this message translates to:
  /// **'No jobs today'**
  String get listEmpty;

  /// No description provided for @listPendingSync.
  ///
  /// In en, this message translates to:
  /// **'{count} pending upload'**
  String listPendingSync(int count);

  /// No description provided for @jobExpectedArrive.
  ///
  /// In en, this message translates to:
  /// **'Expected arrive:'**
  String get jobExpectedArrive;

  /// No description provided for @jobCreatedAt.
  ///
  /// In en, this message translates to:
  /// **'Job create time {time}'**
  String jobCreatedAt(String time);

  /// No description provided for @jobDistanceM.
  ///
  /// In en, this message translates to:
  /// **'{m} m away'**
  String jobDistanceM(int m);

  /// No description provided for @jobDistanceKm.
  ///
  /// In en, this message translates to:
  /// **'{km} km away'**
  String jobDistanceKm(String km);

  /// No description provided for @jobEnRoute.
  ///
  /// In en, this message translates to:
  /// **'En route'**
  String get jobEnRoute;

  /// No description provided for @jobCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get jobCompleted;

  /// No description provided for @jobCatUrgent.
  ///
  /// In en, this message translates to:
  /// **'Urgent'**
  String get jobCatUrgent;

  /// No description provided for @jobCatBookedToday.
  ///
  /// In en, this message translates to:
  /// **'Booked'**
  String get jobCatBookedToday;

  /// No description provided for @jobCatNoMa.
  ///
  /// In en, this message translates to:
  /// **'No MA'**
  String get jobCatNoMa;

  /// No description provided for @jobCatBookedFuture.
  ///
  /// In en, this message translates to:
  /// **'Booked later'**
  String get jobCatBookedFuture;

  /// No description provided for @jobCatNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get jobCatNormal;

  /// No description provided for @jobOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get jobOverdue;

  /// No description provided for @jobRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed'**
  String get jobRemoved;

  /// No description provided for @jobBookingIn.
  ///
  /// In en, this message translates to:
  /// **'Booking in {minutes} min'**
  String jobBookingIn(int minutes);

  /// No description provided for @jobDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Job detail'**
  String get jobDetailTitle;

  /// No description provided for @detailReadOnly.
  ///
  /// In en, this message translates to:
  /// **'READ ONLY'**
  String get detailReadOnly;

  /// No description provided for @detailGoNow.
  ///
  /// In en, this message translates to:
  /// **'I\'m heading there now'**
  String get detailGoNow;

  /// No description provided for @detailGoConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm departure'**
  String get detailGoConfirmTitle;

  /// No description provided for @detailGoConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Head to this job now?'**
  String get detailGoConfirmMessage;

  /// No description provided for @detailGoConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm & Go'**
  String get detailGoConfirm;

  /// No description provided for @detailCancelDepart.
  ///
  /// In en, this message translates to:
  /// **'Cancel departure'**
  String get detailCancelDepart;

  /// No description provided for @detailConflictTitle.
  ///
  /// In en, this message translates to:
  /// **'Upcoming booking'**
  String get detailConflictTitle;

  /// No description provided for @detailConflictMessage.
  ///
  /// In en, this message translates to:
  /// **'You have a booking within 1 hour. Still head to this job first?'**
  String get detailConflictMessage;

  /// No description provided for @activeJobTitle.
  ///
  /// In en, this message translates to:
  /// **'Job in progress'**
  String get activeJobTitle;

  /// No description provided for @activeJobMessage.
  ///
  /// In en, this message translates to:
  /// **'You have a job in progress — finish or cancel it before starting this one.'**
  String get activeJobMessage;

  /// No description provided for @activeJobGoTo.
  ///
  /// In en, this message translates to:
  /// **'Open that job'**
  String get activeJobGoTo;

  /// No description provided for @arrivalTitle.
  ///
  /// In en, this message translates to:
  /// **'Arrival check-in'**
  String get arrivalTitle;

  /// No description provided for @arrivalConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm arrival'**
  String get arrivalConfirm;

  /// No description provided for @arrivalImHere.
  ///
  /// In en, this message translates to:
  /// **'I\'m Here'**
  String get arrivalImHere;

  /// No description provided for @arrivalCancelArrive.
  ///
  /// In en, this message translates to:
  /// **'Cancel arrival'**
  String get arrivalCancelArrive;

  /// No description provided for @arrivalCancelArriveMessage.
  ///
  /// In en, this message translates to:
  /// **'Cancel your on-site check-in and return to en-route?'**
  String get arrivalCancelArriveMessage;

  /// No description provided for @arrivalOutOfFence.
  ///
  /// In en, this message translates to:
  /// **'Currently outside the 100m range'**
  String get arrivalOutOfFence;

  /// No description provided for @arrivalWithinFence.
  ///
  /// In en, this message translates to:
  /// **'Within 100m of the shop'**
  String get arrivalWithinFence;

  /// No description provided for @arrivalDistance.
  ///
  /// In en, this message translates to:
  /// **'Currently {m}m from the shop'**
  String arrivalDistance(int m);

  /// No description provided for @arrivalDialogMessage.
  ///
  /// In en, this message translates to:
  /// **'You are {m} m from the shop'**
  String arrivalDialogMessage(int m);

  /// No description provided for @arrivalLocating.
  ///
  /// In en, this message translates to:
  /// **'Locating…'**
  String get arrivalLocating;

  /// No description provided for @arrivalLowAccuracy.
  ///
  /// In en, this message translates to:
  /// **'GPS accuracy too low — move to an open area'**
  String get arrivalLowAccuracy;

  /// No description provided for @arrivalGpsDenied.
  ///
  /// In en, this message translates to:
  /// **'Location unavailable — check permission & service'**
  String get arrivalGpsDenied;

  /// No description provided for @mapUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Map unavailable'**
  String get mapUnavailable;

  /// No description provided for @mapMarkerShop.
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get mapMarkerShop;

  /// No description provided for @mapMarkerMe.
  ///
  /// In en, this message translates to:
  /// **'My location'**
  String get mapMarkerMe;

  /// No description provided for @arrivalOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get arrivalOpenSettings;

  /// No description provided for @arrivalArrived.
  ///
  /// In en, this message translates to:
  /// **'Arrived'**
  String get arrivalArrived;

  /// No description provided for @arrivalNoShopLocation.
  ///
  /// In en, this message translates to:
  /// **'No shop coordinates — distance check skipped'**
  String get arrivalNoShopLocation;

  /// No description provided for @arrivalDialogMessageNoCoords.
  ///
  /// In en, this message translates to:
  /// **'Shop coordinates unavailable — confirm arrival with current location?'**
  String get arrivalDialogMessageNoCoords;

  /// No description provided for @arrivalEnterShop.
  ///
  /// In en, this message translates to:
  /// **'Enter shop'**
  String get arrivalEnterShop;

  /// No description provided for @shopTitle.
  ///
  /// In en, this message translates to:
  /// **'Shop hardware'**
  String get shopTitle;

  /// No description provided for @shopOwnershipCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer device'**
  String get shopOwnershipCustomer;

  /// No description provided for @shopOwnershipSeito.
  ///
  /// In en, this message translates to:
  /// **'Seito Equipment'**
  String get shopOwnershipSeito;

  /// No description provided for @shopWarrantyPartsAndLabour.
  ///
  /// In en, this message translates to:
  /// **'Parts & labour'**
  String get shopWarrantyPartsAndLabour;

  /// No description provided for @shopWarrantyLabourOnly.
  ///
  /// In en, this message translates to:
  /// **'Labour only'**
  String get shopWarrantyLabourOnly;

  /// No description provided for @shopHardwareEmpty.
  ///
  /// In en, this message translates to:
  /// **'No registered devices at this shop'**
  String get shopHardwareEmpty;

  /// No description provided for @shopSnTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan SN'**
  String get shopSnTitle;

  /// No description provided for @shopSnHint.
  ///
  /// In en, this message translates to:
  /// **'Scan a Barcode / QR Code, photo-scan or enter the SN manually'**
  String get shopSnHint;

  /// No description provided for @shopSnCameraUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Camera unavailable — enter the SN manually below'**
  String get shopSnCameraUnavailable;

  /// No description provided for @shopSnInputHint.
  ///
  /// In en, this message translates to:
  /// **'Enter SN, e.g. XD7R005035'**
  String get shopSnInputHint;

  /// No description provided for @shopSnRescan.
  ///
  /// In en, this message translates to:
  /// **'Rescan'**
  String get shopSnRescan;

  /// No description provided for @shopSnScanBarcode.
  ///
  /// In en, this message translates to:
  /// **'Scan barcode'**
  String get shopSnScanBarcode;

  /// No description provided for @shopSnTapToScan.
  ///
  /// In en, this message translates to:
  /// **'Tap \"Scan barcode\" and aim at the label'**
  String get shopSnTapToScan;

  /// No description provided for @shopSnPhotoScan.
  ///
  /// In en, this message translates to:
  /// **'Photo scan'**
  String get shopSnPhotoScan;

  /// No description provided for @shopSnPhotoRecognizing.
  ///
  /// In en, this message translates to:
  /// **'Recognizing…'**
  String get shopSnPhotoRecognizing;

  /// No description provided for @shopSnPhotoNotDetected.
  ///
  /// In en, this message translates to:
  /// **'Barcode not detected — move closer or enter the SN manually'**
  String get shopSnPhotoNotDetected;

  /// No description provided for @shopSnResults.
  ///
  /// In en, this message translates to:
  /// **'Recent repair records'**
  String get shopSnResults;

  /// No description provided for @shopSnNotFound.
  ///
  /// In en, this message translates to:
  /// **'No repair records found for this SN'**
  String get shopSnNotFound;

  /// No description provided for @shopRecordTitle.
  ///
  /// In en, this message translates to:
  /// **'Repair record'**
  String get shopRecordTitle;

  /// No description provided for @shopRecordFieldModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get shopRecordFieldModel;

  /// No description provided for @shopRecordFieldSn.
  ///
  /// In en, this message translates to:
  /// **'SN'**
  String get shopRecordFieldSn;

  /// No description provided for @shopRecordFieldProblem.
  ///
  /// In en, this message translates to:
  /// **'Problem'**
  String get shopRecordFieldProblem;

  /// No description provided for @shopRecordFieldProblemSet.
  ///
  /// In en, this message translates to:
  /// **'Problem set'**
  String get shopRecordFieldProblemSet;

  /// No description provided for @shopRecordFieldProblemCause.
  ///
  /// In en, this message translates to:
  /// **'Problem cause'**
  String get shopRecordFieldProblemCause;

  /// No description provided for @shopRecordFieldSolution.
  ///
  /// In en, this message translates to:
  /// **'Solution'**
  String get shopRecordFieldSolution;

  /// No description provided for @shopRecordFieldRemark.
  ///
  /// In en, this message translates to:
  /// **'Remark'**
  String get shopRecordFieldRemark;

  /// No description provided for @shopRecordViewRecords.
  ///
  /// In en, this message translates to:
  /// **'View repair records'**
  String get shopRecordViewRecords;

  /// No description provided for @shopRecordsTitle.
  ///
  /// In en, this message translates to:
  /// **'Repair records'**
  String get shopRecordsTitle;

  /// No description provided for @shopRecordsTabField.
  ///
  /// In en, this message translates to:
  /// **'On-site'**
  String get shopRecordsTabField;

  /// No description provided for @shopRecordsTabRemote.
  ///
  /// In en, this message translates to:
  /// **'Remote'**
  String get shopRecordsTabRemote;

  /// No description provided for @shopRecordsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No records'**
  String get shopRecordsEmpty;

  /// No description provided for @shopPartsTitle.
  ///
  /// In en, this message translates to:
  /// **'Parts search'**
  String get shopPartsTitle;

  /// No description provided for @shopPartsHint.
  ///
  /// In en, this message translates to:
  /// **'Search by Chinese / English name or part no.'**
  String get shopPartsHint;

  /// No description provided for @shopPartsLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get shopPartsLoadMore;

  /// No description provided for @shopPartsMinStock.
  ///
  /// In en, this message translates to:
  /// **'Min. stock {n}'**
  String shopPartsMinStock(String n);

  /// No description provided for @shopPartsPrice.
  ///
  /// In en, this message translates to:
  /// **'Price \${price}'**
  String shopPartsPrice(String price);

  /// No description provided for @shopPartsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No matching parts'**
  String get shopPartsEmpty;

  /// No description provided for @shopPartsCompatible.
  ///
  /// In en, this message translates to:
  /// **'Compatible parts'**
  String get shopPartsCompatible;

  /// No description provided for @shopPartsModelFilter.
  ///
  /// In en, this message translates to:
  /// **'For model: {model}'**
  String shopPartsModelFilter(String model);

  /// No description provided for @shopStartRepair.
  ///
  /// In en, this message translates to:
  /// **'Start repair'**
  String get shopStartRepair;

  /// No description provided for @repairTitle.
  ///
  /// In en, this message translates to:
  /// **'Repair'**
  String get repairTitle;

  /// No description provided for @repairHardwareList.
  ///
  /// In en, this message translates to:
  /// **'Hardware under repair'**
  String get repairHardwareList;

  /// No description provided for @repairAddHardware.
  ///
  /// In en, this message translates to:
  /// **'+ Add another hardware'**
  String get repairAddHardware;

  /// No description provided for @repairStatusFinished.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get repairStatusFinished;

  /// No description provided for @repairStatusUnfinished.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get repairStatusUnfinished;

  /// No description provided for @repairFees.
  ///
  /// In en, this message translates to:
  /// **'Special fees'**
  String get repairFees;

  /// No description provided for @repairAddFee.
  ///
  /// In en, this message translates to:
  /// **'Add fee'**
  String get repairAddFee;

  /// No description provided for @repairFeeCatMaClient.
  ///
  /// In en, this message translates to:
  /// **'Non-MA client fee'**
  String get repairFeeCatMaClient;

  /// No description provided for @repairFeeCatMaTime.
  ///
  /// In en, this message translates to:
  /// **'Non-MA time fee'**
  String get repairFeeCatMaTime;

  /// No description provided for @repairFeeCatTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get repairFeeCatTransport;

  /// No description provided for @repairFeeCatLoan.
  ///
  /// In en, this message translates to:
  /// **'Loan fee'**
  String get repairFeeCatLoan;

  /// No description provided for @repairFeeCatMisc.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get repairFeeCatMisc;

  /// No description provided for @repairFeeAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get repairFeeAmount;

  /// No description provided for @repairDeliveryNoteNo.
  ///
  /// In en, this message translates to:
  /// **'Delivery note no.'**
  String get repairDeliveryNoteNo;

  /// No description provided for @repairSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get repairSave;

  /// No description provided for @repairHwWorkTitle.
  ///
  /// In en, this message translates to:
  /// **'Machine repair'**
  String get repairHwWorkTitle;

  /// No description provided for @repairPrevPage.
  ///
  /// In en, this message translates to:
  /// **'< Back'**
  String get repairPrevPage;

  /// No description provided for @repairTabPhotos.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get repairTabPhotos;

  /// No description provided for @repairTabProblem.
  ///
  /// In en, this message translates to:
  /// **'Problem'**
  String get repairTabProblem;

  /// No description provided for @repairTabLendOrParts.
  ///
  /// In en, this message translates to:
  /// **'Lend / Parts'**
  String get repairTabLendOrParts;

  /// No description provided for @repairPhotoCatMachine.
  ///
  /// In en, this message translates to:
  /// **'Machine'**
  String get repairPhotoCatMachine;

  /// No description provided for @repairPhotoCatBefore.
  ///
  /// In en, this message translates to:
  /// **'Before'**
  String get repairPhotoCatBefore;

  /// No description provided for @repairPhotoCatAfter.
  ///
  /// In en, this message translates to:
  /// **'After'**
  String get repairPhotoCatAfter;

  /// No description provided for @repairPhotoCatNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get repairPhotoCatNote;

  /// No description provided for @repairPhotoRequired.
  ///
  /// In en, this message translates to:
  /// **'*required'**
  String get repairPhotoRequired;

  /// No description provided for @repairPhotoAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get repairPhotoAddTitle;

  /// No description provided for @repairPhotoOnlyHint.
  ///
  /// In en, this message translates to:
  /// **'Photos only'**
  String get repairPhotoOnlyHint;

  /// No description provided for @repairPhotoCamera.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get repairPhotoCamera;

  /// No description provided for @repairPhotoGallery.
  ///
  /// In en, this message translates to:
  /// **'Pick from gallery'**
  String get repairPhotoGallery;

  /// No description provided for @repairPhotoCloseHint.
  ///
  /// In en, this message translates to:
  /// **'Move closer — fill the viewfinder with the barcode'**
  String get repairPhotoCloseHint;

  /// No description provided for @repairPhotoDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this photo?'**
  String get repairPhotoDeleteTitle;

  /// No description provided for @repairPhotoDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'The photo will be removed from this item.'**
  String get repairPhotoDeleteMessage;

  /// No description provided for @repairPhotoDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get repairPhotoDeleteConfirm;

  /// No description provided for @repairCancelRepair.
  ///
  /// In en, this message translates to:
  /// **'Cancel repair'**
  String get repairCancelRepair;

  /// No description provided for @repairCancelRepairMessage.
  ///
  /// In en, this message translates to:
  /// **'This hardware and its repair content will be removed. Continue?'**
  String get repairCancelRepairMessage;

  /// No description provided for @repairFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish repair'**
  String get repairFinish;

  /// No description provided for @repairNoteText.
  ///
  /// In en, this message translates to:
  /// **'Text note'**
  String get repairNoteText;

  /// No description provided for @repairNoteSave.
  ///
  /// In en, this message translates to:
  /// **'Save note'**
  String get repairNoteSave;

  /// No description provided for @repairLendAdd.
  ///
  /// In en, this message translates to:
  /// **'Add lend'**
  String get repairLendAdd;

  /// No description provided for @repairLendReplace.
  ///
  /// In en, this message translates to:
  /// **'Swap lend unit'**
  String get repairLendReplace;

  /// No description provided for @repairLendTakeBack.
  ///
  /// In en, this message translates to:
  /// **'Take back customer unit'**
  String get repairLendTakeBack;

  /// No description provided for @repairLendLentAt.
  ///
  /// In en, this message translates to:
  /// **'Lent on'**
  String get repairLendLentAt;

  /// No description provided for @repairLendExpectedReturn.
  ///
  /// In en, this message translates to:
  /// **'Expected return'**
  String get repairLendExpectedReturn;

  /// No description provided for @repairLendStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get repairLendStatus;

  /// No description provided for @repairLendReturned.
  ///
  /// In en, this message translates to:
  /// **'Returned'**
  String get repairLendReturned;

  /// No description provided for @repairLendLending.
  ///
  /// In en, this message translates to:
  /// **'On loan'**
  String get repairLendLending;

  /// No description provided for @repairLendEmpty.
  ///
  /// In en, this message translates to:
  /// **'No lend records'**
  String get repairLendEmpty;

  /// No description provided for @repairPartsSelected.
  ///
  /// In en, this message translates to:
  /// **'Selected parts'**
  String get repairPartsSelected;

  /// No description provided for @repairPartsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add part'**
  String get repairPartsAdd;

  /// No description provided for @repairPartsAddOther.
  ///
  /// In en, this message translates to:
  /// **'+ Add another part'**
  String get repairPartsAddOther;

  /// No description provided for @repairPartsRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove part'**
  String get repairPartsRemove;

  /// No description provided for @repairPartsPickTitle.
  ///
  /// In en, this message translates to:
  /// **'Pick a part'**
  String get repairPartsPickTitle;

  /// No description provided for @repairPartsQty.
  ///
  /// In en, this message translates to:
  /// **'Qty {n}'**
  String repairPartsQty(String n);

  /// No description provided for @repairAddHwTitle.
  ///
  /// In en, this message translates to:
  /// **'Add hardware'**
  String get repairAddHwTitle;

  /// No description provided for @repairAddHwHint.
  ///
  /// In en, this message translates to:
  /// **'Take or pick a Barcode photo — SN is detected automatically'**
  String get repairAddHwHint;

  /// No description provided for @repairAddHwSnDetected.
  ///
  /// In en, this message translates to:
  /// **'SN detected'**
  String get repairAddHwSnDetected;

  /// No description provided for @repairAddHwNotDetected.
  ///
  /// In en, this message translates to:
  /// **'Barcode not detected — enter the SN manually'**
  String get repairAddHwNotDetected;

  /// No description provided for @repairAddHwRecognizing.
  ///
  /// In en, this message translates to:
  /// **'Recognizing…'**
  String get repairAddHwRecognizing;

  /// No description provided for @repairAddHwSnRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the SN'**
  String get repairAddHwSnRequired;

  /// No description provided for @repairAddHwDuplicate.
  ///
  /// In en, this message translates to:
  /// **'This SN is already in the hardware list'**
  String get repairAddHwDuplicate;

  /// No description provided for @repairAddHwModelNo.
  ///
  /// In en, this message translates to:
  /// **'Model no.'**
  String get repairAddHwModelNo;

  /// No description provided for @repairAddHwName.
  ///
  /// In en, this message translates to:
  /// **'Device name'**
  String get repairAddHwName;

  /// No description provided for @repairAddHwSn.
  ///
  /// In en, this message translates to:
  /// **'SN'**
  String get repairAddHwSn;

  /// No description provided for @repairAddHwRecord.
  ///
  /// In en, this message translates to:
  /// **'Save to hardware list'**
  String get repairAddHwRecord;

  /// No description provided for @repairAddHwSeito.
  ///
  /// In en, this message translates to:
  /// **'Seito Equipment'**
  String get repairAddHwSeito;

  /// No description provided for @repairSeitoQuestion.
  ///
  /// In en, this message translates to:
  /// **'Take back the lend unit?'**
  String get repairSeitoQuestion;

  /// No description provided for @repairSeitoRepairLend.
  ///
  /// In en, this message translates to:
  /// **'Repair lend unit'**
  String get repairSeitoRepairLend;

  /// No description provided for @repairSeitoTakeBack.
  ///
  /// In en, this message translates to:
  /// **'Take back lend'**
  String get repairSeitoTakeBack;

  /// No description provided for @detailFieldClientName.
  ///
  /// In en, this message translates to:
  /// **'Client Name'**
  String get detailFieldClientName;

  /// No description provided for @detailFieldShopName.
  ///
  /// In en, this message translates to:
  /// **'Shop Name'**
  String get detailFieldShopName;

  /// No description provided for @detailFieldAddress.
  ///
  /// In en, this message translates to:
  /// **'Shop Address'**
  String get detailFieldAddress;

  /// No description provided for @detailFieldContact.
  ///
  /// In en, this message translates to:
  /// **'Contact / Tel'**
  String get detailFieldContact;

  /// No description provided for @detailFieldOrderTime.
  ///
  /// In en, this message translates to:
  /// **'Order Time'**
  String get detailFieldOrderTime;

  /// No description provided for @detailFieldProblem.
  ///
  /// In en, this message translates to:
  /// **'Reported Problem'**
  String get detailFieldProblem;

  /// No description provided for @detailFieldWarranty.
  ///
  /// In en, this message translates to:
  /// **'Warranty Type'**
  String get detailFieldWarranty;

  /// No description provided for @detailFieldRepairNote.
  ///
  /// In en, this message translates to:
  /// **'Repair Note'**
  String get detailFieldRepairNote;

  /// No description provided for @detailFieldServiceTime.
  ///
  /// In en, this message translates to:
  /// **'Service Time'**
  String get detailFieldServiceTime;

  /// No description provided for @ordersEmpty.
  ///
  /// In en, this message translates to:
  /// **'No completed orders yet'**
  String get ordersEmpty;

  /// No description provided for @ordersTitle.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get ordersTitle;

  /// No description provided for @ordersRecent10.
  ///
  /// In en, this message translates to:
  /// **'Last 10 service sheets'**
  String get ordersRecent10;

  /// No description provided for @ordersArriveAt.
  ///
  /// In en, this message translates to:
  /// **'Arrived'**
  String get ordersArriveAt;

  /// No description provided for @ordersLeftAt.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get ordersLeftAt;

  /// No description provided for @ordersStaff.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get ordersStaff;

  /// No description provided for @ordersSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Service sheet'**
  String get ordersSheetTitle;

  /// No description provided for @signPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Seito System - Interim Service Sheet'**
  String get signPreviewTitle;

  /// No description provided for @signPreviewReadonly.
  ///
  /// In en, this message translates to:
  /// **'Please confirm the details, then proceed to signing'**
  String get signPreviewReadonly;

  /// No description provided for @signPreviewHardwareCount.
  ///
  /// In en, this message translates to:
  /// **'{n} hardware item(s)'**
  String signPreviewHardwareCount(String n);

  /// No description provided for @signPreviewFees.
  ///
  /// In en, this message translates to:
  /// **'Special fees'**
  String get signPreviewFees;

  /// No description provided for @signPreviewFeeTotal.
  ///
  /// In en, this message translates to:
  /// **'Total \${total}'**
  String signPreviewFeeTotal(String total);

  /// No description provided for @signPreviewBack.
  ///
  /// In en, this message translates to:
  /// **'Back to edit'**
  String get signPreviewBack;

  /// No description provided for @signPreviewNext.
  ///
  /// In en, this message translates to:
  /// **'Go to signing'**
  String get signPreviewNext;

  /// No description provided for @signTitle.
  ///
  /// In en, this message translates to:
  /// **'Customer sign-off'**
  String get signTitle;

  /// No description provided for @signName.
  ///
  /// In en, this message translates to:
  /// **'Contact name'**
  String get signName;

  /// No description provided for @signRole.
  ///
  /// In en, this message translates to:
  /// **'Position'**
  String get signRole;

  /// No description provided for @signPadHint.
  ///
  /// In en, this message translates to:
  /// **'Sign inside the box'**
  String get signPadHint;

  /// No description provided for @signClear.
  ///
  /// In en, this message translates to:
  /// **'Clear & re-sign'**
  String get signClear;

  /// No description provided for @signSubmit.
  ///
  /// In en, this message translates to:
  /// **'Confirm & submit'**
  String get signSubmit;

  /// No description provided for @signNeedName.
  ///
  /// In en, this message translates to:
  /// **'Please fill in the contact name'**
  String get signNeedName;

  /// No description provided for @signNeedSignature.
  ///
  /// In en, this message translates to:
  /// **'Customer signature required'**
  String get signNeedSignature;

  /// No description provided for @signOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'Outside the 100 m shop range — customer sign-off cannot be submitted'**
  String get signOutOfRange;

  /// No description provided for @signLocating.
  ///
  /// In en, this message translates to:
  /// **'Locating…'**
  String get signLocating;

  /// No description provided for @signDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Submitted'**
  String get signDoneTitle;

  /// No description provided for @signDoneMessage.
  ///
  /// In en, this message translates to:
  /// **'Repair completed. Back to today\'s calls'**
  String get signDoneMessage;

  /// No description provided for @dlvTitle.
  ///
  /// In en, this message translates to:
  /// **'Send service sheet'**
  String get dlvTitle;

  /// No description provided for @dlvSendThis.
  ///
  /// In en, this message translates to:
  /// **'Send this service sheet'**
  String get dlvSendThis;

  /// No description provided for @dlvPastSection.
  ///
  /// In en, this message translates to:
  /// **'Send a previous sheet'**
  String get dlvPastSection;

  /// No description provided for @dlvPastList.
  ///
  /// In en, this message translates to:
  /// **'Choose a previous sheet'**
  String get dlvPastList;

  /// No description provided for @dlvQrTitle.
  ///
  /// In en, this message translates to:
  /// **'Download QR Code'**
  String get dlvQrTitle;

  /// No description provided for @dlvQrExpiresIn.
  ///
  /// In en, this message translates to:
  /// **'Valid for {m}m {s}s'**
  String dlvQrExpiresIn(int m, String s);

  /// No description provided for @dlvQrExpired.
  ///
  /// In en, this message translates to:
  /// **'QR Code expired'**
  String get dlvQrExpired;

  /// No description provided for @dlvQrRegen.
  ///
  /// In en, this message translates to:
  /// **'Regenerate QR Code'**
  String get dlvQrRegen;

  /// No description provided for @dlvSendWhatsapp.
  ///
  /// In en, this message translates to:
  /// **'Send via WhatsApp'**
  String get dlvSendWhatsapp;

  /// No description provided for @dlvSendEmail.
  ///
  /// In en, this message translates to:
  /// **'Send via Email'**
  String get dlvSendEmail;

  /// No description provided for @dlvShareSheet.
  ///
  /// In en, this message translates to:
  /// **'Share sheet'**
  String get dlvShareSheet;

  /// No description provided for @dlvDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get dlvDone;

  /// No description provided for @dlvBackHome.
  ///
  /// In en, this message translates to:
  /// **'Back to today\'s calls'**
  String get dlvBackHome;

  /// No description provided for @otpVerify.
  ///
  /// In en, this message translates to:
  /// **'Verify & sign in'**
  String get otpVerify;

  /// No description provided for @otpSentTo.
  ///
  /// In en, this message translates to:
  /// **'Code sent to {email}'**
  String otpSentTo(Object email);

  /// No description provided for @otpResendIn.
  ///
  /// In en, this message translates to:
  /// **'Resend in {sec}s'**
  String otpResendIn(Object sec);

  /// No description provided for @loginUseMicrosoft.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Microsoft'**
  String get loginUseMicrosoft;

  /// No description provided for @otpChangeStaffCode.
  ///
  /// In en, this message translates to:
  /// **'Change staff code'**
  String get otpChangeStaffCode;

  /// No description provided for @otpConflictTitle.
  ///
  /// In en, this message translates to:
  /// **'Already signed in on another device'**
  String get otpConflictTitle;

  /// No description provided for @otpConflictBody.
  ///
  /// In en, this message translates to:
  /// **'Staff ID {staffId} is currently signed in on another device. Signing in here will sign that device out. Continue?'**
  String otpConflictBody(Object staffId);

  /// No description provided for @otpForceLogin.
  ///
  /// In en, this message translates to:
  /// **'Sign in anyway'**
  String get otpForceLogin;

  /// No description provided for @otpSend.
  ///
  /// In en, this message translates to:
  /// **'Send OTP'**
  String get otpSend;

  /// No description provided for @otpStaffCodeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a 1–7 digit staff code'**
  String get otpStaffCodeInvalid;

  /// No description provided for @otpStaffCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Enter staff code'**
  String get otpStaffCodeHint;

  /// No description provided for @loginUseOtp.
  ///
  /// In en, this message translates to:
  /// **'Sign in with email code'**
  String get loginUseOtp;

  /// No description provided for @otpResend.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get otpResend;

  /// No description provided for @loginTagline.
  ///
  /// In en, this message translates to:
  /// **'Repair Service Management Platform'**
  String get loginTagline;

  /// No description provided for @otpLoginTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in with email code'**
  String get otpLoginTitle;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.countryCode) {
          case 'CN':
            return AppLocalizationsZhCn();
          case 'TW':
            return AppLocalizationsZhTw();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
