import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_cs.dart';
import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_pl.dart';
import 'app_localizations_pt.dart';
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
/// import 'l10n/app_localizations.dart';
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
    Locale('cs'),
    Locale('de'),
    Locale('es'),
    Locale('fr'),
    Locale('pl'),
    Locale('pt'),
    Locale('pt', 'BR'),
    Locale('zh'),
  ];

  /// Dashboard app bar title
  ///
  /// In en, this message translates to:
  /// **'Printers'**
  String get printersTitle;

  /// Tooltip / action to reset the saved server
  ///
  /// In en, this message translates to:
  /// **'Change server'**
  String get changeServer;

  /// No description provided for @sessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Session expired — sign in again'**
  String get sessionExpired;

  /// No description provided for @signInRequiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in again'**
  String get signInRequiredTitle;

  /// No description provided for @signInRequiredBody.
  ///
  /// In en, this message translates to:
  /// **'The server rejected your saved password, so the app stopped retrying it — repeated attempts get an account locked out. Sign in again, and use a new password if it was changed.'**
  String get signInRequiredBody;

  /// No description provided for @signInRequiredAction.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInRequiredAction;

  /// Sign-in warning when silent re-login hit requires_2fa rather than a bad password
  ///
  /// In en, this message translates to:
  /// **'Your account now asks for a second factor, and the app cannot supply one in the background — so it stopped signing in on its own. Sign in again and enter the code.'**
  String get signInRequiredTwoFactorBody;

  /// Sign-in warning when the profile expects a credential and the secure store has none
  ///
  /// In en, this message translates to:
  /// **'A security update or a restored backup invalidated the key that encrypted your saved sign-in. Nothing else was lost.'**
  String get signInRequiredMissingBody;

  /// No description provided for @serverUnreachableStale.
  ///
  /// In en, this message translates to:
  /// **'Server unreachable — data may be out of date'**
  String get serverUnreachableStale;

  /// Banner shown while the live WebSocket is down but REST polling keeps data fresh
  ///
  /// In en, this message translates to:
  /// **'No live connection — refreshing every 5 s'**
  String get wsReconnecting;

  /// Connection-mode chip: real-time updates over WebSocket
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get connLive;

  /// No description provided for @connLiveTooltip.
  ///
  /// In en, this message translates to:
  /// **'Real-time updates over WebSocket'**
  String get connLiveTooltip;

  /// Connection-mode chip: no WebSocket, data refreshed via periodic REST polling
  ///
  /// In en, this message translates to:
  /// **'Polling'**
  String get connPolling;

  /// No description provided for @connPollingTooltip.
  ///
  /// In en, this message translates to:
  /// **'No live link — refreshing every 5 s (REST)'**
  String get connPollingTooltip;

  /// No description provided for @connectFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not connect to the server'**
  String get connectFailed;

  /// No description provided for @filePickerFailed.
  ///
  /// In en, this message translates to:
  /// **'The file dialog could not be opened'**
  String get filePickerFailed;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @searchPrinters.
  ///
  /// In en, this message translates to:
  /// **'Search printers…'**
  String get searchPrinters;

  /// No description provided for @noPrinters.
  ///
  /// In en, this message translates to:
  /// **'No printers — add them on the server'**
  String get noPrinters;

  /// No description provided for @noSearchResults.
  ///
  /// In en, this message translates to:
  /// **'No results for “{query}”'**
  String noSearchResults(String query);

  /// No description provided for @noPrintersMatchFilters.
  ///
  /// In en, this message translates to:
  /// **'No printers match the current filters'**
  String get noPrintersMatchFilters;

  /// Title of the dashboard filter and sort sheet / its button tooltip
  ///
  /// In en, this message translates to:
  /// **'Filters and sort'**
  String get dashboardFilters;

  /// No description provided for @filterStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get filterStatus;

  /// No description provided for @filtersClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get filtersClear;

  /// No description provided for @hideOffline.
  ///
  /// In en, this message translates to:
  /// **'Hide offline'**
  String get hideOffline;

  /// No description provided for @statusAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get statusAll;

  /// No description provided for @statusPrinting.
  ///
  /// In en, this message translates to:
  /// **'Printing'**
  String get statusPrinting;

  /// No description provided for @statusIdle.
  ///
  /// In en, this message translates to:
  /// **'Idle'**
  String get statusIdle;

  /// No description provided for @statusPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get statusPaused;

  /// No description provided for @statusFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get statusFinished;

  /// No description provided for @statusErrorFilter.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get statusErrorFilter;

  /// No description provided for @statusOfflineFilter.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get statusOfflineFilter;

  /// No description provided for @addPrinterTitle.
  ///
  /// In en, this message translates to:
  /// **'Add printer'**
  String get addPrinterTitle;

  /// No description provided for @addPrinterName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get addPrinterName;

  /// No description provided for @addPrinterIp.
  ///
  /// In en, this message translates to:
  /// **'IP address'**
  String get addPrinterIp;

  /// No description provided for @addPrinterSerial.
  ///
  /// In en, this message translates to:
  /// **'Serial number'**
  String get addPrinterSerial;

  /// No description provided for @addPrinterAccessCode.
  ///
  /// In en, this message translates to:
  /// **'Access code'**
  String get addPrinterAccessCode;

  /// No description provided for @addPrinterRevealAccessCode.
  ///
  /// In en, this message translates to:
  /// **'Show access code'**
  String get addPrinterRevealAccessCode;

  /// No description provided for @addPrinterHideAccessCode.
  ///
  /// In en, this message translates to:
  /// **'Hide access code'**
  String get addPrinterHideAccessCode;

  /// No description provided for @addPrinterModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get addPrinterModel;

  /// No description provided for @addPrinterModelOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get addPrinterModelOptional;

  /// No description provided for @addPrinterModelNone.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get addPrinterModelNone;

  /// No description provided for @addPrinterLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get addPrinterLocation;

  /// No description provided for @addPrinterLocationOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get addPrinterLocationOptional;

  /// No description provided for @printerLocationsManage.
  ///
  /// In en, this message translates to:
  /// **'Manage locations'**
  String get printerLocationsManage;

  /// No description provided for @addPrinterSubmit.
  ///
  /// In en, this message translates to:
  /// **'Add printer'**
  String get addPrinterSubmit;

  /// No description provided for @addPrinterConnectionNote.
  ///
  /// In en, this message translates to:
  /// **'The server verifies the connection before saving, so a wrong IP or access code is reported and nothing is created.'**
  String get addPrinterConnectionNote;

  /// No description provided for @addPrinterRequiredField.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get addPrinterRequiredField;

  /// No description provided for @addPrinterSuccess.
  ///
  /// In en, this message translates to:
  /// **'Printer added'**
  String get addPrinterSuccess;

  /// No description provided for @addPrinterErrConnection.
  ///
  /// In en, this message translates to:
  /// **'Could not connect to the printer. Check the IP address, serial number and access code, and make sure LAN-only mode is on.'**
  String get addPrinterErrConnection;

  /// No description provided for @addPrinterErrDuplicate.
  ///
  /// In en, this message translates to:
  /// **'A printer with this serial number already exists'**
  String get addPrinterErrDuplicate;

  /// No description provided for @addPrinterErrForbidden.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to add printers'**
  String get addPrinterErrForbidden;

  /// No description provided for @addPrinterErrGeneric.
  ///
  /// In en, this message translates to:
  /// **'Could not add the printer. Try again.'**
  String get addPrinterErrGeneric;

  /// No description provided for @addPrinterAutoArchive.
  ///
  /// In en, this message translates to:
  /// **'Auto-archive completed prints'**
  String get addPrinterAutoArchive;

  /// No description provided for @editPrinterTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit printer'**
  String get editPrinterTitle;

  /// No description provided for @editPrinterSubmit.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get editPrinterSubmit;

  /// No description provided for @editPrinterSaved.
  ///
  /// In en, this message translates to:
  /// **'Printer saved'**
  String get editPrinterSaved;

  /// No description provided for @editPrinterSerialLocked.
  ///
  /// In en, this message translates to:
  /// **'Serial number cannot be changed'**
  String get editPrinterSerialLocked;

  /// No description provided for @editPrinterAccessCodeKeep.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to keep the current one'**
  String get editPrinterAccessCodeKeep;

  /// No description provided for @editPrinterMaintenance.
  ///
  /// In en, this message translates to:
  /// **'Maintenance mode'**
  String get editPrinterMaintenance;

  /// No description provided for @editPrinterMaintenanceHelp.
  ///
  /// In en, this message translates to:
  /// **'Pauses the connection, queued jobs and notifications for this printer.'**
  String get editPrinterMaintenanceHelp;

  /// No description provided for @editPrinterWearCost.
  ///
  /// In en, this message translates to:
  /// **'Wear cost per printing hour ({currency})'**
  String editPrinterWearCost(String currency);

  /// No description provided for @editPrinterWearCostHelp.
  ///
  /// In en, this message translates to:
  /// **'Added to new prints only. Leave empty to turn it off.'**
  String get editPrinterWearCostHelp;

  /// No description provided for @editPrinterWearCostInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a number from 0 to 100000'**
  String get editPrinterWearCostInvalid;

  /// No description provided for @editPrinterPreflightWarning.
  ///
  /// In en, this message translates to:
  /// **'Some connection checks failed. This printer may show as offline. Review the checks below, fix what you can, or save anyway.'**
  String get editPrinterPreflightWarning;

  /// No description provided for @editPrinterSaveAnyway.
  ///
  /// In en, this message translates to:
  /// **'Save anyway'**
  String get editPrinterSaveAnyway;

  /// No description provided for @addPrinterScanTitle.
  ///
  /// In en, this message translates to:
  /// **'Find printers on the network'**
  String get addPrinterScanTitle;

  /// No description provided for @addPrinterSubnet.
  ///
  /// In en, this message translates to:
  /// **'Subnet to scan'**
  String get addPrinterSubnet;

  /// No description provided for @addPrinterScanButton.
  ///
  /// In en, this message translates to:
  /// **'Scan subnet for printers'**
  String get addPrinterScanButton;

  /// No description provided for @addPrinterDiscoverNetwork.
  ///
  /// In en, this message translates to:
  /// **'Discover printers on network'**
  String get addPrinterDiscoverNetwork;

  /// No description provided for @addPrinterScanning.
  ///
  /// In en, this message translates to:
  /// **'Scanning… {scanned}/{total}'**
  String addPrinterScanning(int scanned, int total);

  /// No description provided for @addPrinterScanningPlain.
  ///
  /// In en, this message translates to:
  /// **'Scanning…'**
  String get addPrinterScanningPlain;

  /// No description provided for @addPrinterScanNoResults.
  ///
  /// In en, this message translates to:
  /// **'No printers found'**
  String get addPrinterScanNoResults;

  /// No description provided for @addPrinterScanError.
  ///
  /// In en, this message translates to:
  /// **'Scan failed. Try again.'**
  String get addPrinterScanError;

  /// No description provided for @addPrinterSubnetCustomOption.
  ///
  /// In en, this message translates to:
  /// **'Custom subnet…'**
  String get addPrinterSubnetCustomOption;

  /// No description provided for @addPrinterSubnetCustomLabel.
  ///
  /// In en, this message translates to:
  /// **'Custom subnet (CIDR)'**
  String get addPrinterSubnetCustomLabel;

  /// No description provided for @addPrinterSubnetDockerNote.
  ///
  /// In en, this message translates to:
  /// **'Docker detected. Enter your printer\'s subnet in CIDR notation. Requires network_mode: host in docker-compose.yml.'**
  String get addPrinterSubnetDockerNote;

  /// No description provided for @addPrinterSubnetCustomNote.
  ///
  /// In en, this message translates to:
  /// **'Use a custom subnet if your printer is on a different network than the server. The FTP (990) and MQTT (8883) ports must be reachable across the routing boundary.'**
  String get addPrinterSubnetCustomNote;

  /// No description provided for @addPrinterDiagnostic.
  ///
  /// In en, this message translates to:
  /// **'Run diagnostic'**
  String get addPrinterDiagnostic;

  /// No description provided for @addPrinterDiagnosticRunning.
  ///
  /// In en, this message translates to:
  /// **'Running diagnostic…'**
  String get addPrinterDiagnosticRunning;

  /// No description provided for @addPrinterDiagnosticError.
  ///
  /// In en, this message translates to:
  /// **'Diagnostic failed. Try again.'**
  String get addPrinterDiagnosticError;

  /// No description provided for @diagOverallOk.
  ///
  /// In en, this message translates to:
  /// **'All checks passed'**
  String get diagOverallOk;

  /// No description provided for @diagOverallWarnings.
  ///
  /// In en, this message translates to:
  /// **'Completed with warnings'**
  String get diagOverallWarnings;

  /// No description provided for @diagOverallProblems.
  ///
  /// In en, this message translates to:
  /// **'Problems found'**
  String get diagOverallProblems;

  /// No description provided for @diagCheckPortMqtt.
  ///
  /// In en, this message translates to:
  /// **'MQTT port (8883)'**
  String get diagCheckPortMqtt;

  /// No description provided for @diagCheckPortFtps.
  ///
  /// In en, this message translates to:
  /// **'FTPS port (990)'**
  String get diagCheckPortFtps;

  /// No description provided for @diagCheckPortRtsps.
  ///
  /// In en, this message translates to:
  /// **'Camera port (322)'**
  String get diagCheckPortRtsps;

  /// No description provided for @diagCheckNetworkMode.
  ///
  /// In en, this message translates to:
  /// **'Network mode'**
  String get diagCheckNetworkMode;

  /// No description provided for @diagCheckSubnet.
  ///
  /// In en, this message translates to:
  /// **'Subnet reachability'**
  String get diagCheckSubnet;

  /// No description provided for @diagCheckMqttAuth.
  ///
  /// In en, this message translates to:
  /// **'MQTT credentials'**
  String get diagCheckMqttAuth;

  /// No description provided for @diagCheckDeveloperMode.
  ///
  /// In en, this message translates to:
  /// **'Developer / LAN mode'**
  String get diagCheckDeveloperMode;

  /// No description provided for @changeServerQuestion.
  ///
  /// In en, this message translates to:
  /// **'Change server?'**
  String get changeServerQuestion;

  /// No description provided for @changeServerWarning.
  ///
  /// In en, this message translates to:
  /// **'The saved profile and credentials will be removed.'**
  String get changeServerWarning;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @change.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get change;

  /// No description provided for @noActivePrints.
  ///
  /// In en, this message translates to:
  /// **'No active prints'**
  String get noActivePrints;

  /// No description provided for @printingCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} printing} other{{count} printing}}'**
  String printingCount(int count);

  /// No description provided for @nextAvailableLabel.
  ///
  /// In en, this message translates to:
  /// **'Next available: '**
  String get nextAvailableLabel;

  /// No description provided for @tempNozzle.
  ///
  /// In en, this message translates to:
  /// **'Nozzle'**
  String get tempNozzle;

  /// No description provided for @tempBed.
  ///
  /// In en, this message translates to:
  /// **'Bed'**
  String get tempBed;

  /// No description provided for @tempChamber.
  ///
  /// In en, this message translates to:
  /// **'Chamber'**
  String get tempChamber;

  /// No description provided for @tempNozzleNumbered.
  ///
  /// In en, this message translates to:
  /// **'Nozzle {n}'**
  String tempNozzleNumbered(String n);

  /// No description provided for @ctrlFanPart.
  ///
  /// In en, this message translates to:
  /// **'Part cooling fan'**
  String get ctrlFanPart;

  /// No description provided for @ctrlFanAux.
  ///
  /// In en, this message translates to:
  /// **'Aux fan'**
  String get ctrlFanAux;

  /// No description provided for @ctrlFanAux2.
  ///
  /// In en, this message translates to:
  /// **'Left aux fan'**
  String get ctrlFanAux2;

  /// No description provided for @ctrlFanChamber.
  ///
  /// In en, this message translates to:
  /// **'Chamber fan'**
  String get ctrlFanChamber;

  /// No description provided for @ctrlFanExhaust.
  ///
  /// In en, this message translates to:
  /// **'Exhaust fan'**
  String get ctrlFanExhaust;

  /// No description provided for @ctrlFanPartShort.
  ///
  /// In en, this message translates to:
  /// **'Part'**
  String get ctrlFanPartShort;

  /// No description provided for @ctrlFanAuxShort.
  ///
  /// In en, this message translates to:
  /// **'Aux'**
  String get ctrlFanAuxShort;

  /// No description provided for @ctrlFanAux2Short.
  ///
  /// In en, this message translates to:
  /// **'Aux L'**
  String get ctrlFanAux2Short;

  /// No description provided for @ctrlFanChamberShort.
  ///
  /// In en, this message translates to:
  /// **'Chamber'**
  String get ctrlFanChamberShort;

  /// No description provided for @ctrlFanExhaustShort.
  ///
  /// In en, this message translates to:
  /// **'Exhaust'**
  String get ctrlFanExhaustShort;

  /// No description provided for @ctrlFanPartLabel.
  ///
  /// In en, this message translates to:
  /// **'Part cooling'**
  String get ctrlFanPartLabel;

  /// No description provided for @ctrlFanAuxLabel.
  ///
  /// In en, this message translates to:
  /// **'Aux'**
  String get ctrlFanAuxLabel;

  /// No description provided for @ctrlFanAux2Label.
  ///
  /// In en, this message translates to:
  /// **'Left aux'**
  String get ctrlFanAux2Label;

  /// No description provided for @ctrlFanChamberLabel.
  ///
  /// In en, this message translates to:
  /// **'Chamber'**
  String get ctrlFanChamberLabel;

  /// No description provided for @ctrlFanExhaustLabel.
  ///
  /// In en, this message translates to:
  /// **'Exhaust'**
  String get ctrlFanExhaustLabel;

  /// No description provided for @ctrlSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get ctrlSpeed;

  /// No description provided for @ctrlLight.
  ///
  /// In en, this message translates to:
  /// **'Chamber light'**
  String get ctrlLight;

  /// No description provided for @ctrlAirduct.
  ///
  /// In en, this message translates to:
  /// **'Airduct'**
  String get ctrlAirduct;

  /// No description provided for @ctrlAirductCooling.
  ///
  /// In en, this message translates to:
  /// **'Cooling'**
  String get ctrlAirductCooling;

  /// No description provided for @ctrlAirductHeating.
  ///
  /// In en, this message translates to:
  /// **'Heating'**
  String get ctrlAirductHeating;

  /// No description provided for @ctrlAirductPrintTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch the chamber during a print?'**
  String get ctrlAirductPrintTitle;

  /// No description provided for @ctrlAirductPrintBody.
  ///
  /// In en, this message translates to:
  /// **'Changing between heating and cooling mid-print changes the temperature the print is made at, and can ruin it.'**
  String get ctrlAirductPrintBody;

  /// No description provided for @ctrlOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get ctrlOff;

  /// No description provided for @ctrlSet.
  ///
  /// In en, this message translates to:
  /// **'Set'**
  String get ctrlSet;

  /// No description provided for @ctrlActivate.
  ///
  /// In en, this message translates to:
  /// **'Activate'**
  String get ctrlActivate;

  /// No description provided for @ctrlNozzleActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get ctrlNozzleActive;

  /// Screen-reader label of the AMS 3H built-in dryer: its readings chip and the mark on the slots it holds (a noun, the device)
  ///
  /// In en, this message translates to:
  /// **'Dryer'**
  String get amsDryer;

  /// No description provided for @ctrlDry.
  ///
  /// In en, this message translates to:
  /// **'Dry'**
  String get ctrlDry;

  /// No description provided for @ctrlDrying.
  ///
  /// In en, this message translates to:
  /// **'Drying'**
  String get ctrlDrying;

  /// Drying chip and sheet: the AMS holds a drying timer that is not counting down (server dry_countdown_stalled)
  ///
  /// In en, this message translates to:
  /// **'Not running'**
  String get ctrlDryNotRunning;

  /// No description provided for @ctrlDryNotRunningHint.
  ///
  /// In en, this message translates to:
  /// **'The printer holds a drying timer, but it is not counting down, and the AMS reports no drying. The cycle never started or was paused, for example by the power limit or the current print.'**
  String get ctrlDryNotRunningHint;

  /// No description provided for @ctrlDryStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get ctrlDryStart;

  /// No description provided for @ctrlDryFilament.
  ///
  /// In en, this message translates to:
  /// **'Filament'**
  String get ctrlDryFilament;

  /// No description provided for @ctrlDryTemp.
  ///
  /// In en, this message translates to:
  /// **'Temperature'**
  String get ctrlDryTemp;

  /// No description provided for @ctrlDryDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get ctrlDryDuration;

  /// No description provided for @ctrlDryHours.
  ///
  /// In en, this message translates to:
  /// **'{h} h'**
  String ctrlDryHours(int h);

  /// No description provided for @ctrlDryAutoIdle.
  ///
  /// In en, this message translates to:
  /// **'Auto-drying when humidity is high.'**
  String get ctrlDryAutoIdle;

  /// No description provided for @ctrlDryAutoQueue.
  ///
  /// In en, this message translates to:
  /// **'Auto-drying between queued prints.'**
  String get ctrlDryAutoQueue;

  /// No description provided for @ctrlDryAutoWhilePrinting.
  ///
  /// In en, this message translates to:
  /// **'During prints, too.'**
  String get ctrlDryAutoWhilePrinting;

  /// No description provided for @ctrlDryStartWhen.
  ///
  /// In en, this message translates to:
  /// **'Start time'**
  String get ctrlDryStartWhen;

  /// No description provided for @ctrlDryStartNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get ctrlDryStartNow;

  /// No description provided for @ctrlDryStartAfter.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get ctrlDryStartAfter;

  /// No description provided for @ctrlDryStartAt.
  ///
  /// In en, this message translates to:
  /// **'At time'**
  String get ctrlDryStartAt;

  /// No description provided for @ctrlDryPickTime.
  ///
  /// In en, this message translates to:
  /// **'Pick a time'**
  String get ctrlDryPickTime;

  /// No description provided for @ctrlDrySchedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get ctrlDrySchedule;

  /// No description provided for @ctrlDryScheduled.
  ///
  /// In en, this message translates to:
  /// **'Drying scheduled'**
  String get ctrlDryScheduled;

  /// No description provided for @ctrlDryScheduleTimePast.
  ///
  /// In en, this message translates to:
  /// **'Pick a time in the future'**
  String get ctrlDryScheduleTimePast;

  /// No description provided for @ctrlDryScheduledFor.
  ///
  /// In en, this message translates to:
  /// **'Drying at {time}'**
  String ctrlDryScheduledFor(String time);

  /// No description provided for @ctrlDryScheduledAsap.
  ///
  /// In en, this message translates to:
  /// **'Drying scheduled, waiting for the printer'**
  String get ctrlDryScheduledAsap;

  /// No description provided for @ctrlDryScheduleCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel scheduled drying'**
  String get ctrlDryScheduleCancel;

  /// No description provided for @ctrlDryScheduleDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get ctrlDryScheduleDismiss;

  /// No description provided for @ctrlDryScheduleFailed.
  ///
  /// In en, this message translates to:
  /// **'Scheduled drying failed: {reason}'**
  String ctrlDryScheduleFailed(String reason);

  /// No description provided for @ctrlDryScheduleFailedUnknown.
  ///
  /// In en, this message translates to:
  /// **'unknown error'**
  String get ctrlDryScheduleFailedUnknown;

  /// No description provided for @ctrlDryWaitPower.
  ///
  /// In en, this message translates to:
  /// **'Connect the AMS power adapter'**
  String get ctrlDryWaitPower;

  /// No description provided for @ctrlDryWaitRetract.
  ///
  /// In en, this message translates to:
  /// **'Retract the filament at the AMS outlet'**
  String get ctrlDryWaitRetract;

  /// No description provided for @ctrlDryWaitBlocked.
  ///
  /// In en, this message translates to:
  /// **'The AMS cannot start drying right now'**
  String get ctrlDryWaitBlocked;

  /// No description provided for @ctrlDryWaitAmsNotFound.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the AMS to be detected'**
  String get ctrlDryWaitAmsNotFound;

  /// No description provided for @ctrlDryWaitOffline.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the printer to come online'**
  String get ctrlDryWaitOffline;

  /// No description provided for @ctrlDryWaitBusy.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the printer to be free'**
  String get ctrlDryWaitBusy;

  /// No description provided for @ctrlDryWaitAlreadyDrying.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the current cycle to finish'**
  String get ctrlDryWaitAlreadyDrying;

  /// No description provided for @ctrlDryWaitInterrupted.
  ///
  /// In en, this message translates to:
  /// **'Interrupted, will restart when the printer is free'**
  String get ctrlDryWaitInterrupted;

  /// No description provided for @ctrlMove.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get ctrlMove;

  /// No description provided for @ctrlMoveHome.
  ///
  /// In en, this message translates to:
  /// **'Home all'**
  String get ctrlMoveHome;

  /// No description provided for @ctrlMoveHomeStarted.
  ///
  /// In en, this message translates to:
  /// **'Homing started'**
  String get ctrlMoveHomeStarted;

  /// No description provided for @ctrlMoveStep.
  ///
  /// In en, this message translates to:
  /// **'Step'**
  String get ctrlMoveStep;

  /// No description provided for @ctrlMoveZ.
  ///
  /// In en, this message translates to:
  /// **'Z'**
  String get ctrlMoveZ;

  /// No description provided for @ctrlMoveZUp.
  ///
  /// In en, this message translates to:
  /// **'Up'**
  String get ctrlMoveZUp;

  /// No description provided for @ctrlMoveZDown.
  ///
  /// In en, this message translates to:
  /// **'Down'**
  String get ctrlMoveZDown;

  /// No description provided for @ctrlMoveZUnknownDirection.
  ///
  /// In en, this message translates to:
  /// **'This printer\'s Z direction depends on the server version, which could not be confirmed, so Z moves are turned off here. Update the server or reopen this panel once it is reachable.'**
  String get ctrlMoveZUnknownDirection;

  /// No description provided for @ctrlMoveZNoModel.
  ///
  /// In en, this message translates to:
  /// **'This printer has no model set in Bambuddy, so the app cannot tell whether Z moves the plate or the toolhead, and Z moves are turned off here. Set the printer\'s model in Bambuddy to use them.'**
  String get ctrlMoveZNoModel;

  /// No description provided for @ctrlMoveExtrude.
  ///
  /// In en, this message translates to:
  /// **'Extrude'**
  String get ctrlMoveExtrude;

  /// No description provided for @ctrlMoveRetract.
  ///
  /// In en, this message translates to:
  /// **'Retract'**
  String get ctrlMoveRetract;

  /// No description provided for @ctrlMoveLength.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get ctrlMoveLength;

  /// No description provided for @ctrlMoveMm.
  ///
  /// In en, this message translates to:
  /// **'{d} mm'**
  String ctrlMoveMm(int d);

  /// No description provided for @ctrlMoveAxisPlus.
  ///
  /// In en, this message translates to:
  /// **'Move {axis}, positive direction'**
  String ctrlMoveAxisPlus(String axis);

  /// No description provided for @ctrlMoveAxisMinus.
  ///
  /// In en, this message translates to:
  /// **'Move {axis}, negative direction'**
  String ctrlMoveAxisMinus(String axis);

  /// No description provided for @ctrlPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get ctrlPause;

  /// No description provided for @ctrlResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get ctrlResume;

  /// No description provided for @ctrlStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get ctrlStop;

  /// No description provided for @ctrlStopConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Stop print?'**
  String get ctrlStopConfirmTitle;

  /// No description provided for @ctrlStopConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This cancels the current print. It cannot be resumed.'**
  String get ctrlStopConfirmBody;

  /// No description provided for @ctrlForbidden.
  ///
  /// In en, this message translates to:
  /// **'No permission to control this printer'**
  String get ctrlForbidden;

  /// No description provided for @ctrlFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send the command'**
  String get ctrlFailed;

  /// Skip-objects screen title
  ///
  /// In en, this message translates to:
  /// **'Skip objects'**
  String get skipObjectsTitle;

  /// Button: skip a single object
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skipObjectsSkip;

  /// Status label on an already-skipped object
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get skipObjectsSkippedTag;

  /// Snackbar after skipping one or more objects
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Skipped \"{names}\"} other{Skipped {count} objects}}'**
  String skipObjectsSkippedToast(int count, String names);

  /// Confirm dialog title before skipping the selected objects
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Skip this object?} other{Skip {count} objects?}}'**
  String skipObjectsConfirmTitle(int count);

  /// Confirm dialog body before skipping the selected objects
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{\"{names}\" will be skipped for the rest of this print. This can\'t be undone.} other{\"{names}\" will be skipped for the rest of this print. This can\'t be undone.}}'**
  String skipObjectsConfirmBody(int count, String names);

  /// Bottom bar: how many objects are selected to skip
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String skipObjectsSelectedCount(int count);

  /// Hint shown while nothing is selected yet
  ///
  /// In en, this message translates to:
  /// **'Tap an object above or below to select it for skipping'**
  String get skipObjectsSelectHint;

  /// Info banner title on the skip screen
  ///
  /// In en, this message translates to:
  /// **'Match IDs with your printer display'**
  String get skipObjectsMatchInfo;

  /// Info banner subtitle on the skip screen
  ///
  /// In en, this message translates to:
  /// **'The printer screen shows object IDs on the build plate'**
  String get skipObjectsMatchHint;

  /// Skipped-of-total counter in the info banner
  ///
  /// In en, this message translates to:
  /// **'{skipped}/{total} skipped'**
  String skipObjectsCounter(int skipped, int total);

  /// Active (not skipped) object count badge on the plate preview
  ///
  /// In en, this message translates to:
  /// **'{count} active'**
  String skipObjectsActiveCount(int count);

  /// Warning: the first layer can't be skipped
  ///
  /// In en, this message translates to:
  /// **'Skipping is available from layer 2 (currently layer {layer})'**
  String skipObjectsWaitForLayer(int layer);

  /// Empty state title on the skip screen
  ///
  /// In en, this message translates to:
  /// **'No printable objects'**
  String get skipObjectsEmpty;

  /// Empty state hint on the skip screen
  ///
  /// In en, this message translates to:
  /// **'Objects load when a print starts. Reload if a print is running.'**
  String get skipObjectsEmptyHint;

  /// Button: re-read objects from the print file
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get skipObjectsReload;

  /// Error state on the skip screen
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load printable objects.'**
  String get skipObjectsLoadFailed;

  /// No description provided for @speedSilent.
  ///
  /// In en, this message translates to:
  /// **'Silent'**
  String get speedSilent;

  /// No description provided for @speedStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get speedStandard;

  /// No description provided for @speedSport.
  ///
  /// In en, this message translates to:
  /// **'Sport'**
  String get speedSport;

  /// No description provided for @speedLudicrous.
  ///
  /// In en, this message translates to:
  /// **'Ludicrous'**
  String get speedLudicrous;

  /// Smart plug powered on
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get smartPlugOn;

  /// Smart plug powered off
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get smartPlugOff;

  /// Smart plug does not respond
  ///
  /// In en, this message translates to:
  /// **'Unreachable'**
  String get smartPlugUnreachable;

  /// Why an MQTT plug cannot be switched from the card
  ///
  /// In en, this message translates to:
  /// **'Monitoring only'**
  String get smartPlugMonitorOnly;

  /// Why the off switch is blocked during a print
  ///
  /// In en, this message translates to:
  /// **'Can\'t cut power while the printer is printing'**
  String get smartPlugCantPowerOff;

  /// Confirm turning the plug off
  ///
  /// In en, this message translates to:
  /// **'Cut power?'**
  String get smartPlugOffConfirmTitle;

  /// Confirm body when turning a plug off
  ///
  /// In en, this message translates to:
  /// **'The printer loses power immediately.'**
  String get smartPlugOffConfirmBody;

  /// Confirm button: turn the plug off
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get smartPlugTurnOff;

  /// Confirm turning the plug on
  ///
  /// In en, this message translates to:
  /// **'Power on?'**
  String get smartPlugOnConfirmTitle;

  /// Confirm body when turning a plug on
  ///
  /// In en, this message translates to:
  /// **'The printer will be powered on.'**
  String get smartPlugOnConfirmBody;

  /// Confirm button: turn the plug on
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get smartPlugTurnOn;

  /// Power draw in watts
  ///
  /// In en, this message translates to:
  /// **'{watts} W'**
  String powerWatts(int watts);

  /// Dashboard header power sum tooltip
  ///
  /// In en, this message translates to:
  /// **'Total power draw across all plugs'**
  String get totalPowerTooltip;

  /// Title of the sheet splitting the dashboard power total per printer
  ///
  /// In en, this message translates to:
  /// **'Power draw'**
  String get powerBreakdownTitle;

  /// Power sheet group for smart plugs with no printer assigned
  ///
  /// In en, this message translates to:
  /// **'Not assigned to a printer'**
  String get powerUnassignedPlugs;

  /// Screen-reader label of a smart plug state dot: switched on
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get plugStateOn;

  /// Screen-reader label of a smart plug state dot: switched off
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get plugStateOff;

  /// No description provided for @queueEmpty.
  ///
  /// In en, this message translates to:
  /// **'The queue is empty'**
  String get queueEmpty;

  /// No description provided for @queueAmsFromSlicer.
  ///
  /// In en, this message translates to:
  /// **'AMS from slicer'**
  String get queueAmsFromSlicer;

  /// One line on a queue or history row: a slot printed from a spool of another colour than the file asked for. Colours are names, or hex codes when two names would be alike.
  ///
  /// In en, this message translates to:
  /// **'Slot {slot} printed in {got}, the file asks for {wanted}'**
  String queueColorSubstitution(int slot, String got, String wanted);

  /// No description provided for @queueColorSubstitutionSlots.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} slot} other{{count} slots}}'**
  String queueColorSubstitutionSlots(int count);

  /// No description provided for @queueColorSubstitutionTitle.
  ///
  /// In en, this message translates to:
  /// **'Printed in another colour'**
  String get queueColorSubstitutionTitle;

  /// No description provided for @queueColorSubstitutionWhy.
  ///
  /// In en, this message translates to:
  /// **'No spool in the file\'s colour was loaded, or the slot was picked by hand.'**
  String get queueColorSubstitutionWhy;

  /// No description provided for @queueColorSubstitutionSlot.
  ///
  /// In en, this message translates to:
  /// **'Slot {slot}'**
  String queueColorSubstitutionSlot(int slot);

  /// No description provided for @queueColorSubstitutionPrinted.
  ///
  /// In en, this message translates to:
  /// **'Printed in'**
  String get queueColorSubstitutionPrinted;

  /// No description provided for @queueColorSubstitutionWanted.
  ///
  /// In en, this message translates to:
  /// **'File asks for'**
  String get queueColorSubstitutionWanted;

  /// No description provided for @queueAnyOfModels.
  ///
  /// In en, this message translates to:
  /// **'Any of: {models}'**
  String queueAnyOfModels(String models);

  /// No description provided for @queueDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove from queue?'**
  String get queueDeleteTitle;

  /// No description provided for @queueDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This removes the item from the print queue.'**
  String get queueDeleteBody;

  /// No description provided for @queueDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get queueDeleteConfirm;

  /// No description provided for @queueStart.
  ///
  /// In en, this message translates to:
  /// **'Start now'**
  String get queueStart;

  /// No description provided for @queueStartNext.
  ///
  /// In en, this message translates to:
  /// **'Start next'**
  String get queueStartNext;

  /// No description provided for @queueCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get queueCancel;

  /// No description provided for @queueStop.
  ///
  /// In en, this message translates to:
  /// **'Stop print'**
  String get queueStop;

  /// No description provided for @queueStopTitle.
  ///
  /// In en, this message translates to:
  /// **'Stop this print?'**
  String get queueStopTitle;

  /// No description provided for @queueStopBody.
  ///
  /// In en, this message translates to:
  /// **'The printer stops printing and the item leaves the queue. What has been printed so far cannot be resumed.'**
  String get queueStopBody;

  /// No description provided for @queueStopConfirm.
  ///
  /// In en, this message translates to:
  /// **'Stop print'**
  String get queueStopConfirm;

  /// No description provided for @queueRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from queue'**
  String get queueRemove;

  /// No description provided for @queueRemoveStoppedTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove from queue?'**
  String get queueRemoveStoppedTitle;

  /// No description provided for @queueRemoveStoppedBody.
  ///
  /// In en, this message translates to:
  /// **'The printer is not showing this print as running. Removing it clears the item from the queue.'**
  String get queueRemoveStoppedBody;

  /// No description provided for @queueStopped.
  ///
  /// In en, this message translates to:
  /// **'Print stopped'**
  String get queueStopped;

  /// No description provided for @queueRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed from queue'**
  String get queueRemoved;

  /// No description provided for @queueRemovalStatusChanged.
  ///
  /// In en, this message translates to:
  /// **'This item is no longer in the state shown. Refresh the queue and try again.'**
  String get queueRemovalStatusChanged;

  /// Banner over the queue: a printer's jobs were skipped because a print before them failed
  ///
  /// In en, this message translates to:
  /// **'{printer}: {count, plural, =1{1 job skipped} other{{count} jobs skipped}} after a failed print'**
  String queueResumeBanner(String printer, int count);

  /// Banner over the queue: jobs for any printer of a model wait because the last print failed on every free one
  ///
  /// In en, this message translates to:
  /// **'Any {model}: {count, plural, =1{1 job waits} other{{count} jobs wait}} after a failed print'**
  String queueResumeModelBanner(String model, int count);

  /// Confirm dialog body before clearing the failed-print gate on every printer of a model
  ///
  /// In en, this message translates to:
  /// **'The waiting jobs start on the next free {model}. Are the printers ready?'**
  String queueResumeModelConfirmBody(String model);

  /// Button on the resume banner
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get queueResumeButton;

  /// Confirm dialog title before resuming a printer's queue
  ///
  /// In en, this message translates to:
  /// **'Resume the queue after a failure?'**
  String get queueResumeConfirmTitle;

  /// Confirm dialog body before resuming a printer's queue
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 skipped job goes} other{{count} skipped jobs go}} back into the queue of {printer}. Is the printer ready?'**
  String queueResumeConfirmBody(int count, String printer);

  /// Toast after a queue was resumed; count is how many skipped jobs are waiting again
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Queue resumed} =1{1 job back in the queue} other{{count} jobs back in the queue}}'**
  String queueResumed(int count);

  /// Queue app bar while items are selected
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 selected} other{{count} selected}}'**
  String queueSelectedCount(int count);

  /// Tooltip: select every waiting item of the queue
  ///
  /// In en, this message translates to:
  /// **'Select all waiting'**
  String get queueSelectAll;

  /// Tooltip: edit the selected queue items together
  ///
  /// In en, this message translates to:
  /// **'Edit selected'**
  String get queueBulkEdit;

  /// Title of the screen that edits several queue items at once
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Edit 1 item} other{Edit {count} items}}'**
  String queueBulkTitle(int count);

  /// Line under the bulk edit title
  ///
  /// In en, this message translates to:
  /// **'Only what you pick changes. Tap a choice again to undo it.'**
  String get queueBulkIntro;

  /// First row of a bulk edit select and the neutral segment of a bulk edit switch: leave this setting as it is on every selected item
  ///
  /// In en, this message translates to:
  /// **'No change'**
  String get queueBulkNoChange;

  /// Bulk edit printer select: take the selected items off their printers
  ///
  /// In en, this message translates to:
  /// **'No printer (unassigned)'**
  String get queueBulkUnassigned;

  /// Bulk edit section title: the queue flags
  ///
  /// In en, this message translates to:
  /// **'Queue options'**
  String get queueBulkQueueOptions;

  /// Bulk edit button
  ///
  /// In en, this message translates to:
  /// **'Apply changes'**
  String get queueBulkApply;

  /// Print option: take filament from the AMS
  ///
  /// In en, this message translates to:
  /// **'Use AMS'**
  String get queueOptUseAms;

  /// Toast after a bulk edit: items changed
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item updated} other{{count} items updated}}'**
  String queueBulkUpdated(int count);

  /// Toast after a bulk edit that changed no item
  ///
  /// In en, this message translates to:
  /// **'Nothing changed'**
  String get queueBulkNothingUpdated;

  /// Toast after a bulk edit: items the server left alone
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 skipped} other{{count} skipped}}'**
  String queueBulkSkipped(int count);

  /// No description provided for @queueNoFreePrinters.
  ///
  /// In en, this message translates to:
  /// **'No free printers right now'**
  String get queueNoFreePrinters;

  /// No description provided for @queuePrintStarted.
  ///
  /// In en, this message translates to:
  /// **'Print started'**
  String get queuePrintStarted;

  /// No description provided for @queueStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get queueStatusPending;

  /// No description provided for @queueStatusScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get queueStatusScheduled;

  /// No description provided for @queueStatusPrinting.
  ///
  /// In en, this message translates to:
  /// **'Printing'**
  String get queueStatusPrinting;

  /// No description provided for @queueStatusPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get queueStatusPaused;

  /// No description provided for @archiveSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search archive'**
  String get archiveSearchHint;

  /// No description provided for @archiveEmpty.
  ///
  /// In en, this message translates to:
  /// **'No archived prints'**
  String get archiveEmpty;

  /// No description provided for @archiveNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No prints match your filters'**
  String get archiveNoMatches;

  /// No description provided for @archiveFilters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get archiveFilters;

  /// No description provided for @archiveFiltersClear.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get archiveFiltersClear;

  /// No description provided for @archiveSortLabel.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get archiveSortLabel;

  /// No description provided for @archiveSortDateDesc.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get archiveSortDateDesc;

  /// No description provided for @archiveSortDateAsc.
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get archiveSortDateAsc;

  /// No description provided for @archiveSortNameAsc.
  ///
  /// In en, this message translates to:
  /// **'Name A–Z'**
  String get archiveSortNameAsc;

  /// No description provided for @archiveSortNameDesc.
  ///
  /// In en, this message translates to:
  /// **'Name Z–A'**
  String get archiveSortNameDesc;

  /// No description provided for @archiveSortSizeDesc.
  ///
  /// In en, this message translates to:
  /// **'Largest first'**
  String get archiveSortSizeDesc;

  /// No description provided for @archiveSortSizeAsc.
  ///
  /// In en, this message translates to:
  /// **'Smallest first'**
  String get archiveSortSizeAsc;

  /// No description provided for @archiveFilterFileType.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get archiveFilterFileType;

  /// No description provided for @archiveFileTypeAll.
  ///
  /// In en, this message translates to:
  /// **'All files'**
  String get archiveFileTypeAll;

  /// No description provided for @archiveFileTypeGcode.
  ///
  /// In en, this message translates to:
  /// **'Sliced'**
  String get archiveFileTypeGcode;

  /// No description provided for @archiveFileTypeSource.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get archiveFileTypeSource;

  /// No description provided for @archiveFilterFlags.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get archiveFilterFlags;

  /// No description provided for @archiveFilterFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get archiveFilterFavorites;

  /// No description provided for @archiveFilterHideFailed.
  ///
  /// In en, this message translates to:
  /// **'Hide failed'**
  String get archiveFilterHideFailed;

  /// No description provided for @archiveFilterHideDuplicates.
  ///
  /// In en, this message translates to:
  /// **'Hide duplicates'**
  String get archiveFilterHideDuplicates;

  /// No description provided for @archiveFilterPrinter.
  ///
  /// In en, this message translates to:
  /// **'Printer'**
  String get archiveFilterPrinter;

  /// No description provided for @archiveFilterMaterial.
  ///
  /// In en, this message translates to:
  /// **'Material'**
  String get archiveFilterMaterial;

  /// No description provided for @archiveFilterColors.
  ///
  /// In en, this message translates to:
  /// **'Colors'**
  String get archiveFilterColors;

  /// No description provided for @archiveColorModeAny.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get archiveColorModeAny;

  /// No description provided for @archiveColorModeAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get archiveColorModeAll;

  /// No description provided for @archiveFavorite.
  ///
  /// In en, this message translates to:
  /// **'Add to favorites'**
  String get archiveFavorite;

  /// No description provided for @archiveUnfavorite.
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get archiveUnfavorite;

  /// No description provided for @archiveFavoriteFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update favorite'**
  String get archiveFavoriteFailed;

  /// No description provided for @archiveReprint.
  ///
  /// In en, this message translates to:
  /// **'Reprint'**
  String get archiveReprint;

  /// No description provided for @archiveAddToQueue.
  ///
  /// In en, this message translates to:
  /// **'Add to queue'**
  String get archiveAddToQueue;

  /// Why Reprint and Add to queue are off: the account lacks queue:create.
  ///
  /// In en, this message translates to:
  /// **'You don\'t have permission to add to the queue'**
  String get archiveReprintNoQueue;

  /// Why Reprint and Add to queue are off: the account may not reprint this archive (archives:reprint_own/all).
  ///
  /// In en, this message translates to:
  /// **'You don\'t have permission to reprint this'**
  String get archiveReprintNotAllowed;

  /// No description provided for @archiveTimelapse.
  ///
  /// In en, this message translates to:
  /// **'Watch timelapse'**
  String get archiveTimelapse;

  /// No description provided for @archivePhotos.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{View photo} other{View photos ({count})}}'**
  String archivePhotos(int count);

  /// Archive detail sheet: one entry for everything the print has to look at or keep — replaces the separate timelapse and photos buttons.
  ///
  /// In en, this message translates to:
  /// **'Recordings & photos'**
  String get archiveMediaAction;

  /// Section header: what bambuddy already holds. These rows open a viewer.
  ///
  /// In en, this message translates to:
  /// **'On the server'**
  String get archiveMediaOnServer;

  /// Section header: what is still only on the printer's own storage. These rows are ticked and downloaded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{On the printer} other{On the printer ({count})}}'**
  String archiveMediaOnPrinter(int count);

  /// No description provided for @archiveMediaSearching.
  ///
  /// In en, this message translates to:
  /// **'Looking on the printer…'**
  String get archiveMediaSearching;

  /// No description provided for @archiveMediaNothingOnPrinter.
  ///
  /// In en, this message translates to:
  /// **'Nothing on the printer'**
  String get archiveMediaNothingOnPrinter;

  /// Subtitle of the photos row in the media sheet — the row's own count, beside the timelapse row's size.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{one photo} other{{count} photos}}'**
  String archiveMediaPhotoCount(int count);

  /// No description provided for @archiveMediaKindTimelapse.
  ///
  /// In en, this message translates to:
  /// **'Timelapse'**
  String get archiveMediaKindTimelapse;

  /// No description provided for @archiveMediaKindIpcam.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get archiveMediaKindIpcam;

  /// Download button. Zero is the disabled state, before anything is ticked.
  ///
  /// In en, this message translates to:
  /// **'Download {count, plural, =0{selected} one{one file} other{{count} files}}'**
  String archiveMediaDownloadSelected(int count);

  /// No description provided for @archiveMediaSaved.
  ///
  /// In en, this message translates to:
  /// **'Video saved'**
  String get archiveMediaSaved;

  /// No description provided for @archiveMediaNoFilePermission.
  ///
  /// In en, this message translates to:
  /// **'No permission for the printer\'s files'**
  String get archiveMediaNoFilePermission;

  /// No description provided for @archiveMediaPrinterMissing.
  ///
  /// In en, this message translates to:
  /// **'The printer is gone'**
  String get archiveMediaPrinterMissing;

  /// No description provided for @archiveMediaTimelapseUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Timelapses: no answer from the printer'**
  String get archiveMediaTimelapseUnavailable;

  /// No description provided for @archiveMediaIpcamUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Camera: no answer from the printer'**
  String get archiveMediaIpcamUnavailable;

  /// No description provided for @archivePlate.
  ///
  /// In en, this message translates to:
  /// **'Plate {plate}'**
  String archivePlate(int plate);

  /// Line in the archive detail sheet: which plate of a multi-plate 3MF this run printed
  ///
  /// In en, this message translates to:
  /// **'Plate {plate} of a multi-plate file'**
  String archivePlateDetail(int plate);

  /// No description provided for @archivePhotosTitle.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get archivePhotosTitle;

  /// No description provided for @archivePhotosEmpty.
  ///
  /// In en, this message translates to:
  /// **'No photos for this print'**
  String get archivePhotosEmpty;

  /// No description provided for @archivePhotoFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this photo.'**
  String get archivePhotoFailed;

  /// No description provided for @archiveFilamentUsed.
  ///
  /// In en, this message translates to:
  /// **'Filament used'**
  String get archiveFilamentUsed;

  /// No description provided for @archiveFilamentGrams.
  ///
  /// In en, this message translates to:
  /// **'{grams} g'**
  String archiveFilamentGrams(String grams);

  /// No description provided for @archiveFilamentActual.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Used {grams}} other{Used {grams} over {count} runs}}'**
  String archiveFilamentActual(String grams, int count);

  /// No description provided for @archiveFilamentNoActual.
  ///
  /// In en, this message translates to:
  /// **'No usage recorded'**
  String get archiveFilamentNoActual;

  /// No description provided for @archiveFilamentSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving'**
  String get archiveFilamentSaving;

  /// No description provided for @archiveFilamentNone.
  ///
  /// In en, this message translates to:
  /// **'Not recorded'**
  String get archiveFilamentNone;

  /// No description provided for @archiveFilamentLabel.
  ///
  /// In en, this message translates to:
  /// **'Weight (g)'**
  String get archiveFilamentLabel;

  /// No description provided for @archiveFilamentNotANumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a number, or leave it empty to clear the weight.'**
  String get archiveFilamentNotANumber;

  /// No description provided for @archiveFilamentOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'A weight between 0 and {max} g.'**
  String archiveFilamentOutOfRange(String max);

  /// No description provided for @archiveFilamentSaved.
  ///
  /// In en, this message translates to:
  /// **'Filament weight saved'**
  String get archiveFilamentSaved;

  /// No description provided for @archiveFilamentUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This server doesn\'t store a typed-in filament weight yet. Update the server.'**
  String get archiveFilamentUnsupported;

  /// No description provided for @archiveHasTimelapse.
  ///
  /// In en, this message translates to:
  /// **'Has a timelapse'**
  String get archiveHasTimelapse;

  /// No description provided for @archiveHasPhotos.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Has a photo} other{Has {count} photos}}'**
  String archiveHasPhotos(int count);

  /// No description provided for @timelapseTitle.
  ///
  /// In en, this message translates to:
  /// **'Timelapse'**
  String get timelapseTitle;

  /// No description provided for @timelapseError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t play this timelapse.'**
  String get timelapseError;

  /// No description provided for @timelapseHttpError.
  ///
  /// In en, this message translates to:
  /// **'The server would not hand over this timelapse ({status}).'**
  String timelapseHttpError(int status);

  /// No description provided for @timelapseStalled.
  ///
  /// In en, this message translates to:
  /// **'The server is serving the video, but the player never started it.'**
  String get timelapseStalled;

  /// No description provided for @timelapsePlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get timelapsePlay;

  /// No description provided for @timelapsePause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get timelapsePause;

  /// No description provided for @timelapseSave.
  ///
  /// In en, this message translates to:
  /// **'Save to gallery'**
  String get timelapseSave;

  /// No description provided for @timelapseShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get timelapseShare;

  /// No description provided for @timelapseSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved to the gallery'**
  String get timelapseSaved;

  /// No description provided for @timelapseSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the video'**
  String get timelapseSaveFailed;

  /// No description provided for @timelapseSaveDenied.
  ///
  /// In en, this message translates to:
  /// **'Bambuddy needs permission to write to the gallery on this Android version.'**
  String get timelapseSaveDenied;

  /// No description provided for @timelapseEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get timelapseEdit;

  /// No description provided for @timelapseEditSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get timelapseEditSave;

  /// No description provided for @timelapseEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit timelapse'**
  String get timelapseEditTitle;

  /// No description provided for @timelapseEditTrim.
  ///
  /// In en, this message translates to:
  /// **'Trim'**
  String get timelapseEditTrim;

  /// No description provided for @timelapseEditSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get timelapseEditSpeed;

  /// No description provided for @timelapseEditOutput.
  ///
  /// In en, this message translates to:
  /// **'Result: {length}'**
  String timelapseEditOutput(String length);

  /// No description provided for @timelapseEditSource.
  ///
  /// In en, this message translates to:
  /// **'Original: {length} at {width}×{height}'**
  String timelapseEditSource(String length, int width, int height);

  /// No description provided for @timelapseEditSaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Overwrite the recording?'**
  String get timelapseEditSaveTitle;

  /// No description provided for @timelapseEditSaveMessage.
  ///
  /// In en, this message translates to:
  /// **'The server re-encodes the timelapse and replaces the original. There is no copy to go back to.'**
  String get timelapseEditSaveMessage;

  /// No description provided for @timelapseEditProcessing.
  ///
  /// In en, this message translates to:
  /// **'The server is re-encoding the video. On a small host this takes minutes — leaving this screen does not stop it.'**
  String get timelapseEditProcessing;

  /// No description provided for @timelapseEdited.
  ///
  /// In en, this message translates to:
  /// **'Timelapse updated'**
  String get timelapseEdited;

  /// No description provided for @gcodeViewerTitle.
  ///
  /// In en, this message translates to:
  /// **'G-code preview'**
  String get gcodeViewerTitle;

  /// No description provided for @gcodeViewerOpen.
  ///
  /// In en, this message translates to:
  /// **'Preview G-code'**
  String get gcodeViewerOpen;

  /// No description provided for @gcodeViewerError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the G-code preview.'**
  String get gcodeViewerError;

  /// No description provided for @gcodeViewerLoading.
  ///
  /// In en, this message translates to:
  /// **'Downloading G-code…'**
  String get gcodeViewerLoading;

  /// No description provided for @gcodeViewerParsing.
  ///
  /// In en, this message translates to:
  /// **'Reading the toolpath…'**
  String get gcodeViewerParsing;

  /// No description provided for @gcodeViewerTravels.
  ///
  /// In en, this message translates to:
  /// **'Travel moves'**
  String get gcodeViewerTravels;

  /// No description provided for @gcodeViewerColorByFilament.
  ///
  /// In en, this message translates to:
  /// **'Filament'**
  String get gcodeViewerColorByFilament;

  /// No description provided for @gcodeViewerColorByFeature.
  ///
  /// In en, this message translates to:
  /// **'Feature'**
  String get gcodeViewerColorByFeature;

  /// No description provided for @gcodeViewerColorByHeight.
  ///
  /// In en, this message translates to:
  /// **'Height'**
  String get gcodeViewerColorByHeight;

  /// No description provided for @gcodeViewerColorByWidth.
  ///
  /// In en, this message translates to:
  /// **'Width'**
  String get gcodeViewerColorByWidth;

  /// No description provided for @gcodeSingleLayer.
  ///
  /// In en, this message translates to:
  /// **'single layer'**
  String get gcodeSingleLayer;

  /// No description provided for @gcodeViewerFilamentSlot.
  ///
  /// In en, this message translates to:
  /// **'Filament {n}'**
  String gcodeViewerFilamentSlot(int n);

  /// No description provided for @gcodeViewerEmpty.
  ///
  /// In en, this message translates to:
  /// **'There is no toolpath in this file — it hasn\'t been sliced yet.'**
  String get gcodeViewerEmpty;

  /// No description provided for @gcodeViewerHttpError.
  ///
  /// In en, this message translates to:
  /// **'The server would not hand over the G-code for this file ({status}).'**
  String gcodeViewerHttpError(int status);

  /// No description provided for @gcodeFeatureWall.
  ///
  /// In en, this message translates to:
  /// **'Walls'**
  String get gcodeFeatureWall;

  /// No description provided for @gcodeFeatureSparseInfill.
  ///
  /// In en, this message translates to:
  /// **'Sparse infill'**
  String get gcodeFeatureSparseInfill;

  /// No description provided for @gcodeFeatureSolidInfill.
  ///
  /// In en, this message translates to:
  /// **'Solid infill'**
  String get gcodeFeatureSolidInfill;

  /// No description provided for @gcodeFeatureSkirt.
  ///
  /// In en, this message translates to:
  /// **'Skirt / brim'**
  String get gcodeFeatureSkirt;

  /// No description provided for @gcodeFeatureSupport.
  ///
  /// In en, this message translates to:
  /// **'Support'**
  String get gcodeFeatureSupport;

  /// No description provided for @gcodeFeatureGapFill.
  ///
  /// In en, this message translates to:
  /// **'Gap fill'**
  String get gcodeFeatureGapFill;

  /// No description provided for @gcodeFeatureBridge.
  ///
  /// In en, this message translates to:
  /// **'Bridge / overhang'**
  String get gcodeFeatureBridge;

  /// No description provided for @gcodeFeatureIroning.
  ///
  /// In en, this message translates to:
  /// **'Ironing'**
  String get gcodeFeatureIroning;

  /// No description provided for @gcodeFeaturePrimeTower.
  ///
  /// In en, this message translates to:
  /// **'Prime tower'**
  String get gcodeFeaturePrimeTower;

  /// No description provided for @archiveNo3mfTitle.
  ///
  /// In en, this message translates to:
  /// **'Some recent prints archived without their thumbnails'**
  String get archiveNo3mfTitle;

  /// Banner on the archive screen for the original cause: the slicer setting. The quoted string is a Bambu Studio / OrcaSlicer label and stays in English in every locale, because that is what the slicer shows.
  ///
  /// In en, this message translates to:
  /// **'The slicer didn\'t leave the .gcode.3mf on the printer\'s card, so Bambuddy couldn\'t pull the thumbnail or the slicer metadata. Usually \"Store sent files on external storage\" is off in the slicer\'s Device tab.'**
  String get archiveNo3mfBody;

  /// No description provided for @archiveNo3mfTitleInternal.
  ///
  /// In en, this message translates to:
  /// **'Some recent prints stayed on the printer\'s internal storage'**
  String get archiveNo3mfTitleInternal;

  /// Same banner for the H2-series / P2S case (#2780), where the slicer setting is already on and the advice above would be wrong.
  ///
  /// In en, this message translates to:
  /// **'Bambu Studio put the sliced file on the printer\'s internal storage instead of the card, so there was nothing to read over FTP. On H2-series and P2S the Print button always does that — switching the slicer setting on changes nothing. Those prints are still archived with their name and timing, just without a thumbnail or slicer metadata. For complete archives, start the print from Bambuddy or slice in OrcaSlicer — either way with a card or stick in the printer.'**
  String get archiveNo3mfBodyInternal;

  /// No description provided for @archiveNo3mfTitleNoStorage.
  ///
  /// In en, this message translates to:
  /// **'Some recent prints couldn\'t be archived — no storage in the printer'**
  String get archiveNo3mfTitleNoStorage;

  /// No description provided for @archiveNo3mfBodyNoStorage.
  ///
  /// In en, this message translates to:
  /// **'The printer reports no card or stick in its slot, so the sliced file had nowhere to land and Bambuddy had nothing to read. Insert one and the next print archives in full.'**
  String get archiveNo3mfBodyNoStorage;

  /// No description provided for @archiveNo3mfDocs.
  ///
  /// In en, this message translates to:
  /// **'See install step 4'**
  String get archiveNo3mfDocs;

  /// No description provided for @archiveNo3mfDocsWhy.
  ///
  /// In en, this message translates to:
  /// **'Why this happens'**
  String get archiveNo3mfDocsWhy;

  /// Tooltip and accessible name of the banner's close button.
  ///
  /// In en, this message translates to:
  /// **'Dismiss this notice'**
  String get archiveNo3mfDismiss;

  /// No description provided for @archiveNotSliceable.
  ///
  /// In en, this message translates to:
  /// **'This print has no source file or model, so it cannot be re-sliced.'**
  String get archiveNotSliceable;

  /// No description provided for @archiveDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get archiveDelete;

  /// No description provided for @archiveDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete print?'**
  String get archiveDeleteTitle;

  /// No description provided for @archiveDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Remove \"{name}\" from the archive.'**
  String archiveDeleteBody(String name);

  /// No description provided for @archiveDeletePurgeStats.
  ///
  /// In en, this message translates to:
  /// **'Also remove from statistics'**
  String get archiveDeletePurgeStats;

  /// No description provided for @archiveDeletePurgeStatsHint.
  ///
  /// In en, this message translates to:
  /// **'Otherwise the print is kept in your statistics totals.'**
  String get archiveDeletePurgeStatsHint;

  /// No description provided for @archiveDeleted.
  ///
  /// In en, this message translates to:
  /// **'Print deleted'**
  String get archiveDeleted;

  /// No description provided for @archiveDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete the print'**
  String get archiveDeleteFailed;

  /// No description provided for @archiveSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get archiveSelectAll;

  /// No description provided for @archiveSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 selected} other{{count} selected}}'**
  String archiveSelectedCount(int count);

  /// No description provided for @archiveDeleteSelectedTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Delete 1 print?} other{Delete {count} prints?}}'**
  String archiveDeleteSelectedTitle(int count);

  /// No description provided for @archiveDeleteSelectedBody.
  ///
  /// In en, this message translates to:
  /// **'Remove the selected prints from the archive.'**
  String get archiveDeleteSelectedBody;

  /// No description provided for @archiveDeletedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 print deleted} other{{count} prints deleted}}'**
  String archiveDeletedCount(int count);

  /// No description provided for @archiveDeleteSomeFailed.
  ///
  /// In en, this message translates to:
  /// **'{ok} deleted, {failed} failed'**
  String archiveDeleteSomeFailed(int ok, int failed);

  /// No description provided for @archivePurgeOlder.
  ///
  /// In en, this message translates to:
  /// **'Purge old prints…'**
  String get archivePurgeOlder;

  /// No description provided for @archivePurgeTitle.
  ///
  /// In en, this message translates to:
  /// **'Purge old prints'**
  String get archivePurgeTitle;

  /// No description provided for @archivePurgeOlderThan.
  ///
  /// In en, this message translates to:
  /// **'Older than'**
  String get archivePurgeOlderThan;

  /// No description provided for @archivePurgeDaysOption.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day} other{{days} days}}'**
  String archivePurgeDaysOption(int days);

  /// No description provided for @archivePurgePreview.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 print · {size}} other{{count} prints · {size}}}'**
  String archivePurgePreview(int count, String size);

  /// No description provided for @archivePurgeNothing.
  ///
  /// In en, this message translates to:
  /// **'No prints older than this.'**
  String get archivePurgeNothing;

  /// No description provided for @archivePurgePreviewError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the preview.'**
  String get archivePurgePreviewError;

  /// No description provided for @archivePurgeResult.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No prints purged} =1{1 print purged} other{{count} prints purged}}'**
  String archivePurgeResult(int count);

  /// No description provided for @pickPrinterTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a printer'**
  String get pickPrinterTitle;

  /// No description provided for @detailsShow.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get detailsShow;

  /// No description provided for @detailsHide.
  ///
  /// In en, this message translates to:
  /// **'Hide details'**
  String get detailsHide;

  /// No description provided for @cameraTooltip.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get cameraTooltip;

  /// No description provided for @cameraConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting to camera…'**
  String get cameraConnecting;

  /// No description provided for @cameraError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the camera stream'**
  String get cameraError;

  /// Camera screen in demo mode, for the one demo printer that is offline; the others show a picture
  ///
  /// In en, this message translates to:
  /// **'This demo printer is offline, so there is no camera picture.'**
  String get cameraDemoUnavailable;

  /// No description provided for @nozzleRack.
  ///
  /// In en, this message translates to:
  /// **'Nozzle rack'**
  String get nozzleRack;

  /// Screen-reader suffix of the rack position whose nozzle is on the toolhead
  ///
  /// In en, this message translates to:
  /// **'on the toolhead'**
  String get nozzleRackMounted;

  /// Screen-reader label of one nozzle rack position
  ///
  /// In en, this message translates to:
  /// **'Position {position}: {diameter} mm'**
  String nozzleRackPosition(int position, String diameter);

  /// No description provided for @nozzleRackPositionEmpty.
  ///
  /// In en, this message translates to:
  /// **'Position {position}: empty'**
  String nozzleRackPositionEmpty(int position);

  /// No description provided for @externalInputs.
  ///
  /// In en, this message translates to:
  /// **'External inputs'**
  String get externalInputs;

  /// A rack printer (H3C) with none of its per-hotend external inputs loaded
  ///
  /// In en, this message translates to:
  /// **'All {count} external inputs are empty'**
  String externalInputsEmpty(int count);

  /// No description provided for @externalSpool.
  ///
  /// In en, this message translates to:
  /// **'External spool'**
  String get externalSpool;

  /// No description provided for @traySlotEmpty.
  ///
  /// In en, this message translates to:
  /// **'Empty'**
  String get traySlotEmpty;

  /// No description provided for @traySlotUnconfigured.
  ///
  /// In en, this message translates to:
  /// **'Not set up'**
  String get traySlotUnconfigured;

  /// No description provided for @amsSlotFilament.
  ///
  /// In en, this message translates to:
  /// **'Filament'**
  String get amsSlotFilament;

  /// No description provided for @amsLoad.
  ///
  /// In en, this message translates to:
  /// **'Load'**
  String get amsLoad;

  /// No description provided for @amsUnload.
  ///
  /// In en, this message translates to:
  /// **'Unload'**
  String get amsUnload;

  /// No description provided for @amsRfidReread.
  ///
  /// In en, this message translates to:
  /// **'Re-read tag'**
  String get amsRfidReread;

  /// No description provided for @amsLoadStarted.
  ///
  /// In en, this message translates to:
  /// **'Loading filament…'**
  String get amsLoadStarted;

  /// No description provided for @amsUnloadStarted.
  ///
  /// In en, this message translates to:
  /// **'Unloading filament…'**
  String get amsUnloadStarted;

  /// No description provided for @amsRfidRereadStarted.
  ///
  /// In en, this message translates to:
  /// **'Re-reading the tag…'**
  String get amsRfidRereadStarted;

  /// No description provided for @amsFeedTitle.
  ///
  /// In en, this message translates to:
  /// **'Feed {slot} into which nozzle?'**
  String amsFeedTitle(String slot);

  /// No description provided for @amsFeedPrompt.
  ///
  /// In en, this message translates to:
  /// **'The Filament Track Switch can route this slot to either nozzle, so the printer cannot work out where the filament should go.'**
  String get amsFeedPrompt;

  /// No description provided for @amsFeedAlreadyLoaded.
  ///
  /// In en, this message translates to:
  /// **'already loaded'**
  String get amsFeedAlreadyLoaded;

  /// No description provided for @amsSwitchNotReady.
  ///
  /// In en, this message translates to:
  /// **'The Filament Track Switch is not set up yet. Assign every AMS to an inlet on the printer, then try again.'**
  String get amsSwitchNotReady;

  /// No description provided for @amsUnloadSlotNotLoaded.
  ///
  /// In en, this message translates to:
  /// **'No nozzle is fed from this slot'**
  String get amsUnloadSlotNotLoaded;

  /// No description provided for @amsUnloadAms3h.
  ///
  /// In en, this message translates to:
  /// **'Unloading slot {slot}. When the printer asks, pull the filament back out of the AMS 3H by hand.'**
  String amsUnloadAms3h(int slot);

  /// No description provided for @amsLoadAms3hEmpty.
  ///
  /// In en, this message translates to:
  /// **'Slot {slot} holds no filament. Push it into the inlet until the AMS 3H pulls it in, then load again.'**
  String amsLoadAms3hEmpty(int slot);

  /// No description provided for @dryAms3hSlots.
  ///
  /// In en, this message translates to:
  /// **'The AMS 3H dries slots {a} and {b} only'**
  String dryAms3hSlots(int a, int b);

  /// No description provided for @amsActionsWhilePrinting.
  ///
  /// In en, this message translates to:
  /// **'Unavailable while the printer is printing'**
  String get amsActionsWhilePrinting;

  /// No description provided for @amsSlotConfigure.
  ///
  /// In en, this message translates to:
  /// **'Configure slot'**
  String get amsSlotConfigure;

  /// No description provided for @amsSlotConfigTitle.
  ///
  /// In en, this message translates to:
  /// **'Slot configuration'**
  String get amsSlotConfigTitle;

  /// No description provided for @amsSlotConfigSearch.
  ///
  /// In en, this message translates to:
  /// **'Search presets'**
  String get amsSlotConfigSearch;

  /// No description provided for @amsSlotConfigColour.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get amsSlotConfigColour;

  /// No description provided for @amsSlotConfigApply.
  ///
  /// In en, this message translates to:
  /// **'Write to printer'**
  String get amsSlotConfigApply;

  /// No description provided for @amsSlotConfigStarted.
  ///
  /// In en, this message translates to:
  /// **'Configuring the slot…'**
  String get amsSlotConfigStarted;

  /// No description provided for @amsSlotConfigNameNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Slot configured, but the preset name could not be saved'**
  String get amsSlotConfigNameNotSaved;

  /// No description provided for @amsSlotConfigEmpty.
  ///
  /// In en, this message translates to:
  /// **'No filament presets available'**
  String get amsSlotConfigEmpty;

  /// No description provided for @amsSlotConfigNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No preset matches the search'**
  String get amsSlotConfigNoMatch;

  /// No description provided for @amsSlotConfigCloudHint.
  ///
  /// In en, this message translates to:
  /// **'Log in to Bambu Cloud to pick from your own presets.'**
  String get amsSlotConfigCloudHint;

  /// No description provided for @amsSlotConfigCloudAction.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get amsSlotConfigCloudAction;

  /// No description provided for @amsSlotConfigTierLocal.
  ///
  /// In en, this message translates to:
  /// **'Imported'**
  String get amsSlotConfigTierLocal;

  /// No description provided for @amsSlotConfigTierCloud.
  ///
  /// In en, this message translates to:
  /// **'Bambu Cloud'**
  String get amsSlotConfigTierCloud;

  /// No description provided for @amsSlotConfigTierBuiltin.
  ///
  /// In en, this message translates to:
  /// **'Built-in'**
  String get amsSlotConfigTierBuiltin;

  /// No description provided for @amsSlotConfigOnlyPrinter.
  ///
  /// In en, this message translates to:
  /// **'Only for {model}'**
  String amsSlotConfigOnlyPrinter(String model);

  /// No description provided for @amsSlotConfigOnlyPrinterHiding.
  ///
  /// In en, this message translates to:
  /// **'Only for {model} ({hidden} hidden)'**
  String amsSlotConfigOnlyPrinterHiding(String model, int hidden);

  /// No description provided for @amsSlotConfigModelUnknown.
  ///
  /// In en, this message translates to:
  /// **'Printer model unknown — showing every preset'**
  String get amsSlotConfigModelUnknown;

  /// No description provided for @amsSlotConfigCurrent.
  ///
  /// In en, this message translates to:
  /// **'Currently set'**
  String get amsSlotConfigCurrent;

  /// No description provided for @amsSlotConfigKProfile.
  ///
  /// In en, this message translates to:
  /// **'K profile'**
  String get amsSlotConfigKProfile;

  /// No description provided for @amsSlotConfigKProfileDefault.
  ///
  /// In en, this message translates to:
  /// **'Default (K {value})'**
  String amsSlotConfigKProfileDefault(String value);

  /// No description provided for @amsSlotConfigKProfileOther.
  ///
  /// In en, this message translates to:
  /// **'Other profiles'**
  String get amsSlotConfigKProfileOther;

  /// No description provided for @amsSlotConfigKProfileNone.
  ///
  /// In en, this message translates to:
  /// **'This printer has no stored K profiles for this nozzle'**
  String get amsSlotConfigKProfileNone;

  /// No description provided for @amsSlotConfigKProfileUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not read the printer\'s K profiles'**
  String get amsSlotConfigKProfileUnavailable;

  /// No description provided for @amsSlotConfigNozzleGuess.
  ///
  /// In en, this message translates to:
  /// **'The printer did not report its nozzle size — assuming {diameter} mm'**
  String amsSlotConfigNozzleGuess(String diameter);

  /// No description provided for @amsSlotConfigKProfileValue.
  ///
  /// In en, this message translates to:
  /// **'K {value}'**
  String amsSlotConfigKProfileValue(String value);

  /// No description provided for @amsSlotConfigColourCatalogue.
  ///
  /// In en, this message translates to:
  /// **'Catalogue colours'**
  String get amsSlotConfigColourCatalogue;

  /// No description provided for @amsSlotReset.
  ///
  /// In en, this message translates to:
  /// **'Clear slot'**
  String get amsSlotReset;

  /// No description provided for @amsSlotResetConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear this slot?'**
  String get amsSlotResetConfirmTitle;

  /// No description provided for @amsSlotResetConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'The printer forgets the filament configured here, and bambuddy forgets which preset it was.'**
  String get amsSlotResetConfirmMessage;

  /// No description provided for @amsSlotResetStarted.
  ///
  /// In en, this message translates to:
  /// **'Clearing the slot…'**
  String get amsSlotResetStarted;

  /// No description provided for @extruderLeft.
  ///
  /// In en, this message translates to:
  /// **'Left extruder'**
  String get extruderLeft;

  /// No description provided for @extruderRight.
  ///
  /// In en, this message translates to:
  /// **'Right extruder'**
  String get extruderRight;

  /// No description provided for @extruderLeftShort.
  ///
  /// In en, this message translates to:
  /// **'L'**
  String get extruderLeftShort;

  /// No description provided for @extruderRightShort.
  ///
  /// In en, this message translates to:
  /// **'R'**
  String get extruderRightShort;

  /// No description provided for @amsHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'{ams} history'**
  String amsHistoryTitle(String ams);

  /// No description provided for @amsHistoryHumidity.
  ///
  /// In en, this message translates to:
  /// **'Humidity'**
  String get amsHistoryHumidity;

  /// No description provided for @amsHistoryTemperature.
  ///
  /// In en, this message translates to:
  /// **'Temperature'**
  String get amsHistoryTemperature;

  /// No description provided for @sensorHistoryCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get sensorHistoryCurrent;

  /// No description provided for @sensorHistoryAverage.
  ///
  /// In en, this message translates to:
  /// **'Average'**
  String get sensorHistoryAverage;

  /// No description provided for @sensorHistoryMin.
  ///
  /// In en, this message translates to:
  /// **'Min'**
  String get sensorHistoryMin;

  /// No description provided for @sensorHistoryMax.
  ///
  /// In en, this message translates to:
  /// **'Max'**
  String get sensorHistoryMax;

  /// No description provided for @sensorHistoryRange6h.
  ///
  /// In en, this message translates to:
  /// **'6h'**
  String get sensorHistoryRange6h;

  /// No description provided for @sensorHistoryRange24h.
  ///
  /// In en, this message translates to:
  /// **'24h'**
  String get sensorHistoryRange24h;

  /// No description provided for @sensorHistoryRange48h.
  ///
  /// In en, this message translates to:
  /// **'48h'**
  String get sensorHistoryRange48h;

  /// No description provided for @sensorHistoryRange7d.
  ///
  /// In en, this message translates to:
  /// **'7d'**
  String get sensorHistoryRange7d;

  /// No description provided for @amsHistoryGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get amsHistoryGood;

  /// No description provided for @amsHistoryFair.
  ///
  /// In en, this message translates to:
  /// **'Fair'**
  String get amsHistoryFair;

  /// No description provided for @sensorHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No data for this range'**
  String get sensorHistoryEmpty;

  /// No description provided for @sensorHistoryError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load history'**
  String get sensorHistoryError;

  /// No description provided for @amsHistoryRecordingInfo.
  ///
  /// In en, this message translates to:
  /// **'Recorded every 5 minutes while the printer is connected'**
  String get amsHistoryRecordingInfo;

  /// No description provided for @heaterHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Temperature history'**
  String get heaterHistoryTitle;

  /// No description provided for @heaterHistoryReading.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get heaterHistoryReading;

  /// No description provided for @heaterHistoryTarget.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get heaterHistoryTarget;

  /// No description provided for @heaterHistoryRecordingInfo.
  ///
  /// In en, this message translates to:
  /// **'Recorded every minute while the printer is connected'**
  String get heaterHistoryRecordingInfo;

  /// No description provided for @doorOpen.
  ///
  /// In en, this message translates to:
  /// **'Door open'**
  String get doorOpen;

  /// No description provided for @doorClosed.
  ///
  /// In en, this message translates to:
  /// **'Door closed'**
  String get doorClosed;

  /// No description provided for @firmwareUpToDate.
  ///
  /// In en, this message translates to:
  /// **'Firmware up to date'**
  String get firmwareUpToDate;

  /// No description provided for @firmwareUpdateAvailable.
  ///
  /// In en, this message translates to:
  /// **'Firmware update available: {version}'**
  String firmwareUpdateAvailable(String version);

  /// No description provided for @statusUnavailable.
  ///
  /// In en, this message translates to:
  /// **'status unavailable'**
  String get statusUnavailable;

  /// No description provided for @statusOffline.
  ///
  /// In en, this message translates to:
  /// **'OFFLINE'**
  String get statusOffline;

  /// No description provided for @online.
  ///
  /// In en, this message translates to:
  /// **'online'**
  String get online;

  /// No description provided for @offline.
  ///
  /// In en, this message translates to:
  /// **'offline'**
  String get offline;

  /// No description provided for @widgetNoPrinter.
  ///
  /// In en, this message translates to:
  /// **'No printer'**
  String get widgetNoPrinter;

  /// No description provided for @widgetStatusPrinting.
  ///
  /// In en, this message translates to:
  /// **'Printing'**
  String get widgetStatusPrinting;

  /// No description provided for @widgetStatusPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get widgetStatusPaused;

  /// No description provided for @widgetStatusFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get widgetStatusFinished;

  /// No description provided for @widgetStatusIdle.
  ///
  /// In en, this message translates to:
  /// **'Idle'**
  String get widgetStatusIdle;

  /// No description provided for @widgetStatusOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get widgetStatusOffline;

  /// No description provided for @widgetStatusError.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get widgetStatusError;

  /// No description provided for @widgetMultiTitle.
  ///
  /// In en, this message translates to:
  /// **'Printers'**
  String get widgetMultiTitle;

  /// No description provided for @widgetMultiActive.
  ///
  /// In en, this message translates to:
  /// **'{active}/{total} active'**
  String widgetMultiActive(int active, int total);

  /// No description provided for @widgetMultiIdleCount.
  ///
  /// In en, this message translates to:
  /// **'{count} idle'**
  String widgetMultiIdleCount(int count);

  /// No description provided for @widgetMultiOfflineCount.
  ///
  /// In en, this message translates to:
  /// **'{count} offline'**
  String widgetMultiOfflineCount(int count);

  /// No description provided for @remaining.
  ///
  /// In en, this message translates to:
  /// **'{time} left'**
  String remaining(String time);

  /// No description provided for @eta.
  ///
  /// In en, this message translates to:
  /// **'ETA {time}'**
  String eta(String time);

  /// No description provided for @durationMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes}min'**
  String durationMinutes(int minutes);

  /// No description provided for @durationHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours}h {minutes}min'**
  String durationHoursMinutes(int hours, int minutes);

  /// No description provided for @durationHours.
  ///
  /// In en, this message translates to:
  /// **'{hours}h'**
  String durationHours(int hours);

  /// No description provided for @durationSeconds.
  ///
  /// In en, this message translates to:
  /// **'{seconds}s'**
  String durationSeconds(int seconds);

  /// No description provided for @connectToServer.
  ///
  /// In en, this message translates to:
  /// **'Connect to server'**
  String get connectToServer;

  /// No description provided for @serverAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'bambuddy server address'**
  String get serverAddressLabel;

  /// No description provided for @serverAddressHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 192.168.1.10:8000'**
  String get serverAddressHint;

  /// No description provided for @serverAddressHelper.
  ///
  /// In en, this message translates to:
  /// **'Remote access: use HTTPS via a reverse proxy'**
  String get serverAddressHelper;

  /// No description provided for @testConnection.
  ///
  /// In en, this message translates to:
  /// **'Test connection'**
  String get testConnection;

  /// No description provided for @serverRequiresAuth.
  ///
  /// In en, this message translates to:
  /// **'The server requires authentication'**
  String get serverRequiresAuth;

  /// No description provided for @authModeApiKey.
  ///
  /// In en, this message translates to:
  /// **'API key (recommended)'**
  String get authModeApiKey;

  /// No description provided for @authModeLogin.
  ///
  /// In en, this message translates to:
  /// **'Username & password'**
  String get authModeLogin;

  /// No description provided for @apiKeyExplain.
  ///
  /// In en, this message translates to:
  /// **'An API key does not expire and has limited permissions — create one on the server: Settings → API Keys.'**
  String get apiKeyExplain;

  /// No description provided for @apiKeyLabel.
  ///
  /// In en, this message translates to:
  /// **'API key'**
  String get apiKeyLabel;

  /// No description provided for @saveAndConnect.
  ///
  /// In en, this message translates to:
  /// **'Save and connect'**
  String get saveAndConnect;

  /// No description provided for @loginExplain.
  ///
  /// In en, this message translates to:
  /// **'A login session expires after 24 h. Tick “Remember me” to have the app sign in again automatically.'**
  String get loginExplain;

  /// No description provided for @usernameLabel.
  ///
  /// In en, this message translates to:
  /// **'Username or email'**
  String get usernameLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @rememberMe.
  ///
  /// In en, this message translates to:
  /// **'Remember me'**
  String get rememberMe;

  /// No description provided for @rememberMeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The password is stored in encrypted storage (Android Keystore)'**
  String get rememberMeSubtitle;

  /// No description provided for @signInAndConnect.
  ///
  /// In en, this message translates to:
  /// **'Sign in and connect'**
  String get signInAndConnect;

  /// Heading of the second login step, shown after the server answered requires_2fa
  ///
  /// In en, this message translates to:
  /// **'Two-factor authentication'**
  String get twoFactorTitle;

  /// No description provided for @twoFactorMethodTotp.
  ///
  /// In en, this message translates to:
  /// **'Authenticator'**
  String get twoFactorMethodTotp;

  /// No description provided for @twoFactorMethodEmail.
  ///
  /// In en, this message translates to:
  /// **'E-mail'**
  String get twoFactorMethodEmail;

  /// No description provided for @twoFactorMethodBackup.
  ///
  /// In en, this message translates to:
  /// **'Backup code'**
  String get twoFactorMethodBackup;

  /// No description provided for @twoFactorExplainTotp.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code from your authenticator app.'**
  String get twoFactorExplainTotp;

  /// No description provided for @twoFactorExplainEmail.
  ///
  /// In en, this message translates to:
  /// **'Have the server e-mail you a 6-digit code, then enter it here.'**
  String get twoFactorExplainEmail;

  /// No description provided for @twoFactorExplainEmailSent.
  ///
  /// In en, this message translates to:
  /// **'A 6-digit code has been sent to the address on your account. It expires in 10 minutes.'**
  String get twoFactorExplainEmailSent;

  /// No description provided for @twoFactorExplainBackup.
  ///
  /// In en, this message translates to:
  /// **'Enter one of the 8-character backup codes you saved when setting up 2FA. Each one works once.'**
  String get twoFactorExplainBackup;

  /// No description provided for @twoFactorCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get twoFactorCodeLabel;

  /// No description provided for @twoFactorSendEmail.
  ///
  /// In en, this message translates to:
  /// **'E-mail me a code'**
  String get twoFactorSendEmail;

  /// No description provided for @twoFactorResendEmail.
  ///
  /// In en, this message translates to:
  /// **'Send another code'**
  String get twoFactorResendEmail;

  /// No description provided for @twoFactorVerify.
  ///
  /// In en, this message translates to:
  /// **'Confirm and connect'**
  String get twoFactorVerify;

  /// No description provided for @twoFactorBack.
  ///
  /// In en, this message translates to:
  /// **'Use a different account'**
  String get twoFactorBack;

  /// Why remember-me does nothing for a 2FA account; shown under the code field
  ///
  /// In en, this message translates to:
  /// **'The app cannot renew a 2FA session on its own, so it will ask again when this one expires. An API key does not expire and skips this step.'**
  String get twoFactorSessionNote;

  /// No description provided for @tryDemo.
  ///
  /// In en, this message translates to:
  /// **'Try the demo'**
  String get tryDemo;

  /// No description provided for @customCaTrusted.
  ///
  /// In en, this message translates to:
  /// **'Trusted CA: {name}'**
  String customCaTrusted(String name);

  /// No description provided for @customCaRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove CA certificate'**
  String get customCaRemove;

  /// No description provided for @certificateImport.
  ///
  /// In en, this message translates to:
  /// **'Import certificate'**
  String get certificateImport;

  /// No description provided for @certificateInvalid.
  ///
  /// In en, this message translates to:
  /// **'This file holds no certificate'**
  String get certificateInvalid;

  /// No description provided for @clientCertInvalid.
  ///
  /// In en, this message translates to:
  /// **'This file holds no certificate with its key'**
  String get clientCertInvalid;

  /// No description provided for @customCaPickFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the file'**
  String get customCaPickFailed;

  /// No description provided for @clientCertInUse.
  ///
  /// In en, this message translates to:
  /// **'Client certificate: {name}'**
  String clientCertInUse(String name);

  /// No description provided for @clientCertRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove client certificate'**
  String get clientCertRemove;

  /// No description provided for @clientCertWrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Wrong certificate password'**
  String get clientCertWrongPassword;

  /// No description provided for @clientCertPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Certificate password'**
  String get clientCertPasswordTitle;

  /// No description provided for @certificatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Certificates'**
  String get certificatesTitle;

  /// No description provided for @customCaRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove the CA certificate?'**
  String get customCaRemoveTitle;

  /// No description provided for @customCaRemoveMessage.
  ///
  /// In en, this message translates to:
  /// **'The app will stop trusting servers it signed.'**
  String get customCaRemoveMessage;

  /// No description provided for @clientCertRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove the client certificate?'**
  String get clientCertRemoveTitle;

  /// No description provided for @clientCertRemoveMessage.
  ///
  /// In en, this message translates to:
  /// **'A server that asks for it will refuse the app.'**
  String get clientCertRemoveMessage;

  /// No description provided for @certificatesRemoveAll.
  ///
  /// In en, this message translates to:
  /// **'Remove all certificates'**
  String get certificatesRemoveAll;

  /// No description provided for @certificatesRemoveAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove all certificates?'**
  String get certificatesRemoveAllTitle;

  /// No description provided for @certificatesRemoveAllMessage.
  ///
  /// In en, this message translates to:
  /// **'The app will stop reaching servers that need them.'**
  String get certificatesRemoveAllMessage;

  /// No description provided for @certificateRemoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get certificateRemoveConfirm;

  /// No description provided for @scanApiKeyTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan API key'**
  String get scanApiKeyTitle;

  /// No description provided for @scanApiKeyHint.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at the API key QR code'**
  String get scanApiKeyHint;

  /// No description provided for @cameraPermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Camera access needed'**
  String get cameraPermissionTitle;

  /// No description provided for @cameraPermissionBody.
  ///
  /// In en, this message translates to:
  /// **'Allow camera access to scan QR codes.'**
  String get cameraPermissionBody;

  /// Name of the QR scanner's button that switches the phone's flashlight on and off
  ///
  /// In en, this message translates to:
  /// **'Flashlight'**
  String get scannerTorch;

  /// No description provided for @errMissingUrl.
  ///
  /// In en, this message translates to:
  /// **'Enter the server address'**
  String get errMissingUrl;

  /// No description provided for @errMissingApiKey.
  ///
  /// In en, this message translates to:
  /// **'Enter the API key'**
  String get errMissingApiKey;

  /// No description provided for @errMissingCredentials.
  ///
  /// In en, this message translates to:
  /// **'Enter username and password'**
  String get errMissingCredentials;

  /// No description provided for @errRequiresServerSetup.
  ///
  /// In en, this message translates to:
  /// **'The server needs initial setup — finish it in a browser and come back here.'**
  String get errRequiresServerSetup;

  /// No description provided for @errServerUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Server unreachable'**
  String get errServerUnreachable;

  /// No description provided for @errUnauthorized.
  ///
  /// In en, this message translates to:
  /// **'Not authorized'**
  String get errUnauthorized;

  /// No description provided for @errForbidden.
  ///
  /// In en, this message translates to:
  /// **'Not allowed — the server refused this action'**
  String get errForbidden;

  /// No description provided for @errForbiddenDetail.
  ///
  /// In en, this message translates to:
  /// **'Not allowed: {reason}'**
  String errForbiddenDetail(String reason);

  /// No description provided for @errApiKeyOwnerDisabled.
  ///
  /// In en, this message translates to:
  /// **'The account that owns this API key has been deactivated or deleted — the key stays refused until that account is restored.'**
  String get errApiKeyOwnerDisabled;

  /// No description provided for @errBadResponse.
  ///
  /// In en, this message translates to:
  /// **'Server returned error {code}'**
  String errBadResponse(int code);

  /// No description provided for @errBadCertificate.
  ///
  /// In en, this message translates to:
  /// **'The server\'s certificate is not trusted'**
  String get errBadCertificate;

  /// No description provided for @errClientCertRefused.
  ///
  /// In en, this message translates to:
  /// **'The server needs a valid client certificate'**
  String get errClientCertRefused;

  /// No description provided for @errConnection.
  ///
  /// In en, this message translates to:
  /// **'Connection error'**
  String get errConnection;

  /// No description provided for @errMalformedResponse.
  ///
  /// In en, this message translates to:
  /// **'Malformed server response'**
  String get errMalformedResponse;

  /// No description provided for @errNotBambuddy.
  ///
  /// In en, this message translates to:
  /// **'This address is not a Bambuddy-compatible server — check the port and remove any path after it.'**
  String get errNotBambuddy;

  /// No description provided for @errInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Invalid username or password'**
  String get errInvalidCredentials;

  /// No description provided for @errTwoFactorUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Account requires 2FA — not supported in this version. Use an API key (Settings → API Keys on the server).'**
  String get errTwoFactorUnsupported;

  /// No description provided for @errTwoFactorCodeRejected.
  ///
  /// In en, this message translates to:
  /// **'Wrong code — check it and try again.'**
  String get errTwoFactorCodeRejected;

  /// No description provided for @errTwoFactorChallengeExpired.
  ///
  /// In en, this message translates to:
  /// **'The sign-in attempt expired — enter your password again to get a new code.'**
  String get errTwoFactorChallengeExpired;

  /// No description provided for @errTwoFactorMethodUnavailable.
  ///
  /// In en, this message translates to:
  /// **'That method is not available on this account — pick another one.'**
  String get errTwoFactorMethodUnavailable;

  /// No description provided for @errTwoFactorEmailUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The server could not send the code — it has no e-mail set up, or your account has no address. Use another method.'**
  String get errTwoFactorEmailUnavailable;

  /// No description provided for @errMissingTwoFactorCode.
  ///
  /// In en, this message translates to:
  /// **'Enter the code'**
  String get errMissingTwoFactorCode;

  /// No description provided for @errApiKeyRejected.
  ///
  /// In en, this message translates to:
  /// **'API key rejected — check the key and its scope (can_read_status required)'**
  String get errApiKeyRejected;

  /// No description provided for @errTooManyAttempts.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts — the server is blocking sign-in for a few minutes. Wait and try again, or use an API key.'**
  String get errTooManyAttempts;

  /// No description provided for @notifOngoingBody.
  ///
  /// In en, this message translates to:
  /// **'{percent}% · ETA {eta}'**
  String notifOngoingBody(int percent, String eta);

  /// No description provided for @demoSettingsSection.
  ///
  /// In en, this message translates to:
  /// **'Demo'**
  String get demoSettingsSection;

  /// No description provided for @demoPrintingCountTitle.
  ///
  /// In en, this message translates to:
  /// **'Printers printing'**
  String get demoPrintingCountTitle;

  /// No description provided for @demoPrintingCountDesc.
  ///
  /// In en, this message translates to:
  /// **'How many of the demo\'s printers run a print at the same time — for seeing what several do to the dashboard and to the ongoing notification.'**
  String get demoPrintingCountDesc;

  /// No description provided for @notifOngoingMultiBody.
  ///
  /// In en, this message translates to:
  /// **'{printer} ({percent}% · ETA {eta})'**
  String notifOngoingMultiBody(String printer, int percent, String eta);

  /// No description provided for @notifOngoingMultiBodyNoEta.
  ///
  /// In en, this message translates to:
  /// **'{printer} ({percent}%)'**
  String notifOngoingMultiBodyNoEta(String printer, int percent);

  /// No description provided for @printFinishedTitle.
  ///
  /// In en, this message translates to:
  /// **'Print finished'**
  String get printFinishedTitle;

  /// No description provided for @printFinishedBody.
  ///
  /// In en, this message translates to:
  /// **'{name} is done'**
  String printFinishedBody(String name);

  /// No description provided for @printFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Print failed'**
  String get printFailedTitle;

  /// No description provided for @printFailedBody.
  ///
  /// In en, this message translates to:
  /// **'{name} failed'**
  String printFailedBody(String name);

  /// No description provided for @notifStartedTitle.
  ///
  /// In en, this message translates to:
  /// **'Print started'**
  String get notifStartedTitle;

  /// No description provided for @notifStartedBody.
  ///
  /// In en, this message translates to:
  /// **'{name} started printing'**
  String notifStartedBody(String name);

  /// No description provided for @notifFirstLayerTitle.
  ///
  /// In en, this message translates to:
  /// **'First layer done'**
  String get notifFirstLayerTitle;

  /// No description provided for @notifFirstLayerBody.
  ///
  /// In en, this message translates to:
  /// **'{name} finished its first layer'**
  String notifFirstLayerBody(String name);

  /// No description provided for @notifMilestoneTitle.
  ///
  /// In en, this message translates to:
  /// **'{percent}% printed'**
  String notifMilestoneTitle(int percent);

  /// No description provided for @notifMilestoneBody.
  ///
  /// In en, this message translates to:
  /// **'{name} is {percent}% done'**
  String notifMilestoneBody(String name, int percent);

  /// No description provided for @notifPlateTitle.
  ///
  /// In en, this message translates to:
  /// **'Plate not empty'**
  String get notifPlateTitle;

  /// No description provided for @notifPlateBody.
  ///
  /// In en, this message translates to:
  /// **'{printer} needs the plate cleared before the next job'**
  String notifPlateBody(String printer);

  /// No description provided for @notifOfflineTitle.
  ///
  /// In en, this message translates to:
  /// **'Printer offline'**
  String get notifOfflineTitle;

  /// No description provided for @notifOfflineBody.
  ///
  /// In en, this message translates to:
  /// **'{printer} lost connection'**
  String notifOfflineBody(String printer);

  /// No description provided for @notifErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Printer error'**
  String get notifErrorTitle;

  /// No description provided for @notifErrorBody.
  ///
  /// In en, this message translates to:
  /// **'{printer}: {detail}'**
  String notifErrorBody(String printer, String detail);

  /// No description provided for @notifLowFilamentTitle.
  ///
  /// In en, this message translates to:
  /// **'Low filament'**
  String get notifLowFilamentTitle;

  /// No description provided for @notifLowFilamentBody.
  ///
  /// In en, this message translates to:
  /// **'{printer} has {percent}% filament left'**
  String notifLowFilamentBody(String printer, int percent);

  /// No description provided for @notifHumidityTitle.
  ///
  /// In en, this message translates to:
  /// **'AMS humidity high'**
  String get notifHumidityTitle;

  /// No description provided for @notifHumidityHtTitle.
  ///
  /// In en, this message translates to:
  /// **'AMS-HT humidity high'**
  String get notifHumidityHtTitle;

  /// No description provided for @notifHumidityBody.
  ///
  /// In en, this message translates to:
  /// **'{printer} AMS humidity is {value}%'**
  String notifHumidityBody(String printer, int value);

  /// No description provided for @notifBedCooledTitle.
  ///
  /// In en, this message translates to:
  /// **'Bed cooled'**
  String get notifBedCooledTitle;

  /// No description provided for @notifBedCooledBody.
  ///
  /// In en, this message translates to:
  /// **'{printer} bed cooled to {temp}°C'**
  String notifBedCooledBody(String printer, int temp);

  /// No description provided for @notifSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifSettingsTitle;

  /// No description provided for @notifSettingsHint.
  ///
  /// In en, this message translates to:
  /// **'Choose which events trigger a notification. Changes apply the next time background monitoring starts.'**
  String get notifSettingsHint;

  /// No description provided for @notifMasterTitle.
  ///
  /// In en, this message translates to:
  /// **'Event notifications'**
  String get notifMasterTitle;

  /// No description provided for @notifMasterDesc.
  ///
  /// In en, this message translates to:
  /// **'Turn off to silence all alerts. The ongoing print-progress notification stays.'**
  String get notifMasterDesc;

  /// No description provided for @notifEventsHeader.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get notifEventsHeader;

  /// No description provided for @notifExtrasHeader.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get notifExtrasHeader;

  /// No description provided for @notifFinishPhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'Photo of the finished print'**
  String get notifFinishPhotoTitle;

  /// No description provided for @notifFinishPhotoDesc.
  ///
  /// In en, this message translates to:
  /// **'Adds the shot the server takes when a print ends to the finished/failed notification, once it arrives'**
  String get notifFinishPhotoDesc;

  /// No description provided for @alarmHeader.
  ///
  /// In en, this message translates to:
  /// **'Alarm'**
  String get alarmHeader;

  /// No description provided for @alarmTitle.
  ///
  /// In en, this message translates to:
  /// **'Wake me with an alarm'**
  String get alarmTitle;

  /// No description provided for @alarmDesc.
  ///
  /// In en, this message translates to:
  /// **'Rings over the lock screen until you stop it'**
  String get alarmDesc;

  /// No description provided for @alarmEvtFinished.
  ///
  /// In en, this message translates to:
  /// **'Print finished'**
  String get alarmEvtFinished;

  /// No description provided for @alarmEvtFinishedDesc.
  ///
  /// In en, this message translates to:
  /// **'A print ended successfully'**
  String get alarmEvtFinishedDesc;

  /// No description provided for @alarmEvtBlocked.
  ///
  /// In en, this message translates to:
  /// **'Print stopped by a fault'**
  String get alarmEvtBlocked;

  /// No description provided for @alarmEvtBlockedDesc.
  ///
  /// In en, this message translates to:
  /// **'A fault paused or stopped the print, or the print failed'**
  String get alarmEvtBlockedDesc;

  /// No description provided for @alarmEvtDrying.
  ///
  /// In en, this message translates to:
  /// **'Drying finished'**
  String get alarmEvtDrying;

  /// No description provided for @alarmEvtDryingDesc.
  ///
  /// In en, this message translates to:
  /// **'An AMS drying cycle ran to its end'**
  String get alarmEvtDryingDesc;

  /// No description provided for @alarmWindowTitle.
  ///
  /// In en, this message translates to:
  /// **'Only between set hours'**
  String get alarmWindowTitle;

  /// No description provided for @alarmWindowDesc.
  ///
  /// In en, this message translates to:
  /// **'Outside these hours the alarm stays silent'**
  String get alarmWindowDesc;

  /// No description provided for @alarmWindowFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get alarmWindowFrom;

  /// No description provided for @alarmWindowTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get alarmWindowTo;

  /// No description provided for @alarmRingFor.
  ///
  /// In en, this message translates to:
  /// **'Rings for {minutes} min'**
  String alarmRingFor(int minutes);

  /// No description provided for @alarmRingForDesc.
  ///
  /// In en, this message translates to:
  /// **'Then it stops on its own'**
  String get alarmRingForDesc;

  /// No description provided for @alarmMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String alarmMinutes(int minutes);

  /// No description provided for @alarmStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get alarmStop;

  /// No description provided for @alarmTest.
  ///
  /// In en, this message translates to:
  /// **'Test alarm'**
  String get alarmTest;

  /// No description provided for @alarmTestBody.
  ///
  /// In en, this message translates to:
  /// **'This is how the alarm sounds'**
  String get alarmTestBody;

  /// No description provided for @alarmTestFailed.
  ///
  /// In en, this message translates to:
  /// **'The alarm could not ring. Check that notifications are on.'**
  String get alarmTestFailed;

  /// No description provided for @alarmFullScreenNeeded.
  ///
  /// In en, this message translates to:
  /// **'Without permission the alarm will not cover the lock screen'**
  String get alarmFullScreenNeeded;

  /// No description provided for @alarmFullScreenAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get alarmFullScreenAllow;

  /// No description provided for @alarmHoursHeader.
  ///
  /// In en, this message translates to:
  /// **'Hours'**
  String get alarmHoursHeader;

  /// No description provided for @alarmLengthHeader.
  ///
  /// In en, this message translates to:
  /// **'How long'**
  String get alarmLengthHeader;

  /// No description provided for @alarmSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'What rings it, at which hours and for how long'**
  String get alarmSettingsSubtitle;

  /// No description provided for @alarmExcludedLocationsHeader.
  ///
  /// In en, this message translates to:
  /// **'Excluded locations'**
  String get alarmExcludedLocationsHeader;

  /// No description provided for @alarmExcludedPrintersHeader.
  ///
  /// In en, this message translates to:
  /// **'Excluded printers'**
  String get alarmExcludedPrintersHeader;

  /// No description provided for @alarmExcludeLocationDesc.
  ///
  /// In en, this message translates to:
  /// **'No printer here rings the alarm'**
  String get alarmExcludeLocationDesc;

  /// No description provided for @alarmExcludePrinterDesc.
  ///
  /// In en, this message translates to:
  /// **'This printer never rings the alarm'**
  String get alarmExcludePrinterDesc;

  /// No description provided for @alarmExcludedWithLocation.
  ///
  /// In en, this message translates to:
  /// **'Excluded with {location}'**
  String alarmExcludedWithLocation(String location);

  /// No description provided for @notifThresholdsHeader.
  ///
  /// In en, this message translates to:
  /// **'Thresholds'**
  String get notifThresholdsHeader;

  /// No description provided for @notifEvtStarted.
  ///
  /// In en, this message translates to:
  /// **'Print started'**
  String get notifEvtStarted;

  /// No description provided for @notifEvtStartedDesc.
  ///
  /// In en, this message translates to:
  /// **'When a print begins'**
  String get notifEvtStartedDesc;

  /// No description provided for @notifEvtFinished.
  ///
  /// In en, this message translates to:
  /// **'Print finished'**
  String get notifEvtFinished;

  /// No description provided for @notifEvtFinishedDesc.
  ///
  /// In en, this message translates to:
  /// **'When a print completes successfully'**
  String get notifEvtFinishedDesc;

  /// No description provided for @notifEvtFailed.
  ///
  /// In en, this message translates to:
  /// **'Print failed'**
  String get notifEvtFailed;

  /// No description provided for @notifEvtFailedDesc.
  ///
  /// In en, this message translates to:
  /// **'When a print fails'**
  String get notifEvtFailedDesc;

  /// No description provided for @notifEvtFirstLayer.
  ///
  /// In en, this message translates to:
  /// **'First layer done'**
  String get notifEvtFirstLayer;

  /// No description provided for @notifEvtFirstLayerDesc.
  ///
  /// In en, this message translates to:
  /// **'When the first layer finishes'**
  String get notifEvtFirstLayerDesc;

  /// No description provided for @notifEvtMilestones.
  ///
  /// In en, this message translates to:
  /// **'Progress milestones'**
  String get notifEvtMilestones;

  /// No description provided for @notifEvtMilestonesDesc.
  ///
  /// In en, this message translates to:
  /// **'At 25%, 50% and 75%'**
  String get notifEvtMilestonesDesc;

  /// No description provided for @notifEvtPlate.
  ///
  /// In en, this message translates to:
  /// **'Plate not empty'**
  String get notifEvtPlate;

  /// No description provided for @notifEvtPlateDesc.
  ///
  /// In en, this message translates to:
  /// **'When the plate must be cleared before the next job'**
  String get notifEvtPlateDesc;

  /// No description provided for @notifEvtOffline.
  ///
  /// In en, this message translates to:
  /// **'Printer offline'**
  String get notifEvtOffline;

  /// No description provided for @notifEvtOfflineDesc.
  ///
  /// In en, this message translates to:
  /// **'When a printer loses connection'**
  String get notifEvtOfflineDesc;

  /// No description provided for @notifEvtError.
  ///
  /// In en, this message translates to:
  /// **'Printer error (HMS)'**
  String get notifEvtError;

  /// No description provided for @notifEvtErrorDesc.
  ///
  /// In en, this message translates to:
  /// **'When the printer reports an HMS error'**
  String get notifEvtErrorDesc;

  /// No description provided for @notifEvtLowFilament.
  ///
  /// In en, this message translates to:
  /// **'Low filament'**
  String get notifEvtLowFilament;

  /// No description provided for @notifEvtLowFilamentDesc.
  ///
  /// In en, this message translates to:
  /// **'When remaining filament drops below the threshold'**
  String get notifEvtLowFilamentDesc;

  /// No description provided for @notifEvtHumidity.
  ///
  /// In en, this message translates to:
  /// **'AMS humidity high'**
  String get notifEvtHumidity;

  /// No description provided for @notifEvtHumidityDesc.
  ///
  /// In en, this message translates to:
  /// **'When AMS humidity rises above the threshold'**
  String get notifEvtHumidityDesc;

  /// No description provided for @notifEvtBedCooled.
  ///
  /// In en, this message translates to:
  /// **'Bed cooled'**
  String get notifEvtBedCooled;

  /// No description provided for @notifEvtBedCooledDesc.
  ///
  /// In en, this message translates to:
  /// **'When the bed cools down after a print'**
  String get notifEvtBedCooledDesc;

  /// No description provided for @notifBedCooledThreshold.
  ///
  /// In en, this message translates to:
  /// **'Bed cooled below {temp}°C'**
  String notifBedCooledThreshold(int temp);

  /// What the next-pause item of the print panel says while the server gives no minutes: the layer the pause is on.
  ///
  /// In en, this message translates to:
  /// **'layer {layer}'**
  String printPauseAtLayer(int layer);

  /// Screen reader text of the next-pause item: minutes to the pause and its layer.
  ///
  /// In en, this message translates to:
  /// **'Next pause in {duration}, at layer {layer}'**
  String printPauseA11yIn(String duration, int layer);

  /// Screen reader text of the next-pause item while the server gives no minutes.
  ///
  /// In en, this message translates to:
  /// **'Next pause at layer {layer}'**
  String printPauseA11yLayer(int layer);

  /// Subtitle of the Pause warning entry in the server settings hub.
  ///
  /// In en, this message translates to:
  /// **'How long before a pause to warn'**
  String get serverSettingsPauseWarningSubtitle;

  /// Title of the pause warning screen and of its entry in the server settings hub.
  ///
  /// In en, this message translates to:
  /// **'Pause warning'**
  String get pauseWarningTitle;

  /// Label of the slider that sets the server's pause warning lead time.
  ///
  /// In en, this message translates to:
  /// **'Warn {duration} before a pause'**
  String pauseWarningLabel(String duration);

  /// What the pause warning setting is: shared with the server, not a phone preference.
  ///
  /// In en, this message translates to:
  /// **'A server setting: it also sets when the server itself warns, and applies to every device.'**
  String get pauseWarningDesc;

  /// Label of the pause coming up switch in the notification events list.
  ///
  /// In en, this message translates to:
  /// **'Pause coming up'**
  String get notifEvtPauseUpcoming;

  /// Description under the pause coming up switch.
  ///
  /// In en, this message translates to:
  /// **'Warns before a pause the slicer put into the print'**
  String get notifEvtPauseUpcomingDesc;

  /// Title of the notification posted before a slicer pause.
  ///
  /// In en, this message translates to:
  /// **'Pause coming up'**
  String get notifPauseUpcomingTitle;

  /// Body of the notification posted before a slicer pause: the job, the minutes to it and its layer.
  ///
  /// In en, this message translates to:
  /// **'{name}: pause in {minutes, plural, =0{under a minute} one{{minutes} minute} other{{minutes} minutes}}, at layer {layer}'**
  String notifPauseUpcomingBody(String name, int minutes, int layer);

  /// No description provided for @notifHumidityThreshold.
  ///
  /// In en, this message translates to:
  /// **'AMS humidity above {value}%'**
  String notifHumidityThreshold(int value);

  /// No description provided for @notifLowFilamentThreshold.
  ///
  /// In en, this message translates to:
  /// **'Low filament below {percent}%'**
  String notifLowFilamentThreshold(int percent);

  /// No description provided for @notifEventsMenu.
  ///
  /// In en, this message translates to:
  /// **'Notification events'**
  String get notifEventsMenu;

  /// No description provided for @hmsViewInWiki.
  ///
  /// In en, this message translates to:
  /// **'Open in Bambu wiki'**
  String get hmsViewInWiki;

  /// No description provided for @hmsErrorsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 error} other{{count} errors}}'**
  String hmsErrorsCount(int count);

  /// No description provided for @hmsDismissAll.
  ///
  /// In en, this message translates to:
  /// **'Dismiss all'**
  String get hmsDismissAll;

  /// No description provided for @hmsDismissed.
  ///
  /// In en, this message translates to:
  /// **'Errors cleared on the printer'**
  String get hmsDismissed;

  /// No description provided for @hmsStillReported.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The printer still reports 1 error} other{The printer still reports {count} errors}}'**
  String hmsStillReported(int count);

  /// No description provided for @hmsActionSent.
  ///
  /// In en, this message translates to:
  /// **'Sent to the printer'**
  String get hmsActionSent;

  /// No description provided for @hmsActionNotAcknowledged.
  ///
  /// In en, this message translates to:
  /// **'The printer did not confirm the action — check its screen'**
  String get hmsActionNotAcknowledged;

  /// No description provided for @hmsStopConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Stop the print?'**
  String get hmsStopConfirmTitle;

  /// No description provided for @hmsStopConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'{printer} will abandon the print job. This cannot be undone.'**
  String hmsStopConfirmBody(String printer);

  /// No description provided for @hmsStopConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Stop printing'**
  String get hmsStopConfirmAction;

  /// No description provided for @hmsActionResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get hmsActionResume;

  /// No description provided for @hmsActionResumeDefects.
  ///
  /// In en, this message translates to:
  /// **'Resume anyway'**
  String get hmsActionResumeDefects;

  /// No description provided for @hmsActionResumeSolved.
  ///
  /// In en, this message translates to:
  /// **'Fixed, resume'**
  String get hmsActionResumeSolved;

  /// No description provided for @hmsActionProblemSolvedResume.
  ///
  /// In en, this message translates to:
  /// **'Fixed, resume'**
  String get hmsActionProblemSolvedResume;

  /// No description provided for @hmsActionFilamentLoadedResume.
  ///
  /// In en, this message translates to:
  /// **'Loaded, resume'**
  String get hmsActionFilamentLoadedResume;

  /// No description provided for @hmsActionProceed.
  ///
  /// In en, this message translates to:
  /// **'Proceed'**
  String get hmsActionProceed;

  /// No description provided for @hmsActionStopPrinting.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get hmsActionStopPrinting;

  /// No description provided for @hmsActionIgnoreResume.
  ///
  /// In en, this message translates to:
  /// **'Ignore, resume'**
  String get hmsActionIgnoreResume;

  /// No description provided for @hmsActionIgnoreNoReminder.
  ///
  /// In en, this message translates to:
  /// **'Ignore always'**
  String get hmsActionIgnoreNoReminder;

  /// No description provided for @hmsActionDontRemind.
  ///
  /// In en, this message translates to:
  /// **'Don\'t remind'**
  String get hmsActionDontRemind;

  /// No description provided for @hmsActionNoReminder.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get hmsActionNoReminder;

  /// No description provided for @hmsActionFilamentExtruded.
  ///
  /// In en, this message translates to:
  /// **'Extruded'**
  String get hmsActionFilamentExtruded;

  /// No description provided for @hmsActionRetryFilamentExtruded.
  ///
  /// In en, this message translates to:
  /// **'Not yet, retry'**
  String get hmsActionRetryFilamentExtruded;

  /// No description provided for @hmsActionContinue.
  ///
  /// In en, this message translates to:
  /// **'Done, continue'**
  String get hmsActionContinue;

  /// No description provided for @hmsActionRetrySolved.
  ///
  /// In en, this message translates to:
  /// **'Fixed, retry'**
  String get hmsActionRetrySolved;

  /// No description provided for @hmsActionDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get hmsActionDone;

  /// No description provided for @hmsActionRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get hmsActionRetry;

  /// No description provided for @hmsActionResumePlain.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get hmsActionResumePlain;

  /// No description provided for @hmsActionConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get hmsActionConfirm;

  /// No description provided for @hmsActionAbort.
  ///
  /// In en, this message translates to:
  /// **'Abort'**
  String get hmsActionAbort;

  /// No description provided for @hmsActionOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get hmsActionOk;

  /// No description provided for @hmsActionRecheck.
  ///
  /// In en, this message translates to:
  /// **'Recheck'**
  String get hmsActionRecheck;

  /// No description provided for @hmsActionTurnOffFireAlarm.
  ///
  /// In en, this message translates to:
  /// **'Turn off alarm'**
  String get hmsActionTurnOffFireAlarm;

  /// No description provided for @hmsActionStopDrying.
  ///
  /// In en, this message translates to:
  /// **'Stop drying'**
  String get hmsActionStopDrying;

  /// No description provided for @hmsActionDisablePurification.
  ///
  /// In en, this message translates to:
  /// **'Disable purification'**
  String get hmsActionDisablePurification;

  /// No description provided for @batteryOptTitle.
  ///
  /// In en, this message translates to:
  /// **'Reliable background notifications'**
  String get batteryOptTitle;

  /// No description provided for @batteryOptBody.
  ///
  /// In en, this message translates to:
  /// **'To keep print notifications working when the app is in the background, allow Bambuddy to run without battery restrictions. On Samsung phones this is essential.'**
  String get batteryOptBody;

  /// No description provided for @batteryOptAllow.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get batteryOptAllow;

  /// No description provided for @batteryOptLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get batteryOptLater;

  /// No description provided for @batteryOptMenu.
  ///
  /// In en, this message translates to:
  /// **'Background notifications'**
  String get batteryOptMenu;

  /// No description provided for @notificationsReady.
  ///
  /// In en, this message translates to:
  /// **'Notifications are all set'**
  String get notificationsReady;

  /// No description provided for @notificationsBlocked.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off — enable them in system settings'**
  String get notificationsBlocked;

  /// No description provided for @bgServiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Bambuddy'**
  String get bgServiceTitle;

  /// No description provided for @bgServiceText.
  ///
  /// In en, this message translates to:
  /// **'Monitoring printers'**
  String get bgServiceText;

  /// Watch: name of the notification channel for the ongoing print notification, shown in the watch's notification settings
  ///
  /// In en, this message translates to:
  /// **'Print progress'**
  String get wearOngoingChannel;

  /// No description provided for @bgMonitoringToggle.
  ///
  /// In en, this message translates to:
  /// **'Background monitoring'**
  String get bgMonitoringToggle;

  /// No description provided for @bgMonitoringSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Keep watching prints while the app is closed. Shows a persistent notification.'**
  String get bgMonitoringSubtitle;

  /// No description provided for @bgMonitoringOn.
  ///
  /// In en, this message translates to:
  /// **'Background monitoring on'**
  String get bgMonitoringOn;

  /// No description provided for @bgMonitoringOff.
  ///
  /// In en, this message translates to:
  /// **'Background monitoring off'**
  String get bgMonitoringOff;

  /// Bottom nav tab: printers overview
  ///
  /// In en, this message translates to:
  /// **'Printers'**
  String get navDashboard;

  /// Bottom nav tab: Queue
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get navQueue;

  /// Bottom nav tab: Archive
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get navArchive;

  /// Bottom nav tab: Maintenance
  ///
  /// In en, this message translates to:
  /// **'Maintenance'**
  String get navMaintenance;

  /// Bottom nav tab: Filaments inventory
  ///
  /// In en, this message translates to:
  /// **'Filaments'**
  String get navFilaments;

  /// No description provided for @inventoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No spools in inventory'**
  String get inventoryEmpty;

  /// No description provided for @inventoryNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No filaments match your search'**
  String get inventoryNoMatches;

  /// No description provided for @inventorySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search ID, material, brand, color…'**
  String get inventorySearchHint;

  /// No description provided for @inventoryLowStock.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get inventoryLowStock;

  /// No description provided for @inventoryFilters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get inventoryFilters;

  /// No description provided for @inventoryFilterStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get inventoryFilterStatus;

  /// No description provided for @inventoryStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get inventoryStatusActive;

  /// No description provided for @inventoryStatusArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get inventoryStatusArchived;

  /// No description provided for @inventoryFilterStock.
  ///
  /// In en, this message translates to:
  /// **'Stock'**
  String get inventoryFilterStock;

  /// No description provided for @inventoryStockAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get inventoryStockAll;

  /// No description provided for @inventoryStockLow.
  ///
  /// In en, this message translates to:
  /// **'Low stock'**
  String get inventoryStockLow;

  /// No description provided for @inventoryFilterMaterial.
  ///
  /// In en, this message translates to:
  /// **'Material'**
  String get inventoryFilterMaterial;

  /// No description provided for @inventoryFilterBrand.
  ///
  /// In en, this message translates to:
  /// **'Brand'**
  String get inventoryFilterBrand;

  /// No description provided for @inventoryFiltersClear.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get inventoryFiltersClear;

  /// No description provided for @inventorySortLabel.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get inventorySortLabel;

  /// No description provided for @inventorySortStandard.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get inventorySortStandard;

  /// No description provided for @inventorySortUsage.
  ///
  /// In en, this message translates to:
  /// **'Usage'**
  String get inventorySortUsage;

  /// No description provided for @inventorySortAdded.
  ///
  /// In en, this message translates to:
  /// **'Date added'**
  String get inventorySortAdded;

  /// No description provided for @inventorySortPrice.
  ///
  /// In en, this message translates to:
  /// **'Price/kg'**
  String get inventorySortPrice;

  /// No description provided for @inventorySortId.
  ///
  /// In en, this message translates to:
  /// **'ID'**
  String get inventorySortId;

  /// No description provided for @inventorySpoolCount.
  ///
  /// In en, this message translates to:
  /// **'{count} {count, plural, one{spool} other{spools}}'**
  String inventorySpoolCount(int count);

  /// No description provided for @inventoryRemaining.
  ///
  /// In en, this message translates to:
  /// **'{grams} g left'**
  String inventoryRemaining(String grams);

  /// No description provided for @inventoryTotalConsumed.
  ///
  /// In en, this message translates to:
  /// **'{weight} consumed'**
  String inventoryTotalConsumed(String weight);

  /// No description provided for @inventoryOfTotal.
  ///
  /// In en, this message translates to:
  /// **'of {total} g'**
  String inventoryOfTotal(int total);

  /// No description provided for @inventoryLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get inventoryLocation;

  /// No description provided for @inventoryNozzleTemp.
  ///
  /// In en, this message translates to:
  /// **'Nozzle temp'**
  String get inventoryNozzleTemp;

  /// No description provided for @inventoryNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get inventoryNote;

  /// No description provided for @inventoryTag.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get inventoryTag;

  /// No description provided for @inventoryUsageHistory.
  ///
  /// In en, this message translates to:
  /// **'Usage history'**
  String get inventoryUsageHistory;

  /// No description provided for @inventoryUsageEmpty.
  ///
  /// In en, this message translates to:
  /// **'No usage recorded yet'**
  String get inventoryUsageEmpty;

  /// No description provided for @inventoryUsageWeight.
  ///
  /// In en, this message translates to:
  /// **'{grams} g'**
  String inventoryUsageWeight(String grams);

  /// No description provided for @inventoryKProfiles.
  ///
  /// In en, this message translates to:
  /// **'Calibration (K)'**
  String get inventoryKProfiles;

  /// No description provided for @inventoryKProfileLine.
  ///
  /// In en, this message translates to:
  /// **'{nozzle} mm · K {k}'**
  String inventoryKProfileLine(String nozzle, String k);

  /// No description provided for @inventoryAddSpool.
  ///
  /// In en, this message translates to:
  /// **'Add spool'**
  String get inventoryAddSpool;

  /// No description provided for @inventoryAddSpools.
  ///
  /// In en, this message translates to:
  /// **'Add {count} {count, plural, one{spool} other{spools}}'**
  String inventoryAddSpools(int count);

  /// No description provided for @inventoryNewSpool.
  ///
  /// In en, this message translates to:
  /// **'New spool'**
  String get inventoryNewSpool;

  /// No description provided for @inventoryEditSpool.
  ///
  /// In en, this message translates to:
  /// **'Edit spool'**
  String get inventoryEditSpool;

  /// No description provided for @inventorySave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get inventorySave;

  /// No description provided for @inventoryQuantityHint.
  ///
  /// In en, this message translates to:
  /// **'Create several identical spools at once'**
  String get inventoryQuantityHint;

  /// No description provided for @inventoryEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get inventoryEdit;

  /// No description provided for @inventoryDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get inventoryDuplicate;

  /// No description provided for @inventoryDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get inventoryDelete;

  /// No description provided for @inventoryArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get inventoryArchive;

  /// No description provided for @inventoryRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get inventoryRestore;

  /// No description provided for @inventoryResetUsage.
  ///
  /// In en, this message translates to:
  /// **'Reset usage'**
  String get inventoryResetUsage;

  /// No description provided for @inventoryFieldSlicerPreset.
  ///
  /// In en, this message translates to:
  /// **'Slicer preset'**
  String get inventoryFieldSlicerPreset;

  /// No description provided for @inventorySlicerPresetHint.
  ///
  /// In en, this message translates to:
  /// **'Print profile this spool is added with'**
  String get inventorySlicerPresetHint;

  /// No description provided for @inventorySlicerPresetNone.
  ///
  /// In en, this message translates to:
  /// **'No preset'**
  String get inventorySlicerPresetNone;

  /// No description provided for @inventorySlicerPresetSearch.
  ///
  /// In en, this message translates to:
  /// **'Search presets…'**
  String get inventorySlicerPresetSearch;

  /// No description provided for @inventorySlicerPresetUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No slicer presets available. Enable slicing on the server (and connect Bambu Cloud for cloud presets).'**
  String get inventorySlicerPresetUnavailable;

  /// No description provided for @inventorySectionPrinterPresets.
  ///
  /// In en, this message translates to:
  /// **'Presets per printer model'**
  String get inventorySectionPrinterPresets;

  /// No description provided for @inventoryPrinterPresetsHint.
  ///
  /// In en, this message translates to:
  /// **'A pick here wins over the spool\'s own preset.'**
  String get inventoryPrinterPresetsHint;

  /// No description provided for @inventoryPrinterPresetDefault.
  ///
  /// In en, this message translates to:
  /// **'As on the spool'**
  String get inventoryPrinterPresetDefault;

  /// Label of a per-model preset row that applies to one nozzle size only. Written by the web spool form; the app writes rows that cover the whole model.
  ///
  /// In en, this message translates to:
  /// **'{model} · {diameter} nozzle'**
  String inventoryPrinterPresetNozzle(String model, String diameter);

  /// No description provided for @inventoryPrinterPresetsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Not read — saving leaves them alone.'**
  String get inventoryPrinterPresetsLoadFailed;

  /// Note above the per-model presets of a new spool: its presets and slicer preset came from the saved default of the product typed so far.
  ///
  /// In en, this message translates to:
  /// **'Filled from the default for {product}'**
  String inventoryProfileDefaultPrefilled(String product);

  /// Title of the switch in the spool form that saves the form's presets as the default for new spools of the product.
  ///
  /// In en, this message translates to:
  /// **'Use as default'**
  String get inventoryProfileDefaultUse;

  /// Subtitle under the default switch naming the product the default is for.
  ///
  /// In en, this message translates to:
  /// **'for {product}'**
  String inventoryProfileDefaultFor(String product);

  /// Subtitle of the disabled default switch while the material field is empty.
  ///
  /// In en, this message translates to:
  /// **'Enter the material first'**
  String get inventoryProfileDefaultNeedsMaterial;

  /// Label of the select that says whether the default covers every color of the product or only the typed one.
  ///
  /// In en, this message translates to:
  /// **'Applies to'**
  String get inventoryProfileDefaultScope;

  /// Option of the default's scope select: the default covers every color of the product.
  ///
  /// In en, this message translates to:
  /// **'All colors'**
  String get inventoryProfileDefaultAllColors;

  /// Option of the default's scope select: the default covers the color typed in the form only.
  ///
  /// In en, this message translates to:
  /// **'Only {color}'**
  String inventoryProfileDefaultColorOnly(String color);

  /// Snackbar after the spool was saved but writing the profile default failed.
  ///
  /// In en, this message translates to:
  /// **'Spool saved, its default was not.'**
  String get inventoryProfileDefaultSaveFailed;

  /// Subtitle of the Profile defaults entry in the server settings hub.
  ///
  /// In en, this message translates to:
  /// **'What new spools start with'**
  String get serverSettingsProfileDefaultsSubtitle;

  /// Title of the profile defaults screen and of its entry in the server settings hub.
  ///
  /// In en, this message translates to:
  /// **'Profile defaults'**
  String get profileDefaultsTitle;

  /// Explains where a profile default is saved and what applying one does; quotes the label of the spool form's default switch.
  ///
  /// In en, this message translates to:
  /// **'Save one with “Use as default” in a spool\'s form. Applying fills in only what spools lack.'**
  String get profileDefaultsDescription;

  /// Shown instead of the list when no profile default is saved.
  ///
  /// In en, this message translates to:
  /// **'No defaults saved yet'**
  String get profileDefaultsEmpty;

  /// Button on a profile default that fills in what existing spools of its product lack.
  ///
  /// In en, this message translates to:
  /// **'Apply to spools'**
  String get profileDefaultsApply;

  /// Snackbar after applying a profile default: how many spools got something filled in.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No spool needed it} one{{count} spool filled in} other{{count} spools filled in}}'**
  String profileDefaultsApplied(int count);

  /// Title of the confirmation before a profile default is deleted.
  ///
  /// In en, this message translates to:
  /// **'Delete this default?'**
  String get profileDefaultsDeleteTitle;

  /// Body of the delete confirmation; spools that already got the profiles keep them.
  ///
  /// In en, this message translates to:
  /// **'{product}: new spools stop starting with it. Spools that already got it keep it.'**
  String profileDefaultsDeleteBody(String product);

  /// Part of a profile default's summary line: how many per-printer-model presets it holds.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} model preset} other{{count} model presets}}'**
  String profileDefaultsModelPresets(int count);

  /// Part of a profile default's summary line: how many K profiles it holds.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} K profile} other{{count} K profiles}}'**
  String profileDefaultsKProfiles(int count);

  /// No description provided for @inventoryFieldMaterial.
  ///
  /// In en, this message translates to:
  /// **'Material'**
  String get inventoryFieldMaterial;

  /// No description provided for @inventoryFieldBrand.
  ///
  /// In en, this message translates to:
  /// **'Brand'**
  String get inventoryFieldBrand;

  /// No description provided for @inventoryFieldSubtype.
  ///
  /// In en, this message translates to:
  /// **'Variant'**
  String get inventoryFieldSubtype;

  /// No description provided for @inventoryFieldColorName.
  ///
  /// In en, this message translates to:
  /// **'Color name'**
  String get inventoryFieldColorName;

  /// No description provided for @inventoryFieldColorHex.
  ///
  /// In en, this message translates to:
  /// **'Color (hex)'**
  String get inventoryFieldColorHex;

  /// No description provided for @inventoryFieldLabelWeight.
  ///
  /// In en, this message translates to:
  /// **'Spool weight (g)'**
  String get inventoryFieldLabelWeight;

  /// No description provided for @inventoryFieldCostPerKg.
  ///
  /// In en, this message translates to:
  /// **'Cost per kg'**
  String get inventoryFieldCostPerKg;

  /// No description provided for @inventoryFieldLowStock.
  ///
  /// In en, this message translates to:
  /// **'Low-stock threshold (%)'**
  String get inventoryFieldLowStock;

  /// No description provided for @inventoryFieldLocation.
  ///
  /// In en, this message translates to:
  /// **'Storage location'**
  String get inventoryFieldLocation;

  /// No description provided for @inventoryFieldNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get inventoryFieldNote;

  /// No description provided for @inventoryFieldRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get inventoryFieldRequired;

  /// No description provided for @inventoryFieldInvalidNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a number'**
  String get inventoryFieldInvalidNumber;

  /// No description provided for @inventoryFieldRange.
  ///
  /// In en, this message translates to:
  /// **'Enter a value from {min} to {max}'**
  String inventoryFieldRange(int min, int max);

  /// Numeric inventory fields with no explicit range. The server stores a negative core weight without complaint and it corrupts every remaining-weight sum built on it, so the refusal has to happen here.
  ///
  /// In en, this message translates to:
  /// **'Enter a value of 0 or more'**
  String get inventoryFieldNegative;

  /// No description provided for @inventorySectionFilament.
  ///
  /// In en, this message translates to:
  /// **'Filament'**
  String get inventorySectionFilament;

  /// No description provided for @inventorySectionColor.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get inventorySectionColor;

  /// No description provided for @inventorySectionAdditional.
  ///
  /// In en, this message translates to:
  /// **'Additional'**
  String get inventorySectionAdditional;

  /// No description provided for @inventoryFieldEmptySpoolWeight.
  ///
  /// In en, this message translates to:
  /// **'Empty spool weight (g)'**
  String get inventoryFieldEmptySpoolWeight;

  /// No description provided for @inventoryCoreWeightSelect.
  ///
  /// In en, this message translates to:
  /// **'Select…'**
  String get inventoryCoreWeightSelect;

  /// No description provided for @inventoryCoreWeightSearch.
  ///
  /// In en, this message translates to:
  /// **'Search spools…'**
  String get inventoryCoreWeightSearch;

  /// No description provided for @inventoryFieldRemainingWeight.
  ///
  /// In en, this message translates to:
  /// **'Remaining weight (g)'**
  String get inventoryFieldRemainingWeight;

  /// No description provided for @inventoryFieldMeasuredWeight.
  ///
  /// In en, this message translates to:
  /// **'Measured weight (g)'**
  String get inventoryFieldMeasuredWeight;

  /// No description provided for @inventoryFieldCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get inventoryFieldCategory;

  /// No description provided for @inventoryFieldMaterialNumber.
  ///
  /// In en, this message translates to:
  /// **'Material number'**
  String get inventoryFieldMaterialNumber;

  /// No description provided for @inventoryMaterialNumberHint.
  ///
  /// In en, this message translates to:
  /// **'Shared by every spool of a product.'**
  String get inventoryMaterialNumberHint;

  /// No description provided for @inventorySpoolmanCannotClear.
  ///
  /// In en, this message translates to:
  /// **'Spoolman can\'t remove this value. Change it to something else instead.'**
  String get inventorySpoolmanCannotClear;

  /// No description provided for @inventoryFieldExtraColors.
  ///
  /// In en, this message translates to:
  /// **'Extra colors'**
  String get inventoryFieldExtraColors;

  /// No description provided for @inventoryExtraColorsHint.
  ///
  /// In en, this message translates to:
  /// **'2–8 hex stops, comma-separated'**
  String get inventoryExtraColorsHint;

  /// No description provided for @inventoryFieldEffect.
  ///
  /// In en, this message translates to:
  /// **'Effect'**
  String get inventoryFieldEffect;

  /// No description provided for @inventoryEffectNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get inventoryEffectNone;

  /// No description provided for @inventoryColorCatalog.
  ///
  /// In en, this message translates to:
  /// **'Color catalog'**
  String get inventoryColorCatalog;

  /// No description provided for @inventoryColorSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search colors…'**
  String get inventoryColorSearchHint;

  /// No description provided for @inventoryColorPickTitle.
  ///
  /// In en, this message translates to:
  /// **'Pick a color'**
  String get inventoryColorPickTitle;

  /// No description provided for @inventoryColorSelect.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get inventoryColorSelect;

  /// No description provided for @inventoryColorNone.
  ///
  /// In en, this message translates to:
  /// **'No color'**
  String get inventoryColorNone;

  /// No description provided for @inventoryLowStockHint.
  ///
  /// In en, this message translates to:
  /// **'Leave blank to use the global threshold'**
  String get inventoryLowStockHint;

  /// No description provided for @inventoryRemainingOfLabel.
  ///
  /// In en, this message translates to:
  /// **'of {total} g'**
  String inventoryRemainingOfLabel(int total);

  /// No description provided for @inventoryDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete spool?'**
  String get inventoryDeleteTitle;

  /// No description provided for @inventoryDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete {name}? This cannot be undone.'**
  String inventoryDeleteConfirm(String name);

  /// No description provided for @inventoryResetUsageConfirm.
  ///
  /// In en, this message translates to:
  /// **'Reset the consumed-filament counter to zero? Future prints count from zero again — the remaining weight is not changed.'**
  String get inventoryResetUsageConfirm;

  /// No description provided for @inventorySpoolCreated.
  ///
  /// In en, this message translates to:
  /// **'Spool added'**
  String get inventorySpoolCreated;

  /// No description provided for @inventorySpoolsCreated.
  ///
  /// In en, this message translates to:
  /// **'{count} {count, plural, one{spool} other{spools}} added'**
  String inventorySpoolsCreated(int count);

  /// No description provided for @inventorySpoolUpdated.
  ///
  /// In en, this message translates to:
  /// **'Spool updated'**
  String get inventorySpoolUpdated;

  /// No description provided for @inventorySpoolDeleted.
  ///
  /// In en, this message translates to:
  /// **'Spool deleted'**
  String get inventorySpoolDeleted;

  /// No description provided for @inventorySpoolArchived.
  ///
  /// In en, this message translates to:
  /// **'Spool archived'**
  String get inventorySpoolArchived;

  /// No description provided for @inventorySpoolRestored.
  ///
  /// In en, this message translates to:
  /// **'Spool restored'**
  String get inventorySpoolRestored;

  /// No description provided for @inventoryUsageReset.
  ///
  /// In en, this message translates to:
  /// **'Counter reset'**
  String get inventoryUsageReset;

  /// No description provided for @inventoryUnassign.
  ///
  /// In en, this message translates to:
  /// **'Unassign'**
  String get inventoryUnassign;

  /// No description provided for @inventoryAssign.
  ///
  /// In en, this message translates to:
  /// **'Assign to slot'**
  String get inventoryAssign;

  /// No description provided for @inventoryAssignPrinter.
  ///
  /// In en, this message translates to:
  /// **'Printer'**
  String get inventoryAssignPrinter;

  /// No description provided for @inventoryAssignNoPrinters.
  ///
  /// In en, this message translates to:
  /// **'No printers available'**
  String get inventoryAssignNoPrinters;

  /// No description provided for @inventorySlotAms.
  ///
  /// In en, this message translates to:
  /// **'AMS slot'**
  String get inventorySlotAms;

  /// No description provided for @inventoryAssignUnit.
  ///
  /// In en, this message translates to:
  /// **'AMS unit'**
  String get inventoryAssignUnit;

  /// No description provided for @inventoryAssignSlot.
  ///
  /// In en, this message translates to:
  /// **'Slot'**
  String get inventoryAssignSlot;

  /// No description provided for @inventoryAssignInput.
  ///
  /// In en, this message translates to:
  /// **'Input'**
  String get inventoryAssignInput;

  /// No description provided for @inventoryAssignExtruder.
  ///
  /// In en, this message translates to:
  /// **'Extruder'**
  String get inventoryAssignExtruder;

  /// No description provided for @inventoryAssignExternalHint.
  ///
  /// In en, this message translates to:
  /// **'Assigns to the external spool holder'**
  String get inventoryAssignExternalHint;

  /// No description provided for @inventoryAssignConfirm.
  ///
  /// In en, this message translates to:
  /// **'Assign'**
  String get inventoryAssignConfirm;

  /// No description provided for @inventoryAssignTitle.
  ///
  /// In en, this message translates to:
  /// **'Assign spool'**
  String get inventoryAssignTitle;

  /// No description provided for @inventoryAssignCurrent.
  ///
  /// In en, this message translates to:
  /// **'Currently in this slot'**
  String get inventoryAssignCurrent;

  /// No description provided for @inventoryAssignPick.
  ///
  /// In en, this message translates to:
  /// **'Pick a spool'**
  String get inventoryAssignPick;

  /// Slot sheet, Spoolman mode: a slot whose spool has an RFID tag is bound by that tag on the server, so the sheet offers no assign or unassign.
  ///
  /// In en, this message translates to:
  /// **'The spool in this slot has a tag, so it is linked by the tag rather than assigned here.'**
  String get inventoryTagBound;

  /// No description provided for @inventoryReassignTitle.
  ///
  /// In en, this message translates to:
  /// **'Move spool?'**
  String get inventoryReassignTitle;

  /// No description provided for @inventoryReassignMessage.
  ///
  /// In en, this message translates to:
  /// **'This spool is currently in {slot}. It will be removed from there and assigned to this slot.'**
  String inventoryReassignMessage(String slot);

  /// No description provided for @inventoryReassignAction.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get inventoryReassignAction;

  /// No description provided for @inventorySpoolAssigned.
  ///
  /// In en, this message translates to:
  /// **'Spool assigned'**
  String get inventorySpoolAssigned;

  /// No description provided for @inventorySpoolUnassigned.
  ///
  /// In en, this message translates to:
  /// **'Spool unassigned'**
  String get inventorySpoolUnassigned;

  /// No description provided for @inventoryFromSlot.
  ///
  /// In en, this message translates to:
  /// **'Add to inventory'**
  String get inventoryFromSlot;

  /// No description provided for @inventoryFromSlotHint.
  ///
  /// In en, this message translates to:
  /// **'Register the tagged spool the printer reports in this slot'**
  String get inventoryFromSlotHint;

  /// No description provided for @inventoryFromSlotDone.
  ///
  /// In en, this message translates to:
  /// **'Spool added and assigned to the slot'**
  String get inventoryFromSlotDone;

  /// No description provided for @inventoryFromSlotNoTag.
  ///
  /// In en, this message translates to:
  /// **'The printer no longer reports a tagged spool in this slot'**
  String get inventoryFromSlotNoTag;

  /// No description provided for @inventoryFromSlotOffline.
  ///
  /// In en, this message translates to:
  /// **'The printer is not connected, so it cannot say what is in the slot'**
  String get inventoryFromSlotOffline;

  /// No description provided for @inventoryFromSlotUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This server version cannot add a spool straight from a slot'**
  String get inventoryFromSlotUnsupported;

  /// No description provided for @inventoryScanSpool.
  ///
  /// In en, this message translates to:
  /// **'Scan QR'**
  String get inventoryScanSpool;

  /// No description provided for @inventoryScanTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan spool QR'**
  String get inventoryScanTitle;

  /// No description provided for @inventoryScanHint.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at the spool\'s QR code'**
  String get inventoryScanHint;

  /// No description provided for @inventoryScanNotFound.
  ///
  /// In en, this message translates to:
  /// **'Spool #{id} not found'**
  String inventoryScanNotFound(int id);

  /// No description provided for @inventorySelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String inventorySelectedCount(int count);

  /// No description provided for @inventorySelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get inventorySelectAll;

  /// No description provided for @inventoryBulkArchiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Archive {count} {count, plural, one{spool} other{spools}}?'**
  String inventoryBulkArchiveTitle(int count);

  /// No description provided for @inventoryBulkArchiveBody.
  ///
  /// In en, this message translates to:
  /// **'They will be hidden from the active list. You can restore them later.'**
  String get inventoryBulkArchiveBody;

  /// No description provided for @inventoryBulkRestoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore {count} {count, plural, one{spool} other{spools}}?'**
  String inventoryBulkRestoreTitle(int count);

  /// No description provided for @inventoryBulkRestoreBody.
  ///
  /// In en, this message translates to:
  /// **'They will return to the active list.'**
  String get inventoryBulkRestoreBody;

  /// No description provided for @inventoryBulkDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {count} {count, plural, one{spool} other{spools}}?'**
  String inventoryBulkDeleteTitle(int count);

  /// No description provided for @inventoryBulkDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This permanently removes them and cannot be undone.'**
  String get inventoryBulkDeleteBody;

  /// No description provided for @inventoryBulkResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset usage on {count} {count, plural, one{spool} other{spools}}?'**
  String inventoryBulkResetTitle(int count);

  /// No description provided for @inventoryBulkResetBody.
  ///
  /// In en, this message translates to:
  /// **'Their consumed-filament counters go back to zero. Remaining weights are not changed.'**
  String get inventoryBulkResetBody;

  /// No description provided for @inventoryBulkDone.
  ///
  /// In en, this message translates to:
  /// **'{count} {count, plural, one{spool} other{spools}} updated'**
  String inventoryBulkDone(int count);

  /// No description provided for @inventoryBulkPartial.
  ///
  /// In en, this message translates to:
  /// **'{ok} done, {failed} failed'**
  String inventoryBulkPartial(int ok, int failed);

  /// No description provided for @inventoryBulkSkipped.
  ///
  /// In en, this message translates to:
  /// **'{ok} done, {skipped} already there'**
  String inventoryBulkSkipped(int ok, int skipped);

  /// No description provided for @inventoryBulkPartialSkipped.
  ///
  /// In en, this message translates to:
  /// **'{ok} done, {skipped} already there, {failed} failed'**
  String inventoryBulkPartialSkipped(int ok, int skipped, int failed);

  /// No description provided for @inventoryBulkEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit fields'**
  String get inventoryBulkEdit;

  /// No description provided for @inventoryBulkEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit {count} {count, plural, one{spool} other{spools}}'**
  String inventoryBulkEditTitle(int count);

  /// No description provided for @inventoryBulkEditHint.
  ///
  /// In en, this message translates to:
  /// **'Only the fields you fill in change. Leave the rest blank.'**
  String get inventoryBulkEditHint;

  /// No description provided for @inventoryBulkEditUnchanged.
  ///
  /// In en, this message translates to:
  /// **'Unchanged'**
  String get inventoryBulkEditUnchanged;

  /// No description provided for @inventoryBulkEditApply.
  ///
  /// In en, this message translates to:
  /// **'Apply to {count} {count, plural, one{spool} other{spools}}'**
  String inventoryBulkEditApply(int count);

  /// No description provided for @inventoryBulkEditConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Change {count} {count, plural, one{spool} other{spools}}?'**
  String inventoryBulkEditConfirmTitle(int count);

  /// No description provided for @inventoryBulkEditConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'{fields} {fields, plural, one{field} other{fields}} will be overwritten on every selected spool.'**
  String inventoryBulkEditConfirmBody(int fields);

  /// No description provided for @inventoryBulkEditUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This server is too old for mass edit. Update the server, or edit the spools one at a time.'**
  String get inventoryBulkEditUnsupported;

  /// No description provided for @inventoryBulkEditConfirmSuppliers.
  ///
  /// In en, this message translates to:
  /// **'The suppliers are added to every selected spool.'**
  String get inventoryBulkEditConfirmSuppliers;

  /// No description provided for @inventoryApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get inventoryApply;

  /// No description provided for @inventoryLabelsTitle.
  ///
  /// In en, this message translates to:
  /// **'Print spool labels'**
  String get inventoryLabelsTitle;

  /// No description provided for @inventoryLabelsPrint.
  ///
  /// In en, this message translates to:
  /// **'Print labels'**
  String get inventoryLabelsPrint;

  /// No description provided for @inventoryLabelsPrintAll.
  ///
  /// In en, this message translates to:
  /// **'Print labels for all'**
  String get inventoryLabelsPrintAll;

  /// No description provided for @inventoryClimateTitle.
  ///
  /// In en, this message translates to:
  /// **'Storage conditions'**
  String get inventoryClimateTitle;

  /// No description provided for @inventoryClimateTitleAlerting.
  ///
  /// In en, this message translates to:
  /// **'Storage conditions: outside the alert range'**
  String get inventoryClimateTitleAlerting;

  /// No description provided for @inventoryClimateSource.
  ///
  /// In en, this message translates to:
  /// **'The server reads these from Home Assistant. Sensors are bound to a location in Bambuddy\'s web interface.'**
  String get inventoryClimateSource;

  /// No description provided for @inventoryClimateNoReading.
  ///
  /// In en, this message translates to:
  /// **'no reading'**
  String get inventoryClimateNoReading;

  /// Spoken form of a storage-location sensor pill.
  ///
  /// In en, this message translates to:
  /// **'{name}: {value}'**
  String inventoryClimateReading(String name, String value);

  /// Spoken form of a sensor pill whose reading trips the binding's threshold; the warm colour of the pill says this to everyone else.
  ///
  /// In en, this message translates to:
  /// **'{name}: {value}, outside the alert range'**
  String inventoryClimateReadingAlerting(String name, String value);

  /// Spoken form of a sensor pill showing its last known value because the server could not reach the entity.
  ///
  /// In en, this message translates to:
  /// **'{name}: {value}, sensor unreachable'**
  String inventoryClimateReadingStale(String name, String value);

  /// No description provided for @inventoryLabelsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search name, brand, or #ID'**
  String get inventoryLabelsSearchHint;

  /// No description provided for @inventoryLabelsPickSpools.
  ///
  /// In en, this message translates to:
  /// **'Pick which spools to print labels for:'**
  String get inventoryLabelsPickSpools;

  /// No description provided for @inventoryLabelsMaterial.
  ///
  /// In en, this message translates to:
  /// **'Material:'**
  String get inventoryLabelsMaterial;

  /// No description provided for @inventoryLabelsAllMaterials.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get inventoryLabelsAllMaterials;

  /// No description provided for @inventoryLabelsSort.
  ///
  /// In en, this message translates to:
  /// **'Sort:'**
  String get inventoryLabelsSort;

  /// No description provided for @inventoryLabelsSortById.
  ///
  /// In en, this message translates to:
  /// **'By ID'**
  String get inventoryLabelsSortById;

  /// No description provided for @inventoryLabelsSortByColor.
  ///
  /// In en, this message translates to:
  /// **'By colour'**
  String get inventoryLabelsSortByColor;

  /// No description provided for @inventoryLabelsSelectVisible.
  ///
  /// In en, this message translates to:
  /// **'Select visible'**
  String get inventoryLabelsSelectVisible;

  /// No description provided for @inventoryLabelsDeselectVisible.
  ///
  /// In en, this message translates to:
  /// **'Deselect visible'**
  String get inventoryLabelsDeselectVisible;

  /// No description provided for @inventoryLabelsClearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get inventoryLabelsClearAll;

  /// No description provided for @inventoryLabelsNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No spools match the current search or filter.'**
  String get inventoryLabelsNoMatches;

  /// No description provided for @inventoryLabelsMonochrome.
  ///
  /// In en, this message translates to:
  /// **'Monochrome (black & white printer)'**
  String get inventoryLabelsMonochrome;

  /// No description provided for @inventoryLabelsMonochromeHint.
  ///
  /// In en, this message translates to:
  /// **'Drops the colour swatch and widens the text'**
  String get inventoryLabelsMonochromeHint;

  /// No description provided for @inventoryLabelsShare.
  ///
  /// In en, this message translates to:
  /// **'Share PDF instead of printing'**
  String get inventoryLabelsShare;

  /// No description provided for @inventoryLabelsPickTemplate.
  ///
  /// In en, this message translates to:
  /// **'What will you print on?'**
  String get inventoryLabelsPickTemplate;

  /// No description provided for @inventoryLabelsTooMany.
  ///
  /// In en, this message translates to:
  /// **'Pick at most {max} spools per print'**
  String inventoryLabelsTooMany(int max);

  /// No description provided for @inventoryLabelsFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not generate labels'**
  String get inventoryLabelsFailed;

  /// No description provided for @inventoryLabelsAmsSmall.
  ///
  /// In en, this message translates to:
  /// **'AMS holder — small (74 × 33 mm)'**
  String get inventoryLabelsAmsSmall;

  /// No description provided for @inventoryLabelsAmsSmallHint.
  ///
  /// In en, this message translates to:
  /// **'One per page; matches the printable label from MakerWorld model 752566.'**
  String get inventoryLabelsAmsSmallHint;

  /// No description provided for @inventoryLabelsAmsLarge.
  ///
  /// In en, this message translates to:
  /// **'AMS holder — large (75 × 55 mm)'**
  String get inventoryLabelsAmsLarge;

  /// No description provided for @inventoryLabelsAmsLargeHint.
  ///
  /// In en, this message translates to:
  /// **'One per page; fits the cardstock-insert variant of the same holder.'**
  String get inventoryLabelsAmsLargeHint;

  /// No description provided for @inventoryLabelsBox40.
  ///
  /// In en, this message translates to:
  /// **'Box label (40 × 30 mm)'**
  String get inventoryLabelsBox40;

  /// No description provided for @inventoryLabelsBox40Hint.
  ///
  /// In en, this message translates to:
  /// **'One per page; common DK/Brother roll size, good for bags and bins.'**
  String get inventoryLabelsBox40Hint;

  /// No description provided for @inventoryLabelsBox62.
  ///
  /// In en, this message translates to:
  /// **'Box label (62 × 29 mm)'**
  String get inventoryLabelsBox62;

  /// No description provided for @inventoryLabelsBox62Hint.
  ///
  /// In en, this message translates to:
  /// **'One per page; sized for Brother PT/QL and Dymo small labels.'**
  String get inventoryLabelsBox62Hint;

  /// No description provided for @inventoryLabelsAveryL7160.
  ///
  /// In en, this message translates to:
  /// **'Avery L7160 — A4 sheet (38.1 × 63.5 mm × 21)'**
  String get inventoryLabelsAveryL7160;

  /// No description provided for @inventoryLabelsAveryL7160Hint.
  ///
  /// In en, this message translates to:
  /// **'EU sheet stock; 21 labels per A4 page.'**
  String get inventoryLabelsAveryL7160Hint;

  /// No description provided for @inventoryLabelsAvery5160.
  ///
  /// In en, this message translates to:
  /// **'Avery 5160 — US Letter sheet (25.4 × 66.7 mm × 30)'**
  String get inventoryLabelsAvery5160;

  /// No description provided for @inventoryLabelsAvery5160Hint.
  ///
  /// In en, this message translates to:
  /// **'US sheet stock; 30 labels per Letter page.'**
  String get inventoryLabelsAvery5160Hint;

  /// No description provided for @inventoryLabelsStartTitle.
  ///
  /// In en, this message translates to:
  /// **'First free label'**
  String get inventoryLabelsStartTitle;

  /// No description provided for @inventoryLabelsStartHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the slot the first label should print in — the ones before it stay blank, so a part-used sheet gets finished instead of started over.'**
  String get inventoryLabelsStartHint;

  /// No description provided for @inventoryLabelsStartSlot.
  ///
  /// In en, this message translates to:
  /// **'Position {position}'**
  String inventoryLabelsStartSlot(int position);

  /// No description provided for @labelSheetCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom sheet'**
  String get labelSheetCustom;

  /// No description provided for @labelSheetCustomHint.
  ///
  /// In en, this message translates to:
  /// **'Your own page, label size and grid'**
  String get labelSheetCustomHint;

  /// No description provided for @labelSheetSavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved templates'**
  String get labelSheetSavedTitle;

  /// No description provided for @labelSheetSummary.
  ///
  /// In en, this message translates to:
  /// **'{page} · {width} × {height} mm · {count, plural, one{{count} label} other{{count} labels}} ({columns} × {rows})'**
  String labelSheetSummary(
    String page,
    String width,
    String height,
    int count,
    int columns,
    int rows,
  );

  /// No description provided for @labelSheetPageA4.
  ///
  /// In en, this message translates to:
  /// **'A4'**
  String get labelSheetPageA4;

  /// No description provided for @labelSheetPageLetter.
  ///
  /// In en, this message translates to:
  /// **'Letter'**
  String get labelSheetPageLetter;

  /// No description provided for @labelSheetPage.
  ///
  /// In en, this message translates to:
  /// **'Page'**
  String get labelSheetPage;

  /// No description provided for @labelSheetLabelWidth.
  ///
  /// In en, this message translates to:
  /// **'Label width, mm'**
  String get labelSheetLabelWidth;

  /// No description provided for @labelSheetLabelHeight.
  ///
  /// In en, this message translates to:
  /// **'Label height, mm'**
  String get labelSheetLabelHeight;

  /// No description provided for @labelSheetColumns.
  ///
  /// In en, this message translates to:
  /// **'Columns'**
  String get labelSheetColumns;

  /// No description provided for @labelSheetRows.
  ///
  /// In en, this message translates to:
  /// **'Rows'**
  String get labelSheetRows;

  /// No description provided for @labelSheetTopMargin.
  ///
  /// In en, this message translates to:
  /// **'Top margin, mm'**
  String get labelSheetTopMargin;

  /// No description provided for @labelSheetLeftMargin.
  ///
  /// In en, this message translates to:
  /// **'Left margin, mm'**
  String get labelSheetLeftMargin;

  /// No description provided for @labelSheetColumnGap.
  ///
  /// In en, this message translates to:
  /// **'Column gap, mm'**
  String get labelSheetColumnGap;

  /// No description provided for @labelSheetRowGap.
  ///
  /// In en, this message translates to:
  /// **'Row gap, mm'**
  String get labelSheetRowGap;

  /// No description provided for @labelSheetIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Fill in every field with a number.'**
  String get labelSheetIncomplete;

  /// No description provided for @labelSheetTooSmall.
  ///
  /// In en, this message translates to:
  /// **'Labels must be at least {minWidth} mm wide and {minHeight} mm tall.'**
  String labelSheetTooSmall(int minWidth, int minHeight);

  /// No description provided for @labelSheetTooLong.
  ///
  /// In en, this message translates to:
  /// **'Sizes, margins and gaps can be at most {max} mm.'**
  String labelSheetTooLong(int max);

  /// No description provided for @labelSheetColumnsRange.
  ///
  /// In en, this message translates to:
  /// **'Columns must be a whole number from 1 to {max}.'**
  String labelSheetColumnsRange(int max);

  /// No description provided for @labelSheetRowsRange.
  ///
  /// In en, this message translates to:
  /// **'Rows must be a whole number from 1 to {max}.'**
  String labelSheetRowsRange(int max);

  /// No description provided for @labelSheetNegative.
  ///
  /// In en, this message translates to:
  /// **'Margins and gaps must not be negative.'**
  String get labelSheetNegative;

  /// No description provided for @labelSheetTooWide.
  ///
  /// In en, this message translates to:
  /// **'The labels are {size} mm wide with the left margin, but the page is {page} mm.'**
  String labelSheetTooWide(String size, String page);

  /// No description provided for @labelSheetTooTall.
  ///
  /// In en, this message translates to:
  /// **'The labels are {size} mm tall with the top margin, but the page is {page} mm.'**
  String labelSheetTooTall(String size, String page);

  /// No description provided for @labelSheetUse.
  ///
  /// In en, this message translates to:
  /// **'Use this sheet'**
  String get labelSheetUse;

  /// No description provided for @labelSheetName.
  ///
  /// In en, this message translates to:
  /// **'Template name'**
  String get labelSheetName;

  /// No description provided for @labelSheetNameTaken.
  ///
  /// In en, this message translates to:
  /// **'A template with this name already exists.'**
  String get labelSheetNameTaken;

  /// No description provided for @labelSheetSaveAs.
  ///
  /// In en, this message translates to:
  /// **'Save as template'**
  String get labelSheetSaveAs;

  /// No description provided for @labelSheetSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get labelSheetSaveChanges;

  /// No description provided for @labelSheetDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete template'**
  String get labelSheetDelete;

  /// No description provided for @labelSheetSaved.
  ///
  /// In en, this message translates to:
  /// **'Template “{name}” saved'**
  String labelSheetSaved(String name);

  /// No description provided for @labelSheetDeleted.
  ///
  /// In en, this message translates to:
  /// **'Template “{name}” deleted'**
  String labelSheetDeleted(String name);

  /// No description provided for @labelSheetDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”?'**
  String labelSheetDeleteTitle(String name);

  /// No description provided for @labelSheetDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Labels already printed with it are unaffected.'**
  String get labelSheetDeleteBody;

  /// No description provided for @labelSheetEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit template'**
  String get labelSheetEdit;

  /// No description provided for @labelSheetSaveAsNew.
  ///
  /// In en, this message translates to:
  /// **'Save as new'**
  String get labelSheetSaveAsNew;

  /// No description provided for @labelPngTooLarge.
  ///
  /// In en, this message translates to:
  /// **'PNG is limited to {maxPages} sheet pages at {dpi} dpi, and this needs {pages}. Use PDF, a lower resolution or fewer spools.'**
  String labelPngTooLarge(int maxPages, int dpi, int pages);

  /// No description provided for @maintenanceEmpty.
  ///
  /// In en, this message translates to:
  /// **'No maintenance data'**
  String get maintenanceEmpty;

  /// No description provided for @maintenanceTotalHours.
  ///
  /// In en, this message translates to:
  /// **'{hours} h total'**
  String maintenanceTotalHours(int hours);

  /// No description provided for @maintenanceDueBadge.
  ///
  /// In en, this message translates to:
  /// **'{count} due'**
  String maintenanceDueBadge(int count);

  /// No description provided for @maintenanceDueIn.
  ///
  /// In en, this message translates to:
  /// **'Due in {duration}'**
  String maintenanceDueIn(String duration);

  /// No description provided for @maintenanceOverdueBy.
  ///
  /// In en, this message translates to:
  /// **'Overdue by {duration}'**
  String maintenanceOverdueBy(String duration);

  /// No description provided for @maintenancePerform.
  ///
  /// In en, this message translates to:
  /// **'Mark done'**
  String get maintenancePerform;

  /// No description provided for @maintenancePerformConfirm.
  ///
  /// In en, this message translates to:
  /// **'Reset the counter for this maintenance task?'**
  String get maintenancePerformConfirm;

  /// No description provided for @maintenanceNotesHint.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get maintenanceNotesHint;

  /// No description provided for @maintenanceHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get maintenanceHistory;

  /// No description provided for @maintenanceHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No history yet'**
  String get maintenanceHistoryEmpty;

  /// No description provided for @maintenanceDone.
  ///
  /// In en, this message translates to:
  /// **'Maintenance marked as done'**
  String get maintenanceDone;

  /// No description provided for @maintenanceSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get maintenanceSaved;

  /// No description provided for @maintenanceSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Maintenance settings'**
  String get maintenanceSettingsTitle;

  /// No description provided for @maintenanceOverridesTitle.
  ///
  /// In en, this message translates to:
  /// **'Interval overrides'**
  String get maintenanceOverridesTitle;

  /// No description provided for @maintenanceOverridesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Mute tasks or customize intervals per printer'**
  String get maintenanceOverridesSubtitle;

  /// No description provided for @maintenanceMute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get maintenanceMute;

  /// No description provided for @maintenanceUnmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get maintenanceUnmute;

  /// No description provided for @maintenanceMuted.
  ///
  /// In en, this message translates to:
  /// **'Task muted'**
  String get maintenanceMuted;

  /// No description provided for @maintenanceUnmuted.
  ///
  /// In en, this message translates to:
  /// **'Task unmuted'**
  String get maintenanceUnmuted;

  /// No description provided for @maintenanceEditInterval.
  ///
  /// In en, this message translates to:
  /// **'Edit interval'**
  String get maintenanceEditInterval;

  /// No description provided for @maintenanceResetInterval.
  ///
  /// In en, this message translates to:
  /// **'Reset to default'**
  String get maintenanceResetInterval;

  /// No description provided for @maintenanceTypesTitle.
  ///
  /// In en, this message translates to:
  /// **'Maintenance types'**
  String get maintenanceTypesTitle;

  /// No description provided for @maintenanceTypesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'System types and your custom tasks'**
  String get maintenanceTypesSubtitle;

  /// No description provided for @maintenanceRestoreDefaults.
  ///
  /// In en, this message translates to:
  /// **'Restore defaults'**
  String get maintenanceRestoreDefaults;

  /// No description provided for @maintenanceRestoreConfirm.
  ///
  /// In en, this message translates to:
  /// **'Restore all hidden default maintenance types?'**
  String get maintenanceRestoreConfirm;

  /// No description provided for @maintenanceAddType.
  ///
  /// In en, this message translates to:
  /// **'Add custom type'**
  String get maintenanceAddType;

  /// No description provided for @maintenanceEditType.
  ///
  /// In en, this message translates to:
  /// **'Edit type'**
  String get maintenanceEditType;

  /// No description provided for @maintenanceSystemType.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get maintenanceSystemType;

  /// No description provided for @maintenanceEveryHours.
  ///
  /// In en, this message translates to:
  /// **'Every {count} h'**
  String maintenanceEveryHours(int count);

  /// No description provided for @maintenanceEveryDays.
  ///
  /// In en, this message translates to:
  /// **'Every {count} days'**
  String maintenanceEveryDays(int count);

  /// No description provided for @maintenanceDeleteTypeTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete maintenance type?'**
  String get maintenanceDeleteTypeTitle;

  /// No description provided for @maintenanceDeleteTypeConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"? This cannot be undone.'**
  String maintenanceDeleteTypeConfirm(String name);

  /// No description provided for @maintenanceHideTypeConfirm.
  ///
  /// In en, this message translates to:
  /// **'Hide the default type \"{name}\"? You can restore it later.'**
  String maintenanceHideTypeConfirm(String name);

  /// No description provided for @maintenanceFieldName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get maintenanceFieldName;

  /// No description provided for @maintenanceFieldNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Replace HEPA filter'**
  String get maintenanceFieldNameHint;

  /// No description provided for @maintenanceFieldIntervalType.
  ///
  /// In en, this message translates to:
  /// **'Interval type'**
  String get maintenanceFieldIntervalType;

  /// No description provided for @maintenanceFieldInterval.
  ///
  /// In en, this message translates to:
  /// **'Interval'**
  String get maintenanceFieldInterval;

  /// No description provided for @maintenanceIntervalHours.
  ///
  /// In en, this message translates to:
  /// **'Print hours'**
  String get maintenanceIntervalHours;

  /// No description provided for @maintenanceIntervalDays.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get maintenanceIntervalDays;

  /// No description provided for @maintenanceIntervalInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a value ≥ 1'**
  String get maintenanceIntervalInvalid;

  /// No description provided for @maintenanceFieldIcon.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get maintenanceFieldIcon;

  /// No description provided for @maintenanceFieldDocLink.
  ///
  /// In en, this message translates to:
  /// **'Documentation link (optional)'**
  String get maintenanceFieldDocLink;

  /// No description provided for @maintenanceAssignPrinters.
  ///
  /// In en, this message translates to:
  /// **'Assign to printers'**
  String get maintenanceAssignPrinters;

  /// No description provided for @maintenanceSelectPrinter.
  ///
  /// In en, this message translates to:
  /// **'Select at least one printer'**
  String get maintenanceSelectPrinter;

  /// No description provided for @notifEvtMaintenance.
  ///
  /// In en, this message translates to:
  /// **'Maintenance due'**
  String get notifEvtMaintenance;

  /// No description provided for @notifEvtMaintenanceDesc.
  ///
  /// In en, this message translates to:
  /// **'When a maintenance task becomes overdue'**
  String get notifEvtMaintenanceDesc;

  /// No description provided for @maintenanceNotifTitle.
  ///
  /// In en, this message translates to:
  /// **'Maintenance due'**
  String get maintenanceNotifTitle;

  /// No description provided for @maintenanceNotifBody.
  ///
  /// In en, this message translates to:
  /// **'{printer}: {task}'**
  String maintenanceNotifBody(String printer, String task);

  /// No description provided for @maintenanceReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Maintenance reminder'**
  String get maintenanceReminderTitle;

  /// No description provided for @maintenanceReminderBody.
  ///
  /// In en, this message translates to:
  /// **'{printer} has {count} overdue maintenance {count, plural, one{task} other{tasks}}'**
  String maintenanceReminderBody(String printer, int count);

  /// No description provided for @maintenanceNotifAction.
  ///
  /// In en, this message translates to:
  /// **'Mark done'**
  String get maintenanceNotifAction;

  /// No description provided for @menuStatistics.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get menuStatistics;

  /// No description provided for @statsTitle.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get statsTitle;

  /// No description provided for @statsRangeAllTime.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get statsRangeAllTime;

  /// No description provided for @statsRangeLast7Days.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get statsRangeLast7Days;

  /// No description provided for @statsRangeLast30Days.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get statsRangeLast30Days;

  /// No description provided for @statsRangeLast90Days.
  ///
  /// In en, this message translates to:
  /// **'Last 90 days'**
  String get statsRangeLast90Days;

  /// No description provided for @statsRangeThisYear.
  ///
  /// In en, this message translates to:
  /// **'This year'**
  String get statsRangeThisYear;

  /// No description provided for @statsRangeCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom range'**
  String get statsRangeCustom;

  /// No description provided for @statsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No prints in this period'**
  String get statsEmpty;

  /// No description provided for @statsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load statistics'**
  String get statsLoadFailed;

  /// No description provided for @statsOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get statsOverview;

  /// No description provided for @statsTotalPrints.
  ///
  /// In en, this message translates to:
  /// **'Total prints'**
  String get statsTotalPrints;

  /// No description provided for @statsPrintTime.
  ///
  /// In en, this message translates to:
  /// **'Print time'**
  String get statsPrintTime;

  /// No description provided for @statsFilamentUsed.
  ///
  /// In en, this message translates to:
  /// **'Filament used'**
  String get statsFilamentUsed;

  /// No description provided for @statsFilamentCost.
  ///
  /// In en, this message translates to:
  /// **'Filament cost'**
  String get statsFilamentCost;

  /// No description provided for @statsEnergyUsed.
  ///
  /// In en, this message translates to:
  /// **'Energy used'**
  String get statsEnergyUsed;

  /// No description provided for @statsEnergyCost.
  ///
  /// In en, this message translates to:
  /// **'Energy cost'**
  String get statsEnergyCost;

  /// Printer wear charged to prints: hours printed times the printer's wear cost per hour. Stats tile, print log run detail and project tile.
  ///
  /// In en, this message translates to:
  /// **'Wear cost'**
  String get statsWearCost;

  /// No description provided for @statsTotalCost.
  ///
  /// In en, this message translates to:
  /// **'Total cost'**
  String get statsTotalCost;

  /// No description provided for @statsEnergyWarmingUp.
  ///
  /// In en, this message translates to:
  /// **'Energy data is still warming up'**
  String get statsEnergyWarmingUp;

  /// No description provided for @statsSuccessRate.
  ///
  /// In en, this message translates to:
  /// **'Success rate'**
  String get statsSuccessRate;

  /// No description provided for @statsSuccessful.
  ///
  /// In en, this message translates to:
  /// **'Successful: {count}'**
  String statsSuccessful(int count);

  /// No description provided for @statsFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed: {count}'**
  String statsFailed(int count);

  /// No description provided for @statsCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled: {count}'**
  String statsCancelled(int count);

  /// No description provided for @statsAllUsers.
  ///
  /// In en, this message translates to:
  /// **'All Users'**
  String get statsAllUsers;

  /// No description provided for @statsNoUser.
  ///
  /// In en, this message translates to:
  /// **'No User (System)'**
  String get statsNoUser;

  /// No description provided for @statsTimeAccuracy.
  ///
  /// In en, this message translates to:
  /// **'Time accuracy'**
  String get statsTimeAccuracy;

  /// No description provided for @statsTimeAccuracyHint.
  ///
  /// In en, this message translates to:
  /// **'100% = perfect estimate'**
  String get statsTimeAccuracyHint;

  /// No description provided for @statsByPrinter.
  ///
  /// In en, this message translates to:
  /// **'Prints by printer'**
  String get statsByPrinter;

  /// No description provided for @statsPrintsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} print} other{{count} prints}}'**
  String statsPrintsCount(int count);

  /// No description provided for @statsHours.
  ///
  /// In en, this message translates to:
  /// **'{hours} h'**
  String statsHours(String hours);

  /// No description provided for @statsPrinterFallback.
  ///
  /// In en, this message translates to:
  /// **'Printer #{id}'**
  String statsPrinterFallback(String id);

  /// No description provided for @statsMetricWeight.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get statsMetricWeight;

  /// No description provided for @statsMetricPrints.
  ///
  /// In en, this message translates to:
  /// **'Prints'**
  String get statsMetricPrints;

  /// No description provided for @statsMetricTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get statsMetricTime;

  /// No description provided for @statsFailureAnalysis.
  ///
  /// In en, this message translates to:
  /// **'Failure analysis'**
  String get statsFailureAnalysis;

  /// No description provided for @statsFailedOfTotal.
  ///
  /// In en, this message translates to:
  /// **'{failed} / {total} prints failed'**
  String statsFailedOfTotal(int failed, int total);

  /// No description provided for @statsTopFailureReasons.
  ///
  /// In en, this message translates to:
  /// **'Top failure reasons'**
  String get statsTopFailureReasons;

  /// No description provided for @statsNoFailures.
  ///
  /// In en, this message translates to:
  /// **'No failures in this period'**
  String get statsNoFailures;

  /// No description provided for @statsPrintActivity.
  ///
  /// In en, this message translates to:
  /// **'Print activity'**
  String get statsPrintActivity;

  /// No description provided for @statsHeatmapLess.
  ///
  /// In en, this message translates to:
  /// **'Less'**
  String get statsHeatmapLess;

  /// No description provided for @statsHeatmapMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get statsHeatmapMore;

  /// No description provided for @statsRecords.
  ///
  /// In en, this message translates to:
  /// **'Records'**
  String get statsRecords;

  /// No description provided for @statsLongestPrint.
  ///
  /// In en, this message translates to:
  /// **'Longest print'**
  String get statsLongestPrint;

  /// No description provided for @statsHeaviestPrint.
  ///
  /// In en, this message translates to:
  /// **'Heaviest print'**
  String get statsHeaviestPrint;

  /// No description provided for @statsMostExpensive.
  ///
  /// In en, this message translates to:
  /// **'Most expensive'**
  String get statsMostExpensive;

  /// No description provided for @statsBusiestDay.
  ///
  /// In en, this message translates to:
  /// **'Busiest day'**
  String get statsBusiestDay;

  /// No description provided for @statsSuccessStreak.
  ///
  /// In en, this message translates to:
  /// **'Success streak'**
  String get statsSuccessStreak;

  /// No description provided for @statsConsecutive.
  ///
  /// In en, this message translates to:
  /// **'{count} consecutive'**
  String statsConsecutive(int count);

  /// No description provided for @statsFilamentTrends.
  ///
  /// In en, this message translates to:
  /// **'Filament trends'**
  String get statsFilamentTrends;

  /// No description provided for @statsPeriodFilament.
  ///
  /// In en, this message translates to:
  /// **'Period filament'**
  String get statsPeriodFilament;

  /// No description provided for @statsPeriodCost.
  ///
  /// In en, this message translates to:
  /// **'Period cost'**
  String get statsPeriodCost;

  /// No description provided for @statsAvgPerPrint.
  ///
  /// In en, this message translates to:
  /// **'Avg per print'**
  String get statsAvgPerPrint;

  /// No description provided for @statsUsageOverTime.
  ///
  /// In en, this message translates to:
  /// **'Usage over time'**
  String get statsUsageOverTime;

  /// No description provided for @statsEnergyOverTime.
  ///
  /// In en, this message translates to:
  /// **'Energy over time'**
  String get statsEnergyOverTime;

  /// No description provided for @statsMostEnergy.
  ///
  /// In en, this message translates to:
  /// **'Most energy used'**
  String get statsMostEnergy;

  /// No description provided for @statsKwh.
  ///
  /// In en, this message translates to:
  /// **'{value} kWh'**
  String statsKwh(String value);

  /// No description provided for @statsByMaterialTitle.
  ///
  /// In en, this message translates to:
  /// **'By material'**
  String get statsByMaterialTitle;

  /// No description provided for @statsSuccessByMaterial.
  ///
  /// In en, this message translates to:
  /// **'Success by material'**
  String get statsSuccessByMaterial;

  /// No description provided for @statsColorDistribution.
  ///
  /// In en, this message translates to:
  /// **'Color distribution'**
  String get statsColorDistribution;

  /// No description provided for @statsColorShareHint.
  ///
  /// In en, this message translates to:
  /// **'Share of filament used, by weight'**
  String get statsColorShareHint;

  /// No description provided for @statsColorsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} {count, plural, one{color} other{colors}}'**
  String statsColorsCount(int count);

  /// No description provided for @statsMoreCount.
  ///
  /// In en, this message translates to:
  /// **'+{count} more'**
  String statsMoreCount(int count);

  /// No description provided for @statsPrintDuration.
  ///
  /// In en, this message translates to:
  /// **'Print duration'**
  String get statsPrintDuration;

  /// No description provided for @statsPrintHabits.
  ///
  /// In en, this message translates to:
  /// **'Print habits'**
  String get statsPrintHabits;

  /// No description provided for @statsPrintTimeOfDay.
  ///
  /// In en, this message translates to:
  /// **'Print time of day'**
  String get statsPrintTimeOfDay;

  /// No description provided for @aboutMenu.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutMenu;

  /// No description provided for @aboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutTitle;

  /// No description provided for @aboutTagline.
  ///
  /// In en, this message translates to:
  /// **'Native Android client for bambuddy — a self-hosted Bambu Lab printer manager.'**
  String get aboutTagline;

  /// This app's own build, shown directly above the server's on all three screens that name a version (drawer footer, About, watch settings). Deliberately the same wording in all three and deliberately paired with serverVersionLabel: two lines that answer the same question should not be phrased as if they answered different ones.
  ///
  /// In en, this message translates to:
  /// **'App {version}'**
  String appVersionLabel(String version);

  /// Version of the bambuddy server the app is connected to, shown under the app's own version. A noun phrase ending in a value, not a sentence.
  ///
  /// In en, this message translates to:
  /// **'Server {version}'**
  String serverVersionLabel(String version);

  /// Shown in place of the server version when the server does not answer the version route — an older build, or one that is unreachable right now.
  ///
  /// In en, this message translates to:
  /// **'Server version unknown'**
  String get serverVersionUnknown;

  /// No description provided for @aboutLicenseHeader.
  ///
  /// In en, this message translates to:
  /// **'License'**
  String get aboutLicenseHeader;

  /// No description provided for @aboutLicenseBody.
  ///
  /// In en, this message translates to:
  /// **'Bambuddy is free software released under the GNU Affero General Public License v3.0 (AGPL-3.0). You may use, study, share and modify it; if you run a modified version as a network service, you must offer its source to its users.'**
  String get aboutLicenseBody;

  /// No description provided for @aboutViewLicense.
  ///
  /// In en, this message translates to:
  /// **'Read the AGPL-3.0 license'**
  String get aboutViewLicense;

  /// No description provided for @aboutSourceHeader.
  ///
  /// In en, this message translates to:
  /// **'Source code'**
  String get aboutSourceHeader;

  /// No description provided for @aboutSourceBody.
  ///
  /// In en, this message translates to:
  /// **'The full source is available on GitHub.'**
  String get aboutSourceBody;

  /// No description provided for @aboutSourceLink.
  ///
  /// In en, this message translates to:
  /// **'Open source repository'**
  String get aboutSourceLink;

  /// No description provided for @aboutThirdParty.
  ///
  /// In en, this message translates to:
  /// **'Open-source licenses'**
  String get aboutThirdParty;

  /// No description provided for @aboutThirdPartySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Licenses of the bundled libraries'**
  String get aboutThirdPartySubtitle;

  /// Drawer entry: File Manager
  ///
  /// In en, this message translates to:
  /// **'File Manager'**
  String get fileManagerMenu;

  /// No description provided for @fileManagerTitle.
  ///
  /// In en, this message translates to:
  /// **'File Manager'**
  String get fileManagerTitle;

  /// No description provided for @fmRoot.
  ///
  /// In en, this message translates to:
  /// **'All Files'**
  String get fmRoot;

  /// No description provided for @fmSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search files…'**
  String get fmSearchHint;

  /// No description provided for @fmEmpty.
  ///
  /// In en, this message translates to:
  /// **'This folder is empty'**
  String get fmEmpty;

  /// No description provided for @fmNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No files match your filters'**
  String get fmNoMatches;

  /// No description provided for @fmSortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get fmSortBy;

  /// No description provided for @fmSortDateNewest.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get fmSortDateNewest;

  /// No description provided for @fmSortDateOldest.
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get fmSortDateOldest;

  /// No description provided for @fmSortNameAZ.
  ///
  /// In en, this message translates to:
  /// **'Name A–Z'**
  String get fmSortNameAZ;

  /// No description provided for @fmSortNameZA.
  ///
  /// In en, this message translates to:
  /// **'Name Z–A'**
  String get fmSortNameZA;

  /// No description provided for @fmSortSizeLargest.
  ///
  /// In en, this message translates to:
  /// **'Largest first'**
  String get fmSortSizeLargest;

  /// No description provided for @fmSortSizeSmallest.
  ///
  /// In en, this message translates to:
  /// **'Smallest first'**
  String get fmSortSizeSmallest;

  /// No description provided for @fmFilterType.
  ///
  /// In en, this message translates to:
  /// **'File type'**
  String get fmFilterType;

  /// No description provided for @fmAllTypes.
  ///
  /// In en, this message translates to:
  /// **'All types'**
  String get fmAllTypes;

  /// No description provided for @fmNewFolder.
  ///
  /// In en, this message translates to:
  /// **'New folder'**
  String get fmNewFolder;

  /// No description provided for @fmFolderName.
  ///
  /// In en, this message translates to:
  /// **'Folder name'**
  String get fmFolderName;

  /// No description provided for @fmFileName.
  ///
  /// In en, this message translates to:
  /// **'File name'**
  String get fmFileName;

  /// No description provided for @fmSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get fmSave;

  /// No description provided for @fmRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get fmRename;

  /// No description provided for @fmRenameFolder.
  ///
  /// In en, this message translates to:
  /// **'Rename folder'**
  String get fmRenameFolder;

  /// No description provided for @fmRenameFile.
  ///
  /// In en, this message translates to:
  /// **'Rename file'**
  String get fmRenameFile;

  /// No description provided for @fmRenamed.
  ///
  /// In en, this message translates to:
  /// **'Renamed'**
  String get fmRenamed;

  /// No description provided for @fmFolderCreated.
  ///
  /// In en, this message translates to:
  /// **'Folder created'**
  String get fmFolderCreated;

  /// No description provided for @fmDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get fmDelete;

  /// No description provided for @fmDeleted.
  ///
  /// In en, this message translates to:
  /// **'Moved to trash'**
  String get fmDeleted;

  /// No description provided for @fmDeleteFile.
  ///
  /// In en, this message translates to:
  /// **'Delete file'**
  String get fmDeleteFile;

  /// No description provided for @fmDeleteFileConfirm.
  ///
  /// In en, this message translates to:
  /// **'Move \"{name}\" to trash?'**
  String fmDeleteFileConfirm(String name);

  /// No description provided for @fmDeleteFolder.
  ///
  /// In en, this message translates to:
  /// **'Delete folder'**
  String get fmDeleteFolder;

  /// No description provided for @fmDeleteFolderConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete folder \"{name}\" and all its contents?'**
  String fmDeleteFolderConfirm(String name);

  /// No description provided for @fmDeleteSelectedConfirm.
  ///
  /// In en, this message translates to:
  /// **'Move {count} {count, plural, one{file} other{files}} to trash?'**
  String fmDeleteSelectedConfirm(int count);

  /// No description provided for @fmMoveTo.
  ///
  /// In en, this message translates to:
  /// **'Move to…'**
  String get fmMoveTo;

  /// No description provided for @fmMoved.
  ///
  /// In en, this message translates to:
  /// **'Moved'**
  String get fmMoved;

  /// No description provided for @fmFolderItems.
  ///
  /// In en, this message translates to:
  /// **'{count} {count, plural, one{item} other{items}}'**
  String fmFolderItems(int count);

  /// No description provided for @fmPrint.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get fmPrint;

  /// No description provided for @fmAddToQueue.
  ///
  /// In en, this message translates to:
  /// **'Add to queue'**
  String get fmAddToQueue;

  /// No description provided for @fmAddedToQueue.
  ///
  /// In en, this message translates to:
  /// **'Added to queue'**
  String get fmAddedToQueue;

  /// No description provided for @fmQueueTargetTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Where should this file print?} other{Where should {count} files print?}}'**
  String fmQueueTargetTitle(int count);

  /// Title of the sheet asking which cost center a bulk add to the queue is charged to; {count} is how many jobs
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Which cost center should this job be charged to?} other{Which cost center should these {count} jobs be charged to?}}'**
  String fmQueueCostCenterTitle(int count);

  /// No description provided for @fmQueueTargetAuto.
  ///
  /// In en, this message translates to:
  /// **'Model from the file'**
  String get fmQueueTargetAuto;

  /// No description provided for @fmQueueTargetAutoHint.
  ///
  /// In en, this message translates to:
  /// **'Each file waits for a printer of the model it was sliced for'**
  String get fmQueueTargetAutoHint;

  /// No description provided for @fmAddedToQueuePartial.
  ///
  /// In en, this message translates to:
  /// **'Added {added} of {total} files to the queue. {reason}'**
  String fmAddedToQueuePartial(int added, int total, String reason);

  /// No description provided for @fmQueueErrWrongModel.
  ///
  /// In en, this message translates to:
  /// **'Sliced for a different printer model.'**
  String get fmQueueErrWrongModel;

  /// No description provided for @fmQueueErrNotSliced.
  ///
  /// In en, this message translates to:
  /// **'Not sliced — only G-code files can be queued.'**
  String get fmQueueErrNotSliced;

  /// No description provided for @fmFileDetails.
  ///
  /// In en, this message translates to:
  /// **'Photos, link and notes'**
  String get fmFileDetails;

  /// No description provided for @fmPhotosEmpty.
  ///
  /// In en, this message translates to:
  /// **'No photos of the print yet'**
  String get fmPhotosEmpty;

  /// No description provided for @fmPhotoAdd.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get fmPhotoAdd;

  /// No description provided for @fmPhotoFromCamera.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get fmPhotoFromCamera;

  /// No description provided for @fmPhotoFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get fmPhotoFromGallery;

  /// No description provided for @fmPhotoFromFiles.
  ///
  /// In en, this message translates to:
  /// **'Choose from files'**
  String get fmPhotoFromFiles;

  /// No description provided for @fmPhotoAdded.
  ///
  /// In en, this message translates to:
  /// **'Photo added'**
  String get fmPhotoAdded;

  /// No description provided for @fmPhotoDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete photo'**
  String get fmPhotoDelete;

  /// No description provided for @fmPhotoDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this photo from the file?'**
  String get fmPhotoDeleteConfirm;

  /// No description provided for @fmPhotoDeleted.
  ///
  /// In en, this message translates to:
  /// **'Photo deleted'**
  String get fmPhotoDeleted;

  /// No description provided for @fmPhotoErrType.
  ///
  /// In en, this message translates to:
  /// **'Only JPG, PNG or WebP photos can be added.'**
  String get fmPhotoErrType;

  /// No description provided for @fmPhotoErrTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The photo is larger than 10 MB.'**
  String get fmPhotoErrTooLarge;

  /// No description provided for @fmPhotoPickFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the camera or the picker.'**
  String get fmPhotoPickFailed;

  /// No description provided for @fmLink.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get fmLink;

  /// No description provided for @fmLinkNone.
  ///
  /// In en, this message translates to:
  /// **'No link'**
  String get fmLinkNone;

  /// No description provided for @fmLinkEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit link'**
  String get fmLinkEdit;

  /// No description provided for @fmLinkField.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get fmLinkField;

  /// No description provided for @fmLinkSaved.
  ///
  /// In en, this message translates to:
  /// **'Link saved'**
  String get fmLinkSaved;

  /// No description provided for @fmLinkErrScheme.
  ///
  /// In en, this message translates to:
  /// **'The link has to start with http:// or https://.'**
  String get fmLinkErrScheme;

  /// No description provided for @linkOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the link.'**
  String get linkOpenFailed;

  /// No description provided for @fmSource.
  ///
  /// In en, this message translates to:
  /// **'Imported from'**
  String get fmSource;

  /// No description provided for @fmNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get fmNotes;

  /// No description provided for @fmNotesNone.
  ///
  /// In en, this message translates to:
  /// **'No notes'**
  String get fmNotesNone;

  /// No description provided for @fmNotesEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit notes'**
  String get fmNotesEdit;

  /// No description provided for @fmNotesSaved.
  ///
  /// In en, this message translates to:
  /// **'Notes saved'**
  String get fmNotesSaved;

  /// No description provided for @fmGroupAsVariants.
  ///
  /// In en, this message translates to:
  /// **'Group as versions'**
  String get fmGroupAsVariants;

  /// No description provided for @fmQueueAsVariants.
  ///
  /// In en, this message translates to:
  /// **'Queue as one job'**
  String get fmQueueAsVariants;

  /// No description provided for @fmUngroupVariants.
  ///
  /// In en, this message translates to:
  /// **'Ungroup'**
  String get fmUngroupVariants;

  /// No description provided for @fmVariantsGrouped.
  ///
  /// In en, this message translates to:
  /// **'{count} files grouped as versions'**
  String fmVariantsGrouped(int count);

  /// No description provided for @fmVariantsUngrouped.
  ///
  /// In en, this message translates to:
  /// **'Versions ungrouped'**
  String get fmVariantsUngrouped;

  /// No description provided for @fmVariantsMemberCount.
  ///
  /// In en, this message translates to:
  /// **'{count} versions'**
  String fmVariantsMemberCount(int count);

  /// No description provided for @fmVariantsGone.
  ///
  /// In en, this message translates to:
  /// **'This group no longer exists'**
  String get fmVariantsGone;

  /// No description provided for @fmUpload.
  ///
  /// In en, this message translates to:
  /// **'Upload file'**
  String get fmUpload;

  /// No description provided for @fmAddFiles.
  ///
  /// In en, this message translates to:
  /// **'Add files'**
  String get fmAddFiles;

  /// No description provided for @fmUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading…'**
  String get fmUploading;

  /// No description provided for @fmUploaded.
  ///
  /// In en, this message translates to:
  /// **'Uploaded {name}'**
  String fmUploaded(String name);

  /// No description provided for @fmUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Upload failed'**
  String get fmUploadFailed;

  /// No description provided for @fmSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String fmSelectedCount(int count);

  /// No description provided for @fmStatsFiles.
  ///
  /// In en, this message translates to:
  /// **'{count} {count, plural, one{file} other{files}}'**
  String fmStatsFiles(int count);

  /// No description provided for @fmStatsFolders.
  ///
  /// In en, this message translates to:
  /// **'{count} {count, plural, one{folder} other{folders}}'**
  String fmStatsFolders(int count);

  /// No description provided for @fmStatsFree.
  ///
  /// In en, this message translates to:
  /// **'{size} free'**
  String fmStatsFree(String size);

  /// No description provided for @fmTrash.
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get fmTrash;

  /// No description provided for @fmTrashTitle.
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get fmTrashTitle;

  /// No description provided for @fmTrashEmpty.
  ///
  /// In en, this message translates to:
  /// **'Trash is empty'**
  String get fmTrashEmpty;

  /// No description provided for @fmRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get fmRestore;

  /// No description provided for @fmRestored.
  ///
  /// In en, this message translates to:
  /// **'Restored'**
  String get fmRestored;

  /// No description provided for @fmEmptyTrash.
  ///
  /// In en, this message translates to:
  /// **'Empty trash'**
  String get fmEmptyTrash;

  /// No description provided for @fmEmptyTrashConfirm.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete all files in trash? This cannot be undone.'**
  String get fmEmptyTrashConfirm;

  /// No description provided for @fmHardDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete permanently'**
  String get fmHardDelete;

  /// No description provided for @fmHardDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete \"{name}\"? This cannot be undone.'**
  String fmHardDeleteConfirm(String name);

  /// No description provided for @fmDeletedForever.
  ///
  /// In en, this message translates to:
  /// **'Permanently deleted'**
  String get fmDeletedForever;

  /// No description provided for @fmTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get fmTags;

  /// No description provided for @fmTagsFilterTitle.
  ///
  /// In en, this message translates to:
  /// **'Filter by tags'**
  String get fmTagsFilterTitle;

  /// No description provided for @fmTagsFilterHint.
  ///
  /// In en, this message translates to:
  /// **'Tags search the whole library — the current folder is ignored.'**
  String get fmTagsFilterHint;

  /// No description provided for @fmTagsManage.
  ///
  /// In en, this message translates to:
  /// **'Manage tags'**
  String get fmTagsManage;

  /// No description provided for @fmTagsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No tags yet'**
  String get fmTagsEmpty;

  /// No description provided for @fmTagsNone.
  ///
  /// In en, this message translates to:
  /// **'No tags'**
  String get fmTagsNone;

  /// No description provided for @fmTagsApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get fmTagsApply;

  /// No description provided for @fmTagNew.
  ///
  /// In en, this message translates to:
  /// **'New tag'**
  String get fmTagNew;

  /// No description provided for @fmTagName.
  ///
  /// In en, this message translates to:
  /// **'Tag name'**
  String get fmTagName;

  /// No description provided for @fmTagRename.
  ///
  /// In en, this message translates to:
  /// **'Rename tag'**
  String get fmTagRename;

  /// No description provided for @fmTagDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete tag'**
  String get fmTagDelete;

  /// No description provided for @fmTagDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete tag \"{name}\"? Files keep everything else — they only lose this label.'**
  String fmTagDeleteConfirm(String name);

  /// No description provided for @fmTagCreated.
  ///
  /// In en, this message translates to:
  /// **'Tag created'**
  String get fmTagCreated;

  /// No description provided for @fmTagDeleted.
  ///
  /// In en, this message translates to:
  /// **'Tag deleted'**
  String get fmTagDeleted;

  /// No description provided for @fmTagExists.
  ///
  /// In en, this message translates to:
  /// **'A tag with this name already exists'**
  String get fmTagExists;

  /// No description provided for @fmTagsSaved.
  ///
  /// In en, this message translates to:
  /// **'Tags updated'**
  String get fmTagsSaved;

  /// No description provided for @fmTagsPartial.
  ///
  /// In en, this message translates to:
  /// **'Updated {count} of {total} files — the rest are not yours to edit'**
  String fmTagsPartial(int count, int total);

  /// No description provided for @fmTagsBulkTitle.
  ///
  /// In en, this message translates to:
  /// **'Tag {count} {count, plural, one{file} other{files}}'**
  String fmTagsBulkTitle(int count);

  /// No description provided for @fmTagsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get fmTagsAdd;

  /// No description provided for @fmTagsRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get fmTagsRemove;

  /// No description provided for @fmTagsReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get fmTagsReplace;

  /// No description provided for @fmTagsReplaceConfirm.
  ///
  /// In en, this message translates to:
  /// **'Replace all tags on {count} {count, plural, one{file} other{files}} with the selected ones?'**
  String fmTagsReplaceConfirm(int count);

  /// No description provided for @fmTagsPickSome.
  ///
  /// In en, this message translates to:
  /// **'Pick at least one tag'**
  String get fmTagsPickSome;

  /// No description provided for @makerworldTitle.
  ///
  /// In en, this message translates to:
  /// **'MakerWorld'**
  String get makerworldTitle;

  /// Drawer entry and title of the screen holding the MakerWorld and Manyfold tabs
  ///
  /// In en, this message translates to:
  /// **'Model Sources'**
  String get modelSourcesTitle;

  /// Tab name: Manyfold, a self-hosted 3D model library (product name)
  ///
  /// In en, this message translates to:
  /// **'Manyfold'**
  String get manyfoldTitle;

  /// Manyfold tab: description
  ///
  /// In en, this message translates to:
  /// **'Browse and search your Manyfold library and import its files to slice and print them.'**
  String get mfDescription;

  /// Manyfold tab: notConnectedTitle
  ///
  /// In en, this message translates to:
  /// **'Manyfold is not connected'**
  String get mfNotConnectedTitle;

  /// Manyfold tab: notConnectedBody
  ///
  /// In en, this message translates to:
  /// **'Ask an administrator to connect your Manyfold library.'**
  String get mfNotConnectedBody;

  /// Manyfold tab: connectionTitle
  ///
  /// In en, this message translates to:
  /// **'Manyfold connection'**
  String get mfConnectionTitle;

  /// Manyfold tab: connectionHelp
  ///
  /// In en, this message translates to:
  /// **'In Manyfold, open Settings → API and create an application with the scopes “public” and “read”. Enter its client ID and secret here. Bambuddy sees the models the application\'s owner can see.'**
  String get mfConnectionHelp;

  /// Manyfold tab: url
  ///
  /// In en, this message translates to:
  /// **'Manyfold URL'**
  String get mfUrl;

  /// Manyfold tab: urlPlaceholder
  ///
  /// In en, this message translates to:
  /// **'http://192.168.1.10:3214'**
  String get mfUrlPlaceholder;

  /// Manyfold tab: clientId
  ///
  /// In en, this message translates to:
  /// **'Client ID'**
  String get mfClientId;

  /// Manyfold tab: clientSecret
  ///
  /// In en, this message translates to:
  /// **'Client secret'**
  String get mfClientSecret;

  /// Manyfold tab: clientSecretStored
  ///
  /// In en, this message translates to:
  /// **'Stored. Leave empty to keep it.'**
  String get mfClientSecretStored;

  /// Manyfold tab: test
  ///
  /// In en, this message translates to:
  /// **'Test connection'**
  String get mfTest;

  /// Manyfold connection form: stores the URL, client ID and secret
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get mfSave;

  /// Snackbar after the Manyfold connection was stored
  ///
  /// In en, this message translates to:
  /// **'Settings saved'**
  String get mfSaved;

  /// Manyfold tab: testOk
  ///
  /// In en, this message translates to:
  /// **'Connected. Models Bambuddy can see: {count}'**
  String mfTestOk(int count);

  /// Manyfold tab: disconnect
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get mfDisconnect;

  /// Manyfold tab: disconnectTitle
  ///
  /// In en, this message translates to:
  /// **'Disconnect Manyfold?'**
  String get mfDisconnectTitle;

  /// Manyfold tab: disconnectBody
  ///
  /// In en, this message translates to:
  /// **'Bambuddy forgets the Manyfold URL, client ID and secret. Files you imported stay in your library.'**
  String get mfDisconnectBody;

  /// Manyfold tab: disconnected
  ///
  /// In en, this message translates to:
  /// **'Manyfold disconnected'**
  String get mfDisconnected;

  /// Manyfold tab: editConnection
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get mfEditConnection;

  /// Manyfold tab: searchPlaceholder
  ///
  /// In en, this message translates to:
  /// **'Search models'**
  String get mfSearchPlaceholder;

  /// Manyfold tab: modelCount
  ///
  /// In en, this message translates to:
  /// **'Models: {count}'**
  String mfModelCount(int count);

  /// Manyfold tab: noModels
  ///
  /// In en, this message translates to:
  /// **'No models found.'**
  String get mfNoModels;

  /// Manyfold tab: previous
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get mfPrevious;

  /// Manyfold tab: next
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get mfNext;

  /// Manyfold tab: page
  ///
  /// In en, this message translates to:
  /// **'Page {page}'**
  String mfPage(int page);

  /// Manyfold tab: openInManyfold
  ///
  /// In en, this message translates to:
  /// **'Open in Manyfold'**
  String get mfOpenInManyfold;

  /// Manyfold tab: license
  ///
  /// In en, this message translates to:
  /// **'License'**
  String get mfLicense;

  /// Manyfold tab: files
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get mfFiles;

  /// Manyfold tab: noFiles
  ///
  /// In en, this message translates to:
  /// **'This model has no files.'**
  String get mfNoFiles;

  /// Manyfold tab: importTo
  ///
  /// In en, this message translates to:
  /// **'Import to'**
  String get mfImportTo;

  /// Manyfold tab: folderAuto
  ///
  /// In en, this message translates to:
  /// **'Manyfold folder'**
  String get mfFolderAuto;

  /// Manyfold tab: import
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get mfImport;

  /// Manyfold tab: importing
  ///
  /// In en, this message translates to:
  /// **'Importing…'**
  String get mfImporting;

  /// Manyfold tab: imported
  ///
  /// In en, this message translates to:
  /// **'Imported {filename}'**
  String mfImported(String filename);

  /// Manyfold tab: alreadyInLibrary
  ///
  /// In en, this message translates to:
  /// **'Already in your library'**
  String get mfAlreadyInLibrary;

  /// Manyfold tab: inLibrary
  ///
  /// In en, this message translates to:
  /// **'In library'**
  String get mfInLibrary;

  /// Manyfold tab: showInLibrary
  ///
  /// In en, this message translates to:
  /// **'Show in library'**
  String get mfShowInLibrary;

  /// Manyfold tab: notImportable
  ///
  /// In en, this message translates to:
  /// **'Bambuddy can\'t slice or print this type'**
  String get mfNotImportable;

  /// Manyfold tab: selectAll
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get mfSelectAll;

  /// Manyfold tab: selectFile
  ///
  /// In en, this message translates to:
  /// **'Select {name}'**
  String mfSelectFile(String name);

  /// Manyfold tab: importSelected
  ///
  /// In en, this message translates to:
  /// **'Import selected ({count})'**
  String mfImportSelected(int count);

  /// Manyfold tab: importAll
  ///
  /// In en, this message translates to:
  /// **'Import all'**
  String get mfImportAll;

  /// Manyfold tab: importProgress
  ///
  /// In en, this message translates to:
  /// **'Importing {current}/{total}'**
  String mfImportProgress(int current, int total);

  /// Manyfold tab: bulkDone
  ///
  /// In en, this message translates to:
  /// **'Imported: {imported} · already in library: {existing} · failed: {failed}'**
  String mfBulkDone(int imported, int existing, int failed);

  /// Manyfold tab: bulkFailed
  ///
  /// In en, this message translates to:
  /// **'Not imported: {names}. {reason}'**
  String mfBulkFailed(String names, String reason);

  /// Manyfold tab: bulkNothing
  ///
  /// In en, this message translates to:
  /// **'Nothing to import: every printable file is already in your library.'**
  String get mfBulkNothing;

  /// Manyfold tab: selectModel
  ///
  /// In en, this message translates to:
  /// **'Select {name}'**
  String mfSelectModel(String name);

  /// Manyfold tab: selectPage
  ///
  /// In en, this message translates to:
  /// **'Select page'**
  String get mfSelectPage;

  /// Manyfold tab: modelsSelected
  ///
  /// In en, this message translates to:
  /// **'Models selected: {count}'**
  String mfModelsSelected(int count);

  /// Manyfold tab: importModels
  ///
  /// In en, this message translates to:
  /// **'Import their files'**
  String get mfImportModels;

  /// Manyfold tab: clearSelection
  ///
  /// In en, this message translates to:
  /// **'Clear selection'**
  String get mfClearSelection;

  /// Manyfold tab: collectProgress
  ///
  /// In en, this message translates to:
  /// **'Reading models {current}/{total}'**
  String mfCollectProgress(int current, int total);

  /// Manyfold tab: modelsUnreadable
  ///
  /// In en, this message translates to:
  /// **'Could not read: {names}'**
  String mfModelsUnreadable(String names);

  /// Manyfold tab: error text for server code manyfold_not_configured
  ///
  /// In en, this message translates to:
  /// **'Manyfold is not connected.'**
  String get mfErrNotConfigured;

  /// Manyfold tab: error text for server code manyfold_credentials
  ///
  /// In en, this message translates to:
  /// **'Manyfold did not accept the client ID or secret.'**
  String get mfErrCredentials;

  /// Manyfold tab: error text for server code manyfold_scope
  ///
  /// In en, this message translates to:
  /// **'The Manyfold application needs the “read” scope. Edit it in Manyfold under Settings → API.'**
  String get mfErrScope;

  /// Manyfold tab: error text for server code manyfold_rate_limited
  ///
  /// In en, this message translates to:
  /// **'Manyfold is limiting sign-ins. Try again in a few minutes.'**
  String get mfErrRateLimited;

  /// Manyfold tab: error text for server code manyfold_unreachable
  ///
  /// In en, this message translates to:
  /// **'Bambuddy can\'t reach Manyfold. Check the URL and that Manyfold is running.'**
  String get mfErrUnreachable;

  /// Manyfold tab: error text for server code manyfold_forbidden
  ///
  /// In en, this message translates to:
  /// **'Manyfold refused access. Check that the application\'s owner can see this model.'**
  String get mfErrForbidden;

  /// Manyfold tab: error text for server code manyfold_not_found
  ///
  /// In en, this message translates to:
  /// **'Manyfold can\'t find this model or file.'**
  String get mfErrNotFound;

  /// Manyfold tab: error text for server code manyfold_too_large
  ///
  /// In en, this message translates to:
  /// **'The file is larger than 200 MB.'**
  String get mfErrTooLarge;

  /// Manyfold tab: error text for server code manyfold_not_importable
  ///
  /// In en, this message translates to:
  /// **'Only 3MF, STL and STEP files can be imported.'**
  String get mfErrNotImportable;

  /// Manyfold tab: error text for server code manyfold_bad_url
  ///
  /// In en, this message translates to:
  /// **'Enter the Manyfold URL starting with http:// or https://.'**
  String get mfErrBadUrl;

  /// Manyfold tab: error text for server code manyfold_secret_required
  ///
  /// In en, this message translates to:
  /// **'Enter the client secret.'**
  String get mfErrSecretRequired;

  /// Manyfold tab: error text for server code manyfold_failed
  ///
  /// In en, this message translates to:
  /// **'Manyfold answered with an error.'**
  String get mfErrFailed;

  /// No description provided for @mwUrlHint.
  ///
  /// In en, this message translates to:
  /// **'https://makerworld.com/en/models/… or any MakerWorld link'**
  String get mwUrlHint;

  /// No description provided for @mwResolve.
  ///
  /// In en, this message translates to:
  /// **'Resolve'**
  String get mwResolve;

  /// No description provided for @mwEnterUrl.
  ///
  /// In en, this message translates to:
  /// **'Enter a MakerWorld URL'**
  String get mwEnterUrl;

  /// No description provided for @mwUntitledModel.
  ///
  /// In en, this message translates to:
  /// **'Untitled model'**
  String get mwUntitledModel;

  /// No description provided for @mwPlatesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No plates} =1{1 plate} other{{count} plates}}'**
  String mwPlatesCount(int count);

  /// No description provided for @mwNoPlates.
  ///
  /// In en, this message translates to:
  /// **'No plates found for this model.'**
  String get mwNoPlates;

  /// No description provided for @mwImport.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get mwImport;

  /// No description provided for @mwShowAllPlates.
  ///
  /// In en, this message translates to:
  /// **'Show all {count} plates'**
  String mwShowAllPlates(int count);

  /// No description provided for @mwShowLess.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get mwShowLess;

  /// No description provided for @mwInLibrary.
  ///
  /// In en, this message translates to:
  /// **'In library'**
  String get mwInLibrary;

  /// No description provided for @mwImported.
  ///
  /// In en, this message translates to:
  /// **'Imported to your library'**
  String get mwImported;

  /// No description provided for @mwAlreadyInLibrary.
  ///
  /// In en, this message translates to:
  /// **'Already in your library'**
  String get mwAlreadyInLibrary;

  /// No description provided for @mwViewInFiles.
  ///
  /// In en, this message translates to:
  /// **'Open Files'**
  String get mwViewInFiles;

  /// No description provided for @mwRecentImports.
  ///
  /// In en, this message translates to:
  /// **'Recent imports'**
  String get mwRecentImports;

  /// No description provided for @mwNoRecent.
  ///
  /// In en, this message translates to:
  /// **'No recent imports yet'**
  String get mwNoRecent;

  /// No description provided for @mwOpenOnMakerworld.
  ///
  /// In en, this message translates to:
  /// **'Open on MakerWorld'**
  String get mwOpenOnMakerworld;

  /// No description provided for @mwLoginRequired.
  ///
  /// In en, this message translates to:
  /// **'Sign in to your Bambu Cloud account to download MakerWorld models.'**
  String get mwLoginRequired;

  /// Drawer entry: Bambu Cloud login/account
  ///
  /// In en, this message translates to:
  /// **'Bambu Cloud account'**
  String get cloudAccountMenu;

  /// No description provided for @cloudAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Bambu Cloud'**
  String get cloudAccountTitle;

  /// No description provided for @cloudCredsNote.
  ///
  /// In en, this message translates to:
  /// **'Sign in with your Bambu Lab account. These credentials are used only to download models from MakerWorld.'**
  String get cloudCredsNote;

  /// No description provided for @cloudEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get cloudEmail;

  /// No description provided for @cloudPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get cloudPassword;

  /// No description provided for @cloudShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get cloudShowPassword;

  /// No description provided for @cloudHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get cloudHidePassword;

  /// No description provided for @cloudRegionGlobal.
  ///
  /// In en, this message translates to:
  /// **'Global'**
  String get cloudRegionGlobal;

  /// No description provided for @cloudRegionChina.
  ///
  /// In en, this message translates to:
  /// **'China'**
  String get cloudRegionChina;

  /// No description provided for @cloudSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get cloudSignIn;

  /// No description provided for @cloudSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get cloudSignOut;

  /// No description provided for @cloudSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Signed in'**
  String get cloudSignedIn;

  /// No description provided for @cloudSignedInOk.
  ///
  /// In en, this message translates to:
  /// **'Signed in to Bambu Cloud'**
  String get cloudSignedInOk;

  /// No description provided for @cloudSignInFailed.
  ///
  /// In en, this message translates to:
  /// **'Sign-in failed'**
  String get cloudSignInFailed;

  /// No description provided for @cloudFillCredentials.
  ///
  /// In en, this message translates to:
  /// **'Enter your email and password'**
  String get cloudFillCredentials;

  /// No description provided for @cloudVerify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get cloudVerify;

  /// No description provided for @cloudVerificationCode.
  ///
  /// In en, this message translates to:
  /// **'Verification code'**
  String get cloudVerificationCode;

  /// No description provided for @cloudVerificationPrompt.
  ///
  /// In en, this message translates to:
  /// **'Enter the verification code to finish signing in.'**
  String get cloudVerificationPrompt;

  /// No description provided for @cloudEnterCode.
  ///
  /// In en, this message translates to:
  /// **'Enter the verification code'**
  String get cloudEnterCode;

  /// Drawer entry: filament swatch codes
  ///
  /// In en, this message translates to:
  /// **'Swatch Codes'**
  String get swatchCodesMenu;

  /// No description provided for @swatchCodesTitle.
  ///
  /// In en, this message translates to:
  /// **'Swatch Codes'**
  String get swatchCodesTitle;

  /// No description provided for @swatchSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by code or name'**
  String get swatchSearchHint;

  /// No description provided for @swatchSectionCodes.
  ///
  /// In en, this message translates to:
  /// **'Codes'**
  String get swatchSectionCodes;

  /// No description provided for @swatchSectionUncoded.
  ///
  /// In en, this message translates to:
  /// **'Inventory filaments without codes'**
  String get swatchSectionUncoded;

  /// No description provided for @swatchNoCodes.
  ///
  /// In en, this message translates to:
  /// **'No swatch codes yet'**
  String get swatchNoCodes;

  /// No description provided for @swatchNoCodesHint.
  ///
  /// In en, this message translates to:
  /// **'Create a code to label a filament sample.'**
  String get swatchNoCodesHint;

  /// No description provided for @swatchNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No codes match \"{query}\"'**
  String swatchNoMatch(String query);

  /// No description provided for @swatchAllCoded.
  ///
  /// In en, this message translates to:
  /// **'All inventory filaments have codes'**
  String get swatchAllCoded;

  /// No description provided for @swatchNewCode.
  ///
  /// In en, this message translates to:
  /// **'New code'**
  String get swatchNewCode;

  /// No description provided for @swatchGenerate.
  ///
  /// In en, this message translates to:
  /// **'Generate'**
  String get swatchGenerate;

  /// No description provided for @swatchGenerateCode.
  ///
  /// In en, this message translates to:
  /// **'Generate code'**
  String get swatchGenerateCode;

  /// No description provided for @swatchExists.
  ///
  /// In en, this message translates to:
  /// **'That filament already has a code'**
  String get swatchExists;

  /// No description provided for @swatchCreatedSnack.
  ///
  /// In en, this message translates to:
  /// **'Created code {code}'**
  String swatchCreatedSnack(String code);

  /// No description provided for @swatchUpdatedSnack.
  ///
  /// In en, this message translates to:
  /// **'Updated code {code}'**
  String swatchUpdatedSnack(String code);

  /// No description provided for @swatchCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied {code}'**
  String swatchCopied(String code);

  /// No description provided for @swatchDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get swatchDelete;

  /// No description provided for @swatchDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete code?'**
  String get swatchDeleteTitle;

  /// No description provided for @swatchDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Code {code} for {name} will be removed.'**
  String swatchDeleteBody(String code, String name);

  /// No description provided for @swatchExport.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get swatchExport;

  /// No description provided for @swatchImport.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get swatchImport;

  /// No description provided for @swatchExportEmpty.
  ///
  /// In en, this message translates to:
  /// **'No codes to export'**
  String get swatchExportEmpty;

  /// No description provided for @swatchExported.
  ///
  /// In en, this message translates to:
  /// **'Exported {count, plural, =1{1 code} other{{count} codes}}'**
  String swatchExported(int count);

  /// No description provided for @swatchExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Export failed'**
  String get swatchExportFailed;

  /// No description provided for @swatchImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Import codes?'**
  String get swatchImportTitle;

  /// No description provided for @swatchImportWarning.
  ///
  /// In en, this message translates to:
  /// **'This replaces all {existing} existing codes with {incoming} codes from the file. This cannot be undone.'**
  String swatchImportWarning(int existing, int incoming);

  /// No description provided for @swatchImportConfirm.
  ///
  /// In en, this message translates to:
  /// **'Replace all'**
  String get swatchImportConfirm;

  /// No description provided for @swatchImported.
  ///
  /// In en, this message translates to:
  /// **'Imported {count, plural, =1{1 code} other{{count} codes}}'**
  String swatchImported(int count);

  /// No description provided for @swatchImportFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read that file'**
  String get swatchImportFailed;

  /// No description provided for @swatchImportEmpty.
  ///
  /// In en, this message translates to:
  /// **'No codes found in file'**
  String get swatchImportEmpty;

  /// No description provided for @swatchFormTitle.
  ///
  /// In en, this message translates to:
  /// **'New swatch code'**
  String get swatchFormTitle;

  /// No description provided for @swatchEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit code'**
  String get swatchEditTitle;

  /// No description provided for @swatchSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get swatchSave;

  /// No description provided for @swatchRegenerate.
  ///
  /// In en, this message translates to:
  /// **'Regenerate'**
  String get swatchRegenerate;

  /// No description provided for @swatchFieldCode.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get swatchFieldCode;

  /// No description provided for @swatchCodeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Use 6 characters: digits and letters, no 0, 1, I, L or O'**
  String get swatchCodeInvalid;

  /// No description provided for @swatchCodeTaken.
  ///
  /// In en, this message translates to:
  /// **'That code is already in use'**
  String get swatchCodeTaken;

  /// No description provided for @swatchFieldBrand.
  ///
  /// In en, this message translates to:
  /// **'Manufacturer'**
  String get swatchFieldBrand;

  /// No description provided for @swatchFieldMaterial.
  ///
  /// In en, this message translates to:
  /// **'Material'**
  String get swatchFieldMaterial;

  /// No description provided for @swatchFieldVariant.
  ///
  /// In en, this message translates to:
  /// **'Variant'**
  String get swatchFieldVariant;

  /// No description provided for @swatchFieldColor.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get swatchFieldColor;

  /// No description provided for @swatchFieldHex.
  ///
  /// In en, this message translates to:
  /// **'Color hex'**
  String get swatchFieldHex;

  /// No description provided for @swatchMaterialRequired.
  ///
  /// In en, this message translates to:
  /// **'Material is required'**
  String get swatchMaterialRequired;

  /// No description provided for @swatchNoCatalogColors.
  ///
  /// In en, this message translates to:
  /// **'No catalog colors available. Enter a color name and hex manually.'**
  String get swatchNoCatalogColors;

  /// No description provided for @projectsMenu.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get projectsMenu;

  /// No description provided for @projectsTitle.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get projectsTitle;

  /// No description provided for @projectsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No projects yet'**
  String get projectsEmpty;

  /// No description provided for @projectsFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get projectsFilterAll;

  /// No description provided for @projectCreate.
  ///
  /// In en, this message translates to:
  /// **'New project'**
  String get projectCreate;

  /// No description provided for @projectEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit project'**
  String get projectEdit;

  /// No description provided for @projectDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get projectDelete;

  /// No description provided for @projectDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete project?'**
  String get projectDeleteTitle;

  /// No description provided for @projectDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'“{name}” will be removed. Linked prints stay in the archive.'**
  String projectDeleteBody(String name);

  /// No description provided for @projectDeleted.
  ///
  /// In en, this message translates to:
  /// **'Project deleted'**
  String get projectDeleted;

  /// No description provided for @projectSaved.
  ///
  /// In en, this message translates to:
  /// **'Project saved'**
  String get projectSaved;

  /// No description provided for @projectName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get projectName;

  /// No description provided for @projectNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Name is required'**
  String get projectNameRequired;

  /// No description provided for @projectDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get projectDescription;

  /// No description provided for @projectNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get projectNotes;

  /// No description provided for @projectStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get projectStatus;

  /// No description provided for @projectPriority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get projectPriority;

  /// No description provided for @projectColor.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get projectColor;

  /// No description provided for @projectDueDate.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get projectDueDate;

  /// No description provided for @projectDueDateClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get projectDueDateClear;

  /// No description provided for @projectBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get projectBudget;

  /// No description provided for @projectTargetCount.
  ///
  /// In en, this message translates to:
  /// **'Target plates'**
  String get projectTargetCount;

  /// No description provided for @projectTargetPartsCount.
  ///
  /// In en, this message translates to:
  /// **'Target parts'**
  String get projectTargetPartsCount;

  /// No description provided for @projectTargetSets.
  ///
  /// In en, this message translates to:
  /// **'Target sets'**
  String get projectTargetSets;

  /// No description provided for @projectTargetSetsHint.
  ///
  /// In en, this message translates to:
  /// **'How many times each file in the project should be printed'**
  String get projectTargetSetsHint;

  /// No description provided for @projectTags.
  ///
  /// In en, this message translates to:
  /// **'Tags (comma-separated)'**
  String get projectTags;

  /// No description provided for @projectUrl.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get projectUrl;

  /// No description provided for @projectParent.
  ///
  /// In en, this message translates to:
  /// **'Parent project'**
  String get projectParent;

  /// No description provided for @projectParentNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get projectParentNone;

  /// No description provided for @projectSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get projectSave;

  /// No description provided for @projectStatusPlanning.
  ///
  /// In en, this message translates to:
  /// **'Planning'**
  String get projectStatusPlanning;

  /// No description provided for @projectStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get projectStatusActive;

  /// No description provided for @projectStatusOnHold.
  ///
  /// In en, this message translates to:
  /// **'On hold'**
  String get projectStatusOnHold;

  /// No description provided for @projectStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get projectStatusCompleted;

  /// No description provided for @projectStatusArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get projectStatusArchived;

  /// No description provided for @projectPriorityLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get projectPriorityLow;

  /// No description provided for @projectPriorityNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get projectPriorityNormal;

  /// No description provided for @projectPriorityHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get projectPriorityHigh;

  /// No description provided for @projectPriorityUrgent.
  ///
  /// In en, this message translates to:
  /// **'Urgent'**
  String get projectPriorityUrgent;

  /// No description provided for @projectTabBom.
  ///
  /// In en, this message translates to:
  /// **'BOM'**
  String get projectTabBom;

  /// No description provided for @projectTabTimeline.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get projectTabTimeline;

  /// No description provided for @projectTabFiles.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get projectTabFiles;

  /// No description provided for @projectTabAttachments.
  ///
  /// In en, this message translates to:
  /// **'Attachments'**
  String get projectTabAttachments;

  /// No description provided for @projectStatProgress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get projectStatProgress;

  /// No description provided for @projectStatPartsProgress.
  ///
  /// In en, this message translates to:
  /// **'Parts'**
  String get projectStatPartsProgress;

  /// No description provided for @projectStatSets.
  ///
  /// In en, this message translates to:
  /// **'Complete sets'**
  String get projectStatSets;

  /// No description provided for @projectSetsOfTarget.
  ///
  /// In en, this message translates to:
  /// **'{done} of {target}'**
  String projectSetsOfTarget(int done, int target);

  /// No description provided for @projectStatPrints.
  ///
  /// In en, this message translates to:
  /// **'Plates'**
  String get projectStatPrints;

  /// No description provided for @projectStatCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get projectStatCompleted;

  /// No description provided for @projectStatFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get projectStatFailed;

  /// No description provided for @projectStatQueued.
  ///
  /// In en, this message translates to:
  /// **'Queued'**
  String get projectStatQueued;

  /// No description provided for @projectStatPrintTime.
  ///
  /// In en, this message translates to:
  /// **'Print time'**
  String get projectStatPrintTime;

  /// No description provided for @projectStatFilament.
  ///
  /// In en, this message translates to:
  /// **'Filament'**
  String get projectStatFilament;

  /// No description provided for @projectStatCost.
  ///
  /// In en, this message translates to:
  /// **'Est. cost'**
  String get projectStatCost;

  /// No description provided for @projectStatEnergy.
  ///
  /// In en, this message translates to:
  /// **'Energy'**
  String get projectStatEnergy;

  /// No description provided for @projectStatBom.
  ///
  /// In en, this message translates to:
  /// **'BOM'**
  String get projectStatBom;

  /// No description provided for @projectChildren.
  ///
  /// In en, this message translates to:
  /// **'Sub-projects'**
  String get projectChildren;

  /// No description provided for @projectDueOn.
  ///
  /// In en, this message translates to:
  /// **'Due {date}'**
  String projectDueOn(String date);

  /// No description provided for @projectAddArchives.
  ///
  /// In en, this message translates to:
  /// **'Add archives'**
  String get projectAddArchives;

  /// No description provided for @archiveAddToProject.
  ///
  /// In en, this message translates to:
  /// **'Add to project'**
  String get archiveAddToProject;

  /// No description provided for @projectArchivesAdded.
  ///
  /// In en, this message translates to:
  /// **'Added to project'**
  String get projectArchivesAdded;

  /// No description provided for @projectPickTitle.
  ///
  /// In en, this message translates to:
  /// **'Pick a project'**
  String get projectPickTitle;

  /// No description provided for @projectBomEmpty.
  ///
  /// In en, this message translates to:
  /// **'No BOM items'**
  String get projectBomEmpty;

  /// No description provided for @bomAdd.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get bomAdd;

  /// No description provided for @bomEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit item'**
  String get bomEditTitle;

  /// No description provided for @bomAddTitle.
  ///
  /// In en, this message translates to:
  /// **'New item'**
  String get bomAddTitle;

  /// No description provided for @bomName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get bomName;

  /// No description provided for @bomQtyNeeded.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get bomQtyNeeded;

  /// No description provided for @bomUnitPrice.
  ///
  /// In en, this message translates to:
  /// **'Unit price'**
  String get bomUnitPrice;

  /// No description provided for @bomSourcingUrl.
  ///
  /// In en, this message translates to:
  /// **'Source URL'**
  String get bomSourcingUrl;

  /// No description provided for @bomRemarks.
  ///
  /// In en, this message translates to:
  /// **'Remarks'**
  String get bomRemarks;

  /// No description provided for @bomDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete item'**
  String get bomDelete;

  /// No description provided for @projectTimelineEmpty.
  ///
  /// In en, this message translates to:
  /// **'No events yet'**
  String get projectTimelineEmpty;

  /// No description provided for @projectAttachmentsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No attachments'**
  String get projectAttachmentsEmpty;

  /// No description provided for @projectFilesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No printable files'**
  String get projectFilesEmpty;

  /// No description provided for @projectAttachmentUpload.
  ///
  /// In en, this message translates to:
  /// **'Upload file'**
  String get projectAttachmentUpload;

  /// No description provided for @projectAttachmentDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get projectAttachmentDownload;

  /// No description provided for @projectAttachmentDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get projectAttachmentDelete;

  /// No description provided for @projectAttachmentDeleted.
  ///
  /// In en, this message translates to:
  /// **'Attachment deleted'**
  String get projectAttachmentDeleted;

  /// No description provided for @projectAttachmentUploaded.
  ///
  /// In en, this message translates to:
  /// **'Attachment uploaded'**
  String get projectAttachmentUploaded;

  /// No description provided for @projectFileSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved to {path}'**
  String projectFileSaved(String path);

  /// No description provided for @projectDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Download failed'**
  String get projectDownloadFailed;

  /// No description provided for @projectCoverUpload.
  ///
  /// In en, this message translates to:
  /// **'Set cover image'**
  String get projectCoverUpload;

  /// No description provided for @projectCoverDelete.
  ///
  /// In en, this message translates to:
  /// **'Remove cover image'**
  String get projectCoverDelete;

  /// No description provided for @projectCoverUpdated.
  ///
  /// In en, this message translates to:
  /// **'Cover updated'**
  String get projectCoverUpdated;

  /// No description provided for @projectCoverRemoved.
  ///
  /// In en, this message translates to:
  /// **'Cover removed'**
  String get projectCoverRemoved;

  /// No description provided for @projectMenuExport.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get projectMenuExport;

  /// No description provided for @projectMenuCreateTemplate.
  ///
  /// In en, this message translates to:
  /// **'Save as template'**
  String get projectMenuCreateTemplate;

  /// No description provided for @projectMenuImport.
  ///
  /// In en, this message translates to:
  /// **'Import project'**
  String get projectMenuImport;

  /// No description provided for @projectFromTemplate.
  ///
  /// In en, this message translates to:
  /// **'Create from template'**
  String get projectFromTemplate;

  /// No description provided for @projectExported.
  ///
  /// In en, this message translates to:
  /// **'Exported to {path}'**
  String projectExported(String path);

  /// No description provided for @projectTemplateCreated.
  ///
  /// In en, this message translates to:
  /// **'Template created'**
  String get projectTemplateCreated;

  /// No description provided for @projectImported.
  ///
  /// In en, this message translates to:
  /// **'Project imported'**
  String get projectImported;

  /// No description provided for @projectImportFailed.
  ///
  /// In en, this message translates to:
  /// **'Import failed'**
  String get projectImportFailed;

  /// No description provided for @projectUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading…'**
  String get projectUploading;

  /// No description provided for @projectLinkFolder.
  ///
  /// In en, this message translates to:
  /// **'Link folder'**
  String get projectLinkFolder;

  /// No description provided for @projectNoFoldersToLink.
  ///
  /// In en, this message translates to:
  /// **'No folders available to link'**
  String get projectNoFoldersToLink;

  /// No description provided for @projectUnlinkFolder.
  ///
  /// In en, this message translates to:
  /// **'Unlink folder'**
  String get projectUnlinkFolder;

  /// No description provided for @projectFolderLinked.
  ///
  /// In en, this message translates to:
  /// **'Folder linked'**
  String get projectFolderLinked;

  /// No description provided for @projectFolderUnlinked.
  ///
  /// In en, this message translates to:
  /// **'Folder unlinked'**
  String get projectFolderUnlinked;

  /// No description provided for @projectNotesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notes yet'**
  String get projectNotesEmpty;

  /// No description provided for @projectFolderFileCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} file} other{{count} files}}'**
  String projectFolderFileCount(int count);

  /// No description provided for @projectRemainingShort.
  ///
  /// In en, this message translates to:
  /// **'{count} left'**
  String projectRemainingShort(int count);

  /// No description provided for @sliceAction.
  ///
  /// In en, this message translates to:
  /// **'Slice'**
  String get sliceAction;

  /// No description provided for @sliceTitle.
  ///
  /// In en, this message translates to:
  /// **'Slice file'**
  String get sliceTitle;

  /// No description provided for @slicePrinter.
  ///
  /// In en, this message translates to:
  /// **'Printer'**
  String get slicePrinter;

  /// No description provided for @sliceProcess.
  ///
  /// In en, this message translates to:
  /// **'Process / Quality'**
  String get sliceProcess;

  /// No description provided for @sliceBedType.
  ///
  /// In en, this message translates to:
  /// **'Build plate'**
  String get sliceBedType;

  /// No description provided for @sliceBedDefault.
  ///
  /// In en, this message translates to:
  /// **'Default (from preset)'**
  String get sliceBedDefault;

  /// No description provided for @sliceFilament.
  ///
  /// In en, this message translates to:
  /// **'Filament'**
  String get sliceFilament;

  /// No description provided for @sliceFilamentNumbered.
  ///
  /// In en, this message translates to:
  /// **'Filament {n}'**
  String sliceFilamentNumbered(String n);

  /// No description provided for @sliceAutoOrient.
  ///
  /// In en, this message translates to:
  /// **'Auto orient'**
  String get sliceAutoOrient;

  /// No description provided for @sliceAutoOrientHint.
  ///
  /// In en, this message translates to:
  /// **'Turns each object onto its best printing side.'**
  String get sliceAutoOrientHint;

  /// No description provided for @sliceAutoArrange.
  ///
  /// In en, this message translates to:
  /// **'Auto arrange'**
  String get sliceAutoArrange;

  /// No description provided for @sliceAutoArrangeHint.
  ///
  /// In en, this message translates to:
  /// **'Lays the objects out on the plate again.'**
  String get sliceAutoArrangeHint;

  /// No description provided for @sliceDesignedFor.
  ///
  /// In en, this message translates to:
  /// **'This file is for {printer}'**
  String sliceDesignedFor(String printer);

  /// No description provided for @sliceUseDesignedPrinter.
  ///
  /// In en, this message translates to:
  /// **'Switch'**
  String get sliceUseDesignedPrinter;

  /// No description provided for @sliceAsDesigned.
  ///
  /// In en, this message translates to:
  /// **'Use the file\'s own settings'**
  String get sliceAsDesigned;

  /// No description provided for @sliceAsDesignedHint.
  ///
  /// In en, this message translates to:
  /// **'The designer\'s settings instead of the profiles above.'**
  String get sliceAsDesignedHint;

  /// No description provided for @sliceAsDesignedInactive.
  ///
  /// In en, this message translates to:
  /// **'Not used — the file decides'**
  String get sliceAsDesignedInactive;

  /// No description provided for @sliceFilamentUnused.
  ///
  /// In en, this message translates to:
  /// **'Not used by this plate'**
  String get sliceFilamentUnused;

  /// No description provided for @processSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Process settings'**
  String get processSettingsTitle;

  /// No description provided for @sliceProcessSettingsNeedsProcess.
  ///
  /// In en, this message translates to:
  /// **'Pick a process preset first'**
  String get sliceProcessSettingsNeedsProcess;

  /// No description provided for @sliceProcessSettingsUnchanged.
  ///
  /// In en, this message translates to:
  /// **'Using the preset as it is'**
  String get sliceProcessSettingsUnchanged;

  /// No description provided for @sliceProcessSettingsChanged.
  ///
  /// In en, this message translates to:
  /// **'{count} changed'**
  String sliceProcessSettingsChanged(int count);

  /// No description provided for @processSettingsModeSimple.
  ///
  /// In en, this message translates to:
  /// **'Simple'**
  String get processSettingsModeSimple;

  /// No description provided for @processSettingsModeAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get processSettingsModeAdvanced;

  /// No description provided for @processSettingsModeExpert.
  ///
  /// In en, this message translates to:
  /// **'Expert'**
  String get processSettingsModeExpert;

  /// No description provided for @processSettingsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search settings'**
  String get processSettingsSearchHint;

  /// No description provided for @processSettingsNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No settings match this search.'**
  String get processSettingsNoMatches;

  /// No description provided for @processSettingsRevert.
  ///
  /// In en, this message translates to:
  /// **'Reset to the preset\'s value'**
  String get processSettingsRevert;

  /// No description provided for @processSettingsRevertAll.
  ///
  /// In en, this message translates to:
  /// **'Reset {count}'**
  String processSettingsRevertAll(int count);

  /// No description provided for @processSettingsOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'The slicer accepts {range}'**
  String processSettingsOutOfRange(String range);

  /// No description provided for @processSettingsDisabledHint.
  ///
  /// In en, this message translates to:
  /// **'The slicer ignores this with your current settings.'**
  String get processSettingsDisabledHint;

  /// No description provided for @processSettingsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This server cannot report process settings for the selected preset.'**
  String get processSettingsUnavailable;

  /// No description provided for @processSettingsDefaultsOutdatedSidecar.
  ///
  /// In en, this message translates to:
  /// **'Showing slicer defaults: your slicer sidecar is older than this feature and cannot report a preset\'s values. Update the sidecar image to see them. Anything you do not change still uses the preset.'**
  String get processSettingsDefaultsOutdatedSidecar;

  /// No description provided for @processSettingsDefaultsNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Showing slicer defaults: no slicer sidecar is configured, so a preset\'s values cannot be read. Anything you do not change still uses the preset.'**
  String get processSettingsDefaultsNotConfigured;

  /// No description provided for @processSettingsDefaultsSidecarUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Showing slicer defaults: the slicer sidecar did not answer, so a preset\'s values cannot be read. Anything you do not change still uses the preset.'**
  String get processSettingsDefaultsSidecarUnavailable;

  /// No description provided for @processSettingsDefaultsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Showing slicer defaults: the selected preset\'s own values could not be read. Anything you do not change still uses the preset.'**
  String get processSettingsDefaultsUnavailable;

  /// No description provided for @processSettingsFilamentDefault.
  ///
  /// In en, this message translates to:
  /// **'Default (the region\'s own filament)'**
  String get processSettingsFilamentDefault;

  /// No description provided for @processSettingsFilamentSlot.
  ///
  /// In en, this message translates to:
  /// **'{slot}: {name}'**
  String processSettingsFilamentSlot(String slot, String name);

  /// No description provided for @processSettingsFilamentSlotMissing.
  ///
  /// In en, this message translates to:
  /// **'Slot {slot} — this file has no such slot'**
  String processSettingsFilamentSlotMissing(String slot);

  /// No description provided for @sliceSelect.
  ///
  /// In en, this message translates to:
  /// **'Tap to select'**
  String get sliceSelect;

  /// No description provided for @sliceStart.
  ///
  /// In en, this message translates to:
  /// **'Slice'**
  String get sliceStart;

  /// No description provided for @sliceShowAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get sliceShowAll;

  /// No description provided for @sliceSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search presets'**
  String get sliceSearchHint;

  /// Slice form switch: narrow the printer profiles to the models online now (web: slice.filters.onlyConnectedModels)
  ///
  /// In en, this message translates to:
  /// **'Only printers that are online'**
  String get sliceOnlyOnline;

  /// Line under the online-printers switch
  ///
  /// In en, this message translates to:
  /// **'Printer profiles for the models online right now, at every nozzle size.'**
  String get sliceOnlyOnlineHint;

  /// Slice form switch: narrow the filament profiles to the spools loaded in online printers
  ///
  /// In en, this message translates to:
  /// **'Only spools that are loaded'**
  String get sliceOnlyLoaded;

  /// Line under the loaded-spools switch
  ///
  /// In en, this message translates to:
  /// **'Filament profiles of the spools in the online printers of the selected model. A profile you pick yourself stays.'**
  String get sliceOnlyLoadedHint;

  /// Note when a filter is on but no printer is online, so it has no effect
  ///
  /// In en, this message translates to:
  /// **'No printer is online, so every profile is shown.'**
  String get sliceNoneOnline;

  /// Note when the loaded-spools filter is on but no loaded spool maps to a profile
  ///
  /// In en, this message translates to:
  /// **'No loaded spool has a profile for this printer, so every filament profile is shown.'**
  String get sliceNoneLoaded;

  /// Loaded-spools sheet when no printer of the selected model is online
  ///
  /// In en, this message translates to:
  /// **'No printer of this model is online.'**
  String get sliceLoadedNoneOfModel;

  /// Printer in the loaded-spools sheet with no AMS and no external spool
  ///
  /// In en, this message translates to:
  /// **'No AMS and no external spool.'**
  String get sliceLoadedNothing;

  /// Slot holding a spool the printer cannot identify
  ///
  /// In en, this message translates to:
  /// **'Unidentified spool'**
  String get sliceSpoolUnidentified;

  /// Empty slot in the loaded-spools sheet
  ///
  /// In en, this message translates to:
  /// **'Empty'**
  String get sliceSpoolEmpty;

  /// Slice form switch and submit label: slice every plate of a multi-plate 3MF into one output (web: slice.allPlatesToggle)
  ///
  /// In en, this message translates to:
  /// **'Slice all {count} plates'**
  String sliceAllPlates(int count);

  /// Line under the slice-all-plates switch
  ///
  /// In en, this message translates to:
  /// **'Every plate into one file. The filaments cover every slot of the project.'**
  String get sliceAllPlatesHint;

  /// Filament sheet tab: the spools loaded in online printers
  ///
  /// In en, this message translates to:
  /// **'Spools'**
  String get sliceTabSpools;

  /// Filament sheet tab: the profile catalogue
  ///
  /// In en, this message translates to:
  /// **'Profiles'**
  String get sliceTabProfiles;

  /// Under the filament sheet's title: the material the plate's slot asks for
  ///
  /// In en, this message translates to:
  /// **'The plate needs: {material}'**
  String sliceNeedsMaterial(String material);

  /// Filter row label in the filament sheet: printer model
  ///
  /// In en, this message translates to:
  /// **'Printer'**
  String get sliceFilterPrinter;

  /// Filter row label in the filament sheet: material
  ///
  /// In en, this message translates to:
  /// **'Material'**
  String get sliceFilterMaterial;

  /// Filter row label in the filament sheet: brand
  ///
  /// In en, this message translates to:
  /// **'Brand'**
  String get sliceFilterBrand;

  /// Count under the filament filters: profiles shown out of those listed
  ///
  /// In en, this message translates to:
  /// **'{shown} of {total, plural, =1{1 profile} other{{total} profiles}}'**
  String sliceProfilesShown(int shown, int total);

  /// Label before the slots that cannot be picked (empty, unidentified, no profile)
  ///
  /// In en, this message translates to:
  /// **'Unavailable:'**
  String get sliceSpoolsUnavailable;

  /// Line under a filament row filled from a loaded spool; source is printer and slot
  ///
  /// In en, this message translates to:
  /// **'From a spool · {source}'**
  String sliceSpoolFrom(String source);

  /// In a compact unavailable-slot chip: the spool has no profile for this printer
  ///
  /// In en, this message translates to:
  /// **'no profile'**
  String get sliceSpoolNoProfileShort;

  /// No description provided for @sliceOwnedEmpty.
  ///
  /// In en, this message translates to:
  /// **'No matching presets for your printer and filaments. Turn on \"All\" to browse the full catalog.'**
  String get sliceOwnedEmpty;

  /// No description provided for @sliceNoPresets.
  ///
  /// In en, this message translates to:
  /// **'No presets available'**
  String get sliceNoPresets;

  /// No description provided for @sliceInProgress.
  ///
  /// In en, this message translates to:
  /// **'Slicing…'**
  String get sliceInProgress;

  /// No description provided for @sliceDone.
  ///
  /// In en, this message translates to:
  /// **'Slice complete'**
  String get sliceDone;

  /// No description provided for @sliceFailed.
  ///
  /// In en, this message translates to:
  /// **'Slice failed'**
  String get sliceFailed;

  /// No description provided for @sliceExternalFallback.
  ///
  /// In en, this message translates to:
  /// **'Saved in the server\'s library — the file\'s own folder could not take it.'**
  String get sliceExternalFallback;

  /// No description provided for @sliceExternalReadonly.
  ///
  /// In en, this message translates to:
  /// **'That folder is set to read-only.'**
  String get sliceExternalReadonly;

  /// No description provided for @sliceExternalNoPath.
  ///
  /// In en, this message translates to:
  /// **'That folder has no path configured.'**
  String get sliceExternalNoPath;

  /// No description provided for @sliceExternalUnreachable.
  ///
  /// In en, this message translates to:
  /// **'That folder\'s path is not reachable right now.'**
  String get sliceExternalUnreachable;

  /// No description provided for @sliceExternalNotWritable.
  ///
  /// In en, this message translates to:
  /// **'The server cannot write to that folder.'**
  String get sliceExternalNotWritable;

  /// No description provided for @sliceExternalInvalidName.
  ///
  /// In en, this message translates to:
  /// **'That folder would not take the file\'s name.'**
  String get sliceExternalInvalidName;

  /// No description provided for @sliceClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get sliceClose;

  /// No description provided for @sliceResultTime.
  ///
  /// In en, this message translates to:
  /// **'Estimated time: {time}'**
  String sliceResultTime(String time);

  /// No description provided for @sliceRefusedStep.
  ///
  /// In en, this message translates to:
  /// **'STEP files cannot be sliced. Export the model as an STL or a 3MF from your CAD first.'**
  String get sliceRefusedStep;

  /// No description provided for @sliceRefusedFormat.
  ///
  /// In en, this message translates to:
  /// **'The source has to be an STL or a 3MF.'**
  String get sliceRefusedFormat;

  /// No description provided for @sliceRefusedNoSource.
  ///
  /// In en, this message translates to:
  /// **'This archive kept only the G-code it printed, not the model — there is nothing to slice again.'**
  String get sliceRefusedNoSource;

  /// No description provided for @sliceResultFilament.
  ///
  /// In en, this message translates to:
  /// **'Filament: {grams} g'**
  String sliceResultFilament(String grams);

  /// No description provided for @sliceTierLocal.
  ///
  /// In en, this message translates to:
  /// **'Local preset'**
  String get sliceTierLocal;

  /// No description provided for @sliceTierCloud.
  ///
  /// In en, this message translates to:
  /// **'Bambu Cloud'**
  String get sliceTierCloud;

  /// No description provided for @sliceTierOrcaCloud.
  ///
  /// In en, this message translates to:
  /// **'Orca Cloud'**
  String get sliceTierOrcaCloud;

  /// No description provided for @sliceTierStandard.
  ///
  /// In en, this message translates to:
  /// **'Built-in'**
  String get sliceTierStandard;

  /// No description provided for @pipelineSection.
  ///
  /// In en, this message translates to:
  /// **'Pipeline'**
  String get pipelineSection;

  /// No description provided for @pipelineApply.
  ///
  /// In en, this message translates to:
  /// **'Apply pipeline…'**
  String get pipelineApply;

  /// No description provided for @pipelineApplyEmpty.
  ///
  /// In en, this message translates to:
  /// **'No saved pipelines'**
  String get pipelineApplyEmpty;

  /// No description provided for @pipelineApplied.
  ///
  /// In en, this message translates to:
  /// **'Applied \"{name}\"'**
  String pipelineApplied(String name);

  /// No description provided for @pipelineSaveAs.
  ///
  /// In en, this message translates to:
  /// **'Save as pipeline'**
  String get pipelineSaveAs;

  /// No description provided for @pipelineNameHint.
  ///
  /// In en, this message translates to:
  /// **'Pipeline name'**
  String get pipelineNameHint;

  /// No description provided for @pipelineSaveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get pipelineSaveConfirm;

  /// No description provided for @pipelineSaved.
  ///
  /// In en, this message translates to:
  /// **'Pipeline saved'**
  String get pipelineSaved;

  /// No description provided for @pipelineSaveHint.
  ///
  /// In en, this message translates to:
  /// **'The printer, process, filaments and plate above, under a name you can reapply to the next file.'**
  String get pipelineSaveHint;

  /// No description provided for @pipelinesMenu.
  ///
  /// In en, this message translates to:
  /// **'Pipelines'**
  String get pipelinesMenu;

  /// No description provided for @pipelinesTitle.
  ///
  /// In en, this message translates to:
  /// **'Pipelines'**
  String get pipelinesTitle;

  /// No description provided for @pipelinesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No pipelines yet'**
  String get pipelinesEmpty;

  /// No description provided for @pipelinesEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Save one from the slice form — printer, process, filaments and plate as a bundle you can reapply in one tap.'**
  String get pipelinesEmptyHint;

  /// No description provided for @pipelineFilamentsCount.
  ///
  /// In en, this message translates to:
  /// **'Filaments ({count})'**
  String pipelineFilamentsCount(int count);

  /// No description provided for @pipelineHistory.
  ///
  /// In en, this message translates to:
  /// **'Run history'**
  String get pipelineHistory;

  /// No description provided for @pipelineCardActions.
  ///
  /// In en, this message translates to:
  /// **'Pipeline actions'**
  String get pipelineCardActions;

  /// No description provided for @pipelineSlotNumbered.
  ///
  /// In en, this message translates to:
  /// **'Filament {n}'**
  String pipelineSlotNumbered(int n);

  /// No description provided for @pipelineBed.
  ///
  /// In en, this message translates to:
  /// **'Plate'**
  String get pipelineBed;

  /// No description provided for @pipelinePresetGone.
  ///
  /// In en, this message translates to:
  /// **'No longer in the catalog'**
  String get pipelinePresetGone;

  /// No description provided for @pipelineNeedsTarget.
  ///
  /// In en, this message translates to:
  /// **'Set a target before running this pipeline.'**
  String get pipelineNeedsTarget;

  /// No description provided for @pipelineNoTargetChip.
  ///
  /// In en, this message translates to:
  /// **'No target'**
  String get pipelineNoTargetChip;

  /// No description provided for @pipelineEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit pipeline'**
  String get pipelineEditTitle;

  /// No description provided for @pipelineDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get pipelineDescriptionHint;

  /// No description provided for @pipelineTargetType.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get pipelineTargetType;

  /// No description provided for @pipelineTargetSpecific.
  ///
  /// In en, this message translates to:
  /// **'One printer'**
  String get pipelineTargetSpecific;

  /// No description provided for @pipelineTargetClass.
  ///
  /// In en, this message translates to:
  /// **'Printer model'**
  String get pipelineTargetClass;

  /// No description provided for @pipelineTargetPickPrinter.
  ///
  /// In en, this message translates to:
  /// **'Pick a printer'**
  String get pipelineTargetPickPrinter;

  /// No description provided for @pipelineTargetPickClass.
  ///
  /// In en, this message translates to:
  /// **'Pick a model'**
  String get pipelineTargetPickClass;

  /// No description provided for @pipelineTargetNone.
  ///
  /// In en, this message translates to:
  /// **'— no target —'**
  String get pipelineTargetNone;

  /// No description provided for @pipelineTargetPrinterGone.
  ///
  /// In en, this message translates to:
  /// **'Printer #{id} (gone)'**
  String pipelineTargetPrinterGone(int id);

  /// No description provided for @pipelineFanout.
  ///
  /// In en, this message translates to:
  /// **'Spreading the copies'**
  String get pipelineFanout;

  /// No description provided for @pipelineFanoutMaxParallel.
  ///
  /// In en, this message translates to:
  /// **'Max parallel — across any idle matching printer'**
  String get pipelineFanoutMaxParallel;

  /// No description provided for @pipelineFanoutRoundRobin.
  ///
  /// In en, this message translates to:
  /// **'Round robin — cycle through eligible printers'**
  String get pipelineFanoutRoundRobin;

  /// No description provided for @pipelineFanoutFillOneFirst.
  ///
  /// In en, this message translates to:
  /// **'Fill one first — every copy on one printer'**
  String get pipelineFanoutFillOneFirst;

  /// No description provided for @pipelineDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete pipeline'**
  String get pipelineDelete;

  /// No description provided for @pipelineDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"? Runs already made keep their name.'**
  String pipelineDeleteConfirm(String name);

  /// No description provided for @pipelineDeleted.
  ///
  /// In en, this message translates to:
  /// **'Pipeline deleted'**
  String get pipelineDeleted;

  /// No description provided for @pipelineRun.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get pipelineRun;

  /// No description provided for @pipelineRunCopies.
  ///
  /// In en, this message translates to:
  /// **'Copies'**
  String get pipelineRunCopies;

  /// No description provided for @pipelineRunStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get pipelineRunStart;

  /// No description provided for @pipelineRunStarted.
  ///
  /// In en, this message translates to:
  /// **'Run started'**
  String get pipelineRunStarted;

  /// No description provided for @pipelineRunAnyway.
  ///
  /// In en, this message translates to:
  /// **'Run anyway'**
  String get pipelineRunAnyway;

  /// No description provided for @pipelineRunMaxCopies.
  ///
  /// In en, this message translates to:
  /// **'This server allows {max} at most.'**
  String pipelineRunMaxCopies(int max);

  /// No description provided for @pipelineEligibilityOk.
  ///
  /// In en, this message translates to:
  /// **'Ready to run.'**
  String get pipelineEligibilityOk;

  /// No description provided for @pipelineEligibilityClassCount.
  ///
  /// In en, this message translates to:
  /// **'{ok} of {total} printers ready'**
  String pipelineEligibilityClassCount(int ok, int total);

  /// No description provided for @pipelineEligibilityBlocked.
  ///
  /// In en, this message translates to:
  /// **'Nothing can take this run right now.'**
  String get pipelineEligibilityBlocked;

  /// No description provided for @pipelineEligibilityAdvisory.
  ///
  /// In en, this message translates to:
  /// **'Worth a look before you start.'**
  String get pipelineEligibilityAdvisory;

  /// No description provided for @pipelineIssuePrinterNotSet.
  ///
  /// In en, this message translates to:
  /// **'This pipeline has no target printer.'**
  String get pipelineIssuePrinterNotSet;

  /// No description provided for @pipelineIssuePrinterNotFound.
  ///
  /// In en, this message translates to:
  /// **'The target printer no longer exists.'**
  String get pipelineIssuePrinterNotFound;

  /// No description provided for @pipelineIssuePrinterDisabled.
  ///
  /// In en, this message translates to:
  /// **'The target printer is switched off in bambuddy.'**
  String get pipelineIssuePrinterDisabled;

  /// No description provided for @pipelineIssuePrinterOffline.
  ///
  /// In en, this message translates to:
  /// **'The target printer is offline.'**
  String get pipelineIssuePrinterOffline;

  /// No description provided for @pipelineIssueFilamentType.
  ///
  /// In en, this message translates to:
  /// **'Wrong filament type loaded.'**
  String get pipelineIssueFilamentType;

  /// No description provided for @pipelineIssueFilamentColor.
  ///
  /// In en, this message translates to:
  /// **'The loaded filament is a different colour.'**
  String get pipelineIssueFilamentColor;

  /// No description provided for @pipelineIssueAmsSlotMissing.
  ///
  /// In en, this message translates to:
  /// **'The AMS has fewer slots than this pipeline needs.'**
  String get pipelineIssueAmsSlotMissing;

  /// No description provided for @pipelineIssueFilamentUnverified.
  ///
  /// In en, this message translates to:
  /// **'This filament preset cannot be checked from here — worth confirming yourself.'**
  String get pipelineIssueFilamentUnverified;

  /// No description provided for @pipelineIssueNoClassMatches.
  ///
  /// In en, this message translates to:
  /// **'No printer of this model is installed.'**
  String get pipelineIssueNoClassMatches;

  /// No description provided for @pipelineIssueClassNotSet.
  ///
  /// In en, this message translates to:
  /// **'This pipeline has no printer model set.'**
  String get pipelineIssueClassNotSet;

  /// No description provided for @pipelineIssueSlot.
  ///
  /// In en, this message translates to:
  /// **'Slot {n}'**
  String pipelineIssueSlot(int n);

  /// No description provided for @pipelineIssueWantedGot.
  ///
  /// In en, this message translates to:
  /// **'wanted {expected}, loaded {actual}'**
  String pipelineIssueWantedGot(String expected, String actual);

  /// No description provided for @pipelineIssueWanted.
  ///
  /// In en, this message translates to:
  /// **'wanted {expected}'**
  String pipelineIssueWanted(String expected);

  /// No description provided for @pipelineRunsTitle.
  ///
  /// In en, this message translates to:
  /// **'Pipeline runs'**
  String get pipelineRunsTitle;

  /// No description provided for @pipelineRunsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No runs yet'**
  String get pipelineRunsEmpty;

  /// No description provided for @pipelineRunsNoneMatch.
  ///
  /// In en, this message translates to:
  /// **'No run matches these filters'**
  String get pipelineRunsNoneMatch;

  /// No description provided for @pipelineRunsFilter.
  ///
  /// In en, this message translates to:
  /// **'Filter runs'**
  String get pipelineRunsFilter;

  /// No description provided for @copiesLess.
  ///
  /// In en, this message translates to:
  /// **'One fewer copy'**
  String get copiesLess;

  /// No description provided for @copiesMore.
  ///
  /// In en, this message translates to:
  /// **'One more copy'**
  String get copiesMore;

  /// No description provided for @pipelineEligible.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get pipelineEligible;

  /// No description provided for @pipelineIneligible.
  ///
  /// In en, this message translates to:
  /// **'Not ready'**
  String get pipelineIneligible;

  /// No description provided for @pipelineRunsFilterActive.
  ///
  /// In en, this message translates to:
  /// **'Filter runs ({count} active)'**
  String pipelineRunsFilterActive(int count);

  /// No description provided for @pipelineRunsFilterAny.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get pipelineRunsFilterAny;

  /// No description provided for @pipelineRunsFilterStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get pipelineRunsFilterStatus;

  /// No description provided for @pipelineRunsFilterStatusHint.
  ///
  /// In en, this message translates to:
  /// **'Matches the last status written down, so a run can still answer to the step before the one it is on.'**
  String get pipelineRunsFilterStatusHint;

  /// No description provided for @pipelineRunsFilterTarget.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get pipelineRunsFilterTarget;

  /// No description provided for @pipelineRunsFilterTargetHint.
  ///
  /// In en, this message translates to:
  /// **'Where the pipeline points now — re-targeting one moves its whole history.'**
  String get pipelineRunsFilterTargetHint;

  /// No description provided for @pipelineRunsFilterPipelineHint.
  ///
  /// In en, this message translates to:
  /// **'Runs of a deleted pipeline cannot be filtered to.'**
  String get pipelineRunsFilterPipelineHint;

  /// No description provided for @pipelineRunsFilterClear.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get pipelineRunsFilterClear;

  /// No description provided for @pipelineRunsLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get pipelineRunsLoadMore;

  /// No description provided for @pipelineRunsShowingAll.
  ///
  /// In en, this message translates to:
  /// **'All {count} shown'**
  String pipelineRunsShowingAll(int count);

  /// No description provided for @pipelineRunsDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get pipelineRunsDone;

  /// No description provided for @pipelineRunsClear.
  ///
  /// In en, this message translates to:
  /// **'Clear finished'**
  String get pipelineRunsClear;

  /// No description provided for @pipelineRunsCleared.
  ///
  /// In en, this message translates to:
  /// **'{count} removed'**
  String pipelineRunsCleared(int count);

  /// No description provided for @pipelineRunsClearConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove every finished run from this list?'**
  String get pipelineRunsClearConfirm;

  /// No description provided for @pipelineRunCopiesProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} copies'**
  String pipelineRunCopiesProgress(int done, int total);

  /// No description provided for @pipelineRunCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel run'**
  String get pipelineRunCancel;

  /// No description provided for @pipelineRunCancelConfirm.
  ///
  /// In en, this message translates to:
  /// **'Cancel this run? Copies not yet sent are dropped; anything already printing has to be stopped on the printer itself.'**
  String get pipelineRunCancelConfirm;

  /// No description provided for @pipelineRunCancelled.
  ///
  /// In en, this message translates to:
  /// **'Run cancelled'**
  String get pipelineRunCancelled;

  /// No description provided for @pipelineRunRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry failed'**
  String get pipelineRunRetry;

  /// No description provided for @pipelineRunRetryStarted.
  ///
  /// In en, this message translates to:
  /// **'Retrying {count} copies'**
  String pipelineRunRetryStarted(int count);

  /// No description provided for @pipelineRunOverridden.
  ///
  /// In en, this message translates to:
  /// **'Started past a failed check'**
  String get pipelineRunOverridden;

  /// No description provided for @pipelineRunDeletedPipeline.
  ///
  /// In en, this message translates to:
  /// **'Deleted pipeline'**
  String get pipelineRunDeletedPipeline;

  /// No description provided for @pipelineRunSource.
  ///
  /// In en, this message translates to:
  /// **'From {name}'**
  String pipelineRunSource(String name);

  /// No description provided for @pipelineRunRetryOf.
  ///
  /// In en, this message translates to:
  /// **'Retry of run #{id}'**
  String pipelineRunRetryOf(int id);

  /// No description provided for @pipelineRunOnPrinter.
  ///
  /// In en, this message translates to:
  /// **'On {printer}'**
  String pipelineRunOnPrinter(String printer);

  /// No description provided for @pipelineRunOnClass.
  ///
  /// In en, this message translates to:
  /// **'On any {model}'**
  String pipelineRunOnClass(String model);

  /// No description provided for @pipelineStatusQueued.
  ///
  /// In en, this message translates to:
  /// **'Queued'**
  String get pipelineStatusQueued;

  /// No description provided for @pipelineStatusSlicing.
  ///
  /// In en, this message translates to:
  /// **'Slicing'**
  String get pipelineStatusSlicing;

  /// No description provided for @pipelineStatusDispatching.
  ///
  /// In en, this message translates to:
  /// **'Dispatching'**
  String get pipelineStatusDispatching;

  /// No description provided for @pipelineStatusInProgress.
  ///
  /// In en, this message translates to:
  /// **'Printing'**
  String get pipelineStatusInProgress;

  /// No description provided for @pipelineStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get pipelineStatusCompleted;

  /// No description provided for @pipelineStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get pipelineStatusFailed;

  /// No description provided for @pipelineStatusPartial.
  ///
  /// In en, this message translates to:
  /// **'Partly failed'**
  String get pipelineStatusPartial;

  /// No description provided for @pipelineStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get pipelineStatusCancelled;

  /// No description provided for @pipelineStatusUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get pipelineStatusUnknown;

  /// No description provided for @pipelineJobCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy {n}'**
  String pipelineJobCopy(int n);

  /// No description provided for @pipelineJobPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get pipelineJobPending;

  /// No description provided for @pipelineJobAwaitingPrinter.
  ///
  /// In en, this message translates to:
  /// **'Waiting for a printer'**
  String get pipelineJobAwaitingPrinter;

  /// No description provided for @pipelineJobQueued.
  ///
  /// In en, this message translates to:
  /// **'Queued'**
  String get pipelineJobQueued;

  /// No description provided for @pipelineJobPrinting.
  ///
  /// In en, this message translates to:
  /// **'Printing'**
  String get pipelineJobPrinting;

  /// No description provided for @pipelineJobCompleted.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get pipelineJobCompleted;

  /// No description provided for @pipelineJobFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get pipelineJobFailed;

  /// No description provided for @pipelineJobCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get pipelineJobCancelled;

  /// No description provided for @pipelineJobUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get pipelineJobUnknown;

  /// No description provided for @queueFilamentMapping.
  ///
  /// In en, this message translates to:
  /// **'Filament mapping'**
  String get queueFilamentMapping;

  /// No description provided for @mappingNoSlots.
  ///
  /// In en, this message translates to:
  /// **'No filament information for this file.'**
  String get mappingNoSlots;

  /// No description provided for @mappingNoAms.
  ///
  /// In en, this message translates to:
  /// **'No AMS filaments loaded on {printer}.'**
  String mappingNoAms(String printer);

  /// No description provided for @mappingPickTray.
  ///
  /// In en, this message translates to:
  /// **'Select AMS slot'**
  String get mappingPickTray;

  /// No description provided for @mappingExternalSpool.
  ///
  /// In en, this message translates to:
  /// **'External spool'**
  String get mappingExternalSpool;

  /// No description provided for @mappingSaved.
  ///
  /// In en, this message translates to:
  /// **'Filament mapping saved'**
  String get mappingSaved;

  /// Filament mapping sheet header: every filament has a slot of its type and color.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get mappingStatusReady;

  /// Filament mapping sheet header: a filament got a slot of its type but another color.
  ///
  /// In en, this message translates to:
  /// **'Color mismatch'**
  String get mappingStatusColorMismatch;

  /// Filament mapping sheet header: a filament found no slot of its type.
  ///
  /// In en, this message translates to:
  /// **'Type not found'**
  String get mappingStatusTypeNotFound;

  /// Hint under the filament mapping sheet title.
  ///
  /// In en, this message translates to:
  /// **'Tap a filament to change its slot'**
  String get mappingTapToChange;

  /// Slot picker: the slot holds exactly the color the file asks for.
  ///
  /// In en, this message translates to:
  /// **'Exact color match'**
  String get mappingExactColor;

  /// Filament row warning. {required} and {loaded} are color names.
  ///
  /// In en, this message translates to:
  /// **'Same type, different color: needs {required}, slot has {loaded}'**
  String mappingSameTypeOtherColor(String required, String loaded);

  /// Filament row warning: no loaded slot holds this filament type.
  ///
  /// In en, this message translates to:
  /// **'Filament type not loaded'**
  String get mappingTypeNotLoaded;

  /// Filament row: the user chose this slot rather than the automatic match. Agrees with "slot".
  ///
  /// In en, this message translates to:
  /// **'Picked by hand'**
  String get mappingManual;

  /// Long-press hint on a filament color swatch. {name} is the filament, {color} its color name.
  ///
  /// In en, this message translates to:
  /// **'Required: {name}, {color}'**
  String mappingRequired(String name, String color);

  /// Filament mapping toggle: take every slot from the mapping the slicer sent with this archived print.
  ///
  /// In en, this message translates to:
  /// **'Slicer mapping'**
  String get mappingUseSlicer;

  /// Long-press hint on the slicer mapping toggle.
  ///
  /// In en, this message translates to:
  /// **'Pick every slot from the AMS mapping the slicer saved with this print, instead of matching by type and color.'**
  String get mappingUseSlicerHint;

  /// Filament mapping button: ask the printer to report its AMS again.
  ///
  /// In en, this message translates to:
  /// **'Re-read'**
  String get mappingReRead;

  /// Filament mapping warning on a printer with a Filament Track Switch. {inlet} is the inlet letter, A or B.
  ///
  /// In en, this message translates to:
  /// **'All filaments for this print are on Filament Track Switch IN-{inlet}. Switching between filaments on the same inlet is slower — move one to an AMS on the other inlet to speed it up.'**
  String mappingFtsSameInlet(String inlet);

  /// Title of the sheet that picks which nozzle-rack position (H2C tool changer) prints one filament.
  ///
  /// In en, this message translates to:
  /// **'Rack position'**
  String get mappingRackPosition;

  /// Tooltip on the rack-position picker in a filament mapping row, and the explanation at the top of its sheet.
  ///
  /// In en, this message translates to:
  /// **'Which nozzle on the rack prints this filament. Positions are numbered as on the printer.'**
  String get mappingRackPositionHint;

  /// Top of the rack-position sheet. {nozzle} is a nozzle like "0.4 High flow".
  ///
  /// In en, this message translates to:
  /// **'This filament needs a {nozzle} nozzle.'**
  String mappingRackNeeds(String nozzle);

  /// Why a rack position cannot be picked: no nozzle is docked there.
  ///
  /// In en, this message translates to:
  /// **'This rack position is empty'**
  String get mappingRackEmptyPosition;

  /// Why a rack position cannot be picked. {has} and {needs} are nozzles like "0.2 Standard" and "0.4 High flow".
  ///
  /// In en, this message translates to:
  /// **'Holds a {has} nozzle; this filament needs {needs}'**
  String mappingRackWrongNozzle(String has, String needs);

  /// Short name of a nozzle-rack position as the printer numbers it, 1–6 (R1…R6).
  ///
  /// In en, this message translates to:
  /// **'R{position}'**
  String mappingRackSlot(int position);

  /// Color name for a hex the color catalog does not know, by hue family.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get colorFamilyRed;

  /// Color name for a hex the color catalog does not know, by hue family.
  ///
  /// In en, this message translates to:
  /// **'Orange'**
  String get colorFamilyOrange;

  /// Color name for a hex the color catalog does not know, by hue family.
  ///
  /// In en, this message translates to:
  /// **'Yellow'**
  String get colorFamilyYellow;

  /// Color name for a hex the color catalog does not know, by hue family.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get colorFamilyGreen;

  /// Color name for a hex the color catalog does not know, by hue family.
  ///
  /// In en, this message translates to:
  /// **'Cyan'**
  String get colorFamilyCyan;

  /// Color name for a hex the color catalog does not know, by hue family.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get colorFamilyBlue;

  /// Color name for a hex the color catalog does not know, by hue family.
  ///
  /// In en, this message translates to:
  /// **'Purple'**
  String get colorFamilyPurple;

  /// Color name for a hex the color catalog does not know, by hue family.
  ///
  /// In en, this message translates to:
  /// **'Pink'**
  String get colorFamilyPink;

  /// Color name for a hex the color catalog does not know, by hue family.
  ///
  /// In en, this message translates to:
  /// **'Brown'**
  String get colorFamilyBrown;

  /// Color name for a hex the color catalog does not know, by hue family.
  ///
  /// In en, this message translates to:
  /// **'White'**
  String get colorFamilyWhite;

  /// Color name for a hex the color catalog does not know, by hue family.
  ///
  /// In en, this message translates to:
  /// **'Light gray'**
  String get colorFamilyLightGray;

  /// Color name for a hex the color catalog does not know, by hue family.
  ///
  /// In en, this message translates to:
  /// **'Gray'**
  String get colorFamilyGray;

  /// Color name for a hex the color catalog does not know, by hue family.
  ///
  /// In en, this message translates to:
  /// **'Dark gray'**
  String get colorFamilyDarkGray;

  /// Color name for a hex the color catalog does not know, by hue family.
  ///
  /// In en, this message translates to:
  /// **'Black'**
  String get colorFamilyBlack;

  /// Color name for a hex the color catalog does not know, by hue family.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get colorFamilyClear;

  /// Color name for a hex the color catalog does not know, by hue family.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get colorFamilyUnknown;

  /// No description provided for @plateClearTitle.
  ///
  /// In en, this message translates to:
  /// **'Is the plate clear?'**
  String get plateClearTitle;

  /// No description provided for @plateClearBody.
  ///
  /// In en, this message translates to:
  /// **'Make sure the build plate is empty before starting this print.'**
  String get plateClearBody;

  /// No description provided for @plateClearConfirm.
  ///
  /// In en, this message translates to:
  /// **'Plate is clear'**
  String get plateClearConfirm;

  /// Tooltip of the checkmark button in the printer card's plate-clear banner — not a visible label, so it may be a full sentence. The watch says the same thing in wearClearPlate and has to be shorter; do not align the two.
  ///
  /// In en, this message translates to:
  /// **'Mark plate as cleared'**
  String get plateClearAction;

  /// Sentence beside that checkmark button. It is what lets the button be an icon alone — shorten this and the banner stops saying what it is about.
  ///
  /// In en, this message translates to:
  /// **'Plate not cleared'**
  String get plateClearBadge;

  /// No description provided for @plateClearedSnack.
  ///
  /// In en, this message translates to:
  /// **'Plate marked as cleared'**
  String get plateClearedSnack;

  /// No description provided for @plateClearNeedsOnline.
  ///
  /// In en, this message translates to:
  /// **'This server releases the plate only while the printer is connected. Update the server to do it on a printer that is switched off.'**
  String get plateClearNeedsOnline;

  /// No description provided for @pfmTitle.
  ///
  /// In en, this message translates to:
  /// **'File Manager'**
  String get pfmTitle;

  /// No description provided for @pfmTooltip.
  ///
  /// In en, this message translates to:
  /// **'Files on printer'**
  String get pfmTooltip;

  /// No description provided for @pfmStorageUsed.
  ///
  /// In en, this message translates to:
  /// **'Used: {size}'**
  String pfmStorageUsed(String size);

  /// No description provided for @pfmTabRoot.
  ///
  /// In en, this message translates to:
  /// **'Root'**
  String get pfmTabRoot;

  /// No description provided for @pfmTabCache.
  ///
  /// In en, this message translates to:
  /// **'Cache'**
  String get pfmTabCache;

  /// No description provided for @pfmTabModels.
  ///
  /// In en, this message translates to:
  /// **'Models'**
  String get pfmTabModels;

  /// No description provided for @pfmTabTimelapse.
  ///
  /// In en, this message translates to:
  /// **'Timelapse'**
  String get pfmTabTimelapse;

  /// No description provided for @pfmSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Filter files…'**
  String get pfmSearchHint;

  /// No description provided for @pfmSortTooltip.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get pfmSortTooltip;

  /// No description provided for @pfmRefreshTooltip.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get pfmRefreshTooltip;

  /// No description provided for @pfmSortNameAsc.
  ///
  /// In en, this message translates to:
  /// **'Name (A–Z)'**
  String get pfmSortNameAsc;

  /// No description provided for @pfmSortNameDesc.
  ///
  /// In en, this message translates to:
  /// **'Name (Z–A)'**
  String get pfmSortNameDesc;

  /// No description provided for @pfmSortSizeLargest.
  ///
  /// In en, this message translates to:
  /// **'Size (largest)'**
  String get pfmSortSizeLargest;

  /// No description provided for @pfmSortSizeSmallest.
  ///
  /// In en, this message translates to:
  /// **'Size (smallest)'**
  String get pfmSortSizeSmallest;

  /// No description provided for @pfmSortDateNewest.
  ///
  /// In en, this message translates to:
  /// **'Date (newest)'**
  String get pfmSortDateNewest;

  /// No description provided for @pfmSortDateOldest.
  ///
  /// In en, this message translates to:
  /// **'Date (oldest)'**
  String get pfmSortDateOldest;

  /// Tooltip and screen-reader name for the back arrow in the printer file manager's path bar — it goes up a directory, not back through the app.
  ///
  /// In en, this message translates to:
  /// **'Up one folder'**
  String get pfmUp;

  /// No description provided for @pfmSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get pfmSelectAll;

  /// No description provided for @pfmDeselectAll.
  ///
  /// In en, this message translates to:
  /// **'Deselect all'**
  String get pfmDeselectAll;

  /// No description provided for @pfmSelected.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String pfmSelected(int count);

  /// No description provided for @pfmEmpty.
  ///
  /// In en, this message translates to:
  /// **'This folder is empty'**
  String get pfmEmpty;

  /// No description provided for @pfmNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No files match your filter'**
  String get pfmNoMatches;

  /// No description provided for @pfmPrinterUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The printer did not answer, so its files could not be listed'**
  String get pfmPrinterUnavailable;

  /// No description provided for @pfmDownloadTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The selection is too large for the server to bundle'**
  String get pfmDownloadTooLarge;

  /// No description provided for @pfmDownloadNoServerSpace.
  ///
  /// In en, this message translates to:
  /// **'The server has no room to prepare this download'**
  String get pfmDownloadNoServerSpace;

  /// No description provided for @pfmDownloadTookTooLong.
  ///
  /// In en, this message translates to:
  /// **'Preparing the download took too long and the server gave up'**
  String get pfmDownloadTookTooLong;

  /// No description provided for @pfmPreparingOnServer.
  ///
  /// In en, this message translates to:
  /// **'Preparing on the server…'**
  String get pfmPreparingOnServer;

  /// No description provided for @pfmDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading…'**
  String get pfmDownloading;

  /// No description provided for @pfmDownloadCancelled.
  ///
  /// In en, this message translates to:
  /// **'Download cancelled'**
  String get pfmDownloadCancelled;

  /// No description provided for @pfmDownloadPrepareFailed.
  ///
  /// In en, this message translates to:
  /// **'The server could not prepare this download'**
  String get pfmDownloadPrepareFailed;

  /// No description provided for @pfmDownloadPartial.
  ///
  /// In en, this message translates to:
  /// **'Left out {count, plural, one{one file} other{{count} files}} that could not be read from the printer'**
  String pfmDownloadPartial(int count);

  /// No description provided for @pfmDownloadSaved.
  ///
  /// In en, this message translates to:
  /// **'File saved'**
  String get pfmDownloadSaved;

  /// No description provided for @pfmDownloadNotSaved.
  ///
  /// In en, this message translates to:
  /// **'The file could not be saved where you chose'**
  String get pfmDownloadNotSaved;

  /// No description provided for @pfmDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get pfmDownload;

  /// No description provided for @pfmDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get pfmDelete;

  /// No description provided for @pfmDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete files?'**
  String get pfmDeleteConfirmTitle;

  /// No description provided for @pfmDeleteConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete {count} {count, plural, one{file} other{files}} from the printer? This cannot be undone.'**
  String pfmDeleteConfirmBody(int count);

  /// No description provided for @pfmDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted {count} {count, plural, one{file} other{files}}'**
  String pfmDeleted(int count);

  /// No description provided for @wearConnectionFailed.
  ///
  /// In en, this message translates to:
  /// **'Connection failed'**
  String get wearConnectionFailed;

  /// No description provided for @wearNoPrinters.
  ///
  /// In en, this message translates to:
  /// **'No printers'**
  String get wearNoPrinters;

  /// No description provided for @wearPrinterUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Printer unavailable'**
  String get wearPrinterUnavailable;

  /// Watch, under the status chip while the screen is showing the fleet cached from the last run: says why it is dimmed and why every command button is disabled. The buttons come back on the first successful poll. Short because it sits on a line of its own on a 1.4 inch face.
  ///
  /// In en, this message translates to:
  /// **'Waiting for current state'**
  String get wearWaitingForState;

  /// No description provided for @wearNoActions.
  ///
  /// In en, this message translates to:
  /// **'No actions available'**
  String get wearNoActions;

  /// Watch button, and the whole statement that the plate is waiting — the watch has no badge beside it. Worded here rather than reused from plateClearAction because that sentence wraps to a second line on a watch: every wear* label has to fit one line, which is why this family exists at all.
  ///
  /// In en, this message translates to:
  /// **'Clear plate'**
  String get wearClearPlate;

  /// Confirmation toast after that button. Short for the same reason as wearClearPlate — the phone's plateClearedSnack does not fit.
  ///
  /// In en, this message translates to:
  /// **'Plate cleared'**
  String get wearPlateCleared;

  /// No description provided for @wearPlateNeedsOnline.
  ///
  /// In en, this message translates to:
  /// **'This server needs the printer online'**
  String get wearPlateNeedsOnline;

  /// No description provided for @wearStarted.
  ///
  /// In en, this message translates to:
  /// **'Started'**
  String get wearStarted;

  /// No description provided for @wearNothingQueuedHere.
  ///
  /// In en, this message translates to:
  /// **'Nothing queued for this printer'**
  String get wearNothingQueuedHere;

  /// No description provided for @wearPhoneUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Phone unreachable'**
  String get wearPhoneUnreachable;

  /// No description provided for @wearPhoneNoResponse.
  ///
  /// In en, this message translates to:
  /// **'Phone did not respond'**
  String get wearPhoneNoResponse;

  /// No description provided for @wearConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get wearConfirm;

  /// No description provided for @wearAuthKey.
  ///
  /// In en, this message translates to:
  /// **'Key'**
  String get wearAuthKey;

  /// No description provided for @wearAuthLogin.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get wearAuthLogin;

  /// No description provided for @wearSetupPhoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up from your phone'**
  String get wearSetupPhoneTitle;

  /// No description provided for @wearSetupPhoneBody.
  ///
  /// In en, this message translates to:
  /// **'Open Bambuddy on your paired phone — the watch takes the server and sign-in from it.'**
  String get wearSetupPhoneBody;

  /// No description provided for @wearSetupPhoneCheck.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get wearSetupPhoneCheck;

  /// No description provided for @wearSetupPhoneEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing from the phone yet.'**
  String get wearSetupPhoneEmpty;

  /// Watch setup: shown when the paired phone has no Bambuddy app, above the install button.
  ///
  /// In en, this message translates to:
  /// **'Not on your phone yet?'**
  String get wearPhoneAppMissing;

  /// Watch setup: opens the Play Store listing on the paired phone.
  ///
  /// In en, this message translates to:
  /// **'Install on phone'**
  String get wearPhoneAppInstall;

  /// Watch toast after the Play Store opened on the phone.
  ///
  /// In en, this message translates to:
  /// **'Continue on your phone'**
  String get wearPhoneAppOpened;

  /// Watch toast when the Play Store could not be opened on the phone.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach the phone.'**
  String get wearPhoneAppOpenFailed;

  /// Watch setup: one tap into demo mode, no typing. Short by necessity — the phone's 'Try the demo' does not fit a line on a watch.
  ///
  /// In en, this message translates to:
  /// **'Demo'**
  String get wearSetupDemo;

  /// No description provided for @wearSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get wearSettingsTitle;

  /// No description provided for @wearFromPhone.
  ///
  /// In en, this message translates to:
  /// **'From your phone'**
  String get wearFromPhone;

  /// No description provided for @wearFromPhoneUse.
  ///
  /// In en, this message translates to:
  /// **'Use this server'**
  String get wearFromPhoneUse;

  /// No description provided for @wearFromPhoneLater.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get wearFromPhoneLater;

  /// No description provided for @wearAuthNone.
  ///
  /// In en, this message translates to:
  /// **'No sign-in'**
  String get wearAuthNone;

  /// No description provided for @wearFromPhoneWaiting.
  ///
  /// In en, this message translates to:
  /// **'The phone offers a different server.'**
  String get wearFromPhoneWaiting;

  /// No description provided for @wearCurrentServer.
  ///
  /// In en, this message translates to:
  /// **'Current server'**
  String get wearCurrentServer;

  /// Watch toast: the line under a transient message, saying a tap takes it away rather than waiting it out. Two letters because the message above it is what the room is for.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get wearOk;

  /// No description provided for @commonOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get commonOn;

  /// No description provided for @commonOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get commonOff;

  /// No description provided for @commonAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get commonAuto;

  /// No description provided for @queueEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get queueEdit;

  /// No description provided for @queueEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Queue Item'**
  String get queueEditTitle;

  /// No description provided for @queueEditSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get queueEditSave;

  /// No description provided for @queueEditSaved.
  ///
  /// In en, this message translates to:
  /// **'Queue item updated'**
  String get queueEditSaved;

  /// No description provided for @queueCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get queueCreateTitle;

  /// No description provided for @queueCreateSubmit.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get queueCreateSubmit;

  /// No description provided for @queueCreateAdded.
  ///
  /// In en, this message translates to:
  /// **'Added to queue'**
  String get queueCreateAdded;

  /// No description provided for @queueEditPrintJob.
  ///
  /// In en, this message translates to:
  /// **'Print Job'**
  String get queueEditPrintJob;

  /// No description provided for @queueEditTarget.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get queueEditTarget;

  /// No description provided for @queueEditSpecificPrinter.
  ///
  /// In en, this message translates to:
  /// **'Specific Printer'**
  String get queueEditSpecificPrinter;

  /// Label of the printer select in the print form's Target section.
  ///
  /// In en, this message translates to:
  /// **'Printer'**
  String get queueEditPrinter;

  /// No description provided for @queueEditAnyModel.
  ///
  /// In en, this message translates to:
  /// **'Any {model}'**
  String queueEditAnyModel(String model);

  /// No description provided for @queueEditAnyModelGeneric.
  ///
  /// In en, this message translates to:
  /// **'Any Model'**
  String get queueEditAnyModelGeneric;

  /// No description provided for @queueEditTargetModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get queueEditTargetModel;

  /// No description provided for @queueEditTargetLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get queueEditTargetLocation;

  /// No description provided for @queueEditAnyLocation.
  ///
  /// In en, this message translates to:
  /// **'Any location'**
  String get queueEditAnyLocation;

  /// No description provided for @queueEditMappingNeedsPrinter.
  ///
  /// In en, this message translates to:
  /// **'Select a printer to map filaments'**
  String get queueEditMappingNeedsPrinter;

  /// No description provided for @queueEditMappingSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} {count, plural, one{slot} other{slots}} mapped'**
  String queueEditMappingSummary(int count);

  /// No description provided for @queueEditMappingAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto (no manual mapping)'**
  String get queueEditMappingAuto;

  /// No description provided for @queueEditPlate.
  ///
  /// In en, this message translates to:
  /// **'Plate'**
  String get queueEditPlate;

  /// No description provided for @queueEditPlateSelected.
  ///
  /// In en, this message translates to:
  /// **'Plate {plate}'**
  String queueEditPlateSelected(int plate);

  /// Plate number plus the plate's own name from the 3MF, when it has one
  ///
  /// In en, this message translates to:
  /// **'Plate {plate} · {name}'**
  String queueEditPlateNamed(int plate, String name);

  /// No description provided for @queueEditPlateFixed.
  ///
  /// In en, this message translates to:
  /// **'This job prints plate {plate}'**
  String queueEditPlateFixed(int plate);

  /// No description provided for @queuePlatePickTitle.
  ///
  /// In en, this message translates to:
  /// **'Which plate?'**
  String get queuePlatePickTitle;

  /// No description provided for @queuePlateObjects.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No objects} =1{1 object} other{{count} objects}}'**
  String queuePlateObjects(int count);

  /// No description provided for @queueEditPrintOptions.
  ///
  /// In en, this message translates to:
  /// **'Print Options'**
  String get queueEditPrintOptions;

  /// No description provided for @queueOptBedLevelling.
  ///
  /// In en, this message translates to:
  /// **'Bed Levelling'**
  String get queueOptBedLevelling;

  /// No description provided for @queueOptBedLevellingDesc.
  ///
  /// In en, this message translates to:
  /// **'Auto-level bed before print'**
  String get queueOptBedLevellingDesc;

  /// No description provided for @queueOptFlowCali.
  ///
  /// In en, this message translates to:
  /// **'Flow Calibration'**
  String get queueOptFlowCali;

  /// No description provided for @queueOptFlowCaliDesc.
  ///
  /// In en, this message translates to:
  /// **'Calibrate extrusion flow'**
  String get queueOptFlowCaliDesc;

  /// No description provided for @queueOptVibrationCali.
  ///
  /// In en, this message translates to:
  /// **'Vibration Calibration'**
  String get queueOptVibrationCali;

  /// No description provided for @queueOptVibrationCaliDesc.
  ///
  /// In en, this message translates to:
  /// **'Reduce ringing artifacts'**
  String get queueOptVibrationCaliDesc;

  /// No description provided for @queueOptLayerInspect.
  ///
  /// In en, this message translates to:
  /// **'First Layer Inspection'**
  String get queueOptLayerInspect;

  /// No description provided for @queueOptLayerInspectDesc.
  ///
  /// In en, this message translates to:
  /// **'AI inspection of first layer'**
  String get queueOptLayerInspectDesc;

  /// No description provided for @queueOptTimelapse.
  ///
  /// In en, this message translates to:
  /// **'Timelapse'**
  String get queueOptTimelapse;

  /// No description provided for @queueOptTimelapseDesc.
  ///
  /// In en, this message translates to:
  /// **'Record timelapse video'**
  String get queueOptTimelapseDesc;

  /// No description provided for @queueOptNozzleOffset.
  ///
  /// In en, this message translates to:
  /// **'Nozzle Offset Calibration'**
  String get queueOptNozzleOffset;

  /// No description provided for @queueOptNozzleOffsetDesc.
  ///
  /// In en, this message translates to:
  /// **'Calibrate nozzle offsets between extruders'**
  String get queueOptNozzleOffsetDesc;

  /// No description provided for @queueEditPreheat.
  ///
  /// In en, this message translates to:
  /// **'Preheat & Heat Soak'**
  String get queueEditPreheat;

  /// No description provided for @queueEditPreheatDesc.
  ///
  /// In en, this message translates to:
  /// **'Heat the bed and chamber before this print starts. Defaults to the global Settings → Workflow toggle.'**
  String get queueEditPreheatDesc;

  /// No description provided for @queuePreheatInherit.
  ///
  /// In en, this message translates to:
  /// **'Inherit'**
  String get queuePreheatInherit;

  /// No description provided for @queueEditChamberTarget.
  ///
  /// In en, this message translates to:
  /// **'Chamber target override (°C, blank = filament default)'**
  String get queueEditChamberTarget;

  /// No description provided for @queueEditChamberTargetRange.
  ///
  /// In en, this message translates to:
  /// **'0–{max} °C'**
  String queueEditChamberTargetRange(int max);

  /// No description provided for @queueEditWhenToPrint.
  ///
  /// In en, this message translates to:
  /// **'When to print'**
  String get queueEditWhenToPrint;

  /// No description provided for @queueScheduleAsap.
  ///
  /// In en, this message translates to:
  /// **'ASAP'**
  String get queueScheduleAsap;

  /// No description provided for @queueScheduleQueue.
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get queueScheduleQueue;

  /// No description provided for @queueScheduleSchedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get queueScheduleSchedule;

  /// No description provided for @queueEditPickTime.
  ///
  /// In en, this message translates to:
  /// **'Pick date & time'**
  String get queueEditPickTime;

  /// No description provided for @queueEditRequireManualStart.
  ///
  /// In en, this message translates to:
  /// **'Require manual start'**
  String get queueEditRequireManualStart;

  /// Chip on a queue row whose job waits for a manual start (web: queue.badges.staged)
  ///
  /// In en, this message translates to:
  /// **'Staged'**
  String get queueBadgeStaged;

  /// Chip on a queue row whose job waits for a reviewer to start it, shown instead of Staged to a user who may not start jobs (#1620)
  ///
  /// In en, this message translates to:
  /// **'Waiting for review'**
  String get queueBadgeAwaitingReview;

  /// Snackbar when the server refuses to start a job, or to clear its manual start, because the user is held for review
  ///
  /// In en, this message translates to:
  /// **'This job waits for review: someone who manages the queue has to start it.'**
  String get queueAwaitingReviewRefused;

  /// Shown in the print form instead of the Require manual start switch to a user whose jobs always wait for review
  ///
  /// In en, this message translates to:
  /// **'Your print waits for review: it starts once someone who manages the queue starts it.'**
  String get queueEditAwaitingReviewNote;

  /// No description provided for @queueEditRequirePrevious.
  ///
  /// In en, this message translates to:
  /// **'Only start if previous print succeeded'**
  String get queueEditRequirePrevious;

  /// No description provided for @queueEditPowerOff.
  ///
  /// In en, this message translates to:
  /// **'Power off printer when done'**
  String get queueEditPowerOff;

  /// No description provided for @queueEditGcodeInjection.
  ///
  /// In en, this message translates to:
  /// **'Inject auto-print G-code'**
  String get queueEditGcodeInjection;

  /// No description provided for @queueEditGcodeInjectionNoSnippet.
  ///
  /// In en, this message translates to:
  /// **'No G-code snippet for {model} — nothing will be injected.'**
  String queueEditGcodeInjectionNoSnippet(String model);

  /// No description provided for @queueEditNoModel.
  ///
  /// In en, this message translates to:
  /// **'Select a target model'**
  String get queueEditNoModel;

  /// No description provided for @queueEditNoPrinter.
  ///
  /// In en, this message translates to:
  /// **'Select a printer'**
  String get queueEditNoPrinter;

  /// No description provided for @queueEditFilamentOverride.
  ///
  /// In en, this message translates to:
  /// **'Filament Override'**
  String get queueEditFilamentOverride;

  /// No description provided for @queueEditFilamentOverrideDesc.
  ///
  /// In en, this message translates to:
  /// **'Optionally override filaments for model-based assignment. The scheduler matches against your selected filaments instead of the original 3MF values.'**
  String get queueEditFilamentOverrideDesc;

  /// No description provided for @queueEditNoFilamentReqs.
  ///
  /// In en, this message translates to:
  /// **'No filament requirements for this job.'**
  String get queueEditNoFilamentReqs;

  /// No description provided for @queueEditOriginal.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get queueEditOriginal;

  /// No description provided for @queueEditSlotLabel.
  ///
  /// In en, this message translates to:
  /// **'Slot {slot} · {type}'**
  String queueEditSlotLabel(String slot, String type);

  /// No description provided for @queueEditForceColorMatch.
  ///
  /// In en, this message translates to:
  /// **'Force color match'**
  String get queueEditForceColorMatch;

  /// No description provided for @queueEditRackPickStale.
  ///
  /// In en, this message translates to:
  /// **'The chosen position no longer fits this filament — pick another, or the print is refused at start.'**
  String get queueEditRackPickStale;

  /// No description provided for @queueEditRackNoFit.
  ///
  /// In en, this message translates to:
  /// **'No rack position holds a {nozzle} nozzle — fit one, or the printer decides for itself.'**
  String queueEditRackNoFit(String nozzle);

  /// No description provided for @nozzleFlowStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get nozzleFlowStandard;

  /// No description provided for @nozzleFlowHigh.
  ///
  /// In en, this message translates to:
  /// **'High flow'**
  String get nozzleFlowHigh;

  /// No description provided for @bugReportMenu.
  ///
  /// In en, this message translates to:
  /// **'Report a bug or an idea'**
  String get bugReportMenu;

  /// No description provided for @bugReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Report a bug or an idea'**
  String get bugReportTitle;

  /// No description provided for @bugReportLogScreens.
  ///
  /// In en, this message translates to:
  /// **'Screens you open and buttons you press'**
  String get bugReportLogScreens;

  /// No description provided for @bugReportLogRequests.
  ///
  /// In en, this message translates to:
  /// **'Requests to the server and its answers'**
  String get bugReportLogRequests;

  /// No description provided for @bugReportLogService.
  ///
  /// In en, this message translates to:
  /// **'The live view, and which notifications the background service posted or skipped'**
  String get bugReportLogService;

  /// No description provided for @bugReportLogErrors.
  ///
  /// In en, this message translates to:
  /// **'Errors and crashes, including the ones you never see'**
  String get bugReportLogErrors;

  /// No description provided for @bugReportLogSetup.
  ///
  /// In en, this message translates to:
  /// **'App and server version, your phone, your language'**
  String get bugReportLogSetup;

  /// No description provided for @bugReportLogNoKey.
  ///
  /// In en, this message translates to:
  /// **'Your API key or password'**
  String get bugReportLogNoKey;

  /// No description provided for @bugReportLogNoTyping.
  ///
  /// In en, this message translates to:
  /// **'The text you type'**
  String get bugReportLogNoTyping;

  /// No description provided for @bugReportLogNoAddress.
  ///
  /// In en, this message translates to:
  /// **'Your server address — only http or https, name or IP, and the port'**
  String get bugReportLogNoAddress;

  /// No description provided for @bugReportLogNoData.
  ///
  /// In en, this message translates to:
  /// **'Printer serial numbers, or the names of your files, models and spools'**
  String get bugReportLogNoData;

  /// No description provided for @bugReportRequestNoData.
  ///
  /// In en, this message translates to:
  /// **'Nothing about your printers or your phone'**
  String get bugReportRequestNoData;

  /// No description provided for @usersTitle.
  ///
  /// In en, this message translates to:
  /// **'Users'**
  String get usersTitle;

  /// No description provided for @usersEmpty.
  ///
  /// In en, this message translates to:
  /// **'No accounts on this server.'**
  String get usersEmpty;

  /// No description provided for @usersYou.
  ///
  /// In en, this message translates to:
  /// **'you'**
  String get usersYou;

  /// No description provided for @usersRoleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get usersRoleAdmin;

  /// No description provided for @usersRoleUser.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get usersRoleUser;

  /// No description provided for @usersInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get usersInactive;

  /// No description provided for @usersEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'E-mail'**
  String get usersEmailLabel;

  /// No description provided for @usersEmailNone.
  ///
  /// In en, this message translates to:
  /// **'none'**
  String get usersEmailNone;

  /// No description provided for @usersGroupsLabel.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get usersGroupsLabel;

  /// No description provided for @usersNoGroups.
  ///
  /// In en, this message translates to:
  /// **'none'**
  String get usersNoGroups;

  /// No description provided for @usersPermissionsLabel.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get usersPermissionsLabel;

  /// No description provided for @usersPermissionsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{none} =1{1 permission} other{{count} permissions}}'**
  String usersPermissionsCount(int count);

  /// No description provided for @usersPermissionsUnknown.
  ///
  /// In en, this message translates to:
  /// **'not reported by the server'**
  String get usersPermissionsUnknown;

  /// No description provided for @usersAuthSourceLabel.
  ///
  /// In en, this message translates to:
  /// **'Sign-in'**
  String get usersAuthSourceLabel;

  /// No description provided for @usersAuthSourceLocal.
  ///
  /// In en, this message translates to:
  /// **'Local account'**
  String get usersAuthSourceLocal;

  /// No description provided for @usersCreatedLabel.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get usersCreatedLabel;

  /// No description provided for @usersOwnedTitle.
  ///
  /// In en, this message translates to:
  /// **'CREATED BY THIS ACCOUNT'**
  String get usersOwnedTitle;

  /// No description provided for @usersOwnedArchives.
  ///
  /// In en, this message translates to:
  /// **'Prints'**
  String get usersOwnedArchives;

  /// No description provided for @usersOwnedQueue.
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get usersOwnedQueue;

  /// No description provided for @usersOwnedLibrary.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get usersOwnedLibrary;

  /// No description provided for @usersOwnedFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not read what this account owns.'**
  String get usersOwnedFailed;

  /// No description provided for @usersCreate.
  ///
  /// In en, this message translates to:
  /// **'Add account'**
  String get usersCreate;

  /// No description provided for @usersCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'New account'**
  String get usersCreateTitle;

  /// No description provided for @usersEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get usersEdit;

  /// No description provided for @usersEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit account'**
  String get usersEditTitle;

  /// No description provided for @usersDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get usersDelete;

  /// No description provided for @usersSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get usersSave;

  /// No description provided for @usersSaved.
  ///
  /// In en, this message translates to:
  /// **'Account saved'**
  String get usersSaved;

  /// No description provided for @usersSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'The account could not be saved.'**
  String get usersSaveFailed;

  /// No description provided for @usersDeleted.
  ///
  /// In en, this message translates to:
  /// **'Account deleted'**
  String get usersDeleted;

  /// No description provided for @usersFieldUsername.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get usersFieldUsername;

  /// No description provided for @usersFieldEmail.
  ///
  /// In en, this message translates to:
  /// **'E-mail (optional)'**
  String get usersFieldEmail;

  /// No description provided for @usersFieldEmailRequired.
  ///
  /// In en, this message translates to:
  /// **'E-mail'**
  String get usersFieldEmailRequired;

  /// No description provided for @usersFieldPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get usersFieldPassword;

  /// No description provided for @usersFieldNewPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get usersFieldNewPassword;

  /// No description provided for @usersFieldConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Repeat the password'**
  String get usersFieldConfirmPassword;

  /// No description provided for @usersFieldActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get usersFieldActive;

  /// No description provided for @usersFieldGroups.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get usersFieldGroups;

  /// No description provided for @usersGroupSystem.
  ///
  /// In en, this message translates to:
  /// **'(built-in)'**
  String get usersGroupSystem;

  /// No description provided for @usersFieldRequired.
  ///
  /// In en, this message translates to:
  /// **'Fill this in'**
  String get usersFieldRequired;

  /// No description provided for @usersPasswordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'The two passwords are different.'**
  String get usersPasswordsDoNotMatch;

  /// No description provided for @usersGroupsAdminHint.
  ///
  /// In en, this message translates to:
  /// **'Membership of Administrators is what makes an account an admin.'**
  String get usersGroupsAdminHint;

  /// No description provided for @usersActiveHint.
  ///
  /// In en, this message translates to:
  /// **'An inactive account cannot sign in.'**
  String get usersActiveHint;

  /// No description provided for @usersEmailAdvancedHint.
  ///
  /// In en, this message translates to:
  /// **'This server mails the password, so it needs an address.'**
  String get usersEmailAdvancedHint;

  /// No description provided for @usersPasswordMailed.
  ///
  /// In en, this message translates to:
  /// **'The server picks the password itself and mails it to this address. Nobody, including you, gets to see it.'**
  String get usersPasswordMailed;

  /// No description provided for @usersNoSmtpWarning.
  ///
  /// In en, this message translates to:
  /// **'No mail server is configured, so that message will not arrive — the account would be created with a password nobody knows.'**
  String get usersNoSmtpWarning;

  /// No description provided for @usersLdapPasswordNote.
  ///
  /// In en, this message translates to:
  /// **'This account signs in through the directory (LDAP). Its password lives there and cannot be set from here.'**
  String get usersLdapPasswordNote;

  /// No description provided for @usersPasswordKeepHint.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to keep the current password.'**
  String get usersPasswordKeepHint;

  /// No description provided for @usersPasswordRulesHint.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters, with an upper and lower case letter, a digit and a symbol.'**
  String get usersPasswordRulesHint;

  /// No description provided for @usersPasswordTooShort.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters.'**
  String get usersPasswordTooShort;

  /// No description provided for @usersPasswordNoUppercase.
  ///
  /// In en, this message translates to:
  /// **'Add an upper case letter.'**
  String get usersPasswordNoUppercase;

  /// No description provided for @usersPasswordNoLowercase.
  ///
  /// In en, this message translates to:
  /// **'Add a lower case letter.'**
  String get usersPasswordNoLowercase;

  /// No description provided for @usersPasswordNoDigit.
  ///
  /// In en, this message translates to:
  /// **'Add a digit.'**
  String get usersPasswordNoDigit;

  /// No description provided for @usersPasswordNoSpecial.
  ///
  /// In en, this message translates to:
  /// **'Add a symbol.'**
  String get usersPasswordNoSpecial;

  /// No description provided for @usersDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {username}?'**
  String usersDeleteTitle(String username);

  /// No description provided for @usersDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'The account, its API keys and its sign-in state are removed. This cannot be undone.'**
  String get usersDeleteBody;

  /// No description provided for @usersDeleteOwnsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{This account created 1 item} other{This account created {count} items}}'**
  String usersDeleteOwnsCount(int count);

  /// No description provided for @usersDeleteItemsToo.
  ///
  /// In en, this message translates to:
  /// **'Delete them too'**
  String get usersDeleteItemsToo;

  /// No description provided for @usersDeleteItemsTooHint.
  ///
  /// In en, this message translates to:
  /// **'Their prints, queue items and files are deleted with the account.'**
  String get usersDeleteItemsTooHint;

  /// No description provided for @usersDeleteItemsKeepHint.
  ///
  /// In en, this message translates to:
  /// **'Their prints, queue items and files stay, with no owner.'**
  String get usersDeleteItemsKeepHint;

  /// No description provided for @usersDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get usersDeleteConfirm;

  /// No description provided for @usersErrLastAdmin.
  ///
  /// In en, this message translates to:
  /// **'This is the last admin — the server keeps one.'**
  String get usersErrLastAdmin;

  /// No description provided for @usersErrLastAdminDelete.
  ///
  /// In en, this message translates to:
  /// **'The last admin cannot be deleted — the server would be left with nobody who can manage it.'**
  String get usersErrLastAdminDelete;

  /// No description provided for @usersErrLastAdminDeactivate.
  ///
  /// In en, this message translates to:
  /// **'The last admin cannot be deactivated — the server would be left with nobody who can manage it.'**
  String get usersErrLastAdminDeactivate;

  /// No description provided for @usersErrLastAdminRole.
  ///
  /// In en, this message translates to:
  /// **'The last admin cannot be demoted — the server would be left with nobody who can manage it.'**
  String get usersErrLastAdminRole;

  /// No description provided for @usersErrSelfDelete.
  ///
  /// In en, this message translates to:
  /// **'You cannot delete the account you are signed in with.'**
  String get usersErrSelfDelete;

  /// No description provided for @usersErrUsernameTaken.
  ///
  /// In en, this message translates to:
  /// **'That username is taken.'**
  String get usersErrUsernameTaken;

  /// No description provided for @usersErrEmailTaken.
  ///
  /// In en, this message translates to:
  /// **'That e-mail is already on another account.'**
  String get usersErrEmailTaken;

  /// No description provided for @usersErrLdapPassword.
  ///
  /// In en, this message translates to:
  /// **'The password of a directory (LDAP) account cannot be set here.'**
  String get usersErrLdapPassword;

  /// No description provided for @usersErrEmailRequired.
  ///
  /// In en, this message translates to:
  /// **'This server needs an e-mail address for a new account.'**
  String get usersErrEmailRequired;

  /// No description provided for @usersErrPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'This server needs a password for a new account.'**
  String get usersErrPasswordRequired;

  /// No description provided for @usersErrGroupsInvalid.
  ///
  /// In en, this message translates to:
  /// **'One of the groups no longer exists — reopen the form.'**
  String get usersErrGroupsInvalid;

  /// No description provided for @groupsTitle.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get groupsTitle;

  /// No description provided for @groupsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No groups on this server.'**
  String get groupsEmpty;

  /// No description provided for @groupsNoDescription.
  ///
  /// In en, this message translates to:
  /// **'No description'**
  String get groupsNoDescription;

  /// No description provided for @groupsSystemPill.
  ///
  /// In en, this message translates to:
  /// **'Built-in'**
  String get groupsSystemPill;

  /// No description provided for @groupsSystemNote.
  ///
  /// In en, this message translates to:
  /// **'A built-in group cannot be renamed and what it grants is fixed — only who is in it can change.'**
  String get groupsSystemNote;

  /// No description provided for @groupsMemberCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{no accounts} =1{1 account} other{{count} accounts}}'**
  String groupsMemberCount(int count);

  /// No description provided for @groupsPermissionCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{no permissions} =1{1 permission} other{{count} permissions}}'**
  String groupsPermissionCount(int count);

  /// No description provided for @groupsMembersHeader.
  ///
  /// In en, this message translates to:
  /// **'MEMBERS'**
  String get groupsMembersHeader;

  /// No description provided for @groupsNoMembers.
  ///
  /// In en, this message translates to:
  /// **'Nobody is in this group.'**
  String get groupsNoMembers;

  /// No description provided for @groupsAddMember.
  ///
  /// In en, this message translates to:
  /// **'Add member'**
  String get groupsAddMember;

  /// No description provided for @groupsAddMemberTitle.
  ///
  /// In en, this message translates to:
  /// **'Add to {group}'**
  String groupsAddMemberTitle(String group);

  /// No description provided for @groupsEveryoneIsIn.
  ///
  /// In en, this message translates to:
  /// **'Every account is already in this group.'**
  String get groupsEveryoneIsIn;

  /// No description provided for @groupsRemoveMember.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get groupsRemoveMember;

  /// No description provided for @groupsRemoveMemberQuestion.
  ///
  /// In en, this message translates to:
  /// **'Remove {username} from {group}?'**
  String groupsRemoveMemberQuestion(String username, String group);

  /// No description provided for @groupsRemoveMemberBody.
  ///
  /// In en, this message translates to:
  /// **'The account stays, and loses what this group granted it.'**
  String get groupsRemoveMemberBody;

  /// No description provided for @groupsCreate.
  ///
  /// In en, this message translates to:
  /// **'New group'**
  String get groupsCreate;

  /// No description provided for @groupsCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'New group'**
  String get groupsCreateTitle;

  /// No description provided for @groupsEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit group'**
  String get groupsEditTitle;

  /// No description provided for @groupsDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete group'**
  String get groupsDelete;

  /// No description provided for @groupsSaved.
  ///
  /// In en, this message translates to:
  /// **'Group saved'**
  String get groupsSaved;

  /// No description provided for @groupsDeleted.
  ///
  /// In en, this message translates to:
  /// **'Group deleted'**
  String get groupsDeleted;

  /// No description provided for @groupsDeleteQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete {group}?'**
  String groupsDeleteQuestion(String group);

  /// No description provided for @groupsDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'The permissions it grants disappear with it.'**
  String get groupsDeleteBody;

  /// No description provided for @groupsDeleteBodyWithMembers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 account is in it and stays — it just loses what this group granted.} other{{count} accounts are in it and stay — they just lose what this group granted.}}'**
  String groupsDeleteBodyWithMembers(int count);

  /// No description provided for @groupsFieldName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get groupsFieldName;

  /// No description provided for @groupsFieldDescription.
  ///
  /// In en, this message translates to:
  /// **'What it is for'**
  String get groupsFieldDescription;

  /// No description provided for @groupsSystemFormNote.
  ///
  /// In en, this message translates to:
  /// **'A built-in group: its name and permissions are fixed by the server. Only the description can be changed here.'**
  String get groupsSystemFormNote;

  /// No description provided for @groupsPermissionsHeader.
  ///
  /// In en, this message translates to:
  /// **'PERMISSIONS'**
  String get groupsPermissionsHeader;

  /// No description provided for @groupsPermissionsSelected.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String groupsPermissionsSelected(int count);

  /// No description provided for @groupsAdvancedPermissions.
  ///
  /// In en, this message translates to:
  /// **'Server administration'**
  String get groupsAdvancedPermissions;

  /// No description provided for @groupsAdvancedHint.
  ///
  /// In en, this message translates to:
  /// **'Users, API keys, settings, backups — everything the app itself has no screen for.'**
  String get groupsAdvancedHint;

  /// No description provided for @serverSettingsMenu.
  ///
  /// In en, this message translates to:
  /// **'Server settings'**
  String get serverSettingsMenu;

  /// No description provided for @serverSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Server settings'**
  String get serverSettingsTitle;

  /// No description provided for @serverSettingsQueueSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Scheduling, preheat, holding a bed warm between prints, and asking how prints came out'**
  String get serverSettingsQueueSubtitle;

  /// No description provided for @serverSettingsMaintenanceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Task types and per-printer intervals'**
  String get serverSettingsMaintenanceSubtitle;

  /// No description provided for @serverSettingsAdminSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Accounts, groups and API keys'**
  String get serverSettingsAdminSubtitle;

  /// No description provided for @serverSettingsCloudSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The Bambu account the server downloads with'**
  String get serverSettingsCloudSubtitle;

  /// No description provided for @queueSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Queue and preheat'**
  String get queueSettingsTitle;

  /// No description provided for @queueSettingsReadOnlyApiKey.
  ///
  /// In en, this message translates to:
  /// **'An API key can never write server settings. Sign in with an account to change these.'**
  String get queueSettingsReadOnlyApiKey;

  /// No description provided for @queueSettingsReadOnlyPermission.
  ///
  /// In en, this message translates to:
  /// **'Your account may read these settings but not change them.'**
  String get queueSettingsReadOnlyPermission;

  /// No description provided for @queueSettingsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This server reports none of these settings. It is either older than they are, or they could not be read — pull down to try again.'**
  String get queueSettingsUnavailable;

  /// No description provided for @queueSettingsQueueHeader.
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get queueSettingsQueueHeader;

  /// No description provided for @queueSettingsPlateClearTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm the plate is clear'**
  String get queueSettingsPlateClearTitle;

  /// No description provided for @queueSettingsPlateClearDesc.
  ///
  /// In en, this message translates to:
  /// **'After a print the printer waits for someone to confirm the plate is empty.'**
  String get queueSettingsPlateClearDesc;

  /// No description provided for @queueSettingsShortestFirstTitle.
  ///
  /// In en, this message translates to:
  /// **'Shortest job first'**
  String get queueSettingsShortestFirstTitle;

  /// No description provided for @queueSettingsShortestFirstDesc.
  ///
  /// In en, this message translates to:
  /// **'Take the shortest waiting job rather than the one that has waited longest.'**
  String get queueSettingsShortestFirstDesc;

  /// No description provided for @queueSettingsMaxUploads.
  ///
  /// In en, this message translates to:
  /// **'Files uploaded at the same time: {count}'**
  String queueSettingsMaxUploads(int count);

  /// No description provided for @queueSettingsPreheatHeader.
  ///
  /// In en, this message translates to:
  /// **'Preheat'**
  String get queueSettingsPreheatHeader;

  /// No description provided for @queueSettingsPreheatTitle.
  ///
  /// In en, this message translates to:
  /// **'Preheat before a job'**
  String get queueSettingsPreheatTitle;

  /// No description provided for @queueSettingsPreheatDesc.
  ///
  /// In en, this message translates to:
  /// **'Warms the chamber before the file is sent. A single queued job can overrule it.'**
  String get queueSettingsPreheatDesc;

  /// No description provided for @queueSettingsPreheatMaxWait.
  ///
  /// In en, this message translates to:
  /// **'Chamber wait limit: {duration}'**
  String queueSettingsPreheatMaxWait(String duration);

  /// No description provided for @queueSettingsPreheatSoak.
  ///
  /// In en, this message translates to:
  /// **'Soak after reaching temperature: {duration}'**
  String queueSettingsPreheatSoak(String duration);

  /// No description provided for @queueSettingsNoSoak.
  ///
  /// In en, this message translates to:
  /// **'no soak'**
  String get queueSettingsNoSoak;

  /// No description provided for @queueSettingsPreheatOffNote.
  ///
  /// In en, this message translates to:
  /// **'Preheat is off, so the settings below change nothing.'**
  String get queueSettingsPreheatOffNote;

  /// No description provided for @queueSettingsKeepWarmHeader.
  ///
  /// In en, this message translates to:
  /// **'Keep warm'**
  String get queueSettingsKeepWarmHeader;

  /// No description provided for @queueSettingsKeepWarmTitle.
  ///
  /// In en, this message translates to:
  /// **'Hold the bed warm between prints'**
  String get queueSettingsKeepWarmTitle;

  /// No description provided for @queueSettingsKeepWarmDesc.
  ///
  /// In en, this message translates to:
  /// **'Until someone takes the finished print off, the bed stays hot — so the next chamber-heated job does not start from cold. Skipped for PLA and PETG.'**
  String get queueSettingsKeepWarmDesc;

  /// No description provided for @queueSettingsKeepWarmTemp.
  ///
  /// In en, this message translates to:
  /// **'Bed temperature used to heat the chamber: {temp} °C'**
  String queueSettingsKeepWarmTemp(int temp);

  /// No description provided for @queueSettingsKeepWarmMax.
  ///
  /// In en, this message translates to:
  /// **'Longest the bed is held: {duration}'**
  String queueSettingsKeepWarmMax(String duration);

  /// No description provided for @queueSettingsMaxUploadsDesc.
  ///
  /// In en, this message translates to:
  /// **'Before a queued job starts, its file is sent to the printer over FTP, which can take minutes. This is how many of those transfers run at once — it only does anything with several printers.'**
  String get queueSettingsMaxUploadsDesc;

  /// No description provided for @queueSettingsPreheatMaxWaitDesc.
  ///
  /// In en, this message translates to:
  /// **'An X1C or P2S has no chamber heater — the chamber warms from the bed, which can take 15–30 minutes. After this the queue stops waiting and moves on to the soak.'**
  String get queueSettingsPreheatMaxWaitDesc;

  /// No description provided for @queueSettingsPreheatSoakDesc.
  ///
  /// In en, this message translates to:
  /// **'Extra time at temperature after the chamber reaches it, or after the wait above runs out. Zero skips it.'**
  String get queueSettingsPreheatSoakDesc;

  /// No description provided for @queueSettingsKeepWarmTempDesc.
  ///
  /// In en, this message translates to:
  /// **'90 sustains chamber warmth on an enclosed printer and triggers add-on chamber heaters, which usually switch on at bed 80. A higher bed temperature from the file always wins.'**
  String get queueSettingsKeepWarmTempDesc;

  /// No description provided for @queueSettingsKeepWarmMaxDesc.
  ///
  /// In en, this message translates to:
  /// **'Set it to how long you realistically take to reach the printer. Too short only costs the next print a soak from cold; without a limit an uncleared plate would keep the bed hot indefinitely.'**
  String get queueSettingsKeepWarmMaxDesc;

  /// No description provided for @queueSettingsKeepWarmOffNote.
  ///
  /// In en, this message translates to:
  /// **'Keep-warm is off. The bed temperature above still applies to preheat.'**
  String get queueSettingsKeepWarmOffNote;

  /// No description provided for @adminTitle.
  ///
  /// In en, this message translates to:
  /// **'Administration'**
  String get adminTitle;

  /// No description provided for @adminSignedInAs.
  ///
  /// In en, this message translates to:
  /// **'Signed in as {username}'**
  String adminSignedInAs(String username);

  /// No description provided for @adminUsersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Who has an account, and what each of them may do'**
  String get adminUsersSubtitle;

  /// No description provided for @adminGroupsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Permission sets and who holds them'**
  String get adminGroupsSubtitle;

  /// No description provided for @adminApiKeysSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Credentials for everything that is not this app'**
  String get adminApiKeysSubtitle;

  /// No description provided for @apiKeysTitle.
  ///
  /// In en, this message translates to:
  /// **'API keys'**
  String get apiKeysTitle;

  /// No description provided for @apiKeysEmpty.
  ///
  /// In en, this message translates to:
  /// **'No keys have been issued.'**
  String get apiKeysEmpty;

  /// No description provided for @apiKeysCreate.
  ///
  /// In en, this message translates to:
  /// **'New key'**
  String get apiKeysCreate;

  /// No description provided for @apiKeysCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'New API key'**
  String get apiKeysCreateTitle;

  /// No description provided for @apiKeysEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit key'**
  String get apiKeysEditTitle;

  /// No description provided for @apiKeysSaved.
  ///
  /// In en, this message translates to:
  /// **'Key saved'**
  String get apiKeysSaved;

  /// No description provided for @apiKeysRevoke.
  ///
  /// In en, this message translates to:
  /// **'Revoke'**
  String get apiKeysRevoke;

  /// No description provided for @apiKeysRevoked.
  ///
  /// In en, this message translates to:
  /// **'Key revoked'**
  String get apiKeysRevoked;

  /// No description provided for @apiKeysRevokeQuestion.
  ///
  /// In en, this message translates to:
  /// **'Revoke {name}?'**
  String apiKeysRevokeQuestion(String name);

  /// No description provided for @apiKeysRevokeBody.
  ///
  /// In en, this message translates to:
  /// **'Whatever uses this key stops working at once. This cannot be undone — a new key would have to be issued.'**
  String get apiKeysRevokeBody;

  /// No description provided for @apiKeysLastUsed.
  ///
  /// In en, this message translates to:
  /// **'last used {date}'**
  String apiKeysLastUsed(String date);

  /// No description provided for @apiKeysNeverUsed.
  ///
  /// In en, this message translates to:
  /// **'never used'**
  String get apiKeysNeverUsed;

  /// No description provided for @apiKeysDisabled.
  ///
  /// In en, this message translates to:
  /// **'Switched off'**
  String get apiKeysDisabled;

  /// No description provided for @apiKeysExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get apiKeysExpired;

  /// No description provided for @apiKeysExpiresOn.
  ///
  /// In en, this message translates to:
  /// **'until {date}'**
  String apiKeysExpiresOn(String date);

  /// No description provided for @apiKeysPrinterLimited.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 printer} other{{count} printers}}'**
  String apiKeysPrinterLimited(int count);

  /// No description provided for @apiKeysLegacy.
  ///
  /// In en, this message translates to:
  /// **'No owner'**
  String get apiKeysLegacy;

  /// No description provided for @apiKeysFieldName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get apiKeysFieldName;

  /// No description provided for @apiKeysFieldNameHint.
  ///
  /// In en, this message translates to:
  /// **'What holds this key — \"Home Assistant\", \"SpoolBuddy\".'**
  String get apiKeysFieldNameHint;

  /// No description provided for @apiKeysFieldEnabled.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get apiKeysFieldEnabled;

  /// No description provided for @apiKeysFieldEnabledHint.
  ///
  /// In en, this message translates to:
  /// **'Switching it off stops the key working without deleting it.'**
  String get apiKeysFieldEnabledHint;

  /// No description provided for @apiKeysScopesHeader.
  ///
  /// In en, this message translates to:
  /// **'WHAT IT MAY DO'**
  String get apiKeysScopesHeader;

  /// No description provided for @apiKeysScopesHint.
  ///
  /// In en, this message translates to:
  /// **'A key can never manage accounts, groups, keys or settings — the server refuses those to every key.'**
  String get apiKeysScopesHint;

  /// No description provided for @apiKeysPrintersHeader.
  ///
  /// In en, this message translates to:
  /// **'PRINTERS'**
  String get apiKeysPrintersHeader;

  /// No description provided for @apiKeysAllPrinters.
  ///
  /// In en, this message translates to:
  /// **'All printers'**
  String get apiKeysAllPrinters;

  /// No description provided for @apiKeysAllPrintersHint.
  ///
  /// In en, this message translates to:
  /// **'Off: pick which printers this key may touch.'**
  String get apiKeysAllPrintersHint;

  /// No description provided for @apiKeysExpiryHeader.
  ///
  /// In en, this message translates to:
  /// **'EXPIRY'**
  String get apiKeysExpiryHeader;

  /// No description provided for @apiKeysNoExpiry.
  ///
  /// In en, this message translates to:
  /// **'Does not expire'**
  String get apiKeysNoExpiry;

  /// No description provided for @apiKeysExpiryHint.
  ///
  /// In en, this message translates to:
  /// **'Tap to pick a date after which the key stops working.'**
  String get apiKeysExpiryHint;

  /// No description provided for @apiKeysExpiryClear.
  ///
  /// In en, this message translates to:
  /// **'No expiry'**
  String get apiKeysExpiryClear;

  /// No description provided for @apiKeysCreatedTitle.
  ///
  /// In en, this message translates to:
  /// **'Key created'**
  String get apiKeysCreatedTitle;

  /// No description provided for @apiKeysCreatedWarning.
  ///
  /// In en, this message translates to:
  /// **'Copy it now. The server keeps only a hash — this is the last time it can be shown.'**
  String get apiKeysCreatedWarning;

  /// No description provided for @apiKeysCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get apiKeysCopy;

  /// No description provided for @apiKeysCopied.
  ///
  /// In en, this message translates to:
  /// **'Key copied'**
  String get apiKeysCopied;

  /// No description provided for @apiKeysCreatedDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get apiKeysCreatedDone;

  /// No description provided for @apiKeyScopeRead.
  ///
  /// In en, this message translates to:
  /// **'Read status'**
  String get apiKeyScopeRead;

  /// No description provided for @apiKeyScopeReadHint.
  ///
  /// In en, this message translates to:
  /// **'Printers, queue, archive, library, statistics — reading only.'**
  String get apiKeyScopeReadHint;

  /// No description provided for @apiKeyScopeQueue.
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get apiKeyScopeQueue;

  /// No description provided for @apiKeyScopeControl.
  ///
  /// In en, this message translates to:
  /// **'Control printers'**
  String get apiKeyScopeControl;

  /// No description provided for @apiKeyScopeControlHint.
  ///
  /// In en, this message translates to:
  /// **'Pause, stop, temperatures, AMS, smart plugs.'**
  String get apiKeyScopeControlHint;

  /// No description provided for @apiKeyScopeLibrary.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get apiKeyScopeLibrary;

  /// No description provided for @apiKeyScopeInventory.
  ///
  /// In en, this message translates to:
  /// **'Filaments'**
  String get apiKeyScopeInventory;

  /// No description provided for @apiKeyScopeMaintenance.
  ///
  /// In en, this message translates to:
  /// **'Maintenance'**
  String get apiKeyScopeMaintenance;

  /// No description provided for @apiKeyScopeArchives.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get apiKeyScopeArchives;

  /// No description provided for @apiKeyScopeProjects.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get apiKeyScopeProjects;

  /// No description provided for @apiKeyScopeCloud.
  ///
  /// In en, this message translates to:
  /// **'Bambu Cloud'**
  String get apiKeyScopeCloud;

  /// No description provided for @apiKeyScopeCloudHint.
  ///
  /// In en, this message translates to:
  /// **'Reads the cloud on behalf of the account that creates the key. Needs authentication switched on server-side.'**
  String get apiKeyScopeCloudHint;

  /// No description provided for @apiKeyScopeEnergy.
  ///
  /// In en, this message translates to:
  /// **'Energy price'**
  String get apiKeyScopeEnergy;

  /// No description provided for @apiKeyScopeEnergyHint.
  ///
  /// In en, this message translates to:
  /// **'The one settings value a key may write — for a dynamic tariff.'**
  String get apiKeyScopeEnergyHint;

  /// No description provided for @apiKeyScopeNotifications.
  ///
  /// In en, this message translates to:
  /// **'Send notifications'**
  String get apiKeyScopeNotifications;

  /// No description provided for @apiKeyScopeNotificationsHint.
  ///
  /// In en, this message translates to:
  /// **'Lets another app post a message to the notification channels that accept messages from connected apps. The key\'s owner also needs permission to manage notifications.'**
  String get apiKeyScopeNotificationsHint;

  /// No description provided for @printLogTitle.
  ///
  /// In en, this message translates to:
  /// **'Print log'**
  String get printLogTitle;

  /// No description provided for @printLogSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search runs'**
  String get printLogSearchHint;

  /// No description provided for @printLogEmpty.
  ///
  /// In en, this message translates to:
  /// **'No runs recorded yet'**
  String get printLogEmpty;

  /// No description provided for @printLogNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No runs match your filters'**
  String get printLogNoMatches;

  /// No description provided for @printLogLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the print log'**
  String get printLogLoadFailed;

  /// No description provided for @printLogFilters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get printLogFilters;

  /// No description provided for @printLogFilterPrinter.
  ///
  /// In en, this message translates to:
  /// **'Printer'**
  String get printLogFilterPrinter;

  /// No description provided for @printLogFilterUser.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get printLogFilterUser;

  /// No description provided for @printLogFilterStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get printLogFilterStatus;

  /// No description provided for @printLogFilterDates.
  ///
  /// In en, this message translates to:
  /// **'Date range'**
  String get printLogFilterDates;

  /// No description provided for @printLogAnyPrinter.
  ///
  /// In en, this message translates to:
  /// **'Any printer'**
  String get printLogAnyPrinter;

  /// No description provided for @printLogAnyUser.
  ///
  /// In en, this message translates to:
  /// **'Anyone'**
  String get printLogAnyUser;

  /// No description provided for @printLogAnyStatus.
  ///
  /// In en, this message translates to:
  /// **'Any status'**
  String get printLogAnyStatus;

  /// No description provided for @printLogNoUser.
  ///
  /// In en, this message translates to:
  /// **'No user'**
  String get printLogNoUser;

  /// No description provided for @printLogOrphan.
  ///
  /// In en, this message translates to:
  /// **'Archive deleted'**
  String get printLogOrphan;

  /// No description provided for @printLogShowing.
  ///
  /// In en, this message translates to:
  /// **'{loaded} of {total}'**
  String printLogShowing(int loaded, int total);

  /// No description provided for @printLogLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get printLogLoadMore;

  /// No description provided for @printLogSort.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get printLogSort;

  /// No description provided for @printLogSortDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get printLogSortDate;

  /// No description provided for @printLogSortName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get printLogSortName;

  /// No description provided for @printLogSortPrinter.
  ///
  /// In en, this message translates to:
  /// **'Printer'**
  String get printLogSortPrinter;

  /// No description provided for @printLogSortUser.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get printLogSortUser;

  /// No description provided for @printLogSortStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get printLogSortStatus;

  /// No description provided for @printLogSortDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get printLogSortDuration;

  /// No description provided for @printLogSortFilament.
  ///
  /// In en, this message translates to:
  /// **'Filament used'**
  String get printLogSortFilament;

  /// No description provided for @printLogSortCost.
  ///
  /// In en, this message translates to:
  /// **'Cost'**
  String get printLogSortCost;

  /// No description provided for @printLogSortEnergy.
  ///
  /// In en, this message translates to:
  /// **'Energy'**
  String get printLogSortEnergy;

  /// No description provided for @printLogSortDirection.
  ///
  /// In en, this message translates to:
  /// **'Direction'**
  String get printLogSortDirection;

  /// No description provided for @printLogSortDescending.
  ///
  /// In en, this message translates to:
  /// **'Descending'**
  String get printLogSortDescending;

  /// No description provided for @printLogSortAscending.
  ///
  /// In en, this message translates to:
  /// **'Ascending'**
  String get printLogSortAscending;

  /// No description provided for @printLogStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get printLogStatusCompleted;

  /// No description provided for @printLogStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get printLogStatusFailed;

  /// No description provided for @printLogStatusStopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get printLogStatusStopped;

  /// No description provided for @printLogStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get printLogStatusCancelled;

  /// No description provided for @printLogStatusSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get printLogStatusSkipped;

  /// No description provided for @printLogStatusAborted.
  ///
  /// In en, this message translates to:
  /// **'Aborted'**
  String get printLogStatusAborted;

  /// No description provided for @printLogEnergy.
  ///
  /// In en, this message translates to:
  /// **'{value} kWh'**
  String printLogEnergy(String value);

  /// No description provided for @printLogClassifyTitle.
  ///
  /// In en, this message translates to:
  /// **'Classify this run'**
  String get printLogClassifyTitle;

  /// No description provided for @printLogDetailStarted.
  ///
  /// In en, this message translates to:
  /// **'Started'**
  String get printLogDetailStarted;

  /// No description provided for @printLogDetailFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get printLogDetailFinished;

  /// No description provided for @printLogDetailDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get printLogDetailDuration;

  /// No description provided for @printLogDetailFilament.
  ///
  /// In en, this message translates to:
  /// **'Filament'**
  String get printLogDetailFilament;

  /// No description provided for @printLogDetailCost.
  ///
  /// In en, this message translates to:
  /// **'Cost'**
  String get printLogDetailCost;

  /// No description provided for @printLogDetailEnergy.
  ///
  /// In en, this message translates to:
  /// **'Energy'**
  String get printLogDetailEnergy;

  /// No description provided for @printLogFailureCause.
  ///
  /// In en, this message translates to:
  /// **'Failure cause'**
  String get printLogFailureCause;

  /// No description provided for @printLogNoClassification.
  ///
  /// In en, this message translates to:
  /// **'Not classified'**
  String get printLogNoClassification;

  /// No description provided for @printLogStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get printLogStatusLabel;

  /// No description provided for @printLogCountsAsFailure.
  ///
  /// In en, this message translates to:
  /// **'Counted as a failure — this run and its cause show up in failure analysis.'**
  String get printLogCountsAsFailure;

  /// No description provided for @printLogNotCountedAsFailure.
  ///
  /// In en, this message translates to:
  /// **'Not counted as a failure, so the cause stays out of failure analysis.'**
  String get printLogNotCountedAsFailure;

  /// No description provided for @printLogStatusOneWay.
  ///
  /// In en, this message translates to:
  /// **'This server cannot write “{status}” back. Change it and it is gone for good.'**
  String printLogStatusOneWay(String status);

  /// No description provided for @printLogSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get printLogSave;

  /// No description provided for @printLogSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the classification'**
  String get printLogSaveFailed;

  /// No description provided for @printLogDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete run'**
  String get printLogDelete;

  /// No description provided for @printLogDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this run?'**
  String get printLogDeleteTitle;

  /// No description provided for @printLogDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'It leaves the log, and its filament, cost and time leave the statistics. The archive it points at stays.'**
  String get printLogDeleteBody;

  /// No description provided for @printLogDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete the run'**
  String get printLogDeleteFailed;

  /// No description provided for @printLogClear.
  ///
  /// In en, this message translates to:
  /// **'Clear print log'**
  String get printLogClear;

  /// No description provided for @printLogClearTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear the whole print log?'**
  String get printLogClearTitle;

  /// No description provided for @printLogClearBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{The one run in the log goes} other{All {count} runs go}} — everyone\'s, not only yours — and their filament, cost and time leave the statistics. Archives and the queue are untouched. This cannot be undone.'**
  String printLogClearBody(int count);

  /// Shown instead of printLogClearBody when a filter or search is active. The route deletes the whole log and cannot take a filter, so this one quotes no count — printLogClearBody's number is the filtered total and would understate what goes.
  ///
  /// In en, this message translates to:
  /// **'Every run in the log goes — everyone\'s, not only yours, and the filter you have on does not narrow it — and their filament, cost and time leave the statistics. Archives and the queue are untouched. This cannot be undone.'**
  String get printLogClearBodyFiltered;

  /// No description provided for @printLogCleared.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} run deleted} other{{count} runs deleted}}'**
  String printLogCleared(int count);

  /// No description provided for @printLogClearFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not clear the print log'**
  String get printLogClearFailed;

  /// No description provided for @failureReasonAdhesion.
  ///
  /// In en, this message translates to:
  /// **'Adhesion failure'**
  String get failureReasonAdhesion;

  /// No description provided for @failureReasonSpaghetti.
  ///
  /// In en, this message translates to:
  /// **'Spaghetti / detached print'**
  String get failureReasonSpaghetti;

  /// No description provided for @failureReasonLayerShift.
  ///
  /// In en, this message translates to:
  /// **'Layer shift'**
  String get failureReasonLayerShift;

  /// No description provided for @failureReasonCloggedNozzle.
  ///
  /// In en, this message translates to:
  /// **'Clogged nozzle'**
  String get failureReasonCloggedNozzle;

  /// No description provided for @failureReasonFilamentRunout.
  ///
  /// In en, this message translates to:
  /// **'Filament runout'**
  String get failureReasonFilamentRunout;

  /// No description provided for @failureReasonWarping.
  ///
  /// In en, this message translates to:
  /// **'Warping'**
  String get failureReasonWarping;

  /// No description provided for @failureReasonStringing.
  ///
  /// In en, this message translates to:
  /// **'Stringing'**
  String get failureReasonStringing;

  /// No description provided for @failureReasonUnderExtrusion.
  ///
  /// In en, this message translates to:
  /// **'Under-extrusion'**
  String get failureReasonUnderExtrusion;

  /// No description provided for @failureReasonPowerFailure.
  ///
  /// In en, this message translates to:
  /// **'Power failure'**
  String get failureReasonPowerFailure;

  /// No description provided for @failureReasonUserCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled by the user'**
  String get failureReasonUserCancelled;

  /// No description provided for @failureReasonOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get failureReasonOther;

  /// No description provided for @failureReasonUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get failureReasonUnknown;

  /// No description provided for @appSettingsMenu.
  ///
  /// In en, this message translates to:
  /// **'App settings'**
  String get appSettingsMenu;

  /// No description provided for @appSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'App settings'**
  String get appSettingsTitle;

  /// No description provided for @appearanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearanceTitle;

  /// No description provided for @appearanceAccent.
  ///
  /// In en, this message translates to:
  /// **'Accent colour'**
  String get appearanceAccent;

  /// No description provided for @appearanceAccentBambuddy.
  ///
  /// In en, this message translates to:
  /// **'Bambuddy green'**
  String get appearanceAccentBambuddy;

  /// No description provided for @appearanceAccentSystem.
  ///
  /// In en, this message translates to:
  /// **'System (Material You)'**
  String get appearanceAccentSystem;

  /// No description provided for @appearanceAccentBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get appearanceAccentBlue;

  /// No description provided for @appearanceAccentPurple.
  ///
  /// In en, this message translates to:
  /// **'Purple'**
  String get appearanceAccentPurple;

  /// No description provided for @appearanceAccentOrange.
  ///
  /// In en, this message translates to:
  /// **'Orange'**
  String get appearanceAccentOrange;

  /// No description provided for @appearanceAccentPink.
  ///
  /// In en, this message translates to:
  /// **'Pink'**
  String get appearanceAccentPink;

  /// No description provided for @appearanceAccentGraphite.
  ///
  /// In en, this message translates to:
  /// **'Graphite'**
  String get appearanceAccentGraphite;

  /// No description provided for @appearanceMode.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get appearanceMode;

  /// No description provided for @appearanceModeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get appearanceModeSystem;

  /// No description provided for @appearanceModeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get appearanceModeLight;

  /// No description provided for @appearanceModeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get appearanceModeDark;

  /// No description provided for @appSettingsPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get appSettingsPhone;

  /// No description provided for @appSettingsLabelPrinter.
  ///
  /// In en, this message translates to:
  /// **'Printer'**
  String get appSettingsLabelPrinter;

  /// No description provided for @watchSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Watch'**
  String get watchSettingsTitle;

  /// No description provided for @watchThemeFromFace.
  ///
  /// In en, this message translates to:
  /// **'Theme from the watch face'**
  String get watchThemeFromFace;

  /// No description provided for @watchThemeFromFaceDesc.
  ///
  /// In en, this message translates to:
  /// **'Wear OS 6 or later. When the face gives no colours, the watch takes the phone\'s theme.'**
  String get watchThemeFromFaceDesc;

  /// No description provided for @watchThemeFromPhone.
  ///
  /// In en, this message translates to:
  /// **'Theme from the phone'**
  String get watchThemeFromPhone;

  /// No description provided for @watchThemeFromPhoneDesc.
  ///
  /// In en, this message translates to:
  /// **'The same accent colour as this app.'**
  String get watchThemeFromPhoneDesc;

  /// No description provided for @appSettingsNotificationsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Which events send a notification, and at what thresholds'**
  String get appSettingsNotificationsSubtitle;

  /// No description provided for @collapsePrinterCardsTitle.
  ///
  /// In en, this message translates to:
  /// **'Collapsed printer cards'**
  String get collapsePrinterCardsTitle;

  /// No description provided for @collapsePrinterCardsDesc.
  ///
  /// In en, this message translates to:
  /// **'Cards open showing only the name, status and print progress. Any card can still be expanded.'**
  String get collapsePrinterCardsDesc;

  /// No description provided for @printerCardExpand.
  ///
  /// In en, this message translates to:
  /// **'Expand card'**
  String get printerCardExpand;

  /// No description provided for @printerCardCollapse.
  ///
  /// In en, this message translates to:
  /// **'Collapse card'**
  String get printerCardCollapse;

  /// No description provided for @ordersTitle.
  ///
  /// In en, this message translates to:
  /// **'Batch orders'**
  String get ordersTitle;

  /// No description provided for @ordersEmpty.
  ///
  /// In en, this message translates to:
  /// **'No batch orders with this status.'**
  String get ordersEmpty;

  /// No description provided for @ordersFilterActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get ordersFilterActive;

  /// No description provided for @ordersFilterCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get ordersFilterCompleted;

  /// No description provided for @ordersFilterCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get ordersFilterCancelled;

  /// No description provided for @ordersFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get ordersFilterAll;

  /// No description provided for @ordersStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get ordersStatusActive;

  /// No description provided for @ordersStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get ordersStatusCompleted;

  /// No description provided for @ordersStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get ordersStatusCancelled;

  /// No description provided for @ordersStatusUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown status'**
  String get ordersStatusUnknown;

  /// No description provided for @ordersGroupingOnly.
  ///
  /// In en, this message translates to:
  /// **'Grouping only'**
  String get ordersGroupingOnly;

  /// No description provided for @ordersBy.
  ///
  /// In en, this message translates to:
  /// **'Added by {name}'**
  String ordersBy(String name);

  /// No description provided for @ordersDue.
  ///
  /// In en, this message translates to:
  /// **'Due on {date}'**
  String ordersDue(String date);

  /// No description provided for @ordersProgress.
  ///
  /// In en, this message translates to:
  /// **'{completed} of {total} done'**
  String ordersProgress(int completed, int total);

  /// No description provided for @ordersPrinting.
  ///
  /// In en, this message translates to:
  /// **'{count} printing'**
  String ordersPrinting(int count);

  /// No description provided for @ordersPending.
  ///
  /// In en, this message translates to:
  /// **'{count} waiting'**
  String ordersPending(int count);

  /// No description provided for @ordersFailed.
  ///
  /// In en, this message translates to:
  /// **'{count} failed'**
  String ordersFailed(int count);

  /// No description provided for @ordersOwed.
  ///
  /// In en, this message translates to:
  /// **'{count} still owed'**
  String ordersOwed(int count);

  /// No description provided for @ordersCostSoFar.
  ///
  /// In en, this message translates to:
  /// **'{amount} so far'**
  String ordersCostSoFar(String amount);

  /// No description provided for @ordersStrandedNotice.
  ///
  /// In en, this message translates to:
  /// **'{runs} of {owed} owed runs cannot be queued: queue their plate once from the file.'**
  String ordersStrandedNotice(int runs, int owed);

  /// No description provided for @ordersStrandedPlate.
  ///
  /// In en, this message translates to:
  /// **'Queue this plate once from the file'**
  String get ordersStrandedPlate;

  /// No description provided for @ordersPlateProgress.
  ///
  /// In en, this message translates to:
  /// **'{completed} of {target}'**
  String ordersPlateProgress(int completed, int target);

  /// No description provided for @ordersWholeFile.
  ///
  /// In en, this message translates to:
  /// **'Whole file'**
  String get ordersWholeFile;

  /// No description provided for @ordersDispatchRemaining.
  ///
  /// In en, this message translates to:
  /// **'Queue owed ({count})'**
  String ordersDispatchRemaining(int count);

  /// No description provided for @ordersDispatchPlate.
  ///
  /// In en, this message translates to:
  /// **'Queue owed'**
  String get ordersDispatchPlate;

  /// No description provided for @ordersDispatched.
  ///
  /// In en, this message translates to:
  /// **'Queued the remaining runs of {name}'**
  String ordersDispatched(String name);

  /// No description provided for @ordersCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel order'**
  String get ordersCancel;

  /// No description provided for @ordersCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this order?'**
  String get ordersCancelTitle;

  /// No description provided for @ordersCancelBody.
  ///
  /// In en, this message translates to:
  /// **'Runs still waiting in the queue are cancelled, and the order stops asking for what it has not produced. A print that is already running keeps going.'**
  String get ordersCancelBody;

  /// No description provided for @ordersCancelled.
  ///
  /// In en, this message translates to:
  /// **'Order cancelled'**
  String get ordersCancelled;

  /// No description provided for @ordersUngroup.
  ///
  /// In en, this message translates to:
  /// **'Ungroup'**
  String get ordersUngroup;

  /// No description provided for @ordersUngroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Ungroup this batch?'**
  String get ordersUngroupTitle;

  /// No description provided for @ordersUngroupBody.
  ///
  /// In en, this message translates to:
  /// **'Its items stay in the queue as separate jobs.'**
  String get ordersUngroupBody;

  /// No description provided for @ordersUngroupOrderBody.
  ///
  /// In en, this message translates to:
  /// **'Its items stay in the queue as separate jobs. Once none of them is left in it, the order is deleted with its targets and progress; items of other users you may not change keep it alive.'**
  String get ordersUngroupOrderBody;

  /// No description provided for @ordersUngrouped.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing to ungroup} =1{1 item ungrouped} other{{count} items ungrouped}}'**
  String ordersUngrouped(int count);

  /// No description provided for @ordersErrStranded.
  ///
  /// In en, this message translates to:
  /// **'No queued or finished run of {plates} is left to copy settings from. Queue the plate once from the file, then queue the rest from here.'**
  String ordersErrStranded(String plates);

  /// No description provided for @ordersErrCancelled.
  ///
  /// In en, this message translates to:
  /// **'This order is cancelled.'**
  String get ordersErrCancelled;

  /// No description provided for @ordersErrGone.
  ///
  /// In en, this message translates to:
  /// **'This order no longer exists.'**
  String get ordersErrGone;

  /// No description provided for @queueInBatch.
  ///
  /// In en, this message translates to:
  /// **'Batch: {name}'**
  String queueInBatch(String name);

  /// No description provided for @orderEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit order'**
  String get orderEditTitle;

  /// No description provided for @orderEditSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get orderEditSave;

  /// No description provided for @orderEditName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get orderEditName;

  /// No description provided for @orderEditErrName.
  ///
  /// In en, this message translates to:
  /// **'The order needs a name.'**
  String get orderEditErrName;

  /// No description provided for @orderEditDue.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get orderEditDue;

  /// No description provided for @orderEditDueNone.
  ///
  /// In en, this message translates to:
  /// **'No due date'**
  String get orderEditDueNone;

  /// No description provided for @orderEditDueHint.
  ///
  /// In en, this message translates to:
  /// **'The server can change a due date but not remove it.'**
  String get orderEditDueHint;

  /// No description provided for @orderEditProject.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get orderEditProject;

  /// No description provided for @orderEditProjectNone.
  ///
  /// In en, this message translates to:
  /// **'No project'**
  String get orderEditProjectNone;

  /// No description provided for @orderEditProjectHint.
  ///
  /// In en, this message translates to:
  /// **'The server can move an order to another project but not take it out of one.'**
  String get orderEditProjectHint;

  /// No description provided for @orderEditNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get orderEditNotes;

  /// No description provided for @orderEditTargets.
  ///
  /// In en, this message translates to:
  /// **'Runs per plate'**
  String get orderEditTargets;

  /// No description provided for @orderEditTargetsHint.
  ///
  /// In en, this message translates to:
  /// **'Lowering a target does not cancel runs already queued; 0 marks a plate as not needed.'**
  String get orderEditTargetsHint;

  /// No description provided for @orderEditPlateDone.
  ///
  /// In en, this message translates to:
  /// **'Done so far: {count}'**
  String orderEditPlateDone(int count);

  /// No description provided for @orderEditSaved.
  ///
  /// In en, this message translates to:
  /// **'Order saved'**
  String get orderEditSaved;

  /// No description provided for @orderEditErrNothingAsked.
  ///
  /// In en, this message translates to:
  /// **'At least one plate needs a target above 0.'**
  String get orderEditErrNothingAsked;

  /// No description provided for @orderEditErrProject.
  ///
  /// In en, this message translates to:
  /// **'That project no longer exists.'**
  String get orderEditErrProject;

  /// No description provided for @ordersEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get ordersEdit;

  /// No description provided for @ordersReopen.
  ///
  /// In en, this message translates to:
  /// **'Reopen order'**
  String get ordersReopen;

  /// No description provided for @ordersReopened.
  ///
  /// In en, this message translates to:
  /// **'Order reopened'**
  String get ordersReopened;

  /// No description provided for @ordersGroup.
  ///
  /// In en, this message translates to:
  /// **'Group queue items'**
  String get ordersGroup;

  /// No description provided for @ordersGroupName.
  ///
  /// In en, this message translates to:
  /// **'Batch name'**
  String get ordersGroupName;

  /// No description provided for @ordersGroupHint.
  ///
  /// In en, this message translates to:
  /// **'Pick at least two waiting jobs that are not in a batch yet.'**
  String get ordersGroupHint;

  /// No description provided for @ordersGroupEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing to group: fewer than two waiting jobs are outside a batch.'**
  String get ordersGroupEmpty;

  /// No description provided for @ordersGroupConfirm.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get ordersGroupConfirm;

  /// No description provided for @ordersGrouped.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 job grouped as {name}} other{{count} jobs grouped as {name}}}'**
  String ordersGrouped(int count, String name);

  /// No description provided for @ordersPlateDispatched.
  ///
  /// In en, this message translates to:
  /// **'Queued the owed runs of {plate} ({name})'**
  String ordersPlateDispatched(String plate, String name);

  /// No description provided for @queueEditCopies.
  ///
  /// In en, this message translates to:
  /// **'Copies'**
  String get queueEditCopies;

  /// No description provided for @queueEditCopiesHint.
  ///
  /// In en, this message translates to:
  /// **'The copies are queued as one batch.'**
  String get queueEditCopiesHint;

  /// No description provided for @queueEditCopiesOrder.
  ///
  /// In en, this message translates to:
  /// **'This becomes an order: a failed copy can be queued again from Batch orders.'**
  String get queueEditCopiesOrder;

  /// No description provided for @ordersGroupedNone.
  ///
  /// In en, this message translates to:
  /// **'No job could be grouped.'**
  String get ordersGroupedNone;

  /// No description provided for @orderEditTargetLess.
  ///
  /// In en, this message translates to:
  /// **'One fewer run'**
  String get orderEditTargetLess;

  /// No description provided for @orderEditTargetMore.
  ///
  /// In en, this message translates to:
  /// **'One more run'**
  String get orderEditTargetMore;

  /// No description provided for @queueEditOrderRefused.
  ///
  /// In en, this message translates to:
  /// **'The order could not be made, so the copies were queued as a plain batch.'**
  String get queueEditOrderRefused;

  /// No description provided for @inventoryQuantityLess.
  ///
  /// In en, this message translates to:
  /// **'One spool fewer to add'**
  String get inventoryQuantityLess;

  /// No description provided for @inventoryQuantityMore.
  ///
  /// In en, this message translates to:
  /// **'One more spool to add'**
  String get inventoryQuantityMore;

  /// A print the user confirmed came out well (badge on an archive card, verdict line in the detail sheet)
  ///
  /// In en, this message translates to:
  /// **'Good part'**
  String get outcomeGoodPart;

  /// A print that finished on the printer but the user marked as scrap
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get outcomeRejected;

  /// A print that asked for an outcome verdict nobody has given yet; also the archive filter that shows only those
  ///
  /// In en, this message translates to:
  /// **'Awaiting verdict'**
  String get outcomeAwaiting;

  /// Detail sheet line for a completed print that has no outcome verdict and was never asked for one
  ///
  /// In en, this message translates to:
  /// **'No verdict recorded'**
  String get outcomeNotRecorded;

  /// How an outcome verdict was recorded: in the app (this one or the web UI)
  ///
  /// In en, this message translates to:
  /// **'Recorded in the app.'**
  String get outcomeSourceDialog;

  /// How an outcome verdict was recorded: a one-tap link from a push notification (Telegram, ntfy…)
  ///
  /// In en, this message translates to:
  /// **'Recorded with a one-tap link.'**
  String get outcomeSourceLink;

  /// How an outcome verdict was recorded: automatically counted as good when the build plate was marked clear
  ///
  /// In en, this message translates to:
  /// **'Recorded when the plate was cleared.'**
  String get outcomeSourcePlateClear;

  /// How an outcome verdict was recorded: from the printer card in the web UI
  ///
  /// In en, this message translates to:
  /// **'Recorded from the printer card.'**
  String get outcomeSourcePrinterCard;

  /// How an outcome verdict was recorded: by a script or integration through the server API
  ///
  /// In en, this message translates to:
  /// **'Recorded through the API.'**
  String get outcomeSourceApi;

  /// How an outcome verdict was recorded: with a reaction to the chat message
  ///
  /// In en, this message translates to:
  /// **'Recorded with a reaction in chat.'**
  String get outcomeSourceReaction;

  /// Heading of the sheet that asks for a finished print's outcome verdict
  ///
  /// In en, this message translates to:
  /// **'How did your print come out?'**
  String get outcomeTitle;

  /// Button: record the print as a good part
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get outcomeGood;

  /// Button: record the print as scrap (then asks for an optional reason)
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get outcomeReject;

  /// Button: close the outcome sheet without answering; the print keeps its 'awaiting verdict' badge
  ///
  /// In en, this message translates to:
  /// **'Ask me later'**
  String get outcomeLater;

  /// Button: remove the verdict a print already has, so it has none again
  ///
  /// In en, this message translates to:
  /// **'Clear verdict'**
  String get outcomeClear;

  /// Label of the dropdown for why a print was rejected
  ///
  /// In en, this message translates to:
  /// **'Reject reason (optional)'**
  String get outcomeRejectReason;

  /// Dropdown entry: reject without naming a reason
  ///
  /// In en, this message translates to:
  /// **'No reason'**
  String get outcomeNoReason;

  /// Button: save the reject with the chosen reason
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get outcomeSaveReject;

  /// Button: save the reject and open the print form to print the same file again
  ///
  /// In en, this message translates to:
  /// **'Print again'**
  String get outcomeRejectAndReprint;

  /// Confirmation after a print was recorded as a good part
  ///
  /// In en, this message translates to:
  /// **'Marked as good part'**
  String get outcomeSavedGood;

  /// Confirmation after a print was recorded as rejected
  ///
  /// In en, this message translates to:
  /// **'Marked as rejected'**
  String get outcomeSavedReject;

  /// Confirmation after a print's verdict was removed
  ///
  /// In en, this message translates to:
  /// **'Verdict removed'**
  String get outcomeCleared;

  /// Shown when the server answered but did not store the verdict (a server older than the feature)
  ///
  /// In en, this message translates to:
  /// **'The server did not store the verdict. Update the server to record print outcomes.'**
  String get outcomeUnsupported;

  /// Print form switch: ask how the print came out once it completes
  ///
  /// In en, this message translates to:
  /// **'Ask for outcome'**
  String get queueOptConfirmOutcome;

  /// Explains the ask-for-outcome switch in the print form
  ///
  /// In en, this message translates to:
  /// **'Ask whether the print came out well after it completes'**
  String get queueOptConfirmOutcomeDesc;

  /// Section header on the server's queue settings screen: asking how prints came out (#1898)
  ///
  /// In en, this message translates to:
  /// **'Print outcome'**
  String get queueSettingsOutcomeHeader;

  /// Server setting default_confirm_outcome: whether new jobs ask for their outcome by default
  ///
  /// In en, this message translates to:
  /// **'Ask for outcome on new prints'**
  String get queueSettingsOutcomeDefaultTitle;

  /// Explains default_confirm_outcome: where the print form's switch starts, and whether jobs queued without a form (bulk add, pipelines, webhook, virtual printer) ask
  ///
  /// In en, this message translates to:
  /// **'New jobs ask for their outcome by default — in the print form, where each job can still change it, and where there is no form, such as adding several files to the queue at once or a pipeline run.'**
  String get queueSettingsOutcomeDefaultDesc;

  /// Server setting confirm_outcome_external_prints: also ask about prints bambuddy did not start
  ///
  /// In en, this message translates to:
  /// **'Also ask about prints started elsewhere'**
  String get queueSettingsOutcomeExternalTitle;

  /// Explains confirm_outcome_external_prints
  ///
  /// In en, this message translates to:
  /// **'A print started on the printer, in Bambu Studio or in Bambu Handy that Bambuddy archives gets the outcome question too.'**
  String get queueSettingsOutcomeExternalDesc;

  /// Server setting confirm_default_good_on_plate_clear: an unanswered outcome counts as good once the plate is marked clear
  ///
  /// In en, this message translates to:
  /// **'Count an unanswered print as good once the plate is confirmed clear'**
  String get queueSettingsOutcomePlateClearTitle;

  /// Explains confirm_default_good_on_plate_clear
  ///
  /// In en, this message translates to:
  /// **'When someone confirms the plate is clear — or, with that confirmation off, when the next queued job is sent to this printer — a completed print still awaiting its verdict is recorded as a good part. A notification link opened after that only shows what was recorded.'**
  String get queueSettingsOutcomePlateClearDesc;

  /// Notification settings switch: the question asked when a print that opted in completes
  ///
  /// In en, this message translates to:
  /// **'Outcome question'**
  String get notifEvtOutcome;

  /// Explains the outcome-question notification switch
  ///
  /// In en, this message translates to:
  /// **'When a print that asks for its outcome completes — answer Good or Reject from the notification'**
  String get notifEvtOutcomeDesc;

  /// Notification settings switch: billing went wrong on a printer
  ///
  /// In en, this message translates to:
  /// **'Billing problems'**
  String get notifEvtBilling;

  /// Explains the billing-problems notification switch
  ///
  /// In en, this message translates to:
  /// **'When the server stops an unauthorized print or cannot charge a finished one'**
  String get notifEvtBillingDesc;

  /// Title of the notification for a print the billing kill switch stopped
  ///
  /// In en, this message translates to:
  /// **'Unauthorized print stopped'**
  String get notifBillingKillTitle;

  /// Body of that notification; {printer} is the printer's name, {filename} what it was printing
  ///
  /// In en, this message translates to:
  /// **'The billing kill switch stopped an unauthorized print on {printer}: {filename}'**
  String notifBillingKillBody(String printer, String filename);

  /// Title of the notification for a print the server could not charge
  ///
  /// In en, this message translates to:
  /// **'Billing failed'**
  String get notifBillingChargeTitle;

  /// Body of that notification; {printer} is the printer's name, {filename} what it printed
  ///
  /// In en, this message translates to:
  /// **'Billing failed for {filename} on {printer}. The budget reservation was kept; check the server logs.'**
  String notifBillingChargeBody(String printer, String filename);

  /// Stands in for the file name when the server did not send one; sits mid-sentence, lower case
  ///
  /// In en, this message translates to:
  /// **'unknown file'**
  String get notifBillingUnknownFile;

  /// Title of the notification asking how a finished print came out; {name} is the print's name
  ///
  /// In en, this message translates to:
  /// **'How did {name} come out?'**
  String outcomeNotifTitle(String name);

  /// Body of the outcome notification: what tapping it and its two buttons do
  ///
  /// In en, this message translates to:
  /// **'Answer here, or tap to see the finish photo first.'**
  String get outcomeNotifBody;

  /// Replaces the ask-for-outcome description on a reprint of an archive that already asks — the server keeps asking for every reprint of it, so the switch cannot turn it off
  ///
  /// In en, this message translates to:
  /// **'This print already asks for its outcome, and so does every reprint of it'**
  String get queueOptConfirmOutcomeSticky;

  /// Name of the always-on farm view for a phone or tablet on a stand; also the dashboard button's tooltip
  ///
  /// In en, this message translates to:
  /// **'Wall mode'**
  String get wallModeTitle;

  /// Tooltip of the button that leaves wall mode
  ///
  /// In en, this message translates to:
  /// **'Exit wall mode'**
  String get wallModeExit;

  /// Switch: hold the screen on while wall mode is open
  ///
  /// In en, this message translates to:
  /// **'Keep screen awake'**
  String get wallKeepAwakeTitle;

  /// Explains the keep-screen-awake switch in wall mode
  ///
  /// In en, this message translates to:
  /// **'The screen stays on while wall mode is open. Off lets the device\'s own screen timeout apply.'**
  String get wallKeepAwakeDesc;

  /// Header of the wall's side panel while it shows the printer farm's errors and queue
  ///
  /// In en, this message translates to:
  /// **'Farm'**
  String get wallPanelFarm;

  /// Header of the wall's side panel while it shows the wall settings; also the settings button's tooltip
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get wallPanelSettings;

  /// Tooltip of the button that expands the wall's side panel from its rail
  ///
  /// In en, this message translates to:
  /// **'Expand panel'**
  String get wallPanelExpand;

  /// Tooltip of the button that collapses the wall's side panel to a rail
  ///
  /// In en, this message translates to:
  /// **'Collapse panel'**
  String get wallPanelCollapse;

  /// Section header in the wall panel listing active printer faults across the farm
  ///
  /// In en, this message translates to:
  /// **'Errors'**
  String get wallErrorsTitle;

  /// Shown in the wall panel's errors section when no printer has an active fault
  ///
  /// In en, this message translates to:
  /// **'No active errors'**
  String get wallNoFaults;

  /// Screen-reader label for the queue count on the wall's collapsed rail
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 in the queue} other{{count} in the queue}}'**
  String wallQueueCount(int count);

  /// Marker on a wall tile whose live camera stream failed; the tile shows a snapshot refreshed every few seconds instead
  ///
  /// In en, this message translates to:
  /// **'Live paused'**
  String get wallLivePaused;

  /// Switch in the wall settings: stream each printer's camera behind its tile
  ///
  /// In en, this message translates to:
  /// **'Live camera'**
  String get wallLiveCameraTitle;

  /// Explains the wall's live camera switch
  ///
  /// In en, this message translates to:
  /// **'Off shows each printer\'s status only and opens no camera stream.'**
  String get wallLiveCameraDesc;

  /// Header over the list of printers the user can show or hide on the wall
  ///
  /// In en, this message translates to:
  /// **'Printers on the wall'**
  String get wallPrintersTitle;

  /// Shown in place of the wall's tiles when the server has printers but all are hidden on this device
  ///
  /// In en, this message translates to:
  /// **'Every printer is hidden from this wall — show them in the settings.'**
  String get wallAllHidden;

  /// Name of the single-printer touch screen: the dashboard menu entry and the printer picker's title
  ///
  /// In en, this message translates to:
  /// **'Controller'**
  String get controllerTitle;

  /// Tooltip of the controller's back button
  ///
  /// In en, this message translates to:
  /// **'Exit controller'**
  String get controllerExit;

  /// Tooltip of the printer name in the controller's top bar; opens the printer picker
  ///
  /// In en, this message translates to:
  /// **'Switch printer'**
  String get controllerSwitchPrinter;

  /// First tab of the controller: the camera or file preview, the job and the everyday controls
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get controllerTabOverview;

  /// Shown by the controller when the printer it was opened for is not in the server's list any more
  ///
  /// In en, this message translates to:
  /// **'This printer is no longer on the server.'**
  String get controllerPrinterGone;

  /// Badge on the controller's camera picture while the stream is live; capitals on purpose
  ///
  /// In en, this message translates to:
  /// **'LIVE'**
  String get controllerLiveBadge;

  /// Badge on the controller's picture when it shows the cover of the file being printed instead of the camera; capitals on purpose
  ///
  /// In en, this message translates to:
  /// **'FILE PREVIEW'**
  String get controllerPreviewBadge;

  /// Shown in place of the file preview when the printed file has no cover picture or it does not load
  ///
  /// In en, this message translates to:
  /// **'No preview'**
  String get controllerNoPreview;

  /// Label of the controller's smart plug switch, which powers the printer on and off
  ///
  /// In en, this message translates to:
  /// **'Power'**
  String get controllerPower;

  /// Controller tab with the nozzle, bed and chamber targets and the fans
  ///
  /// In en, this message translates to:
  /// **'Heat'**
  String get controllerTabHeat;

  /// Shown on the chamber card of a printer whose chamber can only be read, not heated
  ///
  /// In en, this message translates to:
  /// **'No chamber heater'**
  String get controllerNoChamberHeater;

  /// Line above the controller's Move tab while the printer is printing; every control on the tab is switched off and this says why
  ///
  /// In en, this message translates to:
  /// **'Axes are locked while a print is running'**
  String get controllerMoveLocked;

  /// Controller tab with the AMS units, their slots and the external spool
  ///
  /// In en, this message translates to:
  /// **'Filament'**
  String get controllerTabFilament;

  /// Controller tab with the server's file library: browse, upload and print a file on this printer
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get controllerTabFiles;

  /// Controller tab that holds the printer's prints: the file library, this printer's queue and its archive, chosen on a rail at its left
  ///
  /// In en, this message translates to:
  /// **'Prints'**
  String get controllerTabPrints;

  /// Header of the controller's Queue view: how many jobs this printer's queue holds
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No jobs} =1{1 job} other{{count} jobs}}'**
  String controllerQueueCount(int count);

  /// The controller's Queue view when nothing is queued for this printer, neither pinned to it nor for any printer of its model
  ///
  /// In en, this message translates to:
  /// **'No jobs wait for this printer'**
  String get controllerQueueEmpty;

  /// Why Start is off in a queued job's dialog in the controller: the job has printer alternatives, so the server picks the printer when it dispatches
  ///
  /// In en, this message translates to:
  /// **'This job has printer alternatives and starts on the first free one.'**
  String get controllerQueueCrossModel;

  /// Why Start is off in a queued job's dialog in the controller: the account may not start this job
  ///
  /// In en, this message translates to:
  /// **'Your account cannot start this job.'**
  String get controllerQueueNoStart;

  /// The controller's Archive view when this printer has no archived print
  ///
  /// In en, this message translates to:
  /// **'Nothing printed on this printer yet'**
  String get controllerArchiveEmpty;

  /// At the end of the controller's Archive view while the next page of older prints is fetched
  ///
  /// In en, this message translates to:
  /// **'Loading older prints…'**
  String get controllerArchiveLoadingMore;

  /// Chip on a file tile in the controller's Files tab: the file is a model, not sliced G-code, so it cannot be printed as it is
  ///
  /// In en, this message translates to:
  /// **'Not sliced'**
  String get controllerFileNotSliced;

  /// Line in the file dialog of the controller's Files tab, why Print is disabled: the file is a model, not sliced G-code
  ///
  /// In en, this message translates to:
  /// **'Only sliced files can be printed.'**
  String get controllerFileReasonNotSliced;

  /// Line in the file dialog of the controller's Files tab, why Print is disabled: the file was sliced for a printer model this printer cannot take
  ///
  /// In en, this message translates to:
  /// **'Sliced for {model}. This printer cannot take it.'**
  String controllerFileReasonModel(String model);

  /// Tooltip of the disabled upload button in the controller's Files tab: the open folder is external or refuses writes
  ///
  /// In en, this message translates to:
  /// **'This folder is read-only.'**
  String get controllerFilesReadOnly;

  /// Title of the controller's print screen, opened from a file of the Files tab
  ///
  /// In en, this message translates to:
  /// **'Print setup'**
  String get controllerPrintTitle;

  /// Segment of the controller's print screen: start the job next, when the printer is free
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get controllerPrintNow;

  /// Main button of the controller's print screen while the job is set to start next
  ///
  /// In en, this message translates to:
  /// **'Print now'**
  String get controllerPrintNowAction;

  /// Line above the filament list of the controller's print screen while no slot was picked by hand; the placeholder is the printer's name
  ///
  /// In en, this message translates to:
  /// **'Auto-matched to {printer}'**
  String controllerPrintAutoMatched(String printer);

  /// Line above the filament list of the controller's print screen once slots were picked by hand
  ///
  /// In en, this message translates to:
  /// **'Manual mapping'**
  String get controllerPrintManualMapping;

  /// Button that drops the hand-picked slots of the controller's print screen and matches the filament automatically again
  ///
  /// In en, this message translates to:
  /// **'Reset to auto'**
  String get controllerPrintResetMapping;

  /// Shown for a filament of the file that no slot of the printer can supply
  ///
  /// In en, this message translates to:
  /// **'Not loaded'**
  String get controllerPrintNotLoaded;

  /// Warning on the controller's print screen: filaments of the file that no loaded slot matches
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 filament has no matching slot} other{{count} filaments have no matching slot}}'**
  String controllerPrintUnmapped(int count);

  /// Line on the controller's print screen while the printer is printing
  ///
  /// In en, this message translates to:
  /// **'The printer is busy. The job starts when it is free.'**
  String get controllerPrintBusy;

  /// Line on the controller's print screen while the printer cannot be reached
  ///
  /// In en, this message translates to:
  /// **'The printer is offline. The job waits until it is back.'**
  String get controllerPrintOffline;

  /// Title of the first card of the controller's print screen: the file, its plate and the number of copies
  ///
  /// In en, this message translates to:
  /// **'Job'**
  String get controllerPrintJob;

  /// Title of the card with the print options (calibrations, timelapse, the start time) on the controller's print screen
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get controllerPrintOptions;

  /// Button of the print screen's options card that opens the rest of the print options
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get controllerPrintMore;

  /// Title of the dialog with the print options the print screen does not show: cost center, calibrations, preheat and the queue switches
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get controllerPrintMoreTitle;

  /// Line under the filament list of the controller's print screen while billing is on; the placeholder is the center the job is booked to
  ///
  /// In en, this message translates to:
  /// **'Cost center: {name}'**
  String controllerPrintCostCenter(String name);

  /// Line on the controller's print screen: billing is on and this account may book to no active cost center
  ///
  /// In en, this message translates to:
  /// **'No cost center to print on'**
  String get controllerPrintNoCostCenter;

  /// Line on the controller's print screen: billing is on and this session may not list its cost centers
  ///
  /// In en, this message translates to:
  /// **'Cost centers can\'t be read with this login'**
  String get controllerPrintCostCentersRefused;

  /// Label of the chamber temperature stepper in the controller's print options
  ///
  /// In en, this message translates to:
  /// **'Chamber target'**
  String get controllerPrintChamber;

  /// Line on the controller's print screen when the file was sliced for a model this printer cannot take
  ///
  /// In en, this message translates to:
  /// **'Sliced for {model}; this printer is a {printer}.'**
  String controllerPrintWrongModel(String model, String printer);

  /// No description provided for @controllerExtruder.
  ///
  /// In en, this message translates to:
  /// **'Extruder'**
  String get controllerExtruder;

  /// Tooltip of the pencil on a controller slot card; opens the slot sheet (spool, configuration)
  ///
  /// In en, this message translates to:
  /// **'Edit slot'**
  String get controllerEditSlot;

  /// Line on the controller's screen saver: the first touch only wakes the screen
  ///
  /// In en, this message translates to:
  /// **'Touch to wake'**
  String get controllerTouchToWake;

  /// Title of the fault view the controller opens on its own when a fault has paused the print
  ///
  /// In en, this message translates to:
  /// **'Print paused'**
  String get controllerPrintPaused;

  /// No description provided for @controllerTabSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get controllerTabSettings;

  /// No description provided for @controllerSaverTitle.
  ///
  /// In en, this message translates to:
  /// **'Screen saver'**
  String get controllerSaverTitle;

  /// Label above the idle-time choices of the controller's screen saver (1, 2, 5, 10, 15 minutes, Never)
  ///
  /// In en, this message translates to:
  /// **'Starts after'**
  String get controllerSaverAfter;

  /// No description provided for @controllerSaverNever.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get controllerSaverNever;

  /// No description provided for @controllerSaverNeverTitle.
  ///
  /// In en, this message translates to:
  /// **'Never dim the screen?'**
  String get controllerSaverNeverTitle;

  /// Shown before the screen saver is turned off for good: the burn-in risk the user has to accept
  ///
  /// In en, this message translates to:
  /// **'An image that never moves can burn into the screen, OLED panels above all. Turn the saver off only if you accept that risk.'**
  String get controllerSaverNeverBody;

  /// No description provided for @controllerSaverNeverConfirm.
  ///
  /// In en, this message translates to:
  /// **'Turn it off'**
  String get controllerSaverNeverConfirm;

  /// No description provided for @controllerSaverBrightness.
  ///
  /// In en, this message translates to:
  /// **'Brightness'**
  String get controllerSaverBrightness;

  /// What the brightness slider of the controller's screen saver changes
  ///
  /// In en, this message translates to:
  /// **'Screen brightness while the saver is up'**
  String get controllerSaverBrightnessHint;

  /// No description provided for @controllerWakeOnWarnings.
  ///
  /// In en, this message translates to:
  /// **'Wake on warnings'**
  String get controllerWakeOnWarnings;

  /// No description provided for @controllerWakeOnWarningsHint.
  ///
  /// In en, this message translates to:
  /// **'Faults that pause the print always wake it.'**
  String get controllerWakeOnWarningsHint;

  /// No description provided for @controllerSaverPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get controllerSaverPreview;

  /// No description provided for @controllerDisplayTitle.
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get controllerDisplayTitle;

  /// No description provided for @controllerKeepAwakeHint.
  ///
  /// In en, this message translates to:
  /// **'The phone won\'t turn the screen off. The saver still works.'**
  String get controllerKeepAwakeHint;

  /// No description provided for @controllerLiveCameraHint.
  ///
  /// In en, this message translates to:
  /// **'Off shows the file preview.'**
  String get controllerLiveCameraHint;

  /// No description provided for @controllerKeepAwake.
  ///
  /// In en, this message translates to:
  /// **'Screen always on'**
  String get controllerKeepAwake;

  /// Line under the Screen always on switch while it is off: the saver's settings are disabled, and this says why
  ///
  /// In en, this message translates to:
  /// **'Without this, the saver is off.'**
  String get controllerSaverNeedsAwake;

  /// No description provided for @inventorySuppliersTitle.
  ///
  /// In en, this message translates to:
  /// **'Suppliers'**
  String get inventorySuppliersTitle;

  /// No description provided for @inventorySuppliersHint.
  ///
  /// In en, this message translates to:
  /// **'Suppliers are where you buy filament, not the brand that made it. Assign them to a spool in its form; one still assigned to a spool can\'t be deleted.'**
  String get inventorySuppliersHint;

  /// No description provided for @inventorySuppliersEmpty.
  ///
  /// In en, this message translates to:
  /// **'No suppliers yet'**
  String get inventorySuppliersEmpty;

  /// No description provided for @inventorySuppliersLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the suppliers'**
  String get inventorySuppliersLoadFailed;

  /// Button next to the supplier list's title that opens an empty supplier form.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get inventorySupplierAdd;

  /// No description provided for @inventorySupplierNew.
  ///
  /// In en, this message translates to:
  /// **'New supplier'**
  String get inventorySupplierNew;

  /// No description provided for @inventorySupplierEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit supplier'**
  String get inventorySupplierEdit;

  /// No description provided for @inventorySupplierFieldName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get inventorySupplierFieldName;

  /// No description provided for @inventorySupplierFieldWebsite.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get inventorySupplierFieldWebsite;

  /// The user's own customer number at this supplier, not the supplier's id.
  ///
  /// In en, this message translates to:
  /// **'Your customer number'**
  String get inventorySupplierFieldCustomerNumber;

  /// No description provided for @inventorySupplierCustomerNumberValue.
  ///
  /// In en, this message translates to:
  /// **'Customer no. {number}'**
  String inventorySupplierCustomerNumberValue(String number);

  /// The server joins supplier names with ';' in its CSV export and refuses a name containing one.
  ///
  /// In en, this message translates to:
  /// **'A name can\'t contain a semicolon'**
  String get inventorySupplierNameSeparator;

  /// No description provided for @inventorySupplierNameTaken.
  ///
  /// In en, this message translates to:
  /// **'A supplier with this name already exists'**
  String get inventorySupplierNameTaken;

  /// No description provided for @inventorySupplierSaved.
  ///
  /// In en, this message translates to:
  /// **'Supplier saved'**
  String get inventorySupplierSaved;

  /// No description provided for @inventorySupplierDeleted.
  ///
  /// In en, this message translates to:
  /// **'Supplier deleted'**
  String get inventorySupplierDeleted;

  /// No description provided for @inventorySupplierDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String inventorySupplierDeleteTitle(String name);

  /// No description provided for @inventorySupplierDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'It\'s removed from the list of suppliers.'**
  String get inventorySupplierDeleteBody;

  /// No description provided for @inventorySupplierInUse.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Assigned to 1 spool — remove it from that spool first} other{Assigned to {count} spools — remove it from those spools first}}'**
  String inventorySupplierInUse(int count);

  /// The server refused a delete because a spool was given this supplier after the list was loaded.
  ///
  /// In en, this message translates to:
  /// **'Still assigned to a spool — remove it there first'**
  String get inventorySupplierInUseUnknown;

  /// Marks the one supplier a spool was actually bought from; the others are alternative sources. Agrees with 'spool'.
  ///
  /// In en, this message translates to:
  /// **'Bought here'**
  String get inventorySupplierBoughtHere;

  /// The supplier's own article number for the product.
  ///
  /// In en, this message translates to:
  /// **'Art. no. {number}'**
  String inventorySupplierArticleValue(String number);

  /// A price per kg quoted at this supplier, for comparing sources. Not what the spool cost.
  ///
  /// In en, this message translates to:
  /// **'quoted {price}/kg'**
  String inventorySupplierQuotedPrice(String price);

  /// No description provided for @inventorySupplierLinksHint.
  ///
  /// In en, this message translates to:
  /// **'Where this product can be bought. Mark the one you bought this spool from.'**
  String get inventorySupplierLinksHint;

  /// No description provided for @inventoryBulkSupplierLinksHint.
  ///
  /// In en, this message translates to:
  /// **'Added to every selected spool; the suppliers a spool already has stay. “Bought here” replaces its current purchase source.'**
  String get inventoryBulkSupplierLinksHint;

  /// Opens a picker to assign a supplier to the spool being edited.
  ///
  /// In en, this message translates to:
  /// **'Add supplier'**
  String get inventorySupplierAssign;

  /// No description provided for @inventorySupplierUnassign.
  ///
  /// In en, this message translates to:
  /// **'Remove from this spool'**
  String get inventorySupplierUnassign;

  /// The supplier's own article number for the product.
  ///
  /// In en, this message translates to:
  /// **'Article no.'**
  String get inventorySupplierFieldArticle;

  /// Price per kg at this supplier, for comparing sources; the spool's own cost per kg stays what prints are charged at.
  ///
  /// In en, this message translates to:
  /// **'Quoted price/kg'**
  String get inventorySupplierFieldQuotedPrice;

  /// No description provided for @inventorySupplierNoneLeft.
  ///
  /// In en, this message translates to:
  /// **'Every supplier is already on this spool'**
  String get inventorySupplierNoneLeft;

  /// No description provided for @statsBySupplier.
  ///
  /// In en, this message translates to:
  /// **'By supplier'**
  String get statsBySupplier;

  /// No description provided for @statsBySupplierHint.
  ///
  /// In en, this message translates to:
  /// **'Filament used from spools bought at each supplier, and what it cost. Stock counts active spools and ignores the date range.'**
  String get statsBySupplierHint;

  /// No description provided for @statsBySupplierFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the supplier figures'**
  String get statsBySupplierFailed;

  /// No description provided for @statsByMaterialNumber.
  ///
  /// In en, this message translates to:
  /// **'By material number'**
  String get statsByMaterialNumber;

  /// No description provided for @statsByMaterialNumberHint.
  ///
  /// In en, this message translates to:
  /// **'Filament used from spools sharing each material number, and what it cost. Stock counts active spools and ignores the date range.'**
  String get statsByMaterialNumberHint;

  /// No description provided for @statsByMaterialNumberFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the material number figures'**
  String get statsByMaterialNumberFailed;

  /// Line under one supplier's bar. {spools} is already a counted phrase such as '2 spools'; {remaining} is a weight with its unit.
  ///
  /// In en, this message translates to:
  /// **'{spools} · {remaining} in stock · cost {cost}'**
  String statsSupplierDetail(String spools, String remaining, String cost);

  /// No description provided for @inventoryDetailSlot.
  ///
  /// In en, this message translates to:
  /// **'Slot'**
  String get inventoryDetailSlot;

  /// Value of the detail sheet's Slot row when the spool is in no AMS slot or external holder. Agrees with 'spool'.
  ///
  /// In en, this message translates to:
  /// **'Not loaded'**
  String get inventoryDetailNotLoaded;

  /// No description provided for @inventoryDetailConsumedSinceReset.
  ///
  /// In en, this message translates to:
  /// **'Consumed since reset'**
  String get inventoryDetailConsumedSinceReset;

  /// Label of the spool detail sheet's row with the date of the last drying, followed by the temperature and hours of that run. Also the name of the sort that orders spools by that date.
  ///
  /// In en, this message translates to:
  /// **'Last dried'**
  String get inventoryLastDried;

  /// Button in the spool form that sets the last-dried date to the present moment.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get inventoryLastDriedNow;

  /// No description provided for @inventoryLastDriedHelp.
  ///
  /// In en, this message translates to:
  /// **'Filled in after an AMS drying. Set it by hand for a spool dried elsewhere.'**
  String get inventoryLastDriedHelp;

  /// Link under a supplier to its archived spools; sits next to the active count ('2 spools'), so the noun is left out. Agrees with 'spool'.
  ///
  /// In en, this message translates to:
  /// **'{count} archived'**
  String inventorySupplierArchivedCount(int count);

  /// A moment ago, in a list of past events.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get timeJustNow;

  /// Within a minute from now.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get timeNow;

  /// Short relative time in the past.
  ///
  /// In en, this message translates to:
  /// **'{count} min ago'**
  String timeMinutesAgo(int count);

  /// Short relative time in the future.
  ///
  /// In en, this message translates to:
  /// **'in {count} min'**
  String timeInMinutes(int count);

  /// Short relative time in the past.
  ///
  /// In en, this message translates to:
  /// **'{count} h ago'**
  String timeHoursAgo(int count);

  /// Short relative time in the future.
  ///
  /// In en, this message translates to:
  /// **'in {count} h'**
  String timeInHours(int count);

  /// Short relative time in the past.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day ago} other{{count} days ago}}'**
  String timeDaysAgo(int count);

  /// Short relative time in the future.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{in 1 day} other{in {count} days}}'**
  String timeInDays(int count);

  /// Tab and heading of finished, failed, skipped and cancelled queue items.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get queueHistory;

  /// How many items a list holds.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String queueItemCount(int count);

  /// Empty queue history.
  ///
  /// In en, this message translates to:
  /// **'No history yet. Completed, cancelled and failed prints will appear here.'**
  String get queueHistoryEmpty;

  /// Button under the queue history that shows the next page of items.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get queueHistoryShowMore;

  /// Under the queue history: how many items are on screen out of all of them.
  ///
  /// In en, this message translates to:
  /// **'Showing {shown} of {total}'**
  String queueHistoryShowing(int shown, int total);

  /// Menu that orders the queue history.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get queueHistorySort;

  /// Order the queue history by when each item finished.
  ///
  /// In en, this message translates to:
  /// **'By date'**
  String get queueHistorySortDate;

  /// Order the queue history by file name.
  ///
  /// In en, this message translates to:
  /// **'By name'**
  String get queueHistorySortName;

  /// Order the queue history by printer name.
  ///
  /// In en, this message translates to:
  /// **'By printer'**
  String get queueHistorySortPrinter;

  /// Queue history order: newest first.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get queueHistoryNewestFirst;

  /// Queue history order: oldest first.
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get queueHistoryOldestFirst;

  /// Button that removes every item from the queue history.
  ///
  /// In en, this message translates to:
  /// **'Clear history'**
  String get queueHistoryClear;

  /// Title of the confirmation before clearing the queue history.
  ///
  /// In en, this message translates to:
  /// **'Clear history'**
  String get queueHistoryClearTitle;

  /// Confirmation before clearing the queue history.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Remove 1 item from the history?} other{Remove all {count} items from the history?}}'**
  String queueHistoryClearMessage(int count);

  /// After clearing the queue history.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Cleared 1 history item.} other{Cleared {count} history items.}}'**
  String queueHistoryCleared(int count);

  /// After clearing the queue history: items the server kept because a batch order can still re-queue its plate from them.
  ///
  /// In en, this message translates to:
  /// **'Kept {kept} that batch orders still need.'**
  String queueHistoryKeptForOrders(int kept);

  /// Clearing the queue history failed.
  ///
  /// In en, this message translates to:
  /// **'Could not clear the history.'**
  String get queueHistoryClearFailed;

  /// Why clearing the queue history is unavailable.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to clear all history'**
  String get queueHistoryNoClear;

  /// Button on a queue history item that queues the same file again.
  ///
  /// In en, this message translates to:
  /// **'Re-queue'**
  String get queueHistoryRequeue;

  /// Why re-queueing is unavailable.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to re-queue items'**
  String get queueHistoryNoRequeue;

  /// Button on a queue history item that removes it.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get queueHistoryRemove;

  /// Why removing a queue history item is unavailable.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to remove this queue item'**
  String get queueHistoryNoRemove;

  /// Title of the confirmation before removing one queue history item.
  ///
  /// In en, this message translates to:
  /// **'Remove from history'**
  String get queueHistoryRemoveTitle;

  /// Confirmation before removing one queue history item. {name} is the file name.
  ///
  /// In en, this message translates to:
  /// **'Remove “{name}” from the queue history?'**
  String queueHistoryRemoveMessage(String name);

  /// Who put a queue item in the queue.
  ///
  /// In en, this message translates to:
  /// **'Added by {name}'**
  String queueHistoryAddedBy(String name);

  /// Name of a batch of queue items that has none of its own.
  ///
  /// In en, this message translates to:
  /// **'Batch'**
  String get queueHistoryBatch;

  /// After removing one queue history item.
  ///
  /// In en, this message translates to:
  /// **'Queue item removed'**
  String get queueHistoryRemoved;

  /// After removing a queue history item the server kept, cancelled, because its batch order can only re-queue the plate from it.
  ///
  /// In en, this message translates to:
  /// **'Cancelled instead of removed: this is the only run its batch order can re-queue this plate from'**
  String get queueHistoryKeptForOrder;

  /// In place of the server refusal on a start, or a bulk add, of a job without a cost center, and where the app cannot choose one.
  ///
  /// In en, this message translates to:
  /// **'Billing is on for this server, so every print job needs a cost center, which this action cannot set. Open the job in the app to choose one, or use Bambuddy in a browser.'**
  String get queueBillingUseWeb;

  /// Drawer entry for the finance screen.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get financeMenu;

  /// Title of the finance screen.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get financeTitle;

  /// Label above the user's account balance.
  ///
  /// In en, this message translates to:
  /// **'Personal account balance'**
  String get financeBalance;

  /// Heading of the list of the user's cost centers.
  ///
  /// In en, this message translates to:
  /// **'My cost centers'**
  String get financeMyCostCenters;

  /// Shown when the user has no cost centers.
  ///
  /// In en, this message translates to:
  /// **'No cost centers found.'**
  String get financeNoCostCenters;

  /// A cost center's account balance, on its card.
  ///
  /// In en, this message translates to:
  /// **'Account balance: {amount}'**
  String financeAccountBalance(String amount);

  /// A cost center card with no budget limit.
  ///
  /// In en, this message translates to:
  /// **'Unlimited'**
  String get financeUnlimited;

  /// Names the kind of budget a cost center has.
  ///
  /// In en, this message translates to:
  /// **'Monthly budget'**
  String get financeBudgetMonthly;

  /// Names the kind of budget a cost center has.
  ///
  /// In en, this message translates to:
  /// **'Total budget'**
  String get financeBudgetTotal;

  /// Names the kind of budget a cost center has.
  ///
  /// In en, this message translates to:
  /// **'No budget'**
  String get financeBudgetNone;

  /// Heading of the ledger.
  ///
  /// In en, this message translates to:
  /// **'Recent transactions'**
  String get financeRecentTransactions;

  /// Label of the ledger's type filter.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get financeType;

  /// The ledger type filter with nothing chosen.
  ///
  /// In en, this message translates to:
  /// **'All types'**
  String get financeAllTypes;

  /// Label of the ledger's cost center filter.
  ///
  /// In en, this message translates to:
  /// **'Cost center'**
  String get financeCostCenter;

  /// The ledger cost center filter with nothing chosen.
  ///
  /// In en, this message translates to:
  /// **'All cost centers'**
  String get financeAllCostCenters;

  /// A ledger row: the cost of a print.
  ///
  /// In en, this message translates to:
  /// **'Print charge'**
  String get financeTypePrintCharge;

  /// A ledger row: money added.
  ///
  /// In en, this message translates to:
  /// **'Deposit'**
  String get financeTypeDeposit;

  /// A ledger row: money taken out.
  ///
  /// In en, this message translates to:
  /// **'Withdrawal'**
  String get financeTypeWithdraw;

  /// A ledger row: a manual correction.
  ///
  /// In en, this message translates to:
  /// **'Adjustment'**
  String get financeTypeAdjustment;

  /// Shown when the ledger is empty.
  ///
  /// In en, this message translates to:
  /// **'No transactions available.'**
  String get financeNoTransactions;

  /// Shown when the filters leave no ledger row.
  ///
  /// In en, this message translates to:
  /// **'No transactions match the selected filters.'**
  String get financeNoTransactionsForFilter;

  /// On a ledger row: the balance once it was applied.
  ///
  /// In en, this message translates to:
  /// **'Balance after: {amount}'**
  String financeBalanceAfter(String amount);

  /// Badge on a print charge for a print that was aborted.
  ///
  /// In en, this message translates to:
  /// **'Aborted'**
  String get financePartialAborted;

  /// Badge on a print charge for a print that failed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get financePartialFailed;

  /// Badge on a print charge for a print that was cancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get financePartialCancelled;

  /// Button that fetches the next page of the ledger.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get financeLoadMore;

  /// How many ledger rows are loaded of how many there are.
  ///
  /// In en, this message translates to:
  /// **'{shown} of {total}'**
  String financeShowing(int shown, int total);

  /// Shown in place of a part of the finance screen that could not be read.
  ///
  /// In en, this message translates to:
  /// **'Could not load your finances.'**
  String get financeLoadFailed;

  /// Button that books a manual print charge.
  ///
  /// In en, this message translates to:
  /// **'Add charge'**
  String get financeAddCharge;

  /// Short label of the button that opens the new cost center form.
  ///
  /// In en, this message translates to:
  /// **'New center'**
  String get financeButtonNewCenter;

  /// Short label of the button that opens the wallet adjustment form.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get financeButtonWallet;

  /// Short label of the button that opens the manual print charge form.
  ///
  /// In en, this message translates to:
  /// **'Manual print'**
  String get financeButtonManualPrint;

  /// Button and title: charge a print the server never saw.
  ///
  /// In en, this message translates to:
  /// **'Add manual print'**
  String get financeAddManualPrint;

  /// Button that adds a user to a cost center.
  ///
  /// In en, this message translates to:
  /// **'Add member'**
  String get financeAddMember;

  /// Button and title: deposit to or withdraw from a user's wallet.
  ///
  /// In en, this message translates to:
  /// **'Adjust wallet'**
  String get financeAdjustWallet;

  /// The administrator's side of the finance screen.
  ///
  /// In en, this message translates to:
  /// **'Admin view'**
  String get financeAdminView;

  /// Label of an amount field.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get financeAmount;

  /// Field error: the amount is not a number, or is negative where it may not be.
  ///
  /// In en, this message translates to:
  /// **'Amount must be a valid number'**
  String get financeAmountInvalid;

  /// Field error: a deposit or withdrawal of nothing.
  ///
  /// In en, this message translates to:
  /// **'Amount must be greater than zero'**
  String get financeAmountPositive;

  /// Button that applies a wallet adjustment.
  ///
  /// In en, this message translates to:
  /// **'Apply adjustment'**
  String get financeApplyAdjustment;

  /// Label of the select for a cost center's kind of budget.
  ///
  /// In en, this message translates to:
  /// **'Budget type'**
  String get financeBudgetType;

  /// Beside a member's switch: may they book prints to the center.
  ///
  /// In en, this message translates to:
  /// **'Can print'**
  String get financeCanPrint;

  /// Question before a cost center is deleted.
  ///
  /// In en, this message translates to:
  /// **'Delete cost center “{name}”?'**
  String financeConfirmDeleteCostCenter(String name);

  /// Snack after a cost center was created.
  ///
  /// In en, this message translates to:
  /// **'Cost center created'**
  String get financeCostCenterCreated;

  /// Snack after a cost center was deleted.
  ///
  /// In en, this message translates to:
  /// **'Cost center deleted'**
  String get financeCostCenterDeleted;

  /// Label of the cost center name field.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get financeCostCenterName;

  /// Field error: no name given.
  ///
  /// In en, this message translates to:
  /// **'Cost center name is required'**
  String get financeCostCenterNameRequired;

  /// Field error: no cost center chosen.
  ///
  /// In en, this message translates to:
  /// **'Please select a cost center'**
  String get financeCostCenterRequired;

  /// Heading of the administrator's list of every cost center.
  ///
  /// In en, this message translates to:
  /// **'Cost centers'**
  String get financeCostCenters;

  /// Snack after a cost center was changed.
  ///
  /// In en, this message translates to:
  /// **'Cost center updated'**
  String get financeCostCenterUpdated;

  /// Button that creates a cost center.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get financeCreate;

  /// Button and title: create a shared cost center.
  ///
  /// In en, this message translates to:
  /// **'Create cost center'**
  String get financeCreateCostCenter;

  /// Menu entry and button: delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get financeDelete;

  /// The server refused to delete a cost center that queued jobs still hold budget on.
  ///
  /// In en, this message translates to:
  /// **'This cost center cannot be deleted while queued jobs still hold part of its budget.'**
  String get financeDeleteBlockedReservations;

  /// The server refused to delete a cost center that ledger rows still name.
  ///
  /// In en, this message translates to:
  /// **'This cost center cannot be deleted while transactions refer to it.'**
  String get financeDeleteBlockedTransactions;

  /// Title of the confirmation before a cost center is deleted.
  ///
  /// In en, this message translates to:
  /// **'Delete cost center'**
  String get financeDeleteCostCenter;

  /// Title of the confirmation before a ledger row is deleted.
  ///
  /// In en, this message translates to:
  /// **'Delete transaction'**
  String get financeDeleteTransaction;

  /// Question before a ledger row is deleted; the web's own sentence.
  ///
  /// In en, this message translates to:
  /// **'Delete this transaction? Balances will be recalculated automatically.'**
  String get financeDeleteTransactionConfirm;

  /// Menu entry and dialog title for the administrator's repair of the wallet ledger's running balances (the web's Settings button)
  ///
  /// In en, this message translates to:
  /// **'Rebuild wallet ledger'**
  String get financeRebuildLedger;

  /// Question before the ledger rebuild; the web's own warning
  ///
  /// In en, this message translates to:
  /// **'This rebuilds the running balances of the wallet ledger to repair historical values. Run it only if you know what you are doing.'**
  String get financeRebuildLedgerConfirm;

  /// Confirm button of the ledger rebuild dialog
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get financeRebuildLedgerRun;

  /// Shown once the server has rebuilt the ledger
  ///
  /// In en, this message translates to:
  /// **'Wallet ledger rebuilt'**
  String get financeLedgerRebuilt;

  /// Snack after a deposit.
  ///
  /// In en, this message translates to:
  /// **'Deposit successful'**
  String get financeDepositDone;

  /// Label of an optional description field.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get financeDescription;

  /// Menu entry: edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get financeEdit;

  /// Title of the cost center edit sheet.
  ///
  /// In en, this message translates to:
  /// **'Edit cost center'**
  String get financeEditCostCenter;

  /// Title of the ledger row edit sheet.
  ///
  /// In en, this message translates to:
  /// **'Edit transaction'**
  String get financeEditTransaction;

  /// Caption of the members sheet of a cost center.
  ///
  /// In en, this message translates to:
  /// **'Manage cost center members'**
  String get financeManageMembers;

  /// Snack after a manual print charge.
  ///
  /// In en, this message translates to:
  /// **'Manual print charge added and ledger recalculated'**
  String get financeManualPrintDone;

  /// Label of the switch for a member about to be added.
  ///
  /// In en, this message translates to:
  /// **'Member can print'**
  String get financeMemberCanPrint;

  /// Under that switch.
  ///
  /// In en, this message translates to:
  /// **'Without it the member sees the cost center but cannot book prints to it.'**
  String get financeMemberCanPrintHint;

  /// Snack after a member was removed.
  ///
  /// In en, this message translates to:
  /// **'Member removed'**
  String get financeMemberRemoved;

  /// Menu entry that opens a cost center's members.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get financeMembers;

  /// Snack after a member was added.
  ///
  /// In en, this message translates to:
  /// **'Member saved'**
  String get financeMemberSaved;

  /// The any-row of the cost center select: none.
  ///
  /// In en, this message translates to:
  /// **'No cost center'**
  String get financeNoCostCenter;

  /// Snack: no user was chosen to add as a member.
  ///
  /// In en, this message translates to:
  /// **'No eligible users available'**
  String get financeNoEligibleUsers;

  /// Shown on a cost center with no members.
  ///
  /// In en, this message translates to:
  /// **'No members assigned.'**
  String get financeNoMembers;

  /// The user's own side of the finance screen.
  ///
  /// In en, this message translates to:
  /// **'Personal view'**
  String get financePersonalView;

  /// On the edit sheet of a personal cost center.
  ///
  /// In en, this message translates to:
  /// **'A personal cost center keeps its name; only its budget can change. Set it to 0 to stop it printing.'**
  String get financePrivateBudgetOnly;

  /// Tooltip of the button that removes a member.
  ///
  /// In en, this message translates to:
  /// **'Remove member'**
  String get financeRemoveMember;

  /// Button that saves an edit.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get financeSave;

  /// A ledger row whose user was deleted, or a print on a server with auth off that never had one.
  ///
  /// In en, this message translates to:
  /// **'No user'**
  String get financeNoUser;

  /// The owner line of a private cost center whose owner was deleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted user'**
  String get financeDeletedUser;

  /// A shared cost center's owner line.
  ///
  /// In en, this message translates to:
  /// **'Shared'**
  String get financeShared;

  /// Snack after a ledger row was deleted.
  ///
  /// In en, this message translates to:
  /// **'Transaction deleted'**
  String get financeTransactionDeleted;

  /// Snack after a ledger row was changed.
  ///
  /// In en, this message translates to:
  /// **'Transaction updated and ledger recalculated'**
  String get financeTransactionEdited;

  /// Heading of the administrator's ledger of every user.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get financeTransactions;

  /// Label of a user select.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get financeUser;

  /// Field error: no user chosen.
  ///
  /// In en, this message translates to:
  /// **'Please select a user'**
  String get financeUserRequired;

  /// A user the app has no name for.
  ///
  /// In en, this message translates to:
  /// **'User #{id}'**
  String financeUserWithId(int id);

  /// Snack after a withdrawal.
  ///
  /// In en, this message translates to:
  /// **'Withdrawal successful'**
  String get financeWithdrawDone;

  /// Shown on the print-job form when billing is on and this session may not list its cost centers (an API key on a server before maziggy/bambuddy #3256), so none can be picked.
  ///
  /// In en, this message translates to:
  /// **'Billing is on for this server, so every print job needs a cost center, but this account cannot list its cost centers in the app. Queue, edit and start this job in Bambuddy in a browser.'**
  String get queueBillingCostCentersRefused;

  /// Shown on the print-job form when billing is on and the user may print to no active cost center; the web's own sentence.
  ///
  /// In en, this message translates to:
  /// **'No active cost center is available for printing. Ask an administrator to grant you print access.'**
  String get queueBillingNoCostCenter;

  /// Heading of the cost-center select on the print-job form, shown while the server has billing on.
  ///
  /// In en, this message translates to:
  /// **'Cost center'**
  String get queueCostCenterTitle;

  /// A user's own cost center in the select, as the web labels it.
  ///
  /// In en, this message translates to:
  /// **'{name} (personal)'**
  String queueCostCenterPersonal(String name);

  /// Under the cost-center select when the chosen center has no budget limit; the web's own sentence.
  ///
  /// In en, this message translates to:
  /// **'Unlimited – no budget limit is set.'**
  String get queueCostCenterUnlimited;

  /// Beside the retry button when the list of cost centers could not be read.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your cost centers.'**
  String get queueCostCenterLoadFailed;

  /// Under the cost center select: what the job is expected to cost.
  ///
  /// In en, this message translates to:
  /// **'Estimated cost: {amount}'**
  String queueEstimatedCost(String amount);

  /// Stands for the estimated cost when no spool or default price covers the job.
  ///
  /// In en, this message translates to:
  /// **'N/A'**
  String get queueCostNotAvailable;

  /// Beside the estimated cost when several copies are queued: what they cost together.
  ///
  /// In en, this message translates to:
  /// **'total: {amount}'**
  String queueEstimatedCostForCopies(String amount);

  /// Under the estimated cost when the job costs more than the cost center has left. Deliberately not the web's "Insufficient budget": the budget is exceeded, not too small.
  ///
  /// In en, this message translates to:
  /// **'Budget exceeded for this cost center.'**
  String get queueInsufficientBudget;

  /// The server refused a job because it could not work out a cost for it: the file lists no filament usage (`Estimated cost is required for cost center prints`).
  ///
  /// In en, this message translates to:
  /// **'The server could not work out what this job costs because the file lists no filament usage, and a cost center needs that.'**
  String get queueBillingEstimateRequired;

  /// The server refused a job because its cost center was deactivated meanwhile.
  ///
  /// In en, this message translates to:
  /// **'That cost center is no longer active. Pick another one.'**
  String get queueBillingCostCenterInactive;

  /// The server refused a job because the user may not book prints to that cost center (private to someone else, or no print right).
  ///
  /// In en, this message translates to:
  /// **'You are not allowed to print with that cost center. Pick another one.'**
  String get queueBillingCostCenterNoAccess;

  /// The server refused a job because its estimated cost is more than what is left of the cost center's budget.
  ///
  /// In en, this message translates to:
  /// **'This job costs more than the budget left in that cost center.'**
  String get queueBillingBudgetExceeded;

  /// No description provided for @labelPrinterTitle.
  ///
  /// In en, this message translates to:
  /// **'Label printer'**
  String get labelPrinterTitle;

  /// No description provided for @labelPrinterIntro.
  ///
  /// In en, this message translates to:
  /// **'A separate print server for Brother QL label printers. Spool labels go straight to it instead of the system print dialog.'**
  String get labelPrinterIntro;

  /// No description provided for @labelPrinterNotSet.
  ///
  /// In en, this message translates to:
  /// **'No label printer chosen'**
  String get labelPrinterNotSet;

  /// No description provided for @labelPrinterReady.
  ///
  /// In en, this message translates to:
  /// **'{model} · {label} labels'**
  String labelPrinterReady(String model, String label);

  /// No description provided for @labelPrinterPrinterOff.
  ///
  /// In en, this message translates to:
  /// **'Server answers, but the printer is not connected'**
  String get labelPrinterPrinterOff;

  /// No description provided for @labelPrinterOffline.
  ///
  /// In en, this message translates to:
  /// **'Not answering'**
  String get labelPrinterOffline;

  /// No description provided for @labelPrinterWrongStock.
  ///
  /// In en, this message translates to:
  /// **'Loaded with {label} labels; spool labels need 62 × 29 mm'**
  String labelPrinterWrongStock(String label);

  /// No description provided for @labelPrinterSearch.
  ///
  /// In en, this message translates to:
  /// **'Search network'**
  String get labelPrinterSearch;

  /// No description provided for @labelPrinterSearching.
  ///
  /// In en, this message translates to:
  /// **'Searching…'**
  String get labelPrinterSearching;

  /// No description provided for @labelPrinterNoneFound.
  ///
  /// In en, this message translates to:
  /// **'Nothing found. Check that the phone is on the same Wi-Fi, or enter the address below.'**
  String get labelPrinterNoneFound;

  /// No description provided for @labelPrinterDiscoveryFailed.
  ///
  /// In en, this message translates to:
  /// **'Network search is not available on this device'**
  String get labelPrinterDiscoveryFailed;

  /// No description provided for @labelPrinterAddress.
  ///
  /// In en, this message translates to:
  /// **'Server address'**
  String get labelPrinterAddress;

  /// No description provided for @labelPrinterSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get labelPrinterSave;

  /// No description provided for @labelPrinterRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get labelPrinterRemove;

  /// No description provided for @labelPrinterNotAServer.
  ///
  /// In en, this message translates to:
  /// **'Nothing at this address answers as a label print server'**
  String get labelPrinterNotAServer;

  /// No description provided for @labelPrinterVlanNote.
  ///
  /// In en, this message translates to:
  /// **'Discovery does not cross VLANs or a guest Wi-Fi; enter the address by hand there.'**
  String get labelPrinterVlanNote;

  /// No description provided for @labelPrinterPrintOn.
  ///
  /// In en, this message translates to:
  /// **'Print on the label printer'**
  String get labelPrinterPrintOn;

  /// No description provided for @labelPrinterSent.
  ///
  /// In en, this message translates to:
  /// **'Sent to the label printer'**
  String get labelPrinterSent;

  /// No description provided for @labelPrinterFailed.
  ///
  /// In en, this message translates to:
  /// **'The label printer did not accept the job'**
  String get labelPrinterFailed;

  /// No description provided for @labelPrinterUnreachable.
  ///
  /// In en, this message translates to:
  /// **'The label printer does not answer'**
  String get labelPrinterUnreachable;

  /// No description provided for @labelPrinterRefused.
  ///
  /// In en, this message translates to:
  /// **'The label printer refused the job: {detail}'**
  String labelPrinterRefused(String detail);

  /// No description provided for @labelPrinterSetUp.
  ///
  /// In en, this message translates to:
  /// **'Set up a label printer'**
  String get labelPrinterSetUp;

  /// No description provided for @labelPrinterSetUpHint.
  ///
  /// In en, this message translates to:
  /// **'Print these labels on a Brother QL print server in your network'**
  String get labelPrinterSetUpHint;

  /// No description provided for @labelOptionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Print options'**
  String get labelOptionsTitle;

  /// No description provided for @labelFieldsTitle.
  ///
  /// In en, this message translates to:
  /// **'Print on the label'**
  String get labelFieldsTitle;

  /// No description provided for @labelFieldsReset.
  ///
  /// In en, this message translates to:
  /// **'Reset to default'**
  String get labelFieldsReset;

  /// No description provided for @labelFieldBrand.
  ///
  /// In en, this message translates to:
  /// **'Brand'**
  String get labelFieldBrand;

  /// No description provided for @labelFieldMaterial.
  ///
  /// In en, this message translates to:
  /// **'Material and subtype'**
  String get labelFieldMaterial;

  /// No description provided for @labelFieldHex.
  ///
  /// In en, this message translates to:
  /// **'Colour code'**
  String get labelFieldHex;

  /// No description provided for @labelFieldName.
  ///
  /// In en, this message translates to:
  /// **'Colour or filament name'**
  String get labelFieldName;

  /// No description provided for @labelFieldLocation.
  ///
  /// In en, this message translates to:
  /// **'Storage location'**
  String get labelFieldLocation;

  /// No description provided for @labelFieldMaterialNumber.
  ///
  /// In en, this message translates to:
  /// **'Material number'**
  String get labelFieldMaterialNumber;

  /// No description provided for @labelFieldTemps.
  ///
  /// In en, this message translates to:
  /// **'Nozzle temperature'**
  String get labelFieldTemps;

  /// No description provided for @labelFieldWeight.
  ///
  /// In en, this message translates to:
  /// **'Net weight'**
  String get labelFieldWeight;

  /// No description provided for @labelFieldNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get labelFieldNote;

  /// No description provided for @labelFieldAdded.
  ///
  /// In en, this message translates to:
  /// **'Date added'**
  String get labelFieldAdded;

  /// No description provided for @labelFieldQr.
  ///
  /// In en, this message translates to:
  /// **'QR code'**
  String get labelFieldQr;

  /// No description provided for @labelFieldSpoolId.
  ///
  /// In en, this message translates to:
  /// **'Spool ID'**
  String get labelFieldSpoolId;

  /// No description provided for @labelFormatTitle.
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get labelFormatTitle;

  /// No description provided for @labelFormatPngHint.
  ///
  /// In en, this message translates to:
  /// **'Match your printer\'s resolution. Several labels come as a ZIP.'**
  String get labelFormatPngHint;

  /// No description provided for @labelDpiTitle.
  ///
  /// In en, this message translates to:
  /// **'Resolution'**
  String get labelDpiTitle;

  /// No description provided for @labelSendToTitle.
  ///
  /// In en, this message translates to:
  /// **'Send to'**
  String get labelSendToTitle;

  /// No description provided for @labelSendSystem.
  ///
  /// In en, this message translates to:
  /// **'Print dialog'**
  String get labelSendSystem;

  /// No description provided for @labelSendShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get labelSendShare;

  /// No description provided for @labelSendSave.
  ///
  /// In en, this message translates to:
  /// **'Save to file'**
  String get labelSendSave;

  /// No description provided for @labelSendPrinter.
  ///
  /// In en, this message translates to:
  /// **'Label printer'**
  String get labelSendPrinter;

  /// No description provided for @labelPrinterCopies.
  ///
  /// In en, this message translates to:
  /// **'Copies'**
  String get labelPrinterCopies;

  /// No description provided for @labelPrinterCutAtEnd.
  ///
  /// In en, this message translates to:
  /// **'Cut after the last label'**
  String get labelPrinterCutAtEnd;

  /// No description provided for @labelPrinterCutEvery.
  ///
  /// In en, this message translates to:
  /// **'Labels between cuts'**
  String get labelPrinterCutEvery;

  /// No description provided for @labelPrinterCutEveryHint.
  ///
  /// In en, this message translates to:
  /// **'0 means no cut between labels.'**
  String get labelPrinterCutEveryHint;

  /// No description provided for @labelCutEveryLess.
  ///
  /// In en, this message translates to:
  /// **'One label fewer between cuts'**
  String get labelCutEveryLess;

  /// No description provided for @labelCutEveryMore.
  ///
  /// In en, this message translates to:
  /// **'One label more between cuts'**
  String get labelCutEveryMore;

  /// No description provided for @labelSaved.
  ///
  /// In en, this message translates to:
  /// **'Labels saved'**
  String get labelSaved;

  /// No description provided for @printerLocationsMenu.
  ///
  /// In en, this message translates to:
  /// **'Printer locations'**
  String get printerLocationsMenu;

  /// No description provided for @printerLocationsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'In a location: {grouped}, without one: {ungrouped}'**
  String printerLocationsSubtitle(int grouped, int ungrouped);

  /// No description provided for @printerLocationsSearch.
  ///
  /// In en, this message translates to:
  /// **'Search locations'**
  String get printerLocationsSearch;

  /// No description provided for @printerLocationsHideEmpty.
  ///
  /// In en, this message translates to:
  /// **'Hide empty'**
  String get printerLocationsHideEmpty;

  /// No description provided for @printerLocationsSortNameAsc.
  ///
  /// In en, this message translates to:
  /// **'Name A→Z'**
  String get printerLocationsSortNameAsc;

  /// No description provided for @printerLocationsSortNameDesc.
  ///
  /// In en, this message translates to:
  /// **'Name Z→A'**
  String get printerLocationsSortNameDesc;

  /// No description provided for @printerLocationsSortCountAsc.
  ///
  /// In en, this message translates to:
  /// **'Fewest printers'**
  String get printerLocationsSortCountAsc;

  /// No description provided for @printerLocationsSortCountDesc.
  ///
  /// In en, this message translates to:
  /// **'Most printers'**
  String get printerLocationsSortCountDesc;

  /// No description provided for @printerLocationsSort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get printerLocationsSort;

  /// No description provided for @printerLocationsSelect.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get printerLocationsSelect;

  /// No description provided for @printerLocationsDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get printerLocationsDone;

  /// No description provided for @printerLocationsNew.
  ///
  /// In en, this message translates to:
  /// **'New location'**
  String get printerLocationsNew;

  /// No description provided for @printerLocationsCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'Create location'**
  String get printerLocationsCreateTitle;

  /// No description provided for @printerLocationsEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit location'**
  String get printerLocationsEditTitle;

  /// No description provided for @printerLocationsCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get printerLocationsCreate;

  /// No description provided for @printerLocationsSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get printerLocationsSave;

  /// No description provided for @printerLocationsFieldName.
  ///
  /// In en, this message translates to:
  /// **'Location name'**
  String get printerLocationsFieldName;

  /// No description provided for @printerLocationsFieldIcon.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get printerLocationsFieldIcon;

  /// No description provided for @printerLocationsFieldColor.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get printerLocationsFieldColor;

  /// No description provided for @printerLocationsNoColor.
  ///
  /// In en, this message translates to:
  /// **'No color'**
  String get printerLocationsNoColor;

  /// No description provided for @printerLocationsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No printer locations yet'**
  String get printerLocationsEmpty;

  /// No description provided for @printerLocationsNoResults.
  ///
  /// In en, this message translates to:
  /// **'No locations match your search'**
  String get printerLocationsNoResults;

  /// No description provided for @printerLocationsPrinterCount.
  ///
  /// In en, this message translates to:
  /// **'Printers: {count}'**
  String printerLocationsPrinterCount(int count);

  /// No description provided for @printerLocationsNoPrinters.
  ///
  /// In en, this message translates to:
  /// **'No printers in this location'**
  String get printerLocationsNoPrinters;

  /// No description provided for @printerLocationsSelectPrinter.
  ///
  /// In en, this message translates to:
  /// **'Select printer'**
  String get printerLocationsSelectPrinter;

  /// No description provided for @printerLocationsMove.
  ///
  /// In en, this message translates to:
  /// **'Move to another location'**
  String get printerLocationsMove;

  /// No description provided for @printerLocationsMoveButton.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get printerLocationsMoveButton;

  /// No description provided for @printerLocationsRemoveFromLocation.
  ///
  /// In en, this message translates to:
  /// **'Remove from location'**
  String get printerLocationsRemoveFromLocation;

  /// No description provided for @printerLocationsUngrouped.
  ///
  /// In en, this message translates to:
  /// **'Printers without a location: {count}'**
  String printerLocationsUngrouped(int count);

  /// No description provided for @printerLocationsSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get printerLocationsSelectAll;

  /// No description provided for @printerLocationsDeselectAll.
  ///
  /// In en, this message translates to:
  /// **'Deselect all'**
  String get printerLocationsDeselectAll;

  /// No description provided for @printerLocationsSelected.
  ///
  /// In en, this message translates to:
  /// **'Selected: {count}'**
  String printerLocationsSelected(int count);

  /// No description provided for @printerLocationsDeleteSelected.
  ///
  /// In en, this message translates to:
  /// **'Delete selected'**
  String get printerLocationsDeleteSelected;

  /// No description provided for @printerLocationsMoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Move printer'**
  String get printerLocationsMoveTitle;

  /// No description provided for @printerLocationsMoveTitleMany.
  ///
  /// In en, this message translates to:
  /// **'Move printers ({count})'**
  String printerLocationsMoveTitleMany(int count);

  /// No description provided for @printerLocationsTargetHint.
  ///
  /// In en, this message translates to:
  /// **'Select a location'**
  String get printerLocationsTargetHint;

  /// No description provided for @printerLocationsNoLocation.
  ///
  /// In en, this message translates to:
  /// **'No location'**
  String get printerLocationsNoLocation;

  /// No description provided for @printerLocationsDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete location'**
  String get printerLocationsDeleteTitle;

  /// No description provided for @printerLocationsDeleteTitleMany.
  ///
  /// In en, this message translates to:
  /// **'Delete locations ({count})'**
  String printerLocationsDeleteTitleMany(int count);

  /// No description provided for @printerLocationsDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'Delete {names}? Printers left without a location: {count}.'**
  String printerLocationsDeleteMessage(String names, int count);

  /// No description provided for @printerLocationsCreated.
  ///
  /// In en, this message translates to:
  /// **'Location created'**
  String get printerLocationsCreated;

  /// No description provided for @printerLocationsSaved.
  ///
  /// In en, this message translates to:
  /// **'Location saved'**
  String get printerLocationsSaved;

  /// No description provided for @printerLocationsDeleted.
  ///
  /// In en, this message translates to:
  /// **'Locations deleted: {count}'**
  String printerLocationsDeleted(int count);

  /// No description provided for @printerLocationsMoved.
  ///
  /// In en, this message translates to:
  /// **'Printers moved: {count}'**
  String printerLocationsMoved(int count);

  /// No description provided for @printerLocationsNameTaken.
  ///
  /// In en, this message translates to:
  /// **'A location with this name already exists'**
  String get printerLocationsNameTaken;

  /// No description provided for @printerLocationsReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Only a user account can change locations; an API key can only read them.'**
  String get printerLocationsReadOnly;

  /// No description provided for @dashboardSortTitle.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get dashboardSortTitle;

  /// No description provided for @dashboardSortName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get dashboardSortName;

  /// No description provided for @dashboardSortModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get dashboardSortModel;

  /// No description provided for @dashboardSortLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get dashboardSortLocation;

  /// No description provided for @dashboardSortEta.
  ///
  /// In en, this message translates to:
  /// **'Time left'**
  String get dashboardSortEta;

  /// No description provided for @dashboardSortAscending.
  ///
  /// In en, this message translates to:
  /// **'Ascending'**
  String get dashboardSortAscending;

  /// No description provided for @dashboardSortDescending.
  ///
  /// In en, this message translates to:
  /// **'Descending'**
  String get dashboardSortDescending;

  /// No description provided for @dashboardLocationAll.
  ///
  /// In en, this message translates to:
  /// **'All locations'**
  String get dashboardLocationAll;

  /// No description provided for @dashboardGroupUngrouped.
  ///
  /// In en, this message translates to:
  /// **'No location'**
  String get dashboardGroupUngrouped;

  /// No description provided for @dashboardGroupUnknownModel.
  ///
  /// In en, this message translates to:
  /// **'Unknown model'**
  String get dashboardGroupUnknownModel;

  /// No description provided for @announcementsTitle.
  ///
  /// In en, this message translates to:
  /// **'Announcements'**
  String get announcementsTitle;

  /// No description provided for @announcementsUnread.
  ///
  /// In en, this message translates to:
  /// **'Unread announcements: {count}'**
  String announcementsUnread(int count);

  /// No description provided for @announcementsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No announcements right now.'**
  String get announcementsEmpty;

  /// No description provided for @linkedAppsTitle.
  ///
  /// In en, this message translates to:
  /// **'Linked apps'**
  String get linkedAppsTitle;

  /// No description provided for @linkedAppsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No linked apps.'**
  String get linkedAppsEmpty;

  /// No description provided for @announcementsEarlier.
  ///
  /// In en, this message translates to:
  /// **'Earlier ({count})'**
  String announcementsEarlier(int count);

  /// No description provided for @announcementsNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get announcementsNew;

  /// No description provided for @announcementsReadMore.
  ///
  /// In en, this message translates to:
  /// **'Read more'**
  String get announcementsReadMore;

  /// No description provided for @announcementsSource.
  ///
  /// In en, this message translates to:
  /// **'Bambuddy entries come from its maintainers, fetched from GitHub.'**
  String get announcementsSource;

  /// No description provided for @announcementLevelInfo.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get announcementLevelInfo;

  /// No description provided for @announcementLevelImportant.
  ///
  /// In en, this message translates to:
  /// **'Important'**
  String get announcementLevelImportant;

  /// No description provided for @announcementLevelCritical.
  ///
  /// In en, this message translates to:
  /// **'Critical'**
  String get announcementLevelCritical;

  /// No description provided for @announcementsMarkAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all as read'**
  String get announcementsMarkAllRead;

  /// How many times this archive was printed, on a chip in the archive detail
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 run} other{{count} runs}}'**
  String archiveRunCount(int count);

  /// Layer count of a sliced print
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 layer} other{{count} layers}}'**
  String archiveLayerCount(int count);

  /// Printable objects on the plate
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 object} other{{count} objects}}'**
  String archiveObjectCount(int count);

  /// Heading of the summed cost (filament, energy, printer wear) in the archive detail
  ///
  /// In en, this message translates to:
  /// **'Print cost'**
  String get archivePrintCost;

  /// Screen-reader label of the printer model a file was sliced for
  ///
  /// In en, this message translates to:
  /// **'Sliced for {model}'**
  String archiveSlicedFor(String model);

  /// Tooltip on the print time: slicer estimate and measured duration
  ///
  /// In en, this message translates to:
  /// **'Estimated {estimated}, actual {actual}'**
  String archiveTimeDetail(String estimated, String actual);

  /// Button opening the model page (MakerWorld or a user link)
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get archiveOpenLink;

  /// AMS slot number beside one filament of a multi-material print
  ///
  /// In en, this message translates to:
  /// **'slot {slot}'**
  String archiveSlot(int slot);

  /// Caption on every guided-tour card: the tour runs on the built-in demo, not on the user's server
  ///
  /// In en, this message translates to:
  /// **'Demo data: nothing you do here reaches your printers.'**
  String get tourDemoNote;

  /// Button on a guided-tour card that ends the tour for good
  ///
  /// In en, this message translates to:
  /// **'Skip tour'**
  String get tourSkip;

  /// Button on a guided-tour card that moves to the next step
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get tourNext;

  /// Button on the last guided-tour card
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get tourFinish;

  /// Progress line on a guided-tour card
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String tourStepCounter(int current, int total);

  /// Guided tour, step 1; the step ends once every tab named here was opened. Tab names must match navQueue, navArchive, navMaintenance, navFilaments
  ///
  /// In en, this message translates to:
  /// **'The bar at the bottom holds the main sections: Queue, Archive, Maintenance and Filaments. Open each of them.'**
  String get tourStepTabs;

  /// Guided tour, step 2; ends when the drawer opens
  ///
  /// In en, this message translates to:
  /// **'Open the menu. The other sections are there: File Manager, Statistics, Projects, Model Sources and the settings.'**
  String get tourStepDrawer;

  /// Guided tour, step 3; ends on the long press
  ///
  /// In en, this message translates to:
  /// **'Press and hold a printer\'s name to edit the printer.'**
  String get tourStepEditPrinter;

  /// Guided tour, step 4; ends when the job is dropped in a new place
  ///
  /// In en, this message translates to:
  /// **'Grab the handle and drag the job to change the print order.'**
  String get tourStepReorder;

  /// Guided tour, step 5; ends when the delete confirmation opens
  ///
  /// In en, this message translates to:
  /// **'Swipe a job to the left to remove it from the queue.'**
  String get tourStepSwipe;

  /// Guided tour, step 6, on the Archive tab; ends on the long press
  ///
  /// In en, this message translates to:
  /// **'Press and hold a print to select several at once. File Manager and Filaments work the same way.'**
  String get tourStepSelect;

  /// Guided tour, step 7: points at the dashboard's overflow menu and shows a small preview of wall mode
  ///
  /// In en, this message translates to:
  /// **'Wall mode shows the whole farm on one screen, for example on a tablet by the printers. You open it from this menu.'**
  String get tourStepWall;

  /// Guided tour, step 8: the tour opens the drawer itself; ends when the Statistics screen opens. The name must match menuStatistics
  ///
  /// In en, this message translates to:
  /// **'Statistics show filament use, costs and how many prints succeed. Tap Statistics to open them.'**
  String get tourStepStats;

  /// Last guided-tour card. The path must match appSettingsMenu and tipsTitle
  ///
  /// In en, this message translates to:
  /// **'That\'s all. Every gesture is listed in App settings → Tips, and you can run this tour again from there.'**
  String get tourStepDone;

  /// Title of the screen listing hidden gestures, and its entry in app settings
  ///
  /// In en, this message translates to:
  /// **'Tips'**
  String get tipsTitle;

  /// Subtitle of the Tips entry in app settings
  ///
  /// In en, this message translates to:
  /// **'Hidden gestures and the guided tour'**
  String get tipsSubtitle;

  /// Button on the Tips screen that starts the guided tour again
  ///
  /// In en, this message translates to:
  /// **'Run the guided tour'**
  String get tipsRunTour;

  /// Tips screen entry title
  ///
  /// In en, this message translates to:
  /// **'Editing a printer'**
  String get tipsEditPrinterTitle;

  /// Tips screen entry text
  ///
  /// In en, this message translates to:
  /// **'Press and hold the printer\'s name on its card.'**
  String get tipsEditPrinterBody;

  /// Tips screen entry title
  ///
  /// In en, this message translates to:
  /// **'Print order'**
  String get tipsReorderTitle;

  /// Tips screen entry text
  ///
  /// In en, this message translates to:
  /// **'In the Queue, drag a job by the handle on its left.'**
  String get tipsReorderBody;

  /// Tips screen entry title
  ///
  /// In en, this message translates to:
  /// **'Removing'**
  String get tipsSwipeTitle;

  /// Tips screen entry text
  ///
  /// In en, this message translates to:
  /// **'Swipe a job in the Queue or a print in the Archive to the left.'**
  String get tipsSwipeBody;

  /// Tips screen entry title
  ///
  /// In en, this message translates to:
  /// **'Selecting several'**
  String get tipsSelectTitle;

  /// Tips screen entry text
  ///
  /// In en, this message translates to:
  /// **'Press and hold an item in the Archive, File Manager or Filaments.'**
  String get tipsSelectBody;

  /// Tips screen entry title; same feature as skipObjectsTitle
  ///
  /// In en, this message translates to:
  /// **'Skipping objects'**
  String get tipsZoomTitle;

  /// Tips screen entry text
  ///
  /// In en, this message translates to:
  /// **'Pinch to zoom in on the plate; double-tap to zoom back out.'**
  String get tipsZoomBody;

  /// Tips screen entry title
  ///
  /// In en, this message translates to:
  /// **'Trimming a timelapse'**
  String get tipsTrimTitle;

  /// Tips screen entry text
  ///
  /// In en, this message translates to:
  /// **'Drag the handles on the filmstrip; tap or drag anywhere else to move the playback position.'**
  String get tipsTrimBody;

  /// Tips screen entry title; same as wallModeTitle
  ///
  /// In en, this message translates to:
  /// **'Wall mode'**
  String get tipsWallTitle;

  /// Tips screen entry text
  ///
  /// In en, this message translates to:
  /// **'On the Printers screen, open the ⋮ menu and choose Wall mode.'**
  String get tipsWallBody;

  /// Archive sheet: heading above the list of every print of this file
  ///
  /// In en, this message translates to:
  /// **'Print history'**
  String get archiveRunsTitle;

  /// Archive sheet: the file has no logged print
  ///
  /// In en, this message translates to:
  /// **'This file has not been printed yet.'**
  String get archiveRunsEmpty;

  /// Archive sheet: the archive's one print predates per-print logging; status is the archive's outcome
  ///
  /// In en, this message translates to:
  /// **'Printed before Bambuddy logged each print: {status}.'**
  String archiveRunsBeforeLog(String status);

  /// Archive sheet: the plate filter matches no print
  ///
  /// In en, this message translates to:
  /// **'No prints of this plate yet.'**
  String get archiveRunsPlateEmpty;

  /// Archive sheet: plate filter chip that shows every print
  ///
  /// In en, this message translates to:
  /// **'All plates'**
  String get archiveRunsAllPlates;

  /// Archive sheet: which plate of a multi-plate file one print ran, or a plate filter chip
  ///
  /// In en, this message translates to:
  /// **'Plate {plate}'**
  String archiveRunPlate(int plate);

  /// Archive sheet: a print whose printer was deleted
  ///
  /// In en, this message translates to:
  /// **'Printer removed'**
  String get archiveRunNoPrinter;

  /// Archive sheet: a measured figure next to the slicer's estimate for the plate
  ///
  /// In en, this message translates to:
  /// **'{value} (est. {estimate})'**
  String archiveRunWithEstimate(String value, String estimate);

  /// Archive sheet: a finished print's time against the plate estimate; delta is like +4%
  ///
  /// In en, this message translates to:
  /// **'{value} vs. {estimate} ({delta})'**
  String archiveRunTimeVsEstimate(String value, String estimate, String delta);

  /// Archive sheet: how far a print that stopped got, against the plate estimate
  ///
  /// In en, this message translates to:
  /// **'{value} of {estimate}'**
  String archiveRunTimeOf(String value, String estimate);

  /// Archive sheet: label of a print's start and end times
  ///
  /// In en, this message translates to:
  /// **'Started / ended'**
  String get archiveRunStartedEnded;

  /// Archive sheet: label of a print's energy use
  ///
  /// In en, this message translates to:
  /// **'Energy'**
  String get archiveRunEnergy;

  /// Archive sheet: label of why a print failed
  ///
  /// In en, this message translates to:
  /// **'Failure reason'**
  String get archiveRunFailureReason;

  /// Archive sheet: label of the user who started a print
  ///
  /// In en, this message translates to:
  /// **'Started by'**
  String get archiveRunStartedBy;

  /// Archive sheet: label of one print's own note
  ///
  /// In en, this message translates to:
  /// **'Note on this print'**
  String get archiveRunNote;

  /// Archive sheet: button that plays one print's timelapse
  ///
  /// In en, this message translates to:
  /// **'Timelapse video'**
  String get archiveRunVideo;

  /// Archive sheet: button that opens one print's finish photos
  ///
  /// In en, this message translates to:
  /// **'Photos ({count})'**
  String archiveRunPhotos(int count);

  /// Archive sheet header chip: how many prints of the file completed
  ///
  /// In en, this message translates to:
  /// **'Good: {count}'**
  String archiveGoodCount(int count);

  /// Archive sheet header chip: how many prints of the file failed
  ///
  /// In en, this message translates to:
  /// **'Failed: {count}'**
  String archiveFailedCount(int count);

  /// Archive sheet: button that asks how one print came out
  ///
  /// In en, this message translates to:
  /// **'Set outcome'**
  String get archiveRunSetOutcome;

  /// Archive sheet: button that changes one print's recorded verdict
  ///
  /// In en, this message translates to:
  /// **'Change outcome'**
  String get archiveRunChangeOutcome;

  /// Archive sheet: button that writes a note on one print
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get archiveRunAddNote;

  /// Archive sheet: button that edits one print's note
  ///
  /// In en, this message translates to:
  /// **'Edit note'**
  String get archiveRunEditNote;

  /// Snack after one print's note was stored
  ///
  /// In en, this message translates to:
  /// **'Note saved'**
  String get archiveRunNoteSaved;

  /// Archive sheet: heading above the cards of a multi-plate file's plates
  ///
  /// In en, this message translates to:
  /// **'Plates'**
  String get archivePlatesTitle;

  /// Archive sheet plate card: the slicer's time and weight for the plate
  ///
  /// In en, this message translates to:
  /// **'Estimate {value}'**
  String archivePlateEstimate(String value);

  /// Archive sheet plate card: the newest finished print of the plate against its estimate; value is like +4%
  ///
  /// In en, this message translates to:
  /// **'Last print vs. estimate: {value}'**
  String archivePlateLastVsEstimate(String value);

  /// Archive sheet plate card: button that opens the print form on this plate
  ///
  /// In en, this message translates to:
  /// **'Print this plate'**
  String get archivePrintThisPlate;

  /// Archive sheet plate card: button that filters the print history to this plate
  ///
  /// In en, this message translates to:
  /// **'Show its prints'**
  String get archiveShowPlatePrints;

  /// Archive sheet: button that opens the print form on the plate one print ran
  ///
  /// In en, this message translates to:
  /// **'Reprint this print'**
  String get archiveRunReprint;

  /// Archive list banner: how many groups of archives hold the same file
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 group of duplicate archives} other{{count} groups of duplicate archives}}'**
  String archiveMergeBanner(int count);

  /// Archive list banner: one-word button that opens the merge sheet
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get archiveMergeButton;

  /// Archive list banner: tooltip of the button that hides the merge banner
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get archiveMergeDismiss;

  /// Archive menu entry that opens the merge sheet
  ///
  /// In en, this message translates to:
  /// **'Merge duplicates'**
  String get archiveMergeMenu;

  /// Merge sheet title
  ///
  /// In en, this message translates to:
  /// **'Merge duplicate archives'**
  String get archiveMergeTitle;

  /// Merge sheet: what a merge does, first point
  ///
  /// In en, this message translates to:
  /// **'The oldest archive of each group stays and takes in every print of the others, with their photos, videos and files.'**
  String get archiveMergeEffectKeep;

  /// Merge sheet: what a merge does, second point
  ///
  /// In en, this message translates to:
  /// **'The others disappear from the archives; their old links open the one they went into.'**
  String get archiveMergeEffectLinks;

  /// Merge sheet: what a merge does, third point
  ///
  /// In en, this message translates to:
  /// **'Wallet charges and budget reservations stay where they were booked.'**
  String get archiveMergeEffectMoney;

  /// Merge sheet: the server found no duplicate groups
  ///
  /// In en, this message translates to:
  /// **'No duplicates to merge.'**
  String get archiveMergeNone;

  /// Merge sheet: one archive of a group, when it was created and how many prints it has
  ///
  /// In en, this message translates to:
  /// **'{name} · created {date} · {count, plural, =1{1 print} other{{count} prints}}'**
  String archiveMergeMember(String name, String date, int count);

  /// Merge sheet: marks the archive of a group that stays
  ///
  /// In en, this message translates to:
  /// **'Stays'**
  String get archiveMergeStays;

  /// Merge sheet: heading above the groups the server leaves out for now
  ///
  /// In en, this message translates to:
  /// **'Left out for now'**
  String get archiveMergeWaiting;

  /// Merge sheet: heading above the groups the merge itself left out
  ///
  /// In en, this message translates to:
  /// **'Left out by the merge'**
  String get archiveMergeLeftOut;

  /// Merge sheet: why a group is left out
  ///
  /// In en, this message translates to:
  /// **'In use: printing, queued or just printed. Try again later.'**
  String get archiveMergeSkipBusy;

  /// Merge sheet: why a group is left out
  ///
  /// In en, this message translates to:
  /// **'The archives carry different source or design files, or videos. Keep one by hand first.'**
  String get archiveMergeSkipConflicting;

  /// Merge sheet: why a group is left out
  ///
  /// In en, this message translates to:
  /// **'The merge failed.'**
  String get archiveMergeSkipFailed;

  /// Merge sheet: why a group is left out
  ///
  /// In en, this message translates to:
  /// **'No longer a group of duplicates.'**
  String get archiveMergeSkipNotAGroup;

  /// Merge sheet: the button that merges the ticked groups
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Merge 1 group} other{Merge {count} groups}}'**
  String archiveMergeAction(int count);

  /// Merge confirmation dialog body
  ///
  /// In en, this message translates to:
  /// **'This cannot be undone in the app.'**
  String get archiveMergeConfirmBody;

  /// Snack after a merge that merged every ticked group
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Merged 1 group.} other{Merged {count} groups.}}'**
  String archiveMergeDone(int count);

  /// Snack after a merge that left some groups out
  ///
  /// In en, this message translates to:
  /// **'Merged: {count}. Left out: {left}.'**
  String archiveMergeDoneSome(int count, int left);

  /// Archive app bar: tooltip of the button that shows the month calendar
  ///
  /// In en, this message translates to:
  /// **'Calendar view'**
  String get archiveCalendarView;

  /// Archive app bar: tooltip of the button that goes back to the list
  ///
  /// In en, this message translates to:
  /// **'List view'**
  String get archiveListView;

  /// Archive calendar: button that jumps to the current month
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get archiveCalendarToday;

  /// Archive calendar: tooltip of the previous-month button
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get archiveCalendarPrevious;

  /// Archive calendar: tooltip of the next-month button
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get archiveCalendarNext;

  /// Archive calendar: label under the month's print count
  ///
  /// In en, this message translates to:
  /// **'Prints this month'**
  String get archiveCalendarPrints;

  /// Archive calendar: label under the month's successful print count
  ///
  /// In en, this message translates to:
  /// **'Successful'**
  String get archiveCalendarSuccessful;

  /// Archive calendar: label under the month's failed print count
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get archiveCalendarFailed;

  /// Archive calendar: the selected day has no prints
  ///
  /// In en, this message translates to:
  /// **'No prints on this day'**
  String get archiveCalendarNoPrints;

  /// Archive calendar: hint before a day is picked
  ///
  /// In en, this message translates to:
  /// **'Select a day to see its prints'**
  String get archiveCalendarSelectDay;

  /// Archive calendar: screen-reader label of a day cell
  ///
  /// In en, this message translates to:
  /// **'{date}: {count, plural, =0{no prints} =1{1 print} other{{count} prints}}'**
  String archiveCalendarDay(String date, int count);

  /// No description provided for @serverSettingsWledSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Light presets for printer states'**
  String get serverSettingsWledSubtitle;

  /// No description provided for @wledTitle.
  ///
  /// In en, this message translates to:
  /// **'WLED'**
  String get wledTitle;

  /// No description provided for @wledDescription.
  ///
  /// In en, this message translates to:
  /// **'Colours and effects are set in WLED. The server only switches to the preset mapped to the printer\'s state.'**
  String get wledDescription;

  /// No description provided for @wledPrinter.
  ///
  /// In en, this message translates to:
  /// **'Printer'**
  String get wledPrinter;

  /// No description provided for @wledEnabled.
  ///
  /// In en, this message translates to:
  /// **'WLED integration'**
  String get wledEnabled;

  /// No description provided for @wledEnabledDesc.
  ///
  /// In en, this message translates to:
  /// **'Switch presets as this printer\'s state changes'**
  String get wledEnabledDesc;

  /// No description provided for @wledUrl.
  ///
  /// In en, this message translates to:
  /// **'WLED address'**
  String get wledUrl;

  /// No description provided for @wledUrlRequired.
  ///
  /// In en, this message translates to:
  /// **'Needed while the integration is on'**
  String get wledUrlRequired;

  /// No description provided for @wledLoadPresets.
  ///
  /// In en, this message translates to:
  /// **'Load presets'**
  String get wledLoadPresets;

  /// No description provided for @wledTestConnection.
  ///
  /// In en, this message translates to:
  /// **'Test connection'**
  String get wledTestConnection;

  /// No description provided for @wledConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected to {name}'**
  String wledConnected(String name);

  /// No description provided for @wledConnectedVersion.
  ///
  /// In en, this message translates to:
  /// **'Connected to {name}, version {version}'**
  String wledConnectedVersion(String name, String version);

  /// No description provided for @wledUnreachable.
  ///
  /// In en, this message translates to:
  /// **'WLED did not answer'**
  String get wledUnreachable;

  /// No description provided for @wledPresetsLoaded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{WLED has no presets} =1{1 preset loaded} other{{count} presets loaded}}'**
  String wledPresetsLoaded(int count);

  /// No description provided for @wledPresetsOffline.
  ///
  /// In en, this message translates to:
  /// **'WLED is unreachable. Saved presets are kept.'**
  String get wledPresetsOffline;

  /// No description provided for @wledMappingHeader.
  ///
  /// In en, this message translates to:
  /// **'Preset per state'**
  String get wledMappingHeader;

  /// No description provided for @wledSegmentHint.
  ///
  /// In en, this message translates to:
  /// **'When you create a preset in WLED, select its segment and turn on “Checked segments only”.'**
  String get wledSegmentHint;

  /// No description provided for @wledNoPreset.
  ///
  /// In en, this message translates to:
  /// **'No preset'**
  String get wledNoPreset;

  /// No description provided for @wledPresetSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved preset {id}'**
  String wledPresetSaved(int id);

  /// No description provided for @wledPresetOption.
  ///
  /// In en, this message translates to:
  /// **'{name} ({id})'**
  String wledPresetOption(String name, int id);

  /// No description provided for @wledTestPreset.
  ///
  /// In en, this message translates to:
  /// **'Test preset for {state}'**
  String wledTestPreset(String state);

  /// No description provided for @wledPresetTested.
  ///
  /// In en, this message translates to:
  /// **'Preset switched on'**
  String get wledPresetTested;

  /// No description provided for @wledPresetTestFailed.
  ///
  /// In en, this message translates to:
  /// **'WLED did not switch the preset'**
  String get wledPresetTestFailed;

  /// No description provided for @wledFinishedTimeout.
  ///
  /// In en, this message translates to:
  /// **'Back to Idle after (seconds)'**
  String get wledFinishedTimeout;

  /// No description provided for @wledFinishedTimeoutHint.
  ///
  /// In en, this message translates to:
  /// **'Seconds after a print finishes before the Idle preset takes over. 0 turns this off.'**
  String get wledFinishedTimeoutHint;

  /// No description provided for @wledFinishedTimeoutInvalid.
  ///
  /// In en, this message translates to:
  /// **'A whole number from 0 to 86400'**
  String get wledFinishedTimeoutInvalid;

  /// No description provided for @wledSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get wledSave;

  /// No description provided for @wledSaved.
  ///
  /// In en, this message translates to:
  /// **'WLED settings saved'**
  String get wledSaved;

  /// The server's own English reason for refusing the WLED address.
  ///
  /// In en, this message translates to:
  /// **'Not accepted: {reason}'**
  String wledRefused(String reason);

  /// No description provided for @wledNoPrinters.
  ///
  /// In en, this message translates to:
  /// **'No printers to set up'**
  String get wledNoPrinters;

  /// No description provided for @wledStateIdle.
  ///
  /// In en, this message translates to:
  /// **'Idle'**
  String get wledStateIdle;

  /// No description provided for @wledStatePrepare.
  ///
  /// In en, this message translates to:
  /// **'Preparing'**
  String get wledStatePrepare;

  /// No description provided for @wledStatePrinting.
  ///
  /// In en, this message translates to:
  /// **'Printing'**
  String get wledStatePrinting;

  /// No description provided for @wledStatePaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get wledStatePaused;

  /// No description provided for @wledStateFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get wledStateFinished;

  /// No description provided for @wledStateError.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get wledStateError;

  /// No description provided for @wledStateQueueWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the plate to be cleared'**
  String get wledStateQueueWaiting;

  /// No description provided for @wledStateFilamentProblem.
  ///
  /// In en, this message translates to:
  /// **'Filament problem'**
  String get wledStateFilamentProblem;

  /// No description provided for @wledStateHmsError.
  ///
  /// In en, this message translates to:
  /// **'HMS error'**
  String get wledStateHmsError;

  /// No description provided for @wledStateOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get wledStateOffline;

  /// No description provided for @fmMoveBlockedCurrent.
  ///
  /// In en, this message translates to:
  /// **'Already here'**
  String get fmMoveBlockedCurrent;

  /// No description provided for @fmMoveBlockedSelf.
  ///
  /// In en, this message translates to:
  /// **'The folder being moved'**
  String get fmMoveBlockedSelf;

  /// No description provided for @fmMoveBlockedInside.
  ///
  /// In en, this message translates to:
  /// **'Inside the folder being moved'**
  String get fmMoveBlockedInside;

  /// No description provided for @fmMoveBlockedExternal.
  ///
  /// In en, this message translates to:
  /// **'External folder'**
  String get fmMoveBlockedExternal;

  /// No description provided for @fmMoveBlockedNotWritable.
  ///
  /// In en, this message translates to:
  /// **'Not yours and not shared'**
  String get fmMoveBlockedNotWritable;

  /// No description provided for @fmMoveBlockedReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Read-only folder'**
  String get fmMoveBlockedReadOnly;

  /// No description provided for @fmNotMoved.
  ///
  /// In en, this message translates to:
  /// **'File not moved'**
  String get fmNotMoved;

  /// The server's own English reason for skipping the file.
  ///
  /// In en, this message translates to:
  /// **'File not moved: {reason}'**
  String fmNotMovedReason(String reason);

  /// AI failure detection verdict on a printing card: nothing wrong seen.
  ///
  /// In en, this message translates to:
  /// **'Safe'**
  String get aiDetectionSafe;

  /// AI failure detection verdict on a printing card: a possible failure.
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get aiDetectionWarning;

  /// AI failure detection verdict on a printing card: the print is failing.
  ///
  /// In en, this message translates to:
  /// **'Failure'**
  String get aiDetectionFailure;

  /// AI failure detection state on a printing card: detection is on but its last check failed, so the print is not being watched.
  ///
  /// In en, this message translates to:
  /// **'Not checking'**
  String get aiDetectionNotChecking;

  /// AI failure detection state on a printing card: no result has come back yet.
  ///
  /// In en, this message translates to:
  /// **'Starting'**
  String get aiDetectionStarting;

  /// Tooltip and screen reader text of the AI detection item. status is one of the verdict labels.
  ///
  /// In en, this message translates to:
  /// **'AI failure detection: {status}'**
  String aiDetectionTipStatus(String status);

  /// Tooltip and screen reader text of the AI detection item with Obico's failure score, a number like 0.012.
  ///
  /// In en, this message translates to:
  /// **'AI failure detection: {status} (score {score})'**
  String aiDetectionTipScore(String status, String score);

  /// Tooltip and screen reader text of the AI detection item with OctoEverywhere's print quality, 1 to 10.
  ///
  /// In en, this message translates to:
  /// **'AI failure detection: {status} (print quality {quality}/10)'**
  String aiDetectionTipQuality(String status, int quality);

  /// Tooltip and screen reader text when detection's last check failed. reason is the server's own sentence.
  ///
  /// In en, this message translates to:
  /// **'AI failure detection is not checking this print: {reason}'**
  String aiDetectionTipError(String reason);

  /// Tooltip and screen reader text when detection's last check failed and the server gives this session no reason.
  ///
  /// In en, this message translates to:
  /// **'AI failure detection is not checking this print'**
  String get aiDetectionTipErrorNoReason;

  /// Tooltip and screen reader text before detection's first result for this print.
  ///
  /// In en, this message translates to:
  /// **'AI failure detection: waiting for the first result'**
  String get aiDetectionTipStarting;

  /// The reason inserted into aiDetectionTipError when OctoEverywhere's free plan has run out. Follows a colon, so lower case.
  ///
  /// In en, this message translates to:
  /// **'usage limit reached'**
  String get aiDetectionLimitReached;

  /// No description provided for @notifLowStockTitle.
  ///
  /// In en, this message translates to:
  /// **'Low filament below {percent}%'**
  String notifLowStockTitle(String percent);

  /// No description provided for @notifLowStockDesc.
  ///
  /// In en, this message translates to:
  /// **'Set on the server for everyone. A spool\'s own threshold wins.'**
  String get notifLowStockDesc;

  /// No description provided for @notifLowStockEdit.
  ///
  /// In en, this message translates to:
  /// **'Change the low filament threshold'**
  String get notifLowStockEdit;

  /// No description provided for @notifLowStockInputLabel.
  ///
  /// In en, this message translates to:
  /// **'Percent of the label weight'**
  String get notifLowStockInputLabel;

  /// No description provided for @notifLowStockInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a number from 0.1 to 99.9.'**
  String get notifLowStockInvalid;

  /// BIQU Panda Breath chamber heater, a product name
  ///
  /// In en, this message translates to:
  /// **'Panda Breath'**
  String get pandaBreath;

  /// No description provided for @pandaBreathSent.
  ///
  /// In en, this message translates to:
  /// **'Sent to the Panda Breath'**
  String get pandaBreathSent;

  /// No description provided for @pandaBreathOffline.
  ///
  /// In en, this message translates to:
  /// **'Heater offline'**
  String get pandaBreathOffline;

  /// No description provided for @pandaBreathTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get pandaBreathTurnOn;

  /// No description provided for @pandaBreathTurnOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get pandaBreathTurnOff;

  /// No description provided for @pandaBreathMode.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get pandaBreathMode;

  /// No description provided for @pandaBreathModeOn.
  ///
  /// In en, this message translates to:
  /// **'Always on'**
  String get pandaBreathModeOn;

  /// No description provided for @pandaBreathModeDrying.
  ///
  /// In en, this message translates to:
  /// **'Drying'**
  String get pandaBreathModeDrying;

  /// No description provided for @pandaBreathDryingLeft.
  ///
  /// In en, this message translates to:
  /// **'Drying, {minutes} min left'**
  String pandaBreathDryingLeft(int minutes);

  /// No description provided for @pandaBreathTarget.
  ///
  /// In en, this message translates to:
  /// **'Target temperature 0–{max} °C'**
  String pandaBreathTarget(int max);

  /// No description provided for @queueSettingsDispatchLabel.
  ///
  /// In en, this message translates to:
  /// **'Printer for any-model jobs'**
  String get queueSettingsDispatchLabel;

  /// No description provided for @queueSettingsDispatchDesc.
  ///
  /// In en, this message translates to:
  /// **'Which printer takes a job queued for a whole model. Busy or offline ones are skipped.'**
  String get queueSettingsDispatchDesc;

  /// No description provided for @queueSettingsDispatchFewestHours.
  ///
  /// In en, this message translates to:
  /// **'Fewest print hours'**
  String get queueSettingsDispatchFewestHours;

  /// No description provided for @queueSettingsDispatchMostHours.
  ///
  /// In en, this message translates to:
  /// **'Most print hours'**
  String get queueSettingsDispatchMostHours;

  /// No description provided for @queueSettingsDispatchLeastRecentlyUsed.
  ///
  /// In en, this message translates to:
  /// **'Idle the longest'**
  String get queueSettingsDispatchLeastRecentlyUsed;

  /// No description provided for @queueSettingsDispatchPriority.
  ///
  /// In en, this message translates to:
  /// **'Printer priority'**
  String get queueSettingsDispatchPriority;

  /// No description provided for @editPrinterDispatchPriority.
  ///
  /// In en, this message translates to:
  /// **'Priority for any-model jobs'**
  String get editPrinterDispatchPriority;

  /// No description provided for @editPrinterDispatchPriorityHelp.
  ///
  /// In en, this message translates to:
  /// **'Lowest number goes first, empty goes last. Applies when any-model jobs go by printer priority.'**
  String get editPrinterDispatchPriorityHelp;

  /// No description provided for @editPrinterDispatchPriorityInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number from 0 to 100000'**
  String get editPrinterDispatchPriorityInvalid;

  /// No description provided for @nozzleSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Position {position}'**
  String nozzleSheetTitle(int position);

  /// No description provided for @nozzleSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Nozzle'**
  String get nozzleSectionTitle;

  /// No description provided for @nozzleLabelDiameter.
  ///
  /// In en, this message translates to:
  /// **'Diameter'**
  String get nozzleLabelDiameter;

  /// No description provided for @nozzleLabelType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get nozzleLabelType;

  /// No description provided for @nozzleLabelFlow.
  ///
  /// In en, this message translates to:
  /// **'Flow'**
  String get nozzleLabelFlow;

  /// No description provided for @nozzleLabelStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get nozzleLabelStatus;

  /// No description provided for @nozzleLabelWear.
  ///
  /// In en, this message translates to:
  /// **'Wear'**
  String get nozzleLabelWear;

  /// No description provided for @nozzleLabelPrintTime.
  ///
  /// In en, this message translates to:
  /// **'Print time'**
  String get nozzleLabelPrintTime;

  /// No description provided for @nozzleLabelMaxTemp.
  ///
  /// In en, this message translates to:
  /// **'Max temp'**
  String get nozzleLabelMaxTemp;

  /// No description provided for @nozzleLabelSerial.
  ///
  /// In en, this message translates to:
  /// **'Serial'**
  String get nozzleLabelSerial;

  /// No description provided for @nozzleLabelFilament.
  ///
  /// In en, this message translates to:
  /// **'Filament'**
  String get nozzleLabelFilament;

  /// No description provided for @nozzleMaterialStainless.
  ///
  /// In en, this message translates to:
  /// **'Stainless steel'**
  String get nozzleMaterialStainless;

  /// No description provided for @nozzleMaterialHardened.
  ///
  /// In en, this message translates to:
  /// **'Hardened steel'**
  String get nozzleMaterialHardened;

  /// No description provided for @nozzleMaterialTungsten.
  ///
  /// In en, this message translates to:
  /// **'Tungsten carbide'**
  String get nozzleMaterialTungsten;

  /// No description provided for @nozzleStatusDocked.
  ///
  /// In en, this message translates to:
  /// **'Docked'**
  String get nozzleStatusDocked;

  /// No description provided for @nozzleStatusMounted.
  ///
  /// In en, this message translates to:
  /// **'On the toolhead'**
  String get nozzleStatusMounted;

  /// No description provided for @nozzleWearValue.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String nozzleWearValue(int percent);

  /// No description provided for @nozzleMaxTempValue.
  ///
  /// In en, this message translates to:
  /// **'{degrees} °C'**
  String nozzleMaxTempValue(int degrees);

  /// No description provided for @nozzleDiameterValue.
  ///
  /// In en, this message translates to:
  /// **'{diameter} mm'**
  String nozzleDiameterValue(String diameter);

  /// No description provided for @errEdgeAccessRequired.
  ///
  /// In en, this message translates to:
  /// **'The server is behind Cloudflare Access'**
  String get errEdgeAccessRequired;

  /// No description provided for @errEdgeAccessRejected.
  ///
  /// In en, this message translates to:
  /// **'Cloudflare Access did not accept the saved credential'**
  String get errEdgeAccessRejected;

  /// No description provided for @edgeAccessTitle.
  ///
  /// In en, this message translates to:
  /// **'Cloudflare Access'**
  String get edgeAccessTitle;

  /// No description provided for @edgeAccessSetUp.
  ///
  /// In en, this message translates to:
  /// **'Set up'**
  String get edgeAccessSetUp;

  /// No description provided for @edgeAccessServiceToken.
  ///
  /// In en, this message translates to:
  /// **'Service token'**
  String get edgeAccessServiceToken;

  /// No description provided for @edgeAccessServiceTokenHint.
  ///
  /// In en, this message translates to:
  /// **'Works in the background, so alerts and the watch keep working.'**
  String get edgeAccessServiceTokenHint;

  /// No description provided for @edgeAccessClientId.
  ///
  /// In en, this message translates to:
  /// **'Client ID'**
  String get edgeAccessClientId;

  /// No description provided for @edgeAccessClientSecret.
  ///
  /// In en, this message translates to:
  /// **'Client secret'**
  String get edgeAccessClientSecret;

  /// No description provided for @edgeAccessFor.
  ///
  /// In en, this message translates to:
  /// **'For {host}'**
  String edgeAccessFor(String host);

  /// No description provided for @edgeAccessConfigured.
  ///
  /// In en, this message translates to:
  /// **'Service token for {host}'**
  String edgeAccessConfigured(String host);

  /// No description provided for @edgeAccessSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get edgeAccessSave;

  /// No description provided for @edgeAccessRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get edgeAccessRemove;

  /// No description provided for @edgeAccessRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove Cloudflare Access?'**
  String get edgeAccessRemoveTitle;

  /// No description provided for @edgeAccessRemoveMessage.
  ///
  /// In en, this message translates to:
  /// **'The app cannot reach this server until you set it up again.'**
  String get edgeAccessRemoveMessage;

  /// No description provided for @edgeAccessRecommended.
  ///
  /// In en, this message translates to:
  /// **'Recommended'**
  String get edgeAccessRecommended;

  /// No description provided for @edgeAccessBrowser.
  ///
  /// In en, this message translates to:
  /// **'Browser sign-in'**
  String get edgeAccessBrowser;

  /// No description provided for @edgeAccessBrowserHint.
  ///
  /// In en, this message translates to:
  /// **'Expires. You sign in again by hand.'**
  String get edgeAccessBrowserHint;

  /// No description provided for @edgeAccessSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get edgeAccessSignIn;

  /// No description provided for @edgeAccessWarnTitle.
  ///
  /// In en, this message translates to:
  /// **'Browser sign-in expires'**
  String get edgeAccessWarnTitle;

  /// No description provided for @edgeAccessWarnMessage.
  ///
  /// In en, this message translates to:
  /// **'When the Cloudflare session ends, alerts, the ongoing notification, widgets and the watch stop working until you sign in again. A service token needs no sign-in. Some providers, Google among them, refuse sign-in in an embedded browser; use a service token then.'**
  String get edgeAccessWarnMessage;

  /// No description provided for @edgeAccessWarnConfirm.
  ///
  /// In en, this message translates to:
  /// **'Continue anyway'**
  String get edgeAccessWarnConfirm;

  /// No description provided for @edgeAccessWarnUseToken.
  ///
  /// In en, this message translates to:
  /// **'Use service token'**
  String get edgeAccessWarnUseToken;

  /// No description provided for @edgeAccessSignInFailed.
  ///
  /// In en, this message translates to:
  /// **'The page did not load.'**
  String get edgeAccessSignInFailed;

  /// No description provided for @edgeAccessConfiguredBrowser.
  ///
  /// In en, this message translates to:
  /// **'Browser sign-in for {host}'**
  String edgeAccessConfiguredBrowser(String host);

  /// No description provided for @notifEdgeSessionTitle.
  ///
  /// In en, this message translates to:
  /// **'Cloudflare session expired'**
  String get notifEdgeSessionTitle;

  /// No description provided for @notifEdgeSessionBody.
  ///
  /// In en, this message translates to:
  /// **'Alerts are off. Sign in again to turn them back on.'**
  String get notifEdgeSessionBody;

  /// No description provided for @notifEvtEdgeSession.
  ///
  /// In en, this message translates to:
  /// **'Cloudflare Access'**
  String get notifEvtEdgeSession;

  /// No description provided for @notifEvtEdgeSessionDesc.
  ///
  /// In en, this message translates to:
  /// **'When Cloudflare stops accepting the app\'s sign-in or service token and alerts stop'**
  String get notifEvtEdgeSessionDesc;

  /// No description provided for @edgeSessionBanner.
  ///
  /// In en, this message translates to:
  /// **'Cloudflare session expired'**
  String get edgeSessionBanner;

  /// No description provided for @notifEdgeTokenTitle.
  ///
  /// In en, this message translates to:
  /// **'Cloudflare refused the service token'**
  String get notifEdgeTokenTitle;

  /// No description provided for @notifEdgeTokenBody.
  ///
  /// In en, this message translates to:
  /// **'Alerts are off. Replace the service token to turn them back on.'**
  String get notifEdgeTokenBody;

  /// No description provided for @edgeTokenBanner.
  ///
  /// In en, this message translates to:
  /// **'Cloudflare refused the service token'**
  String get edgeTokenBanner;

  /// No description provided for @amsUnloadAll.
  ///
  /// In en, this message translates to:
  /// **'Unload all'**
  String get amsUnloadAll;

  /// No description provided for @amsUnloadAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Unload all slots?'**
  String get amsUnloadAllTitle;

  /// No description provided for @amsUnloadAllMessage.
  ///
  /// In en, this message translates to:
  /// **'The printer unloads every loaded slot of the {unit}, one after another. When it asks, pull the filament back out of the {unit} by hand, so stay at the printer.'**
  String amsUnloadAllMessage(String unit);

  /// No description provided for @amsUnloadAllStarted.
  ///
  /// In en, this message translates to:
  /// **'Unloading all loaded slots. When the printer asks, pull the filament out of the {unit} by hand.'**
  String amsUnloadAllStarted(String unit);

  /// No description provided for @amsUnloadAllNoneLoaded.
  ///
  /// In en, this message translates to:
  /// **'No slot has its filament in a hotend'**
  String get amsUnloadAllNoneLoaded;

  /// Toast after duplicating queue jobs: the copies made
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Added 1 copy to the end of the queue} other{Added {count} copies to the end of the queue}}'**
  String queueDuplicateAdded(int count);

  /// Toast after duplicating queue jobs when the server left some out
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Added 1 copy} other{Added {count} copies}}; {skipped, plural, =1{1 job can\'t be duplicated} other{{skipped} jobs can\'t be duplicated}}'**
  String queueDuplicateSkipped(int count, int skipped);

  /// No description provided for @queueDuplicateNone.
  ///
  /// In en, this message translates to:
  /// **'None of these can be duplicated'**
  String get queueDuplicateNone;

  /// Row menu entry and selection-bar tooltip that queues another copy of the job (queue duplicate).
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get queueDuplicate;

  /// Tooltip of the Maintenance app-bar icon that opens the log of resets.
  ///
  /// In en, this message translates to:
  /// **'Maintenance log'**
  String get maintenanceLog;

  /// Title of the maintenance log screen: the printer whose log is shown.
  ///
  /// In en, this message translates to:
  /// **'Log · {printer}'**
  String maintenanceLogTitle(String printer);

  /// No description provided for @maintenanceLogEmpty.
  ///
  /// In en, this message translates to:
  /// **'No maintenance has been logged for this printer yet'**
  String get maintenanceLogEmpty;

  /// Button under the maintenance log: how many entries are shown of how many the server holds.
  ///
  /// In en, this message translates to:
  /// **'Load more · {shown} of {total}'**
  String maintenanceLogLoadMore(int shown, int total);

  /// The printer's running hours when a task was reset, in a log row.
  ///
  /// In en, this message translates to:
  /// **'{hours} h'**
  String maintenanceLogHours(int hours);

  /// No description provided for @maintenanceLogExportPrinter.
  ///
  /// In en, this message translates to:
  /// **'Export CSV, this printer'**
  String get maintenanceLogExportPrinter;

  /// No description provided for @maintenanceLogExportAll.
  ///
  /// In en, this message translates to:
  /// **'Export CSV, all printers'**
  String get maintenanceLogExportAll;

  /// No description provided for @maintenanceLogCleanUpPrinter.
  ///
  /// In en, this message translates to:
  /// **'Clean up, this printer…'**
  String get maintenanceLogCleanUpPrinter;

  /// No description provided for @maintenanceLogCleanUpAll.
  ///
  /// In en, this message translates to:
  /// **'Clean up, all printers…'**
  String get maintenanceLogCleanUpAll;

  /// No description provided for @maintenanceLogSaved.
  ///
  /// In en, this message translates to:
  /// **'Log saved: {name}'**
  String maintenanceLogSaved(String name);

  /// No description provided for @maintenanceLogCleanUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete old log entries?'**
  String get maintenanceLogCleanUpTitle;

  /// No description provided for @maintenanceLogCleanUpMessage.
  ///
  /// In en, this message translates to:
  /// **'Permanently deletes the entries of {printer} older than the age you choose. The last day always stays, and the tasks\' counters are not changed. Export the log first to keep a copy.'**
  String maintenanceLogCleanUpMessage(String printer);

  /// No description provided for @maintenanceLogCleanUpMessageAll.
  ///
  /// In en, this message translates to:
  /// **'Permanently deletes the entries of every printer you can see that are older than the age you choose. The last day always stays, and the tasks\' counters are not changed. Export the log first to keep a copy.'**
  String get maintenanceLogCleanUpMessageAll;

  /// A choice of how old log entries must be to be cleaned up.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, one{{days} day} other{{days} days}}'**
  String maintenanceLogAge(int days);

  /// No description provided for @maintenanceLogCleanedUp.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No entries deleted} =1{Deleted 1 entry} other{Deleted {count} entries}}'**
  String maintenanceLogCleanedUp(int count);

  /// No description provided for @maintenanceLogDeleteEntryTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this log entry?'**
  String get maintenanceLogDeleteEntryTitle;

  /// No description provided for @maintenanceLogDeleteEntryMessage.
  ///
  /// In en, this message translates to:
  /// **'“{task}” from {date} is permanently removed from the log. The task\'s last reset stays as it is: deleting the entry does not undo it.'**
  String maintenanceLogDeleteEntryMessage(String task, String date);

  /// No description provided for @maintenanceLogEntryDeleted.
  ///
  /// In en, this message translates to:
  /// **'Log entry deleted'**
  String get maintenanceLogEntryDeleted;

  /// No description provided for @maintenanceLogDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get maintenanceLogDelete;

  /// The oldest choice of the log cleanup, one year in days.
  ///
  /// In en, this message translates to:
  /// **'1 year'**
  String get maintenanceLogYear;

  /// Title of the spool scanner when it offers both the camera and NFC.
  ///
  /// In en, this message translates to:
  /// **'Scan a spool'**
  String get spoolScanTitle;

  /// Segment of the spool scanner's switch: read a QR code with the camera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get spoolScanModeCamera;

  /// Segment of the spool scanner's switch: read the spool's NFC tag.
  ///
  /// In en, this message translates to:
  /// **'NFC'**
  String get spoolScanModeNfc;

  /// No description provided for @spoolScanNfcHint.
  ///
  /// In en, this message translates to:
  /// **'Hold the spool to the back of the phone'**
  String get spoolScanNfcHint;

  /// No description provided for @spoolScanNfcHelp.
  ///
  /// In en, this message translates to:
  /// **'Its tag is read where the NFC antenna is, usually near the camera.'**
  String get spoolScanNfcHelp;

  /// No description provided for @spoolScanNfcOff.
  ///
  /// In en, this message translates to:
  /// **'NFC is off'**
  String get spoolScanNfcOff;

  /// No description provided for @spoolScanNfcOffHelp.
  ///
  /// In en, this message translates to:
  /// **'Turn it on in the system settings to scan tags.'**
  String get spoolScanNfcOffHelp;

  /// No description provided for @spoolScanNfcOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get spoolScanNfcOpenSettings;

  /// No description provided for @spoolScanTagUnknown.
  ///
  /// In en, this message translates to:
  /// **'No spool has this tag'**
  String get spoolScanTagUnknown;

  /// {tag} is the tag's number, upper-case hex.
  ///
  /// In en, this message translates to:
  /// **'Tag {tag} is not linked to any spool in Filaments. Link it with SpoolBuddy, then try again.'**
  String spoolScanTagUnknownHelp(String tag);

  /// Shown after a tag was read; {name} is the spool's name.
  ///
  /// In en, this message translates to:
  /// **'Opening {name}'**
  String spoolScanOpening(String name);

  /// Label of the printer select of the maintenance log, shown when there are too many printers for chips.
  ///
  /// In en, this message translates to:
  /// **'Printer'**
  String get maintenanceLogPrinter;

  /// No description provided for @externalSpoolShort.
  ///
  /// In en, this message translates to:
  /// **'E'**
  String get externalSpoolShort;

  /// No description provided for @announcementsSourceMobile.
  ///
  /// In en, this message translates to:
  /// **'Mobile app'**
  String get announcementsSourceMobile;

  /// No description provided for @appUpdateTitle.
  ///
  /// In en, this message translates to:
  /// **'New app version available'**
  String get appUpdateTitle;

  /// No description provided for @appUpdateBody.
  ///
  /// In en, this message translates to:
  /// **'Available on Google Play.'**
  String get appUpdateBody;

  /// No description provided for @appUpdateDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading…'**
  String get appUpdateDownloading;

  /// No description provided for @appUpdateButton.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get appUpdateButton;

  /// No description provided for @appUpdateReady.
  ///
  /// In en, this message translates to:
  /// **'Update downloaded'**
  String get appUpdateReady;

  /// No description provided for @appUpdateRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get appUpdateRestart;

  /// Button opening makerworld.com in a browser tab inside the app
  ///
  /// In en, this message translates to:
  /// **'Browse MakerWorld'**
  String get mwBrowse;

  /// Line above the model link field, under the Browse MakerWorld button
  ///
  /// In en, this message translates to:
  /// **'Or paste a model link'**
  String get mwOrPaste;

  /// Button under the MakerWorld page in the browser tab; returns to the app with the model on screen
  ///
  /// In en, this message translates to:
  /// **'Import to Bambuddy'**
  String get mwImportToBambuddy;

  /// Label above the print profile that the model link points at
  ///
  /// In en, this message translates to:
  /// **'Selected on MakerWorld'**
  String get mwSelectedOnMakerworld;

  /// Shown when Import to Bambuddy was tapped on a MakerWorld page that is not a model
  ///
  /// In en, this message translates to:
  /// **'Open a model page first'**
  String get mwNotAModel;

  /// No description provided for @mappingAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get mappingAuto;

  /// No description provided for @mappingNeedsShort.
  ///
  /// In en, this message translates to:
  /// **'Needs:'**
  String get mappingNeedsShort;

  /// No description provided for @amsLoadAms3pEmpty.
  ///
  /// In en, this message translates to:
  /// **'Slot {slot} holds no filament. Put a spool in the slot, set its filament, then load again.'**
  String amsLoadAms3pEmpty(int slot);

  /// No description provided for @maintenanceIntervalPrints.
  ///
  /// In en, this message translates to:
  /// **'Number of prints'**
  String get maintenanceIntervalPrints;

  /// No description provided for @maintenanceIntervalGrams.
  ///
  /// In en, this message translates to:
  /// **'Filament (g)'**
  String get maintenanceIntervalGrams;

  /// No description provided for @maintenanceEveryPrints.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Every print} other{Every {count} prints}}'**
  String maintenanceEveryPrints(int count);

  /// No description provided for @maintenanceEveryWeight.
  ///
  /// In en, this message translates to:
  /// **'Every {weight}'**
  String maintenanceEveryWeight(String weight);

  /// No description provided for @maintenanceDurationPrints.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} print} other{{count} prints}}'**
  String maintenanceDurationPrints(int count);

  /// No description provided for @maintenanceDurationDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} day} other{{count} days}}'**
  String maintenanceDurationDays(int count);

  /// No description provided for @maintenanceDurationWeeks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} week} other{{count} weeks}}'**
  String maintenanceDurationWeeks(int count);

  /// No description provided for @maintenanceDurationMonths.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} month} other{{count} months}}'**
  String maintenanceDurationMonths(int count);

  /// No description provided for @maintenanceDueToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get maintenanceDueToday;

  /// No description provided for @maintenanceOverdueNow.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get maintenanceOverdueNow;

  /// No description provided for @maintenanceTimeLeft.
  ///
  /// In en, this message translates to:
  /// **'{duration} left'**
  String maintenanceTimeLeft(String duration);

  /// No description provided for @maintenanceDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get maintenanceDisabled;

  /// No description provided for @archivePurgeFavoritesKept.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 favorite is kept} other{{count} favorites are kept}}'**
  String archivePurgeFavoritesKept(int count);

  /// No description provided for @inventorySpoolAssignedWaitsPrinter.
  ///
  /// In en, this message translates to:
  /// **'Assigned. The slot will be configured when the printer is back online.'**
  String get inventorySpoolAssignedWaitsPrinter;

  /// No description provided for @inventorySpoolAssignedWaitsSpool.
  ///
  /// In en, this message translates to:
  /// **'Assigned. The slot will be configured when you insert the spool.'**
  String get inventorySpoolAssignedWaitsSpool;

  /// No description provided for @queueSettingsRereadSpoolsTitle.
  ///
  /// In en, this message translates to:
  /// **'Read new spools before a job'**
  String get queueSettingsRereadSpoolsTitle;

  /// No description provided for @queueSettingsRereadSpoolsDesc.
  ///
  /// In en, this message translates to:
  /// **'Reads AMS spools loaded during a print. Holds the printer for up to 2 minutes.'**
  String get queueSettingsRereadSpoolsDesc;

  /// No description provided for @printerCardLayoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Printer card layout'**
  String get printerCardLayoutTitle;

  /// No description provided for @printerCardLayoutPreview.
  ///
  /// In en, this message translates to:
  /// **'Printers screen with one printer and an AMS'**
  String get printerCardLayoutPreview;

  /// No description provided for @printerCardLayoutStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get printerCardLayoutStandard;

  /// No description provided for @printerCardLayoutStandardDesc.
  ///
  /// In en, this message translates to:
  /// **'Labelled controls. Filament under Details.'**
  String get printerCardLayoutStandardDesc;

  /// No description provided for @printerCardLayoutDense.
  ///
  /// In en, this message translates to:
  /// **'Dense'**
  String get printerCardLayoutDense;

  /// No description provided for @printerCardLayoutDenseDesc.
  ///
  /// In en, this message translates to:
  /// **'State in the printer icon, tools in one row, filament always shown.'**
  String get printerCardLayoutDenseDesc;

  /// No description provided for @ctrlFans.
  ///
  /// In en, this message translates to:
  /// **'Fans'**
  String get ctrlFans;

  /// No description provided for @amsViewTitle.
  ///
  /// In en, this message translates to:
  /// **'AMS filament view'**
  String get amsViewTitle;

  /// No description provided for @amsViewHint.
  ///
  /// In en, this message translates to:
  /// **'How the filament slots are drawn on every printer card.'**
  String get amsViewHint;

  /// No description provided for @amsViewList.
  ///
  /// In en, this message translates to:
  /// **'Detailed list'**
  String get amsViewList;

  /// No description provided for @amsViewListDesc.
  ///
  /// In en, this message translates to:
  /// **'One line per slot with the filament name.'**
  String get amsViewListDesc;

  /// No description provided for @amsViewTiles.
  ///
  /// In en, this message translates to:
  /// **'Tiles'**
  String get amsViewTiles;

  /// No description provided for @amsViewTilesDesc.
  ///
  /// In en, this message translates to:
  /// **'Colour, material, name and amount.'**
  String get amsViewTilesDesc;

  /// No description provided for @amsViewShort.
  ///
  /// In en, this message translates to:
  /// **'Short tiles'**
  String get amsViewShort;

  /// No description provided for @amsViewShortDesc.
  ///
  /// In en, this message translates to:
  /// **'Colour, material and amount, no name.'**
  String get amsViewShortDesc;

  /// No description provided for @amsQuickLook.
  ///
  /// In en, this message translates to:
  /// **'Detailed filament list'**
  String get amsQuickLook;

  /// No description provided for @editPrinterPlateClear.
  ///
  /// In en, this message translates to:
  /// **'Require plate clear'**
  String get editPrinterPlateClear;

  /// No description provided for @editPrinterPlateClearFollowOn.
  ///
  /// In en, this message translates to:
  /// **'Follow setting (on)'**
  String get editPrinterPlateClearFollowOn;

  /// No description provided for @editPrinterPlateClearFollowOff.
  ///
  /// In en, this message translates to:
  /// **'Follow setting (off)'**
  String get editPrinterPlateClearFollowOff;

  /// No description provided for @editPrinterPlateClearOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get editPrinterPlateClearOn;

  /// No description provided for @editPrinterPlateClearOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get editPrinterPlateClearOff;

  /// No description provided for @editPrinterPlateClearHelp.
  ///
  /// In en, this message translates to:
  /// **'Overrides the server setting for this printer. Off suits a printer with an automatic plate changer.'**
  String get editPrinterPlateClearHelp;

  /// No description provided for @editPrinterPlateCapacity.
  ///
  /// In en, this message translates to:
  /// **'Plate changer capacity'**
  String get editPrinterPlateCapacity;

  /// No description provided for @editPrinterPlateCapacityHelp.
  ///
  /// In en, this message translates to:
  /// **'Plates the changer holds. Leave empty for no changer.'**
  String get editPrinterPlateCapacityHelp;

  /// No description provided for @editPrinterPlateCapacityInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number from 1 to 999'**
  String get editPrinterPlateCapacityInvalid;

  /// No description provided for @editPrinterPlateShowCount.
  ///
  /// In en, this message translates to:
  /// **'Show the count on the card'**
  String get editPrinterPlateShowCount;

  /// No description provided for @editPrinterPlateShowCountHelp.
  ///
  /// In en, this message translates to:
  /// **'An empty changer is shown regardless.'**
  String get editPrinterPlateShowCountHelp;

  /// No description provided for @plateRefillAction.
  ///
  /// In en, this message translates to:
  /// **'Refill'**
  String get plateRefillAction;

  /// No description provided for @plateRefillTitle.
  ///
  /// In en, this message translates to:
  /// **'Refill the plate changer?'**
  String get plateRefillTitle;

  /// No description provided for @plateRefillBody.
  ///
  /// In en, this message translates to:
  /// **'Sets the count of {printer} back to {capacity}. Queued jobs for this printer start again.'**
  String plateRefillBody(String printer, int capacity);

  /// No description provided for @plateRefilledSnack.
  ///
  /// In en, this message translates to:
  /// **'Plate changer refilled'**
  String get plateRefilledSnack;

  /// No description provided for @plateChangerLast.
  ///
  /// In en, this message translates to:
  /// **'Last plate · {remaining}/{capacity}'**
  String plateChangerLast(int remaining, int capacity);

  /// No description provided for @plateChangerEmpty.
  ///
  /// In en, this message translates to:
  /// **'Changer empty · {remaining}/{capacity}'**
  String plateChangerEmpty(int remaining, int capacity);

  /// No description provided for @plateChangerLabel.
  ///
  /// In en, this message translates to:
  /// **'Plate changer: {remaining} of {capacity} left. Tap to refill.'**
  String plateChangerLabel(int remaining, int capacity);

  /// No description provided for @queueOptClearsPlate.
  ///
  /// In en, this message translates to:
  /// **'Clears its plate'**
  String get queueOptClearsPlate;

  /// No description provided for @queueClearsPlateSome.
  ///
  /// In en, this message translates to:
  /// **'Clears its plate on some printers'**
  String get queueClearsPlateSome;

  /// No description provided for @queueTodoTab.
  ///
  /// In en, this message translates to:
  /// **'To do'**
  String get queueTodoTab;

  /// No description provided for @queueTodoTabLabel.
  ///
  /// In en, this message translates to:
  /// **'To do: {count}'**
  String queueTodoTabLabel(int count);

  /// No description provided for @queueTodoEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing to do. The queue is not waiting on anyone.'**
  String get queueTodoEmpty;

  /// No description provided for @queueTodoPlateClear.
  ///
  /// In en, this message translates to:
  /// **'Confirm the plate is clear'**
  String get queueTodoPlateClear;

  /// No description provided for @queueTodoPlateChangerEmpty.
  ///
  /// In en, this message translates to:
  /// **'Plate changer empty'**
  String get queueTodoPlateChangerEmpty;

  /// No description provided for @queueTodoLoadFilament.
  ///
  /// In en, this message translates to:
  /// **'Load filament'**
  String get queueTodoLoadFilament;

  /// No description provided for @queueTodoLoadFilamentOn.
  ///
  /// In en, this message translates to:
  /// **'Load filament on {printers}'**
  String queueTodoLoadFilamentOn(String printers);

  /// No description provided for @queueTodoReplaceSpool.
  ///
  /// In en, this message translates to:
  /// **'Replace spool'**
  String get queueTodoReplaceSpool;

  /// No description provided for @queueTodoReplaceSpoolOn.
  ///
  /// In en, this message translates to:
  /// **'Replace spool on {printers}'**
  String queueTodoReplaceSpoolOn(String printers);

  /// No description provided for @queueTodoOr.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get queueTodoOr;

  /// No description provided for @queueTodoStartStaged.
  ///
  /// In en, this message translates to:
  /// **'Start the staged job'**
  String get queueTodoStartStaged;

  /// No description provided for @queueTodoSensor.
  ///
  /// In en, this message translates to:
  /// **'Blocked by a sensor'**
  String get queueTodoSensor;

  /// No description provided for @queueTodoPowerOnFailed.
  ///
  /// In en, this message translates to:
  /// **'Printer did not power on'**
  String get queueTodoPowerOnFailed;

  /// No description provided for @queueTodoUnknown.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get queueTodoUnknown;

  /// No description provided for @queueTodoJobs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 job} other{{count} jobs}}'**
  String queueTodoJobs(int count);

  /// No description provided for @queueTodoNoStock.
  ///
  /// In en, this message translates to:
  /// **'none left in inventory'**
  String get queueTodoNoStock;

  /// No description provided for @queueTodoShortPlain.
  ///
  /// In en, this message translates to:
  /// **'Not enough {filament}'**
  String queueTodoShortPlain(String filament);

  /// No description provided for @queueTodoShortIn.
  ///
  /// In en, this message translates to:
  /// **'Not enough {filament} in {slots}'**
  String queueTodoShortIn(String filament, String slots);

  /// No description provided for @queueTodoShortHas.
  ///
  /// In en, this message translates to:
  /// **'Not enough {filament}: {slots} has {remaining} g'**
  String queueTodoShortHas(String filament, String slots, int remaining);

  /// No description provided for @queueTodoShortNeeds.
  ///
  /// In en, this message translates to:
  /// **'Not enough {filament}: {slots} has {remaining} g, the job needs {required} g'**
  String queueTodoShortNeeds(
    String filament,
    String slots,
    int remaining,
    int required,
  );

  /// Under a printer a file cannot be sent to: the model the file was sliced for
  ///
  /// In en, this message translates to:
  /// **'incompatible with {model} G-code'**
  String queuePrinterWrongGcode(String model);

  /// Error under the printer select of a queued job whose printer cannot run its file
  ///
  /// In en, this message translates to:
  /// **'Sliced for {sliced}, cannot print on {model}'**
  String queuePrinterWrongGcodeNote(String sliced, String model);

  /// Watch printer picker: this printer's model cannot run the job's file
  ///
  /// In en, this message translates to:
  /// **'Other model'**
  String get wearPrinterOtherModel;

  /// Spool form: lowest nozzle temperature of the spool, in °C
  ///
  /// In en, this message translates to:
  /// **'Nozzle min.'**
  String get inventoryFieldNozzleMin;

  /// Spool form: highest nozzle temperature, beside the lowest
  ///
  /// In en, this message translates to:
  /// **'Max.'**
  String get inventoryFieldNozzleMax;

  /// Under the nozzle temperature fields when the slicer preset filled them
  ///
  /// In en, this message translates to:
  /// **'From preset'**
  String get inventoryNozzleFromPreset;

  /// Error: only one end of the nozzle temperature range is filled in
  ///
  /// In en, this message translates to:
  /// **'Enter both temperatures or neither'**
  String get inventoryNozzleIncomplete;

  /// Error: the nozzle temperature range is not whole degrees from 1 to 500 in ascending order
  ///
  /// In en, this message translates to:
  /// **'Whole degrees 1–500, min. not above max.'**
  String get inventoryNozzleInvalid;

  /// Slice form card: the nozzle choice of a single-nozzle printer
  ///
  /// In en, this message translates to:
  /// **'Nozzle'**
  String get sliceNozzle;

  /// Slice form card and sheet: the nozzle choices of a dual-nozzle printer
  ///
  /// In en, this message translates to:
  /// **'Nozzles'**
  String get sliceNozzles;

  /// Nozzle card: the flow was read off this printer
  ///
  /// In en, this message translates to:
  /// **'As fitted on {name}'**
  String sliceNozzleAsFitted(String name);

  /// Nozzle card: no online printer says which flow its nozzle is
  ///
  /// In en, this message translates to:
  /// **'No printer reports its flow'**
  String get sliceNozzleFlowUnknown;

  /// Heading of the flow choice in the nozzle sheet
  ///
  /// In en, this message translates to:
  /// **'Flow'**
  String get sliceNozzleFlowSection;

  /// Heading of the per-filament nozzle side in the nozzle sheet
  ///
  /// In en, this message translates to:
  /// **'Side per filament'**
  String get sliceNozzleSideSection;

  /// Left nozzle
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get sliceSideLeft;

  /// Right nozzle
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get sliceSideRight;

  /// The server picks the nozzle side
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get sliceSideAuto;

  /// Auto, naming the side the nozzle sizes decide
  ///
  /// In en, this message translates to:
  /// **'Auto: {side}'**
  String sliceSideAutoTo(String side);

  /// Warning under a filament's side: the nozzle there is another size
  ///
  /// In en, this message translates to:
  /// **'{printer} has a {size} mm nozzle there, the profile is for {profile} mm'**
  String sliceNozzleMisfit(String printer, String size, String profile);

  /// The same warning on the closed nozzle card
  ///
  /// In en, this message translates to:
  /// **'Filament {n}, {side}: {size} mm nozzle, profile {profile} mm'**
  String sliceNozzleMisfitRow(
    String n,
    String side,
    String size,
    String profile,
  );

  /// No description provided for @queueLabelField.
  ///
  /// In en, this message translates to:
  /// **'Label'**
  String get queueLabelField;

  /// No description provided for @queueLabelPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'e.g. #7652'**
  String get queueLabelPlaceholder;

  /// No description provided for @queueLabelFilterHint.
  ///
  /// In en, this message translates to:
  /// **'Filter by label'**
  String get queueLabelFilterHint;

  /// No description provided for @queueLabelSet.
  ///
  /// In en, this message translates to:
  /// **'Set to'**
  String get queueLabelSet;

  /// No description provided for @queueLabelRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get queueLabelRemove;

  /// No description provided for @queueLabelSemantic.
  ///
  /// In en, this message translates to:
  /// **'Label: {label}'**
  String queueLabelSemantic(String label);

  /// No description provided for @queueHistoryClearLabelledMessage.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Remove the 1 job shown by this filter from the history?} other{Remove the {count} jobs shown by this filter from the history?}}'**
  String queueHistoryClearLabelledMessage(int count);

  /// No description provided for @projectFileDoneOfTarget.
  ///
  /// In en, this message translates to:
  /// **'Done {done} / {target}'**
  String projectFileDoneOfTarget(int done, int target);

  /// No description provided for @projectFileDoneCount.
  ///
  /// In en, this message translates to:
  /// **'Done: {count}'**
  String projectFileDoneCount(int count);

  /// No description provided for @projectFilePrinting.
  ///
  /// In en, this message translates to:
  /// **'{count} printing'**
  String projectFilePrinting(int count);

  /// No description provided for @projectFileQueued.
  ///
  /// In en, this message translates to:
  /// **'{count} queued'**
  String projectFileQueued(int count);

  /// No description provided for @projectFileFailed.
  ///
  /// In en, this message translates to:
  /// **'{count} failed'**
  String projectFileFailed(int count);

  /// No description provided for @projectFileRejected.
  ///
  /// In en, this message translates to:
  /// **'{count} rejected'**
  String projectFileRejected(int count);

  /// No description provided for @projectPlannedSets.
  ///
  /// In en, this message translates to:
  /// **'{count} planned'**
  String projectPlannedSets(int count);

  /// No description provided for @projectFileFilterLabel.
  ///
  /// In en, this message translates to:
  /// **'Print status'**
  String get projectFileFilterLabel;

  /// No description provided for @projectFileFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get projectFileFilterAll;

  /// No description provided for @projectFileFilterNotStarted.
  ///
  /// In en, this message translates to:
  /// **'Not started'**
  String get projectFileFilterNotStarted;

  /// No description provided for @projectFileFilterQueued.
  ///
  /// In en, this message translates to:
  /// **'Queued'**
  String get projectFileFilterQueued;

  /// No description provided for @projectFileFilterPrinting.
  ///
  /// In en, this message translates to:
  /// **'Printing'**
  String get projectFileFilterPrinting;

  /// No description provided for @projectFileFilterFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get projectFileFilterFailed;

  /// No description provided for @projectFileFilterDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get projectFileFilterDone;

  /// No description provided for @projectFileFilterRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get projectFileFilterRemaining;

  /// No description provided for @projectFileFilterOption.
  ///
  /// In en, this message translates to:
  /// **'{name} ({count})'**
  String projectFileFilterOption(String name, int count);

  /// No description provided for @projectFileFilterNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No files match the filter.'**
  String get projectFileFilterNoMatch;

  /// No description provided for @queueVersions.
  ///
  /// In en, this message translates to:
  /// **'Versions'**
  String get queueVersions;

  /// No description provided for @queueVersionsNote.
  ///
  /// In en, this message translates to:
  /// **'These versions were set when the job was queued. Cancel it and queue it again to change them.'**
  String get queueVersionsNote;

  /// No description provided for @fmVersionsDeleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete all versions'**
  String get fmVersionsDeleteAll;

  /// No description provided for @fmVersionsDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'This deletes all {count} versions of “{name}”.'**
  String fmVersionsDeleteConfirm(int count, String name);

  /// No description provided for @fmVersionsDeleteElsewhere.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} of them is in another folder.} other{{count} of them are in other folders.}}'**
  String fmVersionsDeleteElsewhere(int count);

  /// No description provided for @fmVersionsUngroupConfirm.
  ///
  /// In en, this message translates to:
  /// **'The {count} versions of “{name}” become separate files again. No file is deleted.'**
  String fmVersionsUngroupConfirm(int count, String name);

  /// No description provided for @fmVersionsRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from group'**
  String get fmVersionsRemove;

  /// No description provided for @fmVersionsRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed from the group'**
  String get fmVersionsRemoved;

  /// No description provided for @fmVersionsLocked.
  ///
  /// In en, this message translates to:
  /// **'You may not change this group'**
  String get fmVersionsLocked;

  /// No description provided for @fmVersionsDeleteDenied.
  ///
  /// In en, this message translates to:
  /// **'You may not delete every version'**
  String get fmVersionsDeleteDenied;

  /// No description provided for @fmVersionsInFolder.
  ///
  /// In en, this message translates to:
  /// **'in {folder}'**
  String fmVersionsInFolder(String folder);

  /// No description provided for @fmVersionsInRoot.
  ///
  /// In en, this message translates to:
  /// **'in the library root'**
  String get fmVersionsInRoot;

  /// No description provided for @fmVersionsElsewhere.
  ///
  /// In en, this message translates to:
  /// **'in another folder'**
  String get fmVersionsElsewhere;

  /// No description provided for @fmVersionsMixed.
  ///
  /// In en, this message translates to:
  /// **'Mixed'**
  String get fmVersionsMixed;

  /// No description provided for @fmVersionsPartialTitle.
  ///
  /// In en, this message translates to:
  /// **'Add as one job?'**
  String get fmVersionsPartialTitle;

  /// No description provided for @fmVersionsPartialMessage.
  ///
  /// In en, this message translates to:
  /// **'{selected} of {total} versions of “{name}” are selected. Add all {total} as one job with printer alternatives?'**
  String fmVersionsPartialMessage(int selected, int total, String name);

  /// No description provided for @fmVersionsAsOneJob.
  ///
  /// In en, this message translates to:
  /// **'As one job'**
  String get fmVersionsAsOneJob;

  /// No description provided for @fmVersionsSelectedOnly.
  ///
  /// In en, this message translates to:
  /// **'Selected only'**
  String get fmVersionsSelectedOnly;

  /// No description provided for @preheatHeating.
  ///
  /// In en, this message translates to:
  /// **'Preheating'**
  String get preheatHeating;

  /// No description provided for @preheatSoaking.
  ///
  /// In en, this message translates to:
  /// **'Heat soak'**
  String get preheatSoaking;

  /// No description provided for @preheatSoakLeft.
  ///
  /// In en, this message translates to:
  /// **'{time} left'**
  String preheatSoakLeft(String time);

  /// No description provided for @preheatBed.
  ///
  /// In en, this message translates to:
  /// **'Bed {now} / {target} °C'**
  String preheatBed(String now, int target);

  /// No description provided for @preheatChamber.
  ///
  /// In en, this message translates to:
  /// **'Chamber {now} / {target} °C'**
  String preheatChamber(String now, int target);

  /// No description provided for @preheatStartNow.
  ///
  /// In en, this message translates to:
  /// **'Start now'**
  String get preheatStartNow;

  /// No description provided for @preheatGone.
  ///
  /// In en, this message translates to:
  /// **'The job is no longer preheating'**
  String get preheatGone;

  /// No description provided for @preheatShortChamber.
  ///
  /// In en, this message translates to:
  /// **'Chamber reached {reached} of {target} °C, starting anyway'**
  String preheatShortChamber(int reached, int target);

  /// No description provided for @preheatShortBed.
  ///
  /// In en, this message translates to:
  /// **'Bed reached {reached} of {target} °C, starting anyway'**
  String preheatShortBed(int reached, int target);

  /// No description provided for @preheatNoteChamber.
  ///
  /// In en, this message translates to:
  /// **'After {minutes} min of preheating the chamber was at {reached} of {target} °C. Sent anyway.'**
  String preheatNoteChamber(int minutes, int reached, int target);

  /// No description provided for @preheatNoteBed.
  ///
  /// In en, this message translates to:
  /// **'After {minutes} min of preheating the bed was at {reached} of {target} °C. Sent anyway.'**
  String preheatNoteBed(int minutes, int reached, int target);

  /// No description provided for @threedfpDescription.
  ///
  /// In en, this message translates to:
  /// **'Look up filaments by barcode and see store prices with a Reorder link in the spool form. Every user connects their own account; a free account allows 100 lookups a month.'**
  String get threedfpDescription;

  /// No description provided for @threedfpConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get threedfpConnected;

  /// No description provided for @threedfpConnectedAs.
  ///
  /// In en, this message translates to:
  /// **'Connected as {email}'**
  String threedfpConnectedAs(String email);

  /// No description provided for @threedfpConnectedToast.
  ///
  /// In en, this message translates to:
  /// **'Connected to 3D Filament Profiles'**
  String get threedfpConnectedToast;

  /// No description provided for @threedfpPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan: {plan}'**
  String threedfpPlan(String plan);

  /// No description provided for @threedfpPlanFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get threedfpPlanFree;

  /// No description provided for @threedfpPlanApi.
  ///
  /// In en, this message translates to:
  /// **'API access'**
  String get threedfpPlanApi;

  /// No description provided for @threedfpQuota.
  ///
  /// In en, this message translates to:
  /// **'{remaining} of {limit} requests left this month'**
  String threedfpQuota(int remaining, int limit);

  /// No description provided for @threedfpSyncNeedsApi.
  ///
  /// In en, this message translates to:
  /// **'Spool sync needs API access on 3D Filament Profiles.'**
  String get threedfpSyncNeedsApi;

  /// No description provided for @threedfpUpgrade.
  ///
  /// In en, this message translates to:
  /// **'Get API access'**
  String get threedfpUpgrade;

  /// No description provided for @threedfpDisconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get threedfpDisconnect;

  /// No description provided for @threedfpDisconnected.
  ///
  /// In en, this message translates to:
  /// **'Disconnected from 3D Filament Profiles'**
  String get threedfpDisconnected;

  /// No description provided for @threedfpDeviceInstruction.
  ///
  /// In en, this message translates to:
  /// **'Open 3D Filament Profiles, check that it shows this code, and approve. Bambuddy connects as soon as you do.'**
  String get threedfpDeviceInstruction;

  /// No description provided for @threedfpDeviceOpen.
  ///
  /// In en, this message translates to:
  /// **'Open 3D Filament Profiles'**
  String get threedfpDeviceOpen;

  /// No description provided for @threedfpDeviceWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for approval… (code expires in {time})'**
  String threedfpDeviceWaiting(String time);

  /// No description provided for @threedfpStartFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not start connecting to 3D Filament Profiles.'**
  String get threedfpStartFailed;

  /// No description provided for @threedfpDenied.
  ///
  /// In en, this message translates to:
  /// **'The connection was denied on 3D Filament Profiles.'**
  String get threedfpDenied;

  /// No description provided for @threedfpExpired.
  ///
  /// In en, this message translates to:
  /// **'The code expired. Tap Connect to try again.'**
  String get threedfpExpired;

  /// No description provided for @threedfpPollFailed.
  ///
  /// In en, this message translates to:
  /// **'Lost contact while waiting for approval. Please try again.'**
  String get threedfpPollFailed;

  /// No description provided for @threedfpAccountFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the account details from 3D Filament Profiles.'**
  String get threedfpAccountFailed;

  /// No description provided for @threedfpDisconnectFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not disconnect from 3D Filament Profiles.'**
  String get threedfpDisconnectFailed;

  /// No description provided for @threedfpPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Barcode, filament ID or link'**
  String get threedfpPlaceholder;

  /// No description provided for @threedfpLookup.
  ///
  /// In en, this message translates to:
  /// **'Look up'**
  String get threedfpLookup;

  /// No description provided for @threedfpPick.
  ///
  /// In en, this message translates to:
  /// **'Several filaments match. Pick one:'**
  String get threedfpPick;

  /// No description provided for @threedfpNoResults.
  ///
  /// In en, this message translates to:
  /// **'Nothing found on 3D Filament Profiles.'**
  String get threedfpNoResults;

  /// No description provided for @threedfpApplied.
  ///
  /// In en, this message translates to:
  /// **'Filled in from 3D Filament Profiles'**
  String get threedfpApplied;

  /// No description provided for @threedfpLinkedTo.
  ///
  /// In en, this message translates to:
  /// **'Linked to 3D Filament Profiles filament #{id}'**
  String threedfpLinkedTo(int id);

  /// No description provided for @threedfpViewOn.
  ///
  /// In en, this message translates to:
  /// **'View on 3D Filament Profiles'**
  String get threedfpViewOn;

  /// No description provided for @threedfpUnlink.
  ///
  /// In en, this message translates to:
  /// **'Unlink'**
  String get threedfpUnlink;

  /// No description provided for @threedfpReorder.
  ///
  /// In en, this message translates to:
  /// **'Reorder'**
  String get threedfpReorder;

  /// No description provided for @threedfpNoStores.
  ///
  /// In en, this message translates to:
  /// **'No store price known.'**
  String get threedfpNoStores;

  /// No description provided for @threedfpDiscontinued.
  ///
  /// In en, this message translates to:
  /// **'Discontinued'**
  String get threedfpDiscontinued;

  /// No description provided for @threedfpInStock.
  ///
  /// In en, this message translates to:
  /// **'in stock'**
  String get threedfpInStock;

  /// No description provided for @threedfpOutOfStock.
  ///
  /// In en, this message translates to:
  /// **'out of stock'**
  String get threedfpOutOfStock;

  /// No description provided for @threedfpLinkSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'The spool was saved, but its 3D Filament Profiles link was not.'**
  String get threedfpLinkSaveFailed;

  /// No description provided for @threedfpErrorDisconnected.
  ///
  /// In en, this message translates to:
  /// **'3D Filament Profiles no longer accepts the connection. Connect again in Settings.'**
  String get threedfpErrorDisconnected;

  /// No description provided for @threedfpErrorNoAccess.
  ///
  /// In en, this message translates to:
  /// **'Your 3D Filament Profiles plan does not include this.'**
  String get threedfpErrorNoAccess;

  /// No description provided for @threedfpErrorRateLimited.
  ///
  /// In en, this message translates to:
  /// **'The 3D Filament Profiles request limit is reached. Try again later.'**
  String get threedfpErrorRateLimited;

  /// No description provided for @threedfpErrorBadQuery.
  ///
  /// In en, this message translates to:
  /// **'Enter a barcode, a filament ID or a link to a filament.'**
  String get threedfpErrorBadQuery;

  /// No description provided for @threedfpErrorFailed.
  ///
  /// In en, this message translates to:
  /// **'3D Filament Profiles could not be reached.'**
  String get threedfpErrorFailed;

  /// No description provided for @serverSettingsThreedfpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Filament lookup by barcode and shop prices'**
  String get serverSettingsThreedfpSubtitle;

  /// No description provided for @threedfpConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get threedfpConnect;

  /// No description provided for @threedfpConnectHint.
  ///
  /// In en, this message translates to:
  /// **'Connect it in server settings to look spools up'**
  String get threedfpConnectHint;

  /// No description provided for @threedfpFill.
  ///
  /// In en, this message translates to:
  /// **'Fill from a barcode, ID or link'**
  String get threedfpFill;

  /// No description provided for @threedfpScan.
  ///
  /// In en, this message translates to:
  /// **'Scan barcode'**
  String get threedfpScan;

  /// No description provided for @threedfpScanHint.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at the barcode on the box or spool'**
  String get threedfpScanHint;

  /// No description provided for @threedfpShops.
  ///
  /// In en, this message translates to:
  /// **'Shops: {count}'**
  String threedfpShops(int count);

  /// No description provided for @threedfpSearchAnother.
  ///
  /// In en, this message translates to:
  /// **'Search another'**
  String get threedfpSearchAnother;

  /// No description provided for @threedfpTitle.
  ///
  /// In en, this message translates to:
  /// **'3D Filament Profiles'**
  String get threedfpTitle;

  /// No description provided for @threedfpLinkReadFailed.
  ///
  /// In en, this message translates to:
  /// **'The link of this spool could not be read. Tap to retry.'**
  String get threedfpLinkReadFailed;

  /// No description provided for @cameraNoPermission.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to view cameras'**
  String get cameraNoPermission;

  /// No description provided for @cameraOwnPrintOnly.
  ///
  /// In en, this message translates to:
  /// **'You can only watch the camera while a print you queued is running here'**
  String get cameraOwnPrintOnly;

  /// No description provided for @groupCameraViewOwnHint.
  ///
  /// In en, this message translates to:
  /// **'Only while the printer runs a print they queued themselves.'**
  String get groupCameraViewOwnHint;

  /// No description provided for @queueSettingsInventoryColoursTitle.
  ///
  /// In en, this message translates to:
  /// **'Show inventory colours'**
  String get queueSettingsInventoryColoursTitle;

  /// No description provided for @queueSettingsInventoryColoursDesc.
  ///
  /// In en, this message translates to:
  /// **'Offers inventory colours no printer has loaded, with their stock, when a job targets any printer of a model.'**
  String get queueSettingsInventoryColoursDesc;

  /// No description provided for @queueOverrideGroupLoaded.
  ///
  /// In en, this message translates to:
  /// **'Loaded now'**
  String get queueOverrideGroupLoaded;

  /// No description provided for @queueOverrideGroupInventory.
  ///
  /// In en, this message translates to:
  /// **'In inventory, not loaded'**
  String get queueOverrideGroupInventory;

  /// No description provided for @queueOverrideGroupSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved with this job'**
  String get queueOverrideGroupSaved;

  /// No description provided for @queueStockSpools.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 spool} other{{count} spools}}'**
  String queueStockSpools(int count);

  /// No description provided for @queueStockNone.
  ///
  /// In en, this message translates to:
  /// **'none left in inventory'**
  String get queueStockNone;

  /// No description provided for @queueStockNoneWarning.
  ///
  /// In en, this message translates to:
  /// **'None of this filament is left in the inventory.'**
  String get queueStockNoneWarning;

  /// No description provided for @queueStockNoneWaits.
  ///
  /// In en, this message translates to:
  /// **'The job will wait until it is loaded.'**
  String get queueStockNoneWaits;

  /// No description provided for @queueStockShortWarning.
  ///
  /// In en, this message translates to:
  /// **'This job needs {required} g of this filament; the inventory has {remaining} g.'**
  String queueStockShortWarning(int required, int remaining);

  /// No description provided for @notifEvtFilamentWait.
  ///
  /// In en, this message translates to:
  /// **'Job waiting for filament'**
  String get notifEvtFilamentWait;

  /// No description provided for @notifEvtFilamentWaitDesc.
  ///
  /// In en, this message translates to:
  /// **'A queued job needs filament loaded or bought'**
  String get notifEvtFilamentWaitDesc;

  /// No description provided for @notifFilamentWaitWhen.
  ///
  /// In en, this message translates to:
  /// **'Filament alert'**
  String get notifFilamentWaitWhen;

  /// No description provided for @notifFilamentWaitAlways.
  ///
  /// In en, this message translates to:
  /// **'Always'**
  String get notifFilamentWaitAlways;

  /// No description provided for @notifFilamentWaitNoStock.
  ///
  /// In en, this message translates to:
  /// **'None in stock'**
  String get notifFilamentWaitNoStock;

  /// No description provided for @notifFilamentWaitNeedsSetting.
  ///
  /// In en, this message translates to:
  /// **'Only sent while “Show inventory colours” is on.'**
  String get notifFilamentWaitNeedsSetting;

  /// No description provided for @notifFilamentOutOfStockTitle.
  ///
  /// In en, this message translates to:
  /// **'Filament out of stock'**
  String get notifFilamentOutOfStockTitle;

  /// No description provided for @notifFilamentWaitLoadBody.
  ///
  /// In en, this message translates to:
  /// **'{jobs} ({printer}): load {filament}'**
  String notifFilamentWaitLoadBody(
    String jobs,
    String printer,
    String filament,
  );

  /// No description provided for @notifFilamentWaitNoStockBody.
  ///
  /// In en, this message translates to:
  /// **'{jobs} ({printer}) is waiting for {filament}'**
  String notifFilamentWaitNoStockBody(
    String jobs,
    String printer,
    String filament,
  );

  /// No description provided for @notifFilamentWaitShortBody.
  ///
  /// In en, this message translates to:
  /// **'{jobs} ({printer}): {detail}'**
  String notifFilamentWaitShortBody(String jobs, String printer, String detail);

  /// No description provided for @filamentBlockedSlot.
  ///
  /// In en, this message translates to:
  /// **'Your group can\'t use {filament}'**
  String filamentBlockedSlot(String filament);

  /// No description provided for @filamentBlockedFile.
  ///
  /// In en, this message translates to:
  /// **'This file uses a filament your group can\'t print with: {filaments}'**
  String filamentBlockedFile(String filaments);

  /// No description provided for @mappingStatusBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get mappingStatusBlocked;

  /// No description provided for @groupFilamentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Filament access'**
  String get groupFilamentsTitle;

  /// No description provided for @groupFilamentsAdmins.
  ///
  /// In en, this message translates to:
  /// **'Administrators can always use every filament.'**
  String get groupFilamentsAdmins;

  /// No description provided for @groupFilamentsLimit.
  ///
  /// In en, this message translates to:
  /// **'Limit filaments'**
  String get groupFilamentsLimit;

  /// No description provided for @groupFilamentsOpen.
  ///
  /// In en, this message translates to:
  /// **'Not limited: members may print with any filament.'**
  String get groupFilamentsOpen;

  /// No description provided for @groupFilamentsBlockMode.
  ///
  /// In en, this message translates to:
  /// **'Block these filaments'**
  String get groupFilamentsBlockMode;

  /// No description provided for @groupFilamentsAllowMode.
  ///
  /// In en, this message translates to:
  /// **'Allow only these filaments'**
  String get groupFilamentsAllowMode;

  /// No description provided for @groupFilamentsMaterial.
  ///
  /// In en, this message translates to:
  /// **'Material type'**
  String get groupFilamentsMaterial;

  /// No description provided for @groupFilamentsId.
  ///
  /// In en, this message translates to:
  /// **'Filament ID'**
  String get groupFilamentsId;

  /// No description provided for @groupFilamentsValue.
  ///
  /// In en, this message translates to:
  /// **'Rule value'**
  String get groupFilamentsValue;

  /// No description provided for @groupFilamentsMaterialExample.
  ///
  /// In en, this message translates to:
  /// **'e.g. PETG'**
  String get groupFilamentsMaterialExample;

  /// No description provided for @groupFilamentsIdExample.
  ///
  /// In en, this message translates to:
  /// **'e.g. GFG03'**
  String get groupFilamentsIdExample;

  /// No description provided for @groupFilamentsAddRule.
  ///
  /// In en, this message translates to:
  /// **'Add rule'**
  String get groupFilamentsAddRule;

  /// No description provided for @groupFilamentsRemoveRule.
  ///
  /// In en, this message translates to:
  /// **'Remove {value}'**
  String groupFilamentsRemoveRule(String value);

  /// No description provided for @groupFilamentsNoRules.
  ///
  /// In en, this message translates to:
  /// **'No rules yet.'**
  String get groupFilamentsNoRules;

  /// No description provided for @groupFilamentsEmptyAllow.
  ///
  /// In en, this message translates to:
  /// **'With no rules, an allow list blocks every filament.'**
  String get groupFilamentsEmptyAllow;

  /// No description provided for @groupFilamentsHint.
  ///
  /// In en, this message translates to:
  /// **'A material type matches by its name (PETG does not match PETG-CF); PA-CF, PA12-CF and PAHT-CF count as one material, as the printer treats them. A filament ID is the slicer preset ID, e.g. GFG03 for Bambu PETG Matte. A member may use a filament if any of their limited groups allows it.'**
  String get groupFilamentsHint;

  /// No description provided for @groupFilamentsSummaryOpen.
  ///
  /// In en, this message translates to:
  /// **'Not limited'**
  String get groupFilamentsSummaryOpen;

  /// No description provided for @groupFilamentsSummaryBlock.
  ///
  /// In en, this message translates to:
  /// **'Blocks: {values}'**
  String groupFilamentsSummaryBlock(String values);

  /// No description provided for @groupFilamentsSummaryAllow.
  ///
  /// In en, this message translates to:
  /// **'Only: {values}'**
  String groupFilamentsSummaryAllow(String values);

  /// No description provided for @groupFilamentsDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get groupFilamentsDone;

  /// No description provided for @nozzleFlowTpuHigh.
  ///
  /// In en, this message translates to:
  /// **'TPU High Flow'**
  String get nozzleFlowTpuHigh;

  /// No description provided for @nozzleFlowTpu285.
  ///
  /// In en, this message translates to:
  /// **'TPU 2.85 mm'**
  String get nozzleFlowTpu285;

  /// No description provided for @nozzleFlowE3dHigh.
  ///
  /// In en, this message translates to:
  /// **'E3D High Flow'**
  String get nozzleFlowE3dHigh;

  /// No description provided for @serverLabelPrinterSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Brother QL on the server\'s network, for everyone'**
  String get serverLabelPrinterSubtitle;

  /// No description provided for @serverLabelPrinterType.
  ///
  /// In en, this message translates to:
  /// **'Printer type'**
  String get serverLabelPrinterType;

  /// No description provided for @serverLabelPrinterOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get serverLabelPrinterOff;

  /// No description provided for @serverLabelPrinterBrotherQl.
  ///
  /// In en, this message translates to:
  /// **'Brother QL (network)'**
  String get serverLabelPrinterBrotherQl;

  /// No description provided for @serverLabelPrinterAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get serverLabelPrinterAddress;

  /// No description provided for @serverLabelPrinterModel.
  ///
  /// In en, this message translates to:
  /// **'Printer model'**
  String get serverLabelPrinterModel;

  /// No description provided for @serverLabelPrinterTape.
  ///
  /// In en, this message translates to:
  /// **'Loaded tape'**
  String get serverLabelPrinterTape;

  /// No description provided for @serverLabelPrinterTest.
  ///
  /// In en, this message translates to:
  /// **'Test print'**
  String get serverLabelPrinterTest;

  /// No description provided for @serverLabelPrinterTestSent.
  ///
  /// In en, this message translates to:
  /// **'Test label sent.'**
  String get serverLabelPrinterTestSent;

  /// No description provided for @serverLabelPrinterTestAnswered.
  ///
  /// In en, this message translates to:
  /// **'Test label sent. Printer answered: {width} mm {media} tape'**
  String serverLabelPrinterTestAnswered(int width, String media);

  /// No description provided for @serverLabelPrinterTestErrors.
  ///
  /// In en, this message translates to:
  /// **'Printer reports: {errors}'**
  String serverLabelPrinterTestErrors(String errors);

  /// No description provided for @serverLabelPrinterSaved.
  ///
  /// In en, this message translates to:
  /// **'Label printer saved'**
  String get serverLabelPrinterSaved;

  /// No description provided for @labelRollTemplate.
  ///
  /// In en, this message translates to:
  /// **'Roll (label printer tape)'**
  String get labelRollTemplate;

  /// No description provided for @labelRollTemplateHint.
  ///
  /// In en, this message translates to:
  /// **'Continuous tape cut to the length you choose.'**
  String get labelRollTemplateHint;

  /// No description provided for @labelRollMedia.
  ///
  /// In en, this message translates to:
  /// **'Media size'**
  String get labelRollMedia;

  /// No description provided for @labelRollLength.
  ///
  /// In en, this message translates to:
  /// **'Length (mm)'**
  String get labelRollLength;

  /// No description provided for @labelRollLengthInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a length from {min} to {max} mm.'**
  String labelRollLengthInvalid(int min, int max);

  /// No description provided for @labelSendServerPrinter.
  ///
  /// In en, this message translates to:
  /// **'Server\'s printer'**
  String get labelSendServerPrinter;

  /// No description provided for @labelServerPrintNote.
  ///
  /// In en, this message translates to:
  /// **'Printed in black and white on the label printer.'**
  String get labelServerPrintNote;

  /// No description provided for @labelServerPrintWrongTape.
  ///
  /// In en, this message translates to:
  /// **'The label printer holds {media} tape.'**
  String labelServerPrintWrongTape(String media);

  /// No description provided for @labelServerPrintTooMany.
  ///
  /// In en, this message translates to:
  /// **'At most {max} labels at once. Pick fewer spools.'**
  String labelServerPrintTooMany(int max);

  /// No description provided for @labelServerPrintTooLong.
  ///
  /// In en, this message translates to:
  /// **'{total} mm of tape is over the {max} mm limit of one print. Pick fewer or shorter labels.'**
  String labelServerPrintTooLong(int total, int max);

  /// No description provided for @labelJobPrinting.
  ///
  /// In en, this message translates to:
  /// **'Printing labels: {count}…'**
  String labelJobPrinting(int count);

  /// No description provided for @labelJobPrinted.
  ///
  /// In en, this message translates to:
  /// **'Labels printed: {count}'**
  String labelJobPrinted(int count);

  /// No description provided for @labelJobError.
  ///
  /// In en, this message translates to:
  /// **'Could not print: {reason}'**
  String labelJobError(String reason);

  /// No description provided for @labelJobFailed.
  ///
  /// In en, this message translates to:
  /// **'The labels were not printed.'**
  String get labelJobFailed;

  /// No description provided for @labelJobUnknown.
  ///
  /// In en, this message translates to:
  /// **'The server no longer knows this print. Check whether the labels came out.'**
  String get labelJobUnknown;

  /// No description provided for @labelJobTimedOut.
  ///
  /// In en, this message translates to:
  /// **'Still printing after 30 minutes. Check the label printer.'**
  String get labelJobTimedOut;

  /// No description provided for @labelJobUnreachable.
  ///
  /// In en, this message translates to:
  /// **'The server stopped answering. Check whether the labels came out.'**
  String get labelJobUnreachable;

  /// No description provided for @spoolPrintLabelAfterSave.
  ///
  /// In en, this message translates to:
  /// **'Print label after saving'**
  String get spoolPrintLabelAfterSave;

  /// No description provided for @spoolPrintLabelAfterSaveHint.
  ///
  /// In en, this message translates to:
  /// **'On the server\'s label printer'**
  String get spoolPrintLabelAfterSaveHint;

  /// No description provided for @spoolLabelPrintFailed.
  ///
  /// In en, this message translates to:
  /// **'Spool saved, but the label did not print: {reason}'**
  String spoolLabelPrintFailed(String reason);

  /// No description provided for @spoolLabelPrintPartial.
  ///
  /// In en, this message translates to:
  /// **'Spools saved, but printing stopped after {printed} of {total} labels: {reason}'**
  String spoolLabelPrintPartial(int printed, int total, String reason);

  /// No description provided for @projectLabelAction.
  ///
  /// In en, this message translates to:
  /// **'Print label'**
  String get projectLabelAction;

  /// No description provided for @projectLabelTitle.
  ///
  /// In en, this message translates to:
  /// **'Project label'**
  String get projectLabelTitle;

  /// No description provided for @projectLabelQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity in the bag'**
  String get projectLabelQuantity;

  /// No description provided for @projectLabelQuantityHint.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to print none'**
  String get projectLabelQuantityHint;

  /// No description provided for @projectLabelQuantityInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number from 1 to {max}.'**
  String projectLabelQuantityInvalid(int max);

  /// No description provided for @projectLabelNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get projectLabelNote;

  /// No description provided for @projectLabelCopies.
  ///
  /// In en, this message translates to:
  /// **'Number of labels'**
  String get projectLabelCopies;

  /// No description provided for @projectLabelPrint.
  ///
  /// In en, this message translates to:
  /// **'Print on the server\'s printer'**
  String get projectLabelPrint;

  /// No description provided for @labelServerPrintRollOnly.
  ///
  /// In en, this message translates to:
  /// **'The server\'s printer takes the roll format only.'**
  String get labelServerPrintRollOnly;

  /// No description provided for @labelServerPrintTooLongFixed.
  ///
  /// In en, this message translates to:
  /// **'{total} mm of labels is over the {max} mm limit of one print. Pick fewer.'**
  String labelServerPrintTooLongFixed(int total, int max);

  /// No description provided for @spoolLabelsPrintFailed.
  ///
  /// In en, this message translates to:
  /// **'Spools saved, but the labels did not print: {reason}'**
  String spoolLabelsPrintFailed(String reason);

  /// No description provided for @newsTitle.
  ///
  /// In en, this message translates to:
  /// **'DoYouHost news'**
  String get newsTitle;

  /// No description provided for @newsDesc.
  ///
  /// In en, this message translates to:
  /// **'Announcements about the app, fetched from news.doyouhost.dev. Off: the app does not contact that server.'**
  String get newsDesc;

  /// No description provided for @newsTurnOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off DoYouHost news'**
  String get newsTurnOff;

  /// No description provided for @newsOffNote.
  ///
  /// In en, this message translates to:
  /// **'DoYouHost news is off.'**
  String get newsOffNote;

  /// No description provided for @newsTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get newsTurnOn;

  /// No description provided for @newsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load this post'**
  String get newsLoadFailed;

  /// No description provided for @newsVideoFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not download the video'**
  String get newsVideoFailed;

  /// No description provided for @newsDownloading.
  ///
  /// In en, this message translates to:
  /// **'{received} of {total}'**
  String newsDownloading(String received, String total);

  /// No description provided for @newsPostGone.
  ///
  /// In en, this message translates to:
  /// **'This post is no longer available.'**
  String get newsPostGone;

  /// No description provided for @usageSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Usage statistics'**
  String get usageSectionTitle;

  /// No description provided for @usageSwitchTitle.
  ///
  /// In en, this message translates to:
  /// **'Anonymous usage statistics'**
  String get usageSwitchTitle;

  /// No description provided for @usageSwitchDesc.
  ///
  /// In en, this message translates to:
  /// **'Once a day: which screens and buttons you use. No printer names, files or passwords. Off: nothing is sent.'**
  String get usageSwitchDesc;

  /// No description provided for @usageDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'What is sent'**
  String get usageDetailsTitle;

  /// No description provided for @usageDetailsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The list and an example'**
  String get usageDetailsSubtitle;

  /// No description provided for @usagePromptTitle.
  ///
  /// In en, this message translates to:
  /// **'Help improve the app?'**
  String get usagePromptTitle;

  /// No description provided for @usagePromptBody.
  ///
  /// In en, this message translates to:
  /// **'Once a day we send an anonymous record of the screens and buttons that are used. No printer names, files or passwords.'**
  String get usagePromptBody;

  /// No description provided for @usagePromptDetails.
  ///
  /// In en, this message translates to:
  /// **'What exactly is sent'**
  String get usagePromptDetails;

  /// No description provided for @usagePromptAllow.
  ///
  /// In en, this message translates to:
  /// **'I agree'**
  String get usagePromptAllow;

  /// No description provided for @usagePromptDecline.
  ///
  /// In en, this message translates to:
  /// **'No, thanks'**
  String get usagePromptDecline;

  /// No description provided for @usageSentHeader.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get usageSentHeader;

  /// No description provided for @usageSentScreens.
  ///
  /// In en, this message translates to:
  /// **'Opened screens'**
  String get usageSentScreens;

  /// No description provided for @usageSentScreensEx.
  ///
  /// In en, this message translates to:
  /// **'e.g., Queue'**
  String get usageSentScreensEx;

  /// No description provided for @usageSentTaps.
  ///
  /// In en, this message translates to:
  /// **'Pressed buttons'**
  String get usageSentTaps;

  /// No description provided for @usageSentTapsEx.
  ///
  /// In en, this message translates to:
  /// **'e.g., Add to queue'**
  String get usageSentTapsEx;

  /// No description provided for @usageSentWrites.
  ///
  /// In en, this message translates to:
  /// **'Writes the server accepted'**
  String get usageSentWrites;

  /// No description provided for @usageSentWritesEx.
  ///
  /// In en, this message translates to:
  /// **'e.g., Start print'**
  String get usageSentWritesEx;

  /// No description provided for @usageSentSystem.
  ///
  /// In en, this message translates to:
  /// **'App and Android version, language'**
  String get usageSentSystem;

  /// No description provided for @usageSentNote.
  ///
  /// In en, this message translates to:
  /// **'Once a day at most, with no count or time of use.'**
  String get usageSentNote;

  /// No description provided for @usageExampleHeader.
  ///
  /// In en, this message translates to:
  /// **'Example: one day'**
  String get usageExampleHeader;

  /// No description provided for @usageNotSentHeader.
  ///
  /// In en, this message translates to:
  /// **'Not sent'**
  String get usageNotSentHeader;

  /// No description provided for @usageNotSentNames.
  ///
  /// In en, this message translates to:
  /// **'Names of printers, files and filaments'**
  String get usageNotSentNames;

  /// No description provided for @usageNotSentSecrets.
  ///
  /// In en, this message translates to:
  /// **'Server address, passwords and keys'**
  String get usageNotSentSecrets;

  /// No description provided for @usageNotSentDevice.
  ///
  /// In en, this message translates to:
  /// **'Phone model'**
  String get usageNotSentDevice;

  /// No description provided for @usageSentServer.
  ///
  /// In en, this message translates to:
  /// **'Version of your bambuddy server, numbers only'**
  String get usageSentServer;

  /// No description provided for @usageServerNote.
  ///
  /// In en, this message translates to:
  /// **'Counted with Aptabase, open-source software, on the developer\'s own server.'**
  String get usageServerNote;

  /// No description provided for @addPrinterType.
  ///
  /// In en, this message translates to:
  /// **'Printer type'**
  String get addPrinterType;

  /// No description provided for @addPrinterHost.
  ///
  /// In en, this message translates to:
  /// **'Host name or IP address'**
  String get addPrinterHost;

  /// No description provided for @addPrinterPrinterUuid.
  ///
  /// In en, this message translates to:
  /// **'Printer UUID'**
  String get addPrinterPrinterUuid;

  /// No description provided for @addPrinterOctoprintUrl.
  ///
  /// In en, this message translates to:
  /// **'OctoPrint URL'**
  String get addPrinterOctoprintUrl;

  /// No description provided for @addPrinterApiUrl.
  ///
  /// In en, this message translates to:
  /// **'API URL (optional)'**
  String get addPrinterApiUrl;

  /// No description provided for @addPrinterApiUrlHelp.
  ///
  /// In en, this message translates to:
  /// **'Only for another port or a reverse proxy.'**
  String get addPrinterApiUrlHelp;

  /// No description provided for @addPrinterTokenOptional.
  ///
  /// In en, this message translates to:
  /// **'API token (optional)'**
  String get addPrinterTokenOptional;

  /// No description provided for @addPrinterApiKey.
  ///
  /// In en, this message translates to:
  /// **'API key'**
  String get addPrinterApiKey;

  /// No description provided for @addPrinterPassword.
  ///
  /// In en, this message translates to:
  /// **'Password or API key'**
  String get addPrinterPassword;

  /// No description provided for @addPrinterAccessToken.
  ///
  /// In en, this message translates to:
  /// **'Access token'**
  String get addPrinterAccessToken;

  /// No description provided for @addPrinterUsername.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get addPrinterUsername;

  /// No description provided for @addPrinterUsernameHelp.
  ///
  /// In en, this message translates to:
  /// **'Leave empty for maker.'**
  String get addPrinterUsernameHelp;

  /// No description provided for @addPrinterRevealSecret.
  ///
  /// In en, this message translates to:
  /// **'Show key or token'**
  String get addPrinterRevealSecret;

  /// No description provided for @addPrinterHideSecret.
  ///
  /// In en, this message translates to:
  /// **'Hide key or token'**
  String get addPrinterHideSecret;

  /// No description provided for @addPrinterConnectionNoteHttp.
  ///
  /// In en, this message translates to:
  /// **'The server verifies the connection before saving, so a wrong address or key is reported and nothing is created.'**
  String get addPrinterConnectionNoteHttp;

  /// No description provided for @addPrinterErrConnectionHttp.
  ///
  /// In en, this message translates to:
  /// **'Could not connect to the printer. Check the address and the key or token.'**
  String get addPrinterErrConnectionHttp;

  /// No description provided for @addPrinterErrOctoprintKey.
  ///
  /// In en, this message translates to:
  /// **'OctoPrint did not accept the API key. Copy a user or application key from its settings.'**
  String get addPrinterErrOctoprintKey;

  /// No description provided for @addPrinterErrOctoprintPermissions.
  ///
  /// In en, this message translates to:
  /// **'The OctoPrint key lacks permissions: {permissions}.'**
  String addPrinterErrOctoprintPermissions(String permissions);

  /// No description provided for @editPrinterPowerWatts.
  ///
  /// In en, this message translates to:
  /// **'Power while printing (W)'**
  String get editPrinterPowerWatts;

  /// No description provided for @editPrinterPowerWattsHelp.
  ///
  /// In en, this message translates to:
  /// **'Average draw, for the energy estimate. Leave empty for none.'**
  String get editPrinterPowerWattsHelp;

  /// No description provided for @editPrinterPowerWattsInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a number from 0 to 10000'**
  String get editPrinterPowerWattsInvalid;

  /// No description provided for @controllerMoveUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This printer\'s firmware takes no movement commands.'**
  String get controllerMoveUnsupported;

  /// No description provided for @controllerNoTargetControl.
  ///
  /// In en, this message translates to:
  /// **'This printer\'s firmware takes no target here.'**
  String get controllerNoTargetControl;

  /// No description provided for @cameraNotSetUp.
  ///
  /// In en, this message translates to:
  /// **'No camera is set up for this printer'**
  String get cameraNotSetUp;

  /// No description provided for @pfmUpload.
  ///
  /// In en, this message translates to:
  /// **'Upload file'**
  String get pfmUpload;

  /// No description provided for @pfmUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading…'**
  String get pfmUploading;

  /// No description provided for @pfmUploadUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Only G-code, BGCode and 3MF files can be sent to a printer'**
  String get pfmUploadUnsupported;

  /// No description provided for @pfmUploaded.
  ///
  /// In en, this message translates to:
  /// **'{name} uploaded'**
  String pfmUploaded(String name);

  /// No description provided for @pfmUploadExistsTitle.
  ///
  /// In en, this message translates to:
  /// **'Already on the printer'**
  String get pfmUploadExistsTitle;

  /// No description provided for @pfmUploadExistsBody.
  ///
  /// In en, this message translates to:
  /// **'{name} is already in this folder.'**
  String pfmUploadExistsBody(String name);

  /// No description provided for @pfmKeepBoth.
  ///
  /// In en, this message translates to:
  /// **'Keep both'**
  String get pfmKeepBoth;

  /// No description provided for @pfmReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get pfmReplace;

  /// No description provided for @pfmKeepBothDesc.
  ///
  /// In en, this message translates to:
  /// **'Saves the new file as a numbered copy.'**
  String get pfmKeepBothDesc;

  /// No description provided for @pfmReplaceDesc.
  ///
  /// In en, this message translates to:
  /// **'Overwrites the file on the printer.'**
  String get pfmReplaceDesc;

  /// No description provided for @pfmPrint.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get pfmPrint;

  /// No description provided for @pfmPrintConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Start printing?'**
  String get pfmPrintConfirmTitle;

  /// No description provided for @pfmPrintConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Print {file} on {printer} now? It starts as soon as you confirm.'**
  String pfmPrintConfirmBody(String file, String printer);

  /// No description provided for @pfmPrintStarted.
  ///
  /// In en, this message translates to:
  /// **'Printing {file}'**
  String pfmPrintStarted(String file);

  /// No description provided for @demoServerBody.
  ///
  /// In en, this message translates to:
  /// **'Which server do you run?'**
  String get demoServerBody;

  /// No description provided for @demoBambuddyDesc.
  ///
  /// In en, this message translates to:
  /// **'Bambu Lab printers'**
  String get demoBambuddyDesc;

  /// No description provided for @demoPrintbuddyDesc.
  ///
  /// In en, this message translates to:
  /// **'Klipper and OctoPrint too'**
  String get demoPrintbuddyDesc;

  /// No description provided for @editPrinterAbrasiveWearCost.
  ///
  /// In en, this message translates to:
  /// **'Abrasive wear cost per printing hour ({currency})'**
  String editPrinterAbrasiveWearCost(String currency);

  /// No description provided for @editPrinterAbrasiveWearCostHelp.
  ///
  /// In en, this message translates to:
  /// **'For carbon and glass fiber filaments (CF, GF): charged on their share of the print. Empty uses the normal rate.'**
  String get editPrinterAbrasiveWearCostHelp;

  /// No description provided for @queueTimeUpTo.
  ///
  /// In en, this message translates to:
  /// **'up to {duration}'**
  String queueTimeUpTo(String duration);

  /// Queue sort option: the order the server keeps the jobs in.
  ///
  /// In en, this message translates to:
  /// **'Position'**
  String get queueSortPosition;

  /// Queue sort option: by the time a job is scheduled to start.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get queueSortSchedule;

  /// Queue sort option: by how long a job prints, shortest first.
  ///
  /// In en, this message translates to:
  /// **'Print time'**
  String get queueSortPrintTime;

  /// Shown when the queue's sort button is tapped while the server's shortest-job-first setting is on.
  ///
  /// In en, this message translates to:
  /// **'Shortest job first is on, so the server sets the order.'**
  String get queueSortShortestFirst;

  /// Title of the sheet that lists the print time of each version of a job offered for several printer models.
  ///
  /// In en, this message translates to:
  /// **'Print time per printer model'**
  String get queueTimesTitle;

  /// Heading of the list of slots a dryer heats, in the drying sheet.
  ///
  /// In en, this message translates to:
  /// **'Dryer slots'**
  String get ctrlDryDryerSlots;

  /// Tag on a dryer slot whose spool the printer reports missing, though the inventory says it is there.
  ///
  /// In en, this message translates to:
  /// **'not loaded'**
  String get ctrlDrySlotNotLoaded;

  /// Tag on a dryer slot whose filament is fed through the hotend's bypass inlet.
  ///
  /// In en, this message translates to:
  /// **'bypass'**
  String get ctrlDrySlotBypass;

  /// How long ago a spool was dried, in days.
  ///
  /// In en, this message translates to:
  /// **'{count}d ago'**
  String ctrlDryAgoDays(int count);

  /// How long ago a spool was dried, in hours.
  ///
  /// In en, this message translates to:
  /// **'{count}h ago'**
  String ctrlDryAgoHours(int count);

  /// Shown while the drying sheet waits for the server's recommended settings.
  ///
  /// In en, this message translates to:
  /// **'Loading the recommended settings…'**
  String get ctrlDryPlanLoading;

  /// Shown when the drying plan could not be read; the sheet uses the material preset.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the recommended settings, showing the material preset instead'**
  String get ctrlDryPlanFailed;

  /// Shown when no spool in the dryer has drying settings.
  ///
  /// In en, this message translates to:
  /// **'No spool in the dryer has drying settings, showing the material preset'**
  String get ctrlDryPlanNoSettings;

  /// Warning under the dryer slots: the chosen temperature is above what the spool in some slots takes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{temp} °C is above the limit of slot {slots}} other{{temp} °C is above the limit of slots {slots}}}'**
  String ctrlDryOverLimit(int count, int temp, String slots);

  /// Note under the dryer slots: one spool needs a higher temperature than the dryer will run.
  ///
  /// In en, this message translates to:
  /// **'{spool} wants {temp} °C and will only partly dry'**
  String ctrlDryWantsTemp(String spool, int temp);

  /// Note under the dryer slots: several slots need a higher temperature than the dryer will run.
  ///
  /// In en, this message translates to:
  /// **'Slots {slots} want {temp} °C and will only partly dry'**
  String ctrlDryWantsTempSlots(String slots, int temp);

  /// Note under the dryer slots: which slots set the drying time.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{hours} h set by slot {slots}} other{{hours} h set by slots {slots}}}'**
  String ctrlDryTimeBy(int count, int hours, String slots);

  /// Note: a temperature above the inlet limit needs the spools' filament ends pulled out of the AMS inlet.
  ///
  /// In en, this message translates to:
  /// **'{temp} °C needs the filament end of {spools} pulled out of the AMS inlet; while it stays loaded the dryer is held to {safeTemp} °C.'**
  String ctrlDryPullOut(int temp, String spools, int safeTemp);

  /// Button: use the higher temperature and pull the filament out first.
  ///
  /// In en, this message translates to:
  /// **'Use {temp} °C, I\'ll pull it out'**
  String ctrlDryPullOutFirst(int temp);

  /// Button: use the inlet-safe temperature and keep the filament loaded.
  ///
  /// In en, this message translates to:
  /// **'Use {temp} °C, keep it loaded'**
  String ctrlDryKeepLoaded(int temp);

  /// Note: the AMS cannot dry this spool completely.
  ///
  /// In en, this message translates to:
  /// **'This AMS can\'t dry {spool} completely.'**
  String ctrlDryNotFullyDryable(String spool);

  /// Note: a spool has no drying settings and so does not count toward the temperature.
  ///
  /// In en, this message translates to:
  /// **'No drying settings for {spool}, it does not count toward the temperature.'**
  String ctrlDryNoSettingsFor(String spool);

  /// A spool with its slot, in a sentence.
  ///
  /// In en, this message translates to:
  /// **'{spool} (slot {slot})'**
  String ctrlDrySpoolSlot(String spool, int slot);

  /// A slot named by its number when it holds no spool the sheet can name.
  ///
  /// In en, this message translates to:
  /// **'Slot {slot}'**
  String ctrlDrySlotN(int slot);

  /// Label of the dryer's current temperature reading in the running cycle.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get ctrlDryStatNow;

  /// Time left in a drying cycle; {time} is replaced by the time and shown large.
  ///
  /// In en, this message translates to:
  /// **'{time} left'**
  String ctrlDryLeft(String time);

  /// The length of the whole drying cycle, beside the time left.
  ///
  /// In en, this message translates to:
  /// **'of {time}'**
  String ctrlDryOfTotal(String time);

  /// Button in the drying sheet of a running cycle: stop it and start a new one with the chosen settings.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get ctrlDryRestart;

  /// Shown when the AMS had not finished stopping the last cycle and so the new one was not started.
  ///
  /// In en, this message translates to:
  /// **'The AMS has not finished stopping the last cycle, so the new one was not started. Try again in a moment.'**
  String get ctrlDryRestartNotIdle;

  /// How many spools a dryer holds, on the collapsed slot row.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} spool} other{{count} spools}}'**
  String ctrlDrySpools(int count);

  /// Title of the confirmation before stopping a drying cycle.
  ///
  /// In en, this message translates to:
  /// **'Stop drying?'**
  String get ctrlDryStopTitle;

  /// Body of the confirmation before stopping a drying cycle; {ams} names the unit.
  ///
  /// In en, this message translates to:
  /// **'{ams} stops heating now and the cycle ends.'**
  String ctrlDryStopBody(String ams);

  /// Screen-reader hint on a dryer slot row that opens the slot to assign a spool.
  ///
  /// In en, this message translates to:
  /// **'Opens the slot to assign a spool'**
  String get ctrlDrySlotAssign;

  /// Shown in the drying sheet of an AMS 3H that has not reported which slots its dryer heats yet.
  ///
  /// In en, this message translates to:
  /// **'The AMS has not reported which slots its dryer heats yet'**
  String get ctrlDryDryerSlotsUnknown;

  /// Switch in the drying sheet: turn the unit's spools during the cycle.
  ///
  /// In en, this message translates to:
  /// **'Rotate spool during drying'**
  String get ctrlDryRotate;

  /// Why the rotate switch is off: a slot of the unit is loaded to the toolhead.
  ///
  /// In en, this message translates to:
  /// **'A slot in this AMS is loaded to the toolhead, so its spools can\'t turn. Retract the filament first.'**
  String get ctrlDryRotateUnavailable;

  /// No description provided for @externalSlotsTitle.
  ///
  /// In en, this message translates to:
  /// **'External slots'**
  String get externalSlotsTitle;

  /// No description provided for @externalSlotsEdit.
  ///
  /// In en, this message translates to:
  /// **'Name and link external slots'**
  String get externalSlotsEdit;

  /// No description provided for @externalSlotsIntro.
  ///
  /// In en, this message translates to:
  /// **'Give each external input a name and, optionally, a link to the page of the device that feeds it (a feeder, a dryer). The link opens from the slot’s sheet.'**
  String get externalSlotsIntro;

  /// No description provided for @externalSlotNameLink.
  ///
  /// In en, this message translates to:
  /// **'Name and link'**
  String get externalSlotNameLink;

  /// No description provided for @externalSlotName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get externalSlotName;

  /// No description provided for @externalSlotLink.
  ///
  /// In en, this message translates to:
  /// **'Link (optional)'**
  String get externalSlotLink;

  /// No description provided for @externalSlotLinkInvalid.
  ///
  /// In en, this message translates to:
  /// **'Use an address starting with http:// or https://.'**
  String get externalSlotLinkInvalid;

  /// No description provided for @externalSlotSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get externalSlotSave;

  /// No description provided for @externalSlotSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save. Check the links and try again.'**
  String get externalSlotSaveFailed;

  /// No description provided for @externalSlotSaveError.
  ///
  /// In en, this message translates to:
  /// **'Could not save. Try again.'**
  String get externalSlotSaveError;

  /// No description provided for @externalSlotLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the names. Try again.'**
  String get externalSlotLoadFailed;

  /// No description provided for @externalSlotOpen.
  ///
  /// In en, this message translates to:
  /// **'Open {name}'**
  String externalSlotOpen(String name);

  /// No description provided for @externalSlotHasLink.
  ///
  /// In en, this message translates to:
  /// **'Has a link'**
  String get externalSlotHasLink;

  /// No description provided for @sliceMixedHeading.
  ///
  /// In en, this message translates to:
  /// **'Mixed filament · {count}'**
  String sliceMixedHeading(int count);

  /// No description provided for @sliceMixedHint.
  ///
  /// In en, this message translates to:
  /// **'Printed by alternating thin layers of the filaments above. Not loaded in a slot.'**
  String get sliceMixedHint;

  /// No description provided for @sliceMixedSlot.
  ///
  /// In en, this message translates to:
  /// **'Slot {n}'**
  String sliceMixedSlot(String n);

  /// No description provided for @sliceMixedTuned.
  ///
  /// In en, this message translates to:
  /// **'Tuned'**
  String get sliceMixedTuned;

  /// No description provided for @sliceMixedUnused.
  ///
  /// In en, this message translates to:
  /// **'Not on this plate'**
  String get sliceMixedUnused;

  /// No description provided for @sliceMixedTuneTitle.
  ///
  /// In en, this message translates to:
  /// **'Tune slot {n}'**
  String sliceMixedTuneTitle(String n);

  /// No description provided for @sliceMixedShareOf.
  ///
  /// In en, this message translates to:
  /// **'Share of {name}'**
  String sliceMixedShareOf(String name);

  /// No description provided for @sliceMixedRemainder.
  ///
  /// In en, this message translates to:
  /// **'{name}: {percent}% (the rest)'**
  String sliceMixedRemainder(String name, int percent);

  /// No description provided for @sliceMixedGradientStart.
  ///
  /// In en, this message translates to:
  /// **'Start · {name}'**
  String sliceMixedGradientStart(String name);

  /// No description provided for @sliceMixedGradientEnd.
  ///
  /// In en, this message translates to:
  /// **'End · {name}'**
  String sliceMixedGradientEnd(String name);

  /// No description provided for @sliceMixedMinShare.
  ///
  /// In en, this message translates to:
  /// **'Each filament keeps at least 1%.'**
  String get sliceMixedMinShare;

  /// No description provided for @sliceMixedBefore.
  ///
  /// In en, this message translates to:
  /// **'Before'**
  String get sliceMixedBefore;

  /// No description provided for @sliceMixedAfter.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get sliceMixedAfter;

  /// No description provided for @sliceMixedReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get sliceMixedReset;

  /// No description provided for @sliceMixedSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get sliceMixedSave;

  /// No description provided for @sliceMixedTune.
  ///
  /// In en, this message translates to:
  /// **'Tune'**
  String get sliceMixedTune;

  /// No description provided for @sliceMixedSublayerOff.
  ///
  /// In en, this message translates to:
  /// **'Gradient mixes print as alternating 50/50 layers with mixed-color sublayers off.'**
  String get sliceMixedSublayerOff;

  /// No description provided for @sliceMixedTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn it on'**
  String get sliceMixedTurnOn;

  /// No description provided for @sliceMixedVariableLayer.
  ///
  /// In en, this message translates to:
  /// **'Mixed-color sublayer is enabled. Using it with variable layer height may affect print quality.'**
  String get sliceMixedVariableLayer;

  /// No description provided for @sliceMixedOrca.
  ///
  /// In en, this message translates to:
  /// **'OrcaSlicer can’t slice mixed-color filaments. Switch the slicer to Bambu Studio in Settings to slice this project.'**
  String get sliceMixedOrca;

  /// No description provided for @sliceMixedShare.
  ///
  /// In en, this message translates to:
  /// **'{name} {percent}%'**
  String sliceMixedShare(String name, int percent);

  /// No description provided for @sliceMixedGradientRecipe.
  ///
  /// In en, this message translates to:
  /// **'{from} → {to}, {start}% → {end}%'**
  String sliceMixedGradientRecipe(String from, String to, int start, int end);

  /// No description provided for @sliceFilamentSettingsOpen.
  ///
  /// In en, this message translates to:
  /// **'Filament settings: {slot}'**
  String sliceFilamentSettingsOpen(String slot);

  /// No description provided for @sliceFilamentSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'{slot} settings'**
  String sliceFilamentSettingsTitle(String slot);

  /// No description provided for @sliceFilamentSettingsHint.
  ///
  /// In en, this message translates to:
  /// **'For this slice only. Empty fields keep the preset’s value.'**
  String get sliceFilamentSettingsHint;

  /// No description provided for @sliceFilamentSettingsUseFile.
  ///
  /// In en, this message translates to:
  /// **'Use the file’s filament settings ({count})'**
  String sliceFilamentSettingsUseFile(int count);

  /// No description provided for @sliceFilamentSettingsUseFileHint.
  ///
  /// In en, this message translates to:
  /// **'What the file’s designer changed for this filament, tuned for the printer it was made for. A value you type wins.'**
  String get sliceFilamentSettingsUseFileHint;

  /// No description provided for @sliceFilamentSettingsFileValue.
  ///
  /// In en, this message translates to:
  /// **'File {value}'**
  String sliceFilamentSettingsFileValue(String value);

  /// No description provided for @sliceFilamentSettingsUseFileValue.
  ///
  /// In en, this message translates to:
  /// **'Use the file’s {setting} ({value}) for {slot}'**
  String sliceFilamentSettingsUseFileValue(
    String setting,
    String value,
    String slot,
  );

  /// No description provided for @sliceFilamentSettingsFromPreset.
  ///
  /// In en, this message translates to:
  /// **'From preset'**
  String get sliceFilamentSettingsFromPreset;

  /// No description provided for @sliceFilamentSettingsNotNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a number'**
  String get sliceFilamentSettingsNotNumber;

  /// No description provided for @sliceFilamentSettingsNotWhole.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number'**
  String get sliceFilamentSettingsNotWhole;

  /// No description provided for @sliceFilamentSettingsRange.
  ///
  /// In en, this message translates to:
  /// **'From {min} to {max}'**
  String sliceFilamentSettingsRange(String min, String max);

  /// No description provided for @sliceFilamentSettingsRangeAbove.
  ///
  /// In en, this message translates to:
  /// **'More than {min}, up to {max}'**
  String sliceFilamentSettingsRangeAbove(String min, String max);

  /// No description provided for @sliceFilamentSettingsReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get sliceFilamentSettingsReset;

  /// No description provided for @sliceFilamentSettingsResetField.
  ///
  /// In en, this message translates to:
  /// **'Reset {setting}'**
  String sliceFilamentSettingsResetField(String setting);

  /// No description provided for @sliceFilamentSettingsSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get sliceFilamentSettingsSave;

  /// No description provided for @sliceFilamentSettingNozzleTemperature.
  ///
  /// In en, this message translates to:
  /// **'Nozzle temperature'**
  String get sliceFilamentSettingNozzleTemperature;

  /// No description provided for @sliceFilamentSettingNozzleTemperatureFirstLayer.
  ///
  /// In en, this message translates to:
  /// **'Nozzle temperature, first layer'**
  String get sliceFilamentSettingNozzleTemperatureFirstLayer;

  /// No description provided for @sliceFilamentSettingFlowRatio.
  ///
  /// In en, this message translates to:
  /// **'Flow ratio'**
  String get sliceFilamentSettingFlowRatio;

  /// No description provided for @sliceFilamentSettingRetractionLength.
  ///
  /// In en, this message translates to:
  /// **'Retraction length'**
  String get sliceFilamentSettingRetractionLength;

  /// No description provided for @sliceFilamentSettingMaxVolumetricSpeed.
  ///
  /// In en, this message translates to:
  /// **'Max volumetric speed'**
  String get sliceFilamentSettingMaxVolumetricSpeed;

  /// No description provided for @certProblemTitle.
  ///
  /// In en, this message translates to:
  /// **'Certificate problem'**
  String get certProblemTitle;

  /// No description provided for @certCauseWrongAddress.
  ///
  /// In en, this message translates to:
  /// **'The certificate is for another address'**
  String get certCauseWrongAddress;

  /// No description provided for @certCauseExpired.
  ///
  /// In en, this message translates to:
  /// **'The certificate has expired'**
  String get certCauseExpired;

  /// No description provided for @certCauseNotYetValid.
  ///
  /// In en, this message translates to:
  /// **'The certificate is not valid yet'**
  String get certCauseNotYetValid;

  /// No description provided for @certCauseIncompleteChain.
  ///
  /// In en, this message translates to:
  /// **'The server does not send its full certificate chain'**
  String get certCauseIncompleteChain;

  /// No description provided for @certCauseUnknownIssuer.
  ///
  /// In en, this message translates to:
  /// **'This phone does not trust the issuer'**
  String get certCauseUnknownIssuer;

  /// No description provided for @certHintWrongAddress.
  ///
  /// In en, this message translates to:
  /// **'The server sent a certificate issued to {name}. You connected to {host}. Use that name instead.'**
  String certHintWrongAddress(String name, String host);

  /// No description provided for @certHintWrongAddressNoName.
  ///
  /// In en, this message translates to:
  /// **'The certificate was issued to a different name than the one you connected to. Use the name it was issued to.'**
  String get certHintWrongAddressNoName;

  /// No description provided for @certHintIncompleteChain.
  ///
  /// In en, this message translates to:
  /// **'The server sends only its own certificate. It should send the full chain as well: use fullchain.pem instead of cert.pem.'**
  String get certHintIncompleteChain;

  /// No description provided for @certHintUnknownIssuer.
  ///
  /// In en, this message translates to:
  /// **'If this is your own certificate authority, import its certificate. A public authority can fail the same way when the server leaves out its intermediate certificate.'**
  String get certHintUnknownIssuer;

  /// No description provided for @certHintExpired.
  ///
  /// In en, this message translates to:
  /// **'It expired on {date}. Check the server, and this phone\'s clock.'**
  String certHintExpired(String date);

  /// No description provided for @certHintNotYetValid.
  ///
  /// In en, this message translates to:
  /// **'It becomes valid on {date}. Check this phone\'s clock.'**
  String certHintNotYetValid(String date);

  /// No description provided for @certHintOther.
  ///
  /// In en, this message translates to:
  /// **'This phone could not verify the certificate. Compare it with the one you expect.'**
  String get certHintOther;

  /// No description provided for @certSheetSent.
  ///
  /// In en, this message translates to:
  /// **'What the server sent'**
  String get certSheetSent;

  /// No description provided for @certIssuedTo.
  ///
  /// In en, this message translates to:
  /// **'Issued to'**
  String get certIssuedTo;

  /// No description provided for @certIssuedBy.
  ///
  /// In en, this message translates to:
  /// **'Issued by'**
  String get certIssuedBy;

  /// No description provided for @certValid.
  ///
  /// In en, this message translates to:
  /// **'Valid'**
  String get certValid;

  /// No description provided for @certFingerprint.
  ///
  /// In en, this message translates to:
  /// **'Fingerprint (SHA-256)'**
  String get certFingerprint;

  /// No description provided for @certCopyFingerprint.
  ///
  /// In en, this message translates to:
  /// **'Copy fingerprint'**
  String get certCopyFingerprint;

  /// No description provided for @certFingerprintCopied.
  ///
  /// In en, this message translates to:
  /// **'Fingerprint copied'**
  String get certFingerprintCopied;

  /// No description provided for @certViewNote.
  ///
  /// In en, this message translates to:
  /// **'Looking at a certificate does not trust it.'**
  String get certViewNote;

  /// No description provided for @certUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The certificate could not be read from the server.'**
  String get certUnavailable;

  /// No description provided for @certHintClock.
  ///
  /// In en, this message translates to:
  /// **'Check the server, and this phone\'s clock.'**
  String get certHintClock;

  /// No description provided for @queueSettingsWakeTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch on a printer waiting for its plate'**
  String get queueSettingsWakeTitle;

  /// No description provided for @queueSettingsWakeDesc.
  ///
  /// In en, this message translates to:
  /// **'For a job queued on one printer. Off: a switched-off printer stays off until its plate is confirmed. On: it is switched on anyway, for example to check the plate on its camera.'**
  String get queueSettingsWakeDesc;

  /// Title of the archive settings screen and of its entry in the server settings hub.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archiveSettingsTitle;

  /// Subtitle of the Archive entry in the server settings hub.
  ///
  /// In en, this message translates to:
  /// **'Timelapses kept on the printer'**
  String get serverSettingsArchiveSubtitle;

  /// Title of the switch that makes the server delete a timelapse from the printer once it is archived.
  ///
  /// In en, this message translates to:
  /// **'Delete timelapses from the printer'**
  String get archiveDeleteTimelapseTitle;

  /// Explains the delete-timelapses switch, including that off keeps them.
  ///
  /// In en, this message translates to:
  /// **'A timelapse is removed from the printer\'s storage once it is in the archive and its size is checked. Off keeps the videos on the printer.'**
  String get archiveDeleteTimelapseDesc;

  /// Slice form switch under slice-all-plates (web: slice.onePerPlateToggle)
  ///
  /// In en, this message translates to:
  /// **'One file per plate'**
  String get sliceOnePerPlate;

  /// Line under the one-file-per-plate switch
  ///
  /// In en, this message translates to:
  /// **'Each plate saved as its own file, numbered.'**
  String get sliceOnePerPlateHint;

  /// Line under the slice-all-plates switch while one file per plate is on
  ///
  /// In en, this message translates to:
  /// **'The filaments cover every slot of the project.'**
  String get sliceAllPlatesSeparateHint;

  /// Submit label with one file per plate (web: slice.actionAllSeparate)
  ///
  /// In en, this message translates to:
  /// **'Slice {count} plates as separate files'**
  String sliceAllPlatesSeparate(int count);

  /// Slice result when the job made one file per plate
  ///
  /// In en, this message translates to:
  /// **'Saved as {count} files'**
  String sliceDoneFiles(int count);

  /// Queue form, over the chips of more models an 'Any X1C' job may run on (web: printModal.printerSelector.alsoModels)
  ///
  /// In en, this message translates to:
  /// **'Also print on'**
  String get queueEditAlsoPrintOn;

  /// Object editor, web: slice.orientation.editCount
  ///
  /// In en, this message translates to:
  /// **'Edits: {count}'**
  String sliceObjectCount(int count);

  /// Object editor, web: slice.orientation.archiveSourceUnavailable
  ///
  /// In en, this message translates to:
  /// **'No un-sliced source is stored for this archive. Geometry controls are unavailable.'**
  String get sliceObjectNoSource;

  /// Object editor, web: slice.orientation.objectFallback
  ///
  /// In en, this message translates to:
  /// **'Object {index}'**
  String sliceObjectFallback(int index);

  /// Object editor, web: slice.orientation.empty
  ///
  /// In en, this message translates to:
  /// **'No rotatable objects found in this file.'**
  String get sliceObjectsEmpty;

  /// Object editor, web: slice.orientation.axisLabel
  ///
  /// In en, this message translates to:
  /// **'{axis} rotation in degrees'**
  String sliceObjectRotationAxis(String axis);

  /// Object editor, web: slice.orientation.rotateMinus
  ///
  /// In en, this message translates to:
  /// **'Rotate {axis} by −{degrees} degrees'**
  String sliceObjectRotateMinus(String axis, int degrees);

  /// Object editor, web: slice.orientation.rotatePlus
  ///
  /// In en, this message translates to:
  /// **'Rotate {axis} by +{degrees} degrees'**
  String sliceObjectRotatePlus(String axis, int degrees);

  /// Object editor, web: slice.orientation.positionAxisLabel
  ///
  /// In en, this message translates to:
  /// **'Position {axis} (mm)'**
  String sliceObjectPositionAxis(String axis);

  /// Object editor, web: slice.orientation.resetObject
  ///
  /// In en, this message translates to:
  /// **'Reset object'**
  String get sliceObjectReset;

  /// Object editor, web: slice.orientation.resetAll
  ///
  /// In en, this message translates to:
  /// **'Reset all changes'**
  String get sliceObjectResetAll;

  /// Object editor, web: slice.orientation.modeRotate
  ///
  /// In en, this message translates to:
  /// **'Rotate'**
  String get sliceObjectRotate;

  /// Object editor, web: slice.orientation.modeMove
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get sliceObjectMove;

  /// Object editor, web: slice.orientation.degreesHint
  ///
  /// In en, this message translates to:
  /// **'Rotations use printer coordinates in X, Y, then Z order. Position offsets are millimeters relative to the source.'**
  String get sliceObjectDegreesHint;

  /// Object editor, web: slice.orientation.autoOrientLocked
  ///
  /// In en, this message translates to:
  /// **'Auto-orient is controlling rotations during preview and slicing. Manual rotations are temporarily ignored.'**
  String get sliceObjectOrientLocked;

  /// Object editor, web: slice.orientation.autoArrangeLocked
  ///
  /// In en, this message translates to:
  /// **'Auto-arrange is controlling placement during preview and slicing. Manual movement is temporarily ignored.'**
  String get sliceObjectArrangeLocked;

  /// Slice form row and object editor title
  ///
  /// In en, this message translates to:
  /// **'Rotate and move objects'**
  String get sliceObjects;

  /// Closes the object editor
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get sliceObjectsDone;

  /// Object editor preview failed
  ///
  /// In en, this message translates to:
  /// **'Could not load the model'**
  String get sliceModelError;

  /// Object editor preview refused
  ///
  /// In en, this message translates to:
  /// **'The server would not hand over the model file ({status}).'**
  String sliceModelHttpError(int status);

  /// No description provided for @labelGroupPrinter.
  ///
  /// In en, this message translates to:
  /// **'Label printer'**
  String get labelGroupPrinter;

  /// No description provided for @labelGroupSheet.
  ///
  /// In en, this message translates to:
  /// **'Sticker sheet, any printer'**
  String get labelGroupSheet;

  /// No description provided for @labelGroupAms.
  ///
  /// In en, this message translates to:
  /// **'AMS holder'**
  String get labelGroupAms;

  /// No description provided for @labelMoreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get labelMoreOptions;

  /// No description provided for @labelServerPrinterSetUp.
  ///
  /// In en, this message translates to:
  /// **'Set up the server’s printer'**
  String get labelServerPrinterSetUp;

  /// No description provided for @inventoryLabelsDymo99012.
  ///
  /// In en, this message translates to:
  /// **'DYMO 99012 / 99013 (89 × 36 mm)'**
  String get inventoryLabelsDymo99012;

  /// No description provided for @inventoryLabelsDymo11352.
  ///
  /// In en, this message translates to:
  /// **'DYMO 11352 (54 × 25 mm)'**
  String get inventoryLabelsDymo11352;

  /// No description provided for @inventoryLabelsDymoHint.
  ///
  /// In en, this message translates to:
  /// **'One per page; print it with the DYMO driver.'**
  String get inventoryLabelsDymoHint;

  /// No description provided for @labelSheetPage4x6.
  ///
  /// In en, this message translates to:
  /// **'4 × 6 in'**
  String get labelSheetPage4x6;

  /// No description provided for @stepLower.
  ///
  /// In en, this message translates to:
  /// **'Lower by {step}'**
  String stepLower(String step);

  /// No description provided for @stepRaise.
  ///
  /// In en, this message translates to:
  /// **'Raise by {step}'**
  String stepRaise(String step);

  /// No description provided for @stepDecrease.
  ///
  /// In en, this message translates to:
  /// **'Decrease by {step}'**
  String stepDecrease(String step);

  /// No description provided for @stepIncrease.
  ///
  /// In en, this message translates to:
  /// **'Increase by {step}'**
  String stepIncrease(String step);

  /// No description provided for @dryTempLess.
  ///
  /// In en, this message translates to:
  /// **'Temperature: lower by 1°C'**
  String get dryTempLess;

  /// No description provided for @dryTempMore.
  ///
  /// In en, this message translates to:
  /// **'Temperature: raise by 1°C'**
  String get dryTempMore;

  /// No description provided for @dryTimeLess.
  ///
  /// In en, this message translates to:
  /// **'Time: shorten by one hour'**
  String get dryTimeLess;

  /// No description provided for @dryTimeMore.
  ///
  /// In en, this message translates to:
  /// **'Time: extend by one hour'**
  String get dryTimeMore;

  /// No description provided for @colorNameTeal.
  ///
  /// In en, this message translates to:
  /// **'Teal'**
  String get colorNameTeal;

  /// No description provided for @colorWheelHint.
  ///
  /// In en, this message translates to:
  /// **'Colour wheel. You can also type the colour as a HEX code'**
  String get colorWheelHint;

  /// No description provided for @pickerIconName.
  ///
  /// In en, this message translates to:
  /// **'{icon, select, droplet{Droplet} flame{Flame} ruler{Ruler} sparkles{Sparkles} square{Square} cable{Cable} wrench{Wrench} calendar{Calendar} timer{Timer} cog{Cog} fan{Fan} zap{Lightning} wind{Wind} thermometer{Thermometer} layers{Layers} box{Box} target{Target} refreshcw{Refresh} settings{Settings} filter{Filter} circledot{Circle with dot} globe{Globe} link{Link} externallink{External link} book{Book} filetext{Document} home{Home} star{Star} heart{Heart} bookmark{Bookmark} shoppingcart{Shopping cart} music{Music note} video{Video} image{Picture} camera{Camera} map{Map} compass{Compass} coffee{Coffee} gift{Gift} cloud{Cloud} database{Database} folder{Folder} mail{Envelope} phone{Phone} user{Person} users{People} server{Server} terminal{Terminal} code{Code} other{Icon}}'**
  String pickerIconName(String icon);

  /// No description provided for @sliceCopies.
  ///
  /// In en, this message translates to:
  /// **'Copies of the plate'**
  String get sliceCopies;

  /// No description provided for @sliceCopiesHint.
  ///
  /// In en, this message translates to:
  /// **'The slicer arranges them on one bed. It fails if they do not fit.'**
  String get sliceCopiesHint;

  /// No description provided for @sliceObjectCopiesLocked.
  ///
  /// In en, this message translates to:
  /// **'The slicer places the copies, so manual moves are ignored.'**
  String get sliceObjectCopiesLocked;

  /// No description provided for @airPurifier.
  ///
  /// In en, this message translates to:
  /// **'Air purifier'**
  String get airPurifier;

  /// No description provided for @airPurifierFan.
  ///
  /// In en, this message translates to:
  /// **'Fan'**
  String get airPurifierFan;

  /// No description provided for @airPurifierFanRpm.
  ///
  /// In en, this message translates to:
  /// **'{rpm} rpm'**
  String airPurifierFanRpm(String rpm);

  /// No description provided for @airPurifierFilterUsed.
  ///
  /// In en, this message translates to:
  /// **'Filter used'**
  String get airPurifierFilterUsed;

  /// No description provided for @airPurifierModeMax.
  ///
  /// In en, this message translates to:
  /// **'Max'**
  String get airPurifierModeMax;

  /// No description provided for @airPurifierModeStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get airPurifierModeStandard;

  /// No description provided for @airPurifierModeSilent.
  ///
  /// In en, this message translates to:
  /// **'Silent'**
  String get airPurifierModeSilent;

  /// No description provided for @airPurifierModeOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get airPurifierModeOff;

  /// No description provided for @spoolbuddyTitle.
  ///
  /// In en, this message translates to:
  /// **'SpoolBuddy'**
  String get spoolbuddyTitle;

  /// No description provided for @serverSettingsSpoolbuddySubtitle.
  ///
  /// In en, this message translates to:
  /// **'The weight the scale scans from'**
  String get serverSettingsSpoolbuddySubtitle;

  /// No description provided for @scanStartWeight.
  ///
  /// In en, this message translates to:
  /// **'Start scanning from'**
  String get scanStartWeight;

  /// No description provided for @scanStartWeightDesc.
  ///
  /// In en, this message translates to:
  /// **'Anything lighter is ignored, e.g. a dust cover.'**
  String get scanStartWeightDesc;

  /// No description provided for @scanStartWeightFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the weight'**
  String get scanStartWeightFailed;

  /// No description provided for @scanStartWeightLess.
  ///
  /// In en, this message translates to:
  /// **'Less weight'**
  String get scanStartWeightLess;

  /// No description provided for @scanStartWeightMore.
  ///
  /// In en, this message translates to:
  /// **'More weight'**
  String get scanStartWeightMore;

  /// No description provided for @spoolbuddyNone.
  ///
  /// In en, this message translates to:
  /// **'No SpoolBuddy with this setting'**
  String get spoolbuddyNone;

  /// No description provided for @liveviewChamber.
  ///
  /// In en, this message translates to:
  /// **'Chamber'**
  String get liveviewChamber;

  /// No description provided for @liveviewNow.
  ///
  /// In en, this message translates to:
  /// **'Live view: {camera}'**
  String liveviewNow(String camera);

  /// No description provided for @liveviewSwitching.
  ///
  /// In en, this message translates to:
  /// **'Switching to {camera}…'**
  String liveviewSwitching(String camera);

  /// No description provided for @liveviewSwitched.
  ///
  /// In en, this message translates to:
  /// **'Live view: {camera}. Bambu Studio and Handy switched too.'**
  String liveviewSwitched(String camera);

  /// No description provided for @liveviewNotConfirmed.
  ///
  /// In en, this message translates to:
  /// **'The printer did not confirm the switch. It may be busy.'**
  String get liveviewNotConfirmed;

  /// No description provided for @liveviewChangedElsewhere.
  ///
  /// In en, this message translates to:
  /// **'The live view was switched elsewhere: {camera}'**
  String liveviewChangedElsewhere(String camera);

  /// No description provided for @editPrinterDetectionCamera.
  ///
  /// In en, this message translates to:
  /// **'Failure detection camera'**
  String get editPrinterDetectionCamera;

  /// No description provided for @editPrinterDetectionCameraHelp.
  ///
  /// In en, this message translates to:
  /// **'Detection works while this camera is on the live view.'**
  String get editPrinterDetectionCameraHelp;

  /// No description provided for @editPrinterDetectionAtStart.
  ///
  /// In en, this message translates to:
  /// **'Turn it on for prints'**
  String get editPrinterDetectionAtStart;

  /// No description provided for @editPrinterDetectionAtStartHelp.
  ///
  /// In en, this message translates to:
  /// **'Bambu Studio and Handy switch too.'**
  String get editPrinterDetectionAtStartHelp;

  /// No description provided for @aiDetectionPaused.
  ///
  /// In en, this message translates to:
  /// **'Detection paused'**
  String get aiDetectionPaused;

  /// No description provided for @aiDetectionPausedWhy.
  ///
  /// In en, this message translates to:
  /// **'Failure detection watches through the {wanted} camera, but {live} is live.'**
  String aiDetectionPausedWhy(String wanted, String live);

  /// No description provided for @aiDetectionSwitchBack.
  ///
  /// In en, this message translates to:
  /// **'Switch to: {camera}'**
  String aiDetectionSwitchBack(String camera);

  /// No description provided for @aiDetectionReadLive.
  ///
  /// In en, this message translates to:
  /// **'Detect with: {camera}'**
  String aiDetectionReadLive(String camera);

  /// No description provided for @aiDetectionReadLiveHelp.
  ///
  /// In en, this message translates to:
  /// **'The live view stays as it is.'**
  String get aiDetectionReadLiveHelp;

  /// No description provided for @plateCheckTitle.
  ///
  /// In en, this message translates to:
  /// **'Plate check'**
  String get plateCheckTitle;

  /// No description provided for @plateCheckSwitch.
  ///
  /// In en, this message translates to:
  /// **'Check before printing'**
  String get plateCheckSwitch;

  /// No description provided for @plateCheckSwitchHint.
  ///
  /// In en, this message translates to:
  /// **'When something is on the plate, the server pauses the print.'**
  String get plateCheckSwitchHint;

  /// No description provided for @plateCheckEmpty.
  ///
  /// In en, this message translates to:
  /// **'The plate looks empty'**
  String get plateCheckEmpty;

  /// No description provided for @plateCheckNotEmpty.
  ///
  /// In en, this message translates to:
  /// **'Something is on the plate'**
  String get plateCheckNotEmpty;

  /// No description provided for @plateCheckDifference.
  ///
  /// In en, this message translates to:
  /// **'Difference: {difference}'**
  String plateCheckDifference(String difference);

  /// No description provided for @plateCheckConfidence.
  ///
  /// In en, this message translates to:
  /// **'Confidence: {confidence}'**
  String plateCheckConfidence(String confidence);

  /// No description provided for @plateCheckNow.
  ///
  /// In en, this message translates to:
  /// **'Check now'**
  String get plateCheckNow;

  /// No description provided for @plateCheckRunning.
  ///
  /// In en, this message translates to:
  /// **'Checking the plate'**
  String get plateCheckRunning;

  /// No description provided for @plateCheckEditArea.
  ///
  /// In en, this message translates to:
  /// **'Change area'**
  String get plateCheckEditArea;

  /// No description provided for @plateCheckPhotos.
  ///
  /// In en, this message translates to:
  /// **'Photos of the empty plate ({count} of {max})'**
  String plateCheckPhotos(int count, int max);

  /// No description provided for @plateCheckUnnamed.
  ///
  /// In en, this message translates to:
  /// **'No name'**
  String get plateCheckUnnamed;

  /// No description provided for @plateCheckAddPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get plateCheckAddPhoto;

  /// No description provided for @plateCheckFirstTitle.
  ///
  /// In en, this message translates to:
  /// **'Take a photo of the empty plate'**
  String get plateCheckFirstTitle;

  /// No description provided for @plateCheckFirstBody.
  ///
  /// In en, this message translates to:
  /// **'Take everything off it. The server compares the plate with this photo before every print.'**
  String get plateCheckFirstBody;

  /// No description provided for @plateCheckNoPhotoFrom.
  ///
  /// In en, this message translates to:
  /// **'There is no photo from this camera yet: {camera}'**
  String plateCheckNoPhotoFrom(String camera);

  /// No description provided for @plateCheckTakePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get plateCheckTakePhoto;

  /// No description provided for @plateCheckPhotoSaved.
  ///
  /// In en, this message translates to:
  /// **'Photo saved'**
  String get plateCheckPhotoSaved;

  /// No description provided for @plateCheckPhotoFailed.
  ///
  /// In en, this message translates to:
  /// **'The photo could not be saved'**
  String get plateCheckPhotoFailed;

  /// No description provided for @plateCheckDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this photo?'**
  String get plateCheckDeleteTitle;

  /// No description provided for @plateCheckDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'The server will no longer compare the plate with it.'**
  String get plateCheckDeleteBody;

  /// No description provided for @plateCheckArea.
  ///
  /// In en, this message translates to:
  /// **'Plate area'**
  String get plateCheckArea;

  /// No description provided for @plateCheckAreaHint.
  ///
  /// In en, this message translates to:
  /// **'Drag the frame or its corners so that it covers only the plate.'**
  String get plateCheckAreaHint;

  /// No description provided for @plateCheckAreaLeft.
  ///
  /// In en, this message translates to:
  /// **'From the left: {percent}%'**
  String plateCheckAreaLeft(int percent);

  /// No description provided for @plateCheckAreaTop.
  ///
  /// In en, this message translates to:
  /// **'From the top: {percent}%'**
  String plateCheckAreaTop(int percent);

  /// No description provided for @plateCheckAreaWidth.
  ///
  /// In en, this message translates to:
  /// **'Width: {percent}%'**
  String plateCheckAreaWidth(int percent);

  /// No description provided for @plateCheckAreaHeight.
  ///
  /// In en, this message translates to:
  /// **'Height: {percent}%'**
  String plateCheckAreaHeight(int percent);

  /// No description provided for @plateCheckNotRun.
  ///
  /// In en, this message translates to:
  /// **'The plate could not be checked'**
  String get plateCheckNotRun;

  /// No description provided for @plateCheckFailedBody.
  ///
  /// In en, this message translates to:
  /// **'{printer} keeps printing. Reason: {reason}'**
  String plateCheckFailedBody(String printer, String reason);

  /// No description provided for @plateCheckNoFrame.
  ///
  /// In en, this message translates to:
  /// **'no picture from the camera'**
  String get plateCheckNoFrame;

  /// No description provided for @plateCheckBadFrame.
  ///
  /// In en, this message translates to:
  /// **'the camera picture could not be read'**
  String get plateCheckBadFrame;

  /// No description provided for @plateCheckAnalysisFailed.
  ///
  /// In en, this message translates to:
  /// **'the picture could not be processed'**
  String get plateCheckAnalysisFailed;

  /// No description provided for @plateCheckNoAnalysis.
  ///
  /// In en, this message translates to:
  /// **'image analysis is not installed on the server'**
  String get plateCheckNoAnalysis;

  /// No description provided for @plateCheckNoPhoto.
  ///
  /// In en, this message translates to:
  /// **'there is no photo of the empty plate'**
  String get plateCheckNoPhoto;

  /// No description provided for @plateCheckNoCameraPhoto.
  ///
  /// In en, this message translates to:
  /// **'there is no photo from the live camera yet'**
  String get plateCheckNoCameraPhoto;

  /// No description provided for @plateCheckError.
  ///
  /// In en, this message translates to:
  /// **'an unexpected error'**
  String get plateCheckError;

  /// No description provided for @plateCheckListChanged.
  ///
  /// In en, this message translates to:
  /// **'The photo list was just refreshed. Try again.'**
  String get plateCheckListChanged;

  /// No description provided for @widgetUntil.
  ///
  /// In en, this message translates to:
  /// **'until {time}'**
  String widgetUntil(String time);

  /// No description provided for @widgetStale.
  ///
  /// In en, this message translates to:
  /// **'Data from {hours} h ago'**
  String widgetStale(String hours);

  /// No description provided for @widgetLastState.
  ///
  /// In en, this message translates to:
  /// **'Last seen: {state}. Tap to refresh.'**
  String widgetLastState(String state);

  /// No description provided for @widgetSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Widget'**
  String get widgetSettingsTitle;

  /// No description provided for @widgetSettingsAuto.
  ///
  /// In en, this message translates to:
  /// **'The one printing'**
  String get widgetSettingsAuto;

  /// No description provided for @widgetSettingsPrinter.
  ///
  /// In en, this message translates to:
  /// **'Printer'**
  String get widgetSettingsPrinter;

  /// No description provided for @widgetSettingsSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get widgetSettingsSave;

  /// No description provided for @inventoryGroupSpools.
  ///
  /// In en, this message translates to:
  /// **'Group identical spools'**
  String get inventoryGroupSpools;

  /// No description provided for @inventoryStockByColour.
  ///
  /// In en, this message translates to:
  /// **'Stock by color'**
  String get inventoryStockByColour;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'cs',
    'de',
    'en',
    'es',
    'fr',
    'pl',
    'pt',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'pt':
      {
        switch (locale.countryCode) {
          case 'BR':
            return AppLocalizationsPtBr();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'cs':
      return AppLocalizationsCs();
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'pl':
      return AppLocalizationsPl();
    case 'pt':
      return AppLocalizationsPt();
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
