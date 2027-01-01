// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get printersTitle => 'Printers';

  @override
  String get changeServer => 'Change server';

  @override
  String get sessionExpired => 'Session expired — sign in again';

  @override
  String get signInRequiredTitle => 'Sign in again';

  @override
  String get signInRequiredBody =>
      'The server rejected your saved password, so the app stopped retrying it — repeated attempts get an account locked out. Sign in again, and use a new password if it was changed.';

  @override
  String get signInRequiredAction => 'Sign in';

  @override
  String get signInRequiredTwoFactorBody =>
      'Your account now asks for a second factor, and the app cannot supply one in the background — so it stopped signing in on its own. Sign in again and enter the code.';

  @override
  String get signInRequiredMissingBody =>
      'A security update or a restored backup invalidated the key that encrypted your saved sign-in. Nothing else was lost.';

  @override
  String get serverUnreachableStale =>
      'Server unreachable — data may be out of date';

  @override
  String get wsReconnecting => 'No live connection — refreshing every 5 s';

  @override
  String get connLive => 'Live';

  @override
  String get connLiveTooltip => 'Real-time updates over WebSocket';

  @override
  String get connPolling => 'Polling';

  @override
  String get connPollingTooltip => 'No live link — refreshing every 5 s (REST)';

  @override
  String get connectFailed => 'Could not connect to the server';

  @override
  String get filePickerFailed => 'The file dialog could not be opened';

  @override
  String get retry => 'Try again';

  @override
  String get back => 'Back';

  @override
  String get searchPrinters => 'Search printers…';

  @override
  String get noPrinters => 'No printers — add them on the server';

  @override
  String noSearchResults(String query) {
    return 'No results for “$query”';
  }

  @override
  String get noPrintersMatchFilters => 'No printers match the current filters';

  @override
  String get dashboardFilters => 'Filters and sort';

  @override
  String get filterStatus => 'Status';

  @override
  String get filtersClear => 'Clear';

  @override
  String get hideOffline => 'Hide offline';

  @override
  String get statusAll => 'All';

  @override
  String get statusPrinting => 'Printing';

  @override
  String get statusIdle => 'Idle';

  @override
  String get statusPaused => 'Paused';

  @override
  String get statusFinished => 'Finished';

  @override
  String get statusErrorFilter => 'Error';

  @override
  String get statusOfflineFilter => 'Offline';

  @override
  String get addPrinterTitle => 'Add printer';

  @override
  String get addPrinterName => 'Name';

  @override
  String get addPrinterIp => 'IP address';

  @override
  String get addPrinterSerial => 'Serial number';

  @override
  String get addPrinterAccessCode => 'Access code';

  @override
  String get addPrinterRevealAccessCode => 'Show access code';

  @override
  String get addPrinterHideAccessCode => 'Hide access code';

  @override
  String get addPrinterModel => 'Model';

  @override
  String get addPrinterModelOptional => 'Optional';

  @override
  String get addPrinterModelNone => 'Not set';

  @override
  String get addPrinterLocation => 'Location';

  @override
  String get addPrinterLocationOptional => 'Optional';

  @override
  String get printerLocationsManage => 'Manage locations';

  @override
  String get addPrinterSubmit => 'Add printer';

  @override
  String get addPrinterConnectionNote =>
      'The server verifies the connection before saving, so a wrong IP or access code is reported and nothing is created.';

  @override
  String get addPrinterRequiredField => 'Required';

  @override
  String get addPrinterSuccess => 'Printer added';

  @override
  String get addPrinterErrConnection =>
      'Could not connect to the printer. Check the IP address, serial number and access code, and make sure LAN-only mode is on.';

  @override
  String get addPrinterErrDuplicate =>
      'A printer with this serial number already exists';

  @override
  String get addPrinterErrForbidden =>
      'You do not have permission to add printers';

  @override
  String get addPrinterErrGeneric => 'Could not add the printer. Try again.';

  @override
  String get addPrinterAutoArchive => 'Auto-archive completed prints';

  @override
  String get editPrinterTitle => 'Edit printer';

  @override
  String get editPrinterSubmit => 'Save changes';

  @override
  String get editPrinterSaved => 'Printer saved';

  @override
  String get editPrinterSerialLocked => 'Serial number cannot be changed';

  @override
  String get editPrinterAccessCodeKeep => 'Leave empty to keep the current one';

  @override
  String get editPrinterMaintenance => 'Maintenance mode';

  @override
  String get editPrinterMaintenanceHelp =>
      'Pauses the connection, queued jobs and notifications for this printer.';

  @override
  String editPrinterWearCost(String currency) {
    return 'Wear cost per printing hour ($currency)';
  }

  @override
  String get editPrinterWearCostHelp =>
      'Added to new prints only. Leave empty to turn it off.';

  @override
  String get editPrinterWearCostInvalid => 'Enter a number from 0 to 100000';

  @override
  String get editPrinterPreflightWarning =>
      'Some connection checks failed. This printer may show as offline. Review the checks below, fix what you can, or save anyway.';

  @override
  String get editPrinterSaveAnyway => 'Save anyway';

  @override
  String get addPrinterScanTitle => 'Find printers on the network';

  @override
  String get addPrinterSubnet => 'Subnet to scan';

  @override
  String get addPrinterScanButton => 'Scan subnet for printers';

  @override
  String get addPrinterDiscoverNetwork => 'Discover printers on network';

  @override
  String addPrinterScanning(int scanned, int total) {
    return 'Scanning… $scanned/$total';
  }

  @override
  String get addPrinterScanningPlain => 'Scanning…';

  @override
  String get addPrinterScanNoResults => 'No printers found';

  @override
  String get addPrinterScanError => 'Scan failed. Try again.';

  @override
  String get addPrinterSubnetCustomOption => 'Custom subnet…';

  @override
  String get addPrinterSubnetCustomLabel => 'Custom subnet (CIDR)';

  @override
  String get addPrinterSubnetDockerNote =>
      'Docker detected. Enter your printer\'s subnet in CIDR notation. Requires network_mode: host in docker-compose.yml.';

  @override
  String get addPrinterSubnetCustomNote =>
      'Use a custom subnet if your printer is on a different network than the server. The FTP (990) and MQTT (8883) ports must be reachable across the routing boundary.';

  @override
  String get addPrinterDiagnostic => 'Run diagnostic';

  @override
  String get addPrinterDiagnosticRunning => 'Running diagnostic…';

  @override
  String get addPrinterDiagnosticError => 'Diagnostic failed. Try again.';

  @override
  String get diagOverallOk => 'All checks passed';

  @override
  String get diagOverallWarnings => 'Completed with warnings';

  @override
  String get diagOverallProblems => 'Problems found';

  @override
  String get diagCheckPortMqtt => 'MQTT port (8883)';

  @override
  String get diagCheckPortFtps => 'FTPS port (990)';

  @override
  String get diagCheckPortRtsps => 'Camera port (322)';

  @override
  String get diagCheckNetworkMode => 'Network mode';

  @override
  String get diagCheckSubnet => 'Subnet reachability';

  @override
  String get diagCheckMqttAuth => 'MQTT credentials';

  @override
  String get diagCheckDeveloperMode => 'Developer / LAN mode';

  @override
  String get changeServerQuestion => 'Change server?';

  @override
  String get changeServerWarning =>
      'The saved profile and credentials will be removed.';

  @override
  String get cancel => 'Cancel';

  @override
  String get clear => 'Clear';

  @override
  String get change => 'Change';

  @override
  String get noActivePrints => 'No active prints';

  @override
  String printingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count printing',
      one: '$count printing',
    );
    return '$_temp0';
  }

  @override
  String get nextAvailableLabel => 'Next available: ';

  @override
  String get tempNozzle => 'Nozzle';

  @override
  String get tempBed => 'Bed';

  @override
  String get tempChamber => 'Chamber';

  @override
  String tempNozzleNumbered(String n) {
    return 'Nozzle $n';
  }

  @override
  String get ctrlFanPart => 'Part cooling fan';

  @override
  String get ctrlFanAux => 'Aux fan';

  @override
  String get ctrlFanAux2 => 'Left aux fan';

  @override
  String get ctrlFanChamber => 'Chamber fan';

  @override
  String get ctrlFanExhaust => 'Exhaust fan';

  @override
  String get ctrlFanPartShort => 'Part';

  @override
  String get ctrlFanAuxShort => 'Aux';

  @override
  String get ctrlFanAux2Short => 'Aux L';

  @override
  String get ctrlFanChamberShort => 'Chamber';

  @override
  String get ctrlFanExhaustShort => 'Exhaust';

  @override
  String get ctrlFanPartLabel => 'Part cooling';

  @override
  String get ctrlFanAuxLabel => 'Aux';

  @override
  String get ctrlFanAux2Label => 'Left aux';

  @override
  String get ctrlFanChamberLabel => 'Chamber';

  @override
  String get ctrlFanExhaustLabel => 'Exhaust';

  @override
  String get ctrlSpeed => 'Speed';

  @override
  String get ctrlLight => 'Chamber light';

  @override
  String get ctrlAirduct => 'Airduct';

  @override
  String get ctrlAirductCooling => 'Cooling';

  @override
  String get ctrlAirductHeating => 'Heating';

  @override
  String get ctrlAirductPrintTitle => 'Switch the chamber during a print?';

  @override
  String get ctrlAirductPrintBody =>
      'Changing between heating and cooling mid-print changes the temperature the print is made at, and can ruin it.';

  @override
  String get ctrlOff => 'Off';

  @override
  String get ctrlSet => 'Set';

  @override
  String get ctrlActivate => 'Activate';

  @override
  String get ctrlNozzleActive => 'Active';

  @override
  String get amsDryer => 'Dryer';

  @override
  String get ctrlDry => 'Dry';

  @override
  String get ctrlDrying => 'Drying';

  @override
  String get ctrlDryNotRunning => 'Not running';

  @override
  String get ctrlDryNotRunningHint =>
      'The printer holds a drying timer, but it is not counting down, and the AMS reports no drying. The cycle never started or was paused, for example by the power limit or the current print.';

  @override
  String get ctrlDryStart => 'Start';

  @override
  String get ctrlDryFilament => 'Filament';

  @override
  String get ctrlDryTemp => 'Temperature';

  @override
  String get ctrlDryDuration => 'Duration';

  @override
  String ctrlDryHours(int h) {
    return '$h h';
  }

  @override
  String get ctrlDryAutoIdle => 'Auto-drying when humidity is high.';

  @override
  String get ctrlDryAutoQueue => 'Auto-drying between queued prints.';

  @override
  String get ctrlDryAutoWhilePrinting => 'During prints, too.';

  @override
  String get ctrlDryStartWhen => 'Start time';

  @override
  String get ctrlDryStartNow => 'Now';

  @override
  String get ctrlDryStartAfter => 'Later';

  @override
  String get ctrlDryStartAt => 'At time';

  @override
  String get ctrlDryPickTime => 'Pick a time';

  @override
  String get ctrlDrySchedule => 'Schedule';

  @override
  String get ctrlDryScheduled => 'Drying scheduled';

  @override
  String get ctrlDryScheduleTimePast => 'Pick a time in the future';

  @override
  String ctrlDryScheduledFor(String time) {
    return 'Drying at $time';
  }

  @override
  String get ctrlDryScheduledAsap =>
      'Drying scheduled, waiting for the printer';

  @override
  String get ctrlDryScheduleCancel => 'Cancel scheduled drying';

  @override
  String get ctrlDryScheduleDismiss => 'Dismiss';

  @override
  String ctrlDryScheduleFailed(String reason) {
    return 'Scheduled drying failed: $reason';
  }

  @override
  String get ctrlDryScheduleFailedUnknown => 'unknown error';

  @override
  String get ctrlDryWaitPower => 'Connect the AMS power adapter';

  @override
  String get ctrlDryWaitRetract => 'Retract the filament at the AMS outlet';

  @override
  String get ctrlDryWaitBlocked => 'The AMS cannot start drying right now';

  @override
  String get ctrlDryWaitAmsNotFound => 'Waiting for the AMS to be detected';

  @override
  String get ctrlDryWaitOffline => 'Waiting for the printer to come online';

  @override
  String get ctrlDryWaitBusy => 'Waiting for the printer to be free';

  @override
  String get ctrlDryWaitAlreadyDrying =>
      'Waiting for the current cycle to finish';

  @override
  String get ctrlDryWaitInterrupted =>
      'Interrupted, will restart when the printer is free';

  @override
  String get ctrlMove => 'Move';

  @override
  String get ctrlMoveHome => 'Home all';

  @override
  String get ctrlMoveHomeStarted => 'Homing started';

  @override
  String get ctrlMoveStep => 'Step';

  @override
  String get ctrlMoveZ => 'Z';

  @override
  String get ctrlMoveZUp => 'Up';

  @override
  String get ctrlMoveZDown => 'Down';

  @override
  String get ctrlMoveZUnknownDirection =>
      'This printer\'s Z direction depends on the server version, which could not be confirmed, so Z moves are turned off here. Update the server or reopen this panel once it is reachable.';

  @override
  String get ctrlMoveZNoModel =>
      'This printer has no model set in Bambuddy, so the app cannot tell whether Z moves the plate or the toolhead, and Z moves are turned off here. Set the printer\'s model in Bambuddy to use them.';

  @override
  String get ctrlMoveExtrude => 'Extrude';

  @override
  String get ctrlMoveRetract => 'Retract';

  @override
  String get ctrlMoveLength => 'Length';

  @override
  String ctrlMoveMm(int d) {
    return '$d mm';
  }

  @override
  String ctrlMoveAxisPlus(String axis) {
    return 'Move $axis, positive direction';
  }

  @override
  String ctrlMoveAxisMinus(String axis) {
    return 'Move $axis, negative direction';
  }

  @override
  String get ctrlPause => 'Pause';

  @override
  String get ctrlResume => 'Resume';

  @override
  String get ctrlStop => 'Stop';

  @override
  String get ctrlStopConfirmTitle => 'Stop print?';

  @override
  String get ctrlStopConfirmBody =>
      'This cancels the current print. It cannot be resumed.';

  @override
  String get ctrlForbidden => 'No permission to control this printer';

  @override
  String get ctrlFailed => 'Couldn\'t send the command';

  @override
  String get skipObjectsTitle => 'Skip objects';

  @override
  String get skipObjectsSkip => 'Skip';

  @override
  String get skipObjectsSkippedTag => 'Skipped';

  @override
  String skipObjectsSkippedToast(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Skipped $count objects',
      one: 'Skipped \"$names\"',
    );
    return '$_temp0';
  }

  @override
  String skipObjectsConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Skip $count objects?',
      one: 'Skip this object?',
    );
    return '$_temp0';
  }

  @override
  String skipObjectsConfirmBody(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '\"$names\" will be skipped for the rest of this print. This can\'t be undone.',
      one:
          '\"$names\" will be skipped for the rest of this print. This can\'t be undone.',
    );
    return '$_temp0';
  }

  @override
  String skipObjectsSelectedCount(int count) {
    return '$count selected';
  }

  @override
  String get skipObjectsSelectHint =>
      'Tap an object above or below to select it for skipping';

  @override
  String get skipObjectsMatchInfo => 'Match IDs with your printer display';

  @override
  String get skipObjectsMatchHint =>
      'The printer screen shows object IDs on the build plate';

  @override
  String skipObjectsCounter(int skipped, int total) {
    return '$skipped/$total skipped';
  }

  @override
  String skipObjectsActiveCount(int count) {
    return '$count active';
  }

  @override
  String skipObjectsWaitForLayer(int layer) {
    return 'Skipping is available from layer 2 (currently layer $layer)';
  }

  @override
  String get skipObjectsEmpty => 'No printable objects';

  @override
  String get skipObjectsEmptyHint =>
      'Objects load when a print starts. Reload if a print is running.';

  @override
  String get skipObjectsReload => 'Reload';

  @override
  String get skipObjectsLoadFailed => 'Couldn\'t load printable objects.';

  @override
  String get speedSilent => 'Silent';

  @override
  String get speedStandard => 'Standard';

  @override
  String get speedSport => 'Sport';

  @override
  String get speedLudicrous => 'Ludicrous';

  @override
  String get smartPlugOn => 'On';

  @override
  String get smartPlugOff => 'Off';

  @override
  String get smartPlugUnreachable => 'Unreachable';

  @override
  String get smartPlugMonitorOnly => 'Monitoring only';

  @override
  String get smartPlugCantPowerOff =>
      'Can\'t cut power while the printer is printing';

  @override
  String get smartPlugOffConfirmTitle => 'Cut power?';

  @override
  String get smartPlugOffConfirmBody => 'The printer loses power immediately.';

  @override
  String get smartPlugTurnOff => 'Turn off';

  @override
  String get smartPlugOnConfirmTitle => 'Power on?';

  @override
  String get smartPlugOnConfirmBody => 'The printer will be powered on.';

  @override
  String get smartPlugTurnOn => 'Turn on';

  @override
  String powerWatts(int watts) {
    return '$watts W';
  }

  @override
  String get totalPowerTooltip => 'Total power draw across all plugs';

  @override
  String get powerBreakdownTitle => 'Power draw';

  @override
  String get powerUnassignedPlugs => 'Not assigned to a printer';

  @override
  String get plugStateOn => 'On';

  @override
  String get plugStateOff => 'Off';

  @override
  String get queueEmpty => 'The queue is empty';

  @override
  String get queueAmsFromSlicer => 'AMS from slicer';

  @override
  String queueColorSubstitution(int slot, String got, String wanted) {
    return 'Slot $slot printed in $got, the file asks for $wanted';
  }

  @override
  String queueColorSubstitutionSlots(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count slots',
      one: '$count slot',
    );
    return '$_temp0';
  }

  @override
  String get queueColorSubstitutionTitle => 'Printed in another colour';

  @override
  String get queueColorSubstitutionWhy =>
      'No spool in the file\'s colour was loaded, or the slot was picked by hand.';

  @override
  String queueColorSubstitutionSlot(int slot) {
    return 'Slot $slot';
  }

  @override
  String get queueColorSubstitutionPrinted => 'Printed in';

  @override
  String get queueColorSubstitutionWanted => 'File asks for';

  @override
  String queueAnyOfModels(String models) {
    return 'Any of: $models';
  }

  @override
  String get queueDeleteTitle => 'Remove from queue?';

  @override
  String get queueDeleteBody => 'This removes the item from the print queue.';

  @override
  String get queueDeleteConfirm => 'Remove';

  @override
  String get queueStart => 'Start now';

  @override
  String get queueStartNext => 'Start next';

  @override
  String get queueCancel => 'Cancel';

  @override
  String get queueStop => 'Stop print';

  @override
  String get queueStopTitle => 'Stop this print?';

  @override
  String get queueStopBody =>
      'The printer stops printing and the item leaves the queue. What has been printed so far cannot be resumed.';

  @override
  String get queueStopConfirm => 'Stop print';

  @override
  String get queueRemove => 'Remove from queue';

  @override
  String get queueRemoveStoppedTitle => 'Remove from queue?';

  @override
  String get queueRemoveStoppedBody =>
      'The printer is not showing this print as running. Removing it clears the item from the queue.';

  @override
  String get queueStopped => 'Print stopped';

  @override
  String get queueRemoved => 'Removed from queue';

  @override
  String get queueRemovalStatusChanged =>
      'This item is no longer in the state shown. Refresh the queue and try again.';

  @override
  String queueResumeBanner(String printer, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jobs skipped',
      one: '1 job skipped',
    );
    return '$printer: $_temp0 after a failed print';
  }

  @override
  String queueResumeModelBanner(String model, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jobs wait',
      one: '1 job waits',
    );
    return 'Any $model: $_temp0 after a failed print';
  }

  @override
  String queueResumeModelConfirmBody(String model) {
    return 'The waiting jobs start on the next free $model. Are the printers ready?';
  }

  @override
  String get queueResumeButton => 'Resume';

  @override
  String get queueResumeConfirmTitle => 'Resume the queue after a failure?';

  @override
  String queueResumeConfirmBody(int count, String printer) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count skipped jobs go',
      one: '1 skipped job goes',
    );
    return '$_temp0 back into the queue of $printer. Is the printer ready?';
  }

  @override
  String queueResumed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jobs back in the queue',
      one: '1 job back in the queue',
      zero: 'Queue resumed',
    );
    return '$_temp0';
  }

  @override
  String queueSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selected',
      one: '1 selected',
    );
    return '$_temp0';
  }

  @override
  String get queueSelectAll => 'Select all waiting';

  @override
  String get queueBulkEdit => 'Edit selected';

  @override
  String queueBulkTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Edit $count items',
      one: 'Edit 1 item',
    );
    return '$_temp0';
  }

  @override
  String get queueBulkIntro =>
      'Only what you pick changes. Tap a choice again to undo it.';

  @override
  String get queueBulkNoChange => 'No change';

  @override
  String get queueBulkUnassigned => 'No printer (unassigned)';

  @override
  String get queueBulkQueueOptions => 'Queue options';

  @override
  String get queueBulkApply => 'Apply changes';

  @override
  String get queueOptUseAms => 'Use AMS';

  @override
  String queueBulkUpdated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items updated',
      one: '1 item updated',
    );
    return '$_temp0';
  }

  @override
  String get queueBulkNothingUpdated => 'Nothing changed';

  @override
  String queueBulkSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count skipped',
      one: '1 skipped',
    );
    return '$_temp0';
  }

  @override
  String get queueNoFreePrinters => 'No free printers right now';

  @override
  String get queuePrintStarted => 'Print started';

  @override
  String get queueStatusPending => 'Waiting';

  @override
  String get queueStatusScheduled => 'Scheduled';

  @override
  String get queueStatusPrinting => 'Printing';

  @override
  String get queueStatusPaused => 'Paused';

  @override
  String get archiveSearchHint => 'Search archive';

  @override
  String get archiveEmpty => 'No archived prints';

  @override
  String get archiveNoMatches => 'No prints match your filters';

  @override
  String get archiveFilters => 'Filters';

  @override
  String get archiveFiltersClear => 'Clear filters';

  @override
  String get archiveSortLabel => 'Sort by';

  @override
  String get archiveSortDateDesc => 'Newest first';

  @override
  String get archiveSortDateAsc => 'Oldest first';

  @override
  String get archiveSortNameAsc => 'Name A–Z';

  @override
  String get archiveSortNameDesc => 'Name Z–A';

  @override
  String get archiveSortSizeDesc => 'Largest first';

  @override
  String get archiveSortSizeAsc => 'Smallest first';

  @override
  String get archiveFilterFileType => 'Files';

  @override
  String get archiveFileTypeAll => 'All files';

  @override
  String get archiveFileTypeGcode => 'Sliced';

  @override
  String get archiveFileTypeSource => 'Source';

  @override
  String get archiveFilterFlags => 'Show';

  @override
  String get archiveFilterFavorites => 'Favorites';

  @override
  String get archiveFilterHideFailed => 'Hide failed';

  @override
  String get archiveFilterHideDuplicates => 'Hide duplicates';

  @override
  String get archiveFilterPrinter => 'Printer';

  @override
  String get archiveFilterMaterial => 'Material';

  @override
  String get archiveFilterColors => 'Colors';

  @override
  String get archiveColorModeAny => 'Any';

  @override
  String get archiveColorModeAll => 'All';

  @override
  String get archiveFavorite => 'Add to favorites';

  @override
  String get archiveUnfavorite => 'Remove from favorites';

  @override
  String get archiveFavoriteFailed => 'Couldn\'t update favorite';

  @override
  String get archiveReprint => 'Reprint';

  @override
  String get archiveAddToQueue => 'Add to queue';

  @override
  String get archiveReprintNoQueue =>
      'You don\'t have permission to add to the queue';

  @override
  String get archiveReprintNotAllowed =>
      'You don\'t have permission to reprint this';

  @override
  String get archiveTimelapse => 'Watch timelapse';

  @override
  String archivePhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'View photos ($count)',
      one: 'View photo',
    );
    return '$_temp0';
  }

  @override
  String get archiveMediaAction => 'Recordings & photos';

  @override
  String get archiveMediaOnServer => 'On the server';

  @override
  String archiveMediaOnPrinter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'On the printer ($count)',
      zero: 'On the printer',
    );
    return '$_temp0';
  }

  @override
  String get archiveMediaSearching => 'Looking on the printer…';

  @override
  String get archiveMediaNothingOnPrinter => 'Nothing on the printer';

  @override
  String archiveMediaPhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: 'one photo',
    );
    return '$_temp0';
  }

  @override
  String get archiveMediaKindTimelapse => 'Timelapse';

  @override
  String get archiveMediaKindIpcam => 'Camera';

  @override
  String archiveMediaDownloadSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files',
      one: 'one file',
      zero: 'selected',
    );
    return 'Download $_temp0';
  }

  @override
  String get archiveMediaSaved => 'Video saved';

  @override
  String get archiveMediaNoFilePermission =>
      'No permission for the printer\'s files';

  @override
  String get archiveMediaPrinterMissing => 'The printer is gone';

  @override
  String get archiveMediaTimelapseUnavailable =>
      'Timelapses: no answer from the printer';

  @override
  String get archiveMediaIpcamUnavailable =>
      'Camera: no answer from the printer';

  @override
  String archivePlate(int plate) {
    return 'Plate $plate';
  }

  @override
  String archivePlateDetail(int plate) {
    return 'Plate $plate of a multi-plate file';
  }

  @override
  String get archivePhotosTitle => 'Photos';

  @override
  String get archivePhotosEmpty => 'No photos for this print';

  @override
  String get archivePhotoFailed => 'Couldn\'t load this photo.';

  @override
  String get archiveFilamentUsed => 'Filament used';

  @override
  String archiveFilamentGrams(String grams) {
    return '$grams g';
  }

  @override
  String archiveFilamentActual(String grams, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Used $grams over $count runs',
      one: 'Used $grams',
    );
    return '$_temp0';
  }

  @override
  String get archiveFilamentNoActual => 'No usage recorded';

  @override
  String get archiveFilamentSaving => 'Saving';

  @override
  String get archiveFilamentNone => 'Not recorded';

  @override
  String get archiveFilamentLabel => 'Weight (g)';

  @override
  String get archiveFilamentNotANumber =>
      'Enter a number, or leave it empty to clear the weight.';

  @override
  String archiveFilamentOutOfRange(String max) {
    return 'A weight between 0 and $max g.';
  }

  @override
  String get archiveFilamentSaved => 'Filament weight saved';

  @override
  String get archiveFilamentUnsupported =>
      'This server doesn\'t store a typed-in filament weight yet. Update the server.';

  @override
  String get archiveHasTimelapse => 'Has a timelapse';

  @override
  String archiveHasPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Has $count photos',
      one: 'Has a photo',
    );
    return '$_temp0';
  }

  @override
  String get timelapseTitle => 'Timelapse';

  @override
  String get timelapseError => 'Couldn\'t play this timelapse.';

  @override
  String timelapseHttpError(int status) {
    return 'The server would not hand over this timelapse ($status).';
  }

  @override
  String get timelapseStalled =>
      'The server is serving the video, but the player never started it.';

  @override
  String get timelapsePlay => 'Play';

  @override
  String get timelapsePause => 'Pause';

  @override
  String get timelapseSave => 'Save to gallery';

  @override
  String get timelapseShare => 'Share';

  @override
  String get timelapseSaved => 'Saved to the gallery';

  @override
  String get timelapseSaveFailed => 'Couldn\'t save the video';

  @override
  String get timelapseSaveDenied =>
      'Bambuddy needs permission to write to the gallery on this Android version.';

  @override
  String get timelapseEdit => 'Edit';

  @override
  String get timelapseEditSave => 'Save';

  @override
  String get timelapseEditTitle => 'Edit timelapse';

  @override
  String get timelapseEditTrim => 'Trim';

  @override
  String get timelapseEditSpeed => 'Speed';

  @override
  String timelapseEditOutput(String length) {
    return 'Result: $length';
  }

  @override
  String timelapseEditSource(String length, int width, int height) {
    return 'Original: $length at $width×$height';
  }

  @override
  String get timelapseEditSaveTitle => 'Overwrite the recording?';

  @override
  String get timelapseEditSaveMessage =>
      'The server re-encodes the timelapse and replaces the original. There is no copy to go back to.';

  @override
  String get timelapseEditProcessing =>
      'The server is re-encoding the video. On a small host this takes minutes — leaving this screen does not stop it.';

  @override
  String get timelapseEdited => 'Timelapse updated';

  @override
  String get gcodeViewerTitle => 'G-code preview';

  @override
  String get gcodeViewerOpen => 'Preview G-code';

  @override
  String get gcodeViewerError => 'Couldn\'t load the G-code preview.';

  @override
  String get gcodeViewerLoading => 'Downloading G-code…';

  @override
  String get gcodeViewerParsing => 'Reading the toolpath…';

  @override
  String get gcodeViewerTravels => 'Travel moves';

  @override
  String get gcodeViewerColorByFilament => 'Filament';

  @override
  String get gcodeViewerColorByFeature => 'Feature';

  @override
  String get gcodeViewerColorByHeight => 'Height';

  @override
  String get gcodeViewerColorByWidth => 'Width';

  @override
  String get gcodeSingleLayer => 'single layer';

  @override
  String gcodeViewerFilamentSlot(int n) {
    return 'Filament $n';
  }

  @override
  String get gcodeViewerEmpty =>
      'There is no toolpath in this file — it hasn\'t been sliced yet.';

  @override
  String gcodeViewerHttpError(int status) {
    return 'The server would not hand over the G-code for this file ($status).';
  }

  @override
  String get gcodeFeatureWall => 'Walls';

  @override
  String get gcodeFeatureSparseInfill => 'Sparse infill';

  @override
  String get gcodeFeatureSolidInfill => 'Solid infill';

  @override
  String get gcodeFeatureSkirt => 'Skirt / brim';

  @override
  String get gcodeFeatureSupport => 'Support';

  @override
  String get gcodeFeatureGapFill => 'Gap fill';

  @override
  String get gcodeFeatureBridge => 'Bridge / overhang';

  @override
  String get gcodeFeatureIroning => 'Ironing';

  @override
  String get gcodeFeaturePrimeTower => 'Prime tower';

  @override
  String get archiveNo3mfTitle =>
      'Some recent prints archived without their thumbnails';

  @override
  String get archiveNo3mfBody =>
      'The slicer didn\'t leave the .gcode.3mf on the printer\'s card, so Bambuddy couldn\'t pull the thumbnail or the slicer metadata. Usually \"Store sent files on external storage\" is off in the slicer\'s Device tab.';

  @override
  String get archiveNo3mfTitleInternal =>
      'Some recent prints stayed on the printer\'s internal storage';

  @override
  String get archiveNo3mfBodyInternal =>
      'Bambu Studio put the sliced file on the printer\'s internal storage instead of the card, so there was nothing to read over FTP. On H2-series and P2S the Print button always does that — switching the slicer setting on changes nothing. Those prints are still archived with their name and timing, just without a thumbnail or slicer metadata. For complete archives, start the print from Bambuddy or slice in OrcaSlicer — either way with a card or stick in the printer.';

  @override
  String get archiveNo3mfTitleNoStorage =>
      'Some recent prints couldn\'t be archived — no storage in the printer';

  @override
  String get archiveNo3mfBodyNoStorage =>
      'The printer reports no card or stick in its slot, so the sliced file had nowhere to land and Bambuddy had nothing to read. Insert one and the next print archives in full.';

  @override
  String get archiveNo3mfDocs => 'See install step 4';

  @override
  String get archiveNo3mfDocsWhy => 'Why this happens';

  @override
  String get archiveNo3mfDismiss => 'Dismiss this notice';

  @override
  String get archiveNotSliceable =>
      'This print has no source file or model, so it cannot be re-sliced.';

  @override
  String get archiveDelete => 'Delete';

  @override
  String get archiveDeleteTitle => 'Delete print?';

  @override
  String archiveDeleteBody(String name) {
    return 'Remove \"$name\" from the archive.';
  }

  @override
  String get archiveDeletePurgeStats => 'Also remove from statistics';

  @override
  String get archiveDeletePurgeStatsHint =>
      'Otherwise the print is kept in your statistics totals.';

  @override
  String get archiveDeleted => 'Print deleted';

  @override
  String get archiveDeleteFailed => 'Couldn\'t delete the print';

  @override
  String get archiveSelectAll => 'Select all';

  @override
  String archiveSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selected',
      one: '1 selected',
    );
    return '$_temp0';
  }

  @override
  String archiveDeleteSelectedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count prints?',
      one: 'Delete 1 print?',
    );
    return '$_temp0';
  }

  @override
  String get archiveDeleteSelectedBody =>
      'Remove the selected prints from the archive.';

  @override
  String archiveDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count prints deleted',
      one: '1 print deleted',
    );
    return '$_temp0';
  }

  @override
  String archiveDeleteSomeFailed(int ok, int failed) {
    return '$ok deleted, $failed failed';
  }

  @override
  String get archivePurgeOlder => 'Purge old prints…';

  @override
  String get archivePurgeTitle => 'Purge old prints';

  @override
  String get archivePurgeOlderThan => 'Older than';

  @override
  String archivePurgeDaysOption(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String archivePurgePreview(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count prints · $size',
      one: '1 print · $size',
    );
    return '$_temp0';
  }

  @override
  String get archivePurgeNothing => 'No prints older than this.';

  @override
  String get archivePurgePreviewError => 'Couldn\'t load the preview.';

  @override
  String archivePurgeResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count prints purged',
      one: '1 print purged',
      zero: 'No prints purged',
    );
    return '$_temp0';
  }

  @override
  String get pickPrinterTitle => 'Choose a printer';

  @override
  String get detailsShow => 'Details';

  @override
  String get detailsHide => 'Hide details';

  @override
  String get cameraTooltip => 'Camera';

  @override
  String get cameraConnecting => 'Connecting to camera…';

  @override
  String get cameraError => 'Couldn\'t load the camera stream';

  @override
  String get cameraDemoUnavailable =>
      'This demo printer is offline, so there is no camera picture.';

  @override
  String get nozzleRack => 'Nozzle rack';

  @override
  String get nozzleRackMounted => 'on the toolhead';

  @override
  String nozzleRackPosition(int position, String diameter) {
    return 'Position $position: $diameter mm';
  }

  @override
  String nozzleRackPositionEmpty(int position) {
    return 'Position $position: empty';
  }

  @override
  String get externalInputs => 'External inputs';

  @override
  String externalInputsEmpty(int count) {
    return 'All $count external inputs are empty';
  }

  @override
  String get externalSpool => 'External spool';

  @override
  String get traySlotEmpty => 'Empty';

  @override
  String get traySlotUnconfigured => 'Not set up';

  @override
  String get amsSlotFilament => 'Filament';

  @override
  String get amsLoad => 'Load';

  @override
  String get amsUnload => 'Unload';

  @override
  String get amsRfidReread => 'Re-read tag';

  @override
  String get amsLoadStarted => 'Loading filament…';

  @override
  String get amsUnloadStarted => 'Unloading filament…';

  @override
  String get amsRfidRereadStarted => 'Re-reading the tag…';

  @override
  String amsFeedTitle(String slot) {
    return 'Feed $slot into which nozzle?';
  }

  @override
  String get amsFeedPrompt =>
      'The Filament Track Switch can route this slot to either nozzle, so the printer cannot work out where the filament should go.';

  @override
  String get amsFeedAlreadyLoaded => 'already loaded';

  @override
  String get amsSwitchNotReady =>
      'The Filament Track Switch is not set up yet. Assign every AMS to an inlet on the printer, then try again.';

  @override
  String get amsUnloadSlotNotLoaded => 'No nozzle is fed from this slot';

  @override
  String amsUnloadAms3h(int slot) {
    return 'Unloading slot $slot. When the printer asks, pull the filament back out of the AMS 3H by hand.';
  }

  @override
  String amsLoadAms3hEmpty(int slot) {
    return 'Slot $slot holds no filament. Push it into the inlet until the AMS 3H pulls it in, then load again.';
  }

  @override
  String dryAms3hSlots(int a, int b) {
    return 'The AMS 3H dries slots $a and $b only';
  }

  @override
  String get amsActionsWhilePrinting =>
      'Unavailable while the printer is printing';

  @override
  String get amsSlotConfigure => 'Configure slot';

  @override
  String get amsSlotConfigTitle => 'Slot configuration';

  @override
  String get amsSlotConfigSearch => 'Search presets';

  @override
  String get amsSlotConfigColour => 'Colour';

  @override
  String get amsSlotConfigApply => 'Write to printer';

  @override
  String get amsSlotConfigStarted => 'Configuring the slot…';

  @override
  String get amsSlotConfigNameNotSaved =>
      'Slot configured, but the preset name could not be saved';

  @override
  String get amsSlotConfigEmpty => 'No filament presets available';

  @override
  String get amsSlotConfigNoMatch => 'No preset matches the search';

  @override
  String get amsSlotConfigCloudHint =>
      'Log in to Bambu Cloud to pick from your own presets.';

  @override
  String get amsSlotConfigCloudAction => 'Log in';

  @override
  String get amsSlotConfigTierLocal => 'Imported';

  @override
  String get amsSlotConfigTierCloud => 'Bambu Cloud';

  @override
  String get amsSlotConfigTierBuiltin => 'Built-in';

  @override
  String amsSlotConfigOnlyPrinter(String model) {
    return 'Only for $model';
  }

  @override
  String amsSlotConfigOnlyPrinterHiding(String model, int hidden) {
    return 'Only for $model ($hidden hidden)';
  }

  @override
  String get amsSlotConfigModelUnknown =>
      'Printer model unknown — showing every preset';

  @override
  String get amsSlotConfigCurrent => 'Currently set';

  @override
  String get amsSlotConfigKProfile => 'K profile';

  @override
  String amsSlotConfigKProfileDefault(String value) {
    return 'Default (K $value)';
  }

  @override
  String get amsSlotConfigKProfileOther => 'Other profiles';

  @override
  String get amsSlotConfigKProfileNone =>
      'This printer has no stored K profiles for this nozzle';

  @override
  String get amsSlotConfigKProfileUnavailable =>
      'Could not read the printer\'s K profiles';

  @override
  String amsSlotConfigNozzleGuess(String diameter) {
    return 'The printer did not report its nozzle size — assuming $diameter mm';
  }

  @override
  String amsSlotConfigKProfileValue(String value) {
    return 'K $value';
  }

  @override
  String get amsSlotConfigColourCatalogue => 'Catalogue colours';

  @override
  String get amsSlotReset => 'Clear slot';

  @override
  String get amsSlotResetConfirmTitle => 'Clear this slot?';

  @override
  String get amsSlotResetConfirmMessage =>
      'The printer forgets the filament configured here, and bambuddy forgets which preset it was.';

  @override
  String get amsSlotResetStarted => 'Clearing the slot…';

  @override
  String get extruderLeft => 'Left extruder';

  @override
  String get extruderRight => 'Right extruder';

  @override
  String get extruderLeftShort => 'L';

  @override
  String get extruderRightShort => 'R';

  @override
  String amsHistoryTitle(String ams) {
    return '$ams history';
  }

  @override
  String get amsHistoryHumidity => 'Humidity';

  @override
  String get amsHistoryTemperature => 'Temperature';

  @override
  String get sensorHistoryCurrent => 'Current';

  @override
  String get sensorHistoryAverage => 'Average';

  @override
  String get sensorHistoryMin => 'Min';

  @override
  String get sensorHistoryMax => 'Max';

  @override
  String get sensorHistoryRange6h => '6h';

  @override
  String get sensorHistoryRange24h => '24h';

  @override
  String get sensorHistoryRange48h => '48h';

  @override
  String get sensorHistoryRange7d => '7d';

  @override
  String get amsHistoryGood => 'Good';

  @override
  String get amsHistoryFair => 'Fair';

  @override
  String get sensorHistoryEmpty => 'No data for this range';

  @override
  String get sensorHistoryError => 'Couldn\'t load history';

  @override
  String get amsHistoryRecordingInfo =>
      'Recorded every 5 minutes while the printer is connected';

  @override
  String get heaterHistoryTitle => 'Temperature history';

  @override
  String get heaterHistoryReading => 'Reading';

  @override
  String get heaterHistoryTarget => 'Target';

  @override
  String get heaterHistoryRecordingInfo =>
      'Recorded every minute while the printer is connected';

  @override
  String get doorOpen => 'Door open';

  @override
  String get doorClosed => 'Door closed';

  @override
  String get firmwareUpToDate => 'Firmware up to date';

  @override
  String firmwareUpdateAvailable(String version) {
    return 'Firmware update available: $version';
  }

  @override
  String get statusUnavailable => 'status unavailable';

  @override
  String get statusOffline => 'OFFLINE';

  @override
  String get online => 'online';

  @override
  String get offline => 'offline';

  @override
  String get widgetNoPrinter => 'No printer';

  @override
  String get widgetStatusPrinting => 'Printing';

  @override
  String get widgetStatusPaused => 'Paused';

  @override
  String get widgetStatusFinished => 'Finished';

  @override
  String get widgetStatusIdle => 'Idle';

  @override
  String get widgetStatusOffline => 'Offline';

  @override
  String get widgetStatusError => 'Error';

  @override
  String get widgetMultiTitle => 'Printers';

  @override
  String widgetMultiActive(int active, int total) {
    return '$active/$total active';
  }

  @override
  String widgetMultiIdleCount(int count) {
    return '$count idle';
  }

  @override
  String widgetMultiOfflineCount(int count) {
    return '$count offline';
  }

  @override
  String remaining(String time) {
    return '$time left';
  }

  @override
  String eta(String time) {
    return 'ETA $time';
  }

  @override
  String durationMinutes(int minutes) {
    return '${minutes}min';
  }

  @override
  String durationHoursMinutes(int hours, int minutes) {
    return '${hours}h ${minutes}min';
  }

  @override
  String durationHours(int hours) {
    return '${hours}h';
  }

  @override
  String durationSeconds(int seconds) {
    return '${seconds}s';
  }

  @override
  String get connectToServer => 'Connect to server';

  @override
  String get serverAddressLabel => 'bambuddy server address';

  @override
  String get serverAddressHint => 'e.g. 192.168.1.10:8000';

  @override
  String get serverAddressHelper =>
      'Remote access: use HTTPS via a reverse proxy';

  @override
  String get testConnection => 'Test connection';

  @override
  String get serverRequiresAuth => 'The server requires authentication';

  @override
  String get authModeApiKey => 'API key (recommended)';

  @override
  String get authModeLogin => 'Username & password';

  @override
  String get apiKeyExplain =>
      'An API key does not expire and has limited permissions — create one on the server: Settings → API Keys.';

  @override
  String get apiKeyLabel => 'API key';

  @override
  String get saveAndConnect => 'Save and connect';

  @override
  String get loginExplain =>
      'A login session expires after 24 h. Tick “Remember me” to have the app sign in again automatically.';

  @override
  String get usernameLabel => 'Username or email';

  @override
  String get passwordLabel => 'Password';

  @override
  String get rememberMe => 'Remember me';

  @override
  String get rememberMeSubtitle =>
      'The password is stored in encrypted storage (Android Keystore)';

  @override
  String get signInAndConnect => 'Sign in and connect';

  @override
  String get twoFactorTitle => 'Two-factor authentication';

  @override
  String get twoFactorMethodTotp => 'Authenticator';

  @override
  String get twoFactorMethodEmail => 'E-mail';

  @override
  String get twoFactorMethodBackup => 'Backup code';

  @override
  String get twoFactorExplainTotp =>
      'Enter the 6-digit code from your authenticator app.';

  @override
  String get twoFactorExplainEmail =>
      'Have the server e-mail you a 6-digit code, then enter it here.';

  @override
  String get twoFactorExplainEmailSent =>
      'A 6-digit code has been sent to the address on your account. It expires in 10 minutes.';

  @override
  String get twoFactorExplainBackup =>
      'Enter one of the 8-character backup codes you saved when setting up 2FA. Each one works once.';

  @override
  String get twoFactorCodeLabel => 'Code';

  @override
  String get twoFactorSendEmail => 'E-mail me a code';

  @override
  String get twoFactorResendEmail => 'Send another code';

  @override
  String get twoFactorVerify => 'Confirm and connect';

  @override
  String get twoFactorBack => 'Use a different account';

  @override
  String get twoFactorSessionNote =>
      'The app cannot renew a 2FA session on its own, so it will ask again when this one expires. An API key does not expire and skips this step.';

  @override
  String get tryDemo => 'Try the demo';

  @override
  String customCaTrusted(String name) {
    return 'Trusted CA: $name';
  }

  @override
  String get customCaRemove => 'Remove CA certificate';

  @override
  String get certificateImport => 'Import certificate';

  @override
  String get certificateInvalid => 'This file holds no certificate';

  @override
  String get clientCertInvalid => 'This file holds no certificate with its key';

  @override
  String get customCaPickFailed => 'Could not open the file';

  @override
  String clientCertInUse(String name) {
    return 'Client certificate: $name';
  }

  @override
  String get clientCertRemove => 'Remove client certificate';

  @override
  String get clientCertWrongPassword => 'Wrong certificate password';

  @override
  String get clientCertPasswordTitle => 'Certificate password';

  @override
  String get certificatesTitle => 'Certificates';

  @override
  String get customCaRemoveTitle => 'Remove the CA certificate?';

  @override
  String get customCaRemoveMessage =>
      'The app will stop trusting servers it signed.';

  @override
  String get clientCertRemoveTitle => 'Remove the client certificate?';

  @override
  String get clientCertRemoveMessage =>
      'A server that asks for it will refuse the app.';

  @override
  String get certificatesRemoveAll => 'Remove all certificates';

  @override
  String get certificatesRemoveAllTitle => 'Remove all certificates?';

  @override
  String get certificatesRemoveAllMessage =>
      'The app will stop reaching servers that need them.';

  @override
  String get certificateRemoveConfirm => 'Remove';

  @override
  String get scanApiKeyTitle => 'Scan API key';

  @override
  String get scanApiKeyHint => 'Point the camera at the API key QR code';

  @override
  String get cameraPermissionTitle => 'Camera access needed';

  @override
  String get cameraPermissionBody => 'Allow camera access to scan QR codes.';

  @override
  String get scannerTorch => 'Flashlight';

  @override
  String get errMissingUrl => 'Enter the server address';

  @override
  String get errMissingApiKey => 'Enter the API key';

  @override
  String get errMissingCredentials => 'Enter username and password';

  @override
  String get errRequiresServerSetup =>
      'The server needs initial setup — finish it in a browser and come back here.';

  @override
  String get errServerUnreachable => 'Server unreachable';

  @override
  String get errUnauthorized => 'Not authorized';

  @override
  String get errForbidden => 'Not allowed — the server refused this action';

  @override
  String errForbiddenDetail(String reason) {
    return 'Not allowed: $reason';
  }

  @override
  String get errApiKeyOwnerDisabled =>
      'The account that owns this API key has been deactivated or deleted — the key stays refused until that account is restored.';

  @override
  String errBadResponse(int code) {
    return 'Server returned error $code';
  }

  @override
  String get errBadCertificate => 'The server\'s certificate is not trusted';

  @override
  String get errClientCertRefused =>
      'The server needs a valid client certificate';

  @override
  String get errConnection => 'Connection error';

  @override
  String get errMalformedResponse => 'Malformed server response';

  @override
  String get errNotBambuddy =>
      'This address is not a Bambuddy-compatible server — check the port and remove any path after it.';

  @override
  String get errInvalidCredentials => 'Invalid username or password';

  @override
  String get errTwoFactorUnsupported =>
      'Account requires 2FA — not supported in this version. Use an API key (Settings → API Keys on the server).';

  @override
  String get errTwoFactorCodeRejected => 'Wrong code — check it and try again.';

  @override
  String get errTwoFactorChallengeExpired =>
      'The sign-in attempt expired — enter your password again to get a new code.';

  @override
  String get errTwoFactorMethodUnavailable =>
      'That method is not available on this account — pick another one.';

  @override
  String get errTwoFactorEmailUnavailable =>
      'The server could not send the code — it has no e-mail set up, or your account has no address. Use another method.';

  @override
  String get errMissingTwoFactorCode => 'Enter the code';

  @override
  String get errApiKeyRejected =>
      'API key rejected — check the key and its scope (can_read_status required)';

  @override
  String get errTooManyAttempts =>
      'Too many attempts — the server is blocking sign-in for a few minutes. Wait and try again, or use an API key.';

  @override
  String notifOngoingBody(int percent, String eta) {
    return '$percent% · ETA $eta';
  }

  @override
  String get demoSettingsSection => 'Demo';

  @override
  String get demoPrintingCountTitle => 'Printers printing';

  @override
  String get demoPrintingCountDesc =>
      'How many of the demo\'s printers run a print at the same time — for seeing what several do to the dashboard and to the ongoing notification.';

  @override
  String notifOngoingMultiBody(String printer, int percent, String eta) {
    return '$printer ($percent% · ETA $eta)';
  }

  @override
  String notifOngoingMultiBodyNoEta(String printer, int percent) {
    return '$printer ($percent%)';
  }

  @override
  String get printFinishedTitle => 'Print finished';

  @override
  String printFinishedBody(String name) {
    return '$name is done';
  }

  @override
  String get printFailedTitle => 'Print failed';

  @override
  String printFailedBody(String name) {
    return '$name failed';
  }

  @override
  String get notifStartedTitle => 'Print started';

  @override
  String notifStartedBody(String name) {
    return '$name started printing';
  }

  @override
  String get notifFirstLayerTitle => 'First layer done';

  @override
  String notifFirstLayerBody(String name) {
    return '$name finished its first layer';
  }

  @override
  String notifMilestoneTitle(int percent) {
    return '$percent% printed';
  }

  @override
  String notifMilestoneBody(String name, int percent) {
    return '$name is $percent% done';
  }

  @override
  String get notifPlateTitle => 'Plate not empty';

  @override
  String notifPlateBody(String printer) {
    return '$printer needs the plate cleared before the next job';
  }

  @override
  String get notifOfflineTitle => 'Printer offline';

  @override
  String notifOfflineBody(String printer) {
    return '$printer lost connection';
  }

  @override
  String get notifErrorTitle => 'Printer error';

  @override
  String notifErrorBody(String printer, String detail) {
    return '$printer: $detail';
  }

  @override
  String get notifLowFilamentTitle => 'Low filament';

  @override
  String notifLowFilamentBody(String printer, int percent) {
    return '$printer has $percent% filament left';
  }

  @override
  String get notifHumidityTitle => 'AMS humidity high';

  @override
  String get notifHumidityHtTitle => 'AMS-HT humidity high';

  @override
  String notifHumidityBody(String printer, int value) {
    return '$printer AMS humidity is $value%';
  }

  @override
  String get notifBedCooledTitle => 'Bed cooled';

  @override
  String notifBedCooledBody(String printer, int temp) {
    return '$printer bed cooled to $temp°C';
  }

  @override
  String get notifSettingsTitle => 'Notifications';

  @override
  String get notifSettingsHint =>
      'Choose which events trigger a notification. Changes apply the next time background monitoring starts.';

  @override
  String get notifMasterTitle => 'Event notifications';

  @override
  String get notifMasterDesc =>
      'Turn off to silence all alerts. The ongoing print-progress notification stays.';

  @override
  String get notifEventsHeader => 'Events';

  @override
  String get notifExtrasHeader => 'Details';

  @override
  String get notifFinishPhotoTitle => 'Photo of the finished print';

  @override
  String get notifFinishPhotoDesc =>
      'Adds the shot the server takes when a print ends to the finished/failed notification, once it arrives';

  @override
  String get alarmHeader => 'Alarm';

  @override
  String get alarmTitle => 'Wake me with an alarm';

  @override
  String get alarmDesc => 'Rings over the lock screen until you stop it';

  @override
  String get alarmEvtFinished => 'Print finished';

  @override
  String get alarmEvtFinishedDesc => 'A print ended successfully';

  @override
  String get alarmEvtBlocked => 'Print stopped by a fault';

  @override
  String get alarmEvtBlockedDesc =>
      'A fault paused or stopped the print, or the print failed';

  @override
  String get alarmEvtDrying => 'Drying finished';

  @override
  String get alarmEvtDryingDesc => 'An AMS drying cycle ran to its end';

  @override
  String get alarmWindowTitle => 'Only between set hours';

  @override
  String get alarmWindowDesc => 'Outside these hours the alarm stays silent';

  @override
  String get alarmWindowFrom => 'From';

  @override
  String get alarmWindowTo => 'To';

  @override
  String alarmRingFor(int minutes) {
    return 'Rings for $minutes min';
  }

  @override
  String get alarmRingForDesc => 'Then it stops on its own';

  @override
  String alarmMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get alarmStop => 'Stop';

  @override
  String get alarmTest => 'Test alarm';

  @override
  String get alarmTestBody => 'This is how the alarm sounds';

  @override
  String get alarmTestFailed =>
      'The alarm could not ring. Check that notifications are on.';

  @override
  String get alarmFullScreenNeeded =>
      'Without permission the alarm will not cover the lock screen';

  @override
  String get alarmFullScreenAllow => 'Allow';

  @override
  String get alarmHoursHeader => 'Hours';

  @override
  String get alarmLengthHeader => 'How long';

  @override
  String get alarmSettingsSubtitle =>
      'What rings it, at which hours and for how long';

  @override
  String get alarmExcludedLocationsHeader => 'Excluded locations';

  @override
  String get alarmExcludedPrintersHeader => 'Excluded printers';

  @override
  String get alarmExcludeLocationDesc => 'No printer here rings the alarm';

  @override
  String get alarmExcludePrinterDesc => 'This printer never rings the alarm';

  @override
  String alarmExcludedWithLocation(String location) {
    return 'Excluded with $location';
  }

  @override
  String get notifThresholdsHeader => 'Thresholds';

  @override
  String get notifEvtStarted => 'Print started';

  @override
  String get notifEvtStartedDesc => 'When a print begins';

  @override
  String get notifEvtFinished => 'Print finished';

  @override
  String get notifEvtFinishedDesc => 'When a print completes successfully';

  @override
  String get notifEvtFailed => 'Print failed';

  @override
  String get notifEvtFailedDesc => 'When a print fails';

  @override
  String get notifEvtFirstLayer => 'First layer done';

  @override
  String get notifEvtFirstLayerDesc => 'When the first layer finishes';

  @override
  String get notifEvtMilestones => 'Progress milestones';

  @override
  String get notifEvtMilestonesDesc => 'At 25%, 50% and 75%';

  @override
  String get notifEvtPlate => 'Plate not empty';

  @override
  String get notifEvtPlateDesc =>
      'When the plate must be cleared before the next job';

  @override
  String get notifEvtOffline => 'Printer offline';

  @override
  String get notifEvtOfflineDesc => 'When a printer loses connection';

  @override
  String get notifEvtError => 'Printer error (HMS)';

  @override
  String get notifEvtErrorDesc => 'When the printer reports an HMS error';

  @override
  String get notifEvtLowFilament => 'Low filament';

  @override
  String get notifEvtLowFilamentDesc =>
      'When remaining filament drops below the threshold';

  @override
  String get notifEvtHumidity => 'AMS humidity high';

  @override
  String get notifEvtHumidityDesc =>
      'When AMS humidity rises above the threshold';

  @override
  String get notifEvtBedCooled => 'Bed cooled';

  @override
  String get notifEvtBedCooledDesc => 'When the bed cools down after a print';

  @override
  String notifBedCooledThreshold(int temp) {
    return 'Bed cooled below $temp°C';
  }

  @override
  String printPauseAtLayer(int layer) {
    return 'layer $layer';
  }

  @override
  String printPauseA11yIn(String duration, int layer) {
    return 'Next pause in $duration, at layer $layer';
  }

  @override
  String printPauseA11yLayer(int layer) {
    return 'Next pause at layer $layer';
  }

  @override
  String get serverSettingsPauseWarningSubtitle =>
      'How long before a pause to warn';

  @override
  String get pauseWarningTitle => 'Pause warning';

  @override
  String pauseWarningLabel(String duration) {
    return 'Warn $duration before a pause';
  }

  @override
  String get pauseWarningDesc =>
      'A server setting: it also sets when the server itself warns, and applies to every device.';

  @override
  String get notifEvtPauseUpcoming => 'Pause coming up';

  @override
  String get notifEvtPauseUpcomingDesc =>
      'Warns before a pause the slicer put into the print';

  @override
  String get notifPauseUpcomingTitle => 'Pause coming up';

  @override
  String notifPauseUpcomingBody(String name, int minutes, int layer) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '$minutes minute',
      zero: 'under a minute',
    );
    return '$name: pause in $_temp0, at layer $layer';
  }

  @override
  String notifHumidityThreshold(int value) {
    return 'AMS humidity above $value%';
  }

  @override
  String notifLowFilamentThreshold(int percent) {
    return 'Low filament below $percent%';
  }

  @override
  String get notifEventsMenu => 'Notification events';

  @override
  String get hmsViewInWiki => 'Open in Bambu wiki';

  @override
  String hmsErrorsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count errors',
      one: '1 error',
    );
    return '$_temp0';
  }

  @override
  String get hmsDismissAll => 'Dismiss all';

  @override
  String get hmsDismissed => 'Errors cleared on the printer';

  @override
  String hmsStillReported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The printer still reports $count errors',
      one: 'The printer still reports 1 error',
    );
    return '$_temp0';
  }

  @override
  String get hmsActionSent => 'Sent to the printer';

  @override
  String get hmsActionNotAcknowledged =>
      'The printer did not confirm the action — check its screen';

  @override
  String get hmsStopConfirmTitle => 'Stop the print?';

  @override
  String hmsStopConfirmBody(String printer) {
    return '$printer will abandon the print job. This cannot be undone.';
  }

  @override
  String get hmsStopConfirmAction => 'Stop printing';

  @override
  String get hmsActionResume => 'Resume';

  @override
  String get hmsActionResumeDefects => 'Resume anyway';

  @override
  String get hmsActionResumeSolved => 'Fixed, resume';

  @override
  String get hmsActionProblemSolvedResume => 'Fixed, resume';

  @override
  String get hmsActionFilamentLoadedResume => 'Loaded, resume';

  @override
  String get hmsActionProceed => 'Proceed';

  @override
  String get hmsActionStopPrinting => 'Stop';

  @override
  String get hmsActionIgnoreResume => 'Ignore, resume';

  @override
  String get hmsActionIgnoreNoReminder => 'Ignore always';

  @override
  String get hmsActionDontRemind => 'Don\'t remind';

  @override
  String get hmsActionNoReminder => 'Dismiss';

  @override
  String get hmsActionFilamentExtruded => 'Extruded';

  @override
  String get hmsActionRetryFilamentExtruded => 'Not yet, retry';

  @override
  String get hmsActionContinue => 'Done, continue';

  @override
  String get hmsActionRetrySolved => 'Fixed, retry';

  @override
  String get hmsActionDone => 'Done';

  @override
  String get hmsActionRetry => 'Retry';

  @override
  String get hmsActionResumePlain => 'Resume';

  @override
  String get hmsActionConfirm => 'Confirm';

  @override
  String get hmsActionAbort => 'Abort';

  @override
  String get hmsActionOk => 'OK';

  @override
  String get hmsActionRecheck => 'Recheck';

  @override
  String get hmsActionTurnOffFireAlarm => 'Turn off alarm';

  @override
  String get hmsActionStopDrying => 'Stop drying';

  @override
  String get hmsActionDisablePurification => 'Disable purification';

  @override
  String get batteryOptTitle => 'Reliable background notifications';

  @override
  String get batteryOptBody =>
      'To keep print notifications working when the app is in the background, allow Bambuddy to run without battery restrictions. On Samsung phones this is essential.';

  @override
  String get batteryOptAllow => 'Open settings';

  @override
  String get batteryOptLater => 'Later';

  @override
  String get batteryOptMenu => 'Background notifications';

  @override
  String get notificationsReady => 'Notifications are all set';

  @override
  String get notificationsBlocked =>
      'Notifications are off — enable them in system settings';

  @override
  String get bgServiceTitle => 'Bambuddy';

  @override
  String get bgServiceText => 'Monitoring printers';

  @override
  String get wearOngoingChannel => 'Print progress';

  @override
  String get bgMonitoringToggle => 'Background monitoring';

  @override
  String get bgMonitoringSubtitle =>
      'Keep watching prints while the app is closed. Shows a persistent notification.';

  @override
  String get bgMonitoringOn => 'Background monitoring on';

  @override
  String get bgMonitoringOff => 'Background monitoring off';

  @override
  String get navDashboard => 'Printers';

  @override
  String get navQueue => 'Queue';

  @override
  String get navArchive => 'Archive';

  @override
  String get navMaintenance => 'Maintenance';

  @override
  String get navFilaments => 'Filaments';

  @override
  String get inventoryEmpty => 'No spools in inventory';

  @override
  String get inventoryNoMatches => 'No filaments match your search';

  @override
  String get inventorySearchHint => 'Search ID, material, brand, color…';

  @override
  String get inventoryLowStock => 'Low';

  @override
  String get inventoryFilters => 'Filters';

  @override
  String get inventoryFilterStatus => 'Status';

  @override
  String get inventoryStatusActive => 'Active';

  @override
  String get inventoryStatusArchived => 'Archived';

  @override
  String get inventoryFilterStock => 'Stock';

  @override
  String get inventoryStockAll => 'All';

  @override
  String get inventoryStockLow => 'Low stock';

  @override
  String get inventoryFilterMaterial => 'Material';

  @override
  String get inventoryFilterBrand => 'Brand';

  @override
  String get inventoryFiltersClear => 'Clear all';

  @override
  String get inventorySortLabel => 'Sort by';

  @override
  String get inventorySortStandard => 'Default';

  @override
  String get inventorySortUsage => 'Usage';

  @override
  String get inventorySortAdded => 'Date added';

  @override
  String get inventorySortPrice => 'Price/kg';

  @override
  String get inventorySortId => 'ID';

  @override
  String inventorySpoolCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'spools',
      one: 'spool',
    );
    return '$count $_temp0';
  }

  @override
  String inventoryRemaining(String grams) {
    return '$grams g left';
  }

  @override
  String inventoryTotalConsumed(String weight) {
    return '$weight consumed';
  }

  @override
  String inventoryOfTotal(int total) {
    return 'of $total g';
  }

  @override
  String get inventoryLocation => 'Location';

  @override
  String get inventoryNozzleTemp => 'Nozzle temp';

  @override
  String get inventoryNote => 'Note';

  @override
  String get inventoryTag => 'Tag';

  @override
  String get inventoryUsageHistory => 'Usage history';

  @override
  String get inventoryUsageEmpty => 'No usage recorded yet';

  @override
  String inventoryUsageWeight(String grams) {
    return '$grams g';
  }

  @override
  String get inventoryKProfiles => 'Calibration (K)';

  @override
  String inventoryKProfileLine(String nozzle, String k) {
    return '$nozzle mm · K $k';
  }

  @override
  String get inventoryAddSpool => 'Add spool';

  @override
  String inventoryAddSpools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'spools',
      one: 'spool',
    );
    return 'Add $count $_temp0';
  }

  @override
  String get inventoryNewSpool => 'New spool';

  @override
  String get inventoryEditSpool => 'Edit spool';

  @override
  String get inventorySave => 'Save';

  @override
  String get inventoryQuantityHint => 'Create several identical spools at once';

  @override
  String get inventoryEdit => 'Edit';

  @override
  String get inventoryDuplicate => 'Duplicate';

  @override
  String get inventoryDelete => 'Delete';

  @override
  String get inventoryArchive => 'Archive';

  @override
  String get inventoryRestore => 'Restore';

  @override
  String get inventoryResetUsage => 'Reset usage';

  @override
  String get inventoryFieldSlicerPreset => 'Slicer preset';

  @override
  String get inventorySlicerPresetHint =>
      'Print profile this spool is added with';

  @override
  String get inventorySlicerPresetNone => 'No preset';

  @override
  String get inventorySlicerPresetSearch => 'Search presets…';

  @override
  String get inventorySlicerPresetUnavailable =>
      'No slicer presets available. Enable slicing on the server (and connect Bambu Cloud for cloud presets).';

  @override
  String get inventorySectionPrinterPresets => 'Presets per printer model';

  @override
  String get inventoryPrinterPresetsHint =>
      'A pick here wins over the spool\'s own preset.';

  @override
  String get inventoryPrinterPresetDefault => 'As on the spool';

  @override
  String inventoryPrinterPresetNozzle(String model, String diameter) {
    return '$model · $diameter nozzle';
  }

  @override
  String get inventoryPrinterPresetsLoadFailed =>
      'Not read — saving leaves them alone.';

  @override
  String inventoryProfileDefaultPrefilled(String product) {
    return 'Filled from the default for $product';
  }

  @override
  String get inventoryProfileDefaultUse => 'Use as default';

  @override
  String inventoryProfileDefaultFor(String product) {
    return 'for $product';
  }

  @override
  String get inventoryProfileDefaultNeedsMaterial => 'Enter the material first';

  @override
  String get inventoryProfileDefaultScope => 'Applies to';

  @override
  String get inventoryProfileDefaultAllColors => 'All colors';

  @override
  String inventoryProfileDefaultColorOnly(String color) {
    return 'Only $color';
  }

  @override
  String get inventoryProfileDefaultSaveFailed =>
      'Spool saved, its default was not.';

  @override
  String get serverSettingsProfileDefaultsSubtitle =>
      'What new spools start with';

  @override
  String get profileDefaultsTitle => 'Profile defaults';

  @override
  String get profileDefaultsDescription =>
      'Save one with “Use as default” in a spool\'s form. Applying fills in only what spools lack.';

  @override
  String get profileDefaultsEmpty => 'No defaults saved yet';

  @override
  String get profileDefaultsApply => 'Apply to spools';

  @override
  String profileDefaultsApplied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count spools filled in',
      one: '$count spool filled in',
      zero: 'No spool needed it',
    );
    return '$_temp0';
  }

  @override
  String get profileDefaultsDeleteTitle => 'Delete this default?';

  @override
  String profileDefaultsDeleteBody(String product) {
    return '$product: new spools stop starting with it. Spools that already got it keep it.';
  }

  @override
  String profileDefaultsModelPresets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count model presets',
      one: '$count model preset',
    );
    return '$_temp0';
  }

  @override
  String profileDefaultsKProfiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count K profiles',
      one: '$count K profile',
    );
    return '$_temp0';
  }

  @override
  String get inventoryFieldMaterial => 'Material';

  @override
  String get inventoryFieldBrand => 'Brand';

  @override
  String get inventoryFieldSubtype => 'Variant';

  @override
  String get inventoryFieldColorName => 'Color name';

  @override
  String get inventoryFieldColorHex => 'Color (hex)';

  @override
  String get inventoryFieldLabelWeight => 'Spool weight (g)';

  @override
  String get inventoryFieldCostPerKg => 'Cost per kg';

  @override
  String get inventoryFieldLowStock => 'Low-stock threshold (%)';

  @override
  String get inventoryFieldLocation => 'Storage location';

  @override
  String get inventoryFieldNote => 'Note';

  @override
  String get inventoryFieldRequired => 'Required';

  @override
  String get inventoryFieldInvalidNumber => 'Enter a number';

  @override
  String inventoryFieldRange(int min, int max) {
    return 'Enter a value from $min to $max';
  }

  @override
  String get inventoryFieldNegative => 'Enter a value of 0 or more';

  @override
  String get inventorySectionFilament => 'Filament';

  @override
  String get inventorySectionColor => 'Color';

  @override
  String get inventorySectionAdditional => 'Additional';

  @override
  String get inventoryFieldEmptySpoolWeight => 'Empty spool weight (g)';

  @override
  String get inventoryCoreWeightSelect => 'Select…';

  @override
  String get inventoryCoreWeightSearch => 'Search spools…';

  @override
  String get inventoryFieldRemainingWeight => 'Remaining weight (g)';

  @override
  String get inventoryFieldMeasuredWeight => 'Measured weight (g)';

  @override
  String get inventoryFieldCategory => 'Category';

  @override
  String get inventoryFieldMaterialNumber => 'Material number';

  @override
  String get inventoryMaterialNumberHint =>
      'Shared by every spool of a product.';

  @override
  String get inventorySpoolmanCannotClear =>
      'Spoolman can\'t remove this value. Change it to something else instead.';

  @override
  String get inventoryFieldExtraColors => 'Extra colors';

  @override
  String get inventoryExtraColorsHint => '2–8 hex stops, comma-separated';

  @override
  String get inventoryFieldEffect => 'Effect';

  @override
  String get inventoryEffectNone => 'None';

  @override
  String get inventoryColorCatalog => 'Color catalog';

  @override
  String get inventoryColorSearchHint => 'Search colors…';

  @override
  String get inventoryColorPickTitle => 'Pick a color';

  @override
  String get inventoryColorSelect => 'Select';

  @override
  String get inventoryColorNone => 'No color';

  @override
  String get inventoryLowStockHint => 'Leave blank to use the global threshold';

  @override
  String inventoryRemainingOfLabel(int total) {
    return 'of $total g';
  }

  @override
  String get inventoryDeleteTitle => 'Delete spool?';

  @override
  String inventoryDeleteConfirm(String name) {
    return 'Permanently delete $name? This cannot be undone.';
  }

  @override
  String get inventoryResetUsageConfirm =>
      'Reset the consumed-filament counter to zero? Future prints count from zero again — the remaining weight is not changed.';

  @override
  String get inventorySpoolCreated => 'Spool added';

  @override
  String inventorySpoolsCreated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'spools',
      one: 'spool',
    );
    return '$count $_temp0 added';
  }

  @override
  String get inventorySpoolUpdated => 'Spool updated';

  @override
  String get inventorySpoolDeleted => 'Spool deleted';

  @override
  String get inventorySpoolArchived => 'Spool archived';

  @override
  String get inventorySpoolRestored => 'Spool restored';

  @override
  String get inventoryUsageReset => 'Counter reset';

  @override
  String get inventoryUnassign => 'Unassign';

  @override
  String get inventoryAssign => 'Assign to slot';

  @override
  String get inventoryAssignPrinter => 'Printer';

  @override
  String get inventoryAssignNoPrinters => 'No printers available';

  @override
  String get inventorySlotAms => 'AMS slot';

  @override
  String get inventoryAssignUnit => 'AMS unit';

  @override
  String get inventoryAssignSlot => 'Slot';

  @override
  String get inventoryAssignInput => 'Input';

  @override
  String get inventoryAssignExtruder => 'Extruder';

  @override
  String get inventoryAssignExternalHint =>
      'Assigns to the external spool holder';

  @override
  String get inventoryAssignConfirm => 'Assign';

  @override
  String get inventoryAssignTitle => 'Assign spool';

  @override
  String get inventoryAssignCurrent => 'Currently in this slot';

  @override
  String get inventoryAssignPick => 'Pick a spool';

  @override
  String get inventoryTagBound =>
      'The spool in this slot has a tag, so it is linked by the tag rather than assigned here.';

  @override
  String get inventoryReassignTitle => 'Move spool?';

  @override
  String inventoryReassignMessage(String slot) {
    return 'This spool is currently in $slot. It will be removed from there and assigned to this slot.';
  }

  @override
  String get inventoryReassignAction => 'Move';

  @override
  String get inventorySpoolAssigned => 'Spool assigned';

  @override
  String get inventorySpoolUnassigned => 'Spool unassigned';

  @override
  String get inventoryFromSlot => 'Add to inventory';

  @override
  String get inventoryFromSlotHint =>
      'Register the tagged spool the printer reports in this slot';

  @override
  String get inventoryFromSlotDone => 'Spool added and assigned to the slot';

  @override
  String get inventoryFromSlotNoTag =>
      'The printer no longer reports a tagged spool in this slot';

  @override
  String get inventoryFromSlotOffline =>
      'The printer is not connected, so it cannot say what is in the slot';

  @override
  String get inventoryFromSlotUnsupported =>
      'This server version cannot add a spool straight from a slot';

  @override
  String get inventoryScanSpool => 'Scan QR';

  @override
  String get inventoryScanTitle => 'Scan spool QR';

  @override
  String get inventoryScanHint => 'Point the camera at the spool\'s QR code';

  @override
  String inventoryScanNotFound(int id) {
    return 'Spool #$id not found';
  }

  @override
  String inventorySelectedCount(int count) {
    return '$count selected';
  }

  @override
  String get inventorySelectAll => 'Select all';

  @override
  String inventoryBulkArchiveTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'spools',
      one: 'spool',
    );
    return 'Archive $count $_temp0?';
  }

  @override
  String get inventoryBulkArchiveBody =>
      'They will be hidden from the active list. You can restore them later.';

  @override
  String inventoryBulkRestoreTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'spools',
      one: 'spool',
    );
    return 'Restore $count $_temp0?';
  }

  @override
  String get inventoryBulkRestoreBody => 'They will return to the active list.';

  @override
  String inventoryBulkDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'spools',
      one: 'spool',
    );
    return 'Delete $count $_temp0?';
  }

  @override
  String get inventoryBulkDeleteBody =>
      'This permanently removes them and cannot be undone.';

  @override
  String inventoryBulkResetTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'spools',
      one: 'spool',
    );
    return 'Reset usage on $count $_temp0?';
  }

  @override
  String get inventoryBulkResetBody =>
      'Their consumed-filament counters go back to zero. Remaining weights are not changed.';

  @override
  String inventoryBulkDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'spools',
      one: 'spool',
    );
    return '$count $_temp0 updated';
  }

  @override
  String inventoryBulkPartial(int ok, int failed) {
    return '$ok done, $failed failed';
  }

  @override
  String inventoryBulkSkipped(int ok, int skipped) {
    return '$ok done, $skipped already there';
  }

  @override
  String inventoryBulkPartialSkipped(int ok, int skipped, int failed) {
    return '$ok done, $skipped already there, $failed failed';
  }

  @override
  String get inventoryBulkEdit => 'Edit fields';

  @override
  String inventoryBulkEditTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'spools',
      one: 'spool',
    );
    return 'Edit $count $_temp0';
  }

  @override
  String get inventoryBulkEditHint =>
      'Only the fields you fill in change. Leave the rest blank.';

  @override
  String get inventoryBulkEditUnchanged => 'Unchanged';

  @override
  String inventoryBulkEditApply(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'spools',
      one: 'spool',
    );
    return 'Apply to $count $_temp0';
  }

  @override
  String inventoryBulkEditConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'spools',
      one: 'spool',
    );
    return 'Change $count $_temp0?';
  }

  @override
  String inventoryBulkEditConfirmBody(int fields) {
    String _temp0 = intl.Intl.pluralLogic(
      fields,
      locale: localeName,
      other: 'fields',
      one: 'field',
    );
    return '$fields $_temp0 will be overwritten on every selected spool.';
  }

  @override
  String get inventoryBulkEditUnsupported =>
      'This server is too old for mass edit. Update the server, or edit the spools one at a time.';

  @override
  String get inventoryBulkEditConfirmSuppliers =>
      'The suppliers are added to every selected spool.';

  @override
  String get inventoryApply => 'Apply';

  @override
  String get inventoryLabelsTitle => 'Print spool labels';

  @override
  String get inventoryLabelsPrint => 'Print labels';

  @override
  String get inventoryLabelsPrintAll => 'Print labels for all';

  @override
  String get inventoryClimateTitle => 'Storage conditions';

  @override
  String get inventoryClimateTitleAlerting =>
      'Storage conditions: outside the alert range';

  @override
  String get inventoryClimateSource =>
      'The server reads these from Home Assistant. Sensors are bound to a location in Bambuddy\'s web interface.';

  @override
  String get inventoryClimateNoReading => 'no reading';

  @override
  String inventoryClimateReading(String name, String value) {
    return '$name: $value';
  }

  @override
  String inventoryClimateReadingAlerting(String name, String value) {
    return '$name: $value, outside the alert range';
  }

  @override
  String inventoryClimateReadingStale(String name, String value) {
    return '$name: $value, sensor unreachable';
  }

  @override
  String get inventoryLabelsSearchHint => 'Search name, brand, or #ID';

  @override
  String get inventoryLabelsPickSpools =>
      'Pick which spools to print labels for:';

  @override
  String get inventoryLabelsMaterial => 'Material:';

  @override
  String get inventoryLabelsAllMaterials => 'All';

  @override
  String get inventoryLabelsSort => 'Sort:';

  @override
  String get inventoryLabelsSortById => 'By ID';

  @override
  String get inventoryLabelsSortByColor => 'By colour';

  @override
  String get inventoryLabelsSelectVisible => 'Select visible';

  @override
  String get inventoryLabelsDeselectVisible => 'Deselect visible';

  @override
  String get inventoryLabelsClearAll => 'Clear all';

  @override
  String get inventoryLabelsNoMatches =>
      'No spools match the current search or filter.';

  @override
  String get inventoryLabelsMonochrome => 'Monochrome (black & white printer)';

  @override
  String get inventoryLabelsMonochromeHint =>
      'Drops the colour swatch and widens the text';

  @override
  String get inventoryLabelsShare => 'Share PDF instead of printing';

  @override
  String get inventoryLabelsPickTemplate => 'What will you print on?';

  @override
  String inventoryLabelsTooMany(int max) {
    return 'Pick at most $max spools per print';
  }

  @override
  String get inventoryLabelsFailed => 'Could not generate labels';

  @override
  String get inventoryLabelsAmsSmall => 'AMS holder — small (74 × 33 mm)';

  @override
  String get inventoryLabelsAmsSmallHint =>
      'One per page; matches the printable label from MakerWorld model 752566.';

  @override
  String get inventoryLabelsAmsLarge => 'AMS holder — large (75 × 55 mm)';

  @override
  String get inventoryLabelsAmsLargeHint =>
      'One per page; fits the cardstock-insert variant of the same holder.';

  @override
  String get inventoryLabelsBox40 => 'Box label (40 × 30 mm)';

  @override
  String get inventoryLabelsBox40Hint =>
      'One per page; common DK/Brother roll size, good for bags and bins.';

  @override
  String get inventoryLabelsBox62 => 'Box label (62 × 29 mm)';

  @override
  String get inventoryLabelsBox62Hint =>
      'One per page; sized for Brother PT/QL and Dymo small labels.';

  @override
  String get inventoryLabelsAveryL7160 =>
      'Avery L7160 — A4 sheet (38.1 × 63.5 mm × 21)';

  @override
  String get inventoryLabelsAveryL7160Hint =>
      'EU sheet stock; 21 labels per A4 page.';

  @override
  String get inventoryLabelsAvery5160 =>
      'Avery 5160 — US Letter sheet (25.4 × 66.7 mm × 30)';

  @override
  String get inventoryLabelsAvery5160Hint =>
      'US sheet stock; 30 labels per Letter page.';

  @override
  String get inventoryLabelsStartTitle => 'First free label';

  @override
  String get inventoryLabelsStartHint =>
      'Tap the slot the first label should print in — the ones before it stay blank, so a part-used sheet gets finished instead of started over.';

  @override
  String inventoryLabelsStartSlot(int position) {
    return 'Position $position';
  }

  @override
  String get labelSheetCustom => 'Custom sheet';

  @override
  String get labelSheetCustomHint => 'Your own page, label size and grid';

  @override
  String get labelSheetSavedTitle => 'Saved templates';

  @override
  String labelSheetSummary(
    String page,
    String width,
    String height,
    int count,
    int columns,
    int rows,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count labels',
      one: '$count label',
    );
    return '$page · $width × $height mm · $_temp0 ($columns × $rows)';
  }

  @override
  String get labelSheetPageA4 => 'A4';

  @override
  String get labelSheetPageLetter => 'Letter';

  @override
  String get labelSheetPage => 'Page';

  @override
  String get labelSheetLabelWidth => 'Label width, mm';

  @override
  String get labelSheetLabelHeight => 'Label height, mm';

  @override
  String get labelSheetColumns => 'Columns';

  @override
  String get labelSheetRows => 'Rows';

  @override
  String get labelSheetTopMargin => 'Top margin, mm';

  @override
  String get labelSheetLeftMargin => 'Left margin, mm';

  @override
  String get labelSheetColumnGap => 'Column gap, mm';

  @override
  String get labelSheetRowGap => 'Row gap, mm';

  @override
  String get labelSheetIncomplete => 'Fill in every field with a number.';

  @override
  String labelSheetTooSmall(int minWidth, int minHeight) {
    return 'Labels must be at least $minWidth mm wide and $minHeight mm tall.';
  }

  @override
  String labelSheetTooLong(int max) {
    return 'Sizes, margins and gaps can be at most $max mm.';
  }

  @override
  String labelSheetColumnsRange(int max) {
    return 'Columns must be a whole number from 1 to $max.';
  }

  @override
  String labelSheetRowsRange(int max) {
    return 'Rows must be a whole number from 1 to $max.';
  }

  @override
  String get labelSheetNegative => 'Margins and gaps must not be negative.';

  @override
  String labelSheetTooWide(String size, String page) {
    return 'The labels are $size mm wide with the left margin, but the page is $page mm.';
  }

  @override
  String labelSheetTooTall(String size, String page) {
    return 'The labels are $size mm tall with the top margin, but the page is $page mm.';
  }

  @override
  String get labelSheetUse => 'Use this sheet';

  @override
  String get labelSheetName => 'Template name';

  @override
  String get labelSheetNameTaken => 'A template with this name already exists.';

  @override
  String get labelSheetSaveAs => 'Save as template';

  @override
  String get labelSheetSaveChanges => 'Save changes';

  @override
  String get labelSheetDelete => 'Delete template';

  @override
  String labelSheetSaved(String name) {
    return 'Template “$name” saved';
  }

  @override
  String labelSheetDeleted(String name) {
    return 'Template “$name” deleted';
  }

  @override
  String labelSheetDeleteTitle(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get labelSheetDeleteBody =>
      'Labels already printed with it are unaffected.';

  @override
  String get labelSheetEdit => 'Edit template';

  @override
  String get labelSheetSaveAsNew => 'Save as new';

  @override
  String labelPngTooLarge(int maxPages, int dpi, int pages) {
    return 'PNG is limited to $maxPages sheet pages at $dpi dpi, and this needs $pages. Use PDF, a lower resolution or fewer spools.';
  }

  @override
  String get maintenanceEmpty => 'No maintenance data';

  @override
  String maintenanceTotalHours(int hours) {
    return '$hours h total';
  }

  @override
  String maintenanceDueBadge(int count) {
    return '$count due';
  }

  @override
  String maintenanceDueIn(String duration) {
    return 'Due in $duration';
  }

  @override
  String maintenanceOverdueBy(String duration) {
    return 'Overdue by $duration';
  }

  @override
  String get maintenancePerform => 'Mark done';

  @override
  String get maintenancePerformConfirm =>
      'Reset the counter for this maintenance task?';

  @override
  String get maintenanceNotesHint => 'Notes (optional)';

  @override
  String get maintenanceHistory => 'History';

  @override
  String get maintenanceHistoryEmpty => 'No history yet';

  @override
  String get maintenanceDone => 'Maintenance marked as done';

  @override
  String get maintenanceSaved => 'Saved';

  @override
  String get maintenanceSettingsTitle => 'Maintenance settings';

  @override
  String get maintenanceOverridesTitle => 'Interval overrides';

  @override
  String get maintenanceOverridesSubtitle =>
      'Mute tasks or customize intervals per printer';

  @override
  String get maintenanceMute => 'Mute';

  @override
  String get maintenanceUnmute => 'Unmute';

  @override
  String get maintenanceMuted => 'Task muted';

  @override
  String get maintenanceUnmuted => 'Task unmuted';

  @override
  String get maintenanceEditInterval => 'Edit interval';

  @override
  String get maintenanceResetInterval => 'Reset to default';

  @override
  String get maintenanceTypesTitle => 'Maintenance types';

  @override
  String get maintenanceTypesSubtitle => 'System types and your custom tasks';

  @override
  String get maintenanceRestoreDefaults => 'Restore defaults';

  @override
  String get maintenanceRestoreConfirm =>
      'Restore all hidden default maintenance types?';

  @override
  String get maintenanceAddType => 'Add custom type';

  @override
  String get maintenanceEditType => 'Edit type';

  @override
  String get maintenanceSystemType => 'System';

  @override
  String maintenanceEveryHours(int count) {
    return 'Every $count h';
  }

  @override
  String maintenanceEveryDays(int count) {
    return 'Every $count days';
  }

  @override
  String get maintenanceDeleteTypeTitle => 'Delete maintenance type?';

  @override
  String maintenanceDeleteTypeConfirm(String name) {
    return 'Delete \"$name\"? This cannot be undone.';
  }

  @override
  String maintenanceHideTypeConfirm(String name) {
    return 'Hide the default type \"$name\"? You can restore it later.';
  }

  @override
  String get maintenanceFieldName => 'Name';

  @override
  String get maintenanceFieldNameHint => 'e.g. Replace HEPA filter';

  @override
  String get maintenanceFieldIntervalType => 'Interval type';

  @override
  String get maintenanceFieldInterval => 'Interval';

  @override
  String get maintenanceIntervalHours => 'Print hours';

  @override
  String get maintenanceIntervalDays => 'Days';

  @override
  String get maintenanceIntervalInvalid => 'Enter a value ≥ 1';

  @override
  String get maintenanceFieldIcon => 'Icon';

  @override
  String get maintenanceFieldDocLink => 'Documentation link (optional)';

  @override
  String get maintenanceAssignPrinters => 'Assign to printers';

  @override
  String get maintenanceSelectPrinter => 'Select at least one printer';

  @override
  String get notifEvtMaintenance => 'Maintenance due';

  @override
  String get notifEvtMaintenanceDesc =>
      'When a maintenance task becomes overdue';

  @override
  String get maintenanceNotifTitle => 'Maintenance due';

  @override
  String maintenanceNotifBody(String printer, String task) {
    return '$printer: $task';
  }

  @override
  String get maintenanceReminderTitle => 'Maintenance reminder';

  @override
  String maintenanceReminderBody(String printer, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'tasks',
      one: 'task',
    );
    return '$printer has $count overdue maintenance $_temp0';
  }

  @override
  String get maintenanceNotifAction => 'Mark done';

  @override
  String get menuStatistics => 'Statistics';

  @override
  String get statsTitle => 'Statistics';

  @override
  String get statsRangeAllTime => 'All time';

  @override
  String get statsRangeLast7Days => 'Last 7 days';

  @override
  String get statsRangeLast30Days => 'Last 30 days';

  @override
  String get statsRangeLast90Days => 'Last 90 days';

  @override
  String get statsRangeThisYear => 'This year';

  @override
  String get statsRangeCustom => 'Custom range';

  @override
  String get statsEmpty => 'No prints in this period';

  @override
  String get statsLoadFailed => 'Could not load statistics';

  @override
  String get statsOverview => 'Overview';

  @override
  String get statsTotalPrints => 'Total prints';

  @override
  String get statsPrintTime => 'Print time';

  @override
  String get statsFilamentUsed => 'Filament used';

  @override
  String get statsFilamentCost => 'Filament cost';

  @override
  String get statsEnergyUsed => 'Energy used';

  @override
  String get statsEnergyCost => 'Energy cost';

  @override
  String get statsWearCost => 'Wear cost';

  @override
  String get statsTotalCost => 'Total cost';

  @override
  String get statsEnergyWarmingUp => 'Energy data is still warming up';

  @override
  String get statsSuccessRate => 'Success rate';

  @override
  String statsSuccessful(int count) {
    return 'Successful: $count';
  }

  @override
  String statsFailed(int count) {
    return 'Failed: $count';
  }

  @override
  String statsCancelled(int count) {
    return 'Cancelled: $count';
  }

  @override
  String get statsAllUsers => 'All Users';

  @override
  String get statsNoUser => 'No User (System)';

  @override
  String get statsTimeAccuracy => 'Time accuracy';

  @override
  String get statsTimeAccuracyHint => '100% = perfect estimate';

  @override
  String get statsByPrinter => 'Prints by printer';

  @override
  String statsPrintsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count prints',
      one: '$count print',
    );
    return '$_temp0';
  }

  @override
  String statsHours(String hours) {
    return '$hours h';
  }

  @override
  String statsPrinterFallback(String id) {
    return 'Printer #$id';
  }

  @override
  String get statsMetricWeight => 'Weight';

  @override
  String get statsMetricPrints => 'Prints';

  @override
  String get statsMetricTime => 'Time';

  @override
  String get statsFailureAnalysis => 'Failure analysis';

  @override
  String statsFailedOfTotal(int failed, int total) {
    return '$failed / $total prints failed';
  }

  @override
  String get statsTopFailureReasons => 'Top failure reasons';

  @override
  String get statsNoFailures => 'No failures in this period';

  @override
  String get statsPrintActivity => 'Print activity';

  @override
  String get statsHeatmapLess => 'Less';

  @override
  String get statsHeatmapMore => 'More';

  @override
  String get statsRecords => 'Records';

  @override
  String get statsLongestPrint => 'Longest print';

  @override
  String get statsHeaviestPrint => 'Heaviest print';

  @override
  String get statsMostExpensive => 'Most expensive';

  @override
  String get statsBusiestDay => 'Busiest day';

  @override
  String get statsSuccessStreak => 'Success streak';

  @override
  String statsConsecutive(int count) {
    return '$count consecutive';
  }

  @override
  String get statsFilamentTrends => 'Filament trends';

  @override
  String get statsPeriodFilament => 'Period filament';

  @override
  String get statsPeriodCost => 'Period cost';

  @override
  String get statsAvgPerPrint => 'Avg per print';

  @override
  String get statsUsageOverTime => 'Usage over time';

  @override
  String get statsEnergyOverTime => 'Energy over time';

  @override
  String get statsMostEnergy => 'Most energy used';

  @override
  String statsKwh(String value) {
    return '$value kWh';
  }

  @override
  String get statsByMaterialTitle => 'By material';

  @override
  String get statsSuccessByMaterial => 'Success by material';

  @override
  String get statsColorDistribution => 'Color distribution';

  @override
  String get statsColorShareHint => 'Share of filament used, by weight';

  @override
  String statsColorsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'colors',
      one: 'color',
    );
    return '$count $_temp0';
  }

  @override
  String statsMoreCount(int count) {
    return '+$count more';
  }

  @override
  String get statsPrintDuration => 'Print duration';

  @override
  String get statsPrintHabits => 'Print habits';

  @override
  String get statsPrintTimeOfDay => 'Print time of day';

  @override
  String get aboutMenu => 'About';

  @override
  String get aboutTitle => 'About';

  @override
  String get aboutTagline =>
      'Native Android client for bambuddy — a self-hosted Bambu Lab printer manager.';

  @override
  String appVersionLabel(String version) {
    return 'App $version';
  }

  @override
  String serverVersionLabel(String version) {
    return 'Server $version';
  }

  @override
  String get serverVersionUnknown => 'Server version unknown';

  @override
  String get aboutLicenseHeader => 'License';

  @override
  String get aboutLicenseBody =>
      'Bambuddy is free software released under the GNU Affero General Public License v3.0 (AGPL-3.0). You may use, study, share and modify it; if you run a modified version as a network service, you must offer its source to its users.';

  @override
  String get aboutViewLicense => 'Read the AGPL-3.0 license';

  @override
  String get aboutSourceHeader => 'Source code';

  @override
  String get aboutSourceBody => 'The full source is available on GitHub.';

  @override
  String get aboutSourceLink => 'Open source repository';

  @override
  String get aboutThirdParty => 'Open-source licenses';

  @override
  String get aboutThirdPartySubtitle => 'Licenses of the bundled libraries';

  @override
  String get fileManagerMenu => 'File Manager';

  @override
  String get fileManagerTitle => 'File Manager';

  @override
  String get fmRoot => 'All Files';

  @override
  String get fmSearchHint => 'Search files…';

  @override
  String get fmEmpty => 'This folder is empty';

  @override
  String get fmNoMatches => 'No files match your filters';

  @override
  String get fmSortBy => 'Sort by';

  @override
  String get fmSortDateNewest => 'Newest first';

  @override
  String get fmSortDateOldest => 'Oldest first';

  @override
  String get fmSortNameAZ => 'Name A–Z';

  @override
  String get fmSortNameZA => 'Name Z–A';

  @override
  String get fmSortSizeLargest => 'Largest first';

  @override
  String get fmSortSizeSmallest => 'Smallest first';

  @override
  String get fmFilterType => 'File type';

  @override
  String get fmAllTypes => 'All types';

  @override
  String get fmNewFolder => 'New folder';

  @override
  String get fmFolderName => 'Folder name';

  @override
  String get fmFileName => 'File name';

  @override
  String get fmSave => 'Save';

  @override
  String get fmRename => 'Rename';

  @override
  String get fmRenameFolder => 'Rename folder';

  @override
  String get fmRenameFile => 'Rename file';

  @override
  String get fmRenamed => 'Renamed';

  @override
  String get fmFolderCreated => 'Folder created';

  @override
  String get fmDelete => 'Delete';

  @override
  String get fmDeleted => 'Moved to trash';

  @override
  String get fmDeleteFile => 'Delete file';

  @override
  String fmDeleteFileConfirm(String name) {
    return 'Move \"$name\" to trash?';
  }

  @override
  String get fmDeleteFolder => 'Delete folder';

  @override
  String fmDeleteFolderConfirm(String name) {
    return 'Delete folder \"$name\" and all its contents?';
  }

  @override
  String fmDeleteSelectedConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'files',
      one: 'file',
    );
    return 'Move $count $_temp0 to trash?';
  }

  @override
  String get fmMoveTo => 'Move to…';

  @override
  String get fmMoved => 'Moved';

  @override
  String fmFolderItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'items',
      one: 'item',
    );
    return '$count $_temp0';
  }

  @override
  String get fmPrint => 'Print';

  @override
  String get fmAddToQueue => 'Add to queue';

  @override
  String get fmAddedToQueue => 'Added to queue';

  @override
  String fmQueueTargetTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Where should $count files print?',
      one: 'Where should this file print?',
    );
    return '$_temp0';
  }

  @override
  String fmQueueCostCenterTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Which cost center should these $count jobs be charged to?',
      one: 'Which cost center should this job be charged to?',
    );
    return '$_temp0';
  }

  @override
  String get fmQueueTargetAuto => 'Model from the file';

  @override
  String get fmQueueTargetAutoHint =>
      'Each file waits for a printer of the model it was sliced for';

  @override
  String fmAddedToQueuePartial(int added, int total, String reason) {
    return 'Added $added of $total files to the queue. $reason';
  }

  @override
  String get fmQueueErrWrongModel => 'Sliced for a different printer model.';

  @override
  String get fmQueueErrNotSliced =>
      'Not sliced — only G-code files can be queued.';

  @override
  String get fmFileDetails => 'Photos, link and notes';

  @override
  String get fmPhotosEmpty => 'No photos of the print yet';

  @override
  String get fmPhotoAdd => 'Add photo';

  @override
  String get fmPhotoFromCamera => 'Take a photo';

  @override
  String get fmPhotoFromGallery => 'Choose from gallery';

  @override
  String get fmPhotoFromFiles => 'Choose from files';

  @override
  String get fmPhotoAdded => 'Photo added';

  @override
  String get fmPhotoDelete => 'Delete photo';

  @override
  String get fmPhotoDeleteConfirm => 'Delete this photo from the file?';

  @override
  String get fmPhotoDeleted => 'Photo deleted';

  @override
  String get fmPhotoErrType => 'Only JPG, PNG or WebP photos can be added.';

  @override
  String get fmPhotoErrTooLarge => 'The photo is larger than 10 MB.';

  @override
  String get fmPhotoPickFailed => 'Couldn\'t open the camera or the picker.';

  @override
  String get fmLink => 'Link';

  @override
  String get fmLinkNone => 'No link';

  @override
  String get fmLinkEdit => 'Edit link';

  @override
  String get fmLinkField => 'Address';

  @override
  String get fmLinkSaved => 'Link saved';

  @override
  String get fmLinkErrScheme =>
      'The link has to start with http:// or https://.';

  @override
  String get linkOpenFailed => 'Couldn\'t open the link.';

  @override
  String get fmSource => 'Imported from';

  @override
  String get fmNotes => 'Notes';

  @override
  String get fmNotesNone => 'No notes';

  @override
  String get fmNotesEdit => 'Edit notes';

  @override
  String get fmNotesSaved => 'Notes saved';

  @override
  String get fmGroupAsVariants => 'Group as versions';

  @override
  String get fmQueueAsVariants => 'Queue as one job';

  @override
  String get fmUngroupVariants => 'Ungroup';

  @override
  String fmVariantsGrouped(int count) {
    return '$count files grouped as versions';
  }

  @override
  String get fmVariantsUngrouped => 'Versions ungrouped';

  @override
  String fmVariantsMemberCount(int count) {
    return '$count versions';
  }

  @override
  String get fmVariantsGone => 'This group no longer exists';

  @override
  String get fmUpload => 'Upload file';

  @override
  String get fmAddFiles => 'Add files';

  @override
  String get fmUploading => 'Uploading…';

  @override
  String fmUploaded(String name) {
    return 'Uploaded $name';
  }

  @override
  String get fmUploadFailed => 'Upload failed';

  @override
  String fmSelectedCount(int count) {
    return '$count selected';
  }

  @override
  String fmStatsFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'files',
      one: 'file',
    );
    return '$count $_temp0';
  }

  @override
  String fmStatsFolders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'folders',
      one: 'folder',
    );
    return '$count $_temp0';
  }

  @override
  String fmStatsFree(String size) {
    return '$size free';
  }

  @override
  String get fmTrash => 'Trash';

  @override
  String get fmTrashTitle => 'Trash';

  @override
  String get fmTrashEmpty => 'Trash is empty';

  @override
  String get fmRestore => 'Restore';

  @override
  String get fmRestored => 'Restored';

  @override
  String get fmEmptyTrash => 'Empty trash';

  @override
  String get fmEmptyTrashConfirm =>
      'Permanently delete all files in trash? This cannot be undone.';

  @override
  String get fmHardDelete => 'Delete permanently';

  @override
  String fmHardDeleteConfirm(String name) {
    return 'Permanently delete \"$name\"? This cannot be undone.';
  }

  @override
  String get fmDeletedForever => 'Permanently deleted';

  @override
  String get fmTags => 'Tags';

  @override
  String get fmTagsFilterTitle => 'Filter by tags';

  @override
  String get fmTagsFilterHint =>
      'Tags search the whole library — the current folder is ignored.';

  @override
  String get fmTagsManage => 'Manage tags';

  @override
  String get fmTagsEmpty => 'No tags yet';

  @override
  String get fmTagsNone => 'No tags';

  @override
  String get fmTagsApply => 'Apply';

  @override
  String get fmTagNew => 'New tag';

  @override
  String get fmTagName => 'Tag name';

  @override
  String get fmTagRename => 'Rename tag';

  @override
  String get fmTagDelete => 'Delete tag';

  @override
  String fmTagDeleteConfirm(String name) {
    return 'Delete tag \"$name\"? Files keep everything else — they only lose this label.';
  }

  @override
  String get fmTagCreated => 'Tag created';

  @override
  String get fmTagDeleted => 'Tag deleted';

  @override
  String get fmTagExists => 'A tag with this name already exists';

  @override
  String get fmTagsSaved => 'Tags updated';

  @override
  String fmTagsPartial(int count, int total) {
    return 'Updated $count of $total files — the rest are not yours to edit';
  }

  @override
  String fmTagsBulkTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'files',
      one: 'file',
    );
    return 'Tag $count $_temp0';
  }

  @override
  String get fmTagsAdd => 'Add';

  @override
  String get fmTagsRemove => 'Remove';

  @override
  String get fmTagsReplace => 'Replace';

  @override
  String fmTagsReplaceConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'files',
      one: 'file',
    );
    return 'Replace all tags on $count $_temp0 with the selected ones?';
  }

  @override
  String get fmTagsPickSome => 'Pick at least one tag';

  @override
  String get makerworldTitle => 'MakerWorld';

  @override
  String get modelSourcesTitle => 'Model Sources';

  @override
  String get manyfoldTitle => 'Manyfold';

  @override
  String get mfDescription =>
      'Browse and search your Manyfold library and import its files to slice and print them.';

  @override
  String get mfNotConnectedTitle => 'Manyfold is not connected';

  @override
  String get mfNotConnectedBody =>
      'Ask an administrator to connect your Manyfold library.';

  @override
  String get mfConnectionTitle => 'Manyfold connection';

  @override
  String get mfConnectionHelp =>
      'In Manyfold, open Settings → API and create an application with the scopes “public” and “read”. Enter its client ID and secret here. Bambuddy sees the models the application\'s owner can see.';

  @override
  String get mfUrl => 'Manyfold URL';

  @override
  String get mfUrlPlaceholder => 'http://192.168.1.10:3214';

  @override
  String get mfClientId => 'Client ID';

  @override
  String get mfClientSecret => 'Client secret';

  @override
  String get mfClientSecretStored => 'Stored. Leave empty to keep it.';

  @override
  String get mfTest => 'Test connection';

  @override
  String get mfSave => 'Save';

  @override
  String get mfSaved => 'Settings saved';

  @override
  String mfTestOk(int count) {
    return 'Connected. Models Bambuddy can see: $count';
  }

  @override
  String get mfDisconnect => 'Disconnect';

  @override
  String get mfDisconnectTitle => 'Disconnect Manyfold?';

  @override
  String get mfDisconnectBody =>
      'Bambuddy forgets the Manyfold URL, client ID and secret. Files you imported stay in your library.';

  @override
  String get mfDisconnected => 'Manyfold disconnected';

  @override
  String get mfEditConnection => 'Connection';

  @override
  String get mfSearchPlaceholder => 'Search models';

  @override
  String mfModelCount(int count) {
    return 'Models: $count';
  }

  @override
  String get mfNoModels => 'No models found.';

  @override
  String get mfPrevious => 'Previous';

  @override
  String get mfNext => 'Next';

  @override
  String mfPage(int page) {
    return 'Page $page';
  }

  @override
  String get mfOpenInManyfold => 'Open in Manyfold';

  @override
  String get mfLicense => 'License';

  @override
  String get mfFiles => 'Files';

  @override
  String get mfNoFiles => 'This model has no files.';

  @override
  String get mfImportTo => 'Import to';

  @override
  String get mfFolderAuto => 'Manyfold folder';

  @override
  String get mfImport => 'Import';

  @override
  String get mfImporting => 'Importing…';

  @override
  String mfImported(String filename) {
    return 'Imported $filename';
  }

  @override
  String get mfAlreadyInLibrary => 'Already in your library';

  @override
  String get mfInLibrary => 'In library';

  @override
  String get mfShowInLibrary => 'Show in library';

  @override
  String get mfNotImportable => 'Bambuddy can\'t slice or print this type';

  @override
  String get mfSelectAll => 'Select all';

  @override
  String mfSelectFile(String name) {
    return 'Select $name';
  }

  @override
  String mfImportSelected(int count) {
    return 'Import selected ($count)';
  }

  @override
  String get mfImportAll => 'Import all';

  @override
  String mfImportProgress(int current, int total) {
    return 'Importing $current/$total';
  }

  @override
  String mfBulkDone(int imported, int existing, int failed) {
    return 'Imported: $imported · already in library: $existing · failed: $failed';
  }

  @override
  String mfBulkFailed(String names, String reason) {
    return 'Not imported: $names. $reason';
  }

  @override
  String get mfBulkNothing =>
      'Nothing to import: every printable file is already in your library.';

  @override
  String mfSelectModel(String name) {
    return 'Select $name';
  }

  @override
  String get mfSelectPage => 'Select page';

  @override
  String mfModelsSelected(int count) {
    return 'Models selected: $count';
  }

  @override
  String get mfImportModels => 'Import their files';

  @override
  String get mfClearSelection => 'Clear selection';

  @override
  String mfCollectProgress(int current, int total) {
    return 'Reading models $current/$total';
  }

  @override
  String mfModelsUnreadable(String names) {
    return 'Could not read: $names';
  }

  @override
  String get mfErrNotConfigured => 'Manyfold is not connected.';

  @override
  String get mfErrCredentials =>
      'Manyfold did not accept the client ID or secret.';

  @override
  String get mfErrScope =>
      'The Manyfold application needs the “read” scope. Edit it in Manyfold under Settings → API.';

  @override
  String get mfErrRateLimited =>
      'Manyfold is limiting sign-ins. Try again in a few minutes.';

  @override
  String get mfErrUnreachable =>
      'Bambuddy can\'t reach Manyfold. Check the URL and that Manyfold is running.';

  @override
  String get mfErrForbidden =>
      'Manyfold refused access. Check that the application\'s owner can see this model.';

  @override
  String get mfErrNotFound => 'Manyfold can\'t find this model or file.';

  @override
  String get mfErrTooLarge => 'The file is larger than 200 MB.';

  @override
  String get mfErrNotImportable =>
      'Only 3MF, STL and STEP files can be imported.';

  @override
  String get mfErrBadUrl =>
      'Enter the Manyfold URL starting with http:// or https://.';

  @override
  String get mfErrSecretRequired => 'Enter the client secret.';

  @override
  String get mfErrFailed => 'Manyfold answered with an error.';

  @override
  String get mwUrlHint =>
      'https://makerworld.com/en/models/… or any MakerWorld link';

  @override
  String get mwResolve => 'Resolve';

  @override
  String get mwEnterUrl => 'Enter a MakerWorld URL';

  @override
  String get mwUntitledModel => 'Untitled model';

  @override
  String mwPlatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plates',
      one: '1 plate',
      zero: 'No plates',
    );
    return '$_temp0';
  }

  @override
  String get mwNoPlates => 'No plates found for this model.';

  @override
  String get mwImport => 'Import';

  @override
  String mwShowAllPlates(int count) {
    return 'Show all $count plates';
  }

  @override
  String get mwShowLess => 'Show less';

  @override
  String get mwInLibrary => 'In library';

  @override
  String get mwImported => 'Imported to your library';

  @override
  String get mwAlreadyInLibrary => 'Already in your library';

  @override
  String get mwViewInFiles => 'Open Files';

  @override
  String get mwRecentImports => 'Recent imports';

  @override
  String get mwNoRecent => 'No recent imports yet';

  @override
  String get mwOpenOnMakerworld => 'Open on MakerWorld';

  @override
  String get mwLoginRequired =>
      'Sign in to your Bambu Cloud account to download MakerWorld models.';

  @override
  String get cloudAccountMenu => 'Bambu Cloud account';

  @override
  String get cloudAccountTitle => 'Bambu Cloud';

  @override
  String get cloudCredsNote =>
      'Sign in with your Bambu Lab account. These credentials are used only to download models from MakerWorld.';

  @override
  String get cloudEmail => 'Email';

  @override
  String get cloudPassword => 'Password';

  @override
  String get cloudShowPassword => 'Show password';

  @override
  String get cloudHidePassword => 'Hide password';

  @override
  String get cloudRegionGlobal => 'Global';

  @override
  String get cloudRegionChina => 'China';

  @override
  String get cloudSignIn => 'Sign in';

  @override
  String get cloudSignOut => 'Sign out';

  @override
  String get cloudSignedIn => 'Signed in';

  @override
  String get cloudSignedInOk => 'Signed in to Bambu Cloud';

  @override
  String get cloudSignInFailed => 'Sign-in failed';

  @override
  String get cloudFillCredentials => 'Enter your email and password';

  @override
  String get cloudVerify => 'Verify';

  @override
  String get cloudVerificationCode => 'Verification code';

  @override
  String get cloudVerificationPrompt =>
      'Enter the verification code to finish signing in.';

  @override
  String get cloudEnterCode => 'Enter the verification code';

  @override
  String get swatchCodesMenu => 'Swatch Codes';

  @override
  String get swatchCodesTitle => 'Swatch Codes';

  @override
  String get swatchSearchHint => 'Search by code or name';

  @override
  String get swatchSectionCodes => 'Codes';

  @override
  String get swatchSectionUncoded => 'Inventory filaments without codes';

  @override
  String get swatchNoCodes => 'No swatch codes yet';

  @override
  String get swatchNoCodesHint => 'Create a code to label a filament sample.';

  @override
  String swatchNoMatch(String query) {
    return 'No codes match \"$query\"';
  }

  @override
  String get swatchAllCoded => 'All inventory filaments have codes';

  @override
  String get swatchNewCode => 'New code';

  @override
  String get swatchGenerate => 'Generate';

  @override
  String get swatchGenerateCode => 'Generate code';

  @override
  String get swatchExists => 'That filament already has a code';

  @override
  String swatchCreatedSnack(String code) {
    return 'Created code $code';
  }

  @override
  String swatchUpdatedSnack(String code) {
    return 'Updated code $code';
  }

  @override
  String swatchCopied(String code) {
    return 'Copied $code';
  }

  @override
  String get swatchDelete => 'Delete';

  @override
  String get swatchDeleteTitle => 'Delete code?';

  @override
  String swatchDeleteBody(String code, String name) {
    return 'Code $code for $name will be removed.';
  }

  @override
  String get swatchExport => 'Export';

  @override
  String get swatchImport => 'Import';

  @override
  String get swatchExportEmpty => 'No codes to export';

  @override
  String swatchExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count codes',
      one: '1 code',
    );
    return 'Exported $_temp0';
  }

  @override
  String get swatchExportFailed => 'Export failed';

  @override
  String get swatchImportTitle => 'Import codes?';

  @override
  String swatchImportWarning(int existing, int incoming) {
    return 'This replaces all $existing existing codes with $incoming codes from the file. This cannot be undone.';
  }

  @override
  String get swatchImportConfirm => 'Replace all';

  @override
  String swatchImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count codes',
      one: '1 code',
    );
    return 'Imported $_temp0';
  }

  @override
  String get swatchImportFailed => 'Couldn\'t read that file';

  @override
  String get swatchImportEmpty => 'No codes found in file';

  @override
  String get swatchFormTitle => 'New swatch code';

  @override
  String get swatchEditTitle => 'Edit code';

  @override
  String get swatchSave => 'Save';

  @override
  String get swatchRegenerate => 'Regenerate';

  @override
  String get swatchFieldCode => 'Code';

  @override
  String get swatchCodeInvalid =>
      'Use 6 characters: digits and letters, no 0, 1, I, L or O';

  @override
  String get swatchCodeTaken => 'That code is already in use';

  @override
  String get swatchFieldBrand => 'Manufacturer';

  @override
  String get swatchFieldMaterial => 'Material';

  @override
  String get swatchFieldVariant => 'Variant';

  @override
  String get swatchFieldColor => 'Color';

  @override
  String get swatchFieldHex => 'Color hex';

  @override
  String get swatchMaterialRequired => 'Material is required';

  @override
  String get swatchNoCatalogColors =>
      'No catalog colors available. Enter a color name and hex manually.';

  @override
  String get projectsMenu => 'Projects';

  @override
  String get projectsTitle => 'Projects';

  @override
  String get projectsEmpty => 'No projects yet';

  @override
  String get projectsFilterAll => 'All';

  @override
  String get projectCreate => 'New project';

  @override
  String get projectEdit => 'Edit project';

  @override
  String get projectDelete => 'Delete';

  @override
  String get projectDeleteTitle => 'Delete project?';

  @override
  String projectDeleteBody(String name) {
    return '“$name” will be removed. Linked prints stay in the archive.';
  }

  @override
  String get projectDeleted => 'Project deleted';

  @override
  String get projectSaved => 'Project saved';

  @override
  String get projectName => 'Name';

  @override
  String get projectNameRequired => 'Name is required';

  @override
  String get projectDescription => 'Description';

  @override
  String get projectNotes => 'Notes';

  @override
  String get projectStatus => 'Status';

  @override
  String get projectPriority => 'Priority';

  @override
  String get projectColor => 'Color';

  @override
  String get projectDueDate => 'Due date';

  @override
  String get projectDueDateClear => 'Clear';

  @override
  String get projectBudget => 'Budget';

  @override
  String get projectTargetCount => 'Target plates';

  @override
  String get projectTargetPartsCount => 'Target parts';

  @override
  String get projectTargetSets => 'Target sets';

  @override
  String get projectTargetSetsHint =>
      'How many times each file in the project should be printed';

  @override
  String get projectTags => 'Tags (comma-separated)';

  @override
  String get projectUrl => 'Link';

  @override
  String get projectParent => 'Parent project';

  @override
  String get projectParentNone => 'None';

  @override
  String get projectSave => 'Save';

  @override
  String get projectStatusPlanning => 'Planning';

  @override
  String get projectStatusActive => 'Active';

  @override
  String get projectStatusOnHold => 'On hold';

  @override
  String get projectStatusCompleted => 'Completed';

  @override
  String get projectStatusArchived => 'Archived';

  @override
  String get projectPriorityLow => 'Low';

  @override
  String get projectPriorityNormal => 'Normal';

  @override
  String get projectPriorityHigh => 'High';

  @override
  String get projectPriorityUrgent => 'Urgent';

  @override
  String get projectTabBom => 'BOM';

  @override
  String get projectTabTimeline => 'Timeline';

  @override
  String get projectTabFiles => 'Files';

  @override
  String get projectTabAttachments => 'Attachments';

  @override
  String get projectStatProgress => 'Progress';

  @override
  String get projectStatPartsProgress => 'Parts';

  @override
  String get projectStatSets => 'Complete sets';

  @override
  String projectSetsOfTarget(int done, int target) {
    return '$done of $target';
  }

  @override
  String get projectStatPrints => 'Plates';

  @override
  String get projectStatCompleted => 'Completed';

  @override
  String get projectStatFailed => 'Failed';

  @override
  String get projectStatQueued => 'Queued';

  @override
  String get projectStatPrintTime => 'Print time';

  @override
  String get projectStatFilament => 'Filament';

  @override
  String get projectStatCost => 'Est. cost';

  @override
  String get projectStatEnergy => 'Energy';

  @override
  String get projectStatBom => 'BOM';

  @override
  String get projectChildren => 'Sub-projects';

  @override
  String projectDueOn(String date) {
    return 'Due $date';
  }

  @override
  String get projectAddArchives => 'Add archives';

  @override
  String get archiveAddToProject => 'Add to project';

  @override
  String get projectArchivesAdded => 'Added to project';

  @override
  String get projectPickTitle => 'Pick a project';

  @override
  String get projectBomEmpty => 'No BOM items';

  @override
  String get bomAdd => 'Add item';

  @override
  String get bomEditTitle => 'Edit item';

  @override
  String get bomAddTitle => 'New item';

  @override
  String get bomName => 'Name';

  @override
  String get bomQtyNeeded => 'Quantity';

  @override
  String get bomUnitPrice => 'Unit price';

  @override
  String get bomSourcingUrl => 'Source URL';

  @override
  String get bomRemarks => 'Remarks';

  @override
  String get bomDelete => 'Delete item';

  @override
  String get projectTimelineEmpty => 'No events yet';

  @override
  String get projectAttachmentsEmpty => 'No attachments';

  @override
  String get projectFilesEmpty => 'No printable files';

  @override
  String get projectAttachmentUpload => 'Upload file';

  @override
  String get projectAttachmentDownload => 'Download';

  @override
  String get projectAttachmentDelete => 'Delete';

  @override
  String get projectAttachmentDeleted => 'Attachment deleted';

  @override
  String get projectAttachmentUploaded => 'Attachment uploaded';

  @override
  String projectFileSaved(String path) {
    return 'Saved to $path';
  }

  @override
  String get projectDownloadFailed => 'Download failed';

  @override
  String get projectCoverUpload => 'Set cover image';

  @override
  String get projectCoverDelete => 'Remove cover image';

  @override
  String get projectCoverUpdated => 'Cover updated';

  @override
  String get projectCoverRemoved => 'Cover removed';

  @override
  String get projectMenuExport => 'Export';

  @override
  String get projectMenuCreateTemplate => 'Save as template';

  @override
  String get projectMenuImport => 'Import project';

  @override
  String get projectFromTemplate => 'Create from template';

  @override
  String projectExported(String path) {
    return 'Exported to $path';
  }

  @override
  String get projectTemplateCreated => 'Template created';

  @override
  String get projectImported => 'Project imported';

  @override
  String get projectImportFailed => 'Import failed';

  @override
  String get projectUploading => 'Uploading…';

  @override
  String get projectLinkFolder => 'Link folder';

  @override
  String get projectNoFoldersToLink => 'No folders available to link';

  @override
  String get projectUnlinkFolder => 'Unlink folder';

  @override
  String get projectFolderLinked => 'Folder linked';

  @override
  String get projectFolderUnlinked => 'Folder unlinked';

  @override
  String get projectNotesEmpty => 'No notes yet';

  @override
  String projectFolderFileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files',
      one: '$count file',
    );
    return '$_temp0';
  }

  @override
  String projectRemainingShort(int count) {
    return '$count left';
  }

  @override
  String get sliceAction => 'Slice';

  @override
  String get sliceTitle => 'Slice file';

  @override
  String get slicePrinter => 'Printer';

  @override
  String get sliceProcess => 'Process / Quality';

  @override
  String get sliceBedType => 'Build plate';

  @override
  String get sliceBedDefault => 'Default (from preset)';

  @override
  String get sliceFilament => 'Filament';

  @override
  String sliceFilamentNumbered(String n) {
    return 'Filament $n';
  }

  @override
  String get sliceAutoOrient => 'Auto orient';

  @override
  String get sliceAutoOrientHint =>
      'Turns each object onto its best printing side.';

  @override
  String get sliceAutoArrange => 'Auto arrange';

  @override
  String get sliceAutoArrangeHint => 'Lays the objects out on the plate again.';

  @override
  String sliceDesignedFor(String printer) {
    return 'This file is for $printer';
  }

  @override
  String get sliceUseDesignedPrinter => 'Switch';

  @override
  String get sliceAsDesigned => 'Use the file\'s own settings';

  @override
  String get sliceAsDesignedHint =>
      'The designer\'s settings instead of the profiles above.';

  @override
  String get sliceAsDesignedInactive => 'Not used — the file decides';

  @override
  String get sliceFilamentUnused => 'Not used by this plate';

  @override
  String get processSettingsTitle => 'Process settings';

  @override
  String get sliceProcessSettingsNeedsProcess => 'Pick a process preset first';

  @override
  String get sliceProcessSettingsUnchanged => 'Using the preset as it is';

  @override
  String sliceProcessSettingsChanged(int count) {
    return '$count changed';
  }

  @override
  String get processSettingsModeSimple => 'Simple';

  @override
  String get processSettingsModeAdvanced => 'Advanced';

  @override
  String get processSettingsModeExpert => 'Expert';

  @override
  String get processSettingsSearchHint => 'Search settings';

  @override
  String get processSettingsNoMatches => 'No settings match this search.';

  @override
  String get processSettingsRevert => 'Reset to the preset\'s value';

  @override
  String processSettingsRevertAll(int count) {
    return 'Reset $count';
  }

  @override
  String processSettingsOutOfRange(String range) {
    return 'The slicer accepts $range';
  }

  @override
  String get processSettingsDisabledHint =>
      'The slicer ignores this with your current settings.';

  @override
  String get processSettingsUnavailable =>
      'This server cannot report process settings for the selected preset.';

  @override
  String get processSettingsDefaultsOutdatedSidecar =>
      'Showing slicer defaults: your slicer sidecar is older than this feature and cannot report a preset\'s values. Update the sidecar image to see them. Anything you do not change still uses the preset.';

  @override
  String get processSettingsDefaultsNotConfigured =>
      'Showing slicer defaults: no slicer sidecar is configured, so a preset\'s values cannot be read. Anything you do not change still uses the preset.';

  @override
  String get processSettingsDefaultsSidecarUnavailable =>
      'Showing slicer defaults: the slicer sidecar did not answer, so a preset\'s values cannot be read. Anything you do not change still uses the preset.';

  @override
  String get processSettingsDefaultsUnavailable =>
      'Showing slicer defaults: the selected preset\'s own values could not be read. Anything you do not change still uses the preset.';

  @override
  String get processSettingsFilamentDefault =>
      'Default (the region\'s own filament)';

  @override
  String processSettingsFilamentSlot(String slot, String name) {
    return '$slot: $name';
  }

  @override
  String processSettingsFilamentSlotMissing(String slot) {
    return 'Slot $slot — this file has no such slot';
  }

  @override
  String get sliceSelect => 'Tap to select';

  @override
  String get sliceStart => 'Slice';

  @override
  String get sliceShowAll => 'All';

  @override
  String get sliceSearchHint => 'Search presets';

  @override
  String get sliceOnlyOnline => 'Only printers that are online';

  @override
  String get sliceOnlyOnlineHint =>
      'Printer profiles for the models online right now, at every nozzle size.';

  @override
  String get sliceOnlyLoaded => 'Only spools that are loaded';

  @override
  String get sliceOnlyLoadedHint =>
      'Filament profiles of the spools in the online printers of the selected model. A profile you pick yourself stays.';

  @override
  String get sliceNoneOnline =>
      'No printer is online, so every profile is shown.';

  @override
  String get sliceNoneLoaded =>
      'No loaded spool has a profile for this printer, so every filament profile is shown.';

  @override
  String get sliceLoadedNoneOfModel => 'No printer of this model is online.';

  @override
  String get sliceLoadedNothing => 'No AMS and no external spool.';

  @override
  String get sliceSpoolUnidentified => 'Unidentified spool';

  @override
  String get sliceSpoolEmpty => 'Empty';

  @override
  String sliceAllPlates(int count) {
    return 'Slice all $count plates';
  }

  @override
  String get sliceAllPlatesHint =>
      'Every plate into one file. The filaments cover every slot of the project.';

  @override
  String get sliceTabSpools => 'Spools';

  @override
  String get sliceTabProfiles => 'Profiles';

  @override
  String sliceNeedsMaterial(String material) {
    return 'The plate needs: $material';
  }

  @override
  String get sliceFilterPrinter => 'Printer';

  @override
  String get sliceFilterMaterial => 'Material';

  @override
  String get sliceFilterBrand => 'Brand';

  @override
  String sliceProfilesShown(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total profiles',
      one: '1 profile',
    );
    return '$shown of $_temp0';
  }

  @override
  String get sliceSpoolsUnavailable => 'Unavailable:';

  @override
  String sliceSpoolFrom(String source) {
    return 'From a spool · $source';
  }

  @override
  String get sliceSpoolNoProfileShort => 'no profile';

  @override
  String get sliceOwnedEmpty =>
      'No matching presets for your printer and filaments. Turn on \"All\" to browse the full catalog.';

  @override
  String get sliceNoPresets => 'No presets available';

  @override
  String get sliceInProgress => 'Slicing…';

  @override
  String get sliceDone => 'Slice complete';

  @override
  String get sliceFailed => 'Slice failed';

  @override
  String get sliceExternalFallback =>
      'Saved in the server\'s library — the file\'s own folder could not take it.';

  @override
  String get sliceExternalReadonly => 'That folder is set to read-only.';

  @override
  String get sliceExternalNoPath => 'That folder has no path configured.';

  @override
  String get sliceExternalUnreachable =>
      'That folder\'s path is not reachable right now.';

  @override
  String get sliceExternalNotWritable =>
      'The server cannot write to that folder.';

  @override
  String get sliceExternalInvalidName =>
      'That folder would not take the file\'s name.';

  @override
  String get sliceClose => 'Close';

  @override
  String sliceResultTime(String time) {
    return 'Estimated time: $time';
  }

  @override
  String get sliceRefusedStep =>
      'STEP files cannot be sliced. Export the model as an STL or a 3MF from your CAD first.';

  @override
  String get sliceRefusedFormat => 'The source has to be an STL or a 3MF.';

  @override
  String get sliceRefusedNoSource =>
      'This archive kept only the G-code it printed, not the model — there is nothing to slice again.';

  @override
  String sliceResultFilament(String grams) {
    return 'Filament: $grams g';
  }

  @override
  String get sliceTierLocal => 'Local preset';

  @override
  String get sliceTierCloud => 'Bambu Cloud';

  @override
  String get sliceTierOrcaCloud => 'Orca Cloud';

  @override
  String get sliceTierStandard => 'Built-in';

  @override
  String get pipelineSection => 'Pipeline';

  @override
  String get pipelineApply => 'Apply pipeline…';

  @override
  String get pipelineApplyEmpty => 'No saved pipelines';

  @override
  String pipelineApplied(String name) {
    return 'Applied \"$name\"';
  }

  @override
  String get pipelineSaveAs => 'Save as pipeline';

  @override
  String get pipelineNameHint => 'Pipeline name';

  @override
  String get pipelineSaveConfirm => 'Save';

  @override
  String get pipelineSaved => 'Pipeline saved';

  @override
  String get pipelineSaveHint =>
      'The printer, process, filaments and plate above, under a name you can reapply to the next file.';

  @override
  String get pipelinesMenu => 'Pipelines';

  @override
  String get pipelinesTitle => 'Pipelines';

  @override
  String get pipelinesEmpty => 'No pipelines yet';

  @override
  String get pipelinesEmptyHint =>
      'Save one from the slice form — printer, process, filaments and plate as a bundle you can reapply in one tap.';

  @override
  String pipelineFilamentsCount(int count) {
    return 'Filaments ($count)';
  }

  @override
  String get pipelineHistory => 'Run history';

  @override
  String get pipelineCardActions => 'Pipeline actions';

  @override
  String pipelineSlotNumbered(int n) {
    return 'Filament $n';
  }

  @override
  String get pipelineBed => 'Plate';

  @override
  String get pipelinePresetGone => 'No longer in the catalog';

  @override
  String get pipelineNeedsTarget =>
      'Set a target before running this pipeline.';

  @override
  String get pipelineNoTargetChip => 'No target';

  @override
  String get pipelineEditTitle => 'Edit pipeline';

  @override
  String get pipelineDescriptionHint => 'Description (optional)';

  @override
  String get pipelineTargetType => 'Target';

  @override
  String get pipelineTargetSpecific => 'One printer';

  @override
  String get pipelineTargetClass => 'Printer model';

  @override
  String get pipelineTargetPickPrinter => 'Pick a printer';

  @override
  String get pipelineTargetPickClass => 'Pick a model';

  @override
  String get pipelineTargetNone => '— no target —';

  @override
  String pipelineTargetPrinterGone(int id) {
    return 'Printer #$id (gone)';
  }

  @override
  String get pipelineFanout => 'Spreading the copies';

  @override
  String get pipelineFanoutMaxParallel =>
      'Max parallel — across any idle matching printer';

  @override
  String get pipelineFanoutRoundRobin =>
      'Round robin — cycle through eligible printers';

  @override
  String get pipelineFanoutFillOneFirst =>
      'Fill one first — every copy on one printer';

  @override
  String get pipelineDelete => 'Delete pipeline';

  @override
  String pipelineDeleteConfirm(String name) {
    return 'Delete \"$name\"? Runs already made keep their name.';
  }

  @override
  String get pipelineDeleted => 'Pipeline deleted';

  @override
  String get pipelineRun => 'Run';

  @override
  String get pipelineRunCopies => 'Copies';

  @override
  String get pipelineRunStart => 'Start';

  @override
  String get pipelineRunStarted => 'Run started';

  @override
  String get pipelineRunAnyway => 'Run anyway';

  @override
  String pipelineRunMaxCopies(int max) {
    return 'This server allows $max at most.';
  }

  @override
  String get pipelineEligibilityOk => 'Ready to run.';

  @override
  String pipelineEligibilityClassCount(int ok, int total) {
    return '$ok of $total printers ready';
  }

  @override
  String get pipelineEligibilityBlocked =>
      'Nothing can take this run right now.';

  @override
  String get pipelineEligibilityAdvisory => 'Worth a look before you start.';

  @override
  String get pipelineIssuePrinterNotSet =>
      'This pipeline has no target printer.';

  @override
  String get pipelineIssuePrinterNotFound =>
      'The target printer no longer exists.';

  @override
  String get pipelineIssuePrinterDisabled =>
      'The target printer is switched off in bambuddy.';

  @override
  String get pipelineIssuePrinterOffline => 'The target printer is offline.';

  @override
  String get pipelineIssueFilamentType => 'Wrong filament type loaded.';

  @override
  String get pipelineIssueFilamentColor =>
      'The loaded filament is a different colour.';

  @override
  String get pipelineIssueAmsSlotMissing =>
      'The AMS has fewer slots than this pipeline needs.';

  @override
  String get pipelineIssueFilamentUnverified =>
      'This filament preset cannot be checked from here — worth confirming yourself.';

  @override
  String get pipelineIssueNoClassMatches =>
      'No printer of this model is installed.';

  @override
  String get pipelineIssueClassNotSet =>
      'This pipeline has no printer model set.';

  @override
  String pipelineIssueSlot(int n) {
    return 'Slot $n';
  }

  @override
  String pipelineIssueWantedGot(String expected, String actual) {
    return 'wanted $expected, loaded $actual';
  }

  @override
  String pipelineIssueWanted(String expected) {
    return 'wanted $expected';
  }

  @override
  String get pipelineRunsTitle => 'Pipeline runs';

  @override
  String get pipelineRunsEmpty => 'No runs yet';

  @override
  String get pipelineRunsNoneMatch => 'No run matches these filters';

  @override
  String get pipelineRunsFilter => 'Filter runs';

  @override
  String get copiesLess => 'One fewer copy';

  @override
  String get copiesMore => 'One more copy';

  @override
  String get pipelineEligible => 'Ready';

  @override
  String get pipelineIneligible => 'Not ready';

  @override
  String pipelineRunsFilterActive(int count) {
    return 'Filter runs ($count active)';
  }

  @override
  String get pipelineRunsFilterAny => 'Any';

  @override
  String get pipelineRunsFilterStatus => 'Status';

  @override
  String get pipelineRunsFilterStatusHint =>
      'Matches the last status written down, so a run can still answer to the step before the one it is on.';

  @override
  String get pipelineRunsFilterTarget => 'Target';

  @override
  String get pipelineRunsFilterTargetHint =>
      'Where the pipeline points now — re-targeting one moves its whole history.';

  @override
  String get pipelineRunsFilterPipelineHint =>
      'Runs of a deleted pipeline cannot be filtered to.';

  @override
  String get pipelineRunsFilterClear => 'Clear filters';

  @override
  String get pipelineRunsLoadMore => 'Load more';

  @override
  String pipelineRunsShowingAll(int count) {
    return 'All $count shown';
  }

  @override
  String get pipelineRunsDone => 'Done';

  @override
  String get pipelineRunsClear => 'Clear finished';

  @override
  String pipelineRunsCleared(int count) {
    return '$count removed';
  }

  @override
  String get pipelineRunsClearConfirm =>
      'Remove every finished run from this list?';

  @override
  String pipelineRunCopiesProgress(int done, int total) {
    return '$done of $total copies';
  }

  @override
  String get pipelineRunCancel => 'Cancel run';

  @override
  String get pipelineRunCancelConfirm =>
      'Cancel this run? Copies not yet sent are dropped; anything already printing has to be stopped on the printer itself.';

  @override
  String get pipelineRunCancelled => 'Run cancelled';

  @override
  String get pipelineRunRetry => 'Retry failed';

  @override
  String pipelineRunRetryStarted(int count) {
    return 'Retrying $count copies';
  }

  @override
  String get pipelineRunOverridden => 'Started past a failed check';

  @override
  String get pipelineRunDeletedPipeline => 'Deleted pipeline';

  @override
  String pipelineRunSource(String name) {
    return 'From $name';
  }

  @override
  String pipelineRunRetryOf(int id) {
    return 'Retry of run #$id';
  }

  @override
  String pipelineRunOnPrinter(String printer) {
    return 'On $printer';
  }

  @override
  String pipelineRunOnClass(String model) {
    return 'On any $model';
  }

  @override
  String get pipelineStatusQueued => 'Queued';

  @override
  String get pipelineStatusSlicing => 'Slicing';

  @override
  String get pipelineStatusDispatching => 'Dispatching';

  @override
  String get pipelineStatusInProgress => 'Printing';

  @override
  String get pipelineStatusCompleted => 'Completed';

  @override
  String get pipelineStatusFailed => 'Failed';

  @override
  String get pipelineStatusPartial => 'Partly failed';

  @override
  String get pipelineStatusCancelled => 'Cancelled';

  @override
  String get pipelineStatusUnknown => 'Unknown';

  @override
  String pipelineJobCopy(int n) {
    return 'Copy $n';
  }

  @override
  String get pipelineJobPending => 'Pending';

  @override
  String get pipelineJobAwaitingPrinter => 'Waiting for a printer';

  @override
  String get pipelineJobQueued => 'Queued';

  @override
  String get pipelineJobPrinting => 'Printing';

  @override
  String get pipelineJobCompleted => 'Done';

  @override
  String get pipelineJobFailed => 'Failed';

  @override
  String get pipelineJobCancelled => 'Cancelled';

  @override
  String get pipelineJobUnknown => 'Unknown';

  @override
  String get queueFilamentMapping => 'Filament mapping';

  @override
  String get mappingNoSlots => 'No filament information for this file.';

  @override
  String mappingNoAms(String printer) {
    return 'No AMS filaments loaded on $printer.';
  }

  @override
  String get mappingPickTray => 'Select AMS slot';

  @override
  String get mappingExternalSpool => 'External spool';

  @override
  String get mappingSaved => 'Filament mapping saved';

  @override
  String get mappingStatusReady => 'Ready';

  @override
  String get mappingStatusColorMismatch => 'Color mismatch';

  @override
  String get mappingStatusTypeNotFound => 'Type not found';

  @override
  String get mappingTapToChange => 'Tap a filament to change its slot';

  @override
  String get mappingExactColor => 'Exact color match';

  @override
  String mappingSameTypeOtherColor(String required, String loaded) {
    return 'Same type, different color: needs $required, slot has $loaded';
  }

  @override
  String get mappingTypeNotLoaded => 'Filament type not loaded';

  @override
  String get mappingManual => 'Picked by hand';

  @override
  String mappingRequired(String name, String color) {
    return 'Required: $name, $color';
  }

  @override
  String get mappingUseSlicer => 'Slicer mapping';

  @override
  String get mappingUseSlicerHint =>
      'Pick every slot from the AMS mapping the slicer saved with this print, instead of matching by type and color.';

  @override
  String get mappingReRead => 'Re-read';

  @override
  String mappingFtsSameInlet(String inlet) {
    return 'All filaments for this print are on Filament Track Switch IN-$inlet. Switching between filaments on the same inlet is slower — move one to an AMS on the other inlet to speed it up.';
  }

  @override
  String get mappingRackPosition => 'Rack position';

  @override
  String get mappingRackPositionHint =>
      'Which nozzle on the rack prints this filament. Positions are numbered as on the printer.';

  @override
  String mappingRackNeeds(String nozzle) {
    return 'This filament needs a $nozzle nozzle.';
  }

  @override
  String get mappingRackEmptyPosition => 'This rack position is empty';

  @override
  String mappingRackWrongNozzle(String has, String needs) {
    return 'Holds a $has nozzle; this filament needs $needs';
  }

  @override
  String mappingRackSlot(int position) {
    return 'R$position';
  }

  @override
  String get colorFamilyRed => 'Red';

  @override
  String get colorFamilyOrange => 'Orange';

  @override
  String get colorFamilyYellow => 'Yellow';

  @override
  String get colorFamilyGreen => 'Green';

  @override
  String get colorFamilyCyan => 'Cyan';

  @override
  String get colorFamilyBlue => 'Blue';

  @override
  String get colorFamilyPurple => 'Purple';

  @override
  String get colorFamilyPink => 'Pink';

  @override
  String get colorFamilyBrown => 'Brown';

  @override
  String get colorFamilyWhite => 'White';

  @override
  String get colorFamilyLightGray => 'Light gray';

  @override
  String get colorFamilyGray => 'Gray';

  @override
  String get colorFamilyDarkGray => 'Dark gray';

  @override
  String get colorFamilyBlack => 'Black';

  @override
  String get colorFamilyClear => 'Clear';

  @override
  String get colorFamilyUnknown => 'Unknown';

  @override
  String get plateClearTitle => 'Is the plate clear?';

  @override
  String get plateClearBody =>
      'Make sure the build plate is empty before starting this print.';

  @override
  String get plateClearConfirm => 'Plate is clear';

  @override
  String get plateClearAction => 'Mark plate as cleared';

  @override
  String get plateClearBadge => 'Plate not cleared';

  @override
  String get plateClearedSnack => 'Plate marked as cleared';

  @override
  String get plateClearNeedsOnline =>
      'This server releases the plate only while the printer is connected. Update the server to do it on a printer that is switched off.';

  @override
  String get pfmTitle => 'File Manager';

  @override
  String get pfmTooltip => 'Files on printer';

  @override
  String pfmStorageUsed(String size) {
    return 'Used: $size';
  }

  @override
  String get pfmTabRoot => 'Root';

  @override
  String get pfmTabCache => 'Cache';

  @override
  String get pfmTabModels => 'Models';

  @override
  String get pfmTabTimelapse => 'Timelapse';

  @override
  String get pfmSearchHint => 'Filter files…';

  @override
  String get pfmSortTooltip => 'Sort';

  @override
  String get pfmRefreshTooltip => 'Refresh';

  @override
  String get pfmSortNameAsc => 'Name (A–Z)';

  @override
  String get pfmSortNameDesc => 'Name (Z–A)';

  @override
  String get pfmSortSizeLargest => 'Size (largest)';

  @override
  String get pfmSortSizeSmallest => 'Size (smallest)';

  @override
  String get pfmSortDateNewest => 'Date (newest)';

  @override
  String get pfmSortDateOldest => 'Date (oldest)';

  @override
  String get pfmUp => 'Up one folder';

  @override
  String get pfmSelectAll => 'Select all';

  @override
  String get pfmDeselectAll => 'Deselect all';

  @override
  String pfmSelected(int count) {
    return '$count selected';
  }

  @override
  String get pfmEmpty => 'This folder is empty';

  @override
  String get pfmNoMatches => 'No files match your filter';

  @override
  String get pfmPrinterUnavailable =>
      'The printer did not answer, so its files could not be listed';

  @override
  String get pfmDownloadTooLarge =>
      'The selection is too large for the server to bundle';

  @override
  String get pfmDownloadNoServerSpace =>
      'The server has no room to prepare this download';

  @override
  String get pfmDownloadTookTooLong =>
      'Preparing the download took too long and the server gave up';

  @override
  String get pfmPreparingOnServer => 'Preparing on the server…';

  @override
  String get pfmDownloading => 'Downloading…';

  @override
  String get pfmDownloadCancelled => 'Download cancelled';

  @override
  String get pfmDownloadPrepareFailed =>
      'The server could not prepare this download';

  @override
  String pfmDownloadPartial(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files',
      one: 'one file',
    );
    return 'Left out $_temp0 that could not be read from the printer';
  }

  @override
  String get pfmDownloadSaved => 'File saved';

  @override
  String get pfmDownloadNotSaved =>
      'The file could not be saved where you chose';

  @override
  String get pfmDownload => 'Download';

  @override
  String get pfmDelete => 'Delete';

  @override
  String get pfmDeleteConfirmTitle => 'Delete files?';

  @override
  String pfmDeleteConfirmBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'files',
      one: 'file',
    );
    return 'Permanently delete $count $_temp0 from the printer? This cannot be undone.';
  }

  @override
  String pfmDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'files',
      one: 'file',
    );
    return 'Deleted $count $_temp0';
  }

  @override
  String get wearConnectionFailed => 'Connection failed';

  @override
  String get wearNoPrinters => 'No printers';

  @override
  String get wearPrinterUnavailable => 'Printer unavailable';

  @override
  String get wearWaitingForState => 'Waiting for current state';

  @override
  String get wearNoActions => 'No actions available';

  @override
  String get wearClearPlate => 'Clear plate';

  @override
  String get wearPlateCleared => 'Plate cleared';

  @override
  String get wearPlateNeedsOnline => 'This server needs the printer online';

  @override
  String get wearStarted => 'Started';

  @override
  String get wearNothingQueuedHere => 'Nothing queued for this printer';

  @override
  String get wearPhoneUnreachable => 'Phone unreachable';

  @override
  String get wearPhoneNoResponse => 'Phone did not respond';

  @override
  String get wearConfirm => 'Confirm';

  @override
  String get wearAuthKey => 'Key';

  @override
  String get wearAuthLogin => 'Login';

  @override
  String get wearSetupPhoneTitle => 'Set up from your phone';

  @override
  String get wearSetupPhoneBody =>
      'Open Bambuddy on your paired phone — the watch takes the server and sign-in from it.';

  @override
  String get wearSetupPhoneCheck => 'Check again';

  @override
  String get wearSetupPhoneEmpty => 'Nothing from the phone yet.';

  @override
  String get wearPhoneAppMissing => 'Not on your phone yet?';

  @override
  String get wearPhoneAppInstall => 'Install on phone';

  @override
  String get wearPhoneAppOpened => 'Continue on your phone';

  @override
  String get wearPhoneAppOpenFailed => 'Couldn\'t reach the phone.';

  @override
  String get wearSetupDemo => 'Demo';

  @override
  String get wearSettingsTitle => 'Settings';

  @override
  String get wearFromPhone => 'From your phone';

  @override
  String get wearFromPhoneUse => 'Use this server';

  @override
  String get wearFromPhoneLater => 'Not now';

  @override
  String get wearAuthNone => 'No sign-in';

  @override
  String get wearFromPhoneWaiting => 'The phone offers a different server.';

  @override
  String get wearCurrentServer => 'Current server';

  @override
  String get wearOk => 'OK';

  @override
  String get commonOn => 'On';

  @override
  String get commonOff => 'Off';

  @override
  String get commonAuto => 'Auto';

  @override
  String get queueEdit => 'Edit';

  @override
  String get queueEditTitle => 'Edit Queue Item';

  @override
  String get queueEditSave => 'Save';

  @override
  String get queueEditSaved => 'Queue item updated';

  @override
  String get queueCreateTitle => 'Print';

  @override
  String get queueCreateSubmit => 'Print';

  @override
  String get queueCreateAdded => 'Added to queue';

  @override
  String get queueEditPrintJob => 'Print Job';

  @override
  String get queueEditTarget => 'Target';

  @override
  String get queueEditSpecificPrinter => 'Specific Printer';

  @override
  String get queueEditPrinter => 'Printer';

  @override
  String queueEditAnyModel(String model) {
    return 'Any $model';
  }

  @override
  String get queueEditAnyModelGeneric => 'Any Model';

  @override
  String get queueEditTargetModel => 'Model';

  @override
  String get queueEditTargetLocation => 'Location';

  @override
  String get queueEditAnyLocation => 'Any location';

  @override
  String get queueEditMappingNeedsPrinter =>
      'Select a printer to map filaments';

  @override
  String queueEditMappingSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'slots',
      one: 'slot',
    );
    return '$count $_temp0 mapped';
  }

  @override
  String get queueEditMappingAuto => 'Auto (no manual mapping)';

  @override
  String get queueEditPlate => 'Plate';

  @override
  String queueEditPlateSelected(int plate) {
    return 'Plate $plate';
  }

  @override
  String queueEditPlateNamed(int plate, String name) {
    return 'Plate $plate · $name';
  }

  @override
  String queueEditPlateFixed(int plate) {
    return 'This job prints plate $plate';
  }

  @override
  String get queuePlatePickTitle => 'Which plate?';

  @override
  String queuePlateObjects(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count objects',
      one: '1 object',
      zero: 'No objects',
    );
    return '$_temp0';
  }

  @override
  String get queueEditPrintOptions => 'Print Options';

  @override
  String get queueOptBedLevelling => 'Bed Levelling';

  @override
  String get queueOptBedLevellingDesc => 'Auto-level bed before print';

  @override
  String get queueOptFlowCali => 'Flow Calibration';

  @override
  String get queueOptFlowCaliDesc => 'Calibrate extrusion flow';

  @override
  String get queueOptVibrationCali => 'Vibration Calibration';

  @override
  String get queueOptVibrationCaliDesc => 'Reduce ringing artifacts';

  @override
  String get queueOptLayerInspect => 'First Layer Inspection';

  @override
  String get queueOptLayerInspectDesc => 'AI inspection of first layer';

  @override
  String get queueOptTimelapse => 'Timelapse';

  @override
  String get queueOptTimelapseDesc => 'Record timelapse video';

  @override
  String get queueOptNozzleOffset => 'Nozzle Offset Calibration';

  @override
  String get queueOptNozzleOffsetDesc =>
      'Calibrate nozzle offsets between extruders';

  @override
  String get queueEditPreheat => 'Preheat & Heat Soak';

  @override
  String get queueEditPreheatDesc =>
      'Heat the bed and chamber before this print starts. Defaults to the global Settings → Workflow toggle.';

  @override
  String get queuePreheatInherit => 'Inherit';

  @override
  String get queueEditChamberTarget =>
      'Chamber target override (°C, blank = filament default)';

  @override
  String queueEditChamberTargetRange(int max) {
    return '0–$max °C';
  }

  @override
  String get queueEditWhenToPrint => 'When to print';

  @override
  String get queueScheduleAsap => 'ASAP';

  @override
  String get queueScheduleQueue => 'Queue';

  @override
  String get queueScheduleSchedule => 'Schedule';

  @override
  String get queueEditPickTime => 'Pick date & time';

  @override
  String get queueEditRequireManualStart => 'Require manual start';

  @override
  String get queueBadgeStaged => 'Staged';

  @override
  String get queueBadgeAwaitingReview => 'Waiting for review';

  @override
  String get queueAwaitingReviewRefused =>
      'This job waits for review: someone who manages the queue has to start it.';

  @override
  String get queueEditAwaitingReviewNote =>
      'Your print waits for review: it starts once someone who manages the queue starts it.';

  @override
  String get queueEditRequirePrevious =>
      'Only start if previous print succeeded';

  @override
  String get queueEditPowerOff => 'Power off printer when done';

  @override
  String get queueEditGcodeInjection => 'Inject auto-print G-code';

  @override
  String queueEditGcodeInjectionNoSnippet(String model) {
    return 'No G-code snippet for $model — nothing will be injected.';
  }

  @override
  String get queueEditNoModel => 'Select a target model';

  @override
  String get queueEditNoPrinter => 'Select a printer';

  @override
  String get queueEditFilamentOverride => 'Filament Override';

  @override
  String get queueEditFilamentOverrideDesc =>
      'Optionally override filaments for model-based assignment. The scheduler matches against your selected filaments instead of the original 3MF values.';

  @override
  String get queueEditNoFilamentReqs =>
      'No filament requirements for this job.';

  @override
  String get queueEditOriginal => 'Original';

  @override
  String queueEditSlotLabel(String slot, String type) {
    return 'Slot $slot · $type';
  }

  @override
  String get queueEditForceColorMatch => 'Force color match';

  @override
  String get queueEditRackPickStale =>
      'The chosen position no longer fits this filament — pick another, or the print is refused at start.';

  @override
  String queueEditRackNoFit(String nozzle) {
    return 'No rack position holds a $nozzle nozzle — fit one, or the printer decides for itself.';
  }

  @override
  String get nozzleFlowStandard => 'Standard';

  @override
  String get nozzleFlowHigh => 'High flow';

  @override
  String get bugReportMenu => 'Report a bug or an idea';

  @override
  String get bugReportTitle => 'Report a bug or an idea';

  @override
  String get bugReportLogScreens => 'Screens you open and buttons you press';

  @override
  String get bugReportLogRequests => 'Requests to the server and its answers';

  @override
  String get bugReportLogService =>
      'The live view, and which notifications the background service posted or skipped';

  @override
  String get bugReportLogErrors =>
      'Errors and crashes, including the ones you never see';

  @override
  String get bugReportLogSetup =>
      'App and server version, your phone, your language';

  @override
  String get bugReportLogNoKey => 'Your API key or password';

  @override
  String get bugReportLogNoTyping => 'The text you type';

  @override
  String get bugReportLogNoAddress =>
      'Your server address — only http or https, name or IP, and the port';

  @override
  String get bugReportLogNoData =>
      'Printer serial numbers, or the names of your files, models and spools';

  @override
  String get bugReportRequestNoData =>
      'Nothing about your printers or your phone';

  @override
  String get usersTitle => 'Users';

  @override
  String get usersEmpty => 'No accounts on this server.';

  @override
  String get usersYou => 'you';

  @override
  String get usersRoleAdmin => 'Admin';

  @override
  String get usersRoleUser => 'User';

  @override
  String get usersInactive => 'Inactive';

  @override
  String get usersEmailLabel => 'E-mail';

  @override
  String get usersEmailNone => 'none';

  @override
  String get usersGroupsLabel => 'Groups';

  @override
  String get usersNoGroups => 'none';

  @override
  String get usersPermissionsLabel => 'Permissions';

  @override
  String usersPermissionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count permissions',
      one: '1 permission',
      zero: 'none',
    );
    return '$_temp0';
  }

  @override
  String get usersPermissionsUnknown => 'not reported by the server';

  @override
  String get usersAuthSourceLabel => 'Sign-in';

  @override
  String get usersAuthSourceLocal => 'Local account';

  @override
  String get usersCreatedLabel => 'Created';

  @override
  String get usersOwnedTitle => 'CREATED BY THIS ACCOUNT';

  @override
  String get usersOwnedArchives => 'Prints';

  @override
  String get usersOwnedQueue => 'Queue';

  @override
  String get usersOwnedLibrary => 'Files';

  @override
  String get usersOwnedFailed => 'Could not read what this account owns.';

  @override
  String get usersCreate => 'Add account';

  @override
  String get usersCreateTitle => 'New account';

  @override
  String get usersEdit => 'Edit';

  @override
  String get usersEditTitle => 'Edit account';

  @override
  String get usersDelete => 'Delete';

  @override
  String get usersSave => 'Save';

  @override
  String get usersSaved => 'Account saved';

  @override
  String get usersSaveFailed => 'The account could not be saved.';

  @override
  String get usersDeleted => 'Account deleted';

  @override
  String get usersFieldUsername => 'Username';

  @override
  String get usersFieldEmail => 'E-mail (optional)';

  @override
  String get usersFieldEmailRequired => 'E-mail';

  @override
  String get usersFieldPassword => 'Password';

  @override
  String get usersFieldNewPassword => 'New password';

  @override
  String get usersFieldConfirmPassword => 'Repeat the password';

  @override
  String get usersFieldActive => 'Active';

  @override
  String get usersFieldGroups => 'Groups';

  @override
  String get usersGroupSystem => '(built-in)';

  @override
  String get usersFieldRequired => 'Fill this in';

  @override
  String get usersPasswordsDoNotMatch => 'The two passwords are different.';

  @override
  String get usersGroupsAdminHint =>
      'Membership of Administrators is what makes an account an admin.';

  @override
  String get usersActiveHint => 'An inactive account cannot sign in.';

  @override
  String get usersEmailAdvancedHint =>
      'This server mails the password, so it needs an address.';

  @override
  String get usersPasswordMailed =>
      'The server picks the password itself and mails it to this address. Nobody, including you, gets to see it.';

  @override
  String get usersNoSmtpWarning =>
      'No mail server is configured, so that message will not arrive — the account would be created with a password nobody knows.';

  @override
  String get usersLdapPasswordNote =>
      'This account signs in through the directory (LDAP). Its password lives there and cannot be set from here.';

  @override
  String get usersPasswordKeepHint =>
      'Leave empty to keep the current password.';

  @override
  String get usersPasswordRulesHint =>
      'At least 8 characters, with an upper and lower case letter, a digit and a symbol.';

  @override
  String get usersPasswordTooShort => 'At least 8 characters.';

  @override
  String get usersPasswordNoUppercase => 'Add an upper case letter.';

  @override
  String get usersPasswordNoLowercase => 'Add a lower case letter.';

  @override
  String get usersPasswordNoDigit => 'Add a digit.';

  @override
  String get usersPasswordNoSpecial => 'Add a symbol.';

  @override
  String usersDeleteTitle(String username) {
    return 'Delete $username?';
  }

  @override
  String get usersDeleteBody =>
      'The account, its API keys and its sign-in state are removed. This cannot be undone.';

  @override
  String usersDeleteOwnsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'This account created $count items',
      one: 'This account created 1 item',
    );
    return '$_temp0';
  }

  @override
  String get usersDeleteItemsToo => 'Delete them too';

  @override
  String get usersDeleteItemsTooHint =>
      'Their prints, queue items and files are deleted with the account.';

  @override
  String get usersDeleteItemsKeepHint =>
      'Their prints, queue items and files stay, with no owner.';

  @override
  String get usersDeleteConfirm => 'Delete';

  @override
  String get usersErrLastAdmin =>
      'This is the last admin — the server keeps one.';

  @override
  String get usersErrLastAdminDelete =>
      'The last admin cannot be deleted — the server would be left with nobody who can manage it.';

  @override
  String get usersErrLastAdminDeactivate =>
      'The last admin cannot be deactivated — the server would be left with nobody who can manage it.';

  @override
  String get usersErrLastAdminRole =>
      'The last admin cannot be demoted — the server would be left with nobody who can manage it.';

  @override
  String get usersErrSelfDelete =>
      'You cannot delete the account you are signed in with.';

  @override
  String get usersErrUsernameTaken => 'That username is taken.';

  @override
  String get usersErrEmailTaken => 'That e-mail is already on another account.';

  @override
  String get usersErrLdapPassword =>
      'The password of a directory (LDAP) account cannot be set here.';

  @override
  String get usersErrEmailRequired =>
      'This server needs an e-mail address for a new account.';

  @override
  String get usersErrPasswordRequired =>
      'This server needs a password for a new account.';

  @override
  String get usersErrGroupsInvalid =>
      'One of the groups no longer exists — reopen the form.';

  @override
  String get groupsTitle => 'Groups';

  @override
  String get groupsEmpty => 'No groups on this server.';

  @override
  String get groupsNoDescription => 'No description';

  @override
  String get groupsSystemPill => 'Built-in';

  @override
  String get groupsSystemNote =>
      'A built-in group cannot be renamed and what it grants is fixed — only who is in it can change.';

  @override
  String groupsMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count accounts',
      one: '1 account',
      zero: 'no accounts',
    );
    return '$_temp0';
  }

  @override
  String groupsPermissionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count permissions',
      one: '1 permission',
      zero: 'no permissions',
    );
    return '$_temp0';
  }

  @override
  String get groupsMembersHeader => 'MEMBERS';

  @override
  String get groupsNoMembers => 'Nobody is in this group.';

  @override
  String get groupsAddMember => 'Add member';

  @override
  String groupsAddMemberTitle(String group) {
    return 'Add to $group';
  }

  @override
  String get groupsEveryoneIsIn => 'Every account is already in this group.';

  @override
  String get groupsRemoveMember => 'Remove';

  @override
  String groupsRemoveMemberQuestion(String username, String group) {
    return 'Remove $username from $group?';
  }

  @override
  String get groupsRemoveMemberBody =>
      'The account stays, and loses what this group granted it.';

  @override
  String get groupsCreate => 'New group';

  @override
  String get groupsCreateTitle => 'New group';

  @override
  String get groupsEditTitle => 'Edit group';

  @override
  String get groupsDelete => 'Delete group';

  @override
  String get groupsSaved => 'Group saved';

  @override
  String get groupsDeleted => 'Group deleted';

  @override
  String groupsDeleteQuestion(String group) {
    return 'Delete $group?';
  }

  @override
  String get groupsDeleteBody => 'The permissions it grants disappear with it.';

  @override
  String groupsDeleteBodyWithMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count accounts are in it and stay — they just lose what this group granted.',
      one:
          '1 account is in it and stays — it just loses what this group granted.',
    );
    return '$_temp0';
  }

  @override
  String get groupsFieldName => 'Name';

  @override
  String get groupsFieldDescription => 'What it is for';

  @override
  String get groupsSystemFormNote =>
      'A built-in group: its name and permissions are fixed by the server. Only the description can be changed here.';

  @override
  String get groupsPermissionsHeader => 'PERMISSIONS';

  @override
  String groupsPermissionsSelected(int count) {
    return '$count selected';
  }

  @override
  String get groupsAdvancedPermissions => 'Server administration';

  @override
  String get groupsAdvancedHint =>
      'Users, API keys, settings, backups — everything the app itself has no screen for.';

  @override
  String get serverSettingsMenu => 'Server settings';

  @override
  String get serverSettingsTitle => 'Server settings';

  @override
  String get serverSettingsQueueSubtitle =>
      'Scheduling, preheat, holding a bed warm between prints, and asking how prints came out';

  @override
  String get serverSettingsMaintenanceSubtitle =>
      'Task types and per-printer intervals';

  @override
  String get serverSettingsAdminSubtitle => 'Accounts, groups and API keys';

  @override
  String get serverSettingsCloudSubtitle =>
      'The Bambu account the server downloads with';

  @override
  String get queueSettingsTitle => 'Queue and preheat';

  @override
  String get queueSettingsReadOnlyApiKey =>
      'An API key can never write server settings. Sign in with an account to change these.';

  @override
  String get queueSettingsReadOnlyPermission =>
      'Your account may read these settings but not change them.';

  @override
  String get queueSettingsUnavailable =>
      'This server reports none of these settings. It is either older than they are, or they could not be read — pull down to try again.';

  @override
  String get queueSettingsQueueHeader => 'Queue';

  @override
  String get queueSettingsPlateClearTitle => 'Confirm the plate is clear';

  @override
  String get queueSettingsPlateClearDesc =>
      'After a print the printer waits for someone to confirm the plate is empty.';

  @override
  String get queueSettingsShortestFirstTitle => 'Shortest job first';

  @override
  String get queueSettingsShortestFirstDesc =>
      'Take the shortest waiting job rather than the one that has waited longest.';

  @override
  String queueSettingsMaxUploads(int count) {
    return 'Files uploaded at the same time: $count';
  }

  @override
  String get queueSettingsPreheatHeader => 'Preheat';

  @override
  String get queueSettingsPreheatTitle => 'Preheat before a job';

  @override
  String get queueSettingsPreheatDesc =>
      'Warms the chamber before the file is sent. A single queued job can overrule it.';

  @override
  String queueSettingsPreheatMaxWait(String duration) {
    return 'Chamber wait limit: $duration';
  }

  @override
  String queueSettingsPreheatSoak(String duration) {
    return 'Soak after reaching temperature: $duration';
  }

  @override
  String get queueSettingsNoSoak => 'no soak';

  @override
  String get queueSettingsPreheatOffNote =>
      'Preheat is off, so the settings below change nothing.';

  @override
  String get queueSettingsKeepWarmHeader => 'Keep warm';

  @override
  String get queueSettingsKeepWarmTitle => 'Hold the bed warm between prints';

  @override
  String get queueSettingsKeepWarmDesc =>
      'Until someone takes the finished print off, the bed stays hot — so the next chamber-heated job does not start from cold. Skipped for PLA and PETG.';

  @override
  String queueSettingsKeepWarmTemp(int temp) {
    return 'Bed temperature used to heat the chamber: $temp °C';
  }

  @override
  String queueSettingsKeepWarmMax(String duration) {
    return 'Longest the bed is held: $duration';
  }

  @override
  String get queueSettingsMaxUploadsDesc =>
      'Before a queued job starts, its file is sent to the printer over FTP, which can take minutes. This is how many of those transfers run at once — it only does anything with several printers.';

  @override
  String get queueSettingsPreheatMaxWaitDesc =>
      'An X1C or P2S has no chamber heater — the chamber warms from the bed, which can take 15–30 minutes. After this the queue stops waiting and moves on to the soak.';

  @override
  String get queueSettingsPreheatSoakDesc =>
      'Extra time at temperature after the chamber reaches it, or after the wait above runs out. Zero skips it.';

  @override
  String get queueSettingsKeepWarmTempDesc =>
      '90 sustains chamber warmth on an enclosed printer and triggers add-on chamber heaters, which usually switch on at bed 80. A higher bed temperature from the file always wins.';

  @override
  String get queueSettingsKeepWarmMaxDesc =>
      'Set it to how long you realistically take to reach the printer. Too short only costs the next print a soak from cold; without a limit an uncleared plate would keep the bed hot indefinitely.';

  @override
  String get queueSettingsKeepWarmOffNote =>
      'Keep-warm is off. The bed temperature above still applies to preheat.';

  @override
  String get adminTitle => 'Administration';

  @override
  String adminSignedInAs(String username) {
    return 'Signed in as $username';
  }

  @override
  String get adminUsersSubtitle =>
      'Who has an account, and what each of them may do';

  @override
  String get adminGroupsSubtitle => 'Permission sets and who holds them';

  @override
  String get adminApiKeysSubtitle =>
      'Credentials for everything that is not this app';

  @override
  String get apiKeysTitle => 'API keys';

  @override
  String get apiKeysEmpty => 'No keys have been issued.';

  @override
  String get apiKeysCreate => 'New key';

  @override
  String get apiKeysCreateTitle => 'New API key';

  @override
  String get apiKeysEditTitle => 'Edit key';

  @override
  String get apiKeysSaved => 'Key saved';

  @override
  String get apiKeysRevoke => 'Revoke';

  @override
  String get apiKeysRevoked => 'Key revoked';

  @override
  String apiKeysRevokeQuestion(String name) {
    return 'Revoke $name?';
  }

  @override
  String get apiKeysRevokeBody =>
      'Whatever uses this key stops working at once. This cannot be undone — a new key would have to be issued.';

  @override
  String apiKeysLastUsed(String date) {
    return 'last used $date';
  }

  @override
  String get apiKeysNeverUsed => 'never used';

  @override
  String get apiKeysDisabled => 'Switched off';

  @override
  String get apiKeysExpired => 'Expired';

  @override
  String apiKeysExpiresOn(String date) {
    return 'until $date';
  }

  @override
  String apiKeysPrinterLimited(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count printers',
      one: '1 printer',
    );
    return '$_temp0';
  }

  @override
  String get apiKeysLegacy => 'No owner';

  @override
  String get apiKeysFieldName => 'Name';

  @override
  String get apiKeysFieldNameHint =>
      'What holds this key — \"Home Assistant\", \"SpoolBuddy\".';

  @override
  String get apiKeysFieldEnabled => 'Active';

  @override
  String get apiKeysFieldEnabledHint =>
      'Switching it off stops the key working without deleting it.';

  @override
  String get apiKeysScopesHeader => 'WHAT IT MAY DO';

  @override
  String get apiKeysScopesHint =>
      'A key can never manage accounts, groups, keys or settings — the server refuses those to every key.';

  @override
  String get apiKeysPrintersHeader => 'PRINTERS';

  @override
  String get apiKeysAllPrinters => 'All printers';

  @override
  String get apiKeysAllPrintersHint =>
      'Off: pick which printers this key may touch.';

  @override
  String get apiKeysExpiryHeader => 'EXPIRY';

  @override
  String get apiKeysNoExpiry => 'Does not expire';

  @override
  String get apiKeysExpiryHint =>
      'Tap to pick a date after which the key stops working.';

  @override
  String get apiKeysExpiryClear => 'No expiry';

  @override
  String get apiKeysCreatedTitle => 'Key created';

  @override
  String get apiKeysCreatedWarning =>
      'Copy it now. The server keeps only a hash — this is the last time it can be shown.';

  @override
  String get apiKeysCopy => 'Copy';

  @override
  String get apiKeysCopied => 'Key copied';

  @override
  String get apiKeysCreatedDone => 'Done';

  @override
  String get apiKeyScopeRead => 'Read status';

  @override
  String get apiKeyScopeReadHint =>
      'Printers, queue, archive, library, statistics — reading only.';

  @override
  String get apiKeyScopeQueue => 'Queue';

  @override
  String get apiKeyScopeControl => 'Control printers';

  @override
  String get apiKeyScopeControlHint =>
      'Pause, stop, temperatures, AMS, smart plugs.';

  @override
  String get apiKeyScopeLibrary => 'Files';

  @override
  String get apiKeyScopeInventory => 'Filaments';

  @override
  String get apiKeyScopeMaintenance => 'Maintenance';

  @override
  String get apiKeyScopeArchives => 'Archive';

  @override
  String get apiKeyScopeProjects => 'Projects';

  @override
  String get apiKeyScopeCloud => 'Bambu Cloud';

  @override
  String get apiKeyScopeCloudHint =>
      'Reads the cloud on behalf of the account that creates the key. Needs authentication switched on server-side.';

  @override
  String get apiKeyScopeEnergy => 'Energy price';

  @override
  String get apiKeyScopeEnergyHint =>
      'The one settings value a key may write — for a dynamic tariff.';

  @override
  String get apiKeyScopeNotifications => 'Send notifications';

  @override
  String get apiKeyScopeNotificationsHint =>
      'Lets another app post a message to the notification channels that accept messages from connected apps. The key\'s owner also needs permission to manage notifications.';

  @override
  String get printLogTitle => 'Print log';

  @override
  String get printLogSearchHint => 'Search runs';

  @override
  String get printLogEmpty => 'No runs recorded yet';

  @override
  String get printLogNoMatches => 'No runs match your filters';

  @override
  String get printLogLoadFailed => 'Could not load the print log';

  @override
  String get printLogFilters => 'Filters';

  @override
  String get printLogFilterPrinter => 'Printer';

  @override
  String get printLogFilterUser => 'User';

  @override
  String get printLogFilterStatus => 'Status';

  @override
  String get printLogFilterDates => 'Date range';

  @override
  String get printLogAnyPrinter => 'Any printer';

  @override
  String get printLogAnyUser => 'Anyone';

  @override
  String get printLogAnyStatus => 'Any status';

  @override
  String get printLogNoUser => 'No user';

  @override
  String get printLogOrphan => 'Archive deleted';

  @override
  String printLogShowing(int loaded, int total) {
    return '$loaded of $total';
  }

  @override
  String get printLogLoadMore => 'Load more';

  @override
  String get printLogSort => 'Sort by';

  @override
  String get printLogSortDate => 'Date';

  @override
  String get printLogSortName => 'Name';

  @override
  String get printLogSortPrinter => 'Printer';

  @override
  String get printLogSortUser => 'User';

  @override
  String get printLogSortStatus => 'Status';

  @override
  String get printLogSortDuration => 'Duration';

  @override
  String get printLogSortFilament => 'Filament used';

  @override
  String get printLogSortCost => 'Cost';

  @override
  String get printLogSortEnergy => 'Energy';

  @override
  String get printLogSortDirection => 'Direction';

  @override
  String get printLogSortDescending => 'Descending';

  @override
  String get printLogSortAscending => 'Ascending';

  @override
  String get printLogStatusCompleted => 'Completed';

  @override
  String get printLogStatusFailed => 'Failed';

  @override
  String get printLogStatusStopped => 'Stopped';

  @override
  String get printLogStatusCancelled => 'Cancelled';

  @override
  String get printLogStatusSkipped => 'Skipped';

  @override
  String get printLogStatusAborted => 'Aborted';

  @override
  String printLogEnergy(String value) {
    return '$value kWh';
  }

  @override
  String get printLogClassifyTitle => 'Classify this run';

  @override
  String get printLogDetailStarted => 'Started';

  @override
  String get printLogDetailFinished => 'Finished';

  @override
  String get printLogDetailDuration => 'Duration';

  @override
  String get printLogDetailFilament => 'Filament';

  @override
  String get printLogDetailCost => 'Cost';

  @override
  String get printLogDetailEnergy => 'Energy';

  @override
  String get printLogFailureCause => 'Failure cause';

  @override
  String get printLogNoClassification => 'Not classified';

  @override
  String get printLogStatusLabel => 'Status';

  @override
  String get printLogCountsAsFailure =>
      'Counted as a failure — this run and its cause show up in failure analysis.';

  @override
  String get printLogNotCountedAsFailure =>
      'Not counted as a failure, so the cause stays out of failure analysis.';

  @override
  String printLogStatusOneWay(String status) {
    return 'This server cannot write “$status” back. Change it and it is gone for good.';
  }

  @override
  String get printLogSave => 'Save';

  @override
  String get printLogSaveFailed => 'Could not save the classification';

  @override
  String get printLogDelete => 'Delete run';

  @override
  String get printLogDeleteTitle => 'Delete this run?';

  @override
  String get printLogDeleteBody =>
      'It leaves the log, and its filament, cost and time leave the statistics. The archive it points at stays.';

  @override
  String get printLogDeleteFailed => 'Could not delete the run';

  @override
  String get printLogClear => 'Clear print log';

  @override
  String get printLogClearTitle => 'Clear the whole print log?';

  @override
  String printLogClearBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'All $count runs go',
      one: 'The one run in the log goes',
    );
    return '$_temp0 — everyone\'s, not only yours — and their filament, cost and time leave the statistics. Archives and the queue are untouched. This cannot be undone.';
  }

  @override
  String get printLogClearBodyFiltered =>
      'Every run in the log goes — everyone\'s, not only yours, and the filter you have on does not narrow it — and their filament, cost and time leave the statistics. Archives and the queue are untouched. This cannot be undone.';

  @override
  String printLogCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count runs deleted',
      one: '$count run deleted',
    );
    return '$_temp0';
  }

  @override
  String get printLogClearFailed => 'Could not clear the print log';

  @override
  String get failureReasonAdhesion => 'Adhesion failure';

  @override
  String get failureReasonSpaghetti => 'Spaghetti / detached print';

  @override
  String get failureReasonLayerShift => 'Layer shift';

  @override
  String get failureReasonCloggedNozzle => 'Clogged nozzle';

  @override
  String get failureReasonFilamentRunout => 'Filament runout';

  @override
  String get failureReasonWarping => 'Warping';

  @override
  String get failureReasonStringing => 'Stringing';

  @override
  String get failureReasonUnderExtrusion => 'Under-extrusion';

  @override
  String get failureReasonPowerFailure => 'Power failure';

  @override
  String get failureReasonUserCancelled => 'Cancelled by the user';

  @override
  String get failureReasonOther => 'Other';

  @override
  String get failureReasonUnknown => 'Unknown';

  @override
  String get appSettingsMenu => 'App settings';

  @override
  String get appSettingsTitle => 'App settings';

  @override
  String get appearanceTitle => 'Appearance';

  @override
  String get appearanceAccent => 'Accent colour';

  @override
  String get appearanceAccentBambuddy => 'Bambuddy green';

  @override
  String get appearanceAccentSystem => 'System (Material You)';

  @override
  String get appearanceAccentBlue => 'Blue';

  @override
  String get appearanceAccentPurple => 'Purple';

  @override
  String get appearanceAccentOrange => 'Orange';

  @override
  String get appearanceAccentPink => 'Pink';

  @override
  String get appearanceAccentGraphite => 'Graphite';

  @override
  String get appearanceMode => 'Theme';

  @override
  String get appearanceModeSystem => 'System';

  @override
  String get appearanceModeLight => 'Light';

  @override
  String get appearanceModeDark => 'Dark';

  @override
  String get appSettingsPhone => 'Phone';

  @override
  String get appSettingsLabelPrinter => 'Printer';

  @override
  String get watchSettingsTitle => 'Watch';

  @override
  String get watchThemeFromFace => 'Theme from the watch face';

  @override
  String get watchThemeFromFaceDesc =>
      'Wear OS 6 or later. When the face gives no colours, the watch takes the phone\'s theme.';

  @override
  String get watchThemeFromPhone => 'Theme from the phone';

  @override
  String get watchThemeFromPhoneDesc => 'The same accent colour as this app.';

  @override
  String get appSettingsNotificationsSubtitle =>
      'Which events send a notification, and at what thresholds';

  @override
  String get collapsePrinterCardsTitle => 'Collapsed printer cards';

  @override
  String get collapsePrinterCardsDesc =>
      'Cards open showing only the name, status and print progress. Any card can still be expanded.';

  @override
  String get printerCardExpand => 'Expand card';

  @override
  String get printerCardCollapse => 'Collapse card';

  @override
  String get ordersTitle => 'Batch orders';

  @override
  String get ordersEmpty => 'No batch orders with this status.';

  @override
  String get ordersFilterActive => 'Active';

  @override
  String get ordersFilterCompleted => 'Completed';

  @override
  String get ordersFilterCancelled => 'Cancelled';

  @override
  String get ordersFilterAll => 'All';

  @override
  String get ordersStatusActive => 'Active';

  @override
  String get ordersStatusCompleted => 'Completed';

  @override
  String get ordersStatusCancelled => 'Cancelled';

  @override
  String get ordersStatusUnknown => 'Unknown status';

  @override
  String get ordersGroupingOnly => 'Grouping only';

  @override
  String ordersBy(String name) {
    return 'Added by $name';
  }

  @override
  String ordersDue(String date) {
    return 'Due on $date';
  }

  @override
  String ordersProgress(int completed, int total) {
    return '$completed of $total done';
  }

  @override
  String ordersPrinting(int count) {
    return '$count printing';
  }

  @override
  String ordersPending(int count) {
    return '$count waiting';
  }

  @override
  String ordersFailed(int count) {
    return '$count failed';
  }

  @override
  String ordersOwed(int count) {
    return '$count still owed';
  }

  @override
  String ordersCostSoFar(String amount) {
    return '$amount so far';
  }

  @override
  String ordersStrandedNotice(int runs, int owed) {
    return '$runs of $owed owed runs cannot be queued: queue their plate once from the file.';
  }

  @override
  String get ordersStrandedPlate => 'Queue this plate once from the file';

  @override
  String ordersPlateProgress(int completed, int target) {
    return '$completed of $target';
  }

  @override
  String get ordersWholeFile => 'Whole file';

  @override
  String ordersDispatchRemaining(int count) {
    return 'Queue owed ($count)';
  }

  @override
  String get ordersDispatchPlate => 'Queue owed';

  @override
  String ordersDispatched(String name) {
    return 'Queued the remaining runs of $name';
  }

  @override
  String get ordersCancel => 'Cancel order';

  @override
  String get ordersCancelTitle => 'Cancel this order?';

  @override
  String get ordersCancelBody =>
      'Runs still waiting in the queue are cancelled, and the order stops asking for what it has not produced. A print that is already running keeps going.';

  @override
  String get ordersCancelled => 'Order cancelled';

  @override
  String get ordersUngroup => 'Ungroup';

  @override
  String get ordersUngroupTitle => 'Ungroup this batch?';

  @override
  String get ordersUngroupBody =>
      'Its items stay in the queue as separate jobs.';

  @override
  String get ordersUngroupOrderBody =>
      'Its items stay in the queue as separate jobs. Once none of them is left in it, the order is deleted with its targets and progress; items of other users you may not change keep it alive.';

  @override
  String ordersUngrouped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items ungrouped',
      one: '1 item ungrouped',
      zero: 'Nothing to ungroup',
    );
    return '$_temp0';
  }

  @override
  String ordersErrStranded(String plates) {
    return 'No queued or finished run of $plates is left to copy settings from. Queue the plate once from the file, then queue the rest from here.';
  }

  @override
  String get ordersErrCancelled => 'This order is cancelled.';

  @override
  String get ordersErrGone => 'This order no longer exists.';

  @override
  String queueInBatch(String name) {
    return 'Batch: $name';
  }

  @override
  String get orderEditTitle => 'Edit order';

  @override
  String get orderEditSave => 'Save';

  @override
  String get orderEditName => 'Name';

  @override
  String get orderEditErrName => 'The order needs a name.';

  @override
  String get orderEditDue => 'Due date';

  @override
  String get orderEditDueNone => 'No due date';

  @override
  String get orderEditDueHint =>
      'The server can change a due date but not remove it.';

  @override
  String get orderEditProject => 'Project';

  @override
  String get orderEditProjectNone => 'No project';

  @override
  String get orderEditProjectHint =>
      'The server can move an order to another project but not take it out of one.';

  @override
  String get orderEditNotes => 'Notes';

  @override
  String get orderEditTargets => 'Runs per plate';

  @override
  String get orderEditTargetsHint =>
      'Lowering a target does not cancel runs already queued; 0 marks a plate as not needed.';

  @override
  String orderEditPlateDone(int count) {
    return 'Done so far: $count';
  }

  @override
  String get orderEditSaved => 'Order saved';

  @override
  String get orderEditErrNothingAsked =>
      'At least one plate needs a target above 0.';

  @override
  String get orderEditErrProject => 'That project no longer exists.';

  @override
  String get ordersEdit => 'Edit';

  @override
  String get ordersReopen => 'Reopen order';

  @override
  String get ordersReopened => 'Order reopened';

  @override
  String get ordersGroup => 'Group queue items';

  @override
  String get ordersGroupName => 'Batch name';

  @override
  String get ordersGroupHint =>
      'Pick at least two waiting jobs that are not in a batch yet.';

  @override
  String get ordersGroupEmpty =>
      'Nothing to group: fewer than two waiting jobs are outside a batch.';

  @override
  String get ordersGroupConfirm => 'Group';

  @override
  String ordersGrouped(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jobs grouped as $name',
      one: '1 job grouped as $name',
    );
    return '$_temp0';
  }

  @override
  String ordersPlateDispatched(String plate, String name) {
    return 'Queued the owed runs of $plate ($name)';
  }

  @override
  String get queueEditCopies => 'Copies';

  @override
  String get queueEditCopiesHint => 'The copies are queued as one batch.';

  @override
  String get queueEditCopiesOrder =>
      'This becomes an order: a failed copy can be queued again from Batch orders.';

  @override
  String get ordersGroupedNone => 'No job could be grouped.';

  @override
  String get orderEditTargetLess => 'One fewer run';

  @override
  String get orderEditTargetMore => 'One more run';

  @override
  String get queueEditOrderRefused =>
      'The order could not be made, so the copies were queued as a plain batch.';

  @override
  String get inventoryQuantityLess => 'One spool fewer to add';

  @override
  String get inventoryQuantityMore => 'One more spool to add';

  @override
  String get outcomeGoodPart => 'Good part';

  @override
  String get outcomeRejected => 'Rejected';

  @override
  String get outcomeAwaiting => 'Awaiting verdict';

  @override
  String get outcomeNotRecorded => 'No verdict recorded';

  @override
  String get outcomeSourceDialog => 'Recorded in the app.';

  @override
  String get outcomeSourceLink => 'Recorded with a one-tap link.';

  @override
  String get outcomeSourcePlateClear => 'Recorded when the plate was cleared.';

  @override
  String get outcomeSourcePrinterCard => 'Recorded from the printer card.';

  @override
  String get outcomeSourceApi => 'Recorded through the API.';

  @override
  String get outcomeSourceReaction => 'Recorded with a reaction in chat.';

  @override
  String get outcomeTitle => 'How did your print come out?';

  @override
  String get outcomeGood => 'Good';

  @override
  String get outcomeReject => 'Reject';

  @override
  String get outcomeLater => 'Ask me later';

  @override
  String get outcomeClear => 'Clear verdict';

  @override
  String get outcomeRejectReason => 'Reject reason (optional)';

  @override
  String get outcomeNoReason => 'No reason';

  @override
  String get outcomeSaveReject => 'Save';

  @override
  String get outcomeRejectAndReprint => 'Print again';

  @override
  String get outcomeSavedGood => 'Marked as good part';

  @override
  String get outcomeSavedReject => 'Marked as rejected';

  @override
  String get outcomeCleared => 'Verdict removed';

  @override
  String get outcomeUnsupported =>
      'The server did not store the verdict. Update the server to record print outcomes.';

  @override
  String get queueOptConfirmOutcome => 'Ask for outcome';

  @override
  String get queueOptConfirmOutcomeDesc =>
      'Ask whether the print came out well after it completes';

  @override
  String get queueSettingsOutcomeHeader => 'Print outcome';

  @override
  String get queueSettingsOutcomeDefaultTitle =>
      'Ask for outcome on new prints';

  @override
  String get queueSettingsOutcomeDefaultDesc =>
      'New jobs ask for their outcome by default — in the print form, where each job can still change it, and where there is no form, such as adding several files to the queue at once or a pipeline run.';

  @override
  String get queueSettingsOutcomeExternalTitle =>
      'Also ask about prints started elsewhere';

  @override
  String get queueSettingsOutcomeExternalDesc =>
      'A print started on the printer, in Bambu Studio or in Bambu Handy that Bambuddy archives gets the outcome question too.';

  @override
  String get queueSettingsOutcomePlateClearTitle =>
      'Count an unanswered print as good once the plate is confirmed clear';

  @override
  String get queueSettingsOutcomePlateClearDesc =>
      'When someone confirms the plate is clear — or, with that confirmation off, when the next queued job is sent to this printer — a completed print still awaiting its verdict is recorded as a good part. A notification link opened after that only shows what was recorded.';

  @override
  String get notifEvtOutcome => 'Outcome question';

  @override
  String get notifEvtOutcomeDesc =>
      'When a print that asks for its outcome completes — answer Good or Reject from the notification';

  @override
  String get notifEvtBilling => 'Billing problems';

  @override
  String get notifEvtBillingDesc =>
      'When the server stops an unauthorized print or cannot charge a finished one';

  @override
  String get notifBillingKillTitle => 'Unauthorized print stopped';

  @override
  String notifBillingKillBody(String printer, String filename) {
    return 'The billing kill switch stopped an unauthorized print on $printer: $filename';
  }

  @override
  String get notifBillingChargeTitle => 'Billing failed';

  @override
  String notifBillingChargeBody(String printer, String filename) {
    return 'Billing failed for $filename on $printer. The budget reservation was kept; check the server logs.';
  }

  @override
  String get notifBillingUnknownFile => 'unknown file';

  @override
  String outcomeNotifTitle(String name) {
    return 'How did $name come out?';
  }

  @override
  String get outcomeNotifBody =>
      'Answer here, or tap to see the finish photo first.';

  @override
  String get queueOptConfirmOutcomeSticky =>
      'This print already asks for its outcome, and so does every reprint of it';

  @override
  String get wallModeTitle => 'Wall mode';

  @override
  String get wallModeExit => 'Exit wall mode';

  @override
  String get wallKeepAwakeTitle => 'Keep screen awake';

  @override
  String get wallKeepAwakeDesc =>
      'The screen stays on while wall mode is open. Off lets the device\'s own screen timeout apply.';

  @override
  String get wallPanelFarm => 'Farm';

  @override
  String get wallPanelSettings => 'Settings';

  @override
  String get wallPanelExpand => 'Expand panel';

  @override
  String get wallPanelCollapse => 'Collapse panel';

  @override
  String get wallErrorsTitle => 'Errors';

  @override
  String get wallNoFaults => 'No active errors';

  @override
  String wallQueueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count in the queue',
      one: '1 in the queue',
    );
    return '$_temp0';
  }

  @override
  String get wallLivePaused => 'Live paused';

  @override
  String get wallLiveCameraTitle => 'Live camera';

  @override
  String get wallLiveCameraDesc =>
      'Off shows each printer\'s status only and opens no camera stream.';

  @override
  String get wallPrintersTitle => 'Printers on the wall';

  @override
  String get wallAllHidden =>
      'Every printer is hidden from this wall — show them in the settings.';

  @override
  String get controllerTitle => 'Controller';

  @override
  String get controllerExit => 'Exit controller';

  @override
  String get controllerSwitchPrinter => 'Switch printer';

  @override
  String get controllerTabOverview => 'Overview';

  @override
  String get controllerPrinterGone =>
      'This printer is no longer on the server.';

  @override
  String get controllerLiveBadge => 'LIVE';

  @override
  String get controllerPreviewBadge => 'FILE PREVIEW';

  @override
  String get controllerNoPreview => 'No preview';

  @override
  String get controllerPower => 'Power';

  @override
  String get controllerTabHeat => 'Heat';

  @override
  String get controllerNoChamberHeater => 'No chamber heater';

  @override
  String get controllerMoveLocked => 'Axes are locked while a print is running';

  @override
  String get controllerTabFilament => 'Filament';

  @override
  String get controllerTabFiles => 'Files';

  @override
  String get controllerTabPrints => 'Prints';

  @override
  String controllerQueueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jobs',
      one: '1 job',
      zero: 'No jobs',
    );
    return '$_temp0';
  }

  @override
  String get controllerQueueEmpty => 'No jobs wait for this printer';

  @override
  String get controllerQueueCrossModel =>
      'This job has printer alternatives and starts on the first free one.';

  @override
  String get controllerQueueNoStart => 'Your account cannot start this job.';

  @override
  String get controllerArchiveEmpty => 'Nothing printed on this printer yet';

  @override
  String get controllerArchiveLoadingMore => 'Loading older prints…';

  @override
  String get controllerFileNotSliced => 'Not sliced';

  @override
  String get controllerFileReasonNotSliced =>
      'Only sliced files can be printed.';

  @override
  String controllerFileReasonModel(String model) {
    return 'Sliced for $model. This printer cannot take it.';
  }

  @override
  String get controllerFilesReadOnly => 'This folder is read-only.';

  @override
  String get controllerPrintTitle => 'Print setup';

  @override
  String get controllerPrintNow => 'Now';

  @override
  String get controllerPrintNowAction => 'Print now';

  @override
  String controllerPrintAutoMatched(String printer) {
    return 'Auto-matched to $printer';
  }

  @override
  String get controllerPrintManualMapping => 'Manual mapping';

  @override
  String get controllerPrintResetMapping => 'Reset to auto';

  @override
  String get controllerPrintNotLoaded => 'Not loaded';

  @override
  String controllerPrintUnmapped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filaments have no matching slot',
      one: '1 filament has no matching slot',
    );
    return '$_temp0';
  }

  @override
  String get controllerPrintBusy =>
      'The printer is busy. The job starts when it is free.';

  @override
  String get controllerPrintOffline =>
      'The printer is offline. The job waits until it is back.';

  @override
  String get controllerPrintJob => 'Job';

  @override
  String get controllerPrintOptions => 'Options';

  @override
  String get controllerPrintMore => 'More';

  @override
  String get controllerPrintMoreTitle => 'More options';

  @override
  String controllerPrintCostCenter(String name) {
    return 'Cost center: $name';
  }

  @override
  String get controllerPrintNoCostCenter => 'No cost center to print on';

  @override
  String get controllerPrintCostCentersRefused =>
      'Cost centers can\'t be read with this login';

  @override
  String get controllerPrintChamber => 'Chamber target';

  @override
  String controllerPrintWrongModel(String model, String printer) {
    return 'Sliced for $model; this printer is a $printer.';
  }

  @override
  String get controllerExtruder => 'Extruder';

  @override
  String get controllerEditSlot => 'Edit slot';

  @override
  String get controllerTouchToWake => 'Touch to wake';

  @override
  String get controllerPrintPaused => 'Print paused';

  @override
  String get controllerTabSettings => 'Settings';

  @override
  String get controllerSaverTitle => 'Screen saver';

  @override
  String get controllerSaverAfter => 'Starts after';

  @override
  String get controllerSaverNever => 'Never';

  @override
  String get controllerSaverNeverTitle => 'Never dim the screen?';

  @override
  String get controllerSaverNeverBody =>
      'An image that never moves can burn into the screen, OLED panels above all. Turn the saver off only if you accept that risk.';

  @override
  String get controllerSaverNeverConfirm => 'Turn it off';

  @override
  String get controllerSaverBrightness => 'Brightness';

  @override
  String get controllerSaverBrightnessHint =>
      'Screen brightness while the saver is up';

  @override
  String get controllerWakeOnWarnings => 'Wake on warnings';

  @override
  String get controllerWakeOnWarningsHint =>
      'Faults that pause the print always wake it.';

  @override
  String get controllerSaverPreview => 'Preview';

  @override
  String get controllerDisplayTitle => 'Display';

  @override
  String get controllerKeepAwakeHint =>
      'The phone won\'t turn the screen off. The saver still works.';

  @override
  String get controllerLiveCameraHint => 'Off shows the file preview.';

  @override
  String get controllerKeepAwake => 'Screen always on';

  @override
  String get controllerSaverNeedsAwake => 'Without this, the saver is off.';

  @override
  String get inventorySuppliersTitle => 'Suppliers';

  @override
  String get inventorySuppliersHint =>
      'Suppliers are where you buy filament, not the brand that made it. Assign them to a spool in its form; one still assigned to a spool can\'t be deleted.';

  @override
  String get inventorySuppliersEmpty => 'No suppliers yet';

  @override
  String get inventorySuppliersLoadFailed => 'Couldn\'t load the suppliers';

  @override
  String get inventorySupplierAdd => 'Add';

  @override
  String get inventorySupplierNew => 'New supplier';

  @override
  String get inventorySupplierEdit => 'Edit supplier';

  @override
  String get inventorySupplierFieldName => 'Name';

  @override
  String get inventorySupplierFieldWebsite => 'Website';

  @override
  String get inventorySupplierFieldCustomerNumber => 'Your customer number';

  @override
  String inventorySupplierCustomerNumberValue(String number) {
    return 'Customer no. $number';
  }

  @override
  String get inventorySupplierNameSeparator =>
      'A name can\'t contain a semicolon';

  @override
  String get inventorySupplierNameTaken =>
      'A supplier with this name already exists';

  @override
  String get inventorySupplierSaved => 'Supplier saved';

  @override
  String get inventorySupplierDeleted => 'Supplier deleted';

  @override
  String inventorySupplierDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get inventorySupplierDeleteBody =>
      'It\'s removed from the list of suppliers.';

  @override
  String inventorySupplierInUse(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Assigned to $count spools — remove it from those spools first',
      one: 'Assigned to 1 spool — remove it from that spool first',
    );
    return '$_temp0';
  }

  @override
  String get inventorySupplierInUseUnknown =>
      'Still assigned to a spool — remove it there first';

  @override
  String get inventorySupplierBoughtHere => 'Bought here';

  @override
  String inventorySupplierArticleValue(String number) {
    return 'Art. no. $number';
  }

  @override
  String inventorySupplierQuotedPrice(String price) {
    return 'quoted $price/kg';
  }

  @override
  String get inventorySupplierLinksHint =>
      'Where this product can be bought. Mark the one you bought this spool from.';

  @override
  String get inventoryBulkSupplierLinksHint =>
      'Added to every selected spool; the suppliers a spool already has stay. “Bought here” replaces its current purchase source.';

  @override
  String get inventorySupplierAssign => 'Add supplier';

  @override
  String get inventorySupplierUnassign => 'Remove from this spool';

  @override
  String get inventorySupplierFieldArticle => 'Article no.';

  @override
  String get inventorySupplierFieldQuotedPrice => 'Quoted price/kg';

  @override
  String get inventorySupplierNoneLeft =>
      'Every supplier is already on this spool';

  @override
  String get statsBySupplier => 'By supplier';

  @override
  String get statsBySupplierHint =>
      'Filament used from spools bought at each supplier, and what it cost. Stock counts active spools and ignores the date range.';

  @override
  String get statsBySupplierFailed => 'Couldn\'t load the supplier figures';

  @override
  String get statsByMaterialNumber => 'By material number';

  @override
  String get statsByMaterialNumberHint =>
      'Filament used from spools sharing each material number, and what it cost. Stock counts active spools and ignores the date range.';

  @override
  String get statsByMaterialNumberFailed =>
      'Couldn\'t load the material number figures';

  @override
  String statsSupplierDetail(String spools, String remaining, String cost) {
    return '$spools · $remaining in stock · cost $cost';
  }

  @override
  String get inventoryDetailSlot => 'Slot';

  @override
  String get inventoryDetailNotLoaded => 'Not loaded';

  @override
  String get inventoryDetailConsumedSinceReset => 'Consumed since reset';

  @override
  String get inventoryLastDried => 'Last dried';

  @override
  String get inventoryLastDriedNow => 'Now';

  @override
  String get inventoryLastDriedHelp =>
      'Filled in after an AMS drying. Set it by hand for a spool dried elsewhere.';

  @override
  String inventorySupplierArchivedCount(int count) {
    return '$count archived';
  }

  @override
  String get timeJustNow => 'Just now';

  @override
  String get timeNow => 'Now';

  @override
  String timeMinutesAgo(int count) {
    return '$count min ago';
  }

  @override
  String timeInMinutes(int count) {
    return 'in $count min';
  }

  @override
  String timeHoursAgo(int count) {
    return '$count h ago';
  }

  @override
  String timeInHours(int count) {
    return 'in $count h';
  }

  @override
  String timeDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days ago',
      one: '1 day ago',
    );
    return '$_temp0';
  }

  @override
  String timeInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count days',
      one: 'in 1 day',
    );
    return '$_temp0';
  }

  @override
  String get queueHistory => 'History';

  @override
  String queueItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get queueHistoryEmpty =>
      'No history yet. Completed, cancelled and failed prints will appear here.';

  @override
  String get queueHistoryShowMore => 'Show more';

  @override
  String queueHistoryShowing(int shown, int total) {
    return 'Showing $shown of $total';
  }

  @override
  String get queueHistorySort => 'Sort';

  @override
  String get queueHistorySortDate => 'By date';

  @override
  String get queueHistorySortName => 'By name';

  @override
  String get queueHistorySortPrinter => 'By printer';

  @override
  String get queueHistoryNewestFirst => 'Newest first';

  @override
  String get queueHistoryOldestFirst => 'Oldest first';

  @override
  String get queueHistoryClear => 'Clear history';

  @override
  String get queueHistoryClearTitle => 'Clear history';

  @override
  String queueHistoryClearMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Remove all $count items from the history?',
      one: 'Remove 1 item from the history?',
    );
    return '$_temp0';
  }

  @override
  String queueHistoryCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cleared $count history items.',
      one: 'Cleared 1 history item.',
    );
    return '$_temp0';
  }

  @override
  String queueHistoryKeptForOrders(int kept) {
    return 'Kept $kept that batch orders still need.';
  }

  @override
  String get queueHistoryClearFailed => 'Could not clear the history.';

  @override
  String get queueHistoryNoClear =>
      'You do not have permission to clear all history';

  @override
  String get queueHistoryRequeue => 'Re-queue';

  @override
  String get queueHistoryNoRequeue =>
      'You do not have permission to re-queue items';

  @override
  String get queueHistoryRemove => 'Remove';

  @override
  String get queueHistoryNoRemove =>
      'You do not have permission to remove this queue item';

  @override
  String get queueHistoryRemoveTitle => 'Remove from history';

  @override
  String queueHistoryRemoveMessage(String name) {
    return 'Remove “$name” from the queue history?';
  }

  @override
  String queueHistoryAddedBy(String name) {
    return 'Added by $name';
  }

  @override
  String get queueHistoryBatch => 'Batch';

  @override
  String get queueHistoryRemoved => 'Queue item removed';

  @override
  String get queueHistoryKeptForOrder =>
      'Cancelled instead of removed: this is the only run its batch order can re-queue this plate from';

  @override
  String get queueBillingUseWeb =>
      'Billing is on for this server, so every print job needs a cost center, which this action cannot set. Open the job in the app to choose one, or use Bambuddy in a browser.';

  @override
  String get financeMenu => 'Finance';

  @override
  String get financeTitle => 'Finance';

  @override
  String get financeBalance => 'Personal account balance';

  @override
  String get financeMyCostCenters => 'My cost centers';

  @override
  String get financeNoCostCenters => 'No cost centers found.';

  @override
  String financeAccountBalance(String amount) {
    return 'Account balance: $amount';
  }

  @override
  String get financeUnlimited => 'Unlimited';

  @override
  String get financeBudgetMonthly => 'Monthly budget';

  @override
  String get financeBudgetTotal => 'Total budget';

  @override
  String get financeBudgetNone => 'No budget';

  @override
  String get financeRecentTransactions => 'Recent transactions';

  @override
  String get financeType => 'Type';

  @override
  String get financeAllTypes => 'All types';

  @override
  String get financeCostCenter => 'Cost center';

  @override
  String get financeAllCostCenters => 'All cost centers';

  @override
  String get financeTypePrintCharge => 'Print charge';

  @override
  String get financeTypeDeposit => 'Deposit';

  @override
  String get financeTypeWithdraw => 'Withdrawal';

  @override
  String get financeTypeAdjustment => 'Adjustment';

  @override
  String get financeNoTransactions => 'No transactions available.';

  @override
  String get financeNoTransactionsForFilter =>
      'No transactions match the selected filters.';

  @override
  String financeBalanceAfter(String amount) {
    return 'Balance after: $amount';
  }

  @override
  String get financePartialAborted => 'Aborted';

  @override
  String get financePartialFailed => 'Failed';

  @override
  String get financePartialCancelled => 'Cancelled';

  @override
  String get financeLoadMore => 'Load more';

  @override
  String financeShowing(int shown, int total) {
    return '$shown of $total';
  }

  @override
  String get financeLoadFailed => 'Could not load your finances.';

  @override
  String get financeAddCharge => 'Add charge';

  @override
  String get financeButtonNewCenter => 'New center';

  @override
  String get financeButtonWallet => 'Wallet';

  @override
  String get financeButtonManualPrint => 'Manual print';

  @override
  String get financeAddManualPrint => 'Add manual print';

  @override
  String get financeAddMember => 'Add member';

  @override
  String get financeAdjustWallet => 'Adjust wallet';

  @override
  String get financeAdminView => 'Admin view';

  @override
  String get financeAmount => 'Amount';

  @override
  String get financeAmountInvalid => 'Amount must be a valid number';

  @override
  String get financeAmountPositive => 'Amount must be greater than zero';

  @override
  String get financeApplyAdjustment => 'Apply adjustment';

  @override
  String get financeBudgetType => 'Budget type';

  @override
  String get financeCanPrint => 'Can print';

  @override
  String financeConfirmDeleteCostCenter(String name) {
    return 'Delete cost center “$name”?';
  }

  @override
  String get financeCostCenterCreated => 'Cost center created';

  @override
  String get financeCostCenterDeleted => 'Cost center deleted';

  @override
  String get financeCostCenterName => 'Name';

  @override
  String get financeCostCenterNameRequired => 'Cost center name is required';

  @override
  String get financeCostCenterRequired => 'Please select a cost center';

  @override
  String get financeCostCenters => 'Cost centers';

  @override
  String get financeCostCenterUpdated => 'Cost center updated';

  @override
  String get financeCreate => 'Create';

  @override
  String get financeCreateCostCenter => 'Create cost center';

  @override
  String get financeDelete => 'Delete';

  @override
  String get financeDeleteBlockedReservations =>
      'This cost center cannot be deleted while queued jobs still hold part of its budget.';

  @override
  String get financeDeleteBlockedTransactions =>
      'This cost center cannot be deleted while transactions refer to it.';

  @override
  String get financeDeleteCostCenter => 'Delete cost center';

  @override
  String get financeDeleteTransaction => 'Delete transaction';

  @override
  String get financeDeleteTransactionConfirm =>
      'Delete this transaction? Balances will be recalculated automatically.';

  @override
  String get financeRebuildLedger => 'Rebuild wallet ledger';

  @override
  String get financeRebuildLedgerConfirm =>
      'This rebuilds the running balances of the wallet ledger to repair historical values. Run it only if you know what you are doing.';

  @override
  String get financeRebuildLedgerRun => 'Run';

  @override
  String get financeLedgerRebuilt => 'Wallet ledger rebuilt';

  @override
  String get financeDepositDone => 'Deposit successful';

  @override
  String get financeDescription => 'Description (optional)';

  @override
  String get financeEdit => 'Edit';

  @override
  String get financeEditCostCenter => 'Edit cost center';

  @override
  String get financeEditTransaction => 'Edit transaction';

  @override
  String get financeManageMembers => 'Manage cost center members';

  @override
  String get financeManualPrintDone =>
      'Manual print charge added and ledger recalculated';

  @override
  String get financeMemberCanPrint => 'Member can print';

  @override
  String get financeMemberCanPrintHint =>
      'Without it the member sees the cost center but cannot book prints to it.';

  @override
  String get financeMemberRemoved => 'Member removed';

  @override
  String get financeMembers => 'Members';

  @override
  String get financeMemberSaved => 'Member saved';

  @override
  String get financeNoCostCenter => 'No cost center';

  @override
  String get financeNoEligibleUsers => 'No eligible users available';

  @override
  String get financeNoMembers => 'No members assigned.';

  @override
  String get financePersonalView => 'Personal view';

  @override
  String get financePrivateBudgetOnly =>
      'A personal cost center keeps its name; only its budget can change. Set it to 0 to stop it printing.';

  @override
  String get financeRemoveMember => 'Remove member';

  @override
  String get financeSave => 'Save';

  @override
  String get financeNoUser => 'No user';

  @override
  String get financeDeletedUser => 'Deleted user';

  @override
  String get financeShared => 'Shared';

  @override
  String get financeTransactionDeleted => 'Transaction deleted';

  @override
  String get financeTransactionEdited =>
      'Transaction updated and ledger recalculated';

  @override
  String get financeTransactions => 'Transactions';

  @override
  String get financeUser => 'User';

  @override
  String get financeUserRequired => 'Please select a user';

  @override
  String financeUserWithId(int id) {
    return 'User #$id';
  }

  @override
  String get financeWithdrawDone => 'Withdrawal successful';

  @override
  String get queueBillingCostCentersRefused =>
      'Billing is on for this server, so every print job needs a cost center, but this account cannot list its cost centers in the app. Queue, edit and start this job in Bambuddy in a browser.';

  @override
  String get queueBillingNoCostCenter =>
      'No active cost center is available for printing. Ask an administrator to grant you print access.';

  @override
  String get queueCostCenterTitle => 'Cost center';

  @override
  String queueCostCenterPersonal(String name) {
    return '$name (personal)';
  }

  @override
  String get queueCostCenterUnlimited => 'Unlimited – no budget limit is set.';

  @override
  String get queueCostCenterLoadFailed => 'Couldn\'t load your cost centers.';

  @override
  String queueEstimatedCost(String amount) {
    return 'Estimated cost: $amount';
  }

  @override
  String get queueCostNotAvailable => 'N/A';

  @override
  String queueEstimatedCostForCopies(String amount) {
    return 'total: $amount';
  }

  @override
  String get queueInsufficientBudget => 'Budget exceeded for this cost center.';

  @override
  String get queueBillingEstimateRequired =>
      'The server could not work out what this job costs because the file lists no filament usage, and a cost center needs that.';

  @override
  String get queueBillingCostCenterInactive =>
      'That cost center is no longer active. Pick another one.';

  @override
  String get queueBillingCostCenterNoAccess =>
      'You are not allowed to print with that cost center. Pick another one.';

  @override
  String get queueBillingBudgetExceeded =>
      'This job costs more than the budget left in that cost center.';

  @override
  String get labelPrinterTitle => 'Label printer';

  @override
  String get labelPrinterIntro =>
      'A separate print server for Brother QL label printers. Spool labels go straight to it instead of the system print dialog.';

  @override
  String get labelPrinterNotSet => 'No label printer chosen';

  @override
  String labelPrinterReady(String model, String label) {
    return '$model · $label labels';
  }

  @override
  String get labelPrinterPrinterOff =>
      'Server answers, but the printer is not connected';

  @override
  String get labelPrinterOffline => 'Not answering';

  @override
  String labelPrinterWrongStock(String label) {
    return 'Loaded with $label labels; spool labels need 62 × 29 mm';
  }

  @override
  String get labelPrinterSearch => 'Search network';

  @override
  String get labelPrinterSearching => 'Searching…';

  @override
  String get labelPrinterNoneFound =>
      'Nothing found. Check that the phone is on the same Wi-Fi, or enter the address below.';

  @override
  String get labelPrinterDiscoveryFailed =>
      'Network search is not available on this device';

  @override
  String get labelPrinterAddress => 'Server address';

  @override
  String get labelPrinterSave => 'Save';

  @override
  String get labelPrinterRemove => 'Remove';

  @override
  String get labelPrinterNotAServer =>
      'Nothing at this address answers as a label print server';

  @override
  String get labelPrinterVlanNote =>
      'Discovery does not cross VLANs or a guest Wi-Fi; enter the address by hand there.';

  @override
  String get labelPrinterPrintOn => 'Print on the label printer';

  @override
  String get labelPrinterSent => 'Sent to the label printer';

  @override
  String get labelPrinterFailed => 'The label printer did not accept the job';

  @override
  String get labelPrinterUnreachable => 'The label printer does not answer';

  @override
  String labelPrinterRefused(String detail) {
    return 'The label printer refused the job: $detail';
  }

  @override
  String get labelPrinterSetUp => 'Set up a label printer';

  @override
  String get labelPrinterSetUpHint =>
      'Print these labels on a Brother QL print server in your network';

  @override
  String get labelOptionsTitle => 'Print options';

  @override
  String get labelFieldsTitle => 'Print on the label';

  @override
  String get labelFieldsReset => 'Reset to default';

  @override
  String get labelFieldBrand => 'Brand';

  @override
  String get labelFieldMaterial => 'Material and subtype';

  @override
  String get labelFieldHex => 'Colour code';

  @override
  String get labelFieldName => 'Colour or filament name';

  @override
  String get labelFieldLocation => 'Storage location';

  @override
  String get labelFieldMaterialNumber => 'Material number';

  @override
  String get labelFieldTemps => 'Nozzle temperature';

  @override
  String get labelFieldWeight => 'Net weight';

  @override
  String get labelFieldNote => 'Note';

  @override
  String get labelFieldAdded => 'Date added';

  @override
  String get labelFieldQr => 'QR code';

  @override
  String get labelFieldSpoolId => 'Spool ID';

  @override
  String get labelFormatTitle => 'Output';

  @override
  String get labelFormatPngHint =>
      'Match your printer\'s resolution. Several labels come as a ZIP.';

  @override
  String get labelDpiTitle => 'Resolution';

  @override
  String get labelSendToTitle => 'Send to';

  @override
  String get labelSendSystem => 'Print dialog';

  @override
  String get labelSendShare => 'Share';

  @override
  String get labelSendSave => 'Save to file';

  @override
  String get labelSendPrinter => 'Label printer';

  @override
  String get labelPrinterCopies => 'Copies';

  @override
  String get labelPrinterCutAtEnd => 'Cut after the last label';

  @override
  String get labelPrinterCutEvery => 'Labels between cuts';

  @override
  String get labelPrinterCutEveryHint => '0 means no cut between labels.';

  @override
  String get labelCutEveryLess => 'One label fewer between cuts';

  @override
  String get labelCutEveryMore => 'One label more between cuts';

  @override
  String get labelSaved => 'Labels saved';

  @override
  String get printerLocationsMenu => 'Printer locations';

  @override
  String printerLocationsSubtitle(int grouped, int ungrouped) {
    return 'In a location: $grouped, without one: $ungrouped';
  }

  @override
  String get printerLocationsSearch => 'Search locations';

  @override
  String get printerLocationsHideEmpty => 'Hide empty';

  @override
  String get printerLocationsSortNameAsc => 'Name A→Z';

  @override
  String get printerLocationsSortNameDesc => 'Name Z→A';

  @override
  String get printerLocationsSortCountAsc => 'Fewest printers';

  @override
  String get printerLocationsSortCountDesc => 'Most printers';

  @override
  String get printerLocationsSort => 'Sort';

  @override
  String get printerLocationsSelect => 'Select';

  @override
  String get printerLocationsDone => 'Done';

  @override
  String get printerLocationsNew => 'New location';

  @override
  String get printerLocationsCreateTitle => 'Create location';

  @override
  String get printerLocationsEditTitle => 'Edit location';

  @override
  String get printerLocationsCreate => 'Create';

  @override
  String get printerLocationsSave => 'Save';

  @override
  String get printerLocationsFieldName => 'Location name';

  @override
  String get printerLocationsFieldIcon => 'Icon';

  @override
  String get printerLocationsFieldColor => 'Color';

  @override
  String get printerLocationsNoColor => 'No color';

  @override
  String get printerLocationsEmpty => 'No printer locations yet';

  @override
  String get printerLocationsNoResults => 'No locations match your search';

  @override
  String printerLocationsPrinterCount(int count) {
    return 'Printers: $count';
  }

  @override
  String get printerLocationsNoPrinters => 'No printers in this location';

  @override
  String get printerLocationsSelectPrinter => 'Select printer';

  @override
  String get printerLocationsMove => 'Move to another location';

  @override
  String get printerLocationsMoveButton => 'Move';

  @override
  String get printerLocationsRemoveFromLocation => 'Remove from location';

  @override
  String printerLocationsUngrouped(int count) {
    return 'Printers without a location: $count';
  }

  @override
  String get printerLocationsSelectAll => 'Select all';

  @override
  String get printerLocationsDeselectAll => 'Deselect all';

  @override
  String printerLocationsSelected(int count) {
    return 'Selected: $count';
  }

  @override
  String get printerLocationsDeleteSelected => 'Delete selected';

  @override
  String get printerLocationsMoveTitle => 'Move printer';

  @override
  String printerLocationsMoveTitleMany(int count) {
    return 'Move printers ($count)';
  }

  @override
  String get printerLocationsTargetHint => 'Select a location';

  @override
  String get printerLocationsNoLocation => 'No location';

  @override
  String get printerLocationsDeleteTitle => 'Delete location';

  @override
  String printerLocationsDeleteTitleMany(int count) {
    return 'Delete locations ($count)';
  }

  @override
  String printerLocationsDeleteMessage(String names, int count) {
    return 'Delete $names? Printers left without a location: $count.';
  }

  @override
  String get printerLocationsCreated => 'Location created';

  @override
  String get printerLocationsSaved => 'Location saved';

  @override
  String printerLocationsDeleted(int count) {
    return 'Locations deleted: $count';
  }

  @override
  String printerLocationsMoved(int count) {
    return 'Printers moved: $count';
  }

  @override
  String get printerLocationsNameTaken =>
      'A location with this name already exists';

  @override
  String get printerLocationsReadOnly =>
      'Only a user account can change locations; an API key can only read them.';

  @override
  String get dashboardSortTitle => 'Sort by';

  @override
  String get dashboardSortName => 'Name';

  @override
  String get dashboardSortModel => 'Model';

  @override
  String get dashboardSortLocation => 'Location';

  @override
  String get dashboardSortEta => 'Time left';

  @override
  String get dashboardSortAscending => 'Ascending';

  @override
  String get dashboardSortDescending => 'Descending';

  @override
  String get dashboardLocationAll => 'All locations';

  @override
  String get dashboardGroupUngrouped => 'No location';

  @override
  String get dashboardGroupUnknownModel => 'Unknown model';

  @override
  String get announcementsTitle => 'Announcements';

  @override
  String announcementsUnread(int count) {
    return 'Unread announcements: $count';
  }

  @override
  String get announcementsEmpty => 'No announcements right now.';

  @override
  String get linkedAppsTitle => 'Linked apps';

  @override
  String get linkedAppsEmpty => 'No linked apps.';

  @override
  String announcementsEarlier(int count) {
    return 'Earlier ($count)';
  }

  @override
  String get announcementsNew => 'New';

  @override
  String get announcementsReadMore => 'Read more';

  @override
  String get announcementsSource =>
      'Bambuddy entries come from its maintainers, fetched from GitHub.';

  @override
  String get announcementLevelInfo => 'Info';

  @override
  String get announcementLevelImportant => 'Important';

  @override
  String get announcementLevelCritical => 'Critical';

  @override
  String get announcementsMarkAllRead => 'Mark all as read';

  @override
  String archiveRunCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count runs',
      one: '1 run',
    );
    return '$_temp0';
  }

  @override
  String archiveLayerCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count layers',
      one: '1 layer',
    );
    return '$_temp0';
  }

  @override
  String archiveObjectCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count objects',
      one: '1 object',
    );
    return '$_temp0';
  }

  @override
  String get archivePrintCost => 'Print cost';

  @override
  String archiveSlicedFor(String model) {
    return 'Sliced for $model';
  }

  @override
  String archiveTimeDetail(String estimated, String actual) {
    return 'Estimated $estimated, actual $actual';
  }

  @override
  String get archiveOpenLink => 'Link';

  @override
  String archiveSlot(int slot) {
    return 'slot $slot';
  }

  @override
  String get tourDemoNote =>
      'Demo data: nothing you do here reaches your printers.';

  @override
  String get tourSkip => 'Skip tour';

  @override
  String get tourNext => 'Next';

  @override
  String get tourFinish => 'Finish';

  @override
  String tourStepCounter(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get tourStepTabs =>
      'The bar at the bottom holds the main sections: Queue, Archive, Maintenance and Filaments. Open each of them.';

  @override
  String get tourStepDrawer =>
      'Open the menu. The other sections are there: File Manager, Statistics, Projects, Model Sources and the settings.';

  @override
  String get tourStepEditPrinter =>
      'Press and hold a printer\'s name to edit the printer.';

  @override
  String get tourStepReorder =>
      'Grab the handle and drag the job to change the print order.';

  @override
  String get tourStepSwipe =>
      'Swipe a job to the left to remove it from the queue.';

  @override
  String get tourStepSelect =>
      'Press and hold a print to select several at once. File Manager and Filaments work the same way.';

  @override
  String get tourStepWall =>
      'Wall mode shows the whole farm on one screen, for example on a tablet by the printers. You open it from this menu.';

  @override
  String get tourStepStats =>
      'Statistics show filament use, costs and how many prints succeed. Tap Statistics to open them.';

  @override
  String get tourStepDone =>
      'That\'s all. Every gesture is listed in App settings → Tips, and you can run this tour again from there.';

  @override
  String get tipsTitle => 'Tips';

  @override
  String get tipsSubtitle => 'Hidden gestures and the guided tour';

  @override
  String get tipsRunTour => 'Run the guided tour';

  @override
  String get tipsEditPrinterTitle => 'Editing a printer';

  @override
  String get tipsEditPrinterBody =>
      'Press and hold the printer\'s name on its card.';

  @override
  String get tipsReorderTitle => 'Print order';

  @override
  String get tipsReorderBody =>
      'In the Queue, drag a job by the handle on its left.';

  @override
  String get tipsSwipeTitle => 'Removing';

  @override
  String get tipsSwipeBody =>
      'Swipe a job in the Queue or a print in the Archive to the left.';

  @override
  String get tipsSelectTitle => 'Selecting several';

  @override
  String get tipsSelectBody =>
      'Press and hold an item in the Archive, File Manager or Filaments.';

  @override
  String get tipsZoomTitle => 'Skipping objects';

  @override
  String get tipsZoomBody =>
      'Pinch to zoom in on the plate; double-tap to zoom back out.';

  @override
  String get tipsTrimTitle => 'Trimming a timelapse';

  @override
  String get tipsTrimBody =>
      'Drag the handles on the filmstrip; tap or drag anywhere else to move the playback position.';

  @override
  String get tipsWallTitle => 'Wall mode';

  @override
  String get tipsWallBody =>
      'On the Printers screen, open the ⋮ menu and choose Wall mode.';

  @override
  String get archiveRunsTitle => 'Print history';

  @override
  String get archiveRunsEmpty => 'This file has not been printed yet.';

  @override
  String archiveRunsBeforeLog(String status) {
    return 'Printed before Bambuddy logged each print: $status.';
  }

  @override
  String get archiveRunsPlateEmpty => 'No prints of this plate yet.';

  @override
  String get archiveRunsAllPlates => 'All plates';

  @override
  String archiveRunPlate(int plate) {
    return 'Plate $plate';
  }

  @override
  String get archiveRunNoPrinter => 'Printer removed';

  @override
  String archiveRunWithEstimate(String value, String estimate) {
    return '$value (est. $estimate)';
  }

  @override
  String archiveRunTimeVsEstimate(String value, String estimate, String delta) {
    return '$value vs. $estimate ($delta)';
  }

  @override
  String archiveRunTimeOf(String value, String estimate) {
    return '$value of $estimate';
  }

  @override
  String get archiveRunStartedEnded => 'Started / ended';

  @override
  String get archiveRunEnergy => 'Energy';

  @override
  String get archiveRunFailureReason => 'Failure reason';

  @override
  String get archiveRunStartedBy => 'Started by';

  @override
  String get archiveRunNote => 'Note on this print';

  @override
  String get archiveRunVideo => 'Timelapse video';

  @override
  String archiveRunPhotos(int count) {
    return 'Photos ($count)';
  }

  @override
  String archiveGoodCount(int count) {
    return 'Good: $count';
  }

  @override
  String archiveFailedCount(int count) {
    return 'Failed: $count';
  }

  @override
  String get archiveRunSetOutcome => 'Set outcome';

  @override
  String get archiveRunChangeOutcome => 'Change outcome';

  @override
  String get archiveRunAddNote => 'Add note';

  @override
  String get archiveRunEditNote => 'Edit note';

  @override
  String get archiveRunNoteSaved => 'Note saved';

  @override
  String get archivePlatesTitle => 'Plates';

  @override
  String archivePlateEstimate(String value) {
    return 'Estimate $value';
  }

  @override
  String archivePlateLastVsEstimate(String value) {
    return 'Last print vs. estimate: $value';
  }

  @override
  String get archivePrintThisPlate => 'Print this plate';

  @override
  String get archiveShowPlatePrints => 'Show its prints';

  @override
  String get archiveRunReprint => 'Reprint this print';

  @override
  String archiveMergeBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count groups of duplicate archives',
      one: '1 group of duplicate archives',
    );
    return '$_temp0';
  }

  @override
  String get archiveMergeButton => 'Merge';

  @override
  String get archiveMergeDismiss => 'Dismiss';

  @override
  String get archiveMergeMenu => 'Merge duplicates';

  @override
  String get archiveMergeTitle => 'Merge duplicate archives';

  @override
  String get archiveMergeEffectKeep =>
      'The oldest archive of each group stays and takes in every print of the others, with their photos, videos and files.';

  @override
  String get archiveMergeEffectLinks =>
      'The others disappear from the archives; their old links open the one they went into.';

  @override
  String get archiveMergeEffectMoney =>
      'Wallet charges and budget reservations stay where they were booked.';

  @override
  String get archiveMergeNone => 'No duplicates to merge.';

  @override
  String archiveMergeMember(String name, String date, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count prints',
      one: '1 print',
    );
    return '$name · created $date · $_temp0';
  }

  @override
  String get archiveMergeStays => 'Stays';

  @override
  String get archiveMergeWaiting => 'Left out for now';

  @override
  String get archiveMergeLeftOut => 'Left out by the merge';

  @override
  String get archiveMergeSkipBusy =>
      'In use: printing, queued or just printed. Try again later.';

  @override
  String get archiveMergeSkipConflicting =>
      'The archives carry different source or design files, or videos. Keep one by hand first.';

  @override
  String get archiveMergeSkipFailed => 'The merge failed.';

  @override
  String get archiveMergeSkipNotAGroup => 'No longer a group of duplicates.';

  @override
  String archiveMergeAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Merge $count groups',
      one: 'Merge 1 group',
    );
    return '$_temp0';
  }

  @override
  String get archiveMergeConfirmBody => 'This cannot be undone in the app.';

  @override
  String archiveMergeDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Merged $count groups.',
      one: 'Merged 1 group.',
    );
    return '$_temp0';
  }

  @override
  String archiveMergeDoneSome(int count, int left) {
    return 'Merged: $count. Left out: $left.';
  }

  @override
  String get archiveCalendarView => 'Calendar view';

  @override
  String get archiveListView => 'List view';

  @override
  String get archiveCalendarToday => 'Today';

  @override
  String get archiveCalendarPrevious => 'Previous month';

  @override
  String get archiveCalendarNext => 'Next month';

  @override
  String get archiveCalendarPrints => 'Prints this month';

  @override
  String get archiveCalendarSuccessful => 'Successful';

  @override
  String get archiveCalendarFailed => 'Failed';

  @override
  String get archiveCalendarNoPrints => 'No prints on this day';

  @override
  String get archiveCalendarSelectDay => 'Select a day to see its prints';

  @override
  String archiveCalendarDay(String date, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count prints',
      one: '1 print',
      zero: 'no prints',
    );
    return '$date: $_temp0';
  }

  @override
  String get serverSettingsWledSubtitle => 'Light presets for printer states';

  @override
  String get wledTitle => 'WLED';

  @override
  String get wledDescription =>
      'Colours and effects are set in WLED. The server only switches to the preset mapped to the printer\'s state.';

  @override
  String get wledPrinter => 'Printer';

  @override
  String get wledEnabled => 'WLED integration';

  @override
  String get wledEnabledDesc =>
      'Switch presets as this printer\'s state changes';

  @override
  String get wledUrl => 'WLED address';

  @override
  String get wledUrlRequired => 'Needed while the integration is on';

  @override
  String get wledLoadPresets => 'Load presets';

  @override
  String get wledTestConnection => 'Test connection';

  @override
  String wledConnected(String name) {
    return 'Connected to $name';
  }

  @override
  String wledConnectedVersion(String name, String version) {
    return 'Connected to $name, version $version';
  }

  @override
  String get wledUnreachable => 'WLED did not answer';

  @override
  String wledPresetsLoaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count presets loaded',
      one: '1 preset loaded',
      zero: 'WLED has no presets',
    );
    return '$_temp0';
  }

  @override
  String get wledPresetsOffline =>
      'WLED is unreachable. Saved presets are kept.';

  @override
  String get wledMappingHeader => 'Preset per state';

  @override
  String get wledSegmentHint =>
      'When you create a preset in WLED, select its segment and turn on “Checked segments only”.';

  @override
  String get wledNoPreset => 'No preset';

  @override
  String wledPresetSaved(int id) {
    return 'Saved preset $id';
  }

  @override
  String wledPresetOption(String name, int id) {
    return '$name ($id)';
  }

  @override
  String wledTestPreset(String state) {
    return 'Test preset for $state';
  }

  @override
  String get wledPresetTested => 'Preset switched on';

  @override
  String get wledPresetTestFailed => 'WLED did not switch the preset';

  @override
  String get wledFinishedTimeout => 'Back to Idle after (seconds)';

  @override
  String get wledFinishedTimeoutHint =>
      'Seconds after a print finishes before the Idle preset takes over. 0 turns this off.';

  @override
  String get wledFinishedTimeoutInvalid => 'A whole number from 0 to 86400';

  @override
  String get wledSave => 'Save';

  @override
  String get wledSaved => 'WLED settings saved';

  @override
  String wledRefused(String reason) {
    return 'Not accepted: $reason';
  }

  @override
  String get wledNoPrinters => 'No printers to set up';

  @override
  String get wledStateIdle => 'Idle';

  @override
  String get wledStatePrepare => 'Preparing';

  @override
  String get wledStatePrinting => 'Printing';

  @override
  String get wledStatePaused => 'Paused';

  @override
  String get wledStateFinished => 'Finished';

  @override
  String get wledStateError => 'Failed';

  @override
  String get wledStateQueueWaiting => 'Waiting for the plate to be cleared';

  @override
  String get wledStateFilamentProblem => 'Filament problem';

  @override
  String get wledStateHmsError => 'HMS error';

  @override
  String get wledStateOffline => 'Offline';

  @override
  String get fmMoveBlockedCurrent => 'Already here';

  @override
  String get fmMoveBlockedSelf => 'The folder being moved';

  @override
  String get fmMoveBlockedInside => 'Inside the folder being moved';

  @override
  String get fmMoveBlockedExternal => 'External folder';

  @override
  String get fmMoveBlockedNotWritable => 'Not yours and not shared';

  @override
  String get fmMoveBlockedReadOnly => 'Read-only folder';

  @override
  String get fmNotMoved => 'File not moved';

  @override
  String fmNotMovedReason(String reason) {
    return 'File not moved: $reason';
  }

  @override
  String get aiDetectionSafe => 'Safe';

  @override
  String get aiDetectionWarning => 'Warning';

  @override
  String get aiDetectionFailure => 'Failure';

  @override
  String get aiDetectionNotChecking => 'Not checking';

  @override
  String get aiDetectionStarting => 'Starting';

  @override
  String aiDetectionTipStatus(String status) {
    return 'AI failure detection: $status';
  }

  @override
  String aiDetectionTipScore(String status, String score) {
    return 'AI failure detection: $status (score $score)';
  }

  @override
  String aiDetectionTipQuality(String status, int quality) {
    return 'AI failure detection: $status (print quality $quality/10)';
  }

  @override
  String aiDetectionTipError(String reason) {
    return 'AI failure detection is not checking this print: $reason';
  }

  @override
  String get aiDetectionTipErrorNoReason =>
      'AI failure detection is not checking this print';

  @override
  String get aiDetectionTipStarting =>
      'AI failure detection: waiting for the first result';

  @override
  String get aiDetectionLimitReached => 'usage limit reached';

  @override
  String notifLowStockTitle(String percent) {
    return 'Low filament below $percent%';
  }

  @override
  String get notifLowStockDesc =>
      'Set on the server for everyone. A spool\'s own threshold wins.';

  @override
  String get notifLowStockEdit => 'Change the low filament threshold';

  @override
  String get notifLowStockInputLabel => 'Percent of the label weight';

  @override
  String get notifLowStockInvalid => 'Enter a number from 0.1 to 99.9.';

  @override
  String get pandaBreath => 'Panda Breath';

  @override
  String get pandaBreathSent => 'Sent to the Panda Breath';

  @override
  String get pandaBreathOffline => 'Heater offline';

  @override
  String get pandaBreathTurnOn => 'Turn on';

  @override
  String get pandaBreathTurnOff => 'Turn off';

  @override
  String get pandaBreathMode => 'Mode';

  @override
  String get pandaBreathModeOn => 'Always on';

  @override
  String get pandaBreathModeDrying => 'Drying';

  @override
  String pandaBreathDryingLeft(int minutes) {
    return 'Drying, $minutes min left';
  }

  @override
  String pandaBreathTarget(int max) {
    return 'Target temperature 0–$max °C';
  }

  @override
  String get queueSettingsDispatchLabel => 'Printer for any-model jobs';

  @override
  String get queueSettingsDispatchDesc =>
      'Which printer takes a job queued for a whole model. Busy or offline ones are skipped.';

  @override
  String get queueSettingsDispatchFewestHours => 'Fewest print hours';

  @override
  String get queueSettingsDispatchMostHours => 'Most print hours';

  @override
  String get queueSettingsDispatchLeastRecentlyUsed => 'Idle the longest';

  @override
  String get queueSettingsDispatchPriority => 'Printer priority';

  @override
  String get editPrinterDispatchPriority => 'Priority for any-model jobs';

  @override
  String get editPrinterDispatchPriorityHelp =>
      'Lowest number goes first, empty goes last. Applies when any-model jobs go by printer priority.';

  @override
  String get editPrinterDispatchPriorityInvalid =>
      'Enter a whole number from 0 to 100000';

  @override
  String nozzleSheetTitle(int position) {
    return 'Position $position';
  }

  @override
  String get nozzleSectionTitle => 'Nozzle';

  @override
  String get nozzleLabelDiameter => 'Diameter';

  @override
  String get nozzleLabelType => 'Type';

  @override
  String get nozzleLabelFlow => 'Flow';

  @override
  String get nozzleLabelStatus => 'Status';

  @override
  String get nozzleLabelWear => 'Wear';

  @override
  String get nozzleLabelPrintTime => 'Print time';

  @override
  String get nozzleLabelMaxTemp => 'Max temp';

  @override
  String get nozzleLabelSerial => 'Serial';

  @override
  String get nozzleLabelFilament => 'Filament';

  @override
  String get nozzleMaterialStainless => 'Stainless steel';

  @override
  String get nozzleMaterialHardened => 'Hardened steel';

  @override
  String get nozzleMaterialTungsten => 'Tungsten carbide';

  @override
  String get nozzleStatusDocked => 'Docked';

  @override
  String get nozzleStatusMounted => 'On the toolhead';

  @override
  String nozzleWearValue(int percent) {
    return '$percent%';
  }

  @override
  String nozzleMaxTempValue(int degrees) {
    return '$degrees °C';
  }

  @override
  String nozzleDiameterValue(String diameter) {
    return '$diameter mm';
  }

  @override
  String get errEdgeAccessRequired => 'The server is behind Cloudflare Access';

  @override
  String get errEdgeAccessRejected =>
      'Cloudflare Access did not accept the saved credential';

  @override
  String get edgeAccessTitle => 'Cloudflare Access';

  @override
  String get edgeAccessSetUp => 'Set up';

  @override
  String get edgeAccessServiceToken => 'Service token';

  @override
  String get edgeAccessServiceTokenHint =>
      'Works in the background, so alerts and the watch keep working.';

  @override
  String get edgeAccessClientId => 'Client ID';

  @override
  String get edgeAccessClientSecret => 'Client secret';

  @override
  String edgeAccessFor(String host) {
    return 'For $host';
  }

  @override
  String edgeAccessConfigured(String host) {
    return 'Service token for $host';
  }

  @override
  String get edgeAccessSave => 'Save';

  @override
  String get edgeAccessRemove => 'Remove';

  @override
  String get edgeAccessRemoveTitle => 'Remove Cloudflare Access?';

  @override
  String get edgeAccessRemoveMessage =>
      'The app cannot reach this server until you set it up again.';

  @override
  String get edgeAccessRecommended => 'Recommended';

  @override
  String get edgeAccessBrowser => 'Browser sign-in';

  @override
  String get edgeAccessBrowserHint => 'Expires. You sign in again by hand.';

  @override
  String get edgeAccessSignIn => 'Sign in';

  @override
  String get edgeAccessWarnTitle => 'Browser sign-in expires';

  @override
  String get edgeAccessWarnMessage =>
      'When the Cloudflare session ends, alerts, the ongoing notification, widgets and the watch stop working until you sign in again. A service token needs no sign-in. Some providers, Google among them, refuse sign-in in an embedded browser; use a service token then.';

  @override
  String get edgeAccessWarnConfirm => 'Continue anyway';

  @override
  String get edgeAccessWarnUseToken => 'Use service token';

  @override
  String get edgeAccessSignInFailed => 'The page did not load.';

  @override
  String edgeAccessConfiguredBrowser(String host) {
    return 'Browser sign-in for $host';
  }

  @override
  String get notifEdgeSessionTitle => 'Cloudflare session expired';

  @override
  String get notifEdgeSessionBody =>
      'Alerts are off. Sign in again to turn them back on.';

  @override
  String get notifEvtEdgeSession => 'Cloudflare Access';

  @override
  String get notifEvtEdgeSessionDesc =>
      'When Cloudflare stops accepting the app\'s sign-in or service token and alerts stop';

  @override
  String get edgeSessionBanner => 'Cloudflare session expired';

  @override
  String get notifEdgeTokenTitle => 'Cloudflare refused the service token';

  @override
  String get notifEdgeTokenBody =>
      'Alerts are off. Replace the service token to turn them back on.';

  @override
  String get edgeTokenBanner => 'Cloudflare refused the service token';

  @override
  String get amsUnloadAll => 'Unload all';

  @override
  String get amsUnloadAllTitle => 'Unload all slots?';

  @override
  String amsUnloadAllMessage(String unit) {
    return 'The printer unloads every loaded slot of the $unit, one after another. When it asks, pull the filament back out of the $unit by hand, so stay at the printer.';
  }

  @override
  String amsUnloadAllStarted(String unit) {
    return 'Unloading all loaded slots. When the printer asks, pull the filament out of the $unit by hand.';
  }

  @override
  String get amsUnloadAllNoneLoaded => 'No slot has its filament in a hotend';

  @override
  String queueDuplicateAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Added $count copies to the end of the queue',
      one: 'Added 1 copy to the end of the queue',
    );
    return '$_temp0';
  }

  @override
  String queueDuplicateSkipped(int count, int skipped) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Added $count copies',
      one: 'Added 1 copy',
    );
    String _temp1 = intl.Intl.pluralLogic(
      skipped,
      locale: localeName,
      other: '$skipped jobs can\'t be duplicated',
      one: '1 job can\'t be duplicated',
    );
    return '$_temp0; $_temp1';
  }

  @override
  String get queueDuplicateNone => 'None of these can be duplicated';

  @override
  String get queueDuplicate => 'Duplicate';

  @override
  String get maintenanceLog => 'Maintenance log';

  @override
  String maintenanceLogTitle(String printer) {
    return 'Log · $printer';
  }

  @override
  String get maintenanceLogEmpty =>
      'No maintenance has been logged for this printer yet';

  @override
  String maintenanceLogLoadMore(int shown, int total) {
    return 'Load more · $shown of $total';
  }

  @override
  String maintenanceLogHours(int hours) {
    return '$hours h';
  }

  @override
  String get maintenanceLogExportPrinter => 'Export CSV, this printer';

  @override
  String get maintenanceLogExportAll => 'Export CSV, all printers';

  @override
  String get maintenanceLogCleanUpPrinter => 'Clean up, this printer…';

  @override
  String get maintenanceLogCleanUpAll => 'Clean up, all printers…';

  @override
  String maintenanceLogSaved(String name) {
    return 'Log saved: $name';
  }

  @override
  String get maintenanceLogCleanUpTitle => 'Delete old log entries?';

  @override
  String maintenanceLogCleanUpMessage(String printer) {
    return 'Permanently deletes the entries of $printer older than the age you choose. The last day always stays, and the tasks\' counters are not changed. Export the log first to keep a copy.';
  }

  @override
  String get maintenanceLogCleanUpMessageAll =>
      'Permanently deletes the entries of every printer you can see that are older than the age you choose. The last day always stays, and the tasks\' counters are not changed. Export the log first to keep a copy.';

  @override
  String maintenanceLogAge(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '$days day',
    );
    return '$_temp0';
  }

  @override
  String maintenanceLogCleanedUp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Deleted $count entries',
      one: 'Deleted 1 entry',
      zero: 'No entries deleted',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceLogDeleteEntryTitle => 'Delete this log entry?';

  @override
  String maintenanceLogDeleteEntryMessage(String task, String date) {
    return '“$task” from $date is permanently removed from the log. The task\'s last reset stays as it is: deleting the entry does not undo it.';
  }

  @override
  String get maintenanceLogEntryDeleted => 'Log entry deleted';

  @override
  String get maintenanceLogDelete => 'Delete';

  @override
  String get maintenanceLogYear => '1 year';

  @override
  String get spoolScanTitle => 'Scan a spool';

  @override
  String get spoolScanModeCamera => 'Camera';

  @override
  String get spoolScanModeNfc => 'NFC';

  @override
  String get spoolScanNfcHint => 'Hold the spool to the back of the phone';

  @override
  String get spoolScanNfcHelp =>
      'Its tag is read where the NFC antenna is, usually near the camera.';

  @override
  String get spoolScanNfcOff => 'NFC is off';

  @override
  String get spoolScanNfcOffHelp =>
      'Turn it on in the system settings to scan tags.';

  @override
  String get spoolScanNfcOpenSettings => 'Open settings';

  @override
  String get spoolScanTagUnknown => 'No spool has this tag';

  @override
  String spoolScanTagUnknownHelp(String tag) {
    return 'Tag $tag is not linked to any spool in Filaments. Link it with SpoolBuddy, then try again.';
  }

  @override
  String spoolScanOpening(String name) {
    return 'Opening $name';
  }

  @override
  String get maintenanceLogPrinter => 'Printer';

  @override
  String get externalSpoolShort => 'E';

  @override
  String get announcementsSourceMobile => 'Mobile app';

  @override
  String get appUpdateTitle => 'New app version available';

  @override
  String get appUpdateBody => 'Available on Google Play.';

  @override
  String get appUpdateDownloading => 'Downloading…';

  @override
  String get appUpdateButton => 'Update';

  @override
  String get appUpdateReady => 'Update downloaded';

  @override
  String get appUpdateRestart => 'Restart';

  @override
  String get mwBrowse => 'Browse MakerWorld';

  @override
  String get mwOrPaste => 'Or paste a model link';

  @override
  String get mwImportToBambuddy => 'Import to Bambuddy';

  @override
  String get mwSelectedOnMakerworld => 'Selected on MakerWorld';

  @override
  String get mwNotAModel => 'Open a model page first';

  @override
  String get mappingAuto => 'Auto';

  @override
  String get mappingNeedsShort => 'Needs:';

  @override
  String amsLoadAms3pEmpty(int slot) {
    return 'Slot $slot holds no filament. Put a spool in the slot, set its filament, then load again.';
  }

  @override
  String get maintenanceIntervalPrints => 'Number of prints';

  @override
  String get maintenanceIntervalGrams => 'Filament (g)';

  @override
  String maintenanceEveryPrints(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count prints',
      one: 'Every print',
    );
    return '$_temp0';
  }

  @override
  String maintenanceEveryWeight(String weight) {
    return 'Every $weight';
  }

  @override
  String maintenanceDurationPrints(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count prints',
      one: '$count print',
    );
    return '$_temp0';
  }

  @override
  String maintenanceDurationDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '$count day',
    );
    return '$_temp0';
  }

  @override
  String maintenanceDurationWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weeks',
      one: '$count week',
    );
    return '$_temp0';
  }

  @override
  String maintenanceDurationMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count months',
      one: '$count month',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceDueToday => 'Due today';

  @override
  String get maintenanceOverdueNow => 'Overdue';

  @override
  String maintenanceTimeLeft(String duration) {
    return '$duration left';
  }

  @override
  String get maintenanceDisabled => 'Disabled';

  @override
  String archivePurgeFavoritesKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count favorites are kept',
      one: '1 favorite is kept',
    );
    return '$_temp0';
  }

  @override
  String get inventorySpoolAssignedWaitsPrinter =>
      'Assigned. The slot will be configured when the printer is back online.';

  @override
  String get inventorySpoolAssignedWaitsSpool =>
      'Assigned. The slot will be configured when you insert the spool.';

  @override
  String get queueSettingsRereadSpoolsTitle => 'Read new spools before a job';

  @override
  String get queueSettingsRereadSpoolsDesc =>
      'Reads AMS spools loaded during a print. Holds the printer for up to 2 minutes.';

  @override
  String get printerCardLayoutTitle => 'Printer card layout';

  @override
  String get printerCardLayoutPreview =>
      'Printers screen with one printer and an AMS';

  @override
  String get printerCardLayoutStandard => 'Standard';

  @override
  String get printerCardLayoutStandardDesc =>
      'Labelled controls. Filament under Details.';

  @override
  String get printerCardLayoutDense => 'Dense';

  @override
  String get printerCardLayoutDenseDesc =>
      'State in the printer icon, tools in one row, filament always shown.';

  @override
  String get ctrlFans => 'Fans';

  @override
  String get amsViewTitle => 'AMS filament view';

  @override
  String get amsViewHint =>
      'How the filament slots are drawn on every printer card.';

  @override
  String get amsViewList => 'Detailed list';

  @override
  String get amsViewListDesc => 'One line per slot with the filament name.';

  @override
  String get amsViewTiles => 'Tiles';

  @override
  String get amsViewTilesDesc => 'Colour, material, name and amount.';

  @override
  String get amsViewShort => 'Short tiles';

  @override
  String get amsViewShortDesc => 'Colour, material and amount, no name.';

  @override
  String get amsQuickLook => 'Detailed filament list';

  @override
  String get editPrinterPlateClear => 'Require plate clear';

  @override
  String get editPrinterPlateClearFollowOn => 'Follow setting (on)';

  @override
  String get editPrinterPlateClearFollowOff => 'Follow setting (off)';

  @override
  String get editPrinterPlateClearOn => 'On';

  @override
  String get editPrinterPlateClearOff => 'Off';

  @override
  String get editPrinterPlateClearHelp =>
      'Overrides the server setting for this printer. Off suits a printer with an automatic plate changer.';

  @override
  String get editPrinterPlateCapacity => 'Plate changer capacity';

  @override
  String get editPrinterPlateCapacityHelp =>
      'Plates the changer holds. Leave empty for no changer.';

  @override
  String get editPrinterPlateCapacityInvalid =>
      'Enter a whole number from 1 to 999';

  @override
  String get editPrinterPlateShowCount => 'Show the count on the card';

  @override
  String get editPrinterPlateShowCountHelp =>
      'An empty changer is shown regardless.';

  @override
  String get plateRefillAction => 'Refill';

  @override
  String get plateRefillTitle => 'Refill the plate changer?';

  @override
  String plateRefillBody(String printer, int capacity) {
    return 'Sets the count of $printer back to $capacity. Queued jobs for this printer start again.';
  }

  @override
  String get plateRefilledSnack => 'Plate changer refilled';

  @override
  String plateChangerLast(int remaining, int capacity) {
    return 'Last plate · $remaining/$capacity';
  }

  @override
  String plateChangerEmpty(int remaining, int capacity) {
    return 'Changer empty · $remaining/$capacity';
  }

  @override
  String plateChangerLabel(int remaining, int capacity) {
    return 'Plate changer: $remaining of $capacity left. Tap to refill.';
  }

  @override
  String get queueOptClearsPlate => 'Clears its plate';

  @override
  String get queueClearsPlateSome => 'Clears its plate on some printers';

  @override
  String get queueTodoTab => 'To do';

  @override
  String queueTodoTabLabel(int count) {
    return 'To do: $count';
  }

  @override
  String get queueTodoEmpty =>
      'Nothing to do. The queue is not waiting on anyone.';

  @override
  String get queueTodoPlateClear => 'Confirm the plate is clear';

  @override
  String get queueTodoPlateChangerEmpty => 'Plate changer empty';

  @override
  String get queueTodoLoadFilament => 'Load filament';

  @override
  String queueTodoLoadFilamentOn(String printers) {
    return 'Load filament on $printers';
  }

  @override
  String get queueTodoReplaceSpool => 'Replace spool';

  @override
  String queueTodoReplaceSpoolOn(String printers) {
    return 'Replace spool on $printers';
  }

  @override
  String get queueTodoOr => 'or';

  @override
  String get queueTodoStartStaged => 'Start the staged job';

  @override
  String get queueTodoSensor => 'Blocked by a sensor';

  @override
  String get queueTodoPowerOnFailed => 'Printer did not power on';

  @override
  String get queueTodoUnknown => 'Needs attention';

  @override
  String queueTodoJobs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jobs',
      one: '1 job',
    );
    return '$_temp0';
  }

  @override
  String get queueTodoNoStock => 'none left in inventory';

  @override
  String queueTodoShortPlain(String filament) {
    return 'Not enough $filament';
  }

  @override
  String queueTodoShortIn(String filament, String slots) {
    return 'Not enough $filament in $slots';
  }

  @override
  String queueTodoShortHas(String filament, String slots, int remaining) {
    return 'Not enough $filament: $slots has $remaining g';
  }

  @override
  String queueTodoShortNeeds(
    String filament,
    String slots,
    int remaining,
    int required,
  ) {
    return 'Not enough $filament: $slots has $remaining g, the job needs $required g';
  }

  @override
  String queuePrinterWrongGcode(String model) {
    return 'incompatible with $model G-code';
  }

  @override
  String queuePrinterWrongGcodeNote(String sliced, String model) {
    return 'Sliced for $sliced, cannot print on $model';
  }

  @override
  String get wearPrinterOtherModel => 'Other model';

  @override
  String get inventoryFieldNozzleMin => 'Nozzle min.';

  @override
  String get inventoryFieldNozzleMax => 'Max.';

  @override
  String get inventoryNozzleFromPreset => 'From preset';

  @override
  String get inventoryNozzleIncomplete => 'Enter both temperatures or neither';

  @override
  String get inventoryNozzleInvalid =>
      'Whole degrees 1–500, min. not above max.';

  @override
  String get sliceNozzle => 'Nozzle';

  @override
  String get sliceNozzles => 'Nozzles';

  @override
  String sliceNozzleAsFitted(String name) {
    return 'As fitted on $name';
  }

  @override
  String get sliceNozzleFlowUnknown => 'No printer reports its flow';

  @override
  String get sliceNozzleFlowSection => 'Flow';

  @override
  String get sliceNozzleSideSection => 'Side per filament';

  @override
  String get sliceSideLeft => 'Left';

  @override
  String get sliceSideRight => 'Right';

  @override
  String get sliceSideAuto => 'Auto';

  @override
  String sliceSideAutoTo(String side) {
    return 'Auto: $side';
  }

  @override
  String sliceNozzleMisfit(String printer, String size, String profile) {
    return '$printer has a $size mm nozzle there, the profile is for $profile mm';
  }

  @override
  String sliceNozzleMisfitRow(
    String n,
    String side,
    String size,
    String profile,
  ) {
    return 'Filament $n, $side: $size mm nozzle, profile $profile mm';
  }

  @override
  String get queueLabelField => 'Label';

  @override
  String get queueLabelPlaceholder => 'e.g. #7652';

  @override
  String get queueLabelFilterHint => 'Filter by label';

  @override
  String get queueLabelSet => 'Set to';

  @override
  String get queueLabelRemove => 'Remove';

  @override
  String queueLabelSemantic(String label) {
    return 'Label: $label';
  }

  @override
  String queueHistoryClearLabelledMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Remove the $count jobs shown by this filter from the history?',
      one: 'Remove the 1 job shown by this filter from the history?',
    );
    return '$_temp0';
  }

  @override
  String projectFileDoneOfTarget(int done, int target) {
    return 'Done $done / $target';
  }

  @override
  String projectFileDoneCount(int count) {
    return 'Done: $count';
  }

  @override
  String projectFilePrinting(int count) {
    return '$count printing';
  }

  @override
  String projectFileQueued(int count) {
    return '$count queued';
  }

  @override
  String projectFileFailed(int count) {
    return '$count failed';
  }

  @override
  String projectFileRejected(int count) {
    return '$count rejected';
  }

  @override
  String projectPlannedSets(int count) {
    return '$count planned';
  }

  @override
  String get projectFileFilterLabel => 'Print status';

  @override
  String get projectFileFilterAll => 'All';

  @override
  String get projectFileFilterNotStarted => 'Not started';

  @override
  String get projectFileFilterQueued => 'Queued';

  @override
  String get projectFileFilterPrinting => 'Printing';

  @override
  String get projectFileFilterFailed => 'Failed';

  @override
  String get projectFileFilterDone => 'Done';

  @override
  String get projectFileFilterRemaining => 'Remaining';

  @override
  String projectFileFilterOption(String name, int count) {
    return '$name ($count)';
  }

  @override
  String get projectFileFilterNoMatch => 'No files match the filter.';

  @override
  String get queueVersions => 'Versions';

  @override
  String get queueVersionsNote =>
      'These versions were set when the job was queued. Cancel it and queue it again to change them.';

  @override
  String get fmVersionsDeleteAll => 'Delete all versions';

  @override
  String fmVersionsDeleteConfirm(int count, String name) {
    return 'This deletes all $count versions of “$name”.';
  }

  @override
  String fmVersionsDeleteElsewhere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count of them are in other folders.',
      one: '$count of them is in another folder.',
    );
    return '$_temp0';
  }

  @override
  String fmVersionsUngroupConfirm(int count, String name) {
    return 'The $count versions of “$name” become separate files again. No file is deleted.';
  }

  @override
  String get fmVersionsRemove => 'Remove from group';

  @override
  String get fmVersionsRemoved => 'Removed from the group';

  @override
  String get fmVersionsLocked => 'You may not change this group';

  @override
  String get fmVersionsDeleteDenied => 'You may not delete every version';

  @override
  String fmVersionsInFolder(String folder) {
    return 'in $folder';
  }

  @override
  String get fmVersionsInRoot => 'in the library root';

  @override
  String get fmVersionsElsewhere => 'in another folder';

  @override
  String get fmVersionsMixed => 'Mixed';

  @override
  String get fmVersionsPartialTitle => 'Add as one job?';

  @override
  String fmVersionsPartialMessage(int selected, int total, String name) {
    return '$selected of $total versions of “$name” are selected. Add all $total as one job with printer alternatives?';
  }

  @override
  String get fmVersionsAsOneJob => 'As one job';

  @override
  String get fmVersionsSelectedOnly => 'Selected only';

  @override
  String get preheatHeating => 'Preheating';

  @override
  String get preheatSoaking => 'Heat soak';

  @override
  String preheatSoakLeft(String time) {
    return '$time left';
  }

  @override
  String preheatBed(String now, int target) {
    return 'Bed $now / $target °C';
  }

  @override
  String preheatChamber(String now, int target) {
    return 'Chamber $now / $target °C';
  }

  @override
  String get preheatStartNow => 'Start now';

  @override
  String get preheatGone => 'The job is no longer preheating';

  @override
  String preheatShortChamber(int reached, int target) {
    return 'Chamber reached $reached of $target °C, starting anyway';
  }

  @override
  String preheatShortBed(int reached, int target) {
    return 'Bed reached $reached of $target °C, starting anyway';
  }

  @override
  String preheatNoteChamber(int minutes, int reached, int target) {
    return 'After $minutes min of preheating the chamber was at $reached of $target °C. Sent anyway.';
  }

  @override
  String preheatNoteBed(int minutes, int reached, int target) {
    return 'After $minutes min of preheating the bed was at $reached of $target °C. Sent anyway.';
  }

  @override
  String get threedfpDescription =>
      'Look up filaments by barcode and see store prices with a Reorder link in the spool form. Every user connects their own account; a free account allows 100 lookups a month.';

  @override
  String get threedfpConnected => 'Connected';

  @override
  String threedfpConnectedAs(String email) {
    return 'Connected as $email';
  }

  @override
  String get threedfpConnectedToast => 'Connected to 3D Filament Profiles';

  @override
  String threedfpPlan(String plan) {
    return 'Plan: $plan';
  }

  @override
  String get threedfpPlanFree => 'Free';

  @override
  String get threedfpPlanApi => 'API access';

  @override
  String threedfpQuota(int remaining, int limit) {
    return '$remaining of $limit requests left this month';
  }

  @override
  String get threedfpSyncNeedsApi =>
      'Spool sync needs API access on 3D Filament Profiles.';

  @override
  String get threedfpUpgrade => 'Get API access';

  @override
  String get threedfpDisconnect => 'Disconnect';

  @override
  String get threedfpDisconnected => 'Disconnected from 3D Filament Profiles';

  @override
  String get threedfpDeviceInstruction =>
      'Open 3D Filament Profiles, check that it shows this code, and approve. Bambuddy connects as soon as you do.';

  @override
  String get threedfpDeviceOpen => 'Open 3D Filament Profiles';

  @override
  String threedfpDeviceWaiting(String time) {
    return 'Waiting for approval… (code expires in $time)';
  }

  @override
  String get threedfpStartFailed =>
      'Could not start connecting to 3D Filament Profiles.';

  @override
  String get threedfpDenied =>
      'The connection was denied on 3D Filament Profiles.';

  @override
  String get threedfpExpired => 'The code expired. Tap Connect to try again.';

  @override
  String get threedfpPollFailed =>
      'Lost contact while waiting for approval. Please try again.';

  @override
  String get threedfpAccountFailed =>
      'Could not load the account details from 3D Filament Profiles.';

  @override
  String get threedfpDisconnectFailed =>
      'Could not disconnect from 3D Filament Profiles.';

  @override
  String get threedfpPlaceholder => 'Barcode, filament ID or link';

  @override
  String get threedfpLookup => 'Look up';

  @override
  String get threedfpPick => 'Several filaments match. Pick one:';

  @override
  String get threedfpNoResults => 'Nothing found on 3D Filament Profiles.';

  @override
  String get threedfpApplied => 'Filled in from 3D Filament Profiles';

  @override
  String threedfpLinkedTo(int id) {
    return 'Linked to 3D Filament Profiles filament #$id';
  }

  @override
  String get threedfpViewOn => 'View on 3D Filament Profiles';

  @override
  String get threedfpUnlink => 'Unlink';

  @override
  String get threedfpReorder => 'Reorder';

  @override
  String get threedfpNoStores => 'No store price known.';

  @override
  String get threedfpDiscontinued => 'Discontinued';

  @override
  String get threedfpInStock => 'in stock';

  @override
  String get threedfpOutOfStock => 'out of stock';

  @override
  String get threedfpLinkSaveFailed =>
      'The spool was saved, but its 3D Filament Profiles link was not.';

  @override
  String get threedfpErrorDisconnected =>
      '3D Filament Profiles no longer accepts the connection. Connect again in Settings.';

  @override
  String get threedfpErrorNoAccess =>
      'Your 3D Filament Profiles plan does not include this.';

  @override
  String get threedfpErrorRateLimited =>
      'The 3D Filament Profiles request limit is reached. Try again later.';

  @override
  String get threedfpErrorBadQuery =>
      'Enter a barcode, a filament ID or a link to a filament.';

  @override
  String get threedfpErrorFailed =>
      '3D Filament Profiles could not be reached.';

  @override
  String get serverSettingsThreedfpSubtitle =>
      'Filament lookup by barcode and shop prices';

  @override
  String get threedfpConnect => 'Connect';

  @override
  String get threedfpConnectHint =>
      'Connect it in server settings to look spools up';

  @override
  String get threedfpFill => 'Fill from a barcode, ID or link';

  @override
  String get threedfpScan => 'Scan barcode';

  @override
  String get threedfpScanHint =>
      'Point the camera at the barcode on the box or spool';

  @override
  String threedfpShops(int count) {
    return 'Shops: $count';
  }

  @override
  String get threedfpSearchAnother => 'Search another';

  @override
  String get threedfpTitle => '3D Filament Profiles';

  @override
  String get threedfpLinkReadFailed =>
      'The link of this spool could not be read. Tap to retry.';

  @override
  String get cameraNoPermission => 'You do not have permission to view cameras';

  @override
  String get cameraOwnPrintOnly =>
      'You can only watch the camera while a print you queued is running here';

  @override
  String get groupCameraViewOwnHint =>
      'Only while the printer runs a print they queued themselves.';

  @override
  String get queueSettingsInventoryColoursTitle => 'Show inventory colours';

  @override
  String get queueSettingsInventoryColoursDesc =>
      'Offers inventory colours no printer has loaded, with their stock, when a job targets any printer of a model.';

  @override
  String get queueOverrideGroupLoaded => 'Loaded now';

  @override
  String get queueOverrideGroupInventory => 'In inventory, not loaded';

  @override
  String get queueOverrideGroupSaved => 'Saved with this job';

  @override
  String queueStockSpools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count spools',
      one: '1 spool',
    );
    return '$_temp0';
  }

  @override
  String get queueStockNone => 'none left in inventory';

  @override
  String get queueStockNoneWarning =>
      'None of this filament is left in the inventory.';

  @override
  String get queueStockNoneWaits => 'The job will wait until it is loaded.';

  @override
  String queueStockShortWarning(int required, int remaining) {
    return 'This job needs $required g of this filament; the inventory has $remaining g.';
  }

  @override
  String get notifEvtFilamentWait => 'Job waiting for filament';

  @override
  String get notifEvtFilamentWaitDesc =>
      'A queued job needs filament loaded or bought';

  @override
  String get notifFilamentWaitWhen => 'Filament alert';

  @override
  String get notifFilamentWaitAlways => 'Always';

  @override
  String get notifFilamentWaitNoStock => 'None in stock';

  @override
  String get notifFilamentWaitNeedsSetting =>
      'Only sent while “Show inventory colours” is on.';

  @override
  String get notifFilamentOutOfStockTitle => 'Filament out of stock';

  @override
  String notifFilamentWaitLoadBody(
    String jobs,
    String printer,
    String filament,
  ) {
    return '$jobs ($printer): load $filament';
  }

  @override
  String notifFilamentWaitNoStockBody(
    String jobs,
    String printer,
    String filament,
  ) {
    return '$jobs ($printer) is waiting for $filament';
  }

  @override
  String notifFilamentWaitShortBody(
    String jobs,
    String printer,
    String detail,
  ) {
    return '$jobs ($printer): $detail';
  }

  @override
  String filamentBlockedSlot(String filament) {
    return 'Your group can\'t use $filament';
  }

  @override
  String filamentBlockedFile(String filaments) {
    return 'This file uses a filament your group can\'t print with: $filaments';
  }

  @override
  String get mappingStatusBlocked => 'Blocked';

  @override
  String get groupFilamentsTitle => 'Filament access';

  @override
  String get groupFilamentsAdmins =>
      'Administrators can always use every filament.';

  @override
  String get groupFilamentsLimit => 'Limit filaments';

  @override
  String get groupFilamentsOpen =>
      'Not limited: members may print with any filament.';

  @override
  String get groupFilamentsBlockMode => 'Block these filaments';

  @override
  String get groupFilamentsAllowMode => 'Allow only these filaments';

  @override
  String get groupFilamentsMaterial => 'Material type';

  @override
  String get groupFilamentsId => 'Filament ID';

  @override
  String get groupFilamentsValue => 'Rule value';

  @override
  String get groupFilamentsMaterialExample => 'e.g. PETG';

  @override
  String get groupFilamentsIdExample => 'e.g. GFG03';

  @override
  String get groupFilamentsAddRule => 'Add rule';

  @override
  String groupFilamentsRemoveRule(String value) {
    return 'Remove $value';
  }

  @override
  String get groupFilamentsNoRules => 'No rules yet.';

  @override
  String get groupFilamentsEmptyAllow =>
      'With no rules, an allow list blocks every filament.';

  @override
  String get groupFilamentsHint =>
      'A material type matches by its name (PETG does not match PETG-CF); PA-CF, PA12-CF and PAHT-CF count as one material, as the printer treats them. A filament ID is the slicer preset ID, e.g. GFG03 for Bambu PETG Matte. A member may use a filament if any of their limited groups allows it.';

  @override
  String get groupFilamentsSummaryOpen => 'Not limited';

  @override
  String groupFilamentsSummaryBlock(String values) {
    return 'Blocks: $values';
  }

  @override
  String groupFilamentsSummaryAllow(String values) {
    return 'Only: $values';
  }

  @override
  String get groupFilamentsDone => 'Done';

  @override
  String get nozzleFlowTpuHigh => 'TPU High Flow';

  @override
  String get nozzleFlowTpu285 => 'TPU 2.85 mm';

  @override
  String get nozzleFlowE3dHigh => 'E3D High Flow';

  @override
  String get serverLabelPrinterSubtitle =>
      'Brother QL on the server\'s network, for everyone';

  @override
  String get serverLabelPrinterType => 'Printer type';

  @override
  String get serverLabelPrinterOff => 'Off';

  @override
  String get serverLabelPrinterBrotherQl => 'Brother QL (network)';

  @override
  String get serverLabelPrinterAddress => 'Address';

  @override
  String get serverLabelPrinterModel => 'Printer model';

  @override
  String get serverLabelPrinterTape => 'Loaded tape';

  @override
  String get serverLabelPrinterTest => 'Test print';

  @override
  String get serverLabelPrinterTestSent => 'Test label sent.';

  @override
  String serverLabelPrinterTestAnswered(int width, String media) {
    return 'Test label sent. Printer answered: $width mm $media tape';
  }

  @override
  String serverLabelPrinterTestErrors(String errors) {
    return 'Printer reports: $errors';
  }

  @override
  String get serverLabelPrinterSaved => 'Label printer saved';

  @override
  String get labelRollTemplate => 'Roll (label printer tape)';

  @override
  String get labelRollTemplateHint =>
      'Continuous tape cut to the length you choose.';

  @override
  String get labelRollMedia => 'Media size';

  @override
  String get labelRollLength => 'Length (mm)';

  @override
  String labelRollLengthInvalid(int min, int max) {
    return 'Enter a length from $min to $max mm.';
  }

  @override
  String get labelSendServerPrinter => 'Server\'s printer';

  @override
  String get labelServerPrintNote =>
      'Printed in black and white on the label printer.';

  @override
  String labelServerPrintWrongTape(String media) {
    return 'The label printer holds $media tape.';
  }

  @override
  String labelServerPrintTooMany(int max) {
    return 'At most $max labels at once. Pick fewer spools.';
  }

  @override
  String labelServerPrintTooLong(int total, int max) {
    return '$total mm of tape is over the $max mm limit of one print. Pick fewer or shorter labels.';
  }

  @override
  String labelJobPrinting(int count) {
    return 'Printing labels: $count…';
  }

  @override
  String labelJobPrinted(int count) {
    return 'Labels printed: $count';
  }

  @override
  String labelJobError(String reason) {
    return 'Could not print: $reason';
  }

  @override
  String get labelJobFailed => 'The labels were not printed.';

  @override
  String get labelJobUnknown =>
      'The server no longer knows this print. Check whether the labels came out.';

  @override
  String get labelJobTimedOut =>
      'Still printing after 30 minutes. Check the label printer.';

  @override
  String get labelJobUnreachable =>
      'The server stopped answering. Check whether the labels came out.';

  @override
  String get spoolPrintLabelAfterSave => 'Print label after saving';

  @override
  String get spoolPrintLabelAfterSaveHint => 'On the server\'s label printer';

  @override
  String spoolLabelPrintFailed(String reason) {
    return 'Spool saved, but the label did not print: $reason';
  }

  @override
  String spoolLabelPrintPartial(int printed, int total, String reason) {
    return 'Spools saved, but printing stopped after $printed of $total labels: $reason';
  }

  @override
  String get projectLabelAction => 'Print label';

  @override
  String get projectLabelTitle => 'Project label';

  @override
  String get projectLabelQuantity => 'Quantity in the bag';

  @override
  String get projectLabelQuantityHint => 'Leave empty to print none';

  @override
  String projectLabelQuantityInvalid(int max) {
    return 'Enter a whole number from 1 to $max.';
  }

  @override
  String get projectLabelNote => 'Note';

  @override
  String get projectLabelCopies => 'Number of labels';

  @override
  String get projectLabelPrint => 'Print on the server\'s printer';

  @override
  String get labelServerPrintRollOnly =>
      'The server\'s printer takes the roll format only.';

  @override
  String labelServerPrintTooLongFixed(int total, int max) {
    return '$total mm of labels is over the $max mm limit of one print. Pick fewer.';
  }

  @override
  String spoolLabelsPrintFailed(String reason) {
    return 'Spools saved, but the labels did not print: $reason';
  }

  @override
  String get newsTitle => 'DoYouHost news';

  @override
  String get newsDesc =>
      'Announcements about the app, fetched from news.doyouhost.dev. Off: the app does not contact that server.';

  @override
  String get newsTurnOff => 'Turn off DoYouHost news';

  @override
  String get newsOffNote => 'DoYouHost news is off.';

  @override
  String get newsTurnOn => 'Turn on';

  @override
  String get newsLoadFailed => 'Could not load this post';

  @override
  String get newsVideoFailed => 'Could not download the video';

  @override
  String newsDownloading(String received, String total) {
    return '$received of $total';
  }

  @override
  String get newsPostGone => 'This post is no longer available.';

  @override
  String get usageSectionTitle => 'Usage statistics';

  @override
  String get usageSwitchTitle => 'Anonymous usage statistics';

  @override
  String get usageSwitchDesc =>
      'Once a day: which screens and buttons you use. No printer names, files or passwords. Off: nothing is sent.';

  @override
  String get usageDetailsTitle => 'What is sent';

  @override
  String get usageDetailsSubtitle => 'The list and an example';

  @override
  String get usagePromptTitle => 'Help improve the app?';

  @override
  String get usagePromptBody =>
      'Once a day we send an anonymous record of the screens and buttons that are used. No printer names, files or passwords.';

  @override
  String get usagePromptDetails => 'What exactly is sent';

  @override
  String get usagePromptAllow => 'I agree';

  @override
  String get usagePromptDecline => 'No, thanks';

  @override
  String get usageSentHeader => 'Sent';

  @override
  String get usageSentScreens => 'Opened screens';

  @override
  String get usageSentScreensEx => 'e.g., Queue';

  @override
  String get usageSentTaps => 'Pressed buttons';

  @override
  String get usageSentTapsEx => 'e.g., Add to queue';

  @override
  String get usageSentWrites => 'Writes the server accepted';

  @override
  String get usageSentWritesEx => 'e.g., Start print';

  @override
  String get usageSentSystem => 'App and Android version, language';

  @override
  String get usageSentNote =>
      'Once a day at most, with no count or time of use.';

  @override
  String get usageExampleHeader => 'Example: one day';

  @override
  String get usageNotSentHeader => 'Not sent';

  @override
  String get usageNotSentNames => 'Names of printers, files and filaments';

  @override
  String get usageNotSentSecrets => 'Server address, passwords and keys';

  @override
  String get usageNotSentDevice => 'Phone model';

  @override
  String get usageSentServer => 'Version of your bambuddy server, numbers only';

  @override
  String get usageServerNote =>
      'Counted with Aptabase, open-source software, on the developer\'s own server.';

  @override
  String get addPrinterType => 'Printer type';

  @override
  String get addPrinterHost => 'Host name or IP address';

  @override
  String get addPrinterPrinterUuid => 'Printer UUID';

  @override
  String get addPrinterOctoprintUrl => 'OctoPrint URL';

  @override
  String get addPrinterApiUrl => 'API URL (optional)';

  @override
  String get addPrinterApiUrlHelp =>
      'Only for another port or a reverse proxy.';

  @override
  String get addPrinterTokenOptional => 'API token (optional)';

  @override
  String get addPrinterApiKey => 'API key';

  @override
  String get addPrinterPassword => 'Password or API key';

  @override
  String get addPrinterAccessToken => 'Access token';

  @override
  String get addPrinterUsername => 'Username';

  @override
  String get addPrinterUsernameHelp => 'Leave empty for maker.';

  @override
  String get addPrinterRevealSecret => 'Show key or token';

  @override
  String get addPrinterHideSecret => 'Hide key or token';

  @override
  String get addPrinterConnectionNoteHttp =>
      'The server verifies the connection before saving, so a wrong address or key is reported and nothing is created.';

  @override
  String get addPrinterErrConnectionHttp =>
      'Could not connect to the printer. Check the address and the key or token.';

  @override
  String get addPrinterErrOctoprintKey =>
      'OctoPrint did not accept the API key. Copy a user or application key from its settings.';

  @override
  String addPrinterErrOctoprintPermissions(String permissions) {
    return 'The OctoPrint key lacks permissions: $permissions.';
  }

  @override
  String get editPrinterPowerWatts => 'Power while printing (W)';

  @override
  String get editPrinterPowerWattsHelp =>
      'Average draw, for the energy estimate. Leave empty for none.';

  @override
  String get editPrinterPowerWattsInvalid => 'Enter a number from 0 to 10000';

  @override
  String get controllerMoveUnsupported =>
      'This printer\'s firmware takes no movement commands.';

  @override
  String get controllerNoTargetControl =>
      'This printer\'s firmware takes no target here.';

  @override
  String get cameraNotSetUp => 'No camera is set up for this printer';

  @override
  String get pfmUpload => 'Upload file';

  @override
  String get pfmUploading => 'Uploading…';

  @override
  String get pfmUploadUnsupported =>
      'Only G-code, BGCode and 3MF files can be sent to a printer';

  @override
  String pfmUploaded(String name) {
    return '$name uploaded';
  }

  @override
  String get pfmUploadExistsTitle => 'Already on the printer';

  @override
  String pfmUploadExistsBody(String name) {
    return '$name is already in this folder.';
  }

  @override
  String get pfmKeepBoth => 'Keep both';

  @override
  String get pfmReplace => 'Replace';

  @override
  String get pfmKeepBothDesc => 'Saves the new file as a numbered copy.';

  @override
  String get pfmReplaceDesc => 'Overwrites the file on the printer.';

  @override
  String get pfmPrint => 'Print';

  @override
  String get pfmPrintConfirmTitle => 'Start printing?';

  @override
  String pfmPrintConfirmBody(String file, String printer) {
    return 'Print $file on $printer now? It starts as soon as you confirm.';
  }

  @override
  String pfmPrintStarted(String file) {
    return 'Printing $file';
  }

  @override
  String get demoServerBody => 'Which server do you run?';

  @override
  String get demoBambuddyDesc => 'Bambu Lab printers';

  @override
  String get demoPrintbuddyDesc => 'Klipper and OctoPrint too';

  @override
  String editPrinterAbrasiveWearCost(String currency) {
    return 'Abrasive wear cost per printing hour ($currency)';
  }

  @override
  String get editPrinterAbrasiveWearCostHelp =>
      'For carbon and glass fiber filaments (CF, GF): charged on their share of the print. Empty uses the normal rate.';

  @override
  String queueTimeUpTo(String duration) {
    return 'up to $duration';
  }

  @override
  String get queueSortPosition => 'Position';

  @override
  String get queueSortSchedule => 'Schedule';

  @override
  String get queueSortPrintTime => 'Print time';

  @override
  String get queueSortShortestFirst =>
      'Shortest job first is on, so the server sets the order.';

  @override
  String get queueTimesTitle => 'Print time per printer model';

  @override
  String get ctrlDryDryerSlots => 'Dryer slots';

  @override
  String get ctrlDrySlotNotLoaded => 'not loaded';

  @override
  String get ctrlDrySlotBypass => 'bypass';

  @override
  String ctrlDryAgoDays(int count) {
    return '${count}d ago';
  }

  @override
  String ctrlDryAgoHours(int count) {
    return '${count}h ago';
  }

  @override
  String get ctrlDryPlanLoading => 'Loading the recommended settings…';

  @override
  String get ctrlDryPlanFailed =>
      'Couldn\'t load the recommended settings, showing the material preset instead';

  @override
  String get ctrlDryPlanNoSettings =>
      'No spool in the dryer has drying settings, showing the material preset';

  @override
  String ctrlDryOverLimit(int count, int temp, String slots) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$temp °C is above the limit of slots $slots',
      one: '$temp °C is above the limit of slot $slots',
    );
    return '$_temp0';
  }

  @override
  String ctrlDryWantsTemp(String spool, int temp) {
    return '$spool wants $temp °C and will only partly dry';
  }

  @override
  String ctrlDryWantsTempSlots(String slots, int temp) {
    return 'Slots $slots want $temp °C and will only partly dry';
  }

  @override
  String ctrlDryTimeBy(int count, int hours, String slots) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$hours h set by slots $slots',
      one: '$hours h set by slot $slots',
    );
    return '$_temp0';
  }

  @override
  String ctrlDryPullOut(int temp, String spools, int safeTemp) {
    return '$temp °C needs the filament end of $spools pulled out of the AMS inlet; while it stays loaded the dryer is held to $safeTemp °C.';
  }

  @override
  String ctrlDryPullOutFirst(int temp) {
    return 'Use $temp °C, I\'ll pull it out';
  }

  @override
  String ctrlDryKeepLoaded(int temp) {
    return 'Use $temp °C, keep it loaded';
  }

  @override
  String ctrlDryNotFullyDryable(String spool) {
    return 'This AMS can\'t dry $spool completely.';
  }

  @override
  String ctrlDryNoSettingsFor(String spool) {
    return 'No drying settings for $spool, it does not count toward the temperature.';
  }

  @override
  String ctrlDrySpoolSlot(String spool, int slot) {
    return '$spool (slot $slot)';
  }

  @override
  String ctrlDrySlotN(int slot) {
    return 'Slot $slot';
  }

  @override
  String get ctrlDryStatNow => 'Now';

  @override
  String ctrlDryLeft(String time) {
    return '$time left';
  }

  @override
  String ctrlDryOfTotal(String time) {
    return 'of $time';
  }

  @override
  String get ctrlDryRestart => 'Restart';

  @override
  String get ctrlDryRestartNotIdle =>
      'The AMS has not finished stopping the last cycle, so the new one was not started. Try again in a moment.';

  @override
  String ctrlDrySpools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count spools',
      one: '$count spool',
    );
    return '$_temp0';
  }

  @override
  String get ctrlDryStopTitle => 'Stop drying?';

  @override
  String ctrlDryStopBody(String ams) {
    return '$ams stops heating now and the cycle ends.';
  }

  @override
  String get ctrlDrySlotAssign => 'Opens the slot to assign a spool';

  @override
  String get ctrlDryDryerSlotsUnknown =>
      'The AMS has not reported which slots its dryer heats yet';

  @override
  String get ctrlDryRotate => 'Rotate spool during drying';

  @override
  String get ctrlDryRotateUnavailable =>
      'A slot in this AMS is loaded to the toolhead, so its spools can\'t turn. Retract the filament first.';

  @override
  String get externalSlotsTitle => 'External slots';

  @override
  String get externalSlotsEdit => 'Name and link external slots';

  @override
  String get externalSlotsIntro =>
      'Give each external input a name and, optionally, a link to the page of the device that feeds it (a feeder, a dryer). The link opens from the slot’s sheet.';

  @override
  String get externalSlotNameLink => 'Name and link';

  @override
  String get externalSlotName => 'Name';

  @override
  String get externalSlotLink => 'Link (optional)';

  @override
  String get externalSlotLinkInvalid =>
      'Use an address starting with http:// or https://.';

  @override
  String get externalSlotSave => 'Save';

  @override
  String get externalSlotSaveFailed =>
      'Could not save. Check the links and try again.';

  @override
  String get externalSlotSaveError => 'Could not save. Try again.';

  @override
  String get externalSlotLoadFailed => 'Could not load the names. Try again.';

  @override
  String externalSlotOpen(String name) {
    return 'Open $name';
  }

  @override
  String get externalSlotHasLink => 'Has a link';

  @override
  String sliceMixedHeading(int count) {
    return 'Mixed filament · $count';
  }

  @override
  String get sliceMixedHint =>
      'Printed by alternating thin layers of the filaments above. Not loaded in a slot.';

  @override
  String sliceMixedSlot(String n) {
    return 'Slot $n';
  }

  @override
  String get sliceMixedTuned => 'Tuned';

  @override
  String get sliceMixedUnused => 'Not on this plate';

  @override
  String sliceMixedTuneTitle(String n) {
    return 'Tune slot $n';
  }

  @override
  String sliceMixedShareOf(String name) {
    return 'Share of $name';
  }

  @override
  String sliceMixedRemainder(String name, int percent) {
    return '$name: $percent% (the rest)';
  }

  @override
  String sliceMixedGradientStart(String name) {
    return 'Start · $name';
  }

  @override
  String sliceMixedGradientEnd(String name) {
    return 'End · $name';
  }

  @override
  String get sliceMixedMinShare => 'Each filament keeps at least 1%.';

  @override
  String get sliceMixedBefore => 'Before';

  @override
  String get sliceMixedAfter => 'New';

  @override
  String get sliceMixedReset => 'Reset';

  @override
  String get sliceMixedSave => 'Save';

  @override
  String get sliceMixedTune => 'Tune';

  @override
  String get sliceMixedSublayerOff =>
      'Gradient mixes print as alternating 50/50 layers with mixed-color sublayers off.';

  @override
  String get sliceMixedTurnOn => 'Turn it on';

  @override
  String get sliceMixedVariableLayer =>
      'Mixed-color sublayer is enabled. Using it with variable layer height may affect print quality.';

  @override
  String get sliceMixedOrca =>
      'OrcaSlicer can’t slice mixed-color filaments. Switch the slicer to Bambu Studio in Settings to slice this project.';

  @override
  String sliceMixedShare(String name, int percent) {
    return '$name $percent%';
  }

  @override
  String sliceMixedGradientRecipe(String from, String to, int start, int end) {
    return '$from → $to, $start% → $end%';
  }

  @override
  String sliceFilamentSettingsOpen(String slot) {
    return 'Filament settings: $slot';
  }

  @override
  String sliceFilamentSettingsTitle(String slot) {
    return '$slot settings';
  }

  @override
  String get sliceFilamentSettingsHint =>
      'For this slice only. Empty fields keep the preset’s value.';

  @override
  String sliceFilamentSettingsUseFile(int count) {
    return 'Use the file’s filament settings ($count)';
  }

  @override
  String get sliceFilamentSettingsUseFileHint =>
      'What the file’s designer changed for this filament, tuned for the printer it was made for. A value you type wins.';

  @override
  String sliceFilamentSettingsFileValue(String value) {
    return 'File $value';
  }

  @override
  String sliceFilamentSettingsUseFileValue(
    String setting,
    String value,
    String slot,
  ) {
    return 'Use the file’s $setting ($value) for $slot';
  }

  @override
  String get sliceFilamentSettingsFromPreset => 'From preset';

  @override
  String get sliceFilamentSettingsNotNumber => 'Enter a number';

  @override
  String get sliceFilamentSettingsNotWhole => 'Enter a whole number';

  @override
  String sliceFilamentSettingsRange(String min, String max) {
    return 'From $min to $max';
  }

  @override
  String sliceFilamentSettingsRangeAbove(String min, String max) {
    return 'More than $min, up to $max';
  }

  @override
  String get sliceFilamentSettingsReset => 'Reset';

  @override
  String sliceFilamentSettingsResetField(String setting) {
    return 'Reset $setting';
  }

  @override
  String get sliceFilamentSettingsSave => 'Save';

  @override
  String get sliceFilamentSettingNozzleTemperature => 'Nozzle temperature';

  @override
  String get sliceFilamentSettingNozzleTemperatureFirstLayer =>
      'Nozzle temperature, first layer';

  @override
  String get sliceFilamentSettingFlowRatio => 'Flow ratio';

  @override
  String get sliceFilamentSettingRetractionLength => 'Retraction length';

  @override
  String get sliceFilamentSettingMaxVolumetricSpeed => 'Max volumetric speed';

  @override
  String get certProblemTitle => 'Certificate problem';

  @override
  String get certCauseWrongAddress => 'The certificate is for another address';

  @override
  String get certCauseExpired => 'The certificate has expired';

  @override
  String get certCauseNotYetValid => 'The certificate is not valid yet';

  @override
  String get certCauseIncompleteChain =>
      'The server does not send its full certificate chain';

  @override
  String get certCauseUnknownIssuer => 'This phone does not trust the issuer';

  @override
  String certHintWrongAddress(String name, String host) {
    return 'The server sent a certificate issued to $name. You connected to $host. Use that name instead.';
  }

  @override
  String get certHintWrongAddressNoName =>
      'The certificate was issued to a different name than the one you connected to. Use the name it was issued to.';

  @override
  String get certHintIncompleteChain =>
      'The server sends only its own certificate. It should send the full chain as well: use fullchain.pem instead of cert.pem.';

  @override
  String get certHintUnknownIssuer =>
      'If this is your own certificate authority, import its certificate. A public authority can fail the same way when the server leaves out its intermediate certificate.';

  @override
  String certHintExpired(String date) {
    return 'It expired on $date. Check the server, and this phone\'s clock.';
  }

  @override
  String certHintNotYetValid(String date) {
    return 'It becomes valid on $date. Check this phone\'s clock.';
  }

  @override
  String get certHintOther =>
      'This phone could not verify the certificate. Compare it with the one you expect.';

  @override
  String get certSheetSent => 'What the server sent';

  @override
  String get certIssuedTo => 'Issued to';

  @override
  String get certIssuedBy => 'Issued by';

  @override
  String get certValid => 'Valid';

  @override
  String get certFingerprint => 'Fingerprint (SHA-256)';

  @override
  String get certCopyFingerprint => 'Copy fingerprint';

  @override
  String get certFingerprintCopied => 'Fingerprint copied';

  @override
  String get certViewNote => 'Looking at a certificate does not trust it.';

  @override
  String get certUnavailable =>
      'The certificate could not be read from the server.';

  @override
  String get certHintClock => 'Check the server, and this phone\'s clock.';

  @override
  String get queueSettingsWakeTitle =>
      'Switch on a printer waiting for its plate';

  @override
  String get queueSettingsWakeDesc =>
      'For a job queued on one printer. Off: a switched-off printer stays off until its plate is confirmed. On: it is switched on anyway, for example to check the plate on its camera.';

  @override
  String get archiveSettingsTitle => 'Archive';

  @override
  String get serverSettingsArchiveSubtitle => 'Timelapses kept on the printer';

  @override
  String get archiveDeleteTimelapseTitle =>
      'Delete timelapses from the printer';

  @override
  String get archiveDeleteTimelapseDesc =>
      'A timelapse is removed from the printer\'s storage once it is in the archive and its size is checked. Off keeps the videos on the printer.';

  @override
  String get sliceOnePerPlate => 'One file per plate';

  @override
  String get sliceOnePerPlateHint =>
      'Each plate saved as its own file, numbered.';

  @override
  String get sliceAllPlatesSeparateHint =>
      'The filaments cover every slot of the project.';

  @override
  String sliceAllPlatesSeparate(int count) {
    return 'Slice $count plates as separate files';
  }

  @override
  String sliceDoneFiles(int count) {
    return 'Saved as $count files';
  }

  @override
  String get queueEditAlsoPrintOn => 'Also print on';

  @override
  String sliceObjectCount(int count) {
    return 'Edits: $count';
  }

  @override
  String get sliceObjectNoSource =>
      'No un-sliced source is stored for this archive. Geometry controls are unavailable.';

  @override
  String sliceObjectFallback(int index) {
    return 'Object $index';
  }

  @override
  String get sliceObjectsEmpty => 'No rotatable objects found in this file.';

  @override
  String sliceObjectRotationAxis(String axis) {
    return '$axis rotation in degrees';
  }

  @override
  String sliceObjectRotateMinus(String axis, int degrees) {
    return 'Rotate $axis by −$degrees degrees';
  }

  @override
  String sliceObjectRotatePlus(String axis, int degrees) {
    return 'Rotate $axis by +$degrees degrees';
  }

  @override
  String sliceObjectPositionAxis(String axis) {
    return 'Position $axis (mm)';
  }

  @override
  String get sliceObjectReset => 'Reset object';

  @override
  String get sliceObjectResetAll => 'Reset all changes';

  @override
  String get sliceObjectRotate => 'Rotate';

  @override
  String get sliceObjectMove => 'Move';

  @override
  String get sliceObjectDegreesHint =>
      'Rotations use printer coordinates in X, Y, then Z order. Position offsets are millimeters relative to the source.';

  @override
  String get sliceObjectOrientLocked =>
      'Auto-orient is controlling rotations during preview and slicing. Manual rotations are temporarily ignored.';

  @override
  String get sliceObjectArrangeLocked =>
      'Auto-arrange is controlling placement during preview and slicing. Manual movement is temporarily ignored.';

  @override
  String get sliceObjects => 'Rotate and move objects';

  @override
  String get sliceObjectsDone => 'Done';

  @override
  String get sliceModelError => 'Could not load the model';

  @override
  String sliceModelHttpError(int status) {
    return 'The server would not hand over the model file ($status).';
  }

  @override
  String get labelGroupPrinter => 'Label printer';

  @override
  String get labelGroupSheet => 'Sticker sheet, any printer';

  @override
  String get labelGroupAms => 'AMS holder';

  @override
  String get labelMoreOptions => 'More options';

  @override
  String get labelServerPrinterSetUp => 'Set up the server’s printer';

  @override
  String get inventoryLabelsDymo99012 => 'DYMO 99012 / 99013 (89 × 36 mm)';

  @override
  String get inventoryLabelsDymo11352 => 'DYMO 11352 (54 × 25 mm)';

  @override
  String get inventoryLabelsDymoHint =>
      'One per page; print it with the DYMO driver.';

  @override
  String get labelSheetPage4x6 => '4 × 6 in';

  @override
  String stepLower(String step) {
    return 'Lower by $step';
  }

  @override
  String stepRaise(String step) {
    return 'Raise by $step';
  }

  @override
  String stepDecrease(String step) {
    return 'Decrease by $step';
  }

  @override
  String stepIncrease(String step) {
    return 'Increase by $step';
  }

  @override
  String get dryTempLess => 'Temperature: lower by 1°C';

  @override
  String get dryTempMore => 'Temperature: raise by 1°C';

  @override
  String get dryTimeLess => 'Time: shorten by one hour';

  @override
  String get dryTimeMore => 'Time: extend by one hour';

  @override
  String get colorNameTeal => 'Teal';

  @override
  String get colorWheelHint =>
      'Colour wheel. You can also type the colour as a HEX code';

  @override
  String pickerIconName(String icon) {
    String _temp0 = intl.Intl.selectLogic(icon, {
      'droplet': 'Droplet',
      'flame': 'Flame',
      'ruler': 'Ruler',
      'sparkles': 'Sparkles',
      'square': 'Square',
      'cable': 'Cable',
      'wrench': 'Wrench',
      'calendar': 'Calendar',
      'timer': 'Timer',
      'cog': 'Cog',
      'fan': 'Fan',
      'zap': 'Lightning',
      'wind': 'Wind',
      'thermometer': 'Thermometer',
      'layers': 'Layers',
      'box': 'Box',
      'target': 'Target',
      'refreshcw': 'Refresh',
      'settings': 'Settings',
      'filter': 'Filter',
      'circledot': 'Circle with dot',
      'globe': 'Globe',
      'link': 'Link',
      'externallink': 'External link',
      'book': 'Book',
      'filetext': 'Document',
      'home': 'Home',
      'star': 'Star',
      'heart': 'Heart',
      'bookmark': 'Bookmark',
      'shoppingcart': 'Shopping cart',
      'music': 'Music note',
      'video': 'Video',
      'image': 'Picture',
      'camera': 'Camera',
      'map': 'Map',
      'compass': 'Compass',
      'coffee': 'Coffee',
      'gift': 'Gift',
      'cloud': 'Cloud',
      'database': 'Database',
      'folder': 'Folder',
      'mail': 'Envelope',
      'phone': 'Phone',
      'user': 'Person',
      'users': 'People',
      'server': 'Server',
      'terminal': 'Terminal',
      'code': 'Code',
      'other': 'Icon',
    });
    return '$_temp0';
  }

  @override
  String get sliceCopies => 'Copies of the plate';

  @override
  String get sliceCopiesHint =>
      'The slicer arranges them on one bed. It fails if they do not fit.';

  @override
  String get sliceObjectCopiesLocked =>
      'The slicer places the copies, so manual moves are ignored.';

  @override
  String get airPurifier => 'Air purifier';

  @override
  String get airPurifierFan => 'Fan';

  @override
  String airPurifierFanRpm(String rpm) {
    return '$rpm rpm';
  }

  @override
  String get airPurifierFilterUsed => 'Filter used';

  @override
  String get airPurifierModeMax => 'Max';

  @override
  String get airPurifierModeStandard => 'Standard';

  @override
  String get airPurifierModeSilent => 'Silent';

  @override
  String get airPurifierModeOff => 'Off';

  @override
  String get spoolbuddyTitle => 'SpoolBuddy';

  @override
  String get serverSettingsSpoolbuddySubtitle =>
      'The weight the scale scans from';

  @override
  String get scanStartWeight => 'Start scanning from';

  @override
  String get scanStartWeightDesc =>
      'Anything lighter is ignored, e.g. a dust cover.';

  @override
  String get scanStartWeightFailed => 'Could not save the weight';

  @override
  String get scanStartWeightLess => 'Less weight';

  @override
  String get scanStartWeightMore => 'More weight';

  @override
  String get spoolbuddyNone => 'No SpoolBuddy with this setting';

  @override
  String get liveviewChamber => 'Chamber';

  @override
  String liveviewNow(String camera) {
    return 'Live view: $camera';
  }

  @override
  String liveviewSwitching(String camera) {
    return 'Switching to $camera…';
  }

  @override
  String liveviewSwitched(String camera) {
    return 'Live view: $camera. Bambu Studio and Handy switched too.';
  }

  @override
  String get liveviewNotConfirmed =>
      'The printer did not confirm the switch. It may be busy.';

  @override
  String liveviewChangedElsewhere(String camera) {
    return 'The live view was switched elsewhere: $camera';
  }

  @override
  String get editPrinterDetectionCamera => 'Failure detection camera';

  @override
  String get editPrinterDetectionCameraHelp =>
      'Detection works while this camera is on the live view.';

  @override
  String get editPrinterDetectionAtStart => 'Turn it on for prints';

  @override
  String get editPrinterDetectionAtStartHelp =>
      'Bambu Studio and Handy switch too.';

  @override
  String get aiDetectionPaused => 'Detection paused';

  @override
  String aiDetectionPausedWhy(String wanted, String live) {
    return 'Failure detection watches through the $wanted camera, but $live is live.';
  }

  @override
  String aiDetectionSwitchBack(String camera) {
    return 'Switch to: $camera';
  }

  @override
  String aiDetectionReadLive(String camera) {
    return 'Detect with: $camera';
  }

  @override
  String get aiDetectionReadLiveHelp => 'The live view stays as it is.';

  @override
  String get plateCheckTitle => 'Plate check';

  @override
  String get plateCheckSwitch => 'Check before printing';

  @override
  String get plateCheckSwitchHint =>
      'When something is on the plate, the server pauses the print.';

  @override
  String get plateCheckEmpty => 'The plate looks empty';

  @override
  String get plateCheckNotEmpty => 'Something is on the plate';

  @override
  String plateCheckDifference(String difference) {
    return 'Difference: $difference';
  }

  @override
  String plateCheckConfidence(String confidence) {
    return 'Confidence: $confidence';
  }

  @override
  String get plateCheckNow => 'Check now';

  @override
  String get plateCheckRunning => 'Checking the plate';

  @override
  String get plateCheckEditArea => 'Change area';

  @override
  String plateCheckPhotos(int count, int max) {
    return 'Photos of the empty plate ($count of $max)';
  }

  @override
  String get plateCheckUnnamed => 'No name';

  @override
  String get plateCheckAddPhoto => 'Add photo';

  @override
  String get plateCheckFirstTitle => 'Take a photo of the empty plate';

  @override
  String get plateCheckFirstBody =>
      'Take everything off it. The server compares the plate with this photo before every print.';

  @override
  String plateCheckNoPhotoFrom(String camera) {
    return 'There is no photo from this camera yet: $camera';
  }

  @override
  String get plateCheckTakePhoto => 'Take photo';

  @override
  String get plateCheckPhotoSaved => 'Photo saved';

  @override
  String get plateCheckPhotoFailed => 'The photo could not be saved';

  @override
  String get plateCheckDeleteTitle => 'Delete this photo?';

  @override
  String get plateCheckDeleteBody =>
      'The server will no longer compare the plate with it.';

  @override
  String get plateCheckArea => 'Plate area';

  @override
  String get plateCheckAreaHint =>
      'Drag the frame or its corners so that it covers only the plate.';

  @override
  String plateCheckAreaLeft(int percent) {
    return 'From the left: $percent%';
  }

  @override
  String plateCheckAreaTop(int percent) {
    return 'From the top: $percent%';
  }

  @override
  String plateCheckAreaWidth(int percent) {
    return 'Width: $percent%';
  }

  @override
  String plateCheckAreaHeight(int percent) {
    return 'Height: $percent%';
  }

  @override
  String get plateCheckNotRun => 'The plate could not be checked';

  @override
  String plateCheckFailedBody(String printer, String reason) {
    return '$printer keeps printing. Reason: $reason';
  }

  @override
  String get plateCheckNoFrame => 'no picture from the camera';

  @override
  String get plateCheckBadFrame => 'the camera picture could not be read';

  @override
  String get plateCheckAnalysisFailed => 'the picture could not be processed';

  @override
  String get plateCheckNoAnalysis =>
      'image analysis is not installed on the server';

  @override
  String get plateCheckNoPhoto => 'there is no photo of the empty plate';

  @override
  String get plateCheckNoCameraPhoto =>
      'there is no photo from the live camera yet';

  @override
  String get plateCheckError => 'an unexpected error';

  @override
  String get plateCheckListChanged =>
      'The photo list was just refreshed. Try again.';

  @override
  String widgetUntil(String time) {
    return 'until $time';
  }

  @override
  String widgetStale(String hours) {
    return 'Data from $hours h ago';
  }

  @override
  String widgetLastState(String state) {
    return 'Last seen: $state. Tap to refresh.';
  }

  @override
  String get widgetSettingsTitle => 'Widget';

  @override
  String get widgetSettingsAuto => 'The one printing';

  @override
  String get widgetSettingsPrinter => 'Printer';

  @override
  String get widgetSettingsSave => 'Save';

  @override
  String get inventoryGroupSpools => 'Group identical spools';

  @override
  String get inventoryStockByColour => 'Stock by color';
}
