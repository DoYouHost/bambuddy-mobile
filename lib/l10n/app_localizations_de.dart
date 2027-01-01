// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get printersTitle => 'Drucker';

  @override
  String get changeServer => 'Server wechseln';

  @override
  String get sessionExpired => 'Sitzung abgelaufen — erneut anmelden';

  @override
  String get signInRequiredTitle => 'Erneut anmelden';

  @override
  String get signInRequiredBody =>
      'Der Server hat dein gespeichertes Passwort abgelehnt, daher hat die App weitere Versuche eingestellt — wiederholte Versuche können das Konto sperren. Melde dich erneut an und verwende ein neues Passwort, falls es geändert wurde.';

  @override
  String get signInRequiredAction => 'Anmelden';

  @override
  String get signInRequiredTwoFactorBody =>
      'Dein Konto erfordert jetzt einen zweiten Faktor, den die App im Hintergrund nicht bereitstellen kann — daher wurde die automatische Anmeldung beendet. Melde dich erneut an und gib den Code ein.';

  @override
  String get signInRequiredMissingBody =>
      'Ein Sicherheitsupdate oder eine wiederhergestellte Sicherung hat den Schlüssel der gespeicherten Anmeldung ungültig gemacht. Sonst ist nichts verloren gegangen.';

  @override
  String get serverUnreachableStale =>
      'Server nicht erreichbar — Daten sind möglicherweise veraltet';

  @override
  String get wsReconnecting =>
      'Keine Live-Verbindung — Aktualisierung alle 5 s';

  @override
  String get connLive => 'Live';

  @override
  String get connLiveTooltip => 'Echtzeit-Aktualisierungen über WebSocket';

  @override
  String get connPolling => 'Polling';

  @override
  String get connPollingTooltip =>
      'Keine Live-Verbindung — Aktualisierung alle 5 s (REST)';

  @override
  String get connectFailed => 'Verbindung zum Server fehlgeschlagen';

  @override
  String get filePickerFailed => 'Der Dateidialog konnte nicht geöffnet werden';

  @override
  String get retry => 'Erneut versuchen';

  @override
  String get back => 'Zurück';

  @override
  String get searchPrinters => 'Drucker suchen…';

  @override
  String get noPrinters => 'Keine Drucker — auf dem Server hinzufügen';

  @override
  String noSearchResults(String query) {
    return 'Keine Ergebnisse für „$query“';
  }

  @override
  String get noPrintersMatchFilters =>
      'Keine Drucker entsprechen den aktuellen Filtern';

  @override
  String get dashboardFilters => 'Filter und Sortierung';

  @override
  String get filterStatus => 'Status';

  @override
  String get filtersClear => 'Zurücksetzen';

  @override
  String get hideOffline => 'Offline ausblenden';

  @override
  String get statusAll => 'Alle';

  @override
  String get statusPrinting => 'Druckt';

  @override
  String get statusIdle => 'Bereit';

  @override
  String get statusPaused => 'Pausiert';

  @override
  String get statusFinished => 'Abgeschlossen';

  @override
  String get statusErrorFilter => 'Fehler';

  @override
  String get statusOfflineFilter => 'Offline';

  @override
  String get addPrinterTitle => 'Drucker hinzufügen';

  @override
  String get addPrinterName => 'Name';

  @override
  String get addPrinterIp => 'IP-Adresse';

  @override
  String get addPrinterSerial => 'Seriennummer';

  @override
  String get addPrinterAccessCode => 'Zugriffscode';

  @override
  String get addPrinterRevealAccessCode => 'Zugriffscode anzeigen';

  @override
  String get addPrinterHideAccessCode => 'Zugriffscode ausblenden';

  @override
  String get addPrinterModel => 'Modell';

  @override
  String get addPrinterModelOptional => 'Optional';

  @override
  String get addPrinterModelNone => 'Nicht festgelegt';

  @override
  String get addPrinterLocation => 'Standort';

  @override
  String get addPrinterLocationOptional => 'Optional';

  @override
  String get printerLocationsManage => 'Standorte verwalten';

  @override
  String get addPrinterSubmit => 'Drucker hinzufügen';

  @override
  String get addPrinterConnectionNote =>
      'Der Server überprüft die Verbindung vor dem Speichern. Bei falscher IP-Adresse oder falschem Zugriffscode wird ein Fehler gemeldet und nichts erstellt.';

  @override
  String get addPrinterRequiredField => 'Erforderlich';

  @override
  String get addPrinterSuccess => 'Drucker hinzugefügt';

  @override
  String get addPrinterErrConnection =>
      'Verbindung zum Drucker fehlgeschlagen. Überprüfe die IP-Adresse, Seriennummer und den Zugriffscode und stelle sicher, dass der LAN-Modus aktiviert ist.';

  @override
  String get addPrinterErrDuplicate =>
      'Ein Drucker mit dieser Seriennummer existiert bereits';

  @override
  String get addPrinterErrForbidden =>
      'Du hast keine Berechtigung, Drucker hinzuzufügen';

  @override
  String get addPrinterErrGeneric =>
      'Drucker konnte nicht hinzugefügt werden. Bitte erneut versuchen.';

  @override
  String get addPrinterAutoArchive =>
      'Abgeschlossene Drucke automatisch archivieren';

  @override
  String get editPrinterTitle => 'Drucker bearbeiten';

  @override
  String get editPrinterSubmit => 'Änderungen speichern';

  @override
  String get editPrinterSaved => 'Drucker gespeichert';

  @override
  String get editPrinterSerialLocked =>
      'Seriennummer kann nicht geändert werden';

  @override
  String get editPrinterAccessCodeKeep =>
      'Leer lassen, um den aktuellen zu behalten';

  @override
  String get editPrinterMaintenance => 'Wartungsmodus';

  @override
  String get editPrinterMaintenanceHelp =>
      'Pausiert Verbindung, Warteschlange und Benachrichtigungen dieses Druckers.';

  @override
  String editPrinterWearCost(String currency) {
    return 'Verschleißkosten pro Druckstunde ($currency)';
  }

  @override
  String get editPrinterWearCostHelp =>
      'Wird nur zu neuen Drucken addiert. Leer lassen zum Abschalten.';

  @override
  String get editPrinterWearCostInvalid => 'Gib eine Zahl von 0 bis 100000 ein';

  @override
  String get editPrinterPreflightWarning =>
      'Einige Verbindungsprüfungen sind fehlgeschlagen. Dieser Drucker wird möglicherweise als offline angezeigt. Prüfe die Punkte unten, behebe was möglich ist, oder speichere trotzdem.';

  @override
  String get editPrinterSaveAnyway => 'Trotzdem speichern';

  @override
  String get addPrinterScanTitle => 'Drucker im Netzwerk suchen';

  @override
  String get addPrinterSubnet => 'Zu scannendes Subnetz';

  @override
  String get addPrinterScanButton => 'Subnetz nach Druckern scannen';

  @override
  String get addPrinterDiscoverNetwork => 'Drucker im Netzwerk erkennen';

  @override
  String addPrinterScanning(int scanned, int total) {
    return 'Scannen… $scanned/$total';
  }

  @override
  String get addPrinterScanningPlain => 'Scannen…';

  @override
  String get addPrinterScanNoResults => 'Keine Drucker gefunden';

  @override
  String get addPrinterScanError =>
      'Scan fehlgeschlagen. Bitte erneut versuchen.';

  @override
  String get addPrinterSubnetCustomOption => 'Benutzerdefiniertes Subnetz…';

  @override
  String get addPrinterSubnetCustomLabel =>
      'Benutzerdefiniertes Subnetz (CIDR)';

  @override
  String get addPrinterSubnetDockerNote =>
      'Docker erkannt. Gib das Subnetz deines Druckers in CIDR-Notation ein. Erfordert network_mode: host in docker-compose.yml.';

  @override
  String get addPrinterSubnetCustomNote =>
      'Verwende ein benutzerdefiniertes Subnetz, wenn sich der Drucker in einem anderen Netzwerk als der Server befindet. Die FTP- (990) und MQTT-Ports (8883) müssen über das Routing erreichbar sein.';

  @override
  String get addPrinterDiagnostic => 'Diagnose ausführen';

  @override
  String get addPrinterDiagnosticRunning => 'Diagnose läuft…';

  @override
  String get addPrinterDiagnosticError =>
      'Diagnose fehlgeschlagen. Bitte erneut versuchen.';

  @override
  String get diagOverallOk => 'Alle Prüfungen bestanden';

  @override
  String get diagOverallWarnings => 'Mit Warnungen abgeschlossen';

  @override
  String get diagOverallProblems => 'Probleme gefunden';

  @override
  String get diagCheckPortMqtt => 'MQTT-Port (8883)';

  @override
  String get diagCheckPortFtps => 'FTPS-Port (990)';

  @override
  String get diagCheckPortRtsps => 'Kamera-Port (322)';

  @override
  String get diagCheckNetworkMode => 'Netzwerkmodus';

  @override
  String get diagCheckSubnet => 'Subnetz-Erreichbarkeit';

  @override
  String get diagCheckMqttAuth => 'MQTT-Zugangsdaten';

  @override
  String get diagCheckDeveloperMode => 'Entwickler- / LAN-Modus';

  @override
  String get changeServerQuestion => 'Server wechseln?';

  @override
  String get changeServerWarning =>
      'Das gespeicherte Profil und die Zugangsdaten werden entfernt.';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get clear => 'Löschen';

  @override
  String get change => 'Ändern';

  @override
  String get noActivePrints => 'Keine aktiven Drucke';

  @override
  String printingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count drucken',
      one: '$count druckt',
    );
    return '$_temp0';
  }

  @override
  String get nextAvailableLabel => 'Als Nächstes verfügbar: ';

  @override
  String get tempNozzle => 'Düse';

  @override
  String get tempBed => 'Druckbett';

  @override
  String get tempChamber => 'Kammer';

  @override
  String tempNozzleNumbered(String n) {
    return 'Düse $n';
  }

  @override
  String get ctrlFanPart => 'Bauteillüfter';

  @override
  String get ctrlFanAux => 'Zusatzlüfter';

  @override
  String get ctrlFanAux2 => 'Linker Zusatzlüfter';

  @override
  String get ctrlFanChamber => 'Kammerlüfter';

  @override
  String get ctrlFanExhaust => 'Abluftlüfter';

  @override
  String get ctrlFanPartShort => 'Bauteil';

  @override
  String get ctrlFanAuxShort => 'Zusatz';

  @override
  String get ctrlFanAux2Short => 'Zusatz L';

  @override
  String get ctrlFanChamberShort => 'Kammer';

  @override
  String get ctrlFanExhaustShort => 'Abluft';

  @override
  String get ctrlFanPartLabel => 'Bauteilkühlung';

  @override
  String get ctrlFanAuxLabel => 'Zusatz';

  @override
  String get ctrlFanAux2Label => 'Zusatz links';

  @override
  String get ctrlFanChamberLabel => 'Kammer';

  @override
  String get ctrlFanExhaustLabel => 'Abluft';

  @override
  String get ctrlSpeed => 'Geschwindigkeit';

  @override
  String get ctrlLight => 'Kammerbeleuchtung';

  @override
  String get ctrlAirduct => 'Luftkanal';

  @override
  String get ctrlAirductCooling => 'Kühlen';

  @override
  String get ctrlAirductHeating => 'Heizen';

  @override
  String get ctrlAirductPrintTitle => 'Kammer während des Drucks umschalten?';

  @override
  String get ctrlAirductPrintBody =>
      'Der Wechsel zwischen Heizen und Kühlen während des Drucks verändert die Temperatur, bei der gedruckt wird, und kann den Druck ruinieren.';

  @override
  String get ctrlOff => 'Aus';

  @override
  String get ctrlSet => 'Einstellen';

  @override
  String get ctrlActivate => 'Aktivieren';

  @override
  String get ctrlNozzleActive => 'Aktiv';

  @override
  String get amsDryer => 'Trockner';

  @override
  String get ctrlDry => 'Trocknen';

  @override
  String get ctrlDrying => 'Trocknung läuft';

  @override
  String get ctrlDryNotRunning => 'Läuft nicht';

  @override
  String get ctrlDryNotRunningHint =>
      'Der Drucker hält einen Trocknungstimer, aber er zählt nicht herunter und das AMS meldet keine Trocknung. Der Zyklus wurde nie gestartet oder pausiert, zum Beispiel durch das Leistungslimit oder den laufenden Druck.';

  @override
  String get ctrlDryStart => 'Starten';

  @override
  String get ctrlDryFilament => 'Filament';

  @override
  String get ctrlDryTemp => 'Temperatur';

  @override
  String get ctrlDryDuration => 'Dauer';

  @override
  String ctrlDryHours(int h) {
    return '$h h';
  }

  @override
  String get ctrlDryAutoIdle =>
      'Automatisches Trocknen bei hoher Luftfeuchtigkeit.';

  @override
  String get ctrlDryAutoQueue =>
      'Automatisches Trocknen zwischen Druckaufträgen.';

  @override
  String get ctrlDryAutoWhilePrinting => 'Auch während des Druckens.';

  @override
  String get ctrlDryStartWhen => 'Startzeit';

  @override
  String get ctrlDryStartNow => 'Jetzt';

  @override
  String get ctrlDryStartAfter => 'Später';

  @override
  String get ctrlDryStartAt => 'Zur Uhrzeit';

  @override
  String get ctrlDryPickTime => 'Uhrzeit auswählen';

  @override
  String get ctrlDrySchedule => 'Planen';

  @override
  String get ctrlDryScheduled => 'Trocknen geplant';

  @override
  String get ctrlDryScheduleTimePast => 'Wähle eine Zeit in der Zukunft';

  @override
  String ctrlDryScheduledFor(String time) {
    return 'Trocknen um $time';
  }

  @override
  String get ctrlDryScheduledAsap => 'Trocknen geplant, wartet auf den Drucker';

  @override
  String get ctrlDryScheduleCancel => 'Geplantes Trocknen abbrechen';

  @override
  String get ctrlDryScheduleDismiss => 'Verwerfen';

  @override
  String ctrlDryScheduleFailed(String reason) {
    return 'Geplantes Trocknen fehlgeschlagen: $reason';
  }

  @override
  String get ctrlDryScheduleFailedUnknown => 'unbekannter Fehler';

  @override
  String get ctrlDryWaitPower => 'AMS-Netzteil anschließen';

  @override
  String get ctrlDryWaitRetract => 'Filament am AMS-Ausgang zurückziehen';

  @override
  String get ctrlDryWaitBlocked =>
      'Das AMS kann den Trocknungsvorgang derzeit nicht starten';

  @override
  String get ctrlDryWaitAmsNotFound => 'Warten auf Erkennung des AMS';

  @override
  String get ctrlDryWaitOffline => 'Warten, bis der Drucker online ist';

  @override
  String get ctrlDryWaitBusy => 'Warten, bis der Drucker frei ist';

  @override
  String get ctrlDryWaitAlreadyDrying =>
      'Warten auf Abschluss des aktuellen Zyklus';

  @override
  String get ctrlDryWaitInterrupted =>
      'Unterbrochen, wird neu gestartet, sobald der Drucker frei ist';

  @override
  String get ctrlMove => 'Bewegen';

  @override
  String get ctrlMoveHome => 'Alle Achsen referenzieren';

  @override
  String get ctrlMoveHomeStarted => 'Referenzfahrt gestartet';

  @override
  String get ctrlMoveStep => 'Schritt';

  @override
  String get ctrlMoveZ => 'Z';

  @override
  String get ctrlMoveZUp => 'Hoch';

  @override
  String get ctrlMoveZDown => 'Runter';

  @override
  String get ctrlMoveZUnknownDirection =>
      'Die Z-Richtung dieses Druckers hängt von der Serverversion ab, die nicht bestätigt werden konnte, daher sind Z-Bewegungen hier deaktiviert. Aktualisiere den Server oder öffne dieses Fenster erneut, sobald er erreichbar ist.';

  @override
  String get ctrlMoveZNoModel =>
      'Für diesen Drucker ist in Bambuddy kein Modell hinterlegt, daher weiß die App nicht, ob sich in Z das Druckbett oder der Druckkopf bewegt, und Z-Bewegungen sind hier deaktiviert. Hinterlege das Druckermodell in Bambuddy, um sie zu nutzen.';

  @override
  String get ctrlMoveExtrude => 'Extrudieren';

  @override
  String get ctrlMoveRetract => 'Einziehen';

  @override
  String get ctrlMoveLength => 'Länge';

  @override
  String ctrlMoveMm(int d) {
    return '$d mm';
  }

  @override
  String ctrlMoveAxisPlus(String axis) {
    return '$axis bewegen, positive Richtung';
  }

  @override
  String ctrlMoveAxisMinus(String axis) {
    return '$axis bewegen, negative Richtung';
  }

  @override
  String get ctrlPause => 'Pause';

  @override
  String get ctrlResume => 'Fortsetzen';

  @override
  String get ctrlStop => 'Stoppen';

  @override
  String get ctrlStopConfirmTitle => 'Druck stoppen?';

  @override
  String get ctrlStopConfirmBody =>
      'Dies bricht den aktuellen Druck ab. Er kann nicht fortgesetzt werden.';

  @override
  String get ctrlForbidden =>
      'Keine Berechtigung zur Steuerung dieses Druckers';

  @override
  String get ctrlFailed => 'Befehl konnte nicht gesendet werden';

  @override
  String get skipObjectsTitle => 'Objekte überspringen';

  @override
  String get skipObjectsSkip => 'Überspringen';

  @override
  String get skipObjectsSkippedTag => 'Übersprungen';

  @override
  String skipObjectsSkippedToast(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Objekte übersprungen',
      one: '„$names“ übersprungen',
    );
    return '$_temp0';
  }

  @override
  String skipObjectsConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Objekte überspringen?',
      one: 'Dieses Objekt überspringen?',
    );
    return '$_temp0';
  }

  @override
  String skipObjectsConfirmBody(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '„$names“ werden für den Rest dieses Drucks übersprungen. Dies kann nicht rückgängig gemacht werden.',
      one:
          '„$names“ wird für den Rest dieses Drucks übersprungen. Dies kann nicht rückgängig gemacht werden.',
    );
    return '$_temp0';
  }

  @override
  String skipObjectsSelectedCount(int count) {
    return '$count ausgewählt';
  }

  @override
  String get skipObjectsSelectHint =>
      'Tippe oben oder unten auf ein Objekt, um es zum Überspringen auszuwählen';

  @override
  String get skipObjectsMatchInfo => 'IDs mit dem Druckerdisplay abgleichen';

  @override
  String get skipObjectsMatchHint =>
      'Das Druckerdisplay zeigt Objekt-IDs auf der Druckplatte';

  @override
  String skipObjectsCounter(int skipped, int total) {
    return '$skipped/$total übersprungen';
  }

  @override
  String skipObjectsActiveCount(int count) {
    return '$count aktiv';
  }

  @override
  String skipObjectsWaitForLayer(int layer) {
    return 'Überspringen ist ab Schicht 2 verfügbar (aktuell Schicht $layer)';
  }

  @override
  String get skipObjectsEmpty => 'Keine druckbaren Objekte';

  @override
  String get skipObjectsEmptyHint =>
      'Objekte werden beim Druckstart geladen. Neu laden, wenn ein Druck läuft.';

  @override
  String get skipObjectsReload => 'Neu laden';

  @override
  String get skipObjectsLoadFailed =>
      'Druckbare Objekte konnten nicht geladen werden.';

  @override
  String get speedSilent => 'Leise';

  @override
  String get speedStandard => 'Standard';

  @override
  String get speedSport => 'Sport';

  @override
  String get speedLudicrous => 'Verrückt';

  @override
  String get smartPlugOn => 'Ein';

  @override
  String get smartPlugOff => 'Aus';

  @override
  String get smartPlugUnreachable => 'Nicht erreichbar';

  @override
  String get smartPlugMonitorOnly => 'Nur Überwachung';

  @override
  String get smartPlugCantPowerOff =>
      'Strom kann nicht abgeschaltet werden, während der Drucker druckt';

  @override
  String get smartPlugOffConfirmTitle => 'Strom abschalten?';

  @override
  String get smartPlugOffConfirmBody => 'Der Drucker wird sofort stromlos.';

  @override
  String get smartPlugTurnOff => 'Ausschalten';

  @override
  String get smartPlugOnConfirmTitle => 'Einschalten?';

  @override
  String get smartPlugOnConfirmBody => 'Der Drucker wird eingeschaltet.';

  @override
  String get smartPlugTurnOn => 'Einschalten';

  @override
  String powerWatts(int watts) {
    return '$watts W';
  }

  @override
  String get totalPowerTooltip => 'Gesamte Leistungsaufnahme aller Steckdosen';

  @override
  String get powerBreakdownTitle => 'Leistungsaufnahme';

  @override
  String get powerUnassignedPlugs => 'Keinem Drucker zugeordnet';

  @override
  String get plugStateOn => 'Ein';

  @override
  String get plugStateOff => 'Aus';

  @override
  String get queueEmpty => 'Die Warteschlange ist leer';

  @override
  String get queueAmsFromSlicer => 'AMS aus Slicer';

  @override
  String queueColorSubstitution(int slot, String got, String wanted) {
    return 'Slot $slot wurde in $got gedruckt, die Datei verlangt $wanted';
  }

  @override
  String queueColorSubstitutionSlots(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Slots',
      one: '$count Slot',
    );
    return '$_temp0';
  }

  @override
  String get queueColorSubstitutionTitle => 'In anderer Farbe gedruckt';

  @override
  String get queueColorSubstitutionWhy =>
      'Es war keine Spule in der Farbe der Datei geladen, oder der Slot wurde von Hand gewählt.';

  @override
  String queueColorSubstitutionSlot(int slot) {
    return 'Slot $slot';
  }

  @override
  String get queueColorSubstitutionPrinted => 'Gedruckt in';

  @override
  String get queueColorSubstitutionWanted => 'Datei verlangt';

  @override
  String queueAnyOfModels(String models) {
    return 'Eines von: $models';
  }

  @override
  String get queueDeleteTitle => 'Aus Warteschlange entfernen?';

  @override
  String get queueDeleteBody =>
      'Dies entfernt den Eintrag aus der Druck-Warteschlange.';

  @override
  String get queueDeleteConfirm => 'Entfernen';

  @override
  String get queueStart => 'Jetzt starten';

  @override
  String get queueStartNext => 'Als Nächstes starten';

  @override
  String get queueCancel => 'Abbrechen';

  @override
  String get queueStop => 'Druck stoppen';

  @override
  String get queueStopTitle => 'Diesen Druck abbrechen?';

  @override
  String get queueStopBody =>
      'Der Drucker stoppt den Druckvorgang und der Eintrag wird aus der Warteschlange entfernt. Was bisher gedruckt wurde, kann nicht fortgesetzt werden.';

  @override
  String get queueStopConfirm => 'Druck stoppen';

  @override
  String get queueRemove => 'Aus Warteschlange entfernen';

  @override
  String get queueRemoveStoppedTitle => 'Aus Warteschlange entfernen?';

  @override
  String get queueRemoveStoppedBody =>
      'Der Drucker zeigt diesen Druck nicht als aktiv an. Durch das Entfernen wird der Eintrag aus der Warteschlange gelöscht.';

  @override
  String get queueStopped => 'Druck gestoppt';

  @override
  String get queueRemoved => 'Aus Warteschlange entfernt';

  @override
  String get queueRemovalStatusChanged =>
      'Dieser Eintrag befindet sich nicht mehr im angezeigten Status. Aktualisiere die Warteschlange und versuche es erneut.';

  @override
  String queueResumeBanner(String printer, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Aufträge übersprungen',
      one: '1 Auftrag übersprungen',
    );
    return '$printer: $_temp0 nach fehlgeschlagenem Druck';
  }

  @override
  String queueResumeModelBanner(String model, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Aufträge warten',
      one: '1 Auftrag wartet',
    );
    return 'Beliebiger $model: $_temp0 nach einem fehlgeschlagenen Druck';
  }

  @override
  String queueResumeModelConfirmBody(String model) {
    return 'Die wartenden Aufträge starten auf dem nächsten freien $model. Sind die Drucker bereit?';
  }

  @override
  String get queueResumeButton => 'Fortsetzen';

  @override
  String get queueResumeConfirmTitle =>
      'Warteschlange nach einem Fehler fortsetzen?';

  @override
  String queueResumeConfirmBody(int count, String printer) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count übersprungene Aufträge kommen',
      one: '1 übersprungener Auftrag kommt',
    );
    return '$_temp0 zurück in die Warteschlange von $printer. Ist der Drucker bereit?';
  }

  @override
  String queueResumed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Aufträge wieder in der Warteschlange',
      one: '1 Auftrag wieder in der Warteschlange',
      zero: 'Warteschlange fortgesetzt',
    );
    return '$_temp0';
  }

  @override
  String queueSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ausgewählt',
      one: '1 ausgewählt',
    );
    return '$_temp0';
  }

  @override
  String get queueSelectAll => 'Alle wartenden auswählen';

  @override
  String get queueBulkEdit => 'Auswahl bearbeiten';

  @override
  String queueBulkTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einträge bearbeiten',
      one: '1 Eintrag bearbeiten',
    );
    return '$_temp0';
  }

  @override
  String get queueBulkIntro =>
      'Nur deine Auswahl wird geändert. Tippe erneut darauf, um sie aufzuheben.';

  @override
  String get queueBulkNoChange => 'Keine Änderung';

  @override
  String get queueBulkUnassigned => 'Kein Drucker (nicht zugewiesen)';

  @override
  String get queueBulkQueueOptions => 'Warteschlangenoptionen';

  @override
  String get queueBulkApply => 'Änderungen anwenden';

  @override
  String get queueOptUseAms => 'AMS verwenden';

  @override
  String queueBulkUpdated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einträge geändert',
      one: '1 Eintrag geändert',
    );
    return '$_temp0';
  }

  @override
  String get queueBulkNothingUpdated => 'Nichts geändert';

  @override
  String queueBulkSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count übersprungen',
      one: '1 übersprungen',
    );
    return '$_temp0';
  }

  @override
  String get queueNoFreePrinters => 'Derzeit keine freien Drucker verfügbar';

  @override
  String get queuePrintStarted => 'Druck gestartet';

  @override
  String get queueStatusPending => 'Wartend';

  @override
  String get queueStatusScheduled => 'Geplant';

  @override
  String get queueStatusPrinting => 'Druckt';

  @override
  String get queueStatusPaused => 'Pausiert';

  @override
  String get archiveSearchHint => 'Archiv durchsuchen';

  @override
  String get archiveEmpty => 'Keine archivierten Drucke';

  @override
  String get archiveNoMatches => 'Keine Drucke entsprechen deinen Filtern';

  @override
  String get archiveFilters => 'Filter';

  @override
  String get archiveFiltersClear => 'Filter zurücksetzen';

  @override
  String get archiveSortLabel => 'Sortieren nach';

  @override
  String get archiveSortDateDesc => 'Neueste zuerst';

  @override
  String get archiveSortDateAsc => 'Älteste zuerst';

  @override
  String get archiveSortNameAsc => 'Name A–Z';

  @override
  String get archiveSortNameDesc => 'Name Z–A';

  @override
  String get archiveSortSizeDesc => 'Größte zuerst';

  @override
  String get archiveSortSizeAsc => 'Kleinste zuerst';

  @override
  String get archiveFilterFileType => 'Dateien';

  @override
  String get archiveFileTypeAll => 'Alle Dateien';

  @override
  String get archiveFileTypeGcode => 'Geslict';

  @override
  String get archiveFileTypeSource => 'Quelle';

  @override
  String get archiveFilterFlags => 'Anzeigen';

  @override
  String get archiveFilterFavorites => 'Favoriten';

  @override
  String get archiveFilterHideFailed => 'Fehlgeschlagene ausblenden';

  @override
  String get archiveFilterHideDuplicates => 'Duplikate ausblenden';

  @override
  String get archiveFilterPrinter => 'Drucker';

  @override
  String get archiveFilterMaterial => 'Material';

  @override
  String get archiveFilterColors => 'Farben';

  @override
  String get archiveColorModeAny => 'Beliebig';

  @override
  String get archiveColorModeAll => 'Alle';

  @override
  String get archiveFavorite => 'Zu Favoriten hinzufügen';

  @override
  String get archiveUnfavorite => 'Aus Favoriten entfernen';

  @override
  String get archiveFavoriteFailed =>
      'Favorit konnte nicht aktualisiert werden';

  @override
  String get archiveReprint => 'Erneut drucken';

  @override
  String get archiveAddToQueue => 'Zur Warteschlange hinzufügen';

  @override
  String get archiveReprintNoQueue =>
      'Du hast keine Berechtigung, zur Warteschlange hinzuzufügen';

  @override
  String get archiveReprintNotAllowed =>
      'Du hast keine Berechtigung, dies erneut zu drucken';

  @override
  String get archiveTimelapse => 'Zeitraffer ansehen';

  @override
  String archivePhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fotos ansehen ($count)',
      one: 'Foto ansehen',
    );
    return '$_temp0';
  }

  @override
  String get archiveMediaAction => 'Aufnahmen & Fotos';

  @override
  String get archiveMediaOnServer => 'Auf dem Server';

  @override
  String archiveMediaOnPrinter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Auf dem Drucker ($count)',
      zero: 'Auf dem Drucker',
    );
    return '$_temp0';
  }

  @override
  String get archiveMediaSearching => 'Suche auf dem Drucker…';

  @override
  String get archiveMediaNothingOnPrinter => 'Nichts auf dem Drucker';

  @override
  String archiveMediaPhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fotos',
      one: 'ein Foto',
    );
    return '$_temp0';
  }

  @override
  String get archiveMediaKindTimelapse => 'Zeitraffer';

  @override
  String get archiveMediaKindIpcam => 'Kamera';

  @override
  String archiveMediaDownloadSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien herunterladen',
      one: 'Eine Datei herunterladen',
      zero: 'Ausgewählte herunterladen',
    );
    return '$_temp0';
  }

  @override
  String get archiveMediaSaved => 'Video gespeichert';

  @override
  String get archiveMediaNoFilePermission =>
      'Keine Berechtigung für die Dateien des Druckers';

  @override
  String get archiveMediaPrinterMissing => 'Drucker nicht mehr vorhanden';

  @override
  String get archiveMediaTimelapseUnavailable =>
      'Zeitraffer: Keine Antwort vom Drucker';

  @override
  String get archiveMediaIpcamUnavailable =>
      'Kamera: Keine Antwort vom Drucker';

  @override
  String archivePlate(int plate) {
    return 'Druckplatte $plate';
  }

  @override
  String archivePlateDetail(int plate) {
    return 'Druckplatte $plate einer Datei mit mehreren Platten';
  }

  @override
  String get archivePhotosTitle => 'Fotos';

  @override
  String get archivePhotosEmpty => 'Keine Fotos für diesen Druckauftrag';

  @override
  String get archivePhotoFailed => 'Dieses Foto konnte nicht geladen werden.';

  @override
  String get archiveFilamentUsed => 'Verbrauchtes Filament';

  @override
  String archiveFilamentGrams(String grams) {
    return '$grams g';
  }

  @override
  String archiveFilamentActual(String grams, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$grams in $count Durchläufen verbraucht',
      one: '$grams verbraucht',
    );
    return '$_temp0';
  }

  @override
  String get archiveFilamentNoActual => 'Kein Verbrauch aufgezeichnet';

  @override
  String get archiveFilamentSaving => 'Wird gespeichert';

  @override
  String get archiveFilamentNone => 'Nicht erfasst';

  @override
  String get archiveFilamentLabel => 'Gewicht (g)';

  @override
  String get archiveFilamentNotANumber =>
      'Gib eine Zahl ein oder lass das Feld leer, um das Gewicht zu löschen.';

  @override
  String archiveFilamentOutOfRange(String max) {
    return 'Ein Gewicht zwischen 0 und $max g.';
  }

  @override
  String get archiveFilamentSaved => 'Filamentgewicht gespeichert';

  @override
  String get archiveFilamentUnsupported =>
      'Dieser Server speichert noch kein manuell eingegebenes Filamentgewicht. Aktualisiere den Server.';

  @override
  String get archiveHasTimelapse => 'Hat einen Zeitraffer';

  @override
  String archiveHasPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hat $count Fotos',
      one: 'Hat ein Foto',
    );
    return '$_temp0';
  }

  @override
  String get timelapseTitle => 'Zeitraffer';

  @override
  String get timelapseError =>
      'Dieser Zeitraffer konnte nicht abgespielt werden.';

  @override
  String timelapseHttpError(int status) {
    return 'Der Server hat diesen Zeitraffer nicht bereitgestellt ($status).';
  }

  @override
  String get timelapseStalled =>
      'Der Server liefert das Video, aber der Player hat die Wiedergabe nicht gestartet.';

  @override
  String get timelapsePlay => 'Abspielen';

  @override
  String get timelapsePause => 'Pause';

  @override
  String get timelapseSave => 'In Galerie speichern';

  @override
  String get timelapseShare => 'Teilen';

  @override
  String get timelapseSaved => 'In der Galerie gespeichert';

  @override
  String get timelapseSaveFailed => 'Das Video konnte nicht gespeichert werden';

  @override
  String get timelapseSaveDenied =>
      'Bambuddy benötigt unter dieser Android-Version die Berechtigung, in die Galerie zu schreiben.';

  @override
  String get timelapseEdit => 'Bearbeiten';

  @override
  String get timelapseEditSave => 'Speichern';

  @override
  String get timelapseEditTitle => 'Zeitraffer bearbeiten';

  @override
  String get timelapseEditTrim => 'Kürzen';

  @override
  String get timelapseEditSpeed => 'Geschwindigkeit';

  @override
  String timelapseEditOutput(String length) {
    return 'Ergebnis: $length';
  }

  @override
  String timelapseEditSource(String length, int width, int height) {
    return 'Original: $length bei $width×$height';
  }

  @override
  String get timelapseEditSaveTitle => 'Aufnahme überschreiben?';

  @override
  String get timelapseEditSaveMessage =>
      'Der Server kodiert den Zeitraffer neu und ersetzt das Original. Es gibt keine Kopie, zu der du zurückkehren kannst.';

  @override
  String get timelapseEditProcessing =>
      'Der Server kodiert das Video neu. Auf schwächerer Hardware dauert dies einige Minuten – das Verlassen dieses Bildschirms bricht den Vorgang nicht ab.';

  @override
  String get timelapseEdited => 'Zeitraffer aktualisiert';

  @override
  String get gcodeViewerTitle => 'G-Code-Vorschau';

  @override
  String get gcodeViewerOpen => 'G-Code-Vorschau';

  @override
  String get gcodeViewerError =>
      'Die G-Code-Vorschau konnte nicht geladen werden.';

  @override
  String get gcodeViewerLoading => 'G-Code wird heruntergeladen…';

  @override
  String get gcodeViewerParsing => 'Werkzeugpfad wird gelesen…';

  @override
  String get gcodeViewerTravels => 'Leerfahrten';

  @override
  String get gcodeViewerColorByFilament => 'Filament';

  @override
  String get gcodeViewerColorByFeature => 'Linientyp';

  @override
  String get gcodeViewerColorByHeight => 'Höhe';

  @override
  String get gcodeViewerColorByWidth => 'Breite';

  @override
  String get gcodeSingleLayer => 'Einzelschicht';

  @override
  String gcodeViewerFilamentSlot(int n) {
    return 'Filament $n';
  }

  @override
  String get gcodeViewerEmpty =>
      'In dieser Datei ist kein Werkzeugpfad vorhanden – sie wurde noch nicht geslict.';

  @override
  String gcodeViewerHttpError(int status) {
    return 'Der Server hat den G-Code für diese Datei nicht bereitgestellt ($status).';
  }

  @override
  String get gcodeFeatureWall => 'Wände';

  @override
  String get gcodeFeatureSparseInfill => 'Füllung';

  @override
  String get gcodeFeatureSolidInfill => 'Massive Füllung';

  @override
  String get gcodeFeatureSkirt => 'Skirt / Brim';

  @override
  String get gcodeFeatureSupport => 'Stützstruktur';

  @override
  String get gcodeFeatureGapFill => 'Lückenfüllung';

  @override
  String get gcodeFeatureBridge => 'Brücke / Überhang';

  @override
  String get gcodeFeatureIroning => 'Glätten';

  @override
  String get gcodeFeaturePrimeTower => 'Reinigungsturm';

  @override
  String get archiveNo3mfTitle =>
      'Einige der letzten Druckaufträge wurden ohne Vorschaubild archiviert';

  @override
  String get archiveNo3mfBody =>
      'Der Slicer hat die Datei .gcode.3mf nicht auf der Speicherkarte des Druckers abgelegt, daher konnte Bambuddy weder das Vorschaubild noch die Slicer-Metadaten abrufen. Meist ist im Slicer auf dem Tab „Device“ die Einstellung „Store sent files on external storage“ deaktiviert.';

  @override
  String get archiveNo3mfTitleInternal =>
      'Einige der letzten Druckaufträge verblieben im internen Speicher des Druckers';

  @override
  String get archiveNo3mfBodyInternal =>
      'Bambu Studio hat die geslicte Datei im internen Speicher des Druckers statt auf der Speicherkarte abgelegt, sodass über FTP nichts gelesen werden konnte. Bei der H2-Serie und beim P2S macht die Schaltfläche „Drucken“ dies immer – das Aktivieren der Slicer-Einstellung ändert daran nichts. Diese Druckaufträge werden trotzdem mit Name und Druckdauer archiviert, nur ohne Vorschaubild oder Slicer-Metadaten. Für vollständige Archive starte den Druck über Bambuddy oder slice in OrcaSlicer – in beiden Fällen mit einer Speicherkarte oder einem USB-Stick im Drucker.';

  @override
  String get archiveNo3mfTitleNoStorage =>
      'Einige der letzten Druckaufträge konnten nicht archiviert werden – kein Speicher im Drucker';

  @override
  String get archiveNo3mfBodyNoStorage =>
      'Der Drucker meldet, dass keine Speicherkarte oder kein USB-Stick eingesteckt ist. Die geslicte Datei konnte daher nirgends gespeichert werden und Bambuddy konnte nichts auslesen. Stecke ein Speichermedium ein, damit der nächste Druckauftrag vollständig archiviert wird.';

  @override
  String get archiveNo3mfDocs => 'Siehe Installationsschritt 4';

  @override
  String get archiveNo3mfDocsWhy => 'Warum das passiert';

  @override
  String get archiveNo3mfDismiss => 'Diesen Hinweis schließen';

  @override
  String get archiveNotSliceable =>
      'Dieser Druckauftrag hat keine Quelldatei und kein Modell, daher kann er nicht erneut geslict werden.';

  @override
  String get archiveDelete => 'Löschen';

  @override
  String get archiveDeleteTitle => 'Druckauftrag löschen?';

  @override
  String archiveDeleteBody(String name) {
    return '„$name“ aus dem Archiv entfernen.';
  }

  @override
  String get archiveDeletePurgeStats => 'Auch aus den Statistiken entfernen';

  @override
  String get archiveDeletePurgeStatsHint =>
      'Andernfalls bleibt der Druckauftrag in den Gesamtstatistiken erhalten.';

  @override
  String get archiveDeleted => 'Druckauftrag gelöscht';

  @override
  String get archiveDeleteFailed => 'Druckauftrag konnte nicht gelöscht werden';

  @override
  String get archiveSelectAll => 'Alle auswählen';

  @override
  String archiveSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ausgewählt',
      one: '1 ausgewählt',
    );
    return '$_temp0';
  }

  @override
  String archiveDeleteSelectedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Druckaufträge löschen?',
      one: '1 Druckauftrag löschen?',
    );
    return '$_temp0';
  }

  @override
  String get archiveDeleteSelectedBody =>
      'Die ausgewählten Druckaufträge aus dem Archiv entfernen.';

  @override
  String archiveDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Druckaufträge gelöscht',
      one: '1 Druckauftrag gelöscht',
    );
    return '$_temp0';
  }

  @override
  String archiveDeleteSomeFailed(int ok, int failed) {
    return '$ok gelöscht, $failed fehlgeschlagen';
  }

  @override
  String get archivePurgeOlder => 'Alte Druckaufträge bereinigen…';

  @override
  String get archivePurgeTitle => 'Alte Druckaufträge bereinigen';

  @override
  String get archivePurgeOlderThan => 'Älter als';

  @override
  String archivePurgeDaysOption(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days Tage',
      one: '1 Tag',
    );
    return '$_temp0';
  }

  @override
  String archivePurgePreview(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Druckaufträge · $size',
      one: '1 Druckauftrag · $size',
    );
    return '$_temp0';
  }

  @override
  String get archivePurgeNothing =>
      'Keine Druckaufträge älter als dieser Zeitraum.';

  @override
  String get archivePurgePreviewError =>
      'Vorschau konnte nicht geladen werden.';

  @override
  String archivePurgeResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Druckaufträge bereinigt',
      one: '1 Druckauftrag bereinigt',
      zero: 'Keine Druckaufträge bereinigt',
    );
    return '$_temp0';
  }

  @override
  String get pickPrinterTitle => 'Drucker auswählen';

  @override
  String get detailsShow => 'Details';

  @override
  String get detailsHide => 'Details ausblenden';

  @override
  String get cameraTooltip => 'Kamera';

  @override
  String get cameraConnecting => 'Verbindung zur Kamera wird hergestellt…';

  @override
  String get cameraError => 'Kamerastream konnte nicht geladen werden';

  @override
  String get cameraDemoUnavailable =>
      'Dieser Demo-Drucker ist offline, daher gibt es kein Kamerabild.';

  @override
  String get nozzleRack => 'Düsenhalter';

  @override
  String get nozzleRackMounted => 'am Werkzeugkopf';

  @override
  String nozzleRackPosition(int position, String diameter) {
    return 'Position $position: $diameter mm';
  }

  @override
  String nozzleRackPositionEmpty(int position) {
    return 'Position $position: leer';
  }

  @override
  String get externalInputs => 'Externe Eingänge';

  @override
  String externalInputsEmpty(int count) {
    return 'Alle $count externen Eingänge sind leer';
  }

  @override
  String get externalSpool => 'Externe Spule';

  @override
  String get traySlotEmpty => 'Leer';

  @override
  String get traySlotUnconfigured => 'Nicht konfiguriert';

  @override
  String get amsSlotFilament => 'Filament';

  @override
  String get amsLoad => 'Laden';

  @override
  String get amsUnload => 'Entladen';

  @override
  String get amsRfidReread => 'Tag neu einlesen';

  @override
  String get amsLoadStarted => 'Filament wird geladen…';

  @override
  String get amsUnloadStarted => 'Filament wird entladen…';

  @override
  String get amsRfidRereadStarted => 'Tag wird neu eingelesen…';

  @override
  String amsFeedTitle(String slot) {
    return '$slot in welche Düse zuführen?';
  }

  @override
  String get amsFeedPrompt =>
      'Der Filament Track Switch kann diesen Slot zu beiden Düsen leiten, daher kann der Drucker nicht selbst bestimmen, wohin das Filament geführt werden soll.';

  @override
  String get amsFeedAlreadyLoaded => 'bereits geladen';

  @override
  String get amsSwitchNotReady =>
      'Der Filament Track Switch ist noch nicht eingerichtet. Weise jedes AMS einem Einlass am Drucker zu und versuche es erneut.';

  @override
  String get amsUnloadSlotNotLoaded =>
      'Aus diesem Slot wird keine Düse versorgt';

  @override
  String amsUnloadAms3h(int slot) {
    return 'Slot $slot wird entladen. Sobald der Drucker dazu auffordert, zieh das Filament von Hand aus dem AMS 3H zurück.';
  }

  @override
  String amsLoadAms3hEmpty(int slot) {
    return 'In Slot $slot ist kein Filament. Schieb es in den Einlass, bis der AMS 3H es einzieht, und lade dann erneut.';
  }

  @override
  String dryAms3hSlots(int a, int b) {
    return 'Der AMS 3H trocknet nur die Slots $a und $b';
  }

  @override
  String get amsActionsWhilePrinting =>
      'Nicht verfügbar, während der Drucker druckt';

  @override
  String get amsSlotConfigure => 'Slot konfigurieren';

  @override
  String get amsSlotConfigTitle => 'Slot-Konfiguration';

  @override
  String get amsSlotConfigSearch => 'Profile suchen';

  @override
  String get amsSlotConfigColour => 'Farbe';

  @override
  String get amsSlotConfigApply => 'Auf Drucker schreiben';

  @override
  String get amsSlotConfigStarted => 'Slot wird konfiguriert…';

  @override
  String get amsSlotConfigNameNotSaved =>
      'Slot konfiguriert, aber der Name des Profils konnte nicht gespeichert werden';

  @override
  String get amsSlotConfigEmpty => 'Keine Filamentprofile verfügbar';

  @override
  String get amsSlotConfigNoMatch => 'Kein Profil entspricht der Suche';

  @override
  String get amsSlotConfigCloudHint =>
      'Melde dich bei Bambu Cloud an, um aus deinen eigenen Profilen zu wählen.';

  @override
  String get amsSlotConfigCloudAction => 'Anmelden';

  @override
  String get amsSlotConfigTierLocal => 'Importiert';

  @override
  String get amsSlotConfigTierCloud => 'Bambu Cloud';

  @override
  String get amsSlotConfigTierBuiltin => 'Integriert';

  @override
  String amsSlotConfigOnlyPrinter(String model) {
    return 'Nur für $model';
  }

  @override
  String amsSlotConfigOnlyPrinterHiding(String model, int hidden) {
    return 'Nur für $model ($hidden ausgeblendet)';
  }

  @override
  String get amsSlotConfigModelUnknown =>
      'Druckermodell unbekannt – alle Profile werden angezeigt';

  @override
  String get amsSlotConfigCurrent => 'Aktuell eingestellt';

  @override
  String get amsSlotConfigKProfile => 'K-Profil';

  @override
  String amsSlotConfigKProfileDefault(String value) {
    return 'Standard (K $value)';
  }

  @override
  String get amsSlotConfigKProfileOther => 'Weitere Profile';

  @override
  String get amsSlotConfigKProfileNone =>
      'Dieser Drucker hat keine gespeicherten K-Profile für diese Düse';

  @override
  String get amsSlotConfigKProfileUnavailable =>
      'K-Profile des Druckers konnten nicht gelesen werden';

  @override
  String amsSlotConfigNozzleGuess(String diameter) {
    return 'Der Drucker hat die Düsengröße nicht gemeldet – es wird $diameter mm angenommen';
  }

  @override
  String amsSlotConfigKProfileValue(String value) {
    return 'K $value';
  }

  @override
  String get amsSlotConfigColourCatalogue => 'Katalogfarben';

  @override
  String get amsSlotReset => 'Slot zurücksetzen';

  @override
  String get amsSlotResetConfirmTitle => 'Diesen Slot zurücksetzen?';

  @override
  String get amsSlotResetConfirmMessage =>
      'Der Drucker vergisst das hier konfigurierte Filament und Bambuddy vergisst, welches Profil es war.';

  @override
  String get amsSlotResetStarted => 'Slot wird zurückgesetzt…';

  @override
  String get extruderLeft => 'Linker Extruder';

  @override
  String get extruderRight => 'Rechter Extruder';

  @override
  String get extruderLeftShort => 'L';

  @override
  String get extruderRightShort => 'R';

  @override
  String amsHistoryTitle(String ams) {
    return '$ams-Verlauf';
  }

  @override
  String get amsHistoryHumidity => 'Luftfeuchtigkeit';

  @override
  String get amsHistoryTemperature => 'Temperatur';

  @override
  String get sensorHistoryCurrent => 'Aktuell';

  @override
  String get sensorHistoryAverage => 'Durchschnitt';

  @override
  String get sensorHistoryMin => 'Min.';

  @override
  String get sensorHistoryMax => 'Max.';

  @override
  String get sensorHistoryRange6h => '6 h';

  @override
  String get sensorHistoryRange24h => '24 h';

  @override
  String get sensorHistoryRange48h => '48 h';

  @override
  String get sensorHistoryRange7d => '7 d';

  @override
  String get amsHistoryGood => 'Gut';

  @override
  String get amsHistoryFair => 'Mittel';

  @override
  String get sensorHistoryEmpty => 'Keine Daten für diesen Zeitraum';

  @override
  String get sensorHistoryError => 'Verlauf konnte nicht geladen werden';

  @override
  String get amsHistoryRecordingInfo =>
      'Wird alle 5 Minuten aufgezeichnet, während der Drucker verbunden ist';

  @override
  String get heaterHistoryTitle => 'Temperaturverlauf';

  @override
  String get heaterHistoryReading => 'Messwert';

  @override
  String get heaterHistoryTarget => 'Zielwert';

  @override
  String get heaterHistoryRecordingInfo =>
      'Wird jede Minute aufgezeichnet, während der Drucker verbunden ist';

  @override
  String get doorOpen => 'Tür offen';

  @override
  String get doorClosed => 'Tür geschlossen';

  @override
  String get firmwareUpToDate => 'Firmware ist aktuell';

  @override
  String firmwareUpdateAvailable(String version) {
    return 'Firmware-Update verfügbar: $version';
  }

  @override
  String get statusUnavailable => 'Status nicht verfügbar';

  @override
  String get statusOffline => 'OFFLINE';

  @override
  String get online => 'online';

  @override
  String get offline => 'offline';

  @override
  String get widgetNoPrinter => 'Kein Drucker';

  @override
  String get widgetStatusPrinting => 'Druckt';

  @override
  String get widgetStatusPaused => 'Pausiert';

  @override
  String get widgetStatusFinished => 'Abgeschlossen';

  @override
  String get widgetStatusIdle => 'Bereit';

  @override
  String get widgetStatusOffline => 'Offline';

  @override
  String get widgetStatusError => 'Fehler';

  @override
  String get widgetMultiTitle => 'Drucker';

  @override
  String widgetMultiActive(int active, int total) {
    return '$active/$total aktiv';
  }

  @override
  String widgetMultiIdleCount(int count) {
    return '$count bereit';
  }

  @override
  String widgetMultiOfflineCount(int count) {
    return '$count offline';
  }

  @override
  String remaining(String time) {
    return '$time verbleibend';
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
  String get connectToServer => 'Mit Server verbinden';

  @override
  String get serverAddressLabel => 'Bambuddy-Serveradresse';

  @override
  String get serverAddressHint => 'z. B. 192.168.1.10:8000';

  @override
  String get serverAddressHelper =>
      'Fernzugriff: HTTPS über einen Reverse-Proxy verwenden';

  @override
  String get testConnection => 'Verbindung testen';

  @override
  String get serverRequiresAuth =>
      'Der Server erfordert eine Authentifizierung';

  @override
  String get authModeApiKey => 'API-Schlüssel (empfohlen)';

  @override
  String get authModeLogin => 'Benutzername & Passwort';

  @override
  String get apiKeyExplain =>
      'Ein API-Schlüssel läuft nicht ab und hat begrenzte Berechtigungen – erstelle einen auf dem Server: Einstellungen → API-Schlüssel.';

  @override
  String get apiKeyLabel => 'API-Schlüssel';

  @override
  String get saveAndConnect => 'Speichern und verbinden';

  @override
  String get loginExplain =>
      'Eine Sitzung läuft nach 24 h ab. Aktiviere „Angemeldet bleiben“, damit sich die App automatisch wieder anmeldet.';

  @override
  String get usernameLabel => 'Benutzername oder E-Mail';

  @override
  String get passwordLabel => 'Passwort';

  @override
  String get rememberMe => 'Angemeldet bleiben';

  @override
  String get rememberMeSubtitle =>
      'Das Passwort wird im verschlüsselten Speicher abgelegt (Android Keystore)';

  @override
  String get signInAndConnect => 'Anmelden und verbinden';

  @override
  String get twoFactorTitle => 'Zwei-Faktor-Authentifizierung';

  @override
  String get twoFactorMethodTotp => 'Authenticator';

  @override
  String get twoFactorMethodEmail => 'E-Mail';

  @override
  String get twoFactorMethodBackup => 'Backup-Code';

  @override
  String get twoFactorExplainTotp =>
      'Gib den 6-stelligen Code aus deiner Authenticator-App ein.';

  @override
  String get twoFactorExplainEmail =>
      'Lass dir vom Server einen 6-stelligen Code per E-Mail senden und gib ihn hier ein.';

  @override
  String get twoFactorExplainEmailSent =>
      'Ein 6-stelliger Code wurde an die Adresse deines Kontos gesendet. Er läuft in 10 Minuten ab.';

  @override
  String get twoFactorExplainBackup =>
      'Gib einen der 8-stelligen Backup-Codes ein, die du beim Einrichten der 2FA gespeichert hast. Jeder Code funktioniert nur einmal.';

  @override
  String get twoFactorCodeLabel => 'Code';

  @override
  String get twoFactorSendEmail => 'Code per E-Mail senden';

  @override
  String get twoFactorResendEmail => 'Neuen Code senden';

  @override
  String get twoFactorVerify => 'Bestätigen und verbinden';

  @override
  String get twoFactorBack => 'Anderes Konto verwenden';

  @override
  String get twoFactorSessionNote =>
      'Die App kann eine 2FA-Sitzung nicht selbstständig erneuern, daher fragt sie erneut, wenn diese abläuft. Ein API-Schlüssel läuft nicht ab und überspringt diesen Schritt.';

  @override
  String get tryDemo => 'Demo ausprobieren';

  @override
  String customCaTrusted(String name) {
    return 'Vertrauenswürdige CA: $name';
  }

  @override
  String get customCaRemove => 'CA-Zertifikat entfernen';

  @override
  String get certificateImport => 'Zertifikat importieren';

  @override
  String get certificateInvalid => 'Diese Datei enthält kein Zertifikat';

  @override
  String get clientCertInvalid =>
      'Diese Datei enthält kein Zertifikat mit Schlüssel';

  @override
  String get customCaPickFailed => 'Die Datei konnte nicht geöffnet werden';

  @override
  String clientCertInUse(String name) {
    return 'Client-Zertifikat: $name';
  }

  @override
  String get clientCertRemove => 'Client-Zertifikat entfernen';

  @override
  String get clientCertWrongPassword => 'Falsches Zertifikatspasswort';

  @override
  String get clientCertPasswordTitle => 'Zertifikatspasswort';

  @override
  String get certificatesTitle => 'Zertifikate';

  @override
  String get customCaRemoveTitle => 'CA-Zertifikat entfernen?';

  @override
  String get customCaRemoveMessage =>
      'Die App vertraut dann keinen Servern mehr, die es signiert hat.';

  @override
  String get clientCertRemoveTitle => 'Client-Zertifikat entfernen?';

  @override
  String get clientCertRemoveMessage =>
      'Ein Server, der es verlangt, lehnt die App dann ab.';

  @override
  String get certificatesRemoveAll => 'Alle Zertifikate entfernen';

  @override
  String get certificatesRemoveAllTitle => 'Alle Zertifikate entfernen?';

  @override
  String get certificatesRemoveAllMessage =>
      'Die App erreicht dann keine Server mehr, die sie brauchen.';

  @override
  String get certificateRemoveConfirm => 'Entfernen';

  @override
  String get scanApiKeyTitle => 'API-Schlüssel scannen';

  @override
  String get scanApiKeyHint =>
      'Kamera auf den QR-Code des API-Schlüssels richten';

  @override
  String get cameraPermissionTitle => 'Kamerazugriff erforderlich';

  @override
  String get cameraPermissionBody =>
      'Erlaube den Kamerazugriff, um QR-Codes zu scannen.';

  @override
  String get scannerTorch => 'Taschenlampe';

  @override
  String get errMissingUrl => 'Serveradresse eingeben';

  @override
  String get errMissingApiKey => 'API-Schlüssel eingeben';

  @override
  String get errMissingCredentials => 'Benutzername und Passwort eingeben';

  @override
  String get errRequiresServerSetup =>
      'Der Server erfordert eine Ersteinrichtung — schließe sie im Browser ab und kehre hierher zurück.';

  @override
  String get errServerUnreachable => 'Server nicht erreichbar';

  @override
  String get errUnauthorized => 'Nicht autorisiert';

  @override
  String get errForbidden =>
      'Nicht zulässig — der Server hat diese Aktion abgelehnt';

  @override
  String errForbiddenDetail(String reason) {
    return 'Nicht zulässig: $reason';
  }

  @override
  String get errApiKeyOwnerDisabled =>
      'Das Konto, zu dem dieser API-Schlüssel gehört, wurde deaktiviert oder gelöscht — der Schlüssel bleibt abgelehnt, bis das Konto wiederhergestellt wird.';

  @override
  String errBadResponse(int code) {
    return 'Server antwortete mit Fehler $code';
  }

  @override
  String get errBadCertificate =>
      'Das Zertifikat des Servers ist nicht vertrauenswürdig';

  @override
  String get errClientCertRefused =>
      'Der Server verlangt ein gültiges Client-Zertifikat';

  @override
  String get errConnection => 'Verbindungsfehler';

  @override
  String get errMalformedResponse => 'Ungültige Serverantwort';

  @override
  String get errNotBambuddy =>
      'Unter dieser Adresse läuft kein Bambuddy-kompatibler Server — prüfe den Port und entferne einen eventuellen Pfad dahinter.';

  @override
  String get errInvalidCredentials =>
      'Ungültiger Benutzername oder ungültiges Passwort';

  @override
  String get errTwoFactorUnsupported =>
      'Konto erfordert 2FA — in dieser Version nicht unterstützt. Verwende einen API-Schlüssel (Einstellungen → API-Schlüssel auf dem Server).';

  @override
  String get errTwoFactorCodeRejected =>
      'Falscher Code — überprüfe ihn und versuche es erneut.';

  @override
  String get errTwoFactorChallengeExpired =>
      'Der Anmeldeversuch ist abgelaufen — gib dein Passwort erneut ein, um einen neuen Code zu erhalten.';

  @override
  String get errTwoFactorMethodUnavailable =>
      'Diese Methode ist für dieses Konto nicht verfügbar — wähle eine andere.';

  @override
  String get errTwoFactorEmailUnavailable =>
      'Der Server konnte den Code nicht senden — es ist keine E-Mail-Konfiguration vorhanden oder das Konto hat keine Adresse. Verwende eine andere Methode.';

  @override
  String get errMissingTwoFactorCode => 'Code eingeben';

  @override
  String get errApiKeyRejected =>
      'API-Schlüssel abgelehnt — überprüfe den Schlüssel und seinen Scope (can_read_status erforderlich)';

  @override
  String get errTooManyAttempts =>
      'Zu viele Versuche — der Server blockiert die Anmeldung für einige Minuten. Warte kurz und versuche es erneut, oder verwende einen API-Schlüssel.';

  @override
  String notifOngoingBody(int percent, String eta) {
    return '$percent% · ETA $eta';
  }

  @override
  String get demoSettingsSection => 'Demo';

  @override
  String get demoPrintingCountTitle => 'Druckende Drucker';

  @override
  String get demoPrintingCountDesc =>
      'Wie viele Drucker in der Demo gleichzeitig drucken — um zu sehen, was mehrere mit dem Dashboard und der laufenden Benachrichtigung machen.';

  @override
  String notifOngoingMultiBody(String printer, int percent, String eta) {
    return '$printer ($percent% · ETA $eta)';
  }

  @override
  String notifOngoingMultiBodyNoEta(String printer, int percent) {
    return '$printer ($percent%)';
  }

  @override
  String get printFinishedTitle => 'Druck abgeschlossen';

  @override
  String printFinishedBody(String name) {
    return '$name ist fertig';
  }

  @override
  String get printFailedTitle => 'Druck fehlgeschlagen';

  @override
  String printFailedBody(String name) {
    return '$name fehlgeschlagen';
  }

  @override
  String get notifStartedTitle => 'Druck gestartet';

  @override
  String notifStartedBody(String name) {
    return 'Druck von $name gestartet';
  }

  @override
  String get notifFirstLayerTitle => 'Erste Schicht fertig';

  @override
  String notifFirstLayerBody(String name) {
    return '$name hat die erste Schicht abgeschlossen';
  }

  @override
  String notifMilestoneTitle(int percent) {
    return '$percent% gedruckt';
  }

  @override
  String notifMilestoneBody(String name, int percent) {
    return '$name ist zu $percent% fertig';
  }

  @override
  String get notifPlateTitle => 'Druckplatte nicht leer';

  @override
  String notifPlateBody(String printer) {
    return 'Bei $printer muss die Druckplatte vor dem nächsten Auftrag geräumt werden';
  }

  @override
  String get notifOfflineTitle => 'Drucker offline';

  @override
  String notifOfflineBody(String printer) {
    return '$printer hat die Verbindung verloren';
  }

  @override
  String get notifErrorTitle => 'Druckerfehler';

  @override
  String notifErrorBody(String printer, String detail) {
    return '$printer: $detail';
  }

  @override
  String get notifLowFilamentTitle => 'Niedriger Filamentstand';

  @override
  String notifLowFilamentBody(String printer, int percent) {
    return '$printer hat noch $percent% Filament übrig';
  }

  @override
  String get notifHumidityTitle => 'AMS-Feuchtigkeit hoch';

  @override
  String get notifHumidityHtTitle => 'AMS-HT-Feuchtigkeit hoch';

  @override
  String notifHumidityBody(String printer, int value) {
    return '$printer: AMS-Feuchtigkeit liegt bei $value%';
  }

  @override
  String get notifBedCooledTitle => 'Druckbett abgekühlt';

  @override
  String notifBedCooledBody(String printer, int temp) {
    return 'Druckbett von $printer auf $temp°C abgekühlt';
  }

  @override
  String get notifSettingsTitle => 'Benachrichtigungen';

  @override
  String get notifSettingsHint =>
      'Wähle, welche Ereignisse eine Benachrichtigung auslösen. Änderungen werden beim nächsten Start der Hintergrundüberwachung wirksam.';

  @override
  String get notifMasterTitle => 'Ereignisbenachrichtigungen';

  @override
  String get notifMasterDesc =>
      'Ausschalten, um alle Alarme stummzuschalten. Die laufende Benachrichtigung über den Druckfortschritt bleibt erhalten.';

  @override
  String get notifEventsHeader => 'Ereignisse';

  @override
  String get notifExtrasHeader => 'Details';

  @override
  String get notifFinishPhotoTitle => 'Foto des fertigen Drucks';

  @override
  String get notifFinishPhotoDesc =>
      'Fügt der Benachrichtigung über Abschluss oder Fehlschlag das Foto hinzu, das der Server nach dem Druck aufnimmt, sobald es verfügbar ist';

  @override
  String get alarmHeader => 'Wecker';

  @override
  String get alarmTitle => 'Mit einem Wecker wecken';

  @override
  String get alarmDesc =>
      'Klingelt auf dem Sperrbildschirm, bis du ihn stoppst';

  @override
  String get alarmEvtFinished => 'Druck abgeschlossen';

  @override
  String get alarmEvtFinishedDesc => 'Ein Druck wurde erfolgreich beendet';

  @override
  String get alarmEvtBlocked => 'Druck durch Fehler gestoppt';

  @override
  String get alarmEvtBlockedDesc =>
      'Ein Fehler hat den Druck pausiert oder gestoppt, oder der Druck ist fehlgeschlagen';

  @override
  String get alarmEvtDrying => 'Trocknung abgeschlossen';

  @override
  String get alarmEvtDryingDesc =>
      'Ein AMS-Trocknungszyklus ist zu Ende gelaufen';

  @override
  String get alarmWindowTitle => 'Nur zu bestimmten Zeiten';

  @override
  String get alarmWindowDesc =>
      'Außerhalb dieser Zeiten bleibt der Wecker still';

  @override
  String get alarmWindowFrom => 'Von';

  @override
  String get alarmWindowTo => 'Bis';

  @override
  String alarmRingFor(int minutes) {
    return 'Klingelt $minutes min';
  }

  @override
  String get alarmRingForDesc => 'Danach verstummt er von selbst';

  @override
  String alarmMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get alarmStop => 'Stopp';

  @override
  String get alarmTest => 'Wecker testen';

  @override
  String get alarmTestBody => 'So klingt der Wecker';

  @override
  String get alarmTestFailed =>
      'Der Wecker konnte nicht klingeln. Prüfe, ob Benachrichtigungen aktiviert sind.';

  @override
  String get alarmFullScreenNeeded =>
      'Ohne Berechtigung überdeckt der Wecker den Sperrbildschirm nicht';

  @override
  String get alarmFullScreenAllow => 'Erlauben';

  @override
  String get alarmHoursHeader => 'Uhrzeiten';

  @override
  String get alarmLengthHeader => 'Wie lange';

  @override
  String get alarmSettingsSubtitle =>
      'Was ihn auslöst, zu welchen Uhrzeiten und wie lange';

  @override
  String get alarmExcludedLocationsHeader => 'Ausgeschlossene Standorte';

  @override
  String get alarmExcludedPrintersHeader => 'Ausgeschlossene Drucker';

  @override
  String get alarmExcludeLocationDesc =>
      'Kein Drucker hier löst den Wecker aus';

  @override
  String get alarmExcludePrinterDesc =>
      'Dieser Drucker löst den Wecker nie aus';

  @override
  String alarmExcludedWithLocation(String location) {
    return 'Mit dem Standort $location ausgeschlossen';
  }

  @override
  String get notifThresholdsHeader => 'Schwellenwerte';

  @override
  String get notifEvtStarted => 'Druck gestartet';

  @override
  String get notifEvtStartedDesc => 'Wenn ein Druck beginnt';

  @override
  String get notifEvtFinished => 'Druck abgeschlossen';

  @override
  String get notifEvtFinishedDesc =>
      'Wenn ein Druck erfolgreich abgeschlossen wird';

  @override
  String get notifEvtFailed => 'Druck fehlgeschlagen';

  @override
  String get notifEvtFailedDesc => 'Wenn ein Druck fehlschlägt';

  @override
  String get notifEvtFirstLayer => 'Erste Schicht fertig';

  @override
  String get notifEvtFirstLayerDesc =>
      'Wenn die erste Schicht fertiggestellt ist';

  @override
  String get notifEvtMilestones => 'Fortschrittsmeilensteine';

  @override
  String get notifEvtMilestonesDesc => 'Bei 25%, 50% und 75%';

  @override
  String get notifEvtPlate => 'Druckplatte nicht leer';

  @override
  String get notifEvtPlateDesc =>
      'Wenn die Druckplatte vor dem nächsten Auftrag geräumt werden muss';

  @override
  String get notifEvtOffline => 'Drucker offline';

  @override
  String get notifEvtOfflineDesc => 'Wenn ein Drucker die Verbindung verliert';

  @override
  String get notifEvtError => 'Druckerfehler (HMS)';

  @override
  String get notifEvtErrorDesc => 'Wenn der Drucker einen HMS-Fehler meldet';

  @override
  String get notifEvtLowFilament => 'Niedriger Filamentstand';

  @override
  String get notifEvtLowFilamentDesc =>
      'Wenn das verbleibende Filament unter den Schwellenwert fällt';

  @override
  String get notifEvtHumidity => 'AMS-Feuchtigkeit hoch';

  @override
  String get notifEvtHumidityDesc =>
      'Wenn die AMS-Feuchtigkeit über den Schwellenwert steigt';

  @override
  String get notifEvtBedCooled => 'Druckbett abgekühlt';

  @override
  String get notifEvtBedCooledDesc =>
      'Wenn das Druckbett nach einem Druck abkühlt';

  @override
  String notifBedCooledThreshold(int temp) {
    return 'Druckbett unter $temp°C abgekühlt';
  }

  @override
  String printPauseAtLayer(int layer) {
    return 'Schicht $layer';
  }

  @override
  String printPauseA11yIn(String duration, int layer) {
    return 'Nächste Pause, Schicht $layer: $duration';
  }

  @override
  String printPauseA11yLayer(int layer) {
    return 'Nächste Pause bei Schicht $layer';
  }

  @override
  String get serverSettingsPauseWarningSubtitle =>
      'Wie lange vor einer Pause gewarnt wird';

  @override
  String get pauseWarningTitle => 'Pausenwarnung';

  @override
  String pauseWarningLabel(String duration) {
    return 'Vorwarnzeit: $duration';
  }

  @override
  String get pauseWarningDesc =>
      'Eine Servereinstellung: Sie bestimmt auch, wann der Server selbst warnt, und gilt für jedes Gerät.';

  @override
  String get notifEvtPauseUpcoming => 'Pause steht bevor';

  @override
  String get notifEvtPauseUpcomingDesc =>
      'Warnt vor einer Pause, die der Slicer in den Druck eingefügt hat';

  @override
  String get notifPauseUpcomingTitle => 'Pause steht bevor';

  @override
  String notifPauseUpcomingBody(String name, int minutes, int layer) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes Minuten',
      one: '$minutes Minute',
      zero: 'weniger als einer Minute',
    );
    return '$name: Pause in $_temp0, bei Schicht $layer';
  }

  @override
  String notifHumidityThreshold(int value) {
    return 'AMS-Feuchtigkeit über $value%';
  }

  @override
  String notifLowFilamentThreshold(int percent) {
    return 'Niedriger Filamentstand unter $percent%';
  }

  @override
  String get notifEventsMenu => 'Benachrichtigungsereignisse';

  @override
  String get hmsViewInWiki => 'Im Bambu-Wiki öffnen';

  @override
  String hmsErrorsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fehler',
      one: '1 Fehler',
    );
    return '$_temp0';
  }

  @override
  String get hmsDismissAll => 'Alle verwerfen';

  @override
  String get hmsDismissed => 'Fehler auf dem Drucker gelöscht';

  @override
  String hmsStillReported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Der Drucker meldet weiterhin $count Fehler',
      one: 'Der Drucker meldet weiterhin 1 Fehler',
    );
    return '$_temp0';
  }

  @override
  String get hmsActionSent => 'An den Drucker gesendet';

  @override
  String get hmsActionNotAcknowledged =>
      'Der Drucker hat die Aktion nicht bestätigt — überprüfe seinen Bildschirm';

  @override
  String get hmsStopConfirmTitle => 'Druck abbrechen?';

  @override
  String hmsStopConfirmBody(String printer) {
    return '$printer bricht den Druckauftrag ab. Dies kann nicht rückgängig gemacht werden.';
  }

  @override
  String get hmsStopConfirmAction => 'Druck abbrechen';

  @override
  String get hmsActionResume => 'Fortsetzen';

  @override
  String get hmsActionResumeDefects => 'Trotzdem fortsetzen';

  @override
  String get hmsActionResumeSolved => 'Behoben, fortsetzen';

  @override
  String get hmsActionProblemSolvedResume => 'Behoben, fortsetzen';

  @override
  String get hmsActionFilamentLoadedResume => 'Geladen, fortsetzen';

  @override
  String get hmsActionProceed => 'Fortfahren';

  @override
  String get hmsActionStopPrinting => 'Stopp';

  @override
  String get hmsActionIgnoreResume => 'Ignorieren, fortsetzen';

  @override
  String get hmsActionIgnoreNoReminder => 'Immer ignorieren';

  @override
  String get hmsActionDontRemind => 'Nicht erinnern';

  @override
  String get hmsActionNoReminder => 'Verwerfen';

  @override
  String get hmsActionFilamentExtruded => 'Extrudiert';

  @override
  String get hmsActionRetryFilamentExtruded => 'Noch nicht, wiederholen';

  @override
  String get hmsActionContinue => 'Fertig, weiter';

  @override
  String get hmsActionRetrySolved => 'Behoben, wiederholen';

  @override
  String get hmsActionDone => 'Fertig';

  @override
  String get hmsActionRetry => 'Wiederholen';

  @override
  String get hmsActionResumePlain => 'Fortsetzen';

  @override
  String get hmsActionConfirm => 'Bestätigen';

  @override
  String get hmsActionAbort => 'Abbrechen';

  @override
  String get hmsActionOk => 'OK';

  @override
  String get hmsActionRecheck => 'Erneut prüfen';

  @override
  String get hmsActionTurnOffFireAlarm => 'Alarm ausschalten';

  @override
  String get hmsActionStopDrying => 'Trocknen beenden';

  @override
  String get hmsActionDisablePurification => 'Luftreinigung deaktivieren';

  @override
  String get batteryOptTitle => 'Zuverlässige Hintergrundbenachrichtigungen';

  @override
  String get batteryOptBody =>
      'Damit Druckbenachrichtigungen im Hintergrund zuverlässig funktionieren, erlaube Bambuddy die Ausführung ohne Akku-Einschränkungen. Auf Samsung-Geräten ist dies unerlässlich.';

  @override
  String get batteryOptAllow => 'Einstellungen öffnen';

  @override
  String get batteryOptLater => 'Später';

  @override
  String get batteryOptMenu => 'Hintergrundbenachrichtigungen';

  @override
  String get notificationsReady => 'Benachrichtigungen sind eingerichtet';

  @override
  String get notificationsBlocked =>
      'Benachrichtigungen sind deaktiviert — aktiviere sie in den Systemeinstellungen';

  @override
  String get bgServiceTitle => 'Bambuddy';

  @override
  String get bgServiceText => 'Drucker werden überwacht';

  @override
  String get wearOngoingChannel => 'Druckfortschritt';

  @override
  String get bgMonitoringToggle => 'Hintergrundüberwachung';

  @override
  String get bgMonitoringSubtitle =>
      'Drucke weiter überwachen, während die App geschlossen ist. Zeigt eine dauerhafte Benachrichtigung an.';

  @override
  String get bgMonitoringOn => 'Hintergrundüberwachung an';

  @override
  String get bgMonitoringOff => 'Hintergrundüberwachung aus';

  @override
  String get navDashboard => 'Drucker';

  @override
  String get navQueue => 'Warteschlange';

  @override
  String get navArchive => 'Archiv';

  @override
  String get navMaintenance => 'Wartung';

  @override
  String get navFilaments => 'Filamente';

  @override
  String get inventoryEmpty => 'Keine Spulen im Bestand';

  @override
  String get inventoryNoMatches => 'Keine Filamente entsprechen deiner Suche';

  @override
  String get inventorySearchHint => 'ID, Material, Marke, Farbe suchen…';

  @override
  String get inventoryLowStock => 'Niedrig';

  @override
  String get inventoryFilters => 'Filter';

  @override
  String get inventoryFilterStatus => 'Status';

  @override
  String get inventoryStatusActive => 'Aktiv';

  @override
  String get inventoryStatusArchived => 'Archiviert';

  @override
  String get inventoryFilterStock => 'Bestand';

  @override
  String get inventoryStockAll => 'Alle';

  @override
  String get inventoryStockLow => 'Niedriger Bestand';

  @override
  String get inventoryFilterMaterial => 'Material';

  @override
  String get inventoryFilterBrand => 'Marke';

  @override
  String get inventoryFiltersClear => 'Alle zurücksetzen';

  @override
  String get inventorySortLabel => 'Sortieren nach';

  @override
  String get inventorySortStandard => 'Standard';

  @override
  String get inventorySortUsage => 'Verbrauch';

  @override
  String get inventorySortAdded => 'Hinzugefügt am';

  @override
  String get inventorySortPrice => 'Preis/kg';

  @override
  String get inventorySortId => 'ID';

  @override
  String inventorySpoolCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Spulen',
      one: 'Spule',
    );
    return '$count $_temp0';
  }

  @override
  String inventoryRemaining(String grams) {
    return '$grams g übrig';
  }

  @override
  String inventoryTotalConsumed(String weight) {
    return '$weight verbraucht';
  }

  @override
  String inventoryOfTotal(int total) {
    return 'von $total g';
  }

  @override
  String get inventoryLocation => 'Lagerort';

  @override
  String get inventoryNozzleTemp => 'Düsentemperatur';

  @override
  String get inventoryNote => 'Notiz';

  @override
  String get inventoryTag => 'Tag';

  @override
  String get inventoryUsageHistory => 'Verbrauchsverlauf';

  @override
  String get inventoryUsageEmpty => 'Noch kein Verbrauch erfasst';

  @override
  String inventoryUsageWeight(String grams) {
    return '$grams g';
  }

  @override
  String get inventoryKProfiles => 'Kalibrierung (K)';

  @override
  String inventoryKProfileLine(String nozzle, String k) {
    return '$nozzle mm · K $k';
  }

  @override
  String get inventoryAddSpool => 'Spule hinzufügen';

  @override
  String inventoryAddSpools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Spulen',
      one: 'Spule',
    );
    return '$count $_temp0 hinzufügen';
  }

  @override
  String get inventoryNewSpool => 'Neue Spule';

  @override
  String get inventoryEditSpool => 'Spule bearbeiten';

  @override
  String get inventorySave => 'Speichern';

  @override
  String get inventoryQuantityHint =>
      'Mehrere identische Spulen auf einmal erstellen';

  @override
  String get inventoryEdit => 'Bearbeiten';

  @override
  String get inventoryDuplicate => 'Duplizieren';

  @override
  String get inventoryDelete => 'Löschen';

  @override
  String get inventoryArchive => 'Archivieren';

  @override
  String get inventoryRestore => 'Wiederherstellen';

  @override
  String get inventoryResetUsage => 'Verbrauch zurücksetzen';

  @override
  String get inventoryFieldSlicerPreset => 'Slicer-Profil';

  @override
  String get inventorySlicerPresetHint =>
      'Druckprofil, mit dem diese Spule hinzugefügt wird';

  @override
  String get inventorySlicerPresetNone => 'Kein Profil';

  @override
  String get inventorySlicerPresetSearch => 'Profile suchen…';

  @override
  String get inventorySlicerPresetUnavailable =>
      'Keine Slicer-Profile verfügbar. Aktiviere das Slicing auf dem Server (und verbinde die Bambu Cloud für Cloud-Profile).';

  @override
  String get inventorySectionPrinterPresets => 'Profile pro Druckermodell';

  @override
  String get inventoryPrinterPresetsHint =>
      'Eine Auswahl hier hat Vorrang vor dem Profil der Spule.';

  @override
  String get inventoryPrinterPresetDefault => 'Wie auf der Spule';

  @override
  String inventoryPrinterPresetNozzle(String model, String diameter) {
    return '$model · Düse $diameter';
  }

  @override
  String get inventoryPrinterPresetsLoadFailed =>
      'Nicht gelesen — beim Speichern bleiben sie unverändert.';

  @override
  String inventoryProfileDefaultPrefilled(String product) {
    return 'Aus der Vorgabe für $product übernommen';
  }

  @override
  String get inventoryProfileDefaultUse => 'Als Vorgabe verwenden';

  @override
  String inventoryProfileDefaultFor(String product) {
    return 'für $product';
  }

  @override
  String get inventoryProfileDefaultNeedsMaterial =>
      'Zuerst das Material angeben';

  @override
  String get inventoryProfileDefaultScope => 'Gilt für';

  @override
  String get inventoryProfileDefaultAllColors => 'Alle Farben';

  @override
  String inventoryProfileDefaultColorOnly(String color) {
    return 'Nur $color';
  }

  @override
  String get inventoryProfileDefaultSaveFailed =>
      'Spule gespeichert, die Vorgabe jedoch nicht.';

  @override
  String get serverSettingsProfileDefaultsSubtitle =>
      'Womit neue Spulen starten';

  @override
  String get profileDefaultsTitle => 'Profilvorgaben';

  @override
  String get profileDefaultsDescription =>
      'Speichere eine mit „Als Vorgabe verwenden“ im Spulenformular. Anwenden ergänzt nur, was Spulen fehlt.';

  @override
  String get profileDefaultsEmpty => 'Noch keine Vorgaben gespeichert';

  @override
  String get profileDefaultsApply => 'Auf Spulen anwenden';

  @override
  String profileDefaultsApplied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Spulen ergänzt',
      one: '$count Spule ergänzt',
      zero: 'Keine Spule brauchte es',
    );
    return '$_temp0';
  }

  @override
  String get profileDefaultsDeleteTitle => 'Diese Vorgabe löschen?';

  @override
  String profileDefaultsDeleteBody(String product) {
    return '$product: neue Spulen starten nicht mehr damit. Spulen, die sie schon erhalten haben, behalten sie.';
  }

  @override
  String profileDefaultsModelPresets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Modellprofile',
      one: '$count Modellprofil',
    );
    return '$_temp0';
  }

  @override
  String profileDefaultsKProfiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count K-Profile',
      one: '$count K-Profil',
    );
    return '$_temp0';
  }

  @override
  String get inventoryFieldMaterial => 'Material';

  @override
  String get inventoryFieldBrand => 'Marke';

  @override
  String get inventoryFieldSubtype => 'Variante';

  @override
  String get inventoryFieldColorName => 'Farbname';

  @override
  String get inventoryFieldColorHex => 'Farbe (Hex)';

  @override
  String get inventoryFieldLabelWeight => 'Spulengewicht (g)';

  @override
  String get inventoryFieldCostPerKg => 'Kosten pro kg';

  @override
  String get inventoryFieldLowStock =>
      'Schwellenwert für niedrigen Bestand (%)';

  @override
  String get inventoryFieldLocation => 'Lagerort';

  @override
  String get inventoryFieldNote => 'Notiz';

  @override
  String get inventoryFieldRequired => 'Erforderlich';

  @override
  String get inventoryFieldInvalidNumber => 'Zahl eingeben';

  @override
  String inventoryFieldRange(int min, int max) {
    return 'Wert von $min bis $max eingeben';
  }

  @override
  String get inventoryFieldNegative => 'Wert von mindestens 0 eingeben';

  @override
  String get inventorySectionFilament => 'Filament';

  @override
  String get inventorySectionColor => 'Farbe';

  @override
  String get inventorySectionAdditional => 'Zusätzliches';

  @override
  String get inventoryFieldEmptySpoolWeight => 'Leergewicht der Spule (g)';

  @override
  String get inventoryCoreWeightSelect => 'Auswählen…';

  @override
  String get inventoryCoreWeightSearch => 'Spulen suchen…';

  @override
  String get inventoryFieldRemainingWeight => 'Verbleibendes Gewicht (g)';

  @override
  String get inventoryFieldMeasuredWeight => 'Gemessenes Gewicht (g)';

  @override
  String get inventoryFieldCategory => 'Kategorie';

  @override
  String get inventoryFieldMaterialNumber => 'Materialnummer';

  @override
  String get inventoryMaterialNumberHint =>
      'Gilt für alle Spulen eines Produkts.';

  @override
  String get inventorySpoolmanCannotClear =>
      'Spoolman erlaubt es nicht, diesen Wert zu entfernen. Ändere ihn stattdessen.';

  @override
  String get inventoryFieldExtraColors => 'Zusätzliche Farben';

  @override
  String get inventoryExtraColorsHint => '2–8 Hex-Werte, kommagetrennt';

  @override
  String get inventoryFieldEffect => 'Effekt';

  @override
  String get inventoryEffectNone => 'Keiner';

  @override
  String get inventoryColorCatalog => 'Farbkatalog';

  @override
  String get inventoryColorSearchHint => 'Farben suchen…';

  @override
  String get inventoryColorPickTitle => 'Farbe auswählen';

  @override
  String get inventoryColorSelect => 'Auswählen';

  @override
  String get inventoryColorNone => 'Keine Farbe';

  @override
  String get inventoryLowStockHint =>
      'Leer lassen, um den globalen Schwellenwert zu verwenden';

  @override
  String inventoryRemainingOfLabel(int total) {
    return 'von $total g';
  }

  @override
  String get inventoryDeleteTitle => 'Spule löschen?';

  @override
  String inventoryDeleteConfirm(String name) {
    return '$name dauerhaft löschen? Dies kann nicht rückgängig gemacht werden.';
  }

  @override
  String get inventoryResetUsageConfirm =>
      'Zähler für verbrauchtes Filament auf null zurücksetzen? Zukünftige Drucke zählen wieder ab null — das verbleibende Gewicht wird nicht geändert.';

  @override
  String get inventorySpoolCreated => 'Spule hinzugefügt';

  @override
  String inventorySpoolsCreated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Spulen',
      one: 'Spule',
    );
    return '$count $_temp0 hinzugefügt';
  }

  @override
  String get inventorySpoolUpdated => 'Spule aktualisiert';

  @override
  String get inventorySpoolDeleted => 'Spule gelöscht';

  @override
  String get inventorySpoolArchived => 'Spule archiviert';

  @override
  String get inventorySpoolRestored => 'Spule wiederhergestellt';

  @override
  String get inventoryUsageReset => 'Zähler zurückgesetzt';

  @override
  String get inventoryUnassign => 'Zuweisung aufheben';

  @override
  String get inventoryAssign => 'Slot zuweisen';

  @override
  String get inventoryAssignPrinter => 'Drucker';

  @override
  String get inventoryAssignNoPrinters => 'Keine Drucker verfügbar';

  @override
  String get inventorySlotAms => 'AMS-Slot';

  @override
  String get inventoryAssignUnit => 'AMS-Einheit';

  @override
  String get inventoryAssignSlot => 'Slot';

  @override
  String get inventoryAssignInput => 'Eingang';

  @override
  String get inventoryAssignExtruder => 'Extruder';

  @override
  String get inventoryAssignExternalHint =>
      'Weist dem externen Spulenhalter zu';

  @override
  String get inventoryAssignConfirm => 'Zuweisen';

  @override
  String get inventoryAssignTitle => 'Spule zuweisen';

  @override
  String get inventoryAssignCurrent => 'Derzeit in diesem Slot';

  @override
  String get inventoryAssignPick => 'Spule auswählen';

  @override
  String get inventoryTagBound =>
      'Die Spule in diesem Slot hat einen Tag, daher wird sie über den Tag verknüpft und nicht hier zugewiesen.';

  @override
  String get inventoryReassignTitle => 'Spule verschieben?';

  @override
  String inventoryReassignMessage(String slot) {
    return 'Diese Spule befindet sich derzeit in $slot. Sie wird von dort entfernt und diesem Slot zugewiesen.';
  }

  @override
  String get inventoryReassignAction => 'Verschieben';

  @override
  String get inventorySpoolAssigned => 'Spule zugewiesen';

  @override
  String get inventorySpoolUnassigned => 'Zuweisung der Spule aufgehoben';

  @override
  String get inventoryFromSlot => 'Zum Inventar hinzufügen';

  @override
  String get inventoryFromSlotHint =>
      'Die vom Drucker in diesem Slot gemeldete Spule mit RFID-Tag erfassen';

  @override
  String get inventoryFromSlotDone =>
      'Spule hinzugefügt und dem Slot zugewiesen';

  @override
  String get inventoryFromSlotNoTag =>
      'Der Drucker meldet in diesem Slot keine Spule mit RFID-Tag mehr';

  @override
  String get inventoryFromSlotOffline =>
      'Der Drucker ist nicht verbunden und kann nicht ermitteln, was sich im Slot befindet';

  @override
  String get inventoryFromSlotUnsupported =>
      'Diese Serverversion kann keine Spule direkt aus einem Slot hinzufügen';

  @override
  String get inventoryScanSpool => 'QR scannen';

  @override
  String get inventoryScanTitle => 'Spulen-QR scannen';

  @override
  String get inventoryScanHint => 'Richte die Kamera auf den QR-Code der Spule';

  @override
  String inventoryScanNotFound(int id) {
    return 'Spule #$id nicht gefunden';
  }

  @override
  String inventorySelectedCount(int count) {
    return '$count ausgewählt';
  }

  @override
  String get inventorySelectAll => 'Alle auswählen';

  @override
  String inventoryBulkArchiveTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Spulen',
      one: 'Spule',
    );
    return '$count $_temp0 archivieren?';
  }

  @override
  String get inventoryBulkArchiveBody =>
      'Sie werden aus der aktiven Liste ausgeblendet. Du kannst sie später wiederherstellen.';

  @override
  String inventoryBulkRestoreTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Spulen',
      one: 'Spule',
    );
    return '$count $_temp0 wiederherstellen?';
  }

  @override
  String get inventoryBulkRestoreBody =>
      'Sie werden wieder in die aktive Liste aufgenommen.';

  @override
  String inventoryBulkDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Spulen',
      one: 'Spule',
    );
    return '$count $_temp0 löschen?';
  }

  @override
  String get inventoryBulkDeleteBody =>
      'Dies entfernt sie dauerhaft und kann nicht rückgängig gemacht werden.';

  @override
  String inventoryBulkResetTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Spulen',
      one: 'Spule',
    );
    return 'Verbrauch bei $count $_temp0 zurücksetzen?';
  }

  @override
  String get inventoryBulkResetBody =>
      'Die Zähler für verbrauchtes Filament werden auf null zurückgesetzt. Das verbleibende Gewicht wird nicht geändert.';

  @override
  String inventoryBulkDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Spulen',
      one: 'Spule',
    );
    return '$count $_temp0 aktualisiert';
  }

  @override
  String inventoryBulkPartial(int ok, int failed) {
    return '$ok erfolgreich, $failed fehlgeschlagen';
  }

  @override
  String inventoryBulkSkipped(int ok, int skipped) {
    return '$ok erfolgreich, $skipped bereits vorhanden';
  }

  @override
  String inventoryBulkPartialSkipped(int ok, int skipped, int failed) {
    return '$ok erfolgreich, $skipped bereits vorhanden, $failed fehlgeschlagen';
  }

  @override
  String get inventoryBulkEdit => 'Felder bearbeiten';

  @override
  String inventoryBulkEditTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Spulen',
      one: 'Spule',
    );
    return '$count $_temp0 bearbeiten';
  }

  @override
  String get inventoryBulkEditHint =>
      'Nur ausgefüllte Felder werden geändert. Den Rest leer lassen.';

  @override
  String get inventoryBulkEditUnchanged => 'Unverändert';

  @override
  String inventoryBulkEditApply(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Spulen',
      one: 'Spule',
    );
    return 'Auf $count $_temp0 anwenden';
  }

  @override
  String inventoryBulkEditConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Spulen',
      one: 'Spule',
    );
    return '$count $_temp0 ändern?';
  }

  @override
  String inventoryBulkEditConfirmBody(int fields) {
    String _temp0 = intl.Intl.pluralLogic(
      fields,
      locale: localeName,
      other: 'Felder werden',
      one: 'Feld wird',
    );
    return '$fields $_temp0 auf jeder ausgewählten Spule überschrieben.';
  }

  @override
  String get inventoryBulkEditUnsupported =>
      'Dieser Server ist zu alt für Massenbearbeitung. Aktualisiere den Server oder bearbeite die Spulen einzeln.';

  @override
  String get inventoryBulkEditConfirmSuppliers =>
      'Die Lieferanten werden jeder ausgewählten Spule hinzugefügt.';

  @override
  String get inventoryApply => 'Anwenden';

  @override
  String get inventoryLabelsTitle => 'Spulenetiketten drucken';

  @override
  String get inventoryLabelsPrint => 'Etiketten drucken';

  @override
  String get inventoryLabelsPrintAll => 'Etiketten für alle drucken';

  @override
  String get inventoryClimateTitle => 'Lagerbedingungen';

  @override
  String get inventoryClimateTitleAlerting =>
      'Lagerbedingungen: außerhalb des Warnbereichs';

  @override
  String get inventoryClimateSource =>
      'Der Server liest diese aus Home Assistant aus. Sensoren werden in der Weboberfläche von Bambuddy einem Standort zugewiesen.';

  @override
  String get inventoryClimateNoReading => 'kein Messwert';

  @override
  String inventoryClimateReading(String name, String value) {
    return '$name: $value';
  }

  @override
  String inventoryClimateReadingAlerting(String name, String value) {
    return '$name: $value, außerhalb des Warnbereichs';
  }

  @override
  String inventoryClimateReadingStale(String name, String value) {
    return '$name: $value, Sensor nicht erreichbar';
  }

  @override
  String get inventoryLabelsSearchHint => 'Name, Marke oder #ID suchen';

  @override
  String get inventoryLabelsPickSpools =>
      'Spulen für den Etikettendruck auswählen:';

  @override
  String get inventoryLabelsMaterial => 'Material:';

  @override
  String get inventoryLabelsAllMaterials => 'Alle';

  @override
  String get inventoryLabelsSort => 'Sortierung:';

  @override
  String get inventoryLabelsSortById => 'Nach ID';

  @override
  String get inventoryLabelsSortByColor => 'Nach Farbe';

  @override
  String get inventoryLabelsSelectVisible => 'Sichtbare auswählen';

  @override
  String get inventoryLabelsDeselectVisible => 'Sichtbare abwählen';

  @override
  String get inventoryLabelsClearAll => 'Alle abwählen';

  @override
  String get inventoryLabelsNoMatches =>
      'Keine Spulen entsprechen der aktuellen Suche oder dem Filter.';

  @override
  String get inventoryLabelsMonochrome => 'Monochrom (Schwarz-Weiß-Drucker)';

  @override
  String get inventoryLabelsMonochromeHint =>
      'Entfernt das Farbfeld und verbreitert den Text';

  @override
  String get inventoryLabelsShare => 'PDF teilen statt drucken';

  @override
  String get inventoryLabelsPickTemplate => 'Worauf druckst du?';

  @override
  String inventoryLabelsTooMany(int max) {
    return 'Maximal $max Spulen pro Druck auswählen';
  }

  @override
  String get inventoryLabelsFailed =>
      'Etiketten konnten nicht generiert werden';

  @override
  String get inventoryLabelsAmsSmall => 'AMS-Halter – klein (74 × 33 mm)';

  @override
  String get inventoryLabelsAmsSmallHint =>
      'Eins pro Seite; passend für das druckbare Etikett von MakerWorld-Modell 752566.';

  @override
  String get inventoryLabelsAmsLarge => 'AMS-Halter – groß (75 × 55 mm)';

  @override
  String get inventoryLabelsAmsLargeHint =>
      'Eins pro Seite; passend für die Karton-Einschub-Variante desselben Halters.';

  @override
  String get inventoryLabelsBox40 => 'Box-Etikett (40 × 30 mm)';

  @override
  String get inventoryLabelsBox40Hint =>
      'Eins pro Seite; gängiges DK/Brother-Rollenformat, gut für Beutel und Boxen.';

  @override
  String get inventoryLabelsBox62 => 'Box-Etikett (62 × 29 mm)';

  @override
  String get inventoryLabelsBox62Hint =>
      'Eins pro Seite; passend für kleine Etiketten von Brother PT/QL und Dymo.';

  @override
  String get inventoryLabelsAveryL7160 =>
      'Avery L7160 – A4-Bogen (38,1 × 63,5 mm × 21)';

  @override
  String get inventoryLabelsAveryL7160Hint =>
      'EU-Bogenware; 21 Etiketten pro A4-Seite.';

  @override
  String get inventoryLabelsAvery5160 =>
      'Avery 5160 – US-Letter-Bogen (25,4 × 66,7 mm × 30)';

  @override
  String get inventoryLabelsAvery5160Hint =>
      'US-Bogenware; 30 Etiketten pro Letter-Seite.';

  @override
  String get inventoryLabelsStartTitle => 'Erstes freies Etikett';

  @override
  String get inventoryLabelsStartHint =>
      'Tippe auf das Feld, in dem das erste Etikett gedruckt werden soll – die Felder davor bleiben leer, damit ein angefangener Bogen aufgebraucht werden kann, statt einen neuen zu beginnen.';

  @override
  String inventoryLabelsStartSlot(int position) {
    return 'Position $position';
  }

  @override
  String get labelSheetCustom => 'Eigener Bogen';

  @override
  String get labelSheetCustomHint => 'Eigene Seite, Etikettengröße und Raster';

  @override
  String get labelSheetSavedTitle => 'Gespeicherte Vorlagen';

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
      other: '$count Etiketten',
      one: '$count Etikett',
    );
    return '$page · $width × $height mm · $_temp0 ($columns × $rows)';
  }

  @override
  String get labelSheetPageA4 => 'A4';

  @override
  String get labelSheetPageLetter => 'Letter';

  @override
  String get labelSheetPage => 'Seite';

  @override
  String get labelSheetLabelWidth => 'Etikettenbreite, mm';

  @override
  String get labelSheetLabelHeight => 'Etikettenhöhe, mm';

  @override
  String get labelSheetColumns => 'Spalten';

  @override
  String get labelSheetRows => 'Zeilen';

  @override
  String get labelSheetTopMargin => 'Oberer Rand, mm';

  @override
  String get labelSheetLeftMargin => 'Linker Rand, mm';

  @override
  String get labelSheetColumnGap => 'Spaltenabstand, mm';

  @override
  String get labelSheetRowGap => 'Zeilenabstand, mm';

  @override
  String get labelSheetIncomplete => 'In jedes Feld eine Zahl eintragen.';

  @override
  String labelSheetTooSmall(int minWidth, int minHeight) {
    return 'Etiketten müssen mindestens $minWidth mm breit und $minHeight mm hoch sein.';
  }

  @override
  String labelSheetTooLong(int max) {
    return 'Größen, Ränder und Abstände dürfen höchstens $max mm betragen.';
  }

  @override
  String labelSheetColumnsRange(int max) {
    return 'Die Spaltenzahl muss eine ganze Zahl von 1 bis $max sein.';
  }

  @override
  String labelSheetRowsRange(int max) {
    return 'Die Zeilenzahl muss eine ganze Zahl von 1 bis $max sein.';
  }

  @override
  String get labelSheetNegative =>
      'Ränder und Abstände dürfen nicht negativ sein.';

  @override
  String labelSheetTooWide(String size, String page) {
    return 'Die Etiketten sind mit dem linken Rand $size mm breit, die Seite aber nur $page mm.';
  }

  @override
  String labelSheetTooTall(String size, String page) {
    return 'Die Etiketten sind mit dem oberen Rand $size mm hoch, die Seite aber nur $page mm.';
  }

  @override
  String get labelSheetUse => 'Diesen Bogen verwenden';

  @override
  String get labelSheetName => 'Vorlagenname';

  @override
  String get labelSheetNameTaken =>
      'Eine Vorlage mit diesem Namen gibt es schon.';

  @override
  String get labelSheetSaveAs => 'Als Vorlage speichern';

  @override
  String get labelSheetSaveChanges => 'Änderungen speichern';

  @override
  String get labelSheetDelete => 'Vorlage löschen';

  @override
  String labelSheetSaved(String name) {
    return 'Vorlage „$name“ gespeichert';
  }

  @override
  String labelSheetDeleted(String name) {
    return 'Vorlage „$name“ gelöscht';
  }

  @override
  String labelSheetDeleteTitle(String name) {
    return '„$name“ löschen?';
  }

  @override
  String get labelSheetDeleteBody =>
      'Bereits gedruckte Etiketten bleiben unverändert.';

  @override
  String get labelSheetEdit => 'Vorlage bearbeiten';

  @override
  String get labelSheetSaveAsNew => 'Als neu speichern';

  @override
  String labelPngTooLarge(int maxPages, int dpi, int pages) {
    return 'PNG ist bei $dpi dpi auf $maxPages Bogenseiten begrenzt, dieser Druck braucht $pages. PDF, eine niedrigere Auflösung oder weniger Spulen wählen.';
  }

  @override
  String get maintenanceEmpty => 'Keine Wartungsdaten';

  @override
  String maintenanceTotalHours(int hours) {
    return '$hours h gesamt';
  }

  @override
  String maintenanceDueBadge(int count) {
    return '$count fällig';
  }

  @override
  String maintenanceDueIn(String duration) {
    return 'Noch $duration';
  }

  @override
  String maintenanceOverdueBy(String duration) {
    return 'Überfällig um $duration';
  }

  @override
  String get maintenancePerform => 'Als erledigt markieren';

  @override
  String get maintenancePerformConfirm =>
      'Zähler für diese Wartungsaufgabe zurücksetzen?';

  @override
  String get maintenanceNotesHint => 'Notizen (optional)';

  @override
  String get maintenanceHistory => 'Verlauf';

  @override
  String get maintenanceHistoryEmpty => 'Noch kein Verlauf vorhanden';

  @override
  String get maintenanceDone => 'Wartung als erledigt markiert';

  @override
  String get maintenanceSaved => 'Gespeichert';

  @override
  String get maintenanceSettingsTitle => 'Wartungseinstellungen';

  @override
  String get maintenanceOverridesTitle => 'Intervall-Überschreibungen';

  @override
  String get maintenanceOverridesSubtitle =>
      'Aufgaben stummschalten oder Intervalle pro Drucker anpassen';

  @override
  String get maintenanceMute => 'Stummschalten';

  @override
  String get maintenanceUnmute => 'Stummschaltung aufheben';

  @override
  String get maintenanceMuted => 'Aufgabe stummgeschaltet';

  @override
  String get maintenanceUnmuted => 'Stummschaltung der Aufgabe aufgehoben';

  @override
  String get maintenanceEditInterval => 'Intervall bearbeiten';

  @override
  String get maintenanceResetInterval => 'Auf Standard zurücksetzen';

  @override
  String get maintenanceTypesTitle => 'Wartungstypen';

  @override
  String get maintenanceTypesSubtitle => 'Systemtypen und eigene Aufgaben';

  @override
  String get maintenanceRestoreDefaults => 'Standardwerte wiederherstellen';

  @override
  String get maintenanceRestoreConfirm =>
      'Alle ausgeblendeten Standard-Wartungstypen wiederherstellen?';

  @override
  String get maintenanceAddType => 'Eigenen Typ hinzufügen';

  @override
  String get maintenanceEditType => 'Typ bearbeiten';

  @override
  String get maintenanceSystemType => 'System';

  @override
  String maintenanceEveryHours(int count) {
    return 'Alle $count h';
  }

  @override
  String maintenanceEveryDays(int count) {
    return 'Alle $count Tage';
  }

  @override
  String get maintenanceDeleteTypeTitle => 'Wartungstyp löschen?';

  @override
  String maintenanceDeleteTypeConfirm(String name) {
    return '„$name“ löschen? Dies kann nicht rückgängig gemacht werden.';
  }

  @override
  String maintenanceHideTypeConfirm(String name) {
    return 'Standardtyp „$name“ ausblenden? Du kannst ihn später wiederherstellen.';
  }

  @override
  String get maintenanceFieldName => 'Name';

  @override
  String get maintenanceFieldNameHint => 'z. B. HEPA-Filter austauschen';

  @override
  String get maintenanceFieldIntervalType => 'Intervalltyp';

  @override
  String get maintenanceFieldInterval => 'Intervall';

  @override
  String get maintenanceIntervalHours => 'Druckstunden';

  @override
  String get maintenanceIntervalDays => 'Tage';

  @override
  String get maintenanceIntervalInvalid => 'Einen Wert ≥ 1 eingeben';

  @override
  String get maintenanceFieldIcon => 'Symbol';

  @override
  String get maintenanceFieldDocLink => 'Dokumentationslink (optional)';

  @override
  String get maintenanceAssignPrinters => 'Druckern zuweisen';

  @override
  String get maintenanceSelectPrinter => 'Mindestens einen Drucker auswählen';

  @override
  String get notifEvtMaintenance => 'Wartung fällig';

  @override
  String get notifEvtMaintenanceDesc =>
      'Wenn eine Wartungsaufgabe überfällig wird';

  @override
  String get maintenanceNotifTitle => 'Wartung fällig';

  @override
  String maintenanceNotifBody(String printer, String task) {
    return '$printer: $task';
  }

  @override
  String get maintenanceReminderTitle => 'Wartungserinnerung';

  @override
  String maintenanceReminderBody(String printer, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Wartungsaufgaben',
      one: 'Wartungsaufgabe',
    );
    return '$printer hat $count überfällige $_temp0';
  }

  @override
  String get maintenanceNotifAction => 'Als erledigt markieren';

  @override
  String get menuStatistics => 'Statistiken';

  @override
  String get statsTitle => 'Statistiken';

  @override
  String get statsRangeAllTime => 'Gesamter Zeitraum';

  @override
  String get statsRangeLast7Days => 'Letzte 7 Tage';

  @override
  String get statsRangeLast30Days => 'Letzte 30 Tage';

  @override
  String get statsRangeLast90Days => 'Letzte 90 Tage';

  @override
  String get statsRangeThisYear => 'Dieses Jahr';

  @override
  String get statsRangeCustom => 'Benutzerdefinierter Zeitraum';

  @override
  String get statsEmpty => 'Keine Drucke in diesem Zeitraum';

  @override
  String get statsLoadFailed => 'Statistiken konnten nicht geladen werden';

  @override
  String get statsOverview => 'Übersicht';

  @override
  String get statsTotalPrints => 'Drucke gesamt';

  @override
  String get statsPrintTime => 'Druckzeit';

  @override
  String get statsFilamentUsed => 'Verbrauchtes Filament';

  @override
  String get statsFilamentCost => 'Filamentkosten';

  @override
  String get statsEnergyUsed => 'Verbrauchte Energie';

  @override
  String get statsEnergyCost => 'Energiekosten';

  @override
  String get statsWearCost => 'Verschleißkosten';

  @override
  String get statsTotalCost => 'Gesamtkosten';

  @override
  String get statsEnergyWarmingUp => 'Energiedaten werden noch gesammelt';

  @override
  String get statsSuccessRate => 'Erfolgsquote';

  @override
  String statsSuccessful(int count) {
    return 'Erfolgreich: $count';
  }

  @override
  String statsFailed(int count) {
    return 'Fehlgeschlagen: $count';
  }

  @override
  String statsCancelled(int count) {
    return 'Abgebrochen: $count';
  }

  @override
  String get statsAllUsers => 'Alle Benutzer';

  @override
  String get statsNoUser => 'Kein Benutzer (System)';

  @override
  String get statsTimeAccuracy => 'Zeitgenauigkeit';

  @override
  String get statsTimeAccuracyHint => '100 % = exakte Schätzung';

  @override
  String get statsByPrinter => 'Drucke nach Drucker';

  @override
  String statsPrintsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Drucke',
      one: '$count Druck',
    );
    return '$_temp0';
  }

  @override
  String statsHours(String hours) {
    return '$hours h';
  }

  @override
  String statsPrinterFallback(String id) {
    return 'Drucker #$id';
  }

  @override
  String get statsMetricWeight => 'Gewicht';

  @override
  String get statsMetricPrints => 'Drucke';

  @override
  String get statsMetricTime => 'Zeit';

  @override
  String get statsFailureAnalysis => 'Fehleranalyse';

  @override
  String statsFailedOfTotal(int failed, int total) {
    return '$failed / $total Drucke fehlgeschlagen';
  }

  @override
  String get statsTopFailureReasons => 'Häufigste Fehlerursachen';

  @override
  String get statsNoFailures => 'Keine Fehler in diesem Zeitraum';

  @override
  String get statsPrintActivity => 'Druckaktivität';

  @override
  String get statsHeatmapLess => 'Weniger';

  @override
  String get statsHeatmapMore => 'Mehr';

  @override
  String get statsRecords => 'Rekorde';

  @override
  String get statsLongestPrint => 'Längster Druck';

  @override
  String get statsHeaviestPrint => 'Schwerster Druck';

  @override
  String get statsMostExpensive => 'Teuerster Druck';

  @override
  String get statsBusiestDay => 'Aktivster Tag';

  @override
  String get statsSuccessStreak => 'Erfolgsserie';

  @override
  String statsConsecutive(int count) {
    return '$count in Folge';
  }

  @override
  String get statsFilamentTrends => 'Filament-Trends';

  @override
  String get statsPeriodFilament => 'Filament im Zeitraum';

  @override
  String get statsPeriodCost => 'Kosten im Zeitraum';

  @override
  String get statsAvgPerPrint => 'Durchschnitt pro Druck';

  @override
  String get statsUsageOverTime => 'Verbrauch im Zeitverlauf';

  @override
  String get statsEnergyOverTime => 'Energie im Zeitverlauf';

  @override
  String get statsMostEnergy => 'Höchster Energieverbrauch';

  @override
  String statsKwh(String value) {
    return '$value kWh';
  }

  @override
  String get statsByMaterialTitle => 'Nach Material';

  @override
  String get statsSuccessByMaterial => 'Erfolgsquote nach Material';

  @override
  String get statsColorDistribution => 'Farbverteilung';

  @override
  String get statsColorShareHint =>
      'Anteil des verbrauchten Filaments nach Gewicht';

  @override
  String statsColorsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Farben',
      one: 'Farbe',
    );
    return '$count $_temp0';
  }

  @override
  String statsMoreCount(int count) {
    return '+$count weitere';
  }

  @override
  String get statsPrintDuration => 'Druckdauer';

  @override
  String get statsPrintHabits => 'Druckgewohnheiten';

  @override
  String get statsPrintTimeOfDay => 'Drucke nach Tageszeit';

  @override
  String get aboutMenu => 'Über';

  @override
  String get aboutTitle => 'Über';

  @override
  String get aboutTagline =>
      'Nativer Android-Client für Bambuddy – ein selbstgehosteter Manager für Bambu-Lab-Drucker.';

  @override
  String appVersionLabel(String version) {
    return 'App $version';
  }

  @override
  String serverVersionLabel(String version) {
    return 'Server $version';
  }

  @override
  String get serverVersionUnknown => 'Serverversion unbekannt';

  @override
  String get aboutLicenseHeader => 'Lizenz';

  @override
  String get aboutLicenseBody =>
      'Bambuddy ist freie Software, die unter der GNU Affero General Public License v3.0 (AGPL-3.0) veröffentlicht wurde. Du kannst sie nutzen, untersuchen, weitergeben und modifizieren; wenn du eine modifizierte Version als Netzwerkdienst betreibst, musst du deren Quellcode den Benutzern zur Verfügung stellen.';

  @override
  String get aboutViewLicense => 'AGPL-3.0-Lizenz lesen';

  @override
  String get aboutSourceHeader => 'Quellcode';

  @override
  String get aboutSourceBody =>
      'Der vollständige Quellcode ist auf GitHub verfügbar.';

  @override
  String get aboutSourceLink => 'Open-Source-Repository';

  @override
  String get aboutThirdParty => 'Open-Source-Lizenzen';

  @override
  String get aboutThirdPartySubtitle => 'Lizenzen der verwendeten Bibliotheken';

  @override
  String get fileManagerMenu => 'Dateimanager';

  @override
  String get fileManagerTitle => 'Dateimanager';

  @override
  String get fmRoot => 'Alle Dateien';

  @override
  String get fmSearchHint => 'Dateien suchen…';

  @override
  String get fmEmpty => 'Dieser Ordner ist leer';

  @override
  String get fmNoMatches => 'Keine Dateien entsprechen deinen Filtern';

  @override
  String get fmSortBy => 'Sortieren nach';

  @override
  String get fmSortDateNewest => 'Neueste zuerst';

  @override
  String get fmSortDateOldest => 'Älteste zuerst';

  @override
  String get fmSortNameAZ => 'Name A–Z';

  @override
  String get fmSortNameZA => 'Name Z–A';

  @override
  String get fmSortSizeLargest => 'Größte zuerst';

  @override
  String get fmSortSizeSmallest => 'Kleinste zuerst';

  @override
  String get fmFilterType => 'Dateityp';

  @override
  String get fmAllTypes => 'Alle Typen';

  @override
  String get fmNewFolder => 'Neuer Ordner';

  @override
  String get fmFolderName => 'Ordnername';

  @override
  String get fmFileName => 'Dateiname';

  @override
  String get fmSave => 'Speichern';

  @override
  String get fmRename => 'Umbenennen';

  @override
  String get fmRenameFolder => 'Ordner umbenennen';

  @override
  String get fmRenameFile => 'Datei umbenennen';

  @override
  String get fmRenamed => 'Umbenannt';

  @override
  String get fmFolderCreated => 'Ordner erstellt';

  @override
  String get fmDelete => 'Löschen';

  @override
  String get fmDeleted => 'In den Papierkorb verschoben';

  @override
  String get fmDeleteFile => 'Datei löschen';

  @override
  String fmDeleteFileConfirm(String name) {
    return '„$name“ in den Papierkorb verschieben?';
  }

  @override
  String get fmDeleteFolder => 'Ordner löschen';

  @override
  String fmDeleteFolderConfirm(String name) {
    return 'Ordner „$name“ und seinen gesamten Inhalt löschen?';
  }

  @override
  String fmDeleteSelectedConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dateien',
      one: 'Datei',
    );
    return '$count $_temp0 in den Papierkorb verschieben?';
  }

  @override
  String get fmMoveTo => 'Verschieben nach…';

  @override
  String get fmMoved => 'Verschoben';

  @override
  String fmFolderItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Elemente',
      one: 'Element',
    );
    return '$count $_temp0';
  }

  @override
  String get fmPrint => 'Drucken';

  @override
  String get fmAddToQueue => 'Zur Warteschlange hinzufügen';

  @override
  String get fmAddedToQueue => 'Zur Warteschlange hinzugefügt';

  @override
  String fmQueueTargetTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Wo sollen $count Dateien gedruckt werden?',
      one: 'Wo soll diese Datei gedruckt werden?',
    );
    return '$_temp0';
  }

  @override
  String fmQueueCostCenterTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Auf welche Kostenstelle sollen diese $count Aufträge gebucht werden?',
      one: 'Auf welche Kostenstelle soll dieser Auftrag gebucht werden?',
    );
    return '$_temp0';
  }

  @override
  String get fmQueueTargetAuto => 'Modell aus der Datei';

  @override
  String get fmQueueTargetAutoHint =>
      'Jede Datei wartet auf einen Drucker des Modells, für das sie geslict wurde';

  @override
  String fmAddedToQueuePartial(int added, int total, String reason) {
    return '$added von $total Dateien zur Warteschlange hinzugefügt. $reason';
  }

  @override
  String get fmQueueErrWrongModel => 'Für ein anderes Druckermodell geslict.';

  @override
  String get fmQueueErrNotSliced =>
      'Nicht geslict – nur G-Code-Dateien können in die Warteschlange.';

  @override
  String get fmFileDetails => 'Fotos, Link und Notizen';

  @override
  String get fmPhotosEmpty => 'Noch keine Fotos vom Druck';

  @override
  String get fmPhotoAdd => 'Foto hinzufügen';

  @override
  String get fmPhotoFromCamera => 'Foto aufnehmen';

  @override
  String get fmPhotoFromGallery => 'Aus der Galerie wählen';

  @override
  String get fmPhotoFromFiles => 'Aus Dateien wählen';

  @override
  String get fmPhotoAdded => 'Foto hinzugefügt';

  @override
  String get fmPhotoDelete => 'Foto löschen';

  @override
  String get fmPhotoDeleteConfirm => 'Dieses Foto aus der Datei löschen?';

  @override
  String get fmPhotoDeleted => 'Foto gelöscht';

  @override
  String get fmPhotoErrType =>
      'Nur JPG-, PNG- oder WebP-Fotos können hinzugefügt werden.';

  @override
  String get fmPhotoErrTooLarge => 'Das Foto ist größer als 10 MB.';

  @override
  String get fmPhotoPickFailed =>
      'Kamera oder Auswahl konnte nicht geöffnet werden.';

  @override
  String get fmLink => 'Link';

  @override
  String get fmLinkNone => 'Kein Link';

  @override
  String get fmLinkEdit => 'Link bearbeiten';

  @override
  String get fmLinkField => 'Adresse';

  @override
  String get fmLinkSaved => 'Link gespeichert';

  @override
  String get fmLinkErrScheme =>
      'Der Link muss mit http:// oder https:// beginnen.';

  @override
  String get linkOpenFailed => 'Der Link konnte nicht geöffnet werden.';

  @override
  String get fmSource => 'Importiert von';

  @override
  String get fmNotes => 'Notizen';

  @override
  String get fmNotesNone => 'Keine Notizen';

  @override
  String get fmNotesEdit => 'Notizen bearbeiten';

  @override
  String get fmNotesSaved => 'Notizen gespeichert';

  @override
  String get fmGroupAsVariants => 'Als Versionen gruppieren';

  @override
  String get fmQueueAsVariants => 'Als einen Auftrag einreihen';

  @override
  String get fmUngroupVariants => 'Gruppierung aufheben';

  @override
  String fmVariantsGrouped(int count) {
    return '$count Dateien als Versionen gruppiert';
  }

  @override
  String get fmVariantsUngrouped => 'Gruppierung aufgehoben';

  @override
  String fmVariantsMemberCount(int count) {
    return '$count Versionen';
  }

  @override
  String get fmVariantsGone => 'Diese Gruppe existiert nicht mehr';

  @override
  String get fmUpload => 'Datei hochladen';

  @override
  String get fmAddFiles => 'Dateien hinzufügen';

  @override
  String get fmUploading => 'Wird hochgeladen…';

  @override
  String fmUploaded(String name) {
    return '$name hochgeladen';
  }

  @override
  String get fmUploadFailed => 'Upload fehlgeschlagen';

  @override
  String fmSelectedCount(int count) {
    return '$count ausgewählt';
  }

  @override
  String fmStatsFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dateien',
      one: 'Datei',
    );
    return '$count $_temp0';
  }

  @override
  String fmStatsFolders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ordner',
      one: 'Ordner',
    );
    return '$count $_temp0';
  }

  @override
  String fmStatsFree(String size) {
    return '$size frei';
  }

  @override
  String get fmTrash => 'Papierkorb';

  @override
  String get fmTrashTitle => 'Papierkorb';

  @override
  String get fmTrashEmpty => 'Papierkorb ist leer';

  @override
  String get fmRestore => 'Wiederherstellen';

  @override
  String get fmRestored => 'Wiederhergestellt';

  @override
  String get fmEmptyTrash => 'Papierkorb leeren';

  @override
  String get fmEmptyTrashConfirm =>
      'Alle Dateien im Papierkorb endgültig löschen? Dies kann nicht rückgängig gemacht werden.';

  @override
  String get fmHardDelete => 'Endgültig löschen';

  @override
  String fmHardDeleteConfirm(String name) {
    return '„$name“ endgültig löschen? Dies kann nicht rückgängig gemacht werden.';
  }

  @override
  String get fmDeletedForever => 'Endgültig gelöscht';

  @override
  String get fmTags => 'Tags';

  @override
  String get fmTagsFilterTitle => 'Nach Tags filtern';

  @override
  String get fmTagsFilterHint =>
      'Tags durchsuchen die gesamte Bibliothek – der aktuelle Ordner wird ignoriert.';

  @override
  String get fmTagsManage => 'Tags verwalten';

  @override
  String get fmTagsEmpty => 'Noch keine Tags';

  @override
  String get fmTagsNone => 'Keine Tags';

  @override
  String get fmTagsApply => 'Anwenden';

  @override
  String get fmTagNew => 'Neuer Tag';

  @override
  String get fmTagName => 'Tag-Name';

  @override
  String get fmTagRename => 'Tag umbenennen';

  @override
  String get fmTagDelete => 'Tag löschen';

  @override
  String fmTagDeleteConfirm(String name) {
    return 'Tag „$name“ löschen? Die Dateien behalten alles andere – sie verlieren nur diesen Tag.';
  }

  @override
  String get fmTagCreated => 'Tag erstellt';

  @override
  String get fmTagDeleted => 'Tag gelöscht';

  @override
  String get fmTagExists => 'Ein Tag mit diesem Namen existiert bereits';

  @override
  String get fmTagsSaved => 'Tags aktualisiert';

  @override
  String fmTagsPartial(int count, int total) {
    return '$count von $total Dateien aktualisiert – die restlichen darfst du nicht bearbeiten';
  }

  @override
  String fmTagsBulkTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dateien',
      one: 'Datei',
    );
    return '$count $_temp0 taggen';
  }

  @override
  String get fmTagsAdd => 'Hinzufügen';

  @override
  String get fmTagsRemove => 'Entfernen';

  @override
  String get fmTagsReplace => 'Ersetzen';

  @override
  String fmTagsReplaceConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dateien',
      one: 'Datei',
    );
    return 'Alle Tags bei $count $_temp0 durch die ausgewählten ersetzen?';
  }

  @override
  String get fmTagsPickSome => 'Wähle mindestens einen Tag aus';

  @override
  String get makerworldTitle => 'MakerWorld';

  @override
  String get modelSourcesTitle => 'Modellquellen';

  @override
  String get manyfoldTitle => 'Manyfold';

  @override
  String get mfDescription =>
      'Durchsuche deine Manyfold-Bibliothek und importiere ihre Dateien, um sie zu slicen und zu drucken.';

  @override
  String get mfNotConnectedTitle => 'Manyfold ist nicht verbunden';

  @override
  String get mfNotConnectedBody =>
      'Bitte einen Administrator, deine Manyfold-Bibliothek zu verbinden.';

  @override
  String get mfConnectionTitle => 'Manyfold-Verbindung';

  @override
  String get mfConnectionHelp =>
      'Öffne in Manyfold Einstellungen → API und lege eine Anwendung mit den Berechtigungen „public“ und „read“ an. Trage hier ihre Client-ID und ihr Secret ein. Bambuddy sieht die Modelle, die der Besitzer der Anwendung sehen kann.';

  @override
  String get mfUrl => 'Manyfold-URL';

  @override
  String get mfUrlPlaceholder => 'http://192.168.1.10:3214';

  @override
  String get mfClientId => 'Client-ID';

  @override
  String get mfClientSecret => 'Client-Secret';

  @override
  String get mfClientSecretStored =>
      'Gespeichert. Leer lassen, um es zu behalten.';

  @override
  String get mfTest => 'Verbindung testen';

  @override
  String get mfSave => 'Speichern';

  @override
  String get mfSaved => 'Einstellungen gespeichert';

  @override
  String mfTestOk(int count) {
    return 'Verbunden. Für Bambuddy sichtbare Modelle: $count';
  }

  @override
  String get mfDisconnect => 'Trennen';

  @override
  String get mfDisconnectTitle => 'Manyfold trennen?';

  @override
  String get mfDisconnectBody =>
      'Bambuddy vergisst URL, Client-ID und Secret von Manyfold. Importierte Dateien bleiben in deiner Bibliothek.';

  @override
  String get mfDisconnected => 'Manyfold getrennt';

  @override
  String get mfEditConnection => 'Verbindung';

  @override
  String get mfSearchPlaceholder => 'Modelle suchen';

  @override
  String mfModelCount(int count) {
    return 'Modelle: $count';
  }

  @override
  String get mfNoModels => 'Keine Modelle gefunden.';

  @override
  String get mfPrevious => 'Zurück';

  @override
  String get mfNext => 'Weiter';

  @override
  String mfPage(int page) {
    return 'Seite $page';
  }

  @override
  String get mfOpenInManyfold => 'In Manyfold öffnen';

  @override
  String get mfLicense => 'Lizenz';

  @override
  String get mfFiles => 'Dateien';

  @override
  String get mfNoFiles => 'Dieses Modell hat keine Dateien.';

  @override
  String get mfImportTo => 'Importieren nach';

  @override
  String get mfFolderAuto => 'Ordner „Manyfold“';

  @override
  String get mfImport => 'Importieren';

  @override
  String get mfImporting => 'Wird importiert…';

  @override
  String mfImported(String filename) {
    return '$filename importiert';
  }

  @override
  String get mfAlreadyInLibrary => 'Bereits in deiner Bibliothek';

  @override
  String get mfInLibrary => 'In der Bibliothek';

  @override
  String get mfShowInLibrary => 'In der Bibliothek zeigen';

  @override
  String get mfNotImportable =>
      'Bambuddy kann diesen Dateityp weder slicen noch drucken';

  @override
  String get mfSelectAll => 'Alle auswählen';

  @override
  String mfSelectFile(String name) {
    return '$name auswählen';
  }

  @override
  String mfImportSelected(int count) {
    return 'Auswahl importieren ($count)';
  }

  @override
  String get mfImportAll => 'Alle importieren';

  @override
  String mfImportProgress(int current, int total) {
    return 'Importiere $current/$total';
  }

  @override
  String mfBulkDone(int imported, int existing, int failed) {
    return 'Importiert: $imported · bereits in der Bibliothek: $existing · fehlgeschlagen: $failed';
  }

  @override
  String mfBulkFailed(String names, String reason) {
    return 'Nicht importiert: $names. $reason';
  }

  @override
  String get mfBulkNothing =>
      'Nichts zu importieren: Jede druckbare Datei ist bereits in deiner Bibliothek.';

  @override
  String mfSelectModel(String name) {
    return '$name auswählen';
  }

  @override
  String get mfSelectPage => 'Seite auswählen';

  @override
  String mfModelsSelected(int count) {
    return 'Ausgewählte Modelle: $count';
  }

  @override
  String get mfImportModels => 'Deren Dateien importieren';

  @override
  String get mfClearSelection => 'Auswahl aufheben';

  @override
  String mfCollectProgress(int current, int total) {
    return 'Lese Modelle $current/$total';
  }

  @override
  String mfModelsUnreadable(String names) {
    return 'Nicht lesbar: $names';
  }

  @override
  String get mfErrNotConfigured => 'Manyfold ist nicht verbunden.';

  @override
  String get mfErrCredentials =>
      'Manyfold hat Client-ID oder Secret nicht akzeptiert.';

  @override
  String get mfErrScope =>
      'Die Manyfold-Anwendung braucht die Berechtigung „read“. Bearbeite sie in Manyfold unter Einstellungen → API.';

  @override
  String get mfErrRateLimited =>
      'Manyfold begrenzt die Anmeldungen. Versuche es in ein paar Minuten erneut.';

  @override
  String get mfErrUnreachable =>
      'Bambuddy erreicht Manyfold nicht. Prüfe die URL und ob Manyfold läuft.';

  @override
  String get mfErrForbidden =>
      'Manyfold hat den Zugriff verweigert. Prüfe, ob der Besitzer der Anwendung dieses Modell sehen kann.';

  @override
  String get mfErrNotFound =>
      'Manyfold findet dieses Modell oder diese Datei nicht.';

  @override
  String get mfErrTooLarge => 'Die Datei ist größer als 200 MB.';

  @override
  String get mfErrNotImportable =>
      'Nur 3MF-, STL- und STEP-Dateien können importiert werden.';

  @override
  String get mfErrBadUrl =>
      'Gib die Manyfold-URL mit http:// oder https:// am Anfang ein.';

  @override
  String get mfErrSecretRequired => 'Gib das Client-Secret ein.';

  @override
  String get mfErrFailed => 'Manyfold hat mit einem Fehler geantwortet.';

  @override
  String get mwUrlHint =>
      'https://makerworld.com/en/models/… oder ein beliebiger MakerWorld-Link';

  @override
  String get mwResolve => 'Abrufen';

  @override
  String get mwEnterUrl => 'Gib eine MakerWorld-URL ein';

  @override
  String get mwUntitledModel => 'Unbenanntes Modell';

  @override
  String mwPlatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Druckplatten',
      one: '1 Druckplatte',
      zero: 'Keine Druckplatten',
    );
    return '$_temp0';
  }

  @override
  String get mwNoPlates => 'Keine Druckplatten für dieses Modell gefunden.';

  @override
  String get mwImport => 'Importieren';

  @override
  String mwShowAllPlates(int count) {
    return 'Alle $count Druckplatten anzeigen';
  }

  @override
  String get mwShowLess => 'Weniger anzeigen';

  @override
  String get mwInLibrary => 'In der Bibliothek';

  @override
  String get mwImported => 'In deine Bibliothek importiert';

  @override
  String get mwAlreadyInLibrary => 'Bereits in deiner Bibliothek';

  @override
  String get mwViewInFiles => 'Dateien öffnen';

  @override
  String get mwRecentImports => 'Kürzlich importiert';

  @override
  String get mwNoRecent => 'Noch keine kürzlichen Importe';

  @override
  String get mwOpenOnMakerworld => 'Auf MakerWorld öffnen';

  @override
  String get mwLoginRequired =>
      'Melde dich bei deinem Bambu-Cloud-Konto an, um MakerWorld-Modelle herunterzuladen.';

  @override
  String get cloudAccountMenu => 'Bambu-Cloud-Konto';

  @override
  String get cloudAccountTitle => 'Bambu Cloud';

  @override
  String get cloudCredsNote =>
      'Melde dich mit deinem Bambu-Lab-Konto an. Diese Zugangsdaten werden nur zum Herunterladen von Modellen von MakerWorld verwendet.';

  @override
  String get cloudEmail => 'E-Mail';

  @override
  String get cloudPassword => 'Passwort';

  @override
  String get cloudShowPassword => 'Passwort anzeigen';

  @override
  String get cloudHidePassword => 'Passwort ausblenden';

  @override
  String get cloudRegionGlobal => 'Global';

  @override
  String get cloudRegionChina => 'China';

  @override
  String get cloudSignIn => 'Anmelden';

  @override
  String get cloudSignOut => 'Abmelden';

  @override
  String get cloudSignedIn => 'Angemeldet';

  @override
  String get cloudSignedInOk => 'Bei Bambu Cloud angemeldet';

  @override
  String get cloudSignInFailed => 'Anmeldung fehlgeschlagen';

  @override
  String get cloudFillCredentials =>
      'Gib deine E-Mail-Adresse und dein Passwort ein';

  @override
  String get cloudVerify => 'Bestätigen';

  @override
  String get cloudVerificationCode => 'Bestätigungscode';

  @override
  String get cloudVerificationPrompt =>
      'Gib den Bestätigungscode ein, um die Anmeldung abzuschließen.';

  @override
  String get cloudEnterCode => 'Gib den Bestätigungscode ein';

  @override
  String get swatchCodesMenu => 'Farbmuster-Codes';

  @override
  String get swatchCodesTitle => 'Farbmuster-Codes';

  @override
  String get swatchSearchHint => 'Nach Code oder Name suchen';

  @override
  String get swatchSectionCodes => 'Codes';

  @override
  String get swatchSectionUncoded => 'Filamente im Bestand ohne Code';

  @override
  String get swatchNoCodes => 'Noch keine Farbmuster-Codes';

  @override
  String get swatchNoCodesHint =>
      'Erstelle einen Code, um ein Filament-Farbmuster zu kennzeichnen.';

  @override
  String swatchNoMatch(String query) {
    return 'Keine Codes entsprechen „$query“';
  }

  @override
  String get swatchAllCoded => 'Alle Filamente im Bestand haben einen Code';

  @override
  String get swatchNewCode => 'Neuer Code';

  @override
  String get swatchGenerate => 'Generieren';

  @override
  String get swatchGenerateCode => 'Code generieren';

  @override
  String get swatchExists => 'Dieses Filament hat bereits einen Code';

  @override
  String swatchCreatedSnack(String code) {
    return 'Code $code erstellt';
  }

  @override
  String swatchUpdatedSnack(String code) {
    return 'Code $code aktualisiert';
  }

  @override
  String swatchCopied(String code) {
    return '$code kopiert';
  }

  @override
  String get swatchDelete => 'Löschen';

  @override
  String get swatchDeleteTitle => 'Code löschen?';

  @override
  String swatchDeleteBody(String code, String name) {
    return 'Code $code für $name wird entfernt.';
  }

  @override
  String get swatchExport => 'Exportieren';

  @override
  String get swatchImport => 'Importieren';

  @override
  String get swatchExportEmpty => 'Keine Codes zum Exportieren vorhanden';

  @override
  String swatchExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Codes',
      one: '1 Code',
    );
    return '$_temp0 exportiert';
  }

  @override
  String get swatchExportFailed => 'Export fehlgeschlagen';

  @override
  String get swatchImportTitle => 'Codes importieren?';

  @override
  String swatchImportWarning(int existing, int incoming) {
    return 'Dadurch werden alle $existing vorhandenen Codes durch $incoming Codes aus der Datei ersetzt. Dies kann nicht rückgängig gemacht werden.';
  }

  @override
  String get swatchImportConfirm => 'Alle ersetzen';

  @override
  String swatchImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Codes',
      one: '1 Code',
    );
    return '$_temp0 importiert';
  }

  @override
  String get swatchImportFailed => 'Datei konnte nicht gelesen werden';

  @override
  String get swatchImportEmpty => 'Keine Codes in der Datei gefunden';

  @override
  String get swatchFormTitle => 'Neuer Farbmuster-Code';

  @override
  String get swatchEditTitle => 'Code bearbeiten';

  @override
  String get swatchSave => 'Speichern';

  @override
  String get swatchRegenerate => 'Neu generieren';

  @override
  String get swatchFieldCode => 'Code';

  @override
  String get swatchCodeInvalid =>
      'Verwende 6 Zeichen: Ziffern und Buchstaben, ohne 0, 1, I, L oder O';

  @override
  String get swatchCodeTaken => 'Dieser Code wird bereits verwendet';

  @override
  String get swatchFieldBrand => 'Hersteller';

  @override
  String get swatchFieldMaterial => 'Material';

  @override
  String get swatchFieldVariant => 'Variante';

  @override
  String get swatchFieldColor => 'Farbe';

  @override
  String get swatchFieldHex => 'Hex-Farbcode';

  @override
  String get swatchMaterialRequired => 'Material ist erforderlich';

  @override
  String get swatchNoCatalogColors =>
      'Keine Katalogfarben verfügbar. Gib Farbnamen und Hex-Code manuell ein.';

  @override
  String get projectsMenu => 'Projekte';

  @override
  String get projectsTitle => 'Projekte';

  @override
  String get projectsEmpty => 'Noch keine Projekte';

  @override
  String get projectsFilterAll => 'Alle';

  @override
  String get projectCreate => 'Neues Projekt';

  @override
  String get projectEdit => 'Projekt bearbeiten';

  @override
  String get projectDelete => 'Löschen';

  @override
  String get projectDeleteTitle => 'Projekt löschen?';

  @override
  String projectDeleteBody(String name) {
    return '„$name“ wird entfernt. Verknüpfte Drucke bleiben im Archiv erhalten.';
  }

  @override
  String get projectDeleted => 'Projekt gelöscht';

  @override
  String get projectSaved => 'Projekt gespeichert';

  @override
  String get projectName => 'Name';

  @override
  String get projectNameRequired => 'Name ist erforderlich';

  @override
  String get projectDescription => 'Beschreibung';

  @override
  String get projectNotes => 'Notizen';

  @override
  String get projectStatus => 'Status';

  @override
  String get projectPriority => 'Priorität';

  @override
  String get projectColor => 'Farbe';

  @override
  String get projectDueDate => 'Fälligkeitsdatum';

  @override
  String get projectDueDateClear => 'Löschen';

  @override
  String get projectBudget => 'Budget';

  @override
  String get projectTargetCount => 'Ziel-Druckplatten';

  @override
  String get projectTargetPartsCount => 'Ziel-Teile';

  @override
  String get projectTargetSets => 'Ziel-Sets';

  @override
  String get projectTargetSetsHint =>
      'Wie oft jede Datei im Projekt gedruckt werden soll';

  @override
  String get projectTags => 'Tags (kommagetrennt)';

  @override
  String get projectUrl => 'Link';

  @override
  String get projectParent => 'Übergeordnetes Projekt';

  @override
  String get projectParentNone => 'Keines';

  @override
  String get projectSave => 'Speichern';

  @override
  String get projectStatusPlanning => 'Planung';

  @override
  String get projectStatusActive => 'Aktiv';

  @override
  String get projectStatusOnHold => 'Pausiert';

  @override
  String get projectStatusCompleted => 'Abgeschlossen';

  @override
  String get projectStatusArchived => 'Archiviert';

  @override
  String get projectPriorityLow => 'Niedrig';

  @override
  String get projectPriorityNormal => 'Normal';

  @override
  String get projectPriorityHigh => 'Hoch';

  @override
  String get projectPriorityUrgent => 'Dringend';

  @override
  String get projectTabBom => 'BOM';

  @override
  String get projectTabTimeline => 'Zeitleiste';

  @override
  String get projectTabFiles => 'Dateien';

  @override
  String get projectTabAttachments => 'Anhänge';

  @override
  String get projectStatProgress => 'Fortschritt';

  @override
  String get projectStatPartsProgress => 'Teile';

  @override
  String get projectStatSets => 'Vollständige Sets';

  @override
  String projectSetsOfTarget(int done, int target) {
    return '$done von $target';
  }

  @override
  String get projectStatPrints => 'Druckplatten';

  @override
  String get projectStatCompleted => 'Abgeschlossen';

  @override
  String get projectStatFailed => 'Fehlgeschlagen';

  @override
  String get projectStatQueued => 'In Warteschlange';

  @override
  String get projectStatPrintTime => 'Druckzeit';

  @override
  String get projectStatFilament => 'Filament';

  @override
  String get projectStatCost => 'Geschätzte Kosten';

  @override
  String get projectStatEnergy => 'Energie';

  @override
  String get projectStatBom => 'BOM';

  @override
  String get projectChildren => 'Unterprojekte';

  @override
  String projectDueOn(String date) {
    return 'Fällig am $date';
  }

  @override
  String get projectAddArchives => 'Archive hinzufügen';

  @override
  String get archiveAddToProject => 'Zum Projekt hinzufügen';

  @override
  String get projectArchivesAdded => 'Zum Projekt hinzugefügt';

  @override
  String get projectPickTitle => 'Projekt auswählen';

  @override
  String get projectBomEmpty => 'Keine BOM-Einträge';

  @override
  String get bomAdd => 'Eintrag hinzufügen';

  @override
  String get bomEditTitle => 'Eintrag bearbeiten';

  @override
  String get bomAddTitle => 'Neuer Eintrag';

  @override
  String get bomName => 'Name';

  @override
  String get bomQtyNeeded => 'Menge';

  @override
  String get bomUnitPrice => 'Stückpreis';

  @override
  String get bomSourcingUrl => 'Bezugsquellen-URL';

  @override
  String get bomRemarks => 'Bemerkungen';

  @override
  String get bomDelete => 'Eintrag löschen';

  @override
  String get projectTimelineEmpty => 'Noch keine Ereignisse';

  @override
  String get projectAttachmentsEmpty => 'Keine Anhänge';

  @override
  String get projectFilesEmpty => 'Keine druckbaren Dateien';

  @override
  String get projectAttachmentUpload => 'Datei hochladen';

  @override
  String get projectAttachmentDownload => 'Herunterladen';

  @override
  String get projectAttachmentDelete => 'Löschen';

  @override
  String get projectAttachmentDeleted => 'Anhang gelöscht';

  @override
  String get projectAttachmentUploaded => 'Anhang hochgeladen';

  @override
  String projectFileSaved(String path) {
    return 'Gespeichert unter $path';
  }

  @override
  String get projectDownloadFailed => 'Download fehlgeschlagen';

  @override
  String get projectCoverUpload => 'Titelbild festlegen';

  @override
  String get projectCoverDelete => 'Titelbild entfernen';

  @override
  String get projectCoverUpdated => 'Titelbild aktualisiert';

  @override
  String get projectCoverRemoved => 'Titelbild entfernt';

  @override
  String get projectMenuExport => 'Exportieren';

  @override
  String get projectMenuCreateTemplate => 'Als Vorlage speichern';

  @override
  String get projectMenuImport => 'Projekt importieren';

  @override
  String get projectFromTemplate => 'Aus Vorlage erstellen';

  @override
  String projectExported(String path) {
    return 'Exportiert nach $path';
  }

  @override
  String get projectTemplateCreated => 'Vorlage erstellt';

  @override
  String get projectImported => 'Projekt importiert';

  @override
  String get projectImportFailed => 'Import fehlgeschlagen';

  @override
  String get projectUploading => 'Wird hochgeladen…';

  @override
  String get projectLinkFolder => 'Ordner verknüpfen';

  @override
  String get projectNoFoldersToLink => 'Keine Ordner zum Verknüpfen verfügbar';

  @override
  String get projectUnlinkFolder => 'Ordner trennen';

  @override
  String get projectFolderLinked => 'Ordner verknüpft';

  @override
  String get projectFolderUnlinked => 'Ordner getrennt';

  @override
  String get projectNotesEmpty => 'Noch keine Notizen';

  @override
  String projectFolderFileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien',
      one: '$count Datei',
    );
    return '$_temp0';
  }

  @override
  String projectRemainingShort(int count) {
    return '$count übrig';
  }

  @override
  String get sliceAction => 'Slicen';

  @override
  String get sliceTitle => 'Datei slicen';

  @override
  String get slicePrinter => 'Drucker';

  @override
  String get sliceProcess => 'Prozess / Qualität';

  @override
  String get sliceBedType => 'Druckplatte';

  @override
  String get sliceBedDefault => 'Standard (aus Profil)';

  @override
  String get sliceFilament => 'Filament';

  @override
  String sliceFilamentNumbered(String n) {
    return 'Filament $n';
  }

  @override
  String get sliceAutoOrient => 'Automatisch ausrichten';

  @override
  String get sliceAutoOrientHint =>
      'Dreht jedes Objekt auf seine beste Druckseite.';

  @override
  String get sliceAutoArrange => 'Automatisch anordnen';

  @override
  String get sliceAutoArrangeHint =>
      'Platziert die Objekte erneut auf der Druckplatte.';

  @override
  String sliceDesignedFor(String printer) {
    return 'Diese Datei ist für $printer';
  }

  @override
  String get sliceUseDesignedPrinter => 'Wechseln';

  @override
  String get sliceAsDesigned => 'Dateieigene Einstellungen verwenden';

  @override
  String get sliceAsDesignedHint =>
      'Die Einstellungen des Erstellers anstelle der obigen Profile.';

  @override
  String get sliceAsDesignedInactive =>
      'Nicht verwendet — die Datei entscheidet';

  @override
  String get sliceFilamentUnused => 'Auf dieser Druckplatte nicht verwendet';

  @override
  String get processSettingsTitle => 'Prozesseinstellungen';

  @override
  String get sliceProcessSettingsNeedsProcess =>
      'Zuerst ein Prozessprofil auswählen';

  @override
  String get sliceProcessSettingsUnchanged => 'Profil unverändert verwenden';

  @override
  String sliceProcessSettingsChanged(int count) {
    return '$count geändert';
  }

  @override
  String get processSettingsModeSimple => 'Einfach';

  @override
  String get processSettingsModeAdvanced => 'Erweitert';

  @override
  String get processSettingsModeExpert => 'Experte';

  @override
  String get processSettingsSearchHint => 'Einstellungen suchen';

  @override
  String get processSettingsNoMatches =>
      'Keine Einstellungen entsprechen dieser Suche.';

  @override
  String get processSettingsRevert => 'Auf Profilwert zurücksetzen';

  @override
  String processSettingsRevertAll(int count) {
    return '$count zurücksetzen';
  }

  @override
  String processSettingsOutOfRange(String range) {
    return 'Der Slicer akzeptiert $range';
  }

  @override
  String get processSettingsDisabledHint =>
      'Der Slicer ignoriert dies bei deinen aktuellen Einstellungen.';

  @override
  String get processSettingsUnavailable =>
      'Dieser Server kann keine Prozesseinstellungen für das ausgewählte Profil abrufen.';

  @override
  String get processSettingsDefaultsOutdatedSidecar =>
      'Slicer-Standardwerte werden angezeigt: Dein Slicer-Sidecar ist älter als diese Funktion und kann die Werte eines Profils nicht auslesen. Aktualisiere das Sidecar-Image, um sie zu sehen. Alles, was du nicht änderst, verwendet weiterhin das Profil.';

  @override
  String get processSettingsDefaultsNotConfigured =>
      'Slicer-Standardwerte werden angezeigt: Es ist kein Slicer-Sidecar konfiguriert, daher können die Werte eines Profils nicht ausgelesen werden. Alles, was du nicht änderst, verwendet weiterhin das Profil.';

  @override
  String get processSettingsDefaultsSidecarUnavailable =>
      'Slicer-Standardwerte werden angezeigt: Das Slicer-Sidecar hat nicht geantwortet, daher können die Werte eines Profils nicht ausgelesen werden. Alles, was du nicht änderst, verwendet weiterhin das Profil.';

  @override
  String get processSettingsDefaultsUnavailable =>
      'Slicer-Standardwerte werden angezeigt: Die Werte des ausgewählten Profils konnten nicht ausgelesen werden. Alles, was du nicht änderst, verwendet weiterhin das Profil.';

  @override
  String get processSettingsFilamentDefault =>
      'Standard (Filament des jeweiligen Bereichs)';

  @override
  String processSettingsFilamentSlot(String slot, String name) {
    return '$slot: $name';
  }

  @override
  String processSettingsFilamentSlotMissing(String slot) {
    return 'Slot $slot — diese Datei hat keinen solchen Slot';
  }

  @override
  String get sliceSelect => 'Zum Auswählen tippen';

  @override
  String get sliceStart => 'Slicen';

  @override
  String get sliceShowAll => 'Alle';

  @override
  String get sliceSearchHint => 'Profile suchen';

  @override
  String get sliceOnlyOnline => 'Nur Drucker, die online sind';

  @override
  String get sliceOnlyOnlineHint =>
      'Druckerprofile für die gerade verbundenen Modelle, in jeder Düsengröße.';

  @override
  String get sliceOnlyLoaded => 'Nur eingelegte Spulen';

  @override
  String get sliceOnlyLoadedHint =>
      'Filamentprofile der Spulen in den verbundenen Druckern des gewählten Modells. Ein selbst gewähltes Profil bleibt erhalten.';

  @override
  String get sliceNoneOnline =>
      'Kein Drucker ist online, daher werden alle Profile angezeigt.';

  @override
  String get sliceNoneLoaded =>
      'Keine eingelegte Spule hat ein Profil für diesen Drucker, daher werden alle Filamentprofile angezeigt.';

  @override
  String get sliceLoadedNoneOfModel =>
      'Kein Drucker dieses Modells ist online.';

  @override
  String get sliceLoadedNothing => 'Kein AMS und keine externe Spule.';

  @override
  String get sliceSpoolUnidentified => 'Unbekannte Spule';

  @override
  String get sliceSpoolEmpty => 'Leer';

  @override
  String sliceAllPlates(int count) {
    return 'Alle $count Druckplatten slicen';
  }

  @override
  String get sliceAllPlatesHint =>
      'Alle Druckplatten in eine Datei. Die Filamente decken jeden Slot des Projekts ab.';

  @override
  String get sliceTabSpools => 'Spulen';

  @override
  String get sliceTabProfiles => 'Profile';

  @override
  String sliceNeedsMaterial(String material) {
    return 'Die Druckplatte braucht: $material';
  }

  @override
  String get sliceFilterPrinter => 'Drucker';

  @override
  String get sliceFilterMaterial => 'Material';

  @override
  String get sliceFilterBrand => 'Hersteller';

  @override
  String sliceProfilesShown(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total Profilen',
      one: '1 Profil',
    );
    return '$shown von $_temp0';
  }

  @override
  String get sliceSpoolsUnavailable => 'Nicht verfügbar:';

  @override
  String sliceSpoolFrom(String source) {
    return 'Von einer Spule · $source';
  }

  @override
  String get sliceSpoolNoProfileShort => 'kein Profil';

  @override
  String get sliceOwnedEmpty =>
      'Keine passenden Profile für deinen Drucker und deine Filamente. Aktiviere „Alle“, um den gesamten Katalog zu durchsuchen.';

  @override
  String get sliceNoPresets => 'Keine Profile verfügbar';

  @override
  String get sliceInProgress => 'Wird geslict…';

  @override
  String get sliceDone => 'Slicing abgeschlossen';

  @override
  String get sliceFailed => 'Slicing fehlgeschlagen';

  @override
  String get sliceExternalFallback =>
      'In der Server-Bibliothek gespeichert — der Ordner der Datei konnte sie nicht aufnehmen.';

  @override
  String get sliceExternalReadonly => 'Dieser Ordner ist schreibgeschützt.';

  @override
  String get sliceExternalNoPath =>
      'Für diesen Ordner ist kein Pfad konfiguriert.';

  @override
  String get sliceExternalUnreachable =>
      'Der Pfad dieses Ordners ist derzeit nicht erreichbar.';

  @override
  String get sliceExternalNotWritable =>
      'Der Server kann nicht in diesen Ordner schreiben.';

  @override
  String get sliceExternalInvalidName =>
      'Dieser Ordner akzeptiert den Dateinamen nicht.';

  @override
  String get sliceClose => 'Schließen';

  @override
  String sliceResultTime(String time) {
    return 'Geschätzte Zeit: $time';
  }

  @override
  String get sliceRefusedStep =>
      'STEP-Dateien können nicht geslict werden. Exportiere das Modell zuerst aus deinem CAD als STL oder 3MF.';

  @override
  String get sliceRefusedFormat =>
      'Die Quelldatei muss ein STL oder ein 3MF sein.';

  @override
  String get sliceRefusedNoSource =>
      'Dieses Archiv enthält nur den gedruckten G-Code, nicht das Modell — es gibt nichts, was erneut geslict werden könnte.';

  @override
  String sliceResultFilament(String grams) {
    return 'Filament: $grams g';
  }

  @override
  String get sliceTierLocal => 'Lokales Profil';

  @override
  String get sliceTierCloud => 'Bambu Cloud';

  @override
  String get sliceTierOrcaCloud => 'Orca Cloud';

  @override
  String get sliceTierStandard => 'Integriert';

  @override
  String get pipelineSection => 'Pipeline';

  @override
  String get pipelineApply => 'Pipeline anwenden…';

  @override
  String get pipelineApplyEmpty => 'Keine gespeicherten Pipelines';

  @override
  String pipelineApplied(String name) {
    return '„$name“ angewendet';
  }

  @override
  String get pipelineSaveAs => 'Als Pipeline speichern';

  @override
  String get pipelineNameHint => 'Pipeline-Name';

  @override
  String get pipelineSaveConfirm => 'Speichern';

  @override
  String get pipelineSaved => 'Pipeline gespeichert';

  @override
  String get pipelineSaveHint =>
      'Drucker, Prozess, Filamente und Druckplatte von oben unter einem Namen, den du auf die nächste Datei anwenden kannst.';

  @override
  String get pipelinesMenu => 'Pipelines';

  @override
  String get pipelinesTitle => 'Pipelines';

  @override
  String get pipelinesEmpty => 'Noch keine Pipelines';

  @override
  String get pipelinesEmptyHint =>
      'Speichere eine aus dem Slicing-Formular — Drucker, Prozess, Filamente und Druckplatte als Paket, das du mit einem Fingertipp anwenden kannst.';

  @override
  String pipelineFilamentsCount(int count) {
    return 'Filamente ($count)';
  }

  @override
  String get pipelineHistory => 'Ausführungsverlauf';

  @override
  String get pipelineCardActions => 'Pipeline-Aktionen';

  @override
  String pipelineSlotNumbered(int n) {
    return 'Filament $n';
  }

  @override
  String get pipelineBed => 'Druckplatte';

  @override
  String get pipelinePresetGone => 'Nicht mehr im Katalog vorhanden';

  @override
  String get pipelineNeedsTarget =>
      'Lege ein Ziel fest, bevor du diese Pipeline ausführst.';

  @override
  String get pipelineNoTargetChip => 'Kein Ziel';

  @override
  String get pipelineEditTitle => 'Pipeline bearbeiten';

  @override
  String get pipelineDescriptionHint => 'Beschreibung (optional)';

  @override
  String get pipelineTargetType => 'Ziel';

  @override
  String get pipelineTargetSpecific => 'Bestimmter Drucker';

  @override
  String get pipelineTargetClass => 'Druckermodell';

  @override
  String get pipelineTargetPickPrinter => 'Drucker auswählen';

  @override
  String get pipelineTargetPickClass => 'Modell auswählen';

  @override
  String get pipelineTargetNone => '— kein Ziel —';

  @override
  String pipelineTargetPrinterGone(int id) {
    return 'Drucker #$id (nicht mehr vorhanden)';
  }

  @override
  String get pipelineFanout => 'Verteilung der Kopien';

  @override
  String get pipelineFanoutMaxParallel =>
      'Maximal parallel — auf jedem freien passenden Drucker';

  @override
  String get pipelineFanoutRoundRobin =>
      'Round-Robin — reihum auf geeigneten Druckern';

  @override
  String get pipelineFanoutFillOneFirst =>
      'Einen zuerst füllen — alle Kopien auf einem Drucker';

  @override
  String get pipelineDelete => 'Pipeline löschen';

  @override
  String pipelineDeleteConfirm(String name) {
    return '„$name“ löschen? Bereits erfolgte Durchläufe behalten ihren Namen.';
  }

  @override
  String get pipelineDeleted => 'Pipeline gelöscht';

  @override
  String get pipelineRun => 'Ausführen';

  @override
  String get pipelineRunCopies => 'Kopien';

  @override
  String get pipelineRunStart => 'Starten';

  @override
  String get pipelineRunStarted => 'Durchlauf gestartet';

  @override
  String get pipelineRunAnyway => 'Trotzdem ausführen';

  @override
  String pipelineRunMaxCopies(int max) {
    return 'Dieser Server erlaubt maximal $max.';
  }

  @override
  String get pipelineEligibilityOk => 'Bereit zur Ausführung.';

  @override
  String pipelineEligibilityClassCount(int ok, int total) {
    return '$ok von $total Druckern bereit';
  }

  @override
  String get pipelineEligibilityBlocked =>
      'Derzeit kann kein Drucker diesen Durchlauf übernehmen.';

  @override
  String get pipelineEligibilityAdvisory => 'Vor dem Start einen Blick wert.';

  @override
  String get pipelineIssuePrinterNotSet =>
      'Diese Pipeline hat keinen Zieldrucker.';

  @override
  String get pipelineIssuePrinterNotFound =>
      'Der Zieldrucker existiert nicht mehr.';

  @override
  String get pipelineIssuePrinterDisabled =>
      'Der Zieldrucker ist in bambuddy deaktiviert.';

  @override
  String get pipelineIssuePrinterOffline => 'Der Zieldrucker ist offline.';

  @override
  String get pipelineIssueFilamentType => 'Falscher Filamenttyp geladen.';

  @override
  String get pipelineIssueFilamentColor =>
      'Das geladene Filament hat eine andere Farbe.';

  @override
  String get pipelineIssueAmsSlotMissing =>
      'Das AMS hat weniger Slots, als diese Pipeline benötigt.';

  @override
  String get pipelineIssueFilamentUnverified =>
      'Dieses Filamentprofil kann von hier aus nicht geprüft werden — am besten selbst kontrollieren.';

  @override
  String get pipelineIssueNoClassMatches =>
      'Kein Drucker dieses Modells eingerichtet.';

  @override
  String get pipelineIssueClassNotSet =>
      'Für diese Pipeline ist kein Druckermodell festgelegt.';

  @override
  String pipelineIssueSlot(int n) {
    return 'Slot $n';
  }

  @override
  String pipelineIssueWantedGot(String expected, String actual) {
    return 'erwartet $expected, geladen $actual';
  }

  @override
  String pipelineIssueWanted(String expected) {
    return 'erwartet $expected';
  }

  @override
  String get pipelineRunsTitle => 'Pipeline-Durchläufe';

  @override
  String get pipelineRunsEmpty => 'Noch keine Durchläufe';

  @override
  String get pipelineRunsNoneMatch =>
      'Kein Durchlauf entspricht diesen Filtern';

  @override
  String get pipelineRunsFilter => 'Durchläufe filtern';

  @override
  String get copiesLess => 'Eine Kopie weniger';

  @override
  String get copiesMore => 'Eine Kopie mehr';

  @override
  String get pipelineEligible => 'Bereit';

  @override
  String get pipelineIneligible => 'Nicht bereit';

  @override
  String pipelineRunsFilterActive(int count) {
    return 'Durchläufe filtern ($count aktiv)';
  }

  @override
  String get pipelineRunsFilterAny => 'Beliebig';

  @override
  String get pipelineRunsFilterStatus => 'Status';

  @override
  String get pipelineRunsFilterStatusHint =>
      'Entspricht dem zuletzt erfassten Status, sodass ein Durchlauf noch dem Schritt vor seinem aktuellen entsprechen kann.';

  @override
  String get pipelineRunsFilterTarget => 'Ziel';

  @override
  String get pipelineRunsFilterTargetHint =>
      'Worauf die Pipeline aktuell zeigt — ein Zielwechsel verschiebt ihren gesamten Verlauf.';

  @override
  String get pipelineRunsFilterPipelineHint =>
      'Nach Durchläufen einer gelöschten Pipeline kann nicht gefiltert werden.';

  @override
  String get pipelineRunsFilterClear => 'Filter zurücksetzen';

  @override
  String get pipelineRunsLoadMore => 'Mehr laden';

  @override
  String pipelineRunsShowingAll(int count) {
    return 'Alle $count angezeigt';
  }

  @override
  String get pipelineRunsDone => 'Fertig';

  @override
  String get pipelineRunsClear => 'Abgeschlossene entfernen';

  @override
  String pipelineRunsCleared(int count) {
    return '$count entfernt';
  }

  @override
  String get pipelineRunsClearConfirm =>
      'Alle abgeschlossenen Durchläufe aus dieser Liste entfernen?';

  @override
  String pipelineRunCopiesProgress(int done, int total) {
    return '$done von $total Kopien';
  }

  @override
  String get pipelineRunCancel => 'Durchlauf abbrechen';

  @override
  String get pipelineRunCancelConfirm =>
      'Diesen Durchlauf abbrechen? Noch nicht gesendete Kopien werden verworfen; was bereits gedruckt wird, muss direkt am Drucker gestoppt werden.';

  @override
  String get pipelineRunCancelled => 'Durchlauf abgebrochen';

  @override
  String get pipelineRunRetry => 'Fehlgeschlagene wiederholen';

  @override
  String pipelineRunRetryStarted(int count) {
    return '$count Kopien werden wiederholt';
  }

  @override
  String get pipelineRunOverridden =>
      'Trotz fehlgeschlagener Prüfung gestartet';

  @override
  String get pipelineRunDeletedPipeline => 'Gelöschte Pipeline';

  @override
  String pipelineRunSource(String name) {
    return 'Von $name';
  }

  @override
  String pipelineRunRetryOf(int id) {
    return 'Wiederholung von Durchlauf #$id';
  }

  @override
  String pipelineRunOnPrinter(String printer) {
    return 'Auf $printer';
  }

  @override
  String pipelineRunOnClass(String model) {
    return 'Auf jedem $model';
  }

  @override
  String get pipelineStatusQueued => 'In Warteschlange';

  @override
  String get pipelineStatusSlicing => 'Slicing';

  @override
  String get pipelineStatusDispatching => 'Wird gesendet';

  @override
  String get pipelineStatusInProgress => 'Druckt';

  @override
  String get pipelineStatusCompleted => 'Abgeschlossen';

  @override
  String get pipelineStatusFailed => 'Fehlgeschlagen';

  @override
  String get pipelineStatusPartial => 'Teilweise fehlgeschlagen';

  @override
  String get pipelineStatusCancelled => 'Abgebrochen';

  @override
  String get pipelineStatusUnknown => 'Unbekannt';

  @override
  String pipelineJobCopy(int n) {
    return 'Kopie $n';
  }

  @override
  String get pipelineJobPending => 'Ausstehend';

  @override
  String get pipelineJobAwaitingPrinter => 'Wartet auf Drucker';

  @override
  String get pipelineJobQueued => 'In Warteschlange';

  @override
  String get pipelineJobPrinting => 'Druckt';

  @override
  String get pipelineJobCompleted => 'Fertig';

  @override
  String get pipelineJobFailed => 'Fehlgeschlagen';

  @override
  String get pipelineJobCancelled => 'Abgebrochen';

  @override
  String get pipelineJobUnknown => 'Unbekannt';

  @override
  String get queueFilamentMapping => 'Filament-Zuordnung';

  @override
  String get mappingNoSlots => 'Keine Filamentinformationen für diese Datei.';

  @override
  String mappingNoAms(String printer) {
    return 'Keine AMS-Filamente auf $printer geladen.';
  }

  @override
  String get mappingPickTray => 'AMS-Slot auswählen';

  @override
  String get mappingExternalSpool => 'Externe Spule';

  @override
  String get mappingSaved => 'Filament-Zuordnung gespeichert';

  @override
  String get mappingStatusReady => 'Bereit';

  @override
  String get mappingStatusColorMismatch => 'Andere Farbe';

  @override
  String get mappingStatusTypeNotFound => 'Typ nicht gefunden';

  @override
  String get mappingTapToChange =>
      'Tippe auf ein Filament, um seinen Slot zu ändern';

  @override
  String get mappingExactColor => 'Exakt diese Farbe';

  @override
  String mappingSameTypeOtherColor(String required, String loaded) {
    return 'Gleicher Typ, andere Farbe: benötigt $required, im Slot $loaded';
  }

  @override
  String get mappingTypeNotLoaded => 'Filamenttyp nicht geladen';

  @override
  String get mappingManual => 'Von Hand gewählt';

  @override
  String mappingRequired(String name, String color) {
    return 'Benötigt: $name, $color';
  }

  @override
  String get mappingUseSlicer => 'Slicer-Zuordnung';

  @override
  String get mappingUseSlicerHint =>
      'Jeden Slot aus der AMS-Zuordnung wählen, die der Slicer mit diesem Druck gespeichert hat, statt nach Typ und Farbe abzugleichen.';

  @override
  String get mappingReRead => 'Neu einlesen';

  @override
  String mappingFtsSameInlet(String inlet) {
    return 'Alle Filamente dieses Drucks hängen am Eingang IN-$inlet des Filament Track Switch. Ein Wechsel zwischen Filamenten am selben Eingang dauert länger – verschiebe eines in ein AMS am anderen Eingang, um ihn zu beschleunigen.';
  }

  @override
  String get mappingRackPosition => 'Position im Magazin';

  @override
  String get mappingRackPositionHint =>
      'Welche Düse aus dem Magazin dieses Filament druckt. Die Positionen sind wie am Drucker nummeriert.';

  @override
  String mappingRackNeeds(String nozzle) {
    return 'Dieses Filament braucht eine $nozzle-Düse.';
  }

  @override
  String get mappingRackEmptyPosition => 'Diese Position im Magazin ist leer';

  @override
  String mappingRackWrongNozzle(String has, String needs) {
    return 'Hat eine $has-Düse; dieses Filament braucht $needs';
  }

  @override
  String mappingRackSlot(int position) {
    return 'R$position';
  }

  @override
  String get colorFamilyRed => 'Rot';

  @override
  String get colorFamilyOrange => 'Orange';

  @override
  String get colorFamilyYellow => 'Gelb';

  @override
  String get colorFamilyGreen => 'Grün';

  @override
  String get colorFamilyCyan => 'Cyan';

  @override
  String get colorFamilyBlue => 'Blau';

  @override
  String get colorFamilyPurple => 'Lila';

  @override
  String get colorFamilyPink => 'Rosa';

  @override
  String get colorFamilyBrown => 'Braun';

  @override
  String get colorFamilyWhite => 'Weiß';

  @override
  String get colorFamilyLightGray => 'Hellgrau';

  @override
  String get colorFamilyGray => 'Grau';

  @override
  String get colorFamilyDarkGray => 'Dunkelgrau';

  @override
  String get colorFamilyBlack => 'Schwarz';

  @override
  String get colorFamilyClear => 'Transparent';

  @override
  String get colorFamilyUnknown => 'Unbekannt';

  @override
  String get plateClearTitle => 'Ist die Druckplatte frei?';

  @override
  String get plateClearBody =>
      'Stelle sicher, dass die Druckplatte leer ist, bevor du diesen Druck startest.';

  @override
  String get plateClearConfirm => 'Druckplatte ist frei';

  @override
  String get plateClearAction => 'Druckplatte als frei markieren';

  @override
  String get plateClearBadge => 'Druckplatte nicht frei';

  @override
  String get plateClearedSnack => 'Druckplatte als frei markiert';

  @override
  String get plateClearNeedsOnline =>
      'Dieser Server gibt die Druckplatte nur frei, solange der Drucker verbunden ist. Aktualisiere den Server, um dies bei einem ausgeschalteten Drucker zu tun.';

  @override
  String get pfmTitle => 'Dateimanager';

  @override
  String get pfmTooltip => 'Dateien auf dem Drucker';

  @override
  String pfmStorageUsed(String size) {
    return 'Belegt: $size';
  }

  @override
  String get pfmTabRoot => 'Root';

  @override
  String get pfmTabCache => 'Cache';

  @override
  String get pfmTabModels => 'Modelle';

  @override
  String get pfmTabTimelapse => 'Zeitraffer';

  @override
  String get pfmSearchHint => 'Dateien filtern…';

  @override
  String get pfmSortTooltip => 'Sortieren';

  @override
  String get pfmRefreshTooltip => 'Aktualisieren';

  @override
  String get pfmSortNameAsc => 'Name (A–Z)';

  @override
  String get pfmSortNameDesc => 'Name (Z–A)';

  @override
  String get pfmSortSizeLargest => 'Größe (größte zuerst)';

  @override
  String get pfmSortSizeSmallest => 'Größe (kleinste zuerst)';

  @override
  String get pfmSortDateNewest => 'Datum (neueste zuerst)';

  @override
  String get pfmSortDateOldest => 'Datum (älteste zuerst)';

  @override
  String get pfmUp => 'Einen Ordner nach oben';

  @override
  String get pfmSelectAll => 'Alle auswählen';

  @override
  String get pfmDeselectAll => 'Auswahl aufheben';

  @override
  String pfmSelected(int count) {
    return '$count ausgewählt';
  }

  @override
  String get pfmEmpty => 'Dieser Ordner ist leer';

  @override
  String get pfmNoMatches => 'Keine Dateien entsprechen deinem Filter';

  @override
  String get pfmPrinterUnavailable =>
      'Der Drucker hat nicht geantwortet, daher konnten seine Dateien nicht aufgelistet werden';

  @override
  String get pfmDownloadTooLarge =>
      'Die Auswahl ist zu groß, um vom Server gebündelt zu werden';

  @override
  String get pfmDownloadNoServerSpace =>
      'Der Server hat keinen Speicherplatz, um diesen Download vorzubereiten';

  @override
  String get pfmDownloadTookTooLong =>
      'Die Vorbereitung des Downloads hat zu lange gedauert und der Server hat abgebrochen';

  @override
  String get pfmPreparingOnServer => 'Wird auf dem Server vorbereitet…';

  @override
  String get pfmDownloading => 'Wird heruntergeladen…';

  @override
  String get pfmDownloadCancelled => 'Download abgebrochen';

  @override
  String get pfmDownloadPrepareFailed =>
      'Der Server konnte diesen Download nicht vorbereiten';

  @override
  String pfmDownloadPartial(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Dateien wurden ausgelassen, da sie nicht vom Drucker gelesen werden konnten',
      one:
          'Eine Datei wurde ausgelassen, da sie nicht vom Drucker gelesen werden konnte',
    );
    return '$_temp0';
  }

  @override
  String get pfmDownloadSaved => 'Datei gespeichert';

  @override
  String get pfmDownloadNotSaved =>
      'Die Datei konnte am ausgewählten Ort nicht gespeichert werden';

  @override
  String get pfmDownload => 'Herunterladen';

  @override
  String get pfmDelete => 'Löschen';

  @override
  String get pfmDeleteConfirmTitle => 'Dateien löschen?';

  @override
  String pfmDeleteConfirmBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dateien',
      one: 'Datei',
    );
    return '$count $_temp0 dauerhaft vom Drucker löschen? Dies kann nicht rückgängig gemacht werden.';
  }

  @override
  String pfmDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dateien',
      one: 'Datei',
    );
    return '$count $_temp0 gelöscht';
  }

  @override
  String get wearConnectionFailed => 'Verbindung fehlgeschlagen';

  @override
  String get wearNoPrinters => 'Keine Drucker';

  @override
  String get wearPrinterUnavailable => 'Drucker nicht verfügbar';

  @override
  String get wearWaitingForState => 'Warten auf aktuellen Status';

  @override
  String get wearNoActions => 'Keine Aktionen verfügbar';

  @override
  String get wearClearPlate => 'Platte leeren';

  @override
  String get wearPlateCleared => 'Platte geleert';

  @override
  String get wearPlateNeedsOnline =>
      'Dieser Server benötigt den Drucker online';

  @override
  String get wearStarted => 'Gestartet';

  @override
  String get wearNothingQueuedHere =>
      'Nichts in der Warteschlange für diesen Drucker';

  @override
  String get wearPhoneUnreachable => 'Smartphone nicht erreichbar';

  @override
  String get wearPhoneNoResponse => 'Smartphone hat nicht geantwortet';

  @override
  String get wearConfirm => 'Bestätigen';

  @override
  String get wearAuthKey => 'Schlüssel';

  @override
  String get wearAuthLogin => 'Anmelden';

  @override
  String get wearSetupPhoneTitle => 'Vom Smartphone einrichten';

  @override
  String get wearSetupPhoneBody =>
      'Öffne Bambuddy auf deinem gekoppelten Smartphone — die Uhr übernimmt Server und Anmeldung.';

  @override
  String get wearSetupPhoneCheck => 'Erneut prüfen';

  @override
  String get wearSetupPhoneEmpty => 'Noch nichts vom Smartphone.';

  @override
  String get wearPhoneAppMissing => 'Noch nicht auf dem Smartphone?';

  @override
  String get wearPhoneAppInstall => 'Auf dem Smartphone installieren';

  @override
  String get wearPhoneAppOpened => 'Weiter auf dem Smartphone';

  @override
  String get wearPhoneAppOpenFailed => 'Smartphone nicht erreichbar.';

  @override
  String get wearSetupDemo => 'Demo';

  @override
  String get wearSettingsTitle => 'Einstellungen';

  @override
  String get wearFromPhone => 'Vom Smartphone';

  @override
  String get wearFromPhoneUse => 'Diesen Server verwenden';

  @override
  String get wearFromPhoneLater => 'Nicht jetzt';

  @override
  String get wearAuthNone => 'Ohne Anmeldung';

  @override
  String get wearFromPhoneWaiting =>
      'Das Smartphone bietet einen anderen Server an.';

  @override
  String get wearCurrentServer => 'Aktueller Server';

  @override
  String get wearOk => 'OK';

  @override
  String get commonOn => 'Ein';

  @override
  String get commonOff => 'Aus';

  @override
  String get commonAuto => 'Auto';

  @override
  String get queueEdit => 'Bearbeiten';

  @override
  String get queueEditTitle => 'Warteschlangeneintrag bearbeiten';

  @override
  String get queueEditSave => 'Speichern';

  @override
  String get queueEditSaved => 'Warteschlangeneintrag aktualisiert';

  @override
  String get queueCreateTitle => 'Drucken';

  @override
  String get queueCreateSubmit => 'Drucken';

  @override
  String get queueCreateAdded => 'Zur Warteschlange hinzugefügt';

  @override
  String get queueEditPrintJob => 'Druckauftrag';

  @override
  String get queueEditTarget => 'Ziel';

  @override
  String get queueEditSpecificPrinter => 'Bestimmter Drucker';

  @override
  String get queueEditPrinter => 'Drucker';

  @override
  String queueEditAnyModel(String model) {
    return 'Beliebiger $model';
  }

  @override
  String get queueEditAnyModelGeneric => 'Beliebiges Modell';

  @override
  String get queueEditTargetModel => 'Modell';

  @override
  String get queueEditTargetLocation => 'Standort';

  @override
  String get queueEditAnyLocation => 'Beliebiger Standort';

  @override
  String get queueEditMappingNeedsPrinter =>
      'Wähle einen Drucker, um Filamente zuzuordnen';

  @override
  String queueEditMappingSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Slots',
      one: 'Slot',
    );
    return '$count $_temp0 zugeordnet';
  }

  @override
  String get queueEditMappingAuto => 'Automatisch (keine manuelle Zuordnung)';

  @override
  String get queueEditPlate => 'Druckplatte';

  @override
  String queueEditPlateSelected(int plate) {
    return 'Druckplatte $plate';
  }

  @override
  String queueEditPlateNamed(int plate, String name) {
    return 'Druckplatte $plate · $name';
  }

  @override
  String queueEditPlateFixed(int plate) {
    return 'Dieser Auftrag druckt Druckplatte $plate';
  }

  @override
  String get queuePlatePickTitle => 'Welche Druckplatte?';

  @override
  String queuePlateObjects(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Objekte',
      one: '1 Objekt',
      zero: 'Keine Objekte',
    );
    return '$_temp0';
  }

  @override
  String get queueEditPrintOptions => 'Druckoptionen';

  @override
  String get queueOptBedLevelling => 'Bettnivellierung';

  @override
  String get queueOptBedLevellingDesc =>
      'Druckbett vor dem Druck automatisch nivellieren';

  @override
  String get queueOptFlowCali => 'Flusskalibrierung';

  @override
  String get queueOptFlowCaliDesc => 'Extrusionsfluss kalibrieren';

  @override
  String get queueOptVibrationCali => 'Vibrationskalibrierung';

  @override
  String get queueOptVibrationCaliDesc => 'Ringing-Artefakte reduzieren';

  @override
  String get queueOptLayerInspect => 'Inspektion der ersten Schicht';

  @override
  String get queueOptLayerInspectDesc => 'KI-Inspektion der ersten Schicht';

  @override
  String get queueOptTimelapse => 'Zeitraffer';

  @override
  String get queueOptTimelapseDesc => 'Zeitraffervideo aufnehmen';

  @override
  String get queueOptNozzleOffset => 'Düsenversatz-Kalibrierung';

  @override
  String get queueOptNozzleOffsetDesc =>
      'Düsenversatz zwischen Extrudern kalibrieren';

  @override
  String get queueEditPreheat => 'Vorheizen & Heat Soak';

  @override
  String get queueEditPreheatDesc =>
      'Druckbett und Kammer vor dem Druck aufheizen. Richtet sich standardmäßig nach dem Schalter unter Einstellungen → Workflow.';

  @override
  String get queuePreheatInherit => 'Übernehmen';

  @override
  String get queueEditChamberTarget =>
      'Kammertemperatur überschreiben (°C, leer = Filament-Standard)';

  @override
  String queueEditChamberTargetRange(int max) {
    return '0–$max °C';
  }

  @override
  String get queueEditWhenToPrint => 'Wann drucken';

  @override
  String get queueScheduleAsap => 'Sofort';

  @override
  String get queueScheduleQueue => 'Warteschlange';

  @override
  String get queueScheduleSchedule => 'Planen';

  @override
  String get queueEditPickTime => 'Datum & Uhrzeit wählen';

  @override
  String get queueEditRequireManualStart => 'Manuellen Start erfordern';

  @override
  String get queueBadgeStaged => 'Bereitgestellt';

  @override
  String get queueBadgeAwaitingReview => 'Wartet auf Freigabe';

  @override
  String get queueAwaitingReviewRefused =>
      'Dieser Auftrag wartet auf Freigabe: Jemand, der die Warteschlange verwaltet, muss ihn starten.';

  @override
  String get queueEditAwaitingReviewNote =>
      'Dein Druck wartet auf Freigabe: Er beginnt, sobald jemand, der die Warteschlange verwaltet, ihn startet.';

  @override
  String get queueEditRequirePrevious =>
      'Nur starten, wenn der vorherige Druck erfolgreich war';

  @override
  String get queueEditPowerOff => 'Drucker nach Abschluss ausschalten';

  @override
  String get queueEditGcodeInjection => 'Auto-Druck-G-Code einfügen';

  @override
  String queueEditGcodeInjectionNoSnippet(String model) {
    return 'Kein G-Code-Snippet für $model vorhanden — es wird nichts eingefügt.';
  }

  @override
  String get queueEditNoModel => 'Zielmodell auswählen';

  @override
  String get queueEditNoPrinter => 'Drucker auswählen';

  @override
  String get queueEditFilamentOverride => 'Filament überschreiben';

  @override
  String get queueEditFilamentOverrideDesc =>
      'Optional Filamente für die modellbasierte Zuweisung überschreiben. Der Scheduler gleicht die ausgewählten Filamente anstelle der ursprünglichen 3MF-Werte ab.';

  @override
  String get queueEditNoFilamentReqs =>
      'Keine Filament-Anforderungen für diesen Auftrag.';

  @override
  String get queueEditOriginal => 'Original';

  @override
  String queueEditSlotLabel(String slot, String type) {
    return 'Slot $slot · $type';
  }

  @override
  String get queueEditForceColorMatch => 'Farbübereinstimmung erzwingen';

  @override
  String get queueEditRackPickStale =>
      'Die gewählte Position passt nicht mehr zu diesem Filament — wähle eine andere, sonst wird der Druck beim Start abgelehnt.';

  @override
  String queueEditRackNoFit(String nozzle) {
    return 'Keine Position im Magazin enthält eine $nozzle-Düse — setze eine ein, sonst entscheidet der Drucker selbst.';
  }

  @override
  String get nozzleFlowStandard => 'Standard';

  @override
  String get nozzleFlowHigh => 'High-Flow';

  @override
  String get bugReportMenu => 'Fehler oder Idee melden';

  @override
  String get bugReportTitle => 'Fehler oder Idee melden';

  @override
  String get bugReportLogScreens =>
      'Bildschirme, die du öffnest, und Tasten, die du drückst';

  @override
  String get bugReportLogRequests =>
      'Anfragen an den Server und dessen Antworten';

  @override
  String get bugReportLogService =>
      'Die Live-Ansicht und welche Benachrichtigungen der Hintergrunddienst gesendet oder übersprungen hat';

  @override
  String get bugReportLogErrors =>
      'Fehler und Abstürze, einschließlich jener, die du nie siehst';

  @override
  String get bugReportLogSetup =>
      'App- und Server-Version, dein Smartphone, deine Sprache';

  @override
  String get bugReportLogNoKey => 'Dein API-Schlüssel oder Passwort';

  @override
  String get bugReportLogNoTyping => 'Der von dir eingegebene Text';

  @override
  String get bugReportLogNoAddress =>
      'Deine Serveradresse — nur http oder https, Name oder IP und der Port';

  @override
  String get bugReportLogNoData =>
      'Seriennummern der Drucker oder die Namen deiner Dateien, Modelle und Spulen';

  @override
  String get bugReportRequestNoData =>
      'Keine Daten über deine Drucker oder dein Smartphone';

  @override
  String get usersTitle => 'Benutzer';

  @override
  String get usersEmpty => 'Keine Konten auf diesem Server.';

  @override
  String get usersYou => 'du';

  @override
  String get usersRoleAdmin => 'Admin';

  @override
  String get usersRoleUser => 'Benutzer';

  @override
  String get usersInactive => 'Inaktiv';

  @override
  String get usersEmailLabel => 'E-Mail';

  @override
  String get usersEmailNone => 'keine';

  @override
  String get usersGroupsLabel => 'Gruppen';

  @override
  String get usersNoGroups => 'keine';

  @override
  String get usersPermissionsLabel => 'Berechtigungen';

  @override
  String usersPermissionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Berechtigungen',
      one: '1 Berechtigung',
      zero: 'keine',
    );
    return '$_temp0';
  }

  @override
  String get usersPermissionsUnknown => 'vom Server nicht gemeldet';

  @override
  String get usersAuthSourceLabel => 'Anmeldung';

  @override
  String get usersAuthSourceLocal => 'Lokales Konto';

  @override
  String get usersCreatedLabel => 'Erstellt';

  @override
  String get usersOwnedTitle => 'VON DIESEM KONTO ERSTELLT';

  @override
  String get usersOwnedArchives => 'Drucke';

  @override
  String get usersOwnedQueue => 'Warteschlange';

  @override
  String get usersOwnedLibrary => 'Dateien';

  @override
  String get usersOwnedFailed =>
      'Inhalte dieses Kontos konnten nicht gelesen werden.';

  @override
  String get usersCreate => 'Konto hinzufügen';

  @override
  String get usersCreateTitle => 'Neues Konto';

  @override
  String get usersEdit => 'Bearbeiten';

  @override
  String get usersEditTitle => 'Konto bearbeiten';

  @override
  String get usersDelete => 'Löschen';

  @override
  String get usersSave => 'Speichern';

  @override
  String get usersSaved => 'Konto gespeichert';

  @override
  String get usersSaveFailed => 'Das Konto konnte nicht gespeichert werden.';

  @override
  String get usersDeleted => 'Konto gelöscht';

  @override
  String get usersFieldUsername => 'Benutzername';

  @override
  String get usersFieldEmail => 'E-Mail (optional)';

  @override
  String get usersFieldEmailRequired => 'E-Mail';

  @override
  String get usersFieldPassword => 'Passwort';

  @override
  String get usersFieldNewPassword => 'Neues Passwort';

  @override
  String get usersFieldConfirmPassword => 'Passwort wiederholen';

  @override
  String get usersFieldActive => 'Aktiv';

  @override
  String get usersFieldGroups => 'Gruppen';

  @override
  String get usersGroupSystem => '(integriert)';

  @override
  String get usersFieldRequired => 'Bitte ausfüllen';

  @override
  String get usersPasswordsDoNotMatch =>
      'Die beiden Passwörter stimmen nicht überein.';

  @override
  String get usersGroupsAdminHint =>
      'Die Mitgliedschaft in der Gruppe Administrators macht ein Konto zum Administrator.';

  @override
  String get usersActiveHint => 'Ein inaktives Konto kann sich nicht anmelden.';

  @override
  String get usersEmailAdvancedHint =>
      'Dieser Server versendet das Passwort per E-Mail, daher wird eine Adresse benötigt.';

  @override
  String get usersPasswordMailed =>
      'Der Server wählt das Passwort selbst und sendet es an diese Adresse. Niemand, auch du nicht, bekommt es zu sehen.';

  @override
  String get usersNoSmtpWarning =>
      'Es ist kein E-Mail-Server konfiguriert, sodass diese Nachricht nicht ankommt – das Konto würde mit einem Passwort erstellt, das niemand kennt.';

  @override
  String get usersLdapPasswordNote =>
      'Dieses Konto meldet sich über das Verzeichnis (LDAP) an. Sein Passwort wird dort verwaltet und kann hier nicht festgelegt werden.';

  @override
  String get usersPasswordKeepHint =>
      'Leer lassen, um das aktuelle Passwort beizubehalten.';

  @override
  String get usersPasswordRulesHint =>
      'Mindestens 8 Zeichen, darunter ein Groß- und ein Kleinbuchstabe, eine Ziffer und ein Sonderzeichen.';

  @override
  String get usersPasswordTooShort => 'Mindestens 8 Zeichen.';

  @override
  String get usersPasswordNoUppercase => 'Füge einen Großbuchstaben hinzu.';

  @override
  String get usersPasswordNoLowercase => 'Füge einen Kleinbuchstaben hinzu.';

  @override
  String get usersPasswordNoDigit => 'Füge eine Ziffer hinzu.';

  @override
  String get usersPasswordNoSpecial => 'Füge ein Sonderzeichen hinzu.';

  @override
  String usersDeleteTitle(String username) {
    return '$username löschen?';
  }

  @override
  String get usersDeleteBody =>
      'Das Konto, seine API-Schlüssel und der Anmeldestatus werden entfernt. Dies kann nicht rückgängig gemacht werden.';

  @override
  String usersDeleteOwnsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dieses Konto hat $count Objekte erstellt',
      one: 'Dieses Konto hat 1 Objekt erstellt',
    );
    return '$_temp0';
  }

  @override
  String get usersDeleteItemsToo => 'Diese ebenfalls löschen';

  @override
  String get usersDeleteItemsTooHint =>
      'Druckaufträge, Warteschlangeneinträge und Dateien des Kontos werden gelöscht.';

  @override
  String get usersDeleteItemsKeepHint =>
      'Druckaufträge, Warteschlangeneinträge und Dateien bleiben ohne Besitzer erhalten.';

  @override
  String get usersDeleteConfirm => 'Löschen';

  @override
  String get usersErrLastAdmin =>
      'Dies ist der letzte Administrator – der Server benötigt mindestens einen.';

  @override
  String get usersErrLastAdminDelete =>
      'Der letzte Administrator kann nicht gelöscht werden – es bliebe niemand übrig, der den Server verwalten kann.';

  @override
  String get usersErrLastAdminDeactivate =>
      'Der letzte Administrator kann nicht deaktiviert werden – es bliebe niemand übrig, der den Server verwalten kann.';

  @override
  String get usersErrLastAdminRole =>
      'Die Administratorrolle kann dem letzten Administrator nicht entzogen werden – es bliebe niemand übrig, der den Server verwalten kann.';

  @override
  String get usersErrSelfDelete =>
      'Du kannst das Konto, mit dem du angemeldet bist, nicht löschen.';

  @override
  String get usersErrUsernameTaken =>
      'Dieser Benutzername ist bereits vergeben.';

  @override
  String get usersErrEmailTaken =>
      'Diese E-Mail-Adresse wird bereits von einem anderen Konto verwendet.';

  @override
  String get usersErrLdapPassword =>
      'Das Passwort eines Verzeichnis-Kontos (LDAP) kann hier nicht festgelegt werden.';

  @override
  String get usersErrEmailRequired =>
      'Dieser Server erfordert eine E-Mail-Adresse für ein neues Konto.';

  @override
  String get usersErrPasswordRequired =>
      'Dieser Server erfordert ein Passwort für ein neues Konto.';

  @override
  String get usersErrGroupsInvalid =>
      'Eine der Gruppen existiert nicht mehr – öffne das Formular erneut.';

  @override
  String get groupsTitle => 'Gruppen';

  @override
  String get groupsEmpty => 'Keine Gruppen auf diesem Server.';

  @override
  String get groupsNoDescription => 'Keine Beschreibung';

  @override
  String get groupsSystemPill => 'Integriert';

  @override
  String get groupsSystemNote =>
      'Eine integrierte Gruppe kann nicht umbenannt werden und ihre Berechtigungen sind festgelegt – nur die Mitglieder können geändert werden.';

  @override
  String groupsMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Konten',
      one: '1 Konto',
      zero: 'keine Konten',
    );
    return '$_temp0';
  }

  @override
  String groupsPermissionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Berechtigungen',
      one: '1 Berechtigung',
      zero: 'keine Berechtigungen',
    );
    return '$_temp0';
  }

  @override
  String get groupsMembersHeader => 'MITGLIEDER';

  @override
  String get groupsNoMembers => 'Niemand ist in dieser Gruppe.';

  @override
  String get groupsAddMember => 'Mitglied hinzufügen';

  @override
  String groupsAddMemberTitle(String group) {
    return 'Zu $group hinzufügen';
  }

  @override
  String get groupsEveryoneIsIn => 'Alle Konten sind bereits in dieser Gruppe.';

  @override
  String get groupsRemoveMember => 'Entfernen';

  @override
  String groupsRemoveMemberQuestion(String username, String group) {
    return '$username aus $group entfernen?';
  }

  @override
  String get groupsRemoveMemberBody =>
      'Das Konto bleibt erhalten und verliert die Berechtigungen dieser Gruppe.';

  @override
  String get groupsCreate => 'Neue Gruppe';

  @override
  String get groupsCreateTitle => 'Neue Gruppe';

  @override
  String get groupsEditTitle => 'Gruppe bearbeiten';

  @override
  String get groupsDelete => 'Gruppe löschen';

  @override
  String get groupsSaved => 'Gruppe gespeichert';

  @override
  String get groupsDeleted => 'Gruppe gelöscht';

  @override
  String groupsDeleteQuestion(String group) {
    return '$group löschen?';
  }

  @override
  String get groupsDeleteBody =>
      'Die damit gewährten Berechtigungen werden ebenfalls entfernt.';

  @override
  String groupsDeleteBodyWithMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Konten gehören dazu und bleiben erhalten – sie verlieren lediglich die durch diese Gruppe gewährten Berechtigungen.',
      one:
          '1 Konto gehört dazu und bleibt erhalten – es verliert lediglich die durch diese Gruppe gewährten Berechtigungen.',
    );
    return '$_temp0';
  }

  @override
  String get groupsFieldName => 'Name';

  @override
  String get groupsFieldDescription => 'Verwendungszweck';

  @override
  String get groupsSystemFormNote =>
      'Eine integrierte Gruppe: Name und Berechtigungen werden vom Server vorgegeben. Hier kann nur die Beschreibung geändert werden.';

  @override
  String get groupsPermissionsHeader => 'BERECHTIGUNGEN';

  @override
  String groupsPermissionsSelected(int count) {
    return '$count ausgewählt';
  }

  @override
  String get groupsAdvancedPermissions => 'Serveradministration';

  @override
  String get groupsAdvancedHint =>
      'Benutzer, API-Schlüssel, Einstellungen, Backups – alles, wofür die App selbst keine eigene Ansicht hat.';

  @override
  String get serverSettingsMenu => 'Servereinstellungen';

  @override
  String get serverSettingsTitle => 'Servereinstellungen';

  @override
  String get serverSettingsQueueSubtitle =>
      'Planung, Vorheizen, Warmhalten des Druckbetts zwischen Drucken und die Frage nach dem Druckergebnis';

  @override
  String get serverSettingsMaintenanceSubtitle =>
      'Wartungsaufgaben und Intervalle pro Drucker';

  @override
  String get serverSettingsAdminSubtitle => 'Konten, Gruppen und API-Schlüssel';

  @override
  String get serverSettingsCloudSubtitle =>
      'Das Bambu-Konto, mit dem der Server Dateien herunterlädt';

  @override
  String get queueSettingsTitle => 'Warteschlange und Vorheizen';

  @override
  String get queueSettingsReadOnlyApiKey =>
      'Ein API-Schlüssel kann niemals Servereinstellungen ändern. Melde dich mit einem Konto an, um diese zu bearbeiten.';

  @override
  String get queueSettingsReadOnlyPermission =>
      'Dein Konto darf diese Einstellungen lesen, aber nicht ändern.';

  @override
  String get queueSettingsUnavailable =>
      'Dieser Server meldet keine dieser Einstellungen. Entweder ist er älter als diese Funktionen oder sie konnten nicht gelesen werden – zum Wiederholen nach unten ziehen.';

  @override
  String get queueSettingsQueueHeader => 'Warteschlange';

  @override
  String get queueSettingsPlateClearTitle => 'Freie Druckplatte bestätigen';

  @override
  String get queueSettingsPlateClearDesc =>
      'Nach einem Druck wartet der Drucker darauf, dass jemand bestätigt, dass die Druckplatte frei ist.';

  @override
  String get queueSettingsShortestFirstTitle => 'Kürzester Druckauftrag zuerst';

  @override
  String get queueSettingsShortestFirstDesc =>
      'Den kürzesten wartenden Druckauftrag vorziehen, anstatt den am längsten wartenden zu nehmen.';

  @override
  String queueSettingsMaxUploads(int count) {
    return 'Gleichzeitig hochgeladene Dateien: $count';
  }

  @override
  String get queueSettingsPreheatHeader => 'Vorheizen';

  @override
  String get queueSettingsPreheatTitle => 'Vor dem Druckauftrag vorheizen';

  @override
  String get queueSettingsPreheatDesc =>
      'Wärmt die Kammer vor dem Senden der Datei auf. Ein einzelner Auftrag in der Warteschlange kann dies überschreiben.';

  @override
  String queueSettingsPreheatMaxWait(String duration) {
    return 'Maximale Wartezeit für die Kammer: $duration';
  }

  @override
  String queueSettingsPreheatSoak(String duration) {
    return 'Haltezeit nach Erreichen der Temperatur: $duration';
  }

  @override
  String get queueSettingsNoSoak => 'Keine Haltezeit';

  @override
  String get queueSettingsPreheatOffNote =>
      'Das Vorheizen ist deaktiviert, daher haben die folgenden Einstellungen keine Auswirkung.';

  @override
  String get queueSettingsKeepWarmHeader => 'Warmhalten';

  @override
  String get queueSettingsKeepWarmTitle =>
      'Druckbett zwischen Drucken warmhalten';

  @override
  String get queueSettingsKeepWarmDesc =>
      'Bis der fertige Druck abgenommen wird, bleibt das Druckbett heiß – so startet der nächste Auftrag mit beheizter Kammer nicht im kalten Zustand. Bei PLA und PETG übersprungen.';

  @override
  String queueSettingsKeepWarmTemp(int temp) {
    return 'Druckbetttemperatur zum Heizen der Kammer: $temp °C';
  }

  @override
  String queueSettingsKeepWarmMax(String duration) {
    return 'Maximale Haltedauer des Druckbetts: $duration';
  }

  @override
  String get queueSettingsMaxUploadsDesc =>
      'Bevor ein Auftrag in der Warteschlange startet, wird seine Datei per FTP an den Drucker gesendet, was einige Minuten dauern kann. Dies legt fest, wie viele Übertragungen gleichzeitig laufen – wirkt sich nur bei mehreren Druckern aus.';

  @override
  String get queueSettingsPreheatMaxWaitDesc =>
      'Ein X1C oder P2S hat keine aktive Kammerheizung – die Kammer wird über das Druckbett erwärmt, was 15–30 Minuten dauern kann. Danach wartet die Warteschlange nicht länger und geht zur Haltezeit über.';

  @override
  String get queueSettingsPreheatSoakDesc =>
      'Zusätzliche Zeit auf Temperatur, nachdem die Kammer diese erreicht hat oder die Wartezeit oben abgelaufen ist. Bei 0 wird dieser Schritt übersprungen.';

  @override
  String get queueSettingsKeepWarmTempDesc =>
      '90 hält die Kammerwärme in einem geschlossenen Drucker aufrecht und aktiviert nachgerüstete Kammerheizungen, die meist bei 80 °C Betttemperatur einschalten. Eine höhere Betttemperatur aus der Datei hat immer Vorrang.';

  @override
  String get queueSettingsKeepWarmMaxDesc =>
      'Stelle hier die Zeit ein, die du realistisch benötigst, um den Drucker zu erreichen. Ein zu kurzer Wert führt nur dazu, dass der nächste Druck von Grund auf neu aufheizen muss; ohne Begrenzung würde eine nicht abgeräumte Druckplatte das Druckbett dauerhaft heiß halten.';

  @override
  String get queueSettingsKeepWarmOffNote =>
      'Warmhalten ist deaktiviert. Die obige Druckbetttemperatur gilt weiterhin für das Vorheizen.';

  @override
  String get adminTitle => 'Administration';

  @override
  String adminSignedInAs(String username) {
    return 'Angemeldet als $username';
  }

  @override
  String get adminUsersSubtitle =>
      'Wer ein Konto besitzt und was die einzelnen Konten tun dürfen';

  @override
  String get adminGroupsSubtitle => 'Berechtigungssätze und deren Inhaber';

  @override
  String get adminApiKeysSubtitle =>
      'Zugangsdaten für alles außerhalb dieser App';

  @override
  String get apiKeysTitle => 'API-Schlüssel';

  @override
  String get apiKeysEmpty => 'Es wurden noch keine Schlüssel ausgestellt.';

  @override
  String get apiKeysCreate => 'Neuer Schlüssel';

  @override
  String get apiKeysCreateTitle => 'Neuer API-Schlüssel';

  @override
  String get apiKeysEditTitle => 'Schlüssel bearbeiten';

  @override
  String get apiKeysSaved => 'Schlüssel gespeichert';

  @override
  String get apiKeysRevoke => 'Widerrufen';

  @override
  String get apiKeysRevoked => 'Schlüssel widerrufen';

  @override
  String apiKeysRevokeQuestion(String name) {
    return '$name widerrufen?';
  }

  @override
  String get apiKeysRevokeBody =>
      'Alles, was diesen Schlüssel verwendet, funktioniert ab sofort nicht mehr. Dies kann nicht rückgängig gemacht werden – es müsste ein neuer Schlüssel ausgestellt werden.';

  @override
  String apiKeysLastUsed(String date) {
    return 'zuletzt verwendet $date';
  }

  @override
  String get apiKeysNeverUsed => 'nie verwendet';

  @override
  String get apiKeysDisabled => 'Deaktiviert';

  @override
  String get apiKeysExpired => 'Abgelaufen';

  @override
  String apiKeysExpiresOn(String date) {
    return 'bis $date';
  }

  @override
  String apiKeysPrinterLimited(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Drucker',
      one: '1 Drucker',
    );
    return '$_temp0';
  }

  @override
  String get apiKeysLegacy => 'Kein Besitzer';

  @override
  String get apiKeysFieldName => 'Name';

  @override
  String get apiKeysFieldNameHint =>
      'Was diesen Schlüssel verwendet – „Home Assistant“, „SpoolBuddy“.';

  @override
  String get apiKeysFieldEnabled => 'Aktiv';

  @override
  String get apiKeysFieldEnabledHint =>
      'Durch das Deaktivieren funktioniert der Schlüssel nicht mehr, ohne ihn zu löschen.';

  @override
  String get apiKeysScopesHeader => 'ERLAUBTE AKTIONEN';

  @override
  String get apiKeysScopesHint =>
      'Ein Schlüssel kann niemals Konten, Gruppen, Schlüssel oder Einstellungen verwalten – der Server verweigert dies für alle Schlüssel.';

  @override
  String get apiKeysPrintersHeader => 'DRUCKER';

  @override
  String get apiKeysAllPrinters => 'Alle Drucker';

  @override
  String get apiKeysAllPrintersHint =>
      'Aus: Auswählen, auf welche Drucker dieser Schlüssel zugreifen darf.';

  @override
  String get apiKeysExpiryHeader => 'GÜLTIGKEIT';

  @override
  String get apiKeysNoExpiry => 'Läuft nicht ab';

  @override
  String get apiKeysExpiryHint =>
      'Tippen, um ein Ablaufdatum für den Schlüssel festzulegen.';

  @override
  String get apiKeysExpiryClear => 'Kein Ablaufdatum';

  @override
  String get apiKeysCreatedTitle => 'Schlüssel erstellt';

  @override
  String get apiKeysCreatedWarning =>
      'Kopiere ihn jetzt. Der Server speichert nur einen Hash – dies ist das letzte Mal, dass er angezeigt werden kann.';

  @override
  String get apiKeysCopy => 'Kopieren';

  @override
  String get apiKeysCopied => 'Schlüssel kopiert';

  @override
  String get apiKeysCreatedDone => 'Fertig';

  @override
  String get apiKeyScopeRead => 'Status lesen';

  @override
  String get apiKeyScopeReadHint =>
      'Drucker, Warteschlange, Archiv, Bibliothek, Statistiken – nur Leserechte.';

  @override
  String get apiKeyScopeQueue => 'Warteschlange';

  @override
  String get apiKeyScopeControl => 'Drucker steuern';

  @override
  String get apiKeyScopeControlHint =>
      'Pause, Stopp, Temperaturen, AMS, schaltbare Steckdosen.';

  @override
  String get apiKeyScopeLibrary => 'Dateien';

  @override
  String get apiKeyScopeInventory => 'Filamente';

  @override
  String get apiKeyScopeMaintenance => 'Wartung';

  @override
  String get apiKeyScopeArchives => 'Archiv';

  @override
  String get apiKeyScopeProjects => 'Projekte';

  @override
  String get apiKeyScopeCloud => 'Bambu Cloud';

  @override
  String get apiKeyScopeCloudHint =>
      'Liest Daten aus der Cloud im Namen des Kontos, das den Schlüssel erstellt. Erfordert serverseitig aktivierte Authentifizierung.';

  @override
  String get apiKeyScopeEnergy => 'Strompreis';

  @override
  String get apiKeyScopeEnergyHint =>
      'Der einzige Einstellungswert, den ein Schlüssel schreiben darf – für dynamische Stromtarife.';

  @override
  String get apiKeyScopeNotifications => 'Benachrichtigungen senden';

  @override
  String get apiKeyScopeNotificationsHint =>
      'Erlaubt einer anderen App, eine Nachricht an die Benachrichtigungskanäle zu senden, die Nachrichten verbundener Apps annehmen. Der Besitzer des Schlüssels braucht außerdem die Berechtigung, Benachrichtigungen zu verwalten.';

  @override
  String get printLogTitle => 'Druckprotokoll';

  @override
  String get printLogSearchHint => 'Durchläufe durchsuchen';

  @override
  String get printLogEmpty => 'Noch keine Durchläufe aufgezeichnet';

  @override
  String get printLogNoMatches => 'Keine Durchläufe entsprechen den Filtern';

  @override
  String get printLogLoadFailed => 'Druckprotokoll konnte nicht geladen werden';

  @override
  String get printLogFilters => 'Filter';

  @override
  String get printLogFilterPrinter => 'Drucker';

  @override
  String get printLogFilterUser => 'Benutzer';

  @override
  String get printLogFilterStatus => 'Status';

  @override
  String get printLogFilterDates => 'Datumsbereich';

  @override
  String get printLogAnyPrinter => 'Alle Drucker';

  @override
  String get printLogAnyUser => 'Alle Benutzer';

  @override
  String get printLogAnyStatus => 'Jeder Status';

  @override
  String get printLogNoUser => 'Kein Benutzer';

  @override
  String get printLogOrphan => 'Archiv gelöscht';

  @override
  String printLogShowing(int loaded, int total) {
    return '$loaded von $total';
  }

  @override
  String get printLogLoadMore => 'Mehr laden';

  @override
  String get printLogSort => 'Sortieren nach';

  @override
  String get printLogSortDate => 'Datum';

  @override
  String get printLogSortName => 'Name';

  @override
  String get printLogSortPrinter => 'Drucker';

  @override
  String get printLogSortUser => 'Benutzer';

  @override
  String get printLogSortStatus => 'Status';

  @override
  String get printLogSortDuration => 'Dauer';

  @override
  String get printLogSortFilament => 'Verbrauchtes Filament';

  @override
  String get printLogSortCost => 'Kosten';

  @override
  String get printLogSortEnergy => 'Energie';

  @override
  String get printLogSortDirection => 'Reihenfolge';

  @override
  String get printLogSortDescending => 'Absteigend';

  @override
  String get printLogSortAscending => 'Aufsteigend';

  @override
  String get printLogStatusCompleted => 'Abgeschlossen';

  @override
  String get printLogStatusFailed => 'Fehlgeschlagen';

  @override
  String get printLogStatusStopped => 'Angehalten';

  @override
  String get printLogStatusCancelled => 'Abgebrochen';

  @override
  String get printLogStatusSkipped => 'Übersprungen';

  @override
  String get printLogStatusAborted => 'Vorzeitig abgebrochen';

  @override
  String printLogEnergy(String value) {
    return '$value kWh';
  }

  @override
  String get printLogClassifyTitle => 'Diesen Durchlauf klassifizieren';

  @override
  String get printLogDetailStarted => 'Gestartet';

  @override
  String get printLogDetailFinished => 'Beendet';

  @override
  String get printLogDetailDuration => 'Dauer';

  @override
  String get printLogDetailFilament => 'Filament';

  @override
  String get printLogDetailCost => 'Kosten';

  @override
  String get printLogDetailEnergy => 'Energie';

  @override
  String get printLogFailureCause => 'Fehlerursache';

  @override
  String get printLogNoClassification => 'Nicht klassifiziert';

  @override
  String get printLogStatusLabel => 'Status';

  @override
  String get printLogCountsAsFailure =>
      'Wird als Fehldruck gewertet – dieser Durchlauf und seine Ursache erscheinen in der Fehleranalyse.';

  @override
  String get printLogNotCountedAsFailure =>
      'Wird nicht als Fehldruck gewertet, sodass die Ursache nicht in der Fehleranalyse erscheint.';

  @override
  String printLogStatusOneWay(String status) {
    return 'Dieser Server kann „$status“ nicht zurückschreiben. Wird er geändert, ist der ursprüngliche Status unwiderruflich verloren.';
  }

  @override
  String get printLogSave => 'Speichern';

  @override
  String get printLogSaveFailed =>
      'Klassifizierung konnte nicht gespeichert werden';

  @override
  String get printLogDelete => 'Durchlauf löschen';

  @override
  String get printLogDeleteTitle => 'Diesen Durchlauf löschen?';

  @override
  String get printLogDeleteBody =>
      'Er wird aus dem Protokoll entfernt und sein Filamentverbrauch, die Kosten sowie die Zeit werden aus der Statistik herausgerechnet. Das verknüpfte Archiv bleibt erhalten.';

  @override
  String get printLogDeleteFailed => 'Durchlauf konnte nicht gelöscht werden';

  @override
  String get printLogClear => 'Druckprotokoll leeren';

  @override
  String get printLogClearTitle => 'Gesamtes Druckprotokoll leeren?';

  @override
  String printLogClearBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Alle $count Durchläufe werden gelöscht',
      one: 'Der einzige Durchlauf im Protokoll wird gelöscht',
    );
    return '$_temp0 – aller Benutzer, nicht nur deine – und ihr Filamentverbrauch, die Kosten sowie die Zeit werden aus der Statistik entfernt. Archive und die Warteschlange bleiben unberührt. Dies kann nicht rückgängig gemacht werden.';
  }

  @override
  String get printLogClearBodyFiltered =>
      'Jeder Durchlauf im Protokoll wird gelöscht – aller Benutzer, nicht nur deine, und der aktive Filter schränkt dies nicht ein – und ihr Filamentverbrauch, die Kosten sowie die Zeit werden aus der Statistik entfernt. Archive und die Warteschlange bleiben unberührt. Dies kann nicht rückgängig gemacht werden.';

  @override
  String printLogCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Durchläufe gelöscht',
      one: '$count Durchlauf gelöscht',
    );
    return '$_temp0';
  }

  @override
  String get printLogClearFailed =>
      'Druckprotokoll konnte nicht geleert werden';

  @override
  String get failureReasonAdhesion => 'Mangelnde Druckbetthaftung';

  @override
  String get failureReasonSpaghetti => 'Spaghetti / abgelöster Druck';

  @override
  String get failureReasonLayerShift => 'Schichtversatz';

  @override
  String get failureReasonCloggedNozzle => 'Verstopfte Düse';

  @override
  String get failureReasonFilamentRunout => 'Filament aufgebraucht';

  @override
  String get failureReasonWarping => 'Warping (Verzug)';

  @override
  String get failureReasonStringing => 'Stringing (Fadenbildung)';

  @override
  String get failureReasonUnderExtrusion => 'Unterextrusion';

  @override
  String get failureReasonPowerFailure => 'Stromausfall';

  @override
  String get failureReasonUserCancelled => 'Vom Benutzer abgebrochen';

  @override
  String get failureReasonOther => 'Sonstiges';

  @override
  String get failureReasonUnknown => 'Unbekannt';

  @override
  String get appSettingsMenu => 'App-Einstellungen';

  @override
  String get appSettingsTitle => 'App-Einstellungen';

  @override
  String get appearanceTitle => 'Darstellung';

  @override
  String get appearanceAccent => 'Akzentfarbe';

  @override
  String get appearanceAccentBambuddy => 'Bambuddy-Grün';

  @override
  String get appearanceAccentSystem => 'System (Material You)';

  @override
  String get appearanceAccentBlue => 'Blau';

  @override
  String get appearanceAccentPurple => 'Lila';

  @override
  String get appearanceAccentOrange => 'Orange';

  @override
  String get appearanceAccentPink => 'Pink';

  @override
  String get appearanceAccentGraphite => 'Grafit';

  @override
  String get appearanceMode => 'Design';

  @override
  String get appearanceModeSystem => 'System';

  @override
  String get appearanceModeLight => 'Hell';

  @override
  String get appearanceModeDark => 'Dunkel';

  @override
  String get appSettingsPhone => 'Telefon';

  @override
  String get appSettingsLabelPrinter => 'Drucker';

  @override
  String get watchSettingsTitle => 'Uhr';

  @override
  String get watchThemeFromFace => 'Design vom Zifferblatt';

  @override
  String get watchThemeFromFaceDesc =>
      'Wear OS 6 oder neuer. Liefert das Zifferblatt keine Farben, übernimmt die Uhr das Design des Telefons.';

  @override
  String get watchThemeFromPhone => 'Design vom Telefon';

  @override
  String get watchThemeFromPhoneDesc =>
      'Dieselbe Akzentfarbe wie in dieser App.';

  @override
  String get appSettingsNotificationsSubtitle =>
      'Welche Ereignisse eine Benachrichtigung senden und ab welchen Schwellenwerten';

  @override
  String get collapsePrinterCardsTitle => 'Eingeklappte Druckerkarten';

  @override
  String get collapsePrinterCardsDesc =>
      'Karten zeigen beim Öffnen nur Name, Status und Druckfortschritt. Jede Karte lässt sich weiterhin ausklappen.';

  @override
  String get printerCardExpand => 'Karte ausklappen';

  @override
  String get printerCardCollapse => 'Karte einklappen';

  @override
  String get ordersTitle => 'Sammelaufträge';

  @override
  String get ordersEmpty => 'Keine Sammelaufträge mit diesem Status.';

  @override
  String get ordersFilterActive => 'Aktiv';

  @override
  String get ordersFilterCompleted => 'Abgeschlossen';

  @override
  String get ordersFilterCancelled => 'Storniert';

  @override
  String get ordersFilterAll => 'Alle';

  @override
  String get ordersStatusActive => 'Aktiv';

  @override
  String get ordersStatusCompleted => 'Abgeschlossen';

  @override
  String get ordersStatusCancelled => 'Storniert';

  @override
  String get ordersStatusUnknown => 'Unbekannter Status';

  @override
  String get ordersGroupingOnly => 'Nur Gruppierung';

  @override
  String ordersBy(String name) {
    return 'Hinzugefügt von $name';
  }

  @override
  String ordersDue(String date) {
    return 'Fällig am $date';
  }

  @override
  String ordersProgress(int completed, int total) {
    return '$completed von $total fertig';
  }

  @override
  String ordersPrinting(int count) {
    return '$count im Druck';
  }

  @override
  String ordersPending(int count) {
    return '$count wartend';
  }

  @override
  String ordersFailed(int count) {
    return '$count fehlgeschlagen';
  }

  @override
  String ordersOwed(int count) {
    return '$count noch offen';
  }

  @override
  String ordersCostSoFar(String amount) {
    return 'Bisher $amount';
  }

  @override
  String ordersStrandedNotice(int runs, int owed) {
    return '$runs von $owed offenen Drucken lassen sich nicht einreihen: Reihe ihre Platte einmal aus der Datei ein.';
  }

  @override
  String get ordersStrandedPlate => 'Platte einmal aus der Datei einreihen';

  @override
  String ordersPlateProgress(int completed, int target) {
    return '$completed von $target';
  }

  @override
  String get ordersWholeFile => 'Ganze Datei';

  @override
  String ordersDispatchRemaining(int count) {
    return 'Offene einreihen ($count)';
  }

  @override
  String get ordersDispatchPlate => 'Offene einreihen';

  @override
  String ordersDispatched(String name) {
    return 'Offene Drucke von $name eingereiht';
  }

  @override
  String get ordersCancel => 'Auftrag stornieren';

  @override
  String get ordersCancelTitle => 'Diesen Auftrag stornieren?';

  @override
  String get ordersCancelBody =>
      'Noch wartende Drucke werden storniert, und der Auftrag verlangt nicht mehr, was noch nicht gefertigt ist. Ein bereits laufender Druck läuft weiter.';

  @override
  String get ordersCancelled => 'Auftrag storniert';

  @override
  String get ordersUngroup => 'Gruppierung aufheben';

  @override
  String get ordersUngroupTitle => 'Gruppierung aufheben?';

  @override
  String get ordersUngroupBody =>
      'Die Einträge bleiben als einzelne Aufträge in der Warteschlange.';

  @override
  String get ordersUngroupOrderBody =>
      'Die Einträge bleiben als einzelne Aufträge in der Warteschlange. Sobald keiner mehr darin ist, wird der Auftrag samt Zielen und Fortschritt gelöscht; Einträge anderer Nutzer, die du nicht ändern darfst, halten ihn bestehen.';

  @override
  String ordersUngrouped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einträge gelöst',
      one: '1 Eintrag gelöst',
      zero: 'Nichts aufzulösen',
    );
    return '$_temp0';
  }

  @override
  String ordersErrStranded(String plates) {
    return 'Für $plates gibt es keinen eingereihten oder fertigen Druck mehr, von dem Einstellungen übernommen werden können. Reihe die Platte einmal aus der Datei ein und den Rest von hier.';
  }

  @override
  String get ordersErrCancelled => 'Dieser Auftrag ist storniert.';

  @override
  String get ordersErrGone => 'Dieser Auftrag existiert nicht mehr.';

  @override
  String queueInBatch(String name) {
    return 'Gruppe: $name';
  }

  @override
  String get orderEditTitle => 'Auftrag bearbeiten';

  @override
  String get orderEditSave => 'Speichern';

  @override
  String get orderEditName => 'Name';

  @override
  String get orderEditErrName => 'Der Auftrag braucht einen Namen.';

  @override
  String get orderEditDue => 'Fälligkeitsdatum';

  @override
  String get orderEditDueNone => 'Kein Fälligkeitsdatum';

  @override
  String get orderEditDueHint =>
      'Der Server kann ein Fälligkeitsdatum ändern, aber nicht entfernen.';

  @override
  String get orderEditProject => 'Projekt';

  @override
  String get orderEditProjectNone => 'Kein Projekt';

  @override
  String get orderEditProjectHint =>
      'Der Server kann einen Auftrag in ein anderes Projekt verschieben, aber nicht aus einem Projekt entfernen.';

  @override
  String get orderEditNotes => 'Notizen';

  @override
  String get orderEditTargets => 'Drucke pro Platte';

  @override
  String get orderEditTargetsHint =>
      'Ein niedrigeres Ziel storniert keine bereits eingereihten Drucke; 0 markiert eine Platte als nicht benötigt.';

  @override
  String orderEditPlateDone(int count) {
    return 'Bisher fertig: $count';
  }

  @override
  String get orderEditSaved => 'Auftrag gespeichert';

  @override
  String get orderEditErrNothingAsked =>
      'Mindestens eine Platte braucht ein Ziel über 0.';

  @override
  String get orderEditErrProject => 'Dieses Projekt existiert nicht mehr.';

  @override
  String get ordersEdit => 'Bearbeiten';

  @override
  String get ordersReopen => 'Auftrag wieder öffnen';

  @override
  String get ordersReopened => 'Auftrag wieder geöffnet';

  @override
  String get ordersGroup => 'Einträge gruppieren';

  @override
  String get ordersGroupName => 'Name der Gruppe';

  @override
  String get ordersGroupHint =>
      'Wähle mindestens zwei wartende Aufträge, die noch in keiner Gruppe sind.';

  @override
  String get ordersGroupEmpty =>
      'Nichts zu gruppieren: Weniger als zwei wartende Aufträge sind in keiner Gruppe.';

  @override
  String get ordersGroupConfirm => 'Gruppieren';

  @override
  String ordersGrouped(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Aufträge als $name gruppiert',
      one: '1 Auftrag als $name gruppiert',
    );
    return '$_temp0';
  }

  @override
  String ordersPlateDispatched(String plate, String name) {
    return 'Offene Drucke von $plate eingereiht ($name)';
  }

  @override
  String get queueEditCopies => 'Kopien';

  @override
  String get queueEditCopiesHint =>
      'Die Kopien werden als eine Gruppe eingereiht.';

  @override
  String get queueEditCopiesOrder =>
      'Daraus wird ein Sammelauftrag: Eine fehlgeschlagene Kopie lässt sich unter Sammelaufträge erneut einreihen.';

  @override
  String get ordersGroupedNone => 'Kein Auftrag ließ sich gruppieren.';

  @override
  String get orderEditTargetLess => 'Ein Druck weniger';

  @override
  String get orderEditTargetMore => 'Ein Druck mehr';

  @override
  String get queueEditOrderRefused =>
      'Der Sammelauftrag ließ sich nicht anlegen, daher wurden die Kopien als einfache Gruppe eingereiht.';

  @override
  String get inventoryQuantityLess => 'Eine Spule weniger anlegen';

  @override
  String get inventoryQuantityMore => 'Eine Spule mehr anlegen';

  @override
  String get outcomeGoodPart => 'Gutteil';

  @override
  String get outcomeRejected => 'Ausschuss';

  @override
  String get outcomeAwaiting => 'Bewertung ausstehend';

  @override
  String get outcomeNotRecorded => 'Keine Bewertung erfasst';

  @override
  String get outcomeSourceDialog => 'In der App erfasst.';

  @override
  String get outcomeSourceLink => 'Über einen Ein-Tipp-Link erfasst.';

  @override
  String get outcomeSourcePlateClear =>
      'Bei der Freigabe der Druckplatte erfasst.';

  @override
  String get outcomeSourcePrinterCard => 'Über die Druckerkarte erfasst.';

  @override
  String get outcomeSourceApi => 'Über die API erfasst.';

  @override
  String get outcomeSourceReaction => 'Über eine Reaktion im Chat erfasst.';

  @override
  String get outcomeTitle => 'Wie ist dein Druck geworden?';

  @override
  String get outcomeGood => 'Gut';

  @override
  String get outcomeReject => 'Ausschuss';

  @override
  String get outcomeLater => 'Später fragen';

  @override
  String get outcomeClear => 'Bewertung entfernen';

  @override
  String get outcomeRejectReason => 'Ausschussgrund (optional)';

  @override
  String get outcomeNoReason => 'Kein Grund';

  @override
  String get outcomeSaveReject => 'Speichern';

  @override
  String get outcomeRejectAndReprint => 'Erneut drucken';

  @override
  String get outcomeSavedGood => 'Als Gutteil markiert';

  @override
  String get outcomeSavedReject => 'Als Ausschuss markiert';

  @override
  String get outcomeCleared => 'Bewertung entfernt';

  @override
  String get outcomeUnsupported =>
      'Der Server hat die Bewertung nicht gespeichert. Aktualisiere den Server, um Druckergebnisse zu erfassen.';

  @override
  String get queueOptConfirmOutcome => 'Nach Ergebnis fragen';

  @override
  String get queueOptConfirmOutcomeDesc =>
      'Nach Abschluss fragen, ob der Druck gut geworden ist';

  @override
  String get queueSettingsOutcomeHeader => 'Druckergebnis';

  @override
  String get queueSettingsOutcomeDefaultTitle =>
      'Bei neuen Drucken nach dem Ergebnis fragen';

  @override
  String get queueSettingsOutcomeDefaultDesc =>
      'Neue Aufträge fragen standardmäßig nach ihrem Ergebnis – im Druckformular, wo jeder Auftrag das noch ändern kann, und dort, wo es kein Formular gibt, etwa beim Hinzufügen mehrerer Dateien zur Warteschlange oder bei einem Pipeline-Lauf.';

  @override
  String get queueSettingsOutcomeExternalTitle =>
      'Auch bei Drucken fragen, die nicht über Bambuddy gestartet wurden';

  @override
  String get queueSettingsOutcomeExternalDesc =>
      'Ein Druck, der am Drucker, in Bambu Studio oder in Bambu Handy gestartet und von Bambuddy archiviert wird, bekommt die Ergebnisabfrage ebenfalls.';

  @override
  String get queueSettingsOutcomePlateClearTitle =>
      'Unbeantwortete Drucke nach bestätigter freier Druckplatte als gut zählen';

  @override
  String get queueSettingsOutcomePlateClearDesc =>
      'Wenn jemand bestätigt, dass die Druckplatte frei ist – oder, wenn diese Bestätigung aus ist, sobald der nächste Auftrag aus der Warteschlange an diesen Drucker geht –, wird ein fertiger Druck, der noch auf seine Bewertung wartet, als Gutteil erfasst. Ein danach geöffneter Link aus der Benachrichtigung zeigt nur noch das gespeicherte Ergebnis.';

  @override
  String get notifEvtOutcome => 'Ergebnisabfrage';

  @override
  String get notifEvtOutcomeDesc =>
      'Wenn ein Druck mit Ergebnisabfrage fertig ist — „Gut“ oder „Ausschuss“ direkt aus der Benachrichtigung';

  @override
  String get notifEvtBilling => 'Abrechnungsprobleme';

  @override
  String get notifEvtBillingDesc =>
      'Wenn der Server einen nicht autorisierten Druck stoppt oder einen beendeten Druck nicht abrechnen kann';

  @override
  String get notifBillingKillTitle => 'Nicht autorisierter Druck gestoppt';

  @override
  String notifBillingKillBody(String printer, String filename) {
    return 'Der Abrechnungs-Notschalter hat einen nicht autorisierten Druck auf $printer gestoppt: $filename';
  }

  @override
  String get notifBillingChargeTitle => 'Abrechnung fehlgeschlagen';

  @override
  String notifBillingChargeBody(String printer, String filename) {
    return 'Die Abrechnung von $filename auf $printer ist fehlgeschlagen. Die Budgetreservierung wurde beibehalten – bitte die Server-Logs prüfen.';
  }

  @override
  String get notifBillingUnknownFile => 'unbekannte Datei';

  @override
  String outcomeNotifTitle(String name) {
    return 'Wie ist $name geworden?';
  }

  @override
  String get outcomeNotifBody =>
      'Hier antworten oder tippen, um zuerst das Abschlussfoto zu sehen.';

  @override
  String get queueOptConfirmOutcomeSticky =>
      'Dieser Druck fragt bereits nach seinem Ergebnis, und jeder erneute Druck davon ebenso';

  @override
  String get wallModeTitle => 'Wandmodus';

  @override
  String get wallModeExit => 'Wandmodus beenden';

  @override
  String get wallKeepAwakeTitle => 'Bildschirm eingeschaltet lassen';

  @override
  String get wallKeepAwakeDesc =>
      'Der Bildschirm bleibt an, solange der Wandmodus geöffnet ist. Ist die Option aus, gilt die automatische Bildschirmabschaltung des Geräts.';

  @override
  String get wallPanelFarm => 'Farm';

  @override
  String get wallPanelSettings => 'Einstellungen';

  @override
  String get wallPanelExpand => 'Seitenleiste ausklappen';

  @override
  String get wallPanelCollapse => 'Seitenleiste einklappen';

  @override
  String get wallErrorsTitle => 'Fehler';

  @override
  String get wallNoFaults => 'Keine aktiven Fehler';

  @override
  String wallQueueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count in der Warteschlange',
      one: '1 in der Warteschlange',
    );
    return '$_temp0';
  }

  @override
  String get wallLivePaused => 'Live pausiert';

  @override
  String get wallLiveCameraTitle => 'Live-Kamera';

  @override
  String get wallLiveCameraDesc =>
      'Ausgeschaltet zeigt jede Kachel nur den Druckerstatus und öffnet keinen Kamerastream.';

  @override
  String get wallPrintersTitle => 'Drucker an der Wand';

  @override
  String get wallAllHidden =>
      'Alle Drucker sind auf dieser Wand ausgeblendet — blende sie in den Einstellungen ein.';

  @override
  String get controllerTitle => 'Controller';

  @override
  String get controllerExit => 'Controller verlassen';

  @override
  String get controllerSwitchPrinter => 'Drucker wechseln';

  @override
  String get controllerTabOverview => 'Übersicht';

  @override
  String get controllerPrinterGone =>
      'Dieser Drucker ist nicht mehr auf dem Server.';

  @override
  String get controllerLiveBadge => 'LIVE';

  @override
  String get controllerPreviewBadge => 'DATEI-VORSCHAU';

  @override
  String get controllerNoPreview => 'Keine Vorschau';

  @override
  String get controllerPower => 'Strom';

  @override
  String get controllerTabHeat => 'Heizen';

  @override
  String get controllerNoChamberHeater => 'Keine Kammerheizung';

  @override
  String get controllerMoveLocked =>
      'Die Achsen sind während des Drucks gesperrt';

  @override
  String get controllerTabFilament => 'Filament';

  @override
  String get controllerTabFiles => 'Dateien';

  @override
  String get controllerTabPrints => 'Drucke';

  @override
  String controllerQueueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Aufträge',
      one: '1 Auftrag',
      zero: 'Keine Aufträge',
    );
    return '$_temp0';
  }

  @override
  String get controllerQueueEmpty => 'Für diesen Drucker wartet kein Auftrag';

  @override
  String get controllerQueueCrossModel =>
      'Dieser Auftrag hat Druckeralternativen und startet auf dem ersten freien Drucker.';

  @override
  String get controllerQueueNoStart =>
      'Dein Konto kann diesen Auftrag nicht starten.';

  @override
  String get controllerArchiveEmpty =>
      'Auf diesem Drucker wurde noch nichts gedruckt';

  @override
  String get controllerArchiveLoadingMore => 'Ältere Drucke werden geladen…';

  @override
  String get controllerFileNotSliced => 'Nicht geslict';

  @override
  String get controllerFileReasonNotSliced =>
      'Nur geslicte Dateien lassen sich drucken.';

  @override
  String controllerFileReasonModel(String model) {
    return 'Für $model geslict, das dieser Drucker nicht annimmt.';
  }

  @override
  String get controllerFilesReadOnly => 'Dieser Ordner ist schreibgeschützt.';

  @override
  String get controllerPrintTitle => 'Druck einrichten';

  @override
  String get controllerPrintNow => 'Jetzt';

  @override
  String get controllerPrintNowAction => 'Jetzt drucken';

  @override
  String controllerPrintAutoMatched(String printer) {
    return 'Automatisch zugeordnet: $printer';
  }

  @override
  String get controllerPrintManualMapping => 'Manuelle Zuordnung';

  @override
  String get controllerPrintResetMapping => 'Zurück zu Auto';

  @override
  String get controllerPrintNotLoaded => 'Nicht geladen';

  @override
  String controllerPrintUnmapped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Filamente haben keinen passenden Slot',
      one: '1 Filament hat keinen passenden Slot',
    );
    return '$_temp0';
  }

  @override
  String get controllerPrintBusy =>
      'Der Drucker ist belegt. Der Auftrag startet, sobald er frei ist.';

  @override
  String get controllerPrintOffline =>
      'Der Drucker ist offline. Der Auftrag wartet, bis er zurück ist.';

  @override
  String get controllerPrintJob => 'Auftrag';

  @override
  String get controllerPrintOptions => 'Optionen';

  @override
  String get controllerPrintMore => 'Mehr';

  @override
  String get controllerPrintMoreTitle => 'Weitere Optionen';

  @override
  String controllerPrintCostCenter(String name) {
    return 'Kostenstelle: $name';
  }

  @override
  String get controllerPrintNoCostCenter => 'Keine Kostenstelle zum Drucken';

  @override
  String get controllerPrintCostCentersRefused =>
      'Dieser Login sieht keine Kostenstellen';

  @override
  String get controllerPrintChamber => 'Kammerziel';

  @override
  String controllerPrintWrongModel(String model, String printer) {
    return 'Für $model geslict; dieser Drucker ist ein $printer.';
  }

  @override
  String get controllerExtruder => 'Extruder';

  @override
  String get controllerEditSlot => 'Slot bearbeiten';

  @override
  String get controllerTouchToWake => 'Zum Aufwecken berühren';

  @override
  String get controllerPrintPaused => 'Druck pausiert';

  @override
  String get controllerTabSettings => 'Einstellungen';

  @override
  String get controllerSaverTitle => 'Bildschirmschoner';

  @override
  String get controllerSaverAfter => 'Startet nach';

  @override
  String get controllerSaverNever => 'Nie';

  @override
  String get controllerSaverNeverTitle => 'Bildschirm nie abdunkeln?';

  @override
  String get controllerSaverNeverBody =>
      'Ein Bild, das sich nie bewegt, kann sich in den Bildschirm einbrennen, vor allem bei OLED. Schalte den Bildschirmschoner nur aus, wenn du dieses Risiko in Kauf nimmst.';

  @override
  String get controllerSaverNeverConfirm => 'Ausschalten';

  @override
  String get controllerSaverBrightness => 'Helligkeit';

  @override
  String get controllerSaverBrightnessHint =>
      'Bildschirmhelligkeit, solange der Bildschirmschoner läuft';

  @override
  String get controllerWakeOnWarnings => 'Bei Warnungen aufwecken';

  @override
  String get controllerWakeOnWarningsHint =>
      'Fehler, die den Druck pausieren, wecken ihn immer.';

  @override
  String get controllerSaverPreview => 'Vorschau';

  @override
  String get controllerDisplayTitle => 'Anzeige';

  @override
  String get controllerKeepAwakeHint =>
      'Das Handy schaltet den Bildschirm nicht selbst aus. Der Bildschirmschoner läuft weiter.';

  @override
  String get controllerLiveCameraHint =>
      'Aus zeigt die Vorschau aus der Datei.';

  @override
  String get controllerKeepAwake => 'Bildschirm immer an';

  @override
  String get controllerSaverNeedsAwake =>
      'Ohne diese Option ist der Bildschirmschoner aus.';

  @override
  String get inventorySuppliersTitle => 'Lieferanten';

  @override
  String get inventorySuppliersHint =>
      'Lieferanten sind die Shops, in denen du Filament kaufst – nicht die Marke, die es hergestellt hat. Du weist sie im Formular der Spule zu; ein Lieferant, der noch einer Spule zugewiesen ist, lässt sich nicht löschen.';

  @override
  String get inventorySuppliersEmpty => 'Noch keine Lieferanten';

  @override
  String get inventorySuppliersLoadFailed =>
      'Lieferanten konnten nicht geladen werden';

  @override
  String get inventorySupplierAdd => 'Hinzufügen';

  @override
  String get inventorySupplierNew => 'Neuer Lieferant';

  @override
  String get inventorySupplierEdit => 'Lieferant bearbeiten';

  @override
  String get inventorySupplierFieldName => 'Name';

  @override
  String get inventorySupplierFieldWebsite => 'Website';

  @override
  String get inventorySupplierFieldCustomerNumber => 'Deine Kundennummer';

  @override
  String inventorySupplierCustomerNumberValue(String number) {
    return 'Kundennr. $number';
  }

  @override
  String get inventorySupplierNameSeparator =>
      'Der Name darf kein Semikolon enthalten';

  @override
  String get inventorySupplierNameTaken =>
      'Ein Lieferant mit diesem Namen existiert bereits';

  @override
  String get inventorySupplierSaved => 'Lieferant gespeichert';

  @override
  String get inventorySupplierDeleted => 'Lieferant gelöscht';

  @override
  String inventorySupplierDeleteTitle(String name) {
    return '$name löschen?';
  }

  @override
  String get inventorySupplierDeleteBody =>
      'Er wird aus der Lieferantenliste entfernt.';

  @override
  String inventorySupplierInUse(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Spulen zugewiesen – entferne ihn zuerst dort',
      one: 'Einer Spule zugewiesen – entferne ihn zuerst dort',
    );
    return '$_temp0';
  }

  @override
  String get inventorySupplierInUseUnknown =>
      'Noch einer Spule zugewiesen – entferne ihn zuerst dort';

  @override
  String get inventorySupplierBoughtHere => 'Hier gekauft';

  @override
  String inventorySupplierArticleValue(String number) {
    return 'Art.-Nr. $number';
  }

  @override
  String inventorySupplierQuotedPrice(String price) {
    return 'Angebot $price/kg';
  }

  @override
  String get inventorySupplierLinksHint =>
      'Wo es dieses Produkt zu kaufen gibt. Markiere den Shop, in dem du diese Spule gekauft hast.';

  @override
  String get inventoryBulkSupplierLinksHint =>
      'Lieferanten werden jeder ausgewählten Spule hinzugefügt, vorhandene bleiben erhalten. „Hier gekauft“ ersetzt den Shop, in dem sie gekauft wurde.';

  @override
  String get inventorySupplierAssign => 'Lieferant hinzufügen';

  @override
  String get inventorySupplierUnassign => 'Von dieser Spule entfernen';

  @override
  String get inventorySupplierFieldArticle => 'Artikelnr.';

  @override
  String get inventorySupplierFieldQuotedPrice => 'Angebotspreis/kg';

  @override
  String get inventorySupplierNoneLeft =>
      'Alle Lieferanten sind dieser Spule schon zugewiesen';

  @override
  String get statsBySupplier => 'Nach Lieferant';

  @override
  String get statsBySupplierHint =>
      'Verbrauch aus Spulen, die bei einem Lieferanten gekauft wurden, und was er gekostet hat. Der Bestand zählt aktive Spulen und ignoriert den Zeitraum.';

  @override
  String get statsBySupplierFailed =>
      'Lieferantendaten konnten nicht geladen werden';

  @override
  String get statsByMaterialNumber => 'Nach Materialnummer';

  @override
  String get statsByMaterialNumberHint =>
      'Verbrauch aus Spulen mit derselben Materialnummer und was er gekostet hat. Der Bestand zählt aktive Spulen und ignoriert den Zeitraum.';

  @override
  String get statsByMaterialNumberFailed =>
      'Daten zu Materialnummern konnten nicht geladen werden';

  @override
  String statsSupplierDetail(String spools, String remaining, String cost) {
    return '$spools · $remaining auf Lager · Kosten $cost';
  }

  @override
  String get inventoryDetailSlot => 'Slot';

  @override
  String get inventoryDetailNotLoaded => 'Nicht geladen';

  @override
  String get inventoryDetailConsumedSinceReset =>
      'Seit Zurücksetzen verbraucht';

  @override
  String get inventoryLastDried => 'Zuletzt getrocknet';

  @override
  String get inventoryLastDriedNow => 'Jetzt';

  @override
  String get inventoryLastDriedHelp =>
      'Wird nach einer AMS-Trocknung eingetragen. Für eine anderswo getrocknete Spule von Hand setzen.';

  @override
  String inventorySupplierArchivedCount(int count) {
    return '$count archiviert';
  }

  @override
  String get timeJustNow => 'Gerade eben';

  @override
  String get timeNow => 'Jetzt';

  @override
  String timeMinutesAgo(int count) {
    return 'vor $count Min.';
  }

  @override
  String timeInMinutes(int count) {
    return 'in $count Min.';
  }

  @override
  String timeHoursAgo(int count) {
    return 'vor $count Std.';
  }

  @override
  String timeInHours(int count) {
    return 'in $count Std.';
  }

  @override
  String timeDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'vor $count Tagen',
      one: 'vor 1 Tag',
    );
    return '$_temp0';
  }

  @override
  String timeInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count Tagen',
      one: 'in 1 Tag',
    );
    return '$_temp0';
  }

  @override
  String get queueHistory => 'Verlauf';

  @override
  String queueItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Elemente',
      one: '1 Element',
    );
    return '$_temp0';
  }

  @override
  String get queueHistoryEmpty =>
      'Noch kein Verlauf. Abgeschlossene, abgebrochene und fehlgeschlagene Drucke erscheinen hier.';

  @override
  String get queueHistoryShowMore => 'Mehr anzeigen';

  @override
  String queueHistoryShowing(int shown, int total) {
    return '$shown von $total werden angezeigt';
  }

  @override
  String get queueHistorySort => 'Sortierung';

  @override
  String get queueHistorySortDate => 'Nach Datum';

  @override
  String get queueHistorySortName => 'Nach Name';

  @override
  String get queueHistorySortPrinter => 'Nach Drucker';

  @override
  String get queueHistoryNewestFirst => 'Neueste zuerst';

  @override
  String get queueHistoryOldestFirst => 'Älteste zuerst';

  @override
  String get queueHistoryClear => 'Verlauf löschen';

  @override
  String get queueHistoryClearTitle => 'Verlauf löschen?';

  @override
  String queueHistoryClearMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Alle $count Elemente aus dem Verlauf entfernen?',
      one: '1 Element aus dem Verlauf entfernen?',
    );
    return '$_temp0';
  }

  @override
  String queueHistoryCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Verlaufselemente gelöscht.',
      one: '1 Verlaufselement gelöscht.',
    );
    return '$_temp0';
  }

  @override
  String queueHistoryKeptForOrders(int kept) {
    return '$kept behalten, die Stapelaufträge noch brauchen.';
  }

  @override
  String get queueHistoryClearFailed =>
      'Der Verlauf konnte nicht gelöscht werden.';

  @override
  String get queueHistoryNoClear =>
      'Du hast keine Berechtigung, den gesamten Verlauf zu löschen';

  @override
  String get queueHistoryRequeue => 'Erneut einreihen';

  @override
  String get queueHistoryNoRequeue =>
      'Du hast keine Berechtigung, Elemente erneut einzureihen';

  @override
  String get queueHistoryRemove => 'Entfernen';

  @override
  String get queueHistoryNoRemove =>
      'Du hast keine Berechtigung, dieses Element zu entfernen';

  @override
  String get queueHistoryRemoveTitle => 'Aus dem Verlauf entfernen?';

  @override
  String queueHistoryRemoveMessage(String name) {
    return '„$name“ aus dem Warteschlangenverlauf entfernen?';
  }

  @override
  String queueHistoryAddedBy(String name) {
    return 'Hinzugefügt von $name';
  }

  @override
  String get queueHistoryBatch => 'Stapel';

  @override
  String get queueHistoryRemoved => 'Warteschlangenelement entfernt';

  @override
  String get queueHistoryKeptForOrder =>
      'Abgebrochen statt entfernt: Nur aus diesem Durchlauf kann der Stapelauftrag diese Platte erneut einreihen';

  @override
  String get queueBillingUseWeb =>
      'Auf diesem Server ist die Abrechnung aktiv, daher braucht jeder Druckauftrag eine Kostenstelle, die diese Aktion nicht setzen kann. Öffne den Auftrag in der App, um eine auszuwählen, oder nutze Bambuddy im Browser.';

  @override
  String get financeMenu => 'Finanzen';

  @override
  String get financeTitle => 'Finanzen';

  @override
  String get financeBalance => 'Persönlicher Kontostand';

  @override
  String get financeMyCostCenters => 'Meine Kostenstellen';

  @override
  String get financeNoCostCenters => 'Keine Kostenstellen gefunden.';

  @override
  String financeAccountBalance(String amount) {
    return 'Kontostand: $amount';
  }

  @override
  String get financeUnlimited => 'Unbegrenzt';

  @override
  String get financeBudgetMonthly => 'Monatsbudget';

  @override
  String get financeBudgetTotal => 'Gesamtbudget';

  @override
  String get financeBudgetNone => 'Kein Budget';

  @override
  String get financeRecentTransactions => 'Letzte Transaktionen';

  @override
  String get financeType => 'Typ';

  @override
  String get financeAllTypes => 'Alle Typen';

  @override
  String get financeCostCenter => 'Kostenstelle';

  @override
  String get financeAllCostCenters => 'Alle Kostenstellen';

  @override
  String get financeTypePrintCharge => 'Druckkosten';

  @override
  String get financeTypeDeposit => 'Einzahlung';

  @override
  String get financeTypeWithdraw => 'Auszahlung';

  @override
  String get financeTypeAdjustment => 'Korrektur';

  @override
  String get financeNoTransactions => 'Keine Transaktionen vorhanden.';

  @override
  String get financeNoTransactionsForFilter =>
      'Keine Transaktion entspricht den gewählten Filtern.';

  @override
  String financeBalanceAfter(String amount) {
    return 'Saldo danach: $amount';
  }

  @override
  String get financePartialAborted => 'Abgebrochen';

  @override
  String get financePartialFailed => 'Fehlgeschlagen';

  @override
  String get financePartialCancelled => 'Storniert';

  @override
  String get financeLoadMore => 'Mehr laden';

  @override
  String financeShowing(int shown, int total) {
    return '$shown von $total';
  }

  @override
  String get financeLoadFailed =>
      'Die Finanzdaten konnten nicht geladen werden.';

  @override
  String get financeAddCharge => 'Belastung hinzufügen';

  @override
  String get financeButtonNewCenter => 'Neue Kostenstelle';

  @override
  String get financeButtonWallet => 'Guthaben';

  @override
  String get financeButtonManualPrint => 'Manueller Druck';

  @override
  String get financeAddManualPrint => 'Manuellen Druck hinzufügen';

  @override
  String get financeAddMember => 'Mitglied hinzufügen';

  @override
  String get financeAdjustWallet => 'Guthaben anpassen';

  @override
  String get financeAdminView => 'Admin-Ansicht';

  @override
  String get financeAmount => 'Betrag';

  @override
  String get financeAmountInvalid => 'Der Betrag muss eine gültige Zahl sein';

  @override
  String get financeAmountPositive => 'Der Betrag muss größer als null sein';

  @override
  String get financeApplyAdjustment => 'Anpassung anwenden';

  @override
  String get financeBudgetType => 'Budgetart';

  @override
  String get financeCanPrint => 'Darf drucken';

  @override
  String financeConfirmDeleteCostCenter(String name) {
    return 'Kostenstelle „$name“ löschen?';
  }

  @override
  String get financeCostCenterCreated => 'Kostenstelle erstellt';

  @override
  String get financeCostCenterDeleted => 'Kostenstelle gelöscht';

  @override
  String get financeCostCenterName => 'Name';

  @override
  String get financeCostCenterNameRequired =>
      'Der Name der Kostenstelle ist erforderlich';

  @override
  String get financeCostCenterRequired => 'Bitte eine Kostenstelle auswählen';

  @override
  String get financeCostCenters => 'Kostenstellen';

  @override
  String get financeCostCenterUpdated => 'Kostenstelle aktualisiert';

  @override
  String get financeCreate => 'Erstellen';

  @override
  String get financeCreateCostCenter => 'Kostenstelle erstellen';

  @override
  String get financeDelete => 'Löschen';

  @override
  String get financeDeleteBlockedReservations =>
      'Diese Kostenstelle kann nicht gelöscht werden, solange Aufträge in der Warteschlange einen Teil ihres Budgets reservieren.';

  @override
  String get financeDeleteBlockedTransactions =>
      'Diese Kostenstelle kann nicht gelöscht werden, solange Transaktionen darauf verweisen.';

  @override
  String get financeDeleteCostCenter => 'Kostenstelle löschen';

  @override
  String get financeDeleteTransaction => 'Transaktion löschen';

  @override
  String get financeDeleteTransactionConfirm =>
      'Diese Transaktion löschen? Die Salden werden automatisch neu berechnet.';

  @override
  String get financeRebuildLedger => 'Wallet-Kontobuch neu aufbauen';

  @override
  String get financeRebuildLedgerConfirm =>
      'Dadurch werden die laufenden Salden im Wallet-Kontobuch neu berechnet, um historische Werte zu reparieren. Führe das nur aus, wenn du weißt, was du tust.';

  @override
  String get financeRebuildLedgerRun => 'Ausführen';

  @override
  String get financeLedgerRebuilt => 'Wallet-Kontobuch neu aufgebaut';

  @override
  String get financeDepositDone => 'Einzahlung erfolgreich';

  @override
  String get financeDescription => 'Beschreibung (optional)';

  @override
  String get financeEdit => 'Bearbeiten';

  @override
  String get financeEditCostCenter => 'Kostenstelle bearbeiten';

  @override
  String get financeEditTransaction => 'Transaktion bearbeiten';

  @override
  String get financeManageMembers => 'Mitglieder der Kostenstelle verwalten';

  @override
  String get financeManualPrintDone =>
      'Manuelle Druckbelastung hinzugefügt und Buch neu berechnet';

  @override
  String get financeMemberCanPrint => 'Mitglied darf drucken';

  @override
  String get financeMemberCanPrintHint =>
      'Ohne das sieht das Mitglied die Kostenstelle, kann aber keine Drucke darauf buchen.';

  @override
  String get financeMemberRemoved => 'Mitglied entfernt';

  @override
  String get financeMembers => 'Mitglieder';

  @override
  String get financeMemberSaved => 'Mitglied gespeichert';

  @override
  String get financeNoCostCenter => 'Keine Kostenstelle';

  @override
  String get financeNoEligibleUsers => 'Keine geeigneten Benutzer verfügbar';

  @override
  String get financeNoMembers => 'Keine Mitglieder zugewiesen.';

  @override
  String get financePersonalView => 'Persönliche Ansicht';

  @override
  String get financePrivateBudgetOnly =>
      'Eine persönliche Kostenstelle behält ihren Namen; nur das Budget lässt sich ändern. Mit 0 wird das Drucken gesperrt.';

  @override
  String get financeRemoveMember => 'Mitglied entfernen';

  @override
  String get financeSave => 'Speichern';

  @override
  String get financeNoUser => 'Kein Benutzer';

  @override
  String get financeDeletedUser => 'Gelöschter Benutzer';

  @override
  String get financeShared => 'Geteilt';

  @override
  String get financeTransactionDeleted => 'Transaktion gelöscht';

  @override
  String get financeTransactionEdited =>
      'Transaktion aktualisiert und Buch neu berechnet';

  @override
  String get financeTransactions => 'Transaktionen';

  @override
  String get financeUser => 'Benutzer';

  @override
  String get financeUserRequired => 'Bitte einen Benutzer auswählen';

  @override
  String financeUserWithId(int id) {
    return 'Benutzer Nr. $id';
  }

  @override
  String get financeWithdrawDone => 'Auszahlung erfolgreich';

  @override
  String get queueBillingCostCentersRefused =>
      'Auf diesem Server ist die Abrechnung aktiv, daher braucht jeder Druckauftrag eine Kostenstelle, doch dieses Konto kann seine Kostenstellen in der App nicht abrufen. Reihe diesen Auftrag in Bambuddy im Browser ein, bearbeite und starte ihn dort.';

  @override
  String get queueBillingNoCostCenter =>
      'Keine aktive Kostenstelle steht zum Drucken zur Verfügung. Bitte einen Administrator, dir Druckzugriff zu geben.';

  @override
  String get queueCostCenterTitle => 'Kostenstelle';

  @override
  String queueCostCenterPersonal(String name) {
    return '$name (persönlich)';
  }

  @override
  String get queueCostCenterUnlimited =>
      'Unbegrenzt – es ist kein Budget festgelegt.';

  @override
  String get queueCostCenterLoadFailed =>
      'Die Kostenstellen konnten nicht geladen werden.';

  @override
  String queueEstimatedCost(String amount) {
    return 'Geschätzte Kosten: $amount';
  }

  @override
  String get queueCostNotAvailable => 'k. A.';

  @override
  String queueEstimatedCostForCopies(String amount) {
    return 'gesamt: $amount';
  }

  @override
  String get queueInsufficientBudget =>
      'Das Budget dieser Kostenstelle ist überschritten.';

  @override
  String get queueBillingEstimateRequired =>
      'Der Server konnte die Kosten dieses Auftrags nicht berechnen, weil die Datei keinen Filamentverbrauch angibt – eine Kostenstelle braucht ihn.';

  @override
  String get queueBillingCostCenterInactive =>
      'Diese Kostenstelle ist nicht mehr aktiv. Wähle eine andere.';

  @override
  String get queueBillingCostCenterNoAccess =>
      'Du darfst mit dieser Kostenstelle nicht drucken. Wähle eine andere.';

  @override
  String get queueBillingBudgetExceeded =>
      'Dieser Auftrag kostet mehr als das verbleibende Budget dieser Kostenstelle.';

  @override
  String get labelPrinterTitle => 'Etikettendrucker';

  @override
  String get labelPrinterIntro =>
      'Ein eigener Druckserver für Brother-QL-Etikettendrucker. Spulenetiketten gehen direkt dorthin, am System-Druckdialog vorbei.';

  @override
  String get labelPrinterNotSet => 'Kein Etikettendrucker gewählt';

  @override
  String labelPrinterReady(String model, String label) {
    return '$model · $label-Etiketten';
  }

  @override
  String get labelPrinterPrinterOff =>
      'Server antwortet, aber der Drucker ist nicht verbunden';

  @override
  String get labelPrinterOffline => 'Keine Antwort';

  @override
  String labelPrinterWrongStock(String label) {
    return 'Geladen sind $label-Etiketten, Spulenetiketten brauchen 62 × 29 mm';
  }

  @override
  String get labelPrinterSearch => 'Im Netzwerk suchen';

  @override
  String get labelPrinterSearching => 'Suche läuft …';

  @override
  String get labelPrinterNoneFound =>
      'Nichts gefunden. Prüfe, ob das Handy im selben WLAN ist, oder gib unten die Adresse ein.';

  @override
  String get labelPrinterDiscoveryFailed =>
      'Die Netzwerksuche ist auf diesem Gerät nicht verfügbar';

  @override
  String get labelPrinterAddress => 'Serveradresse';

  @override
  String get labelPrinterSave => 'Speichern';

  @override
  String get labelPrinterRemove => 'Entfernen';

  @override
  String get labelPrinterNotAServer =>
      'Unter dieser Adresse antwortet kein Etikettendruckserver';

  @override
  String get labelPrinterVlanNote =>
      'Die Suche kommt nicht über VLANs oder ein Gast-WLAN hinaus; gib dort die Adresse von Hand ein.';

  @override
  String get labelPrinterPrintOn => 'Auf dem Etikettendrucker drucken';

  @override
  String get labelPrinterSent => 'An den Etikettendrucker gesendet';

  @override
  String get labelPrinterFailed =>
      'Der Etikettendrucker hat den Auftrag nicht angenommen';

  @override
  String get labelPrinterUnreachable => 'Der Etikettendrucker antwortet nicht';

  @override
  String labelPrinterRefused(String detail) {
    return 'Der Etikettendrucker hat den Auftrag abgelehnt: $detail';
  }

  @override
  String get labelPrinterSetUp => 'Etikettendrucker einrichten';

  @override
  String get labelPrinterSetUpHint =>
      'Diese Etiketten über einen Brother-QL-Druckserver in deinem Netzwerk drucken';

  @override
  String get labelOptionsTitle => 'Druckoptionen';

  @override
  String get labelFieldsTitle => 'Auf das Etikett drucken';

  @override
  String get labelFieldsReset => 'Auf Standard zurücksetzen';

  @override
  String get labelFieldBrand => 'Marke';

  @override
  String get labelFieldMaterial => 'Material und Untertyp';

  @override
  String get labelFieldHex => 'Farbcode';

  @override
  String get labelFieldName => 'Farb- oder Filamentname';

  @override
  String get labelFieldLocation => 'Lagerort';

  @override
  String get labelFieldMaterialNumber => 'Materialnummer';

  @override
  String get labelFieldTemps => 'Düsentemperatur';

  @override
  String get labelFieldWeight => 'Nettogewicht';

  @override
  String get labelFieldNote => 'Notiz';

  @override
  String get labelFieldAdded => 'Hinzugefügt am';

  @override
  String get labelFieldQr => 'QR-Code';

  @override
  String get labelFieldSpoolId => 'Spulen-ID';

  @override
  String get labelFormatTitle => 'Ausgabe';

  @override
  String get labelFormatPngHint =>
      'Passe die Auflösung an deinen Drucker an. Mehrere Etiketten kommen als ZIP.';

  @override
  String get labelDpiTitle => 'Auflösung';

  @override
  String get labelSendToTitle => 'Senden an';

  @override
  String get labelSendSystem => 'Druckdialog';

  @override
  String get labelSendShare => 'Teilen';

  @override
  String get labelSendSave => 'In Datei speichern';

  @override
  String get labelSendPrinter => 'Etikettendrucker';

  @override
  String get labelPrinterCopies => 'Kopien';

  @override
  String get labelPrinterCutAtEnd => 'Nach dem letzten Etikett schneiden';

  @override
  String get labelPrinterCutEvery => 'Etiketten zwischen Schnitten';

  @override
  String get labelPrinterCutEveryHint =>
      '0 bedeutet kein Schnitt zwischen den Etiketten.';

  @override
  String get labelCutEveryLess => 'Ein Etikett weniger zwischen den Schnitten';

  @override
  String get labelCutEveryMore => 'Ein Etikett mehr zwischen den Schnitten';

  @override
  String get labelSaved => 'Etiketten gespeichert';

  @override
  String get printerLocationsMenu => 'Druckerstandorte';

  @override
  String printerLocationsSubtitle(int grouped, int ungrouped) {
    return 'An einem Standort: $grouped, ohne Standort: $ungrouped';
  }

  @override
  String get printerLocationsSearch => 'Standorte suchen';

  @override
  String get printerLocationsHideEmpty => 'Leere ausblenden';

  @override
  String get printerLocationsSortNameAsc => 'Name A→Z';

  @override
  String get printerLocationsSortNameDesc => 'Name Z→A';

  @override
  String get printerLocationsSortCountAsc => 'Wenigste Drucker';

  @override
  String get printerLocationsSortCountDesc => 'Meiste Drucker';

  @override
  String get printerLocationsSort => 'Sortieren';

  @override
  String get printerLocationsSelect => 'Auswählen';

  @override
  String get printerLocationsDone => 'Fertig';

  @override
  String get printerLocationsNew => 'Neuer Standort';

  @override
  String get printerLocationsCreateTitle => 'Standort erstellen';

  @override
  String get printerLocationsEditTitle => 'Standort bearbeiten';

  @override
  String get printerLocationsCreate => 'Erstellen';

  @override
  String get printerLocationsSave => 'Speichern';

  @override
  String get printerLocationsFieldName => 'Name des Standorts';

  @override
  String get printerLocationsFieldIcon => 'Symbol';

  @override
  String get printerLocationsFieldColor => 'Farbe';

  @override
  String get printerLocationsNoColor => 'Keine Farbe';

  @override
  String get printerLocationsEmpty => 'Noch keine Druckerstandorte';

  @override
  String get printerLocationsNoResults => 'Kein Standort passt zur Suche';

  @override
  String printerLocationsPrinterCount(int count) {
    return 'Drucker: $count';
  }

  @override
  String get printerLocationsNoPrinters => 'Keine Drucker an diesem Standort';

  @override
  String get printerLocationsSelectPrinter => 'Drucker auswählen';

  @override
  String get printerLocationsMove => 'An einen anderen Standort verschieben';

  @override
  String get printerLocationsMoveButton => 'Verschieben';

  @override
  String get printerLocationsRemoveFromLocation => 'Vom Standort entfernen';

  @override
  String printerLocationsUngrouped(int count) {
    return 'Drucker ohne Standort: $count';
  }

  @override
  String get printerLocationsSelectAll => 'Alle auswählen';

  @override
  String get printerLocationsDeselectAll => 'Auswahl aufheben';

  @override
  String printerLocationsSelected(int count) {
    return 'Ausgewählt: $count';
  }

  @override
  String get printerLocationsDeleteSelected => 'Ausgewählte löschen';

  @override
  String get printerLocationsMoveTitle => 'Drucker verschieben';

  @override
  String printerLocationsMoveTitleMany(int count) {
    return 'Drucker verschieben ($count)';
  }

  @override
  String get printerLocationsTargetHint => 'Standort auswählen';

  @override
  String get printerLocationsNoLocation => 'Kein Standort';

  @override
  String get printerLocationsDeleteTitle => 'Standort löschen';

  @override
  String printerLocationsDeleteTitleMany(int count) {
    return 'Standorte löschen ($count)';
  }

  @override
  String printerLocationsDeleteMessage(String names, int count) {
    return '$names löschen? Drucker ohne Standort danach: $count.';
  }

  @override
  String get printerLocationsCreated => 'Standort erstellt';

  @override
  String get printerLocationsSaved => 'Standort gespeichert';

  @override
  String printerLocationsDeleted(int count) {
    return 'Gelöschte Standorte: $count';
  }

  @override
  String printerLocationsMoved(int count) {
    return 'Verschobene Drucker: $count';
  }

  @override
  String get printerLocationsNameTaken =>
      'Ein Standort mit diesem Namen existiert bereits';

  @override
  String get printerLocationsReadOnly =>
      'Standorte kann nur ein Benutzerkonto ändern — ein API-Schlüssel darf sie nur lesen.';

  @override
  String get dashboardSortTitle => 'Sortieren nach';

  @override
  String get dashboardSortName => 'Name';

  @override
  String get dashboardSortModel => 'Modell';

  @override
  String get dashboardSortLocation => 'Standort';

  @override
  String get dashboardSortEta => 'Restzeit';

  @override
  String get dashboardSortAscending => 'Aufsteigend';

  @override
  String get dashboardSortDescending => 'Absteigend';

  @override
  String get dashboardLocationAll => 'Alle Standorte';

  @override
  String get dashboardGroupUngrouped => 'Ohne Standort';

  @override
  String get dashboardGroupUnknownModel => 'Unbekanntes Modell';

  @override
  String get announcementsTitle => 'Ankündigungen';

  @override
  String announcementsUnread(int count) {
    return 'Ungelesene Ankündigungen: $count';
  }

  @override
  String get announcementsEmpty => 'Derzeit keine Ankündigungen.';

  @override
  String get linkedAppsTitle => 'Verknüpfte Apps';

  @override
  String get linkedAppsEmpty => 'Keine verknüpften Apps.';

  @override
  String announcementsEarlier(int count) {
    return 'Frühere ($count)';
  }

  @override
  String get announcementsNew => 'Neu';

  @override
  String get announcementsReadMore => 'Mehr erfahren';

  @override
  String get announcementsSource =>
      'Bambuddy-Einträge stammen von den Entwicklern und werden über GitHub bereitgestellt.';

  @override
  String get announcementLevelInfo => 'Hinweis';

  @override
  String get announcementLevelImportant => 'Wichtig';

  @override
  String get announcementLevelCritical => 'Kritisch';

  @override
  String get announcementsMarkAllRead => 'Alle als gelesen markieren';

  @override
  String archiveRunCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Durchläufe',
      one: '1 Durchlauf',
    );
    return '$_temp0';
  }

  @override
  String archiveLayerCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Schichten',
      one: '1 Schicht',
    );
    return '$_temp0';
  }

  @override
  String archiveObjectCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Objekte',
      one: '1 Objekt',
    );
    return '$_temp0';
  }

  @override
  String get archivePrintCost => 'Druckkosten';

  @override
  String archiveSlicedFor(String model) {
    return 'Gesliced für $model';
  }

  @override
  String archiveTimeDetail(String estimated, String actual) {
    return 'Geschätzt $estimated, tatsächlich $actual';
  }

  @override
  String get archiveOpenLink => 'Link';

  @override
  String archiveSlot(int slot) {
    return 'Slot $slot';
  }

  @override
  String get tourDemoNote =>
      'Demodaten: Nichts, was du hier tust, erreicht deine Drucker.';

  @override
  String get tourSkip => 'Tour überspringen';

  @override
  String get tourNext => 'Weiter';

  @override
  String get tourFinish => 'Fertig';

  @override
  String tourStepCounter(int current, int total) {
    return 'Schritt $current von $total';
  }

  @override
  String get tourStepTabs =>
      'In der Leiste unten liegen die Hauptbereiche: Warteschlange, Archiv, Wartung und Filamente. Öffne jeden davon.';

  @override
  String get tourStepDrawer =>
      'Öffne das Menü. Dort liegen die übrigen Bereiche: Dateimanager, Statistiken, Projekte, Modellquellen und die Einstellungen.';

  @override
  String get tourStepEditPrinter =>
      'Halte den Namen eines Druckers gedrückt, um den Drucker zu bearbeiten.';

  @override
  String get tourStepReorder =>
      'Greife den Griff und ziehe den Auftrag, um die Druckreihenfolge zu ändern.';

  @override
  String get tourStepSwipe =>
      'Wische einen Auftrag nach links, um ihn aus der Warteschlange zu entfernen.';

  @override
  String get tourStepSelect =>
      'Halte einen Druck gedrückt, um mehrere auf einmal auszuwählen. Im Dateimanager und bei den Filamenten geht das genauso.';

  @override
  String get tourStepWall =>
      'Der Wandmodus zeigt die ganze Farm auf einem Bildschirm, etwa auf einem Tablet neben den Druckern. Du öffnest ihn über dieses Menü.';

  @override
  String get tourStepStats =>
      'Die Statistiken zeigen Filamentverbrauch, Kosten und wie viele Drucke gelingen. Tippe auf Statistiken, um sie zu öffnen.';

  @override
  String get tourStepDone =>
      'Das ist alles. Alle Gesten findest du unter App-Einstellungen → Tipps, dort kannst du diese Tour auch erneut starten.';

  @override
  String get tipsTitle => 'Tipps';

  @override
  String get tipsSubtitle => 'Versteckte Gesten und die Tour';

  @override
  String get tipsRunTour => 'Tour starten';

  @override
  String get tipsEditPrinterTitle => 'Drucker bearbeiten';

  @override
  String get tipsEditPrinterBody =>
      'Halte den Namen des Druckers auf seiner Karte gedrückt.';

  @override
  String get tipsReorderTitle => 'Druckreihenfolge';

  @override
  String get tipsReorderBody =>
      'Ziehe in der Warteschlange einen Auftrag am Griff links.';

  @override
  String get tipsSwipeTitle => 'Entfernen';

  @override
  String get tipsSwipeBody =>
      'Wische einen Auftrag in der Warteschlange oder einen Druck im Archiv nach links.';

  @override
  String get tipsSelectTitle => 'Mehrere auswählen';

  @override
  String get tipsSelectBody =>
      'Halte einen Eintrag im Archiv, im Dateimanager oder bei den Filamenten gedrückt.';

  @override
  String get tipsZoomTitle => 'Objekte überspringen';

  @override
  String get tipsZoomBody =>
      'Zieh mit zwei Fingern auf, um die Platte zu vergrößern; tippe doppelt, um wieder herauszuzoomen.';

  @override
  String get tipsTrimTitle => 'Zeitraffer kürzen';

  @override
  String get tipsTrimBody =>
      'Ziehe die Griffe auf dem Filmstreifen; tippe oder ziehe an einer anderen Stelle, um den Abspielkopf zu bewegen.';

  @override
  String get tipsWallTitle => 'Wandmodus';

  @override
  String get tipsWallBody =>
      'Öffne auf dem Bildschirm Drucker das Menü ⋮ und wähle Wandmodus.';

  @override
  String get archiveRunsTitle => 'Drucke';

  @override
  String get archiveRunsEmpty => 'Diese Datei wurde noch nicht gedruckt.';

  @override
  String archiveRunsBeforeLog(String status) {
    return 'Gedruckt, bevor Bambuddy jeden Druck einzeln protokolliert hat: $status.';
  }

  @override
  String get archiveRunsPlateEmpty =>
      'Diese Druckplatte wurde noch nicht gedruckt.';

  @override
  String get archiveRunsAllPlates => 'Alle Druckplatten';

  @override
  String archiveRunPlate(int plate) {
    return 'Druckplatte $plate';
  }

  @override
  String get archiveRunNoPrinter => 'Drucker entfernt';

  @override
  String archiveRunWithEstimate(String value, String estimate) {
    return '$value (geschätzt $estimate)';
  }

  @override
  String archiveRunTimeVsEstimate(String value, String estimate, String delta) {
    return '$value / $estimate ($delta)';
  }

  @override
  String archiveRunTimeOf(String value, String estimate) {
    return '$value von $estimate';
  }

  @override
  String get archiveRunStartedEnded => 'Begonnen / beendet';

  @override
  String get archiveRunEnergy => 'Energie';

  @override
  String get archiveRunFailureReason => 'Fehlergrund';

  @override
  String get archiveRunStartedBy => 'Gestartet von';

  @override
  String get archiveRunNote => 'Notiz zu diesem Druck';

  @override
  String get archiveRunVideo => 'Zeitraffer-Video';

  @override
  String archiveRunPhotos(int count) {
    return 'Fotos ($count)';
  }

  @override
  String archiveGoodCount(int count) {
    return 'Gut: $count';
  }

  @override
  String archiveFailedCount(int count) {
    return 'Fehlgeschlagen: $count';
  }

  @override
  String get archiveRunSetOutcome => 'Ergebnis festlegen';

  @override
  String get archiveRunChangeOutcome => 'Ergebnis ändern';

  @override
  String get archiveRunAddNote => 'Notiz hinzufügen';

  @override
  String get archiveRunEditNote => 'Notiz bearbeiten';

  @override
  String get archiveRunNoteSaved => 'Notiz gespeichert';

  @override
  String get archivePlatesTitle => 'Druckplatten';

  @override
  String archivePlateEstimate(String value) {
    return 'Schätzung $value';
  }

  @override
  String archivePlateLastVsEstimate(String value) {
    return 'Letzter Druck zur Schätzung: $value';
  }

  @override
  String get archivePrintThisPlate => 'Diese Druckplatte drucken';

  @override
  String get archiveShowPlatePrints => 'Drucke dieser Platte zeigen';

  @override
  String get archiveRunReprint => 'Diesen Druck wiederholen';

  @override
  String archiveMergeBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Gruppen doppelter Archive',
      one: '1 Gruppe doppelter Archive',
    );
    return '$_temp0';
  }

  @override
  String get archiveMergeButton => 'Zusammenführen';

  @override
  String get archiveMergeDismiss => 'Ausblenden';

  @override
  String get archiveMergeMenu => 'Duplikate zusammenführen';

  @override
  String get archiveMergeTitle => 'Doppelte Archive zusammenführen';

  @override
  String get archiveMergeEffectKeep =>
      'Das älteste Archiv jeder Gruppe bleibt und übernimmt alle Drucke der anderen mit ihren Fotos, Videos und Dateien.';

  @override
  String get archiveMergeEffectLinks =>
      'Die anderen verschwinden aus den Archiven; ihre alten Links öffnen das Archiv, in das sie eingegangen sind.';

  @override
  String get archiveMergeEffectMoney =>
      'Wallet-Buchungen und Budget-Reservierungen bleiben, wo sie gebucht wurden.';

  @override
  String get archiveMergeNone => 'Keine Duplikate zum Zusammenführen.';

  @override
  String archiveMergeMember(String name, String date, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Drucke',
      one: '1 Druck',
    );
    return '$name · erstellt $date · $_temp0';
  }

  @override
  String get archiveMergeStays => 'Bleibt';

  @override
  String get archiveMergeWaiting => 'Vorerst ausgelassen';

  @override
  String get archiveMergeLeftOut => 'Beim Zusammenführen ausgelassen';

  @override
  String get archiveMergeSkipBusy =>
      'In Verwendung: druckt, in der Warteschlange oder gerade gedruckt. Später erneut versuchen.';

  @override
  String get archiveMergeSkipConflicting =>
      'Die Archive enthalten unterschiedliche Quell- oder Konstruktionsdateien oder Videos. Zuerst von Hand eines behalten.';

  @override
  String get archiveMergeSkipFailed => 'Das Zusammenführen ist fehlgeschlagen.';

  @override
  String get archiveMergeSkipNotAGroup => 'Keine Gruppe von Duplikaten mehr.';

  @override
  String archiveMergeAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Gruppen zusammenführen',
      one: '1 Gruppe zusammenführen',
    );
    return '$_temp0';
  }

  @override
  String get archiveMergeConfirmBody =>
      'Das lässt sich in der App nicht rückgängig machen.';

  @override
  String archiveMergeDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Gruppen zusammengeführt.',
      one: '1 Gruppe zusammengeführt.',
    );
    return '$_temp0';
  }

  @override
  String archiveMergeDoneSome(int count, int left) {
    return 'Zusammengeführt: $count. Ausgelassen: $left.';
  }

  @override
  String get archiveCalendarView => 'Kalenderansicht';

  @override
  String get archiveListView => 'Listenansicht';

  @override
  String get archiveCalendarToday => 'Heute';

  @override
  String get archiveCalendarPrevious => 'Vorheriger Monat';

  @override
  String get archiveCalendarNext => 'Nächster Monat';

  @override
  String get archiveCalendarPrints => 'Drucke in diesem Monat';

  @override
  String get archiveCalendarSuccessful => 'Erfolgreich';

  @override
  String get archiveCalendarFailed => 'Fehlgeschlagen';

  @override
  String get archiveCalendarNoPrints => 'Keine Drucke an diesem Tag';

  @override
  String get archiveCalendarSelectDay =>
      'Wähle einen Tag, um seine Drucke zu sehen';

  @override
  String archiveCalendarDay(String date, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Drucke',
      one: '1 Druck',
      zero: 'keine Drucke',
    );
    return '$date: $_temp0';
  }

  @override
  String get serverSettingsWledSubtitle => 'Licht-Presets je Druckerstatus';

  @override
  String get wledTitle => 'WLED';

  @override
  String get wledDescription =>
      'Farben und Effekte stellst du in WLED ein. Der Server wechselt nur zum Preset, das dem Druckerstatus zugeordnet ist.';

  @override
  String get wledPrinter => 'Drucker';

  @override
  String get wledEnabled => 'WLED-Integration';

  @override
  String get wledEnabledDesc =>
      'Presets wechseln, wenn sich der Druckerstatus ändert';

  @override
  String get wledUrl => 'WLED-Adresse';

  @override
  String get wledUrlRequired =>
      'Erforderlich, solange die Integration aktiv ist';

  @override
  String get wledLoadPresets => 'Presets laden';

  @override
  String get wledTestConnection => 'Verbindung testen';

  @override
  String wledConnected(String name) {
    return 'Verbunden mit $name';
  }

  @override
  String wledConnectedVersion(String name, String version) {
    return 'Verbunden mit $name, Version $version';
  }

  @override
  String get wledUnreachable => 'WLED antwortet nicht';

  @override
  String wledPresetsLoaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Presets geladen',
      one: '1 Preset geladen',
      zero: 'WLED hat keine Presets',
    );
    return '$_temp0';
  }

  @override
  String get wledPresetsOffline =>
      'WLED ist nicht erreichbar. Gespeicherte Presets bleiben erhalten.';

  @override
  String get wledMappingHeader => 'Preset je Status';

  @override
  String get wledSegmentHint =>
      'Wähle beim Anlegen eines Presets in WLED sein Segment und aktiviere „Checked segments only“.';

  @override
  String get wledNoPreset => 'Kein Preset';

  @override
  String wledPresetSaved(int id) {
    return 'Gespeichertes Preset $id';
  }

  @override
  String wledPresetOption(String name, int id) {
    return '$name ($id)';
  }

  @override
  String wledTestPreset(String state) {
    return 'Preset für $state testen';
  }

  @override
  String get wledPresetTested => 'Preset aktiviert';

  @override
  String get wledPresetTestFailed => 'WLED hat das Preset nicht gewechselt';

  @override
  String get wledFinishedTimeout => 'Zurück zu „Bereit“ nach (Sekunden)';

  @override
  String get wledFinishedTimeoutHint =>
      'Sekunden nach einem fertigen Druck, bis das Preset für „Bereit“ übernimmt. 0 schaltet das ab.';

  @override
  String get wledFinishedTimeoutInvalid => 'Eine ganze Zahl von 0 bis 86400';

  @override
  String get wledSave => 'Speichern';

  @override
  String get wledSaved => 'WLED-Einstellungen gespeichert';

  @override
  String wledRefused(String reason) {
    return 'Nicht angenommen: $reason';
  }

  @override
  String get wledNoPrinters => 'Keine Drucker zum Einrichten';

  @override
  String get wledStateIdle => 'Bereit';

  @override
  String get wledStatePrepare => 'Vorbereitung';

  @override
  String get wledStatePrinting => 'Druckt';

  @override
  String get wledStatePaused => 'Pausiert';

  @override
  String get wledStateFinished => 'Abgeschlossen';

  @override
  String get wledStateError => 'Fehler';

  @override
  String get wledStateQueueWaiting => 'Wartet auf leere Druckplatte';

  @override
  String get wledStateFilamentProblem => 'Filamentproblem';

  @override
  String get wledStateHmsError => 'HMS-Fehler';

  @override
  String get wledStateOffline => 'Offline';

  @override
  String get fmMoveBlockedCurrent => 'Bereits hier';

  @override
  String get fmMoveBlockedSelf => 'Der verschobene Ordner';

  @override
  String get fmMoveBlockedInside => 'Im verschobenen Ordner';

  @override
  String get fmMoveBlockedExternal => 'Externer Ordner';

  @override
  String get fmMoveBlockedNotWritable => 'Nicht deiner und nicht freigegeben';

  @override
  String get fmMoveBlockedReadOnly => 'Schreibgeschützter Ordner';

  @override
  String get fmNotMoved => 'Datei nicht verschoben';

  @override
  String fmNotMovedReason(String reason) {
    return 'Datei nicht verschoben: $reason';
  }

  @override
  String get aiDetectionSafe => 'Sicher';

  @override
  String get aiDetectionWarning => 'Warnung';

  @override
  String get aiDetectionFailure => 'Fehldruck';

  @override
  String get aiDetectionNotChecking => 'Prüft nicht';

  @override
  String get aiDetectionStarting => 'Startet';

  @override
  String aiDetectionTipStatus(String status) {
    return 'KI-Fehlererkennung: $status';
  }

  @override
  String aiDetectionTipScore(String status, String score) {
    return 'KI-Fehlererkennung: $status (Score $score)';
  }

  @override
  String aiDetectionTipQuality(String status, int quality) {
    return 'KI-Fehlererkennung: $status (Druckqualität $quality/10)';
  }

  @override
  String aiDetectionTipError(String reason) {
    return 'KI-Fehlererkennung prüft diesen Druck nicht: $reason';
  }

  @override
  String get aiDetectionTipErrorNoReason =>
      'KI-Fehlererkennung prüft diesen Druck nicht';

  @override
  String get aiDetectionTipStarting =>
      'KI-Fehlererkennung: warte auf das erste Ergebnis';

  @override
  String get aiDetectionLimitReached => 'Nutzungslimit erreicht';

  @override
  String notifLowStockTitle(String percent) {
    return 'Niedriger Filamentstand unter $percent%';
  }

  @override
  String get notifLowStockDesc =>
      'Wird am Server für alle festgelegt. Der eigene Schwellenwert einer Spule hat Vorrang.';

  @override
  String get notifLowStockEdit =>
      'Schwellenwert für niedrigen Filamentstand ändern';

  @override
  String get notifLowStockInputLabel => 'Prozent des Etikettengewichts';

  @override
  String get notifLowStockInvalid => 'Gib eine Zahl von 0,1 bis 99,9 ein.';

  @override
  String get pandaBreath => 'Panda Breath';

  @override
  String get pandaBreathSent => 'An Panda Breath gesendet';

  @override
  String get pandaBreathOffline => 'Heizung offline';

  @override
  String get pandaBreathTurnOn => 'Einschalten';

  @override
  String get pandaBreathTurnOff => 'Ausschalten';

  @override
  String get pandaBreathMode => 'Modus';

  @override
  String get pandaBreathModeOn => 'Immer an';

  @override
  String get pandaBreathModeDrying => 'Trocknen';

  @override
  String pandaBreathDryingLeft(int minutes) {
    return 'Trocknen, noch $minutes Min.';
  }

  @override
  String pandaBreathTarget(int max) {
    return 'Zieltemperatur 0–$max °C';
  }

  @override
  String get queueSettingsDispatchLabel =>
      'Drucker für Aufträge an ein beliebiges Modell';

  @override
  String get queueSettingsDispatchDesc =>
      'Welcher Drucker einen Auftrag für ein ganzes Modell bekommt. Beschäftigte oder Offline-Drucker werden übergangen.';

  @override
  String get queueSettingsDispatchFewestHours => 'Wenigste Betriebsstunden';

  @override
  String get queueSettingsDispatchMostHours => 'Meiste Betriebsstunden';

  @override
  String get queueSettingsDispatchLeastRecentlyUsed => 'Am längsten unbenutzt';

  @override
  String get queueSettingsDispatchPriority => 'Druckerpriorität';

  @override
  String get editPrinterDispatchPriority =>
      'Priorität für Aufträge an ein beliebiges Modell';

  @override
  String get editPrinterDispatchPriorityHelp =>
      'Niedrigste Zahl zuerst, leer zuletzt. Gilt, wenn Aufträge für ein beliebiges Modell nach Druckerpriorität vergeben werden.';

  @override
  String get editPrinterDispatchPriorityInvalid =>
      'Ganze Zahl von 0 bis 100000 eingeben';

  @override
  String nozzleSheetTitle(int position) {
    return 'Position $position';
  }

  @override
  String get nozzleSectionTitle => 'Düse';

  @override
  String get nozzleLabelDiameter => 'Durchmesser';

  @override
  String get nozzleLabelType => 'Typ';

  @override
  String get nozzleLabelFlow => 'Durchfluss';

  @override
  String get nozzleLabelStatus => 'Status';

  @override
  String get nozzleLabelWear => 'Verschleiß';

  @override
  String get nozzleLabelPrintTime => 'Druckzeit';

  @override
  String get nozzleLabelMaxTemp => 'Max. Temp.';

  @override
  String get nozzleLabelSerial => 'Seriennummer';

  @override
  String get nozzleLabelFilament => 'Filament';

  @override
  String get nozzleMaterialStainless => 'Edelstahl';

  @override
  String get nozzleMaterialHardened => 'Gehärteter Stahl';

  @override
  String get nozzleMaterialTungsten => 'Wolframkarbid';

  @override
  String get nozzleStatusDocked => 'Im Düsenhalter';

  @override
  String get nozzleStatusMounted => 'Am Werkzeugkopf';

  @override
  String nozzleWearValue(int percent) {
    return '$percent %';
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
  String get errEdgeAccessRequired =>
      'Der Server liegt hinter Cloudflare Access';

  @override
  String get errEdgeAccessRejected =>
      'Cloudflare Access hat die gespeicherten Zugangsdaten nicht akzeptiert';

  @override
  String get edgeAccessTitle => 'Cloudflare Access';

  @override
  String get edgeAccessSetUp => 'Einrichten';

  @override
  String get edgeAccessServiceToken => 'Service-Token';

  @override
  String get edgeAccessServiceTokenHint =>
      'Funktioniert im Hintergrund, sodass Hinweise und die Uhr weiter laufen.';

  @override
  String get edgeAccessClientId => 'Client-ID';

  @override
  String get edgeAccessClientSecret => 'Client-Secret';

  @override
  String edgeAccessFor(String host) {
    return 'Für $host';
  }

  @override
  String edgeAccessConfigured(String host) {
    return 'Service-Token für $host';
  }

  @override
  String get edgeAccessSave => 'Speichern';

  @override
  String get edgeAccessRemove => 'Entfernen';

  @override
  String get edgeAccessRemoveTitle => 'Cloudflare Access entfernen?';

  @override
  String get edgeAccessRemoveMessage =>
      'Die App erreicht diesen Server erst wieder, wenn du es neu einrichtest.';

  @override
  String get edgeAccessRecommended => 'Empfohlen';

  @override
  String get edgeAccessBrowser => 'Anmeldung im Browser';

  @override
  String get edgeAccessBrowserHint =>
      'Läuft ab. Du meldest dich von Hand neu an.';

  @override
  String get edgeAccessSignIn => 'Anmelden';

  @override
  String get edgeAccessWarnTitle => 'Die Browser-Anmeldung läuft ab';

  @override
  String get edgeAccessWarnMessage =>
      'Endet die Cloudflare-Sitzung, funktionieren Hinweise, die laufende Benachrichtigung, Widgets und die Uhr nicht mehr, bis du dich neu anmeldest. Ein Service-Token braucht keine Anmeldung. Manche Anbieter, darunter Google, lehnen die Anmeldung in einem eingebetteten Browser ab; nimm dann ein Service-Token.';

  @override
  String get edgeAccessWarnConfirm => 'Trotzdem fortfahren';

  @override
  String get edgeAccessWarnUseToken => 'Service-Token verwenden';

  @override
  String get edgeAccessSignInFailed => 'Die Seite wurde nicht geladen.';

  @override
  String edgeAccessConfiguredBrowser(String host) {
    return 'Browser-Anmeldung für $host';
  }

  @override
  String get notifEdgeSessionTitle => 'Cloudflare-Sitzung abgelaufen';

  @override
  String get notifEdgeSessionBody =>
      'Hinweise sind aus. Melde dich neu an, um sie wieder zu aktivieren.';

  @override
  String get notifEvtEdgeSession => 'Cloudflare Access';

  @override
  String get notifEvtEdgeSessionDesc =>
      'Wenn Cloudflare die Anmeldung oder das Service-Token der App nicht mehr annimmt und Hinweise ausbleiben';

  @override
  String get edgeSessionBanner => 'Cloudflare-Sitzung abgelaufen';

  @override
  String get notifEdgeTokenTitle =>
      'Cloudflare hat das Service-Token abgelehnt';

  @override
  String get notifEdgeTokenBody =>
      'Hinweise sind aus. Tausche das Service-Token aus, um sie wieder zu aktivieren.';

  @override
  String get edgeTokenBanner => 'Cloudflare hat das Service-Token abgelehnt';

  @override
  String get amsUnloadAll => 'Alle entladen';

  @override
  String get amsUnloadAllTitle => 'Alle Slots entladen?';

  @override
  String amsUnloadAllMessage(String unit) {
    return 'Der Drucker entlädt nacheinander jeden geladenen Slot des $unit. Sobald er dazu auffordert, zieh das Filament von Hand aus dem $unit zurück. Bleib also am Drucker.';
  }

  @override
  String amsUnloadAllStarted(String unit) {
    return 'Alle geladenen Slots werden entladen. Sobald der Drucker dazu auffordert, zieh das Filament von Hand aus dem $unit zurück.';
  }

  @override
  String get amsUnloadAllNoneLoaded => 'Kein Slot hat sein Filament im Hotend';

  @override
  String queueDuplicateAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Kopien ans Ende der Warteschlange gestellt',
      one: '1 Kopie ans Ende der Warteschlange gestellt',
    );
    return '$_temp0';
  }

  @override
  String queueDuplicateSkipped(int count, int skipped) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Kopien hinzugefügt',
      one: '1 Kopie hinzugefügt',
    );
    String _temp1 = intl.Intl.pluralLogic(
      skipped,
      locale: localeName,
      other: '$skipped Einträge lassen sich nicht kopieren',
      one: '1 Eintrag lässt sich nicht kopieren',
    );
    return '$_temp0; $_temp1';
  }

  @override
  String get queueDuplicateNone => 'Keiner davon lässt sich kopieren';

  @override
  String get queueDuplicate => 'Duplizieren';

  @override
  String get maintenanceLog => 'Wartungsprotokoll';

  @override
  String maintenanceLogTitle(String printer) {
    return 'Protokoll · $printer';
  }

  @override
  String get maintenanceLogEmpty =>
      'Für diesen Drucker wurde noch keine Wartung protokolliert';

  @override
  String maintenanceLogLoadMore(int shown, int total) {
    return 'Mehr laden · $shown von $total';
  }

  @override
  String maintenanceLogHours(int hours) {
    return '$hours h';
  }

  @override
  String get maintenanceLogExportPrinter => 'CSV exportieren, dieser Drucker';

  @override
  String get maintenanceLogExportAll => 'CSV exportieren, alle Drucker';

  @override
  String get maintenanceLogCleanUpPrinter => 'Bereinigen, dieser Drucker…';

  @override
  String get maintenanceLogCleanUpAll => 'Bereinigen, alle Drucker…';

  @override
  String maintenanceLogSaved(String name) {
    return 'Protokoll gespeichert: $name';
  }

  @override
  String get maintenanceLogCleanUpTitle => 'Alte Einträge löschen?';

  @override
  String maintenanceLogCleanUpMessage(String printer) {
    return 'Löscht die Einträge von $printer, die älter sind als das gewählte Alter, endgültig. Der letzte Tag bleibt immer erhalten, und die Zähler der Aufgaben ändern sich nicht. Exportiere das Protokoll zuerst, wenn du eine Kopie behalten willst.';
  }

  @override
  String get maintenanceLogCleanUpMessageAll =>
      'Löscht die Einträge aller Drucker, die du sehen kannst und die älter sind als das gewählte Alter, endgültig. Der letzte Tag bleibt immer erhalten, und die Zähler der Aufgaben ändern sich nicht. Exportiere das Protokoll zuerst, wenn du eine Kopie behalten willst.';

  @override
  String maintenanceLogAge(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days Tage',
      one: '$days Tag',
    );
    return '$_temp0';
  }

  @override
  String maintenanceLogCleanedUp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einträge gelöscht',
      one: '1 Eintrag gelöscht',
      zero: 'Keine Einträge gelöscht',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceLogDeleteEntryTitle =>
      'Diesen Protokolleintrag löschen?';

  @override
  String maintenanceLogDeleteEntryMessage(String task, String date) {
    return '„$task“ vom $date wird endgültig aus dem Protokoll entfernt. Das letzte Zurücksetzen der Aufgabe bleibt bestehen: Das Löschen des Eintrags macht es nicht rückgängig.';
  }

  @override
  String get maintenanceLogEntryDeleted => 'Eintrag gelöscht';

  @override
  String get maintenanceLogDelete => 'Löschen';

  @override
  String get maintenanceLogYear => '1 Jahr';

  @override
  String get spoolScanTitle => 'Spule scannen';

  @override
  String get spoolScanModeCamera => 'Kamera';

  @override
  String get spoolScanModeNfc => 'NFC';

  @override
  String get spoolScanNfcHint => 'Halte die Spule an die Rückseite des Handys';

  @override
  String get spoolScanNfcHelp =>
      'Der Tag wird dort gelesen, wo die NFC-Antenne sitzt, meist in der Nähe der Kamera.';

  @override
  String get spoolScanNfcOff => 'NFC ist aus';

  @override
  String get spoolScanNfcOffHelp =>
      'Schalte es in den Systemeinstellungen ein, um Tags zu scannen.';

  @override
  String get spoolScanNfcOpenSettings => 'Einstellungen öffnen';

  @override
  String get spoolScanTagUnknown => 'Keine Spule hat diesen Tag';

  @override
  String spoolScanTagUnknownHelp(String tag) {
    return 'Der Tag $tag ist mit keiner Spule in den Filamenten verknüpft. Verknüpfe ihn in SpoolBuddy und versuche es erneut.';
  }

  @override
  String spoolScanOpening(String name) {
    return '$name wird geöffnet';
  }

  @override
  String get maintenanceLogPrinter => 'Drucker';

  @override
  String get externalSpoolShort => 'E';

  @override
  String get announcementsSourceMobile => 'Mobile App';

  @override
  String get appUpdateTitle => 'Neue App-Version verfügbar';

  @override
  String get appUpdateBody => 'Bei Google Play erhältlich.';

  @override
  String get appUpdateDownloading => 'Wird heruntergeladen…';

  @override
  String get appUpdateButton => 'Aktualisieren';

  @override
  String get appUpdateReady => 'Update heruntergeladen';

  @override
  String get appUpdateRestart => 'Neustart';

  @override
  String get mwBrowse => 'MakerWorld durchsuchen';

  @override
  String get mwOrPaste => 'Oder Modell-Link einfügen';

  @override
  String get mwImportToBambuddy => 'In Bambuddy importieren';

  @override
  String get mwSelectedOnMakerworld => 'Auf MakerWorld ausgewählt';

  @override
  String get mwNotAModel => 'Öffne zuerst eine Modellseite';

  @override
  String get mappingAuto => 'Automatisch';

  @override
  String get mappingNeedsShort => 'Benötigt:';

  @override
  String amsLoadAms3pEmpty(int slot) {
    return 'Slot $slot hat kein Filament. Lege eine Spule in den Slot, stelle ihr Filament ein und lade erneut.';
  }

  @override
  String get maintenanceIntervalPrints => 'Anzahl Drucke';

  @override
  String get maintenanceIntervalGrams => 'Filament (g)';

  @override
  String maintenanceEveryPrints(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Alle $count Drucke',
      one: 'Nach jedem Druck',
    );
    return '$_temp0';
  }

  @override
  String maintenanceEveryWeight(String weight) {
    return 'Alle $weight';
  }

  @override
  String maintenanceDurationPrints(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Drucke',
      one: '$count Druck',
    );
    return '$_temp0';
  }

  @override
  String maintenanceDurationDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tage',
      one: '$count Tag',
    );
    return '$_temp0';
  }

  @override
  String maintenanceDurationWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Wochen',
      one: '$count Woche',
    );
    return '$_temp0';
  }

  @override
  String maintenanceDurationMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Monate',
      one: '$count Monat',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceDueToday => 'Heute fällig';

  @override
  String get maintenanceOverdueNow => 'Überfällig';

  @override
  String maintenanceTimeLeft(String duration) {
    return '$duration verbleibend';
  }

  @override
  String get maintenanceDisabled => 'Deaktiviert';

  @override
  String archivePurgeFavoritesKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Favoriten bleiben erhalten',
      one: '1 Favorit bleibt erhalten',
    );
    return '$_temp0';
  }

  @override
  String get inventorySpoolAssignedWaitsPrinter =>
      'Zugewiesen. Der Slot wird konfiguriert, sobald der Drucker wieder online ist.';

  @override
  String get inventorySpoolAssignedWaitsSpool =>
      'Zugewiesen. Der Slot wird beim Einsetzen der Spule konfiguriert.';

  @override
  String get queueSettingsRereadSpoolsTitle =>
      'Neue Spulen vor einem Auftrag lesen';

  @override
  String get queueSettingsRereadSpoolsDesc =>
      'Liest AMS-Spulen, die während eines Drucks eingelegt wurden. Hält den Drucker höchstens 2 Minuten an.';

  @override
  String get printerCardLayoutTitle => 'Layout der Druckerkarte';

  @override
  String get printerCardLayoutPreview =>
      'Ansicht „Drucker“ mit einem Drucker und einem AMS';

  @override
  String get printerCardLayoutStandard => 'Standard';

  @override
  String get printerCardLayoutStandardDesc =>
      'Beschriftete Bedienelemente. Filament unter „Details“.';

  @override
  String get printerCardLayoutDense => 'Kompakt';

  @override
  String get printerCardLayoutDenseDesc =>
      'Status im Druckersymbol, Aktionen als Symbolreihe, Filament immer sichtbar.';

  @override
  String get ctrlFans => 'Lüfter';

  @override
  String get amsViewTitle => 'AMS-Filamentansicht';

  @override
  String get amsViewHint =>
      'So werden die Filamentslots auf jeder Druckerkarte dargestellt.';

  @override
  String get amsViewList => 'Detailliste';

  @override
  String get amsViewListDesc => 'Eine Zeile pro Slot mit dem Filamentnamen.';

  @override
  String get amsViewTiles => 'Kacheln';

  @override
  String get amsViewTilesDesc => 'Farbe, Material, Name und Menge.';

  @override
  String get amsViewShort => 'Kurze Kacheln';

  @override
  String get amsViewShortDesc => 'Farbe, Material und Menge, ohne Namen.';

  @override
  String get amsQuickLook => 'Detaillierte Filamentliste';

  @override
  String get editPrinterPlateClear => 'Freie Druckplatte bestätigen';

  @override
  String get editPrinterPlateClearFollowOn => 'Wie Einstellung (an)';

  @override
  String get editPrinterPlateClearFollowOff => 'Wie Einstellung (aus)';

  @override
  String get editPrinterPlateClearOn => 'An';

  @override
  String get editPrinterPlateClearOff => 'Aus';

  @override
  String get editPrinterPlateClearHelp =>
      'Überschreibt die Servereinstellung für diesen Drucker. Aus passt für einen Drucker mit automatischem Plattenwechsler.';

  @override
  String get editPrinterPlateCapacity => 'Kapazität des Plattenwechslers';

  @override
  String get editPrinterPlateCapacityHelp =>
      'Wie viele Platten der Wechsler fasst. Leer lassen, wenn es keinen gibt.';

  @override
  String get editPrinterPlateCapacityInvalid =>
      'Ganze Zahl von 1 bis 999 eingeben';

  @override
  String get editPrinterPlateShowCount => 'Zähler auf der Karte zeigen';

  @override
  String get editPrinterPlateShowCountHelp =>
      'Ein leerer Wechsler wird immer angezeigt.';

  @override
  String get plateRefillAction => 'Auffüllen';

  @override
  String get plateRefillTitle => 'Plattenwechsler auffüllen?';

  @override
  String plateRefillBody(String printer, int capacity) {
    return 'Setzt den Zähler von $printer auf $capacity zurück. Wartende Aufträge für diesen Drucker laufen wieder an.';
  }

  @override
  String get plateRefilledSnack => 'Plattenwechsler aufgefüllt';

  @override
  String plateChangerLast(int remaining, int capacity) {
    return 'Letzte Platte · $remaining/$capacity';
  }

  @override
  String plateChangerEmpty(int remaining, int capacity) {
    return 'Wechsler leer · $remaining/$capacity';
  }

  @override
  String plateChangerLabel(int remaining, int capacity) {
    return 'Plattenwechsler: noch $remaining von $capacity. Tippen zum Auffüllen.';
  }

  @override
  String get queueOptClearsPlate => 'Räumt die Platte selbst';

  @override
  String get queueClearsPlateSome =>
      'Räumt die Platte selbst auf einigen Druckern';

  @override
  String get queueTodoTab => 'Zu erledigen';

  @override
  String queueTodoTabLabel(int count) {
    return 'Zu erledigen: $count';
  }

  @override
  String get queueTodoEmpty =>
      'Nichts zu tun. Die Warteschlange wartet auf niemanden.';

  @override
  String get queueTodoPlateClear => 'Bestätigen, dass die Druckplatte frei ist';

  @override
  String get queueTodoPlateChangerEmpty => 'Plattenwechsler leer';

  @override
  String get queueTodoLoadFilament => 'Filament laden';

  @override
  String queueTodoLoadFilamentOn(String printers) {
    return 'Filament laden auf $printers';
  }

  @override
  String get queueTodoReplaceSpool => 'Spule ersetzen';

  @override
  String queueTodoReplaceSpoolOn(String printers) {
    return 'Spule ersetzen bei $printers';
  }

  @override
  String get queueTodoOr => 'oder';

  @override
  String get queueTodoStartStaged => 'Bereitgestellten Auftrag starten';

  @override
  String get queueTodoSensor => 'Von einem Sensor blockiert';

  @override
  String get queueTodoPowerOnFailed => 'Drucker hat sich nicht eingeschaltet';

  @override
  String get queueTodoUnknown => 'Braucht Aufmerksamkeit';

  @override
  String queueTodoJobs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Aufträge',
      one: '1 Auftrag',
    );
    return '$_temp0';
  }

  @override
  String get queueTodoNoStock => 'nichts mehr im Bestand';

  @override
  String queueTodoShortPlain(String filament) {
    return 'Zu wenig $filament';
  }

  @override
  String queueTodoShortIn(String filament, String slots) {
    return 'Zu wenig $filament in $slots';
  }

  @override
  String queueTodoShortHas(String filament, String slots, int remaining) {
    return 'Zu wenig $filament: $slots hat $remaining g';
  }

  @override
  String queueTodoShortNeeds(
    String filament,
    String slots,
    int remaining,
    int required,
  ) {
    return 'Zu wenig $filament: $slots hat $remaining g, der Auftrag braucht $required g';
  }

  @override
  String queuePrinterWrongGcode(String model) {
    return 'nicht kompatibel mit $model-G-Code';
  }

  @override
  String queuePrinterWrongGcodeNote(String sliced, String model) {
    return 'Für $sliced geslict, auf $model nicht druckbar';
  }

  @override
  String get wearPrinterOtherModel => 'Anderes Modell';

  @override
  String get inventoryFieldNozzleMin => 'Düse min.';

  @override
  String get inventoryFieldNozzleMax => 'Max.';

  @override
  String get inventoryNozzleFromPreset => 'Aus dem Profil';

  @override
  String get inventoryNozzleIncomplete =>
      'Beide Temperaturen angeben oder keine';

  @override
  String get inventoryNozzleInvalid =>
      '1–500 in ganzen Grad, Min. nicht über Max.';

  @override
  String get sliceNozzle => 'Düse';

  @override
  String get sliceNozzles => 'Düsen';

  @override
  String sliceNozzleAsFitted(String name) {
    return 'Wie in $name eingebaut';
  }

  @override
  String get sliceNozzleFlowUnknown => 'Kein Drucker meldet den Durchfluss';

  @override
  String get sliceNozzleFlowSection => 'Durchfluss';

  @override
  String get sliceNozzleSideSection => 'Seite je Filament';

  @override
  String get sliceSideLeft => 'Links';

  @override
  String get sliceSideRight => 'Rechts';

  @override
  String get sliceSideAuto => 'Auto';

  @override
  String sliceSideAutoTo(String side) {
    return 'Auto: $side';
  }

  @override
  String sliceNozzleMisfit(String printer, String size, String profile) {
    return '$printer hat dort eine $size-mm-Düse, das Profil gilt für $profile mm';
  }

  @override
  String sliceNozzleMisfitRow(
    String n,
    String side,
    String size,
    String profile,
  ) {
    return 'Filament $n, $side: $size-mm-Düse, Profil $profile mm';
  }

  @override
  String get queueLabelField => 'Bezeichnung';

  @override
  String get queueLabelPlaceholder => 'z. B. #7652';

  @override
  String get queueLabelFilterHint => 'Nach Bezeichnung filtern';

  @override
  String get queueLabelSet => 'Setzen auf';

  @override
  String get queueLabelRemove => 'Entfernen';

  @override
  String queueLabelSemantic(String label) {
    return 'Bezeichnung: $label';
  }

  @override
  String queueHistoryClearLabelledMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Aufträge, die zum Filter passen, aus dem Verlauf entfernen?',
      one: '1 Auftrag, der zum Filter passt, aus dem Verlauf entfernen?',
    );
    return '$_temp0';
  }

  @override
  String projectFileDoneOfTarget(int done, int target) {
    return 'Fertig $done / $target';
  }

  @override
  String projectFileDoneCount(int count) {
    return 'Fertig: $count';
  }

  @override
  String projectFilePrinting(int count) {
    return '$count im Druck';
  }

  @override
  String projectFileQueued(int count) {
    return '$count in der Warteschlange';
  }

  @override
  String projectFileFailed(int count) {
    return '$count fehlgeschlagen';
  }

  @override
  String projectFileRejected(int count) {
    return '$count Ausschuss';
  }

  @override
  String projectPlannedSets(int count) {
    return '$count geplant';
  }

  @override
  String get projectFileFilterLabel => 'Druckstatus';

  @override
  String get projectFileFilterAll => 'Alle';

  @override
  String get projectFileFilterNotStarted => 'Nicht begonnen';

  @override
  String get projectFileFilterQueued => 'Warteschlange';

  @override
  String get projectFileFilterPrinting => 'Druckt';

  @override
  String get projectFileFilterFailed => 'Fehlgeschlagen';

  @override
  String get projectFileFilterDone => 'Fertig';

  @override
  String get projectFileFilterRemaining => 'Offen';

  @override
  String projectFileFilterOption(String name, int count) {
    return '$name ($count)';
  }

  @override
  String get projectFileFilterNoMatch => 'Keine Datei passt zum Filter.';

  @override
  String get queueVersions => 'Varianten';

  @override
  String get queueVersionsNote =>
      'Diese Varianten wurden beim Einreihen festgelegt. Zum Ändern abbrechen und neu einreihen.';

  @override
  String get fmVersionsDeleteAll => 'Alle Versionen löschen';

  @override
  String fmVersionsDeleteConfirm(int count, String name) {
    return 'Damit werden alle $count Versionen von „$name“ gelöscht.';
  }

  @override
  String fmVersionsDeleteElsewhere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count davon liegen in anderen Ordnern.',
      one: '$count davon liegt in einem anderen Ordner.',
    );
    return '$_temp0';
  }

  @override
  String fmVersionsUngroupConfirm(int count, String name) {
    return 'Die $count Versionen von „$name“ werden wieder zu einzelnen Dateien. Es wird keine Datei gelöscht.';
  }

  @override
  String get fmVersionsRemove => 'Aus Gruppe entfernen';

  @override
  String get fmVersionsRemoved => 'Aus der Gruppe entfernt';

  @override
  String get fmVersionsLocked =>
      'Du hast keine Berechtigung, diese Gruppe zu ändern';

  @override
  String get fmVersionsDeleteDenied => 'Du darfst nicht jede Version löschen';

  @override
  String fmVersionsInFolder(String folder) {
    return 'im Ordner $folder';
  }

  @override
  String get fmVersionsInRoot => 'im Hauptverzeichnis der Bibliothek';

  @override
  String get fmVersionsElsewhere => 'in einem anderen Ordner';

  @override
  String get fmVersionsMixed => 'Gemischt';

  @override
  String get fmVersionsPartialTitle => 'Als einen Auftrag einreihen?';

  @override
  String fmVersionsPartialMessage(int selected, int total, String name) {
    return '$selected von $total Versionen von „$name“ sind ausgewählt. Alle $total als einen Auftrag mit Druckeralternativen einreihen?';
  }

  @override
  String get fmVersionsAsOneJob => 'Als einen Auftrag';

  @override
  String get fmVersionsSelectedOnly => 'Nur Auswahl';

  @override
  String get preheatHeating => 'Vorheizen';

  @override
  String get preheatSoaking => 'Durchwärmen';

  @override
  String preheatSoakLeft(String time) {
    return 'noch $time';
  }

  @override
  String preheatBed(String now, int target) {
    return 'Bett $now / $target °C';
  }

  @override
  String preheatChamber(String now, int target) {
    return 'Kammer $now / $target °C';
  }

  @override
  String get preheatStartNow => 'Jetzt starten';

  @override
  String get preheatGone => 'Der Auftrag heizt nicht mehr vor';

  @override
  String preheatShortChamber(int reached, int target) {
    return 'Kammer hat $reached von $target °C erreicht, Start trotzdem';
  }

  @override
  String preheatShortBed(int reached, int target) {
    return 'Bett hat $reached von $target °C erreicht, Start trotzdem';
  }

  @override
  String preheatNoteChamber(int minutes, int reached, int target) {
    return 'Nach $minutes Min. Vorheizen war die Kammer bei $reached von $target °C. Trotzdem gesendet.';
  }

  @override
  String preheatNoteBed(int minutes, int reached, int target) {
    return 'Nach $minutes Min. Vorheizen war das Bett bei $reached von $target °C. Trotzdem gesendet.';
  }

  @override
  String get threedfpDescription =>
      'Filamente per Barcode suchen und im Spulenformular Shop-Preise mit Nachbestell-Link sehen. Jeder Benutzer verbindet sein eigenes Konto; ein kostenloses Konto erlaubt 100 Abfragen im Monat.';

  @override
  String get threedfpConnected => 'Verbunden';

  @override
  String threedfpConnectedAs(String email) {
    return 'Verbunden als $email';
  }

  @override
  String get threedfpConnectedToast => 'Mit 3D Filament Profiles verbunden';

  @override
  String threedfpPlan(String plan) {
    return 'Tarif: $plan';
  }

  @override
  String get threedfpPlanFree => 'Kostenlos';

  @override
  String get threedfpPlanApi => 'API-Zugang';

  @override
  String threedfpQuota(int remaining, int limit) {
    return '$remaining von $limit Anfragen in diesem Monat übrig';
  }

  @override
  String get threedfpSyncNeedsApi =>
      'Der Spulen-Abgleich braucht API-Zugang bei 3D Filament Profiles.';

  @override
  String get threedfpUpgrade => 'API-Zugang holen';

  @override
  String get threedfpDisconnect => 'Trennen';

  @override
  String get threedfpDisconnected => 'Von 3D Filament Profiles getrennt';

  @override
  String get threedfpDeviceInstruction =>
      'Öffne 3D Filament Profiles, prüfe, ob dort dieser Code angezeigt wird, und bestätige. Bambuddy verbindet sich, sobald du bestätigt hast.';

  @override
  String get threedfpDeviceOpen => '3D Filament Profiles öffnen';

  @override
  String threedfpDeviceWaiting(String time) {
    return 'Warten auf Bestätigung… (Code läuft in $time ab)';
  }

  @override
  String get threedfpStartFailed =>
      'Die Verbindung mit 3D Filament Profiles konnte nicht gestartet werden.';

  @override
  String get threedfpDenied =>
      'Die Verbindung wurde auf 3D Filament Profiles abgelehnt.';

  @override
  String get threedfpExpired =>
      'Der Code ist abgelaufen. Tippe auf Verbinden, um es erneut zu versuchen.';

  @override
  String get threedfpPollFailed =>
      'Die Verbindung brach beim Warten auf die Bestätigung ab. Bitte erneut versuchen.';

  @override
  String get threedfpAccountFailed =>
      'Die Kontodaten konnten nicht von 3D Filament Profiles geladen werden.';

  @override
  String get threedfpDisconnectFailed =>
      'Die Verbindung zu 3D Filament Profiles konnte nicht getrennt werden.';

  @override
  String get threedfpPlaceholder => 'Barcode, Filament-ID oder Link';

  @override
  String get threedfpLookup => 'Suchen';

  @override
  String get threedfpPick => 'Mehrere Filamente passen. Bitte eines wählen:';

  @override
  String get threedfpNoResults => 'Nichts gefunden auf 3D Filament Profiles.';

  @override
  String get threedfpApplied => 'Von 3D Filament Profiles übernommen';

  @override
  String threedfpLinkedTo(int id) {
    return 'Verknüpft mit 3D-Filament-Profiles-Filament #$id';
  }

  @override
  String get threedfpViewOn => 'Auf 3D Filament Profiles ansehen';

  @override
  String get threedfpUnlink => 'Verknüpfung lösen';

  @override
  String get threedfpReorder => 'Nachbestellen';

  @override
  String get threedfpNoStores => 'Kein Shop-Preis bekannt.';

  @override
  String get threedfpDiscontinued => 'Eingestellt';

  @override
  String get threedfpInStock => 'auf Lager';

  @override
  String get threedfpOutOfStock => 'nicht auf Lager';

  @override
  String get threedfpLinkSaveFailed =>
      'Die Spule wurde gespeichert, ihre Verknüpfung mit 3D Filament Profiles aber nicht.';

  @override
  String get threedfpErrorDisconnected =>
      '3D Filament Profiles akzeptiert die Verbindung nicht mehr. Bitte in den Einstellungen neu verbinden.';

  @override
  String get threedfpErrorNoAccess =>
      'Dein 3D-Filament-Profiles-Tarif enthält das nicht.';

  @override
  String get threedfpErrorRateLimited =>
      'Das Anfragelimit von 3D Filament Profiles ist erreicht. Bitte später erneut versuchen.';

  @override
  String get threedfpErrorBadQuery =>
      'Gib einen Barcode, eine Filament-ID oder einen Link zu einem Filament ein.';

  @override
  String get threedfpErrorFailed =>
      '3D Filament Profiles ist nicht erreichbar.';

  @override
  String get serverSettingsThreedfpSubtitle =>
      'Filamentsuche per Barcode und Shoppreise';

  @override
  String get threedfpConnect => 'Verbinden';

  @override
  String get threedfpConnectHint =>
      'In den Servereinstellungen verbinden, um Spulen zu suchen';

  @override
  String get threedfpFill => 'Aus Barcode, ID oder Link ausfüllen';

  @override
  String get threedfpScan => 'Barcode scannen';

  @override
  String get threedfpScanHint =>
      'Richte die Kamera auf den Barcode auf Karton oder Spule';

  @override
  String threedfpShops(int count) {
    return 'Shops: $count';
  }

  @override
  String get threedfpSearchAnother => 'Anderes suchen';

  @override
  String get threedfpTitle => '3D Filament Profiles';

  @override
  String get threedfpLinkReadFailed =>
      'Die Verknüpfung dieser Spule konnte nicht gelesen werden. Zum Wiederholen tippen.';

  @override
  String get cameraNoPermission =>
      'Du hast keine Berechtigung, Kameras anzusehen';

  @override
  String get cameraOwnPrintOnly =>
      'Du kannst die Kamera nur ansehen, während hier ein von dir eingereihter Druck läuft';

  @override
  String get groupCameraViewOwnHint =>
      'Nur während der Drucker einen selbst eingereihten Druck ausführt.';

  @override
  String get queueSettingsInventoryColoursTitle => 'Inventarfarben anzeigen';

  @override
  String get queueSettingsInventoryColoursDesc =>
      'Bietet beim Druck auf einen beliebigen Drucker eines Modells Inventarfarben an, die nirgends geladen sind, mit ihrem Bestand.';

  @override
  String get queueOverrideGroupLoaded => 'Jetzt geladen';

  @override
  String get queueOverrideGroupInventory => 'Im Inventar, nicht geladen';

  @override
  String get queueOverrideGroupSaved => 'Mit diesem Auftrag gespeichert';

  @override
  String queueStockSpools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Spulen',
      one: '1 Spule',
    );
    return '$_temp0';
  }

  @override
  String get queueStockNone => 'nichts mehr im Inventar';

  @override
  String get queueStockNoneWarning =>
      'Von diesem Filament ist nichts mehr im Inventar.';

  @override
  String get queueStockNoneWaits => 'Der Auftrag wartet, bis es geladen ist.';

  @override
  String queueStockShortWarning(int required, int remaining) {
    return 'Dieser Auftrag braucht $required g dieses Filaments; im Inventar sind $remaining g.';
  }

  @override
  String get notifEvtFilamentWait => 'Auftrag wartet auf Filament';

  @override
  String get notifEvtFilamentWaitDesc =>
      'Ein Auftrag in der Warteschlange braucht Filament: laden oder kaufen';

  @override
  String get notifFilamentWaitWhen => 'Filament-Meldung';

  @override
  String get notifFilamentWaitAlways => 'Immer';

  @override
  String get notifFilamentWaitNoStock => 'Nicht auf Lager';

  @override
  String get notifFilamentWaitNeedsSetting =>
      'Wird nur gesendet, solange „Inventarfarben anzeigen“ aktiv ist.';

  @override
  String get notifFilamentOutOfStockTitle => 'Filament nicht auf Lager';

  @override
  String notifFilamentWaitLoadBody(
    String jobs,
    String printer,
    String filament,
  ) {
    return '$jobs ($printer): $filament laden';
  }

  @override
  String notifFilamentWaitNoStockBody(
    String jobs,
    String printer,
    String filament,
  ) {
    return '$jobs ($printer) wartet auf $filament';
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
    return 'Deine Gruppe darf $filament nicht verwenden';
  }

  @override
  String filamentBlockedFile(String filaments) {
    return 'Diese Datei verwendet ein Filament, mit dem deine Gruppe nicht drucken darf: $filaments';
  }

  @override
  String get mappingStatusBlocked => 'Gesperrt';

  @override
  String get groupFilamentsTitle => 'Filamentzugriff';

  @override
  String get groupFilamentsAdmins =>
      'Administratoren können immer alle Filamente verwenden.';

  @override
  String get groupFilamentsLimit => 'Filamente einschränken';

  @override
  String get groupFilamentsOpen =>
      'Nicht eingeschränkt: Mitglieder können mit jedem Filament drucken.';

  @override
  String get groupFilamentsBlockMode => 'Diese Filamente sperren';

  @override
  String get groupFilamentsAllowMode => 'Nur diese Filamente erlauben';

  @override
  String get groupFilamentsMaterial => 'Materialtyp';

  @override
  String get groupFilamentsId => 'Filament-ID';

  @override
  String get groupFilamentsValue => 'Regelwert';

  @override
  String get groupFilamentsMaterialExample => 'z. B. PETG';

  @override
  String get groupFilamentsIdExample => 'z. B. GFG03';

  @override
  String get groupFilamentsAddRule => 'Regel hinzufügen';

  @override
  String groupFilamentsRemoveRule(String value) {
    return '$value entfernen';
  }

  @override
  String get groupFilamentsNoRules => 'Noch keine Regeln.';

  @override
  String get groupFilamentsEmptyAllow =>
      'Ohne Regeln sperrt eine Erlaubnisliste jedes Filament.';

  @override
  String get groupFilamentsHint =>
      'Ein Materialtyp passt über seinen Namen (PETG passt nicht zu PETG-CF); PA-CF, PA12-CF und PAHT-CF zählen als ein Material, so wie der Drucker sie behandelt. Eine Filament-ID ist die ID des Slicer-Presets, z. B. GFG03 für Bambu PETG Matte. Ein Mitglied darf ein Filament verwenden, wenn eine seiner eingeschränkten Gruppen es erlaubt.';

  @override
  String get groupFilamentsSummaryOpen => 'Nicht eingeschränkt';

  @override
  String groupFilamentsSummaryBlock(String values) {
    return 'Sperrt: $values';
  }

  @override
  String groupFilamentsSummaryAllow(String values) {
    return 'Nur: $values';
  }

  @override
  String get groupFilamentsDone => 'Fertig';

  @override
  String get nozzleFlowTpuHigh => 'TPU-Hochdurchfluss';

  @override
  String get nozzleFlowTpu285 => 'TPU 2,85 mm';

  @override
  String get nozzleFlowE3dHigh => 'E3D-Hochdurchfluss';

  @override
  String get serverLabelPrinterSubtitle =>
      'Brother QL im Netzwerk des Servers, für alle';

  @override
  String get serverLabelPrinterType => 'Druckertyp';

  @override
  String get serverLabelPrinterOff => 'Aus';

  @override
  String get serverLabelPrinterBrotherQl => 'Brother QL (Netzwerk)';

  @override
  String get serverLabelPrinterAddress => 'Adresse';

  @override
  String get serverLabelPrinterModel => 'Druckermodell';

  @override
  String get serverLabelPrinterTape => 'Eingelegtes Band';

  @override
  String get serverLabelPrinterTest => 'Testdruck';

  @override
  String get serverLabelPrinterTestSent => 'Testetikett gesendet.';

  @override
  String serverLabelPrinterTestAnswered(int width, String media) {
    return 'Testetikett gesendet. Der Drucker meldet: $width mm $media-Band';
  }

  @override
  String serverLabelPrinterTestErrors(String errors) {
    return 'Drucker meldet: $errors';
  }

  @override
  String get serverLabelPrinterSaved => 'Etikettendrucker gespeichert';

  @override
  String get labelRollTemplate => 'Rolle (Etikettendrucker-Band)';

  @override
  String get labelRollTemplateHint =>
      'Endlosband, auf die gewählte Länge geschnitten.';

  @override
  String get labelRollMedia => 'Mediengröße';

  @override
  String get labelRollLength => 'Länge (mm)';

  @override
  String labelRollLengthInvalid(int min, int max) {
    return 'Gib eine Länge von $min bis $max mm ein.';
  }

  @override
  String get labelSendServerPrinter => 'Drucker des Servers';

  @override
  String get labelServerPrintNote =>
      'Wird schwarzweiß auf dem Etikettendrucker gedruckt.';

  @override
  String labelServerPrintWrongTape(String media) {
    return 'Im Etikettendrucker liegt $media-Band.';
  }

  @override
  String labelServerPrintTooMany(int max) {
    return 'Höchstens $max Etiketten auf einmal. Weniger Spulen wählen.';
  }

  @override
  String labelServerPrintTooLong(int total, int max) {
    return '$total mm Band überschreiten das Limit von $max mm je Druck. Weniger oder kürzere Etiketten wählen.';
  }

  @override
  String labelJobPrinting(int count) {
    return 'Etiketten werden gedruckt: $count…';
  }

  @override
  String labelJobPrinted(int count) {
    return 'Gedruckte Etiketten: $count';
  }

  @override
  String labelJobError(String reason) {
    return 'Drucken nicht möglich: $reason';
  }

  @override
  String get labelJobFailed => 'Die Etiketten wurden nicht gedruckt.';

  @override
  String get labelJobUnknown =>
      'Der Server kennt diesen Druck nicht mehr. Prüfen, ob die Etiketten gedruckt wurden.';

  @override
  String get labelJobTimedOut =>
      'Nach 30 Minuten wird noch gedruckt. Etikettendrucker prüfen.';

  @override
  String get labelJobUnreachable =>
      'Der Server antwortet nicht mehr. Prüfen, ob die Etiketten gedruckt wurden.';

  @override
  String get spoolPrintLabelAfterSave => 'Etikett nach dem Speichern drucken';

  @override
  String get spoolPrintLabelAfterSaveHint =>
      'Auf dem Etikettendrucker des Servers';

  @override
  String spoolLabelPrintFailed(String reason) {
    return 'Spule gespeichert, aber das Etikett wurde nicht gedruckt: $reason';
  }

  @override
  String spoolLabelPrintPartial(int printed, int total, String reason) {
    return 'Spulen gespeichert, aber der Druck stoppte nach $printed von $total Etiketten: $reason';
  }

  @override
  String get projectLabelAction => 'Etikett drucken';

  @override
  String get projectLabelTitle => 'Projektetikett';

  @override
  String get projectLabelQuantity => 'Anzahl im Beutel';

  @override
  String get projectLabelQuantityHint => 'Leer lassen, um keine zu drucken';

  @override
  String projectLabelQuantityInvalid(int max) {
    return 'Ganze Zahl von 1 bis $max eingeben.';
  }

  @override
  String get projectLabelNote => 'Notiz';

  @override
  String get projectLabelCopies => 'Anzahl Etiketten';

  @override
  String get projectLabelPrint => 'Auf dem Drucker des Servers drucken';

  @override
  String get labelServerPrintRollOnly =>
      'Der Drucker des Servers druckt nur das Format Rolle.';

  @override
  String labelServerPrintTooLongFixed(int total, int max) {
    return '$total mm Etiketten überschreiten das Limit von $max mm je Druck. Weniger wählen.';
  }

  @override
  String spoolLabelsPrintFailed(String reason) {
    return 'Spulen gespeichert, aber die Etiketten wurden nicht gedruckt: $reason';
  }

  @override
  String get newsTitle => 'DoYouHost news';

  @override
  String get newsDesc =>
      'Ankündigungen zur App, die von news.doyouhost.dev geladen werden. Aus: Die App kontaktiert diesen Server nicht.';

  @override
  String get newsTurnOff => 'DoYouHost news ausschalten';

  @override
  String get newsOffNote => 'DoYouHost news ist aus.';

  @override
  String get newsTurnOn => 'Einschalten';

  @override
  String get newsLoadFailed => 'Dieser Beitrag konnte nicht geladen werden';

  @override
  String get newsVideoFailed => 'Das Video konnte nicht heruntergeladen werden';

  @override
  String newsDownloading(String received, String total) {
    return '$received von $total';
  }

  @override
  String get newsPostGone => 'Dieser Beitrag ist nicht mehr verfügbar.';

  @override
  String get usageSectionTitle => 'Nutzungsstatistik';

  @override
  String get usageSwitchTitle => 'Anonyme Nutzungsstatistik';

  @override
  String get usageSwitchDesc =>
      'Einmal täglich: welche Bildschirme und Schaltflächen genutzt werden. Keine Druckernamen, Dateien oder Passwörter. Aus: Es wird nichts gesendet.';

  @override
  String get usageDetailsTitle => 'Was gesendet wird';

  @override
  String get usageDetailsSubtitle => 'Die Liste und ein Beispiel';

  @override
  String get usagePromptTitle => 'Die App verbessern helfen?';

  @override
  String get usagePromptBody =>
      'Einmal täglich senden wir eine anonyme Liste der genutzten Bildschirme und Schaltflächen. Keine Druckernamen, Dateien oder Passwörter.';

  @override
  String get usagePromptDetails => 'Was genau gesendet wird';

  @override
  String get usagePromptAllow => 'Ich stimme zu';

  @override
  String get usagePromptDecline => 'Nein, danke';

  @override
  String get usageSentHeader => 'Gesendet';

  @override
  String get usageSentScreens => 'Geöffnete Bildschirme';

  @override
  String get usageSentScreensEx => 'z. B. Warteschlange';

  @override
  String get usageSentTaps => 'Gedrückte Schaltflächen';

  @override
  String get usageSentTapsEx => 'z. B. Zur Warteschlange hinzufügen';

  @override
  String get usageSentWrites => 'Vom Server akzeptierte Änderungen';

  @override
  String get usageSentWritesEx => 'z. B. Druck starten';

  @override
  String get usageSentSystem => 'App- und Android-Version, Sprache';

  @override
  String get usageSentNote =>
      'Höchstens einmal täglich, ohne Anzahl und Nutzungszeit.';

  @override
  String get usageExampleHeader => 'Beispiel: ein Tag';

  @override
  String get usageNotSentHeader => 'Nicht gesendet';

  @override
  String get usageNotSentNames => 'Namen von Druckern, Dateien und Filamenten';

  @override
  String get usageNotSentSecrets => 'Serveradresse, Passwörter und Schlüssel';

  @override
  String get usageNotSentDevice => 'Telefonmodell';

  @override
  String get usageSentServer => 'Version des bambuddy-Servers, nur Zahlen';

  @override
  String get usageServerNote =>
      'Gezählt mit Aptabase, Open-Source-Software, auf dem eigenen Server des Entwicklers.';

  @override
  String get addPrinterType => 'Druckertyp';

  @override
  String get addPrinterHost => 'Hostname oder IP-Adresse';

  @override
  String get addPrinterPrinterUuid => 'Drucker-UUID';

  @override
  String get addPrinterOctoprintUrl => 'OctoPrint-URL';

  @override
  String get addPrinterApiUrl => 'API-URL (optional)';

  @override
  String get addPrinterApiUrlHelp =>
      'Nur für einen anderen Port oder einen Reverse-Proxy.';

  @override
  String get addPrinterTokenOptional => 'API-Token (optional)';

  @override
  String get addPrinterApiKey => 'API-Schlüssel';

  @override
  String get addPrinterPassword => 'Passwort oder API-Schlüssel';

  @override
  String get addPrinterAccessToken => 'Zugriffstoken';

  @override
  String get addPrinterUsername => 'Benutzername';

  @override
  String get addPrinterUsernameHelp => 'Leer lassen für maker.';

  @override
  String get addPrinterRevealSecret => 'Schlüssel oder Token anzeigen';

  @override
  String get addPrinterHideSecret => 'Schlüssel oder Token ausblenden';

  @override
  String get addPrinterConnectionNoteHttp =>
      'Der Server prüft die Verbindung vor dem Speichern. Eine falsche Adresse oder ein falscher Schlüssel wird gemeldet, und nichts wird angelegt.';

  @override
  String get addPrinterErrConnectionHttp =>
      'Verbindung zum Drucker fehlgeschlagen. Prüfe die Adresse und den Schlüssel oder Token.';

  @override
  String get addPrinterErrOctoprintKey =>
      'OctoPrint hat den API-Schlüssel nicht akzeptiert. Kopiere einen Benutzer- oder Anwendungsschlüssel aus den Einstellungen.';

  @override
  String addPrinterErrOctoprintPermissions(String permissions) {
    return 'Dem OctoPrint-Schlüssel fehlen Berechtigungen: $permissions.';
  }

  @override
  String get editPrinterPowerWatts => 'Leistung beim Drucken (W)';

  @override
  String get editPrinterPowerWattsHelp =>
      'Durchschnittliche Aufnahme für die Energieschätzung. Leer lassen für keine.';

  @override
  String get editPrinterPowerWattsInvalid =>
      'Gib eine Zahl von 0 bis 10000 ein';

  @override
  String get controllerMoveUnsupported =>
      'Die Firmware dieses Druckers nimmt keine Bewegungsbefehle an.';

  @override
  String get controllerNoTargetControl =>
      'Die Firmware dieses Druckers nimmt hier keine Zieltemperatur an.';

  @override
  String get cameraNotSetUp =>
      'Für diesen Drucker ist keine Kamera eingerichtet';

  @override
  String get pfmUpload => 'Datei hochladen';

  @override
  String get pfmUploading => 'Hochladen…';

  @override
  String get pfmUploadUnsupported =>
      'Nur G-Code-, BGCode- und 3MF-Dateien können an einen Drucker gesendet werden';

  @override
  String pfmUploaded(String name) {
    return '$name hochgeladen';
  }

  @override
  String get pfmUploadExistsTitle => 'Schon auf dem Drucker';

  @override
  String pfmUploadExistsBody(String name) {
    return '$name liegt schon in diesem Ordner.';
  }

  @override
  String get pfmKeepBoth => 'Beide behalten';

  @override
  String get pfmReplace => 'Ersetzen';

  @override
  String get pfmKeepBothDesc =>
      'Speichert die neue Datei als nummerierte Kopie.';

  @override
  String get pfmReplaceDesc => 'Überschreibt die Datei auf dem Drucker.';

  @override
  String get pfmPrint => 'Drucken';

  @override
  String get pfmPrintConfirmTitle => 'Druck starten?';

  @override
  String pfmPrintConfirmBody(String file, String printer) {
    return '$file jetzt auf $printer drucken? Der Druck startet sofort nach der Bestätigung.';
  }

  @override
  String pfmPrintStarted(String file) {
    return '$file wird gedruckt';
  }

  @override
  String get demoServerBody => 'Welchen Server nutzt du?';

  @override
  String get demoBambuddyDesc => 'Bambu-Lab-Drucker';

  @override
  String get demoPrintbuddyDesc => 'Auch Klipper und OctoPrint';

  @override
  String editPrinterAbrasiveWearCost(String currency) {
    return 'Verschleißkosten für abrasive Filamente pro Druckstunde ($currency)';
  }

  @override
  String get editPrinterAbrasiveWearCostHelp =>
      'Für Filamente mit Carbon- oder Glasfaser (CF, GF): berechnet auf ihren Anteil am Druck. Leer: der normale Satz.';

  @override
  String queueTimeUpTo(String duration) {
    return 'bis zu $duration';
  }

  @override
  String get queueSortPosition => 'Position';

  @override
  String get queueSortSchedule => 'Zeitplan';

  @override
  String get queueSortPrintTime => 'Druckzeit';

  @override
  String get queueSortShortestFirst =>
      '„Kürzester Druckauftrag zuerst“ ist aktiv, deshalb bestimmt der Server die Reihenfolge.';

  @override
  String get queueTimesTitle => 'Druckzeit je Druckermodell';

  @override
  String get ctrlDryDryerSlots => 'Trocknerslots';

  @override
  String get ctrlDrySlotNotLoaded => 'nicht geladen';

  @override
  String get ctrlDrySlotBypass => 'Bypass';

  @override
  String ctrlDryAgoDays(int count) {
    return 'vor $count Tg.';
  }

  @override
  String ctrlDryAgoHours(int count) {
    return 'vor $count Std.';
  }

  @override
  String get ctrlDryPlanLoading => 'Empfohlene Einstellungen werden geladen …';

  @override
  String get ctrlDryPlanFailed =>
      'Die empfohlenen Einstellungen konnten nicht geladen werden, es gilt die Materialvorgabe';

  @override
  String get ctrlDryPlanNoSettings =>
      'Keine Spule im Trockner hat Trocknungseinstellungen, es gilt die Materialvorgabe';

  @override
  String ctrlDryOverLimit(int count, int temp, String slots) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$temp °C liegt über dem, was die Slots $slots vertragen',
      one: '$temp °C liegt über dem, was Slot $slots verträgt',
    );
    return '$_temp0';
  }

  @override
  String ctrlDryWantsTemp(String spool, int temp) {
    return '$spool braucht $temp °C und trocknet nur teilweise';
  }

  @override
  String ctrlDryWantsTempSlots(String slots, int temp) {
    return 'Die Slots $slots brauchen $temp °C und trocknen nur teilweise';
  }

  @override
  String ctrlDryTimeBy(int count, int hours, String slots) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$hours Std. bestimmen die Slots $slots',
      one: '$hours Std. bestimmt Slot $slots',
    );
    return '$_temp0';
  }

  @override
  String ctrlDryPullOut(int temp, String spools, int safeTemp) {
    return '$temp °C erfordert, dass das Filamentende von $spools aus dem AMS-Einlass gezogen wird; solange es geladen bleibt, bleibt der Trockner bei $safeTemp °C.';
  }

  @override
  String ctrlDryPullOutFirst(int temp) {
    return '$temp °C nutzen, ich ziehe es heraus';
  }

  @override
  String ctrlDryKeepLoaded(int temp) {
    return '$temp °C nutzen, geladen lassen';
  }

  @override
  String ctrlDryNotFullyDryable(String spool) {
    return 'Dieser AMS kann $spool nicht vollständig trocknen.';
  }

  @override
  String ctrlDryNoSettingsFor(String spool) {
    return 'Keine Trocknungseinstellungen für $spool, sie zählt nicht für die Temperatur.';
  }

  @override
  String ctrlDrySpoolSlot(String spool, int slot) {
    return '$spool (Slot $slot)';
  }

  @override
  String ctrlDrySlotN(int slot) {
    return 'Slot $slot';
  }

  @override
  String get ctrlDryStatNow => 'Aktuell';

  @override
  String ctrlDryLeft(String time) {
    return 'noch $time';
  }

  @override
  String ctrlDryOfTotal(String time) {
    return 'von $time';
  }

  @override
  String get ctrlDryRestart => 'Neu starten';

  @override
  String get ctrlDryRestartNotIdle =>
      'Der AMS hat den letzten Zyklus noch nicht beendet, der neue wurde nicht gestartet. Versuche es gleich noch einmal.';

  @override
  String ctrlDrySpools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Spulen',
      one: '$count Spule',
    );
    return '$_temp0';
  }

  @override
  String get ctrlDryStopTitle => 'Trocknen stoppen?';

  @override
  String ctrlDryStopBody(String ams) {
    return '$ams hört jetzt auf zu heizen und der Zyklus endet.';
  }

  @override
  String get ctrlDrySlotAssign => 'Öffnet den Slot, um eine Spule zuzuweisen';

  @override
  String get ctrlDryDryerSlotsUnknown =>
      'Der AMS hat noch nicht gemeldet, welche Slots sein Trockner heizt';

  @override
  String get ctrlDryRotate => 'Spulen beim Trocknen drehen';

  @override
  String get ctrlDryRotateUnavailable =>
      'Ein Slot in diesem AMS ist bis zum Werkzeugkopf geladen, daher können sich die Spulen nicht drehen. Ziehe zuerst das Filament zurück.';

  @override
  String get externalSlotsTitle => 'Externe Slots';

  @override
  String get externalSlotsEdit => 'Externe Slots benennen und verlinken';

  @override
  String get externalSlotsIntro =>
      'Gib jedem externen Eingang einen Namen und optional einen Link zur Seite des Geräts, das ihn speist (Zuführung, Trockner). Der Link öffnet sich im Blatt des Slots.';

  @override
  String get externalSlotNameLink => 'Name und Link';

  @override
  String get externalSlotName => 'Name';

  @override
  String get externalSlotLink => 'Link (optional)';

  @override
  String get externalSlotLinkInvalid =>
      'Gib eine Adresse an, die mit http:// oder https:// beginnt.';

  @override
  String get externalSlotSave => 'Speichern';

  @override
  String get externalSlotSaveFailed =>
      'Speichern fehlgeschlagen. Prüfe die Links und versuche es erneut.';

  @override
  String get externalSlotSaveError =>
      'Speichern fehlgeschlagen. Versuche es erneut.';

  @override
  String get externalSlotLoadFailed =>
      'Namen konnten nicht geladen werden. Versuche es erneut.';

  @override
  String externalSlotOpen(String name) {
    return '$name öffnen';
  }

  @override
  String get externalSlotHasLink => 'Hat einen Link';

  @override
  String sliceMixedHeading(int count) {
    return 'Gemischtes Filament · $count';
  }

  @override
  String get sliceMixedHint =>
      'Gedruckt durch abwechselnde dünne Schichten der Filamente oben. In keinem Slot geladen.';

  @override
  String sliceMixedSlot(String n) {
    return 'Slot $n';
  }

  @override
  String get sliceMixedTuned => 'Angepasst';

  @override
  String get sliceMixedUnused => 'Nicht auf dieser Platte';

  @override
  String sliceMixedTuneTitle(String n) {
    return 'Slot $n anpassen';
  }

  @override
  String sliceMixedShareOf(String name) {
    return 'Anteil von $name';
  }

  @override
  String sliceMixedRemainder(String name, int percent) {
    return '$name: $percent% (der Rest)';
  }

  @override
  String sliceMixedGradientStart(String name) {
    return 'Anfang · $name';
  }

  @override
  String sliceMixedGradientEnd(String name) {
    return 'Ende · $name';
  }

  @override
  String get sliceMixedMinShare => 'Jedes Filament behält mindestens 1 %.';

  @override
  String get sliceMixedBefore => 'Vorher';

  @override
  String get sliceMixedAfter => 'Neu';

  @override
  String get sliceMixedReset => 'Zurücksetzen';

  @override
  String get sliceMixedSave => 'Speichern';

  @override
  String get sliceMixedTune => 'Anpassen';

  @override
  String get sliceMixedSublayerOff =>
      'Verlaufsmischungen werden als abwechselnde 50/50-Schichten gedruckt, wenn Mischfarben-Unterschichten aus sind.';

  @override
  String get sliceMixedTurnOn => 'Einschalten';

  @override
  String get sliceMixedVariableLayer =>
      'Die Mischfarben-Unterschicht ist aktiv. Mit variabler Schichthöhe kann sie die Druckqualität beeinträchtigen.';

  @override
  String get sliceMixedOrca =>
      'OrcaSlicer kann gemischte Filamente nicht slicen. Stelle den Slicer in den Einstellungen auf Bambu Studio um, um dieses Projekt zu slicen.';

  @override
  String sliceMixedShare(String name, int percent) {
    return '$name $percent %';
  }

  @override
  String sliceMixedGradientRecipe(String from, String to, int start, int end) {
    return '$from → $to, $start % → $end %';
  }

  @override
  String sliceFilamentSettingsOpen(String slot) {
    return 'Filamenteinstellungen: $slot';
  }

  @override
  String sliceFilamentSettingsTitle(String slot) {
    return '$slot: Einstellungen';
  }

  @override
  String get sliceFilamentSettingsHint =>
      'Nur für dieses Slicing. Leere Felder behalten den Wert des Profils.';

  @override
  String sliceFilamentSettingsUseFile(int count) {
    return 'Filamenteinstellungen aus der Datei verwenden ($count)';
  }

  @override
  String get sliceFilamentSettingsUseFileHint =>
      'Was der Ersteller der Datei für dieses Filament geändert hat, abgestimmt auf den Drucker, für den die Datei gemacht wurde. Ein eingegebener Wert hat Vorrang.';

  @override
  String sliceFilamentSettingsFileValue(String value) {
    return 'Datei: $value';
  }

  @override
  String sliceFilamentSettingsUseFileValue(
    String setting,
    String value,
    String slot,
  ) {
    return '$setting aus der Datei ($value) für $slot verwenden';
  }

  @override
  String get sliceFilamentSettingsFromPreset => 'Aus dem Profil';

  @override
  String get sliceFilamentSettingsNotNumber => 'Zahl eingeben';

  @override
  String get sliceFilamentSettingsNotWhole => 'Ganze Zahl eingeben';

  @override
  String sliceFilamentSettingsRange(String min, String max) {
    return 'Von $min bis $max';
  }

  @override
  String sliceFilamentSettingsRangeAbove(String min, String max) {
    return 'Mehr als $min, bis $max';
  }

  @override
  String get sliceFilamentSettingsReset => 'Zurücksetzen';

  @override
  String sliceFilamentSettingsResetField(String setting) {
    return '$setting zurücksetzen';
  }

  @override
  String get sliceFilamentSettingsSave => 'Speichern';

  @override
  String get sliceFilamentSettingNozzleTemperature => 'Düsentemperatur';

  @override
  String get sliceFilamentSettingNozzleTemperatureFirstLayer =>
      'Düsentemperatur, erste Schicht';

  @override
  String get sliceFilamentSettingFlowRatio => 'Flussverhältnis';

  @override
  String get sliceFilamentSettingRetractionLength => 'Rückzugslänge';

  @override
  String get sliceFilamentSettingMaxVolumetricSpeed =>
      'Maximale volumetrische Geschwindigkeit';

  @override
  String get certProblemTitle => 'Zertifikatsproblem';

  @override
  String get certCauseWrongAddress =>
      'Das Zertifikat gilt für eine andere Adresse';

  @override
  String get certCauseExpired => 'Das Zertifikat ist abgelaufen';

  @override
  String get certCauseNotYetValid => 'Das Zertifikat ist noch nicht gültig';

  @override
  String get certCauseIncompleteChain =>
      'Der Server sendet nicht die vollständige Zertifikatskette';

  @override
  String get certCauseUnknownIssuer =>
      'Dieses Telefon vertraut dem Aussteller nicht';

  @override
  String certHintWrongAddress(String name, String host) {
    return 'Der Server sendet ein Zertifikat für $name. Du hast dich mit $host verbunden. Verwende stattdessen diesen Namen.';
  }

  @override
  String get certHintWrongAddressNoName =>
      'Das Zertifikat wurde für einen anderen Namen ausgestellt als den, mit dem du dich verbunden hast. Verwende den Namen aus dem Zertifikat.';

  @override
  String get certHintIncompleteChain =>
      'Der Server sendet nur sein eigenes Zertifikat. Er sollte die ganze Kette mitsenden: nimm fullchain.pem statt cert.pem.';

  @override
  String get certHintUnknownIssuer =>
      'Ist es deine eigene Zertifizierungsstelle, importiere ihr Zertifikat. Auch eine öffentliche Stelle kann scheitern, wenn der Server sein Zwischenzertifikat weglässt.';

  @override
  String certHintExpired(String date) {
    return 'Es ist am $date abgelaufen. Prüfe den Server und die Uhr dieses Telefons.';
  }

  @override
  String certHintNotYetValid(String date) {
    return 'Es wird am $date gültig. Prüfe die Uhr dieses Telefons.';
  }

  @override
  String get certHintOther =>
      'Dieses Telefon konnte das Zertifikat nicht prüfen. Vergleiche es mit dem erwarteten.';

  @override
  String get certSheetSent => 'Was der Server gesendet hat';

  @override
  String get certIssuedTo => 'Ausgestellt für';

  @override
  String get certIssuedBy => 'Ausgestellt von';

  @override
  String get certValid => 'Gültig';

  @override
  String get certFingerprint => 'Fingerabdruck (SHA-256)';

  @override
  String get certCopyFingerprint => 'Fingerabdruck kopieren';

  @override
  String get certFingerprintCopied => 'Fingerabdruck kopiert';

  @override
  String get certViewNote =>
      'Ein Zertifikat anzusehen heißt nicht, ihm zu vertrauen.';

  @override
  String get certUnavailable =>
      'Das Zertifikat konnte nicht vom Server gelesen werden.';

  @override
  String get certHintClock => 'Prüfe den Server und die Uhr dieses Telefons.';

  @override
  String get queueSettingsWakeTitle =>
      'Drucker einschalten, der auf die Platte wartet';

  @override
  String get queueSettingsWakeDesc =>
      'Für einen Auftrag, der auf einen Drucker eingereiht ist. Aus: Ein ausgeschalteter Drucker bleibt aus, bis die Platte bestätigt ist. An: Er wird trotzdem eingeschaltet, zum Beispiel um die Platte per Kamera zu prüfen.';

  @override
  String get archiveSettingsTitle => 'Archiv';

  @override
  String get serverSettingsArchiveSubtitle => 'Zeitraffer auf dem Drucker';

  @override
  String get archiveDeleteTimelapseTitle => 'Zeitraffer vom Drucker löschen';

  @override
  String get archiveDeleteTimelapseDesc =>
      'Ein Zeitraffer wird aus dem Speicher des Druckers gelöscht, sobald er im Archiv liegt und seine Größe geprüft ist. Aus lässt die Videos auf dem Drucker.';

  @override
  String get sliceOnePerPlate => 'Eine Datei pro Druckplatte';

  @override
  String get sliceOnePerPlateHint =>
      'Jede Druckplatte als eigene, nummerierte Datei.';

  @override
  String get sliceAllPlatesSeparateHint =>
      'Die Filamente decken jeden Slot des Projekts ab.';

  @override
  String sliceAllPlatesSeparate(int count) {
    return '$count Druckplatten als einzelne Dateien slicen';
  }

  @override
  String sliceDoneFiles(int count) {
    return 'Als $count Dateien gespeichert';
  }

  @override
  String get queueEditAlsoPrintOn => 'Auch drucken auf';

  @override
  String sliceObjectCount(int count) {
    return 'Änderungen: $count';
  }

  @override
  String get sliceObjectNoSource =>
      'Für dieses Archiv ist keine ungeslicte Quelldatei gespeichert. Die Geometriesteuerung ist nicht verfügbar.';

  @override
  String sliceObjectFallback(int index) {
    return 'Objekt $index';
  }

  @override
  String get sliceObjectsEmpty =>
      'Keine drehbaren Objekte in dieser Datei gefunden.';

  @override
  String sliceObjectRotationAxis(String axis) {
    return 'Drehung um die $axis-Achse in Grad';
  }

  @override
  String sliceObjectRotateMinus(String axis, int degrees) {
    return '$axis um −$degrees Grad drehen';
  }

  @override
  String sliceObjectRotatePlus(String axis, int degrees) {
    return '$axis um +$degrees Grad drehen';
  }

  @override
  String sliceObjectPositionAxis(String axis) {
    return 'Position $axis (Millimeter)';
  }

  @override
  String get sliceObjectReset => 'Objekt zurücksetzen';

  @override
  String get sliceObjectResetAll => 'Alle Änderungen zurücksetzen';

  @override
  String get sliceObjectRotate => 'Drehen';

  @override
  String get sliceObjectMove => 'Verschieben';

  @override
  String get sliceObjectDegreesHint =>
      'Drehungen verwenden Druckerkoordinaten in der Reihenfolge X, Y und dann Z. Positionsverschiebungen sind in Millimetern relativ zur Quelle angegeben.';

  @override
  String get sliceObjectOrientLocked =>
      'Die automatische Ausrichtung steuert die Drehungen bei der Vorschau und beim Slicen. Manuelle Drehungen werden vorübergehend ignoriert.';

  @override
  String get sliceObjectArrangeLocked =>
      'Die automatische Anordnung steuert die Platzierung bei der Vorschau und beim Slicen. Manuelle Verschiebungen werden vorübergehend ignoriert.';

  @override
  String get sliceObjects => 'Objekte drehen und verschieben';

  @override
  String get sliceObjectsDone => 'Fertig';

  @override
  String get sliceModelError => 'Das Modell konnte nicht geladen werden';

  @override
  String sliceModelHttpError(int status) {
    return 'Der Server hat die Modelldatei nicht geliefert ($status).';
  }

  @override
  String get labelGroupPrinter => 'Etikettendrucker';

  @override
  String get labelGroupSheet => 'Etikettenbogen, normaler Drucker';

  @override
  String get labelGroupAms => 'AMS-Halter';

  @override
  String get labelMoreOptions => 'Weitere Optionen';

  @override
  String get labelServerPrinterSetUp => 'Drucker des Servers einrichten';

  @override
  String get inventoryLabelsDymo99012 => 'DYMO 99012 / 99013 (89 × 36 mm)';

  @override
  String get inventoryLabelsDymo11352 => 'DYMO 11352 (54 × 25 mm)';

  @override
  String get inventoryLabelsDymoHint =>
      'Eine pro Seite; mit dem DYMO-Treiber drucken.';

  @override
  String get labelSheetPage4x6 => '4 × 6 Zoll';

  @override
  String stepLower(String step) {
    return 'Um $step senken';
  }

  @override
  String stepRaise(String step) {
    return 'Um $step erhöhen';
  }

  @override
  String stepDecrease(String step) {
    return 'Um $step verringern';
  }

  @override
  String stepIncrease(String step) {
    return 'Um $step erhöhen';
  }

  @override
  String get dryTempLess => 'Temperatur: um 1°C senken';

  @override
  String get dryTempMore => 'Temperatur: um 1°C erhöhen';

  @override
  String get dryTimeLess => 'Dauer: um eine Stunde verkürzen';

  @override
  String get dryTimeMore => 'Dauer: um eine Stunde verlängern';

  @override
  String get colorNameTeal => 'Petrol';

  @override
  String get colorWheelHint =>
      'Farbrad. Die Farbe lässt sich auch als HEX-Code eingeben';

  @override
  String pickerIconName(String icon) {
    String _temp0 = intl.Intl.selectLogic(icon, {
      'droplet': 'Tropfen',
      'flame': 'Flamme',
      'ruler': 'Lineal',
      'sparkles': 'Funkeln',
      'square': 'Quadrat',
      'cable': 'Kabel',
      'wrench': 'Schraubenschlüssel',
      'calendar': 'Kalender',
      'timer': 'Timer',
      'cog': 'Zahnrad',
      'fan': 'Lüfter',
      'zap': 'Blitz',
      'wind': 'Wind',
      'thermometer': 'Thermometer',
      'layers': 'Schichten',
      'box': 'Kiste',
      'target': 'Zielscheibe',
      'refreshcw': 'Aktualisieren',
      'settings': 'Einstellungen',
      'filter': 'Filter',
      'circledot': 'Punkt im Kreis',
      'globe': 'Globus',
      'link': 'Link',
      'externallink': 'Externer Link',
      'book': 'Buch',
      'filetext': 'Dokument',
      'home': 'Haus',
      'star': 'Stern',
      'heart': 'Herz',
      'bookmark': 'Lesezeichen',
      'shoppingcart': 'Einkaufswagen',
      'music': 'Musiknote',
      'video': 'Video',
      'image': 'Bild',
      'camera': 'Kamera',
      'map': 'Karte',
      'compass': 'Kompass',
      'coffee': 'Kaffee',
      'gift': 'Geschenk',
      'cloud': 'Wolke',
      'database': 'Datenbank',
      'folder': 'Ordner',
      'mail': 'Umschlag',
      'phone': 'Telefon',
      'user': 'Person',
      'users': 'Personen',
      'server': 'Server',
      'terminal': 'Terminal',
      'code': 'Code',
      'other': 'Symbol',
    });
    return '$_temp0';
  }

  @override
  String get sliceCopies => 'Kopien der Platte';

  @override
  String get sliceCopiesHint =>
      'Der Slicer ordnet sie auf einem Druckbett an. Fehler, wenn sie nicht passen.';

  @override
  String get sliceObjectCopiesLocked =>
      'Der Slicer ordnet die Kopien an, manuelle Verschiebungen werden ignoriert.';

  @override
  String get airPurifier => 'Luftreiniger';

  @override
  String get airPurifierFan => 'Lüfter';

  @override
  String airPurifierFanRpm(String rpm) {
    return '$rpm U/min';
  }

  @override
  String get airPurifierFilterUsed => 'Filter verbraucht';

  @override
  String get airPurifierModeMax => 'Max.';

  @override
  String get airPurifierModeStandard => 'Standard';

  @override
  String get airPurifierModeSilent => 'Leise';

  @override
  String get airPurifierModeOff => 'Aus';

  @override
  String get spoolbuddyTitle => 'SpoolBuddy';

  @override
  String get serverSettingsSpoolbuddySubtitle =>
      'Gewicht, ab dem gescannt wird';

  @override
  String get scanStartWeight => 'Scannen ab';

  @override
  String get scanStartWeightDesc =>
      'Leichteres wird ignoriert, z. B. eine Staubabdeckung.';

  @override
  String get scanStartWeightFailed => 'Gewicht konnte nicht gespeichert werden';

  @override
  String get scanStartWeightLess => 'Weniger Gewicht';

  @override
  String get scanStartWeightMore => 'Mehr Gewicht';

  @override
  String get spoolbuddyNone => 'Kein SpoolBuddy mit dieser Einstellung';

  @override
  String get liveviewChamber => 'Kammer';

  @override
  String liveviewNow(String camera) {
    return 'Live-Ansicht: $camera';
  }

  @override
  String liveviewSwitching(String camera) {
    return 'Wechsel zu $camera…';
  }

  @override
  String liveviewSwitched(String camera) {
    return 'Live-Ansicht: $camera. Bambu Studio und Handy haben auch gewechselt.';
  }

  @override
  String get liveviewNotConfirmed =>
      'Der Drucker hat den Wechsel nicht bestätigt. Vielleicht ist er beschäftigt.';

  @override
  String liveviewChangedElsewhere(String camera) {
    return 'Live-Ansicht anderswo gewechselt: $camera';
  }

  @override
  String get editPrinterDetectionCamera => 'Kamera für die Fehlererkennung';

  @override
  String get editPrinterDetectionCameraHelp =>
      'Die Erkennung läuft, solange diese Kamera in der Live-Ansicht ist.';

  @override
  String get editPrinterDetectionAtStart => 'Bei Drucken einschalten';

  @override
  String get editPrinterDetectionAtStartHelp =>
      'Bambu Studio und Handy wechseln mit.';

  @override
  String get aiDetectionPaused => 'Erkennung pausiert';

  @override
  String aiDetectionPausedWhy(String wanted, String live) {
    return 'Die Fehlererkennung nutzt die Kamera $wanted, live ist aber $live.';
  }

  @override
  String aiDetectionSwitchBack(String camera) {
    return 'Wechseln zu: $camera';
  }

  @override
  String aiDetectionReadLive(String camera) {
    return 'Erkennen mit: $camera';
  }

  @override
  String get aiDetectionReadLiveHelp => 'Die Live-Ansicht bleibt, wie sie ist.';

  @override
  String get plateCheckTitle => 'Plattenprüfung';

  @override
  String get plateCheckSwitch => 'Vor dem Druck prüfen';

  @override
  String get plateCheckSwitchHint =>
      'Liegt etwas auf der Platte, hält der Server den Druck an.';

  @override
  String get plateCheckEmpty => 'Die Platte sieht leer aus';

  @override
  String get plateCheckNotEmpty => 'Auf der Platte liegt etwas';

  @override
  String plateCheckDifference(String difference) {
    return 'Unterschied: $difference';
  }

  @override
  String plateCheckConfidence(String confidence) {
    return 'Sicherheit: $confidence';
  }

  @override
  String get plateCheckNow => 'Jetzt prüfen';

  @override
  String get plateCheckRunning => 'Platte wird geprüft';

  @override
  String get plateCheckEditArea => 'Bereich ändern';

  @override
  String plateCheckPhotos(int count, int max) {
    return 'Fotos der leeren Platte ($count von $max)';
  }

  @override
  String get plateCheckUnnamed => 'Ohne Namen';

  @override
  String get plateCheckAddPhoto => 'Foto hinzufügen';

  @override
  String get plateCheckFirstTitle => 'Fotografiere die leere Platte';

  @override
  String get plateCheckFirstBody =>
      'Nimm alles herunter. Der Server vergleicht die Platte vor jedem Druck mit diesem Foto.';

  @override
  String plateCheckNoPhotoFrom(String camera) {
    return 'Von dieser Kamera gibt es noch kein Foto: $camera';
  }

  @override
  String get plateCheckTakePhoto => 'Foto aufnehmen';

  @override
  String get plateCheckPhotoSaved => 'Foto gespeichert';

  @override
  String get plateCheckPhotoFailed =>
      'Das Foto konnte nicht gespeichert werden';

  @override
  String get plateCheckDeleteTitle => 'Dieses Foto löschen?';

  @override
  String get plateCheckDeleteBody =>
      'Der Server vergleicht die Platte dann nicht mehr damit.';

  @override
  String get plateCheckArea => 'Plattenbereich';

  @override
  String get plateCheckAreaHint =>
      'Ziehe den Rahmen oder seine Ecken so, dass er nur die Platte umfasst.';

  @override
  String plateCheckAreaLeft(int percent) {
    return 'Von links: $percent %';
  }

  @override
  String plateCheckAreaTop(int percent) {
    return 'Von oben: $percent %';
  }

  @override
  String plateCheckAreaWidth(int percent) {
    return 'Breite: $percent %';
  }

  @override
  String plateCheckAreaHeight(int percent) {
    return 'Höhe: $percent %';
  }

  @override
  String get plateCheckNotRun => 'Die Platte konnte nicht geprüft werden';

  @override
  String plateCheckFailedBody(String printer, String reason) {
    return '$printer druckt weiter. Grund: $reason';
  }

  @override
  String get plateCheckNoFrame => 'kein Bild von der Kamera';

  @override
  String get plateCheckBadFrame => 'das Kamerabild war nicht lesbar';

  @override
  String get plateCheckAnalysisFailed =>
      'das Bild konnte nicht ausgewertet werden';

  @override
  String get plateCheckNoAnalysis =>
      'auf dem Server ist keine Bildanalyse installiert';

  @override
  String get plateCheckNoPhoto => 'es gibt kein Foto der leeren Platte';

  @override
  String get plateCheckNoCameraPhoto =>
      'von der Live-Kamera gibt es noch kein Foto';

  @override
  String get plateCheckError => 'ein unerwarteter Fehler';

  @override
  String get plateCheckListChanged =>
      'Die Fotoliste wurde gerade aktualisiert. Versuche es erneut.';

  @override
  String widgetUntil(String time) {
    return 'bis $time';
  }

  @override
  String widgetStale(String hours) {
    return 'Daten von vor $hours Std.';
  }

  @override
  String widgetLastState(String state) {
    return 'Zuletzt: $state. Zum Aktualisieren tippen.';
  }

  @override
  String get widgetSettingsTitle => 'Widget';

  @override
  String get widgetSettingsAuto => 'Der gerade druckt';

  @override
  String get widgetSettingsPrinter => 'Drucker';

  @override
  String get widgetSettingsSave => 'Speichern';

  @override
  String get inventoryGroupSpools => 'Gleiche Spulen gruppieren';

  @override
  String get inventoryStockByColour => 'Bestand nach Farbe';
}
