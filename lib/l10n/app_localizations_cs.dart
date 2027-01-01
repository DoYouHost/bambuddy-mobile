// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Czech (`cs`).
class AppLocalizationsCs extends AppLocalizations {
  AppLocalizationsCs([String locale = 'cs']) : super(locale);

  @override
  String get printersTitle => 'Tiskárny';

  @override
  String get changeServer => 'Změnit server';

  @override
  String get sessionExpired => 'Relace vypršela – přihlaste se znovu';

  @override
  String get signInRequiredTitle => 'Přihlaste se znovu';

  @override
  String get signInRequiredBody =>
      'Server odmítl uložené heslo, proto ho aplikace přestala zkoušet – opakované pokusy vedou k zablokování účtu. Přihlaste se znovu a zadejte nové heslo, pokud se změnilo.';

  @override
  String get signInRequiredAction => 'Přihlásit se';

  @override
  String get signInRequiredTwoFactorBody =>
      'Váš účet nyní vyžaduje druhý faktor, který aplikace na pozadí nemůže zadat. Proto se přestala sama přihlašovat. Přihlaste se znovu a zadejte kód.';

  @override
  String get signInRequiredMissingBody =>
      'Aktualizace zabezpečení nebo obnovení zálohy zneplatnily klíč, kterým bylo zašifrováno uložené přihlášení. Ostatní data zůstala zachována.';

  @override
  String get serverUnreachableStale =>
      'Server je nedostupný – data mohou být zastaralá';

  @override
  String get wsReconnecting => 'Živé spojení chybí – obnova každých 5 s';

  @override
  String get connLive => 'Živě';

  @override
  String get connLiveTooltip => 'Aktualizace v reálném čase přes WebSocket';

  @override
  String get connPolling => 'Pravidelná obnova';

  @override
  String get connPollingTooltip =>
      'Živé spojení chybí – obnova každých 5 s (REST)';

  @override
  String get connectFailed => 'Nepodařilo se připojit k serveru';

  @override
  String get filePickerFailed => 'Nepodařilo se otevřít výběr souboru';

  @override
  String get retry => 'Zkusit znovu';

  @override
  String get back => 'Zpět';

  @override
  String get searchPrinters => 'Hledat tiskárny…';

  @override
  String get noPrinters => 'Žádné tiskárny – přidejte je na serveru';

  @override
  String noSearchResults(String query) {
    return 'Žádné výsledky pro „$query“';
  }

  @override
  String get noPrintersMatchFilters =>
      'Aktuálním filtrům neodpovídá žádná tiskárna';

  @override
  String get dashboardFilters => 'Filtry a řazení';

  @override
  String get filterStatus => 'Stav';

  @override
  String get filtersClear => 'Vymazat';

  @override
  String get hideOffline => 'Skrýt odpojené';

  @override
  String get statusAll => 'Všechny';

  @override
  String get statusPrinting => 'Tiskne';

  @override
  String get statusIdle => 'Nečinná';

  @override
  String get statusPaused => 'Pozastaveno';

  @override
  String get statusFinished => 'Dokončeno';

  @override
  String get statusErrorFilter => 'Chyba';

  @override
  String get statusOfflineFilter => 'Odpojená';

  @override
  String get addPrinterTitle => 'Přidat tiskárnu';

  @override
  String get addPrinterName => 'Název';

  @override
  String get addPrinterIp => 'IP adresa';

  @override
  String get addPrinterSerial => 'Sériové číslo';

  @override
  String get addPrinterAccessCode => 'Přístupový kód';

  @override
  String get addPrinterRevealAccessCode => 'Zobrazit přístupový kód';

  @override
  String get addPrinterHideAccessCode => 'Skrýt přístupový kód';

  @override
  String get addPrinterModel => 'Model';

  @override
  String get addPrinterModelOptional => 'Volitelné';

  @override
  String get addPrinterModelNone => 'Nenastaveno';

  @override
  String get addPrinterLocation => 'Umístění';

  @override
  String get addPrinterLocationOptional => 'Volitelné';

  @override
  String get printerLocationsManage => 'Spravovat umístění';

  @override
  String get addPrinterSubmit => 'Přidat tiskárnu';

  @override
  String get addPrinterConnectionNote =>
      'Server před uložením ověří spojení. Při chybné IP adrese nebo přístupovém kódu zobrazí chybu a nic nevytvoří.';

  @override
  String get addPrinterRequiredField => 'Povinné';

  @override
  String get addPrinterSuccess => 'Tiskárna přidána';

  @override
  String get addPrinterErrConnection =>
      'Nepodařilo se připojit k tiskárně. Zkontrolujte IP adresu, sériové číslo a přístupový kód a ověřte, že je zapnutý režim pouze LAN.';

  @override
  String get addPrinterErrDuplicate =>
      'Tiskárna s tímto sériovým číslem již existuje';

  @override
  String get addPrinterErrForbidden => 'Nemáte oprávnění přidávat tiskárny';

  @override
  String get addPrinterErrGeneric =>
      'Tiskárnu se nepodařilo přidat. Zkuste to znovu.';

  @override
  String get addPrinterAutoArchive => 'Automaticky archivovat dokončené tisky';

  @override
  String get editPrinterTitle => 'Upravit tiskárnu';

  @override
  String get editPrinterSubmit => 'Uložit změny';

  @override
  String get editPrinterSaved => 'Tiskárna uložena';

  @override
  String get editPrinterSerialLocked => 'Sériové číslo nelze změnit';

  @override
  String get editPrinterAccessCodeKeep =>
      'Ponechte prázdné pro zachování stávajícího kódu';

  @override
  String get editPrinterMaintenance => 'Režim údržby';

  @override
  String get editPrinterMaintenanceHelp =>
      'Pozastaví spojení, úlohy ve frontě a oznámení pro tuto tiskárnu.';

  @override
  String editPrinterWearCost(String currency) {
    return 'Náklady na opotřebení za hodinu tisku ($currency)';
  }

  @override
  String get editPrinterWearCostHelp =>
      'Přičítají se pouze k novým tiskům. Vypnete je ponecháním prázdného pole.';

  @override
  String get editPrinterWearCostInvalid => 'Zadejte číslo od 0 do 100000';

  @override
  String get editPrinterPreflightWarning =>
      'Některé kontroly spojení selhaly. Tiskárna se může zobrazovat jako odpojená. Projděte kontroly níže, opravte možné příčiny nebo ji přesto uložte.';

  @override
  String get editPrinterSaveAnyway => 'Přesto uložit';

  @override
  String get addPrinterScanTitle => 'Najít tiskárny v síti';

  @override
  String get addPrinterSubnet => 'Podsíť k prohledání';

  @override
  String get addPrinterScanButton => 'Vyhledat tiskárny v podsíti';

  @override
  String get addPrinterDiscoverNetwork => 'Vyhledat tiskárny v síti';

  @override
  String addPrinterScanning(int scanned, int total) {
    return 'Vyhledávání… $scanned/$total';
  }

  @override
  String get addPrinterScanningPlain => 'Vyhledávání…';

  @override
  String get addPrinterScanNoResults => 'Žádné tiskárny nenalezeny';

  @override
  String get addPrinterScanError => 'Vyhledávání selhalo. Zkuste to znovu.';

  @override
  String get addPrinterSubnetCustomOption => 'Vlastní podsíť…';

  @override
  String get addPrinterSubnetCustomLabel => 'Vlastní podsíť (CIDR)';

  @override
  String get addPrinterSubnetDockerNote =>
      'Zjištěn Docker. Zadejte podsíť tiskárny v zápisu CIDR. Vyžaduje network_mode: host v docker-compose.yml.';

  @override
  String get addPrinterSubnetCustomNote =>
      'Vlastní podsíť použijte, pokud je tiskárna v jiné síti než server. Porty FTP (990) a MQTT (8883) musí být dostupné přes směrované spojení.';

  @override
  String get addPrinterDiagnostic => 'Spustit diagnostiku';

  @override
  String get addPrinterDiagnosticRunning => 'Probíhá diagnostika…';

  @override
  String get addPrinterDiagnosticError =>
      'Diagnostika selhala. Zkuste to znovu.';

  @override
  String get diagOverallOk => 'Všechny kontroly prošly';

  @override
  String get diagOverallWarnings => 'Dokončeno s upozorněními';

  @override
  String get diagOverallProblems => 'Nalezeny problémy';

  @override
  String get diagCheckPortMqtt => 'Port MQTT (8883)';

  @override
  String get diagCheckPortFtps => 'Port FTPS (990)';

  @override
  String get diagCheckPortRtsps => 'Port kamery (322)';

  @override
  String get diagCheckNetworkMode => 'Síťový režim';

  @override
  String get diagCheckSubnet => 'Dostupnost podsítě';

  @override
  String get diagCheckMqttAuth => 'Přihlašovací údaje MQTT';

  @override
  String get diagCheckDeveloperMode => 'Vývojářský režim / LAN';

  @override
  String get changeServerQuestion => 'Změnit server?';

  @override
  String get changeServerWarning =>
      'Uložený profil a přihlašovací údaje budou odstraněny.';

  @override
  String get cancel => 'Zrušit';

  @override
  String get clear => 'Vymazat';

  @override
  String get change => 'Změnit';

  @override
  String get noActivePrints => 'Žádné probíhající tisky';

  @override
  String printingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tiskne $count tiskáren',
      few: 'Tisknou $count tiskárny',
      one: 'Tiskne $count tiskárna',
    );
    return '$_temp0';
  }

  @override
  String get nextAvailableLabel => 'Další volná: ';

  @override
  String get tempNozzle => 'Tryska';

  @override
  String get tempBed => 'Podložka';

  @override
  String get tempChamber => 'Komora';

  @override
  String tempNozzleNumbered(String n) {
    return 'Tryska $n';
  }

  @override
  String get ctrlFanPart => 'Ventilátor chlazení výtisku';

  @override
  String get ctrlFanAux => 'Pomocný ventilátor';

  @override
  String get ctrlFanAux2 => 'Levý pomocný ventilátor';

  @override
  String get ctrlFanChamber => 'Ventilátor komory';

  @override
  String get ctrlFanExhaust => 'Odtahový ventilátor';

  @override
  String get ctrlFanPartShort => 'Výtisk';

  @override
  String get ctrlFanAuxShort => 'Pomocný';

  @override
  String get ctrlFanAux2Short => 'Pomocný L';

  @override
  String get ctrlFanChamberShort => 'Komora';

  @override
  String get ctrlFanExhaustShort => 'Odtah';

  @override
  String get ctrlFanPartLabel => 'Chlazení výtisku';

  @override
  String get ctrlFanAuxLabel => 'Pomocný';

  @override
  String get ctrlFanAux2Label => 'Levý pomocný';

  @override
  String get ctrlFanChamberLabel => 'Komora';

  @override
  String get ctrlFanExhaustLabel => 'Odtah';

  @override
  String get ctrlSpeed => 'Rychlost';

  @override
  String get ctrlLight => 'Osvětlení komory';

  @override
  String get ctrlAirduct => 'Vzduchový kanál';

  @override
  String get ctrlAirductCooling => 'Chlazení';

  @override
  String get ctrlAirductHeating => 'Ohřev';

  @override
  String get ctrlAirductPrintTitle => 'Přepnout režim komory během tisku?';

  @override
  String get ctrlAirductPrintBody =>
      'Přepnutím mezi ohřevem a chlazením během tisku změníte teplotu tisku, což ho může zničit.';

  @override
  String get ctrlOff => 'Vypnuto';

  @override
  String get ctrlSet => 'Nastavit';

  @override
  String get ctrlActivate => 'Aktivovat';

  @override
  String get ctrlNozzleActive => 'Aktivní';

  @override
  String get amsDryer => 'Sušička';

  @override
  String get ctrlDry => 'Sušit';

  @override
  String get ctrlDrying => 'Sušení';

  @override
  String get ctrlDryNotRunning => 'Neběží';

  @override
  String get ctrlDryNotRunningHint =>
      'Tiskárna má nastavený časovač sušení, ale neodpočítává ho a AMS nehlásí sušení. Cyklus se nespustil nebo byl pozastaven, například kvůli limitu příkonu nebo právě probíhajícímu tisku.';

  @override
  String get ctrlDryStart => 'Spustit';

  @override
  String get ctrlDryFilament => 'Filament';

  @override
  String get ctrlDryTemp => 'Teplota';

  @override
  String get ctrlDryDuration => 'Doba trvání';

  @override
  String ctrlDryHours(int h) {
    return '$h h';
  }

  @override
  String get ctrlDryAutoIdle => 'Automatické sušení při vysoké vlhkosti.';

  @override
  String get ctrlDryAutoQueue => 'Automatické sušení mezi tisky ve frontě.';

  @override
  String get ctrlDryAutoWhilePrinting => 'Také během tisku.';

  @override
  String get ctrlDryStartWhen => 'Čas spuštění';

  @override
  String get ctrlDryStartNow => 'Nyní';

  @override
  String get ctrlDryStartAfter => 'Později';

  @override
  String get ctrlDryStartAt => 'V určený čas';

  @override
  String get ctrlDryPickTime => 'Vybrat čas';

  @override
  String get ctrlDrySchedule => 'Naplánovat';

  @override
  String get ctrlDryScheduled => 'Sušení naplánováno';

  @override
  String get ctrlDryScheduleTimePast => 'Vyberte čas v budoucnosti';

  @override
  String ctrlDryScheduledFor(String time) {
    return 'Sušení v $time';
  }

  @override
  String get ctrlDryScheduledAsap => 'Sušení naplánováno, čeká na tiskárnu';

  @override
  String get ctrlDryScheduleCancel => 'Zrušit naplánované sušení';

  @override
  String get ctrlDryScheduleDismiss => 'Zavřít';

  @override
  String ctrlDryScheduleFailed(String reason) {
    return 'Naplánované sušení selhalo: $reason';
  }

  @override
  String get ctrlDryScheduleFailedUnknown => 'neznámá chyba';

  @override
  String get ctrlDryWaitPower => 'Připojte napájecí adaptér AMS';

  @override
  String get ctrlDryWaitRetract => 'Vytáhněte filament z výstupu AMS';

  @override
  String get ctrlDryWaitBlocked => 'AMS nyní nemůže spustit sušení';

  @override
  String get ctrlDryWaitAmsNotFound => 'Čekání na rozpoznání AMS';

  @override
  String get ctrlDryWaitOffline => 'Čekání na připojení tiskárny';

  @override
  String get ctrlDryWaitBusy => 'Čekání na uvolnění tiskárny';

  @override
  String get ctrlDryWaitAlreadyDrying => 'Čekání na dokončení aktuálního cyklu';

  @override
  String get ctrlDryWaitInterrupted =>
      'Přerušeno, obnoví se po uvolnění tiskárny';

  @override
  String get ctrlMove => 'Pohyb';

  @override
  String get ctrlMoveHome => 'Výchozí poloha os';

  @override
  String get ctrlMoveHomeStarted => 'Najíždění do výchozí polohy';

  @override
  String get ctrlMoveStep => 'Krok';

  @override
  String get ctrlMoveZ => 'Z';

  @override
  String get ctrlMoveZUp => 'Nahoru';

  @override
  String get ctrlMoveZDown => 'Dolů';

  @override
  String get ctrlMoveZUnknownDirection =>
      'Směr osy Z u této tiskárny závisí na verzi serveru, kterou se nepodařilo ověřit. Pohyby osy Z jsou proto vypnuté. Aktualizujte server nebo tento panel znovu otevřete, až bude dostupný.';

  @override
  String get ctrlMoveZNoModel =>
      'Tato tiskárna nemá v Bambuddy nastavený model. Aplikace proto neví, zda osa Z pohybuje podložkou, nebo tiskovou hlavou, a pohyby osy Z jsou vypnuté. Pro jejich použití nastavte model tiskárny v Bambuddy.';

  @override
  String get ctrlMoveExtrude => 'Vytlačit';

  @override
  String get ctrlMoveRetract => 'Zatáhnout';

  @override
  String get ctrlMoveLength => 'Délka';

  @override
  String ctrlMoveMm(int d) {
    return '$d mm';
  }

  @override
  String ctrlMoveAxisPlus(String axis) {
    return 'Pohyb osy $axis v kladném směru';
  }

  @override
  String ctrlMoveAxisMinus(String axis) {
    return 'Pohyb osy $axis v záporném směru';
  }

  @override
  String get ctrlPause => 'Pozastavit';

  @override
  String get ctrlResume => 'Pokračovat';

  @override
  String get ctrlStop => 'Zastavit';

  @override
  String get ctrlStopConfirmTitle => 'Zastavit tisk?';

  @override
  String get ctrlStopConfirmBody =>
      'Aktuální tisk bude zrušen. Nelze v něm pokračovat.';

  @override
  String get ctrlForbidden => 'Nemáte oprávnění ovládat tuto tiskárnu';

  @override
  String get ctrlFailed => 'Příkaz se nepodařilo odeslat';

  @override
  String get skipObjectsTitle => 'Přeskočit objekty';

  @override
  String get skipObjectsSkip => 'Přeskočit';

  @override
  String get skipObjectsSkippedTag => 'Přeskočeno';

  @override
  String skipObjectsSkippedToast(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Přeskočeno $count objektů',
      few: 'Přeskočeny $count objekty',
      one: 'Objekt „$names“ přeskočen',
    );
    return '$_temp0';
  }

  @override
  String skipObjectsConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Přeskočit $count objektů?',
      few: 'Přeskočit $count objekty?',
      one: 'Přeskočit tento objekt?',
    );
    return '$_temp0';
  }

  @override
  String skipObjectsConfirmBody(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Objekty „$names“ budou po zbytek tisku vynechány. Tuto akci nelze vrátit.',
      few:
          'Objekty „$names“ budou po zbytek tisku vynechány. Tuto akci nelze vrátit.',
      one:
          'Objekt „$names“ bude po zbytek tisku vynechán. Tuto akci nelze vrátit.',
    );
    return '$_temp0';
  }

  @override
  String skipObjectsSelectedCount(int count) {
    return 'Vybráno: $count';
  }

  @override
  String get skipObjectsSelectHint =>
      'Klepnutím na objekt nahoře nebo dole ho vyberete k přeskočení';

  @override
  String get skipObjectsMatchInfo => 'Porovnejte ID s displejem tiskárny';

  @override
  String get skipObjectsMatchHint =>
      'Displej tiskárny zobrazuje ID objektů na tiskové podložce';

  @override
  String skipObjectsCounter(int skipped, int total) {
    return 'Přeskočeno: $skipped/$total';
  }

  @override
  String skipObjectsActiveCount(int count) {
    return 'Aktivní: $count';
  }

  @override
  String skipObjectsWaitForLayer(int layer) {
    return 'Přeskakování je dostupné od 2. vrstvy (nyní vrstva $layer)';
  }

  @override
  String get skipObjectsEmpty => 'Žádné tisknutelné objekty';

  @override
  String get skipObjectsEmptyHint =>
      'Objekty se načítají při zahájení tisku. Pokud tisk právě běží, načtěte je znovu.';

  @override
  String get skipObjectsReload => 'Načíst znovu';

  @override
  String get skipObjectsLoadFailed =>
      'Tisknutelné objekty se nepodařilo načíst.';

  @override
  String get speedSilent => 'Tichý';

  @override
  String get speedStandard => 'Standardní';

  @override
  String get speedSport => 'Sportovní';

  @override
  String get speedLudicrous => 'Šílený';

  @override
  String get smartPlugOn => 'Zapnuto';

  @override
  String get smartPlugOff => 'Vypnuto';

  @override
  String get smartPlugUnreachable => 'Nedostupná';

  @override
  String get smartPlugMonitorOnly => 'Pouze sledování';

  @override
  String get smartPlugCantPowerOff =>
      'Během tisku nelze vypnout napájení tiskárny';

  @override
  String get smartPlugOffConfirmTitle => 'Vypnout napájení?';

  @override
  String get smartPlugOffConfirmBody =>
      'Napájení tiskárny bude okamžitě přerušeno.';

  @override
  String get smartPlugTurnOff => 'Vypnout';

  @override
  String get smartPlugOnConfirmTitle => 'Zapnout napájení?';

  @override
  String get smartPlugOnConfirmBody => 'Napájení tiskárny bude zapnuto.';

  @override
  String get smartPlugTurnOn => 'Zapnout';

  @override
  String powerWatts(int watts) {
    return '$watts W';
  }

  @override
  String get totalPowerTooltip => 'Celkový příkon všech zásuvek';

  @override
  String get powerBreakdownTitle => 'Příkon';

  @override
  String get powerUnassignedPlugs => 'Nepřiřazené k tiskárně';

  @override
  String get plugStateOn => 'Zapnuto';

  @override
  String get plugStateOff => 'Vypnuto';

  @override
  String get queueEmpty => 'Fronta je prázdná';

  @override
  String get queueAmsFromSlicer => 'AMS ze sliceru';

  @override
  String queueColorSubstitution(int slot, String got, String wanted) {
    return 'Slot $slot tiskl barvou $got, soubor požaduje $wanted';
  }

  @override
  String queueColorSubstitutionSlots(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count slotů',
      few: '$count sloty',
      one: '$count slot',
    );
    return '$_temp0';
  }

  @override
  String get queueColorSubstitutionTitle => 'Vytištěno jinou barvou';

  @override
  String get queueColorSubstitutionWhy =>
      'Nebyla vložena cívka v barvě požadované souborem nebo byl slot vybrán ručně.';

  @override
  String queueColorSubstitutionSlot(int slot) {
    return 'Slot $slot';
  }

  @override
  String get queueColorSubstitutionPrinted => 'Vytištěno barvou';

  @override
  String get queueColorSubstitutionWanted => 'Soubor požaduje';

  @override
  String queueAnyOfModels(String models) {
    return 'Libovolný z modelů: $models';
  }

  @override
  String get queueDeleteTitle => 'Odebrat z fronty?';

  @override
  String get queueDeleteBody => 'Položka bude odebrána z tiskové fronty.';

  @override
  String get queueDeleteConfirm => 'Odebrat';

  @override
  String get queueStart => 'Spustit nyní';

  @override
  String get queueStartNext => 'Spustit jako další';

  @override
  String get queueCancel => 'Zrušit';

  @override
  String get queueStop => 'Zastavit tisk';

  @override
  String get queueStopTitle => 'Zastavit tento tisk?';

  @override
  String get queueStopBody =>
      'Tiskárna přestane tisknout a položka opustí frontu. V rozpracovaném tisku nelze pokračovat.';

  @override
  String get queueStopConfirm => 'Zastavit tisk';

  @override
  String get queueRemove => 'Odebrat z fronty';

  @override
  String get queueRemoveStoppedTitle => 'Odebrat z fronty?';

  @override
  String get queueRemoveStoppedBody =>
      'Tiskárna nehlásí tento tisk jako probíhající. Odebráním odstraníte položku z fronty.';

  @override
  String get queueStopped => 'Tisk zastaven';

  @override
  String get queueRemoved => 'Odebráno z fronty';

  @override
  String get queueRemovalStatusChanged =>
      'Stav této položky se změnil. Obnovte frontu a zkuste to znovu.';

  @override
  String queueResumeBanner(String printer, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count úloh přeskočeno',
      few: '$count úlohy přeskočeny',
      one: '1 úloha přeskočena',
    );
    return '$printer: $_temp0 po selhání tisku';
  }

  @override
  String queueResumeModelBanner(String model, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count úloh čeká',
      few: '$count úlohy čekají',
      one: '1 úloha čeká',
    );
    return 'Libovolná tiskárna $model: $_temp0 po selhání tisku';
  }

  @override
  String queueResumeModelConfirmBody(String model) {
    return 'Čekající úlohy se spustí na další volné tiskárně $model. Jsou tiskárny připravené?';
  }

  @override
  String get queueResumeButton => 'Pokračovat';

  @override
  String get queueResumeConfirmTitle => 'Obnovit frontu po selhání?';

  @override
  String queueResumeConfirmBody(int count, String printer) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count přeskočených úloh se vrátí',
      few: '$count přeskočené úlohy se vrátí',
      one: '1 přeskočená úloha se vrátí',
    );
    return '$_temp0 do fronty tiskárny $printer. Je tiskárna připravená?';
  }

  @override
  String queueResumed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count úloh zpět ve frontě',
      few: '$count úlohy zpět ve frontě',
      one: '1 úloha zpět ve frontě',
      zero: 'Fronta obnovena',
    );
    return '$_temp0';
  }

  @override
  String queueSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vybráno $count položek',
      few: 'Vybrány $count položky',
      one: 'Vybrána 1 položka',
    );
    return '$_temp0';
  }

  @override
  String get queueSelectAll => 'Vybrat všechny čekající';

  @override
  String get queueBulkEdit => 'Upravit vybrané';

  @override
  String queueBulkTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Upravit $count položek',
      few: 'Upravit $count položky',
      one: 'Upravit 1 položku',
    );
    return '$_temp0';
  }

  @override
  String get queueBulkIntro =>
      'Změní se pouze to, co vyberete. Opětovným klepnutím výběr zrušíte.';

  @override
  String get queueBulkNoChange => 'Beze změny';

  @override
  String get queueBulkUnassigned => 'Bez tiskárny (nepřiřazeno)';

  @override
  String get queueBulkQueueOptions => 'Možnosti fronty';

  @override
  String get queueBulkApply => 'Použít změny';

  @override
  String get queueOptUseAms => 'Použít AMS';

  @override
  String queueBulkUpdated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count položek aktualizováno',
      few: '$count položky aktualizovány',
      one: '1 položka aktualizována',
    );
    return '$_temp0';
  }

  @override
  String get queueBulkNothingUpdated => 'Nic se nezměnilo';

  @override
  String queueBulkSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count přeskočeno',
      few: '$count přeskočeny',
      one: '1 přeskočena',
    );
    return '$_temp0';
  }

  @override
  String get queueNoFreePrinters => 'Nyní nejsou volné žádné tiskárny';

  @override
  String get queuePrintStarted => 'Tisk spuštěn';

  @override
  String get queueStatusPending => 'Čeká';

  @override
  String get queueStatusScheduled => 'Naplánováno';

  @override
  String get queueStatusPrinting => 'Tiskne';

  @override
  String get queueStatusPaused => 'Pozastaveno';

  @override
  String get archiveSearchHint => 'Hledat v archivu';

  @override
  String get archiveEmpty => 'Žádné archivované tisky';

  @override
  String get archiveNoMatches => 'Filtrům neodpovídá žádný tisk';

  @override
  String get archiveFilters => 'Filtry';

  @override
  String get archiveFiltersClear => 'Vymazat filtry';

  @override
  String get archiveSortLabel => 'Řadit podle';

  @override
  String get archiveSortDateDesc => 'Od nejnovějších';

  @override
  String get archiveSortDateAsc => 'Od nejstarších';

  @override
  String get archiveSortNameAsc => 'Název A–Z';

  @override
  String get archiveSortNameDesc => 'Název Z–A';

  @override
  String get archiveSortSizeDesc => 'Od největších';

  @override
  String get archiveSortSizeAsc => 'Od nejmenších';

  @override
  String get archiveFilterFileType => 'Soubory';

  @override
  String get archiveFileTypeAll => 'Všechny soubory';

  @override
  String get archiveFileTypeGcode => 'Naslicované';

  @override
  String get archiveFileTypeSource => 'Zdrojové';

  @override
  String get archiveFilterFlags => 'Zobrazit';

  @override
  String get archiveFilterFavorites => 'Oblíbené';

  @override
  String get archiveFilterHideFailed => 'Skrýt selhané';

  @override
  String get archiveFilterHideDuplicates => 'Skrýt duplicity';

  @override
  String get archiveFilterPrinter => 'Tiskárna';

  @override
  String get archiveFilterMaterial => 'Materiál';

  @override
  String get archiveFilterColors => 'Barvy';

  @override
  String get archiveColorModeAny => 'Libovolná';

  @override
  String get archiveColorModeAll => 'Všechny';

  @override
  String get archiveFavorite => 'Přidat k oblíbeným';

  @override
  String get archiveUnfavorite => 'Odebrat z oblíbených';

  @override
  String get archiveFavoriteFailed =>
      'Oblíbenou položku se nepodařilo aktualizovat';

  @override
  String get archiveReprint => 'Tisknout znovu';

  @override
  String get archiveAddToQueue => 'Přidat do fronty';

  @override
  String get archiveReprintNoQueue => 'Nemáte oprávnění přidávat do fronty';

  @override
  String get archiveReprintNotAllowed =>
      'Nemáte oprávnění znovu vytisknout tuto položku';

  @override
  String get archiveTimelapse => 'Přehrát časosběr';

  @override
  String archivePhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zobrazit fotografie ($count)',
      few: 'Zobrazit fotografie ($count)',
      one: 'Zobrazit fotografii',
    );
    return '$_temp0';
  }

  @override
  String get archiveMediaAction => 'Záznamy a fotografie';

  @override
  String get archiveMediaOnServer => 'Na serveru';

  @override
  String archiveMediaOnPrinter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'V tiskárně ($count)',
      few: 'V tiskárně ($count)',
      one: 'V tiskárně ($count)',
      zero: 'V tiskárně',
    );
    return '$_temp0';
  }

  @override
  String get archiveMediaSearching => 'Vyhledávání v tiskárně…';

  @override
  String get archiveMediaNothingOnPrinter => 'V tiskárně nic není';

  @override
  String archiveMediaPhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fotografií',
      few: '$count fotografie',
      one: 'jedna fotografie',
    );
    return '$_temp0';
  }

  @override
  String get archiveMediaKindTimelapse => 'Časosběr';

  @override
  String get archiveMediaKindIpcam => 'Kamera';

  @override
  String archiveMediaDownloadSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count souborů',
      few: '$count soubory',
      one: 'jeden soubor',
      zero: 'vybrané',
    );
    return 'Stáhnout $_temp0';
  }

  @override
  String get archiveMediaSaved => 'Video uloženo';

  @override
  String get archiveMediaNoFilePermission =>
      'Nemáte oprávnění k souborům tiskárny';

  @override
  String get archiveMediaPrinterMissing => 'Tiskárna již neexistuje';

  @override
  String get archiveMediaTimelapseUnavailable =>
      'Časosběry: tiskárna neodpovídá';

  @override
  String get archiveMediaIpcamUnavailable => 'Kamera: tiskárna neodpovídá';

  @override
  String archivePlate(int plate) {
    return 'Podložka $plate';
  }

  @override
  String archivePlateDetail(int plate) {
    return 'Podložka $plate ze souboru s více podložkami';
  }

  @override
  String get archivePhotosTitle => 'Fotografie';

  @override
  String get archivePhotosEmpty => 'Tento tisk nemá žádné fotografie';

  @override
  String get archivePhotoFailed => 'Fotografii se nepodařilo načíst.';

  @override
  String get archiveFilamentUsed => 'Spotřebovaný filament';

  @override
  String archiveFilamentGrams(String grams) {
    return '$grams g';
  }

  @override
  String archiveFilamentActual(String grams, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Spotřebováno $grams při $count tiscích',
      few: 'Spotřebováno $grams při $count tiscích',
      one: 'Spotřebováno $grams',
    );
    return '$_temp0';
  }

  @override
  String get archiveFilamentNoActual => 'Spotřeba nezaznamenána';

  @override
  String get archiveFilamentSaving => 'Úspora';

  @override
  String get archiveFilamentNone => 'Nezaznamenáno';

  @override
  String get archiveFilamentLabel => 'Hmotnost (g)';

  @override
  String get archiveFilamentNotANumber =>
      'Zadejte číslo nebo ponechte prázdné pro vymazání hmotnosti.';

  @override
  String archiveFilamentOutOfRange(String max) {
    return 'Hmotnost od 0 do $max g.';
  }

  @override
  String get archiveFilamentSaved => 'Hmotnost filamentu uložena';

  @override
  String get archiveFilamentUnsupported =>
      'Tento server zatím neukládá ručně zadanou hmotnost filamentu. Aktualizujte server.';

  @override
  String get archiveHasTimelapse => 'Má časosběr';

  @override
  String archiveHasPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Má $count fotografií',
      few: 'Má $count fotografie',
      one: 'Má fotografii',
    );
    return '$_temp0';
  }

  @override
  String get timelapseTitle => 'Časosběr';

  @override
  String get timelapseError => 'Časosběr se nepodařilo přehrát.';

  @override
  String timelapseHttpError(int status) {
    return 'Server odmítl poskytnout tento časosběr ($status).';
  }

  @override
  String get timelapseStalled =>
      'Server video poskytuje, ale přehrávač ho nespustil.';

  @override
  String get timelapsePlay => 'Přehrát';

  @override
  String get timelapsePause => 'Pozastavit';

  @override
  String get timelapseSave => 'Uložit do galerie';

  @override
  String get timelapseShare => 'Sdílet';

  @override
  String get timelapseSaved => 'Uloženo do galerie';

  @override
  String get timelapseSaveFailed => 'Video se nepodařilo uložit';

  @override
  String get timelapseSaveDenied =>
      'Na této verzi Androidu potřebuje Bambuddy oprávnění k zápisu do galerie.';

  @override
  String get timelapseEdit => 'Upravit';

  @override
  String get timelapseEditSave => 'Uložit';

  @override
  String get timelapseEditTitle => 'Upravit časosběr';

  @override
  String get timelapseEditTrim => 'Oříznutí';

  @override
  String get timelapseEditSpeed => 'Rychlost';

  @override
  String timelapseEditOutput(String length) {
    return 'Výsledek: $length';
  }

  @override
  String timelapseEditSource(String length, int width, int height) {
    return 'Originál: $length při $width×$height';
  }

  @override
  String get timelapseEditSaveTitle => 'Přepsat záznam?';

  @override
  String get timelapseEditSaveMessage =>
      'Server časosběr znovu zakóduje a nahradí originál. Nezůstane žádná kopie, ke které by se dalo vrátit.';

  @override
  String get timelapseEditProcessing =>
      'Server znovu kóduje video. Na méně výkonném zařízení to trvá několik minut. Opuštěním této obrazovky zpracování nezastavíte.';

  @override
  String get timelapseEdited => 'Časosběr aktualizován';

  @override
  String get gcodeViewerTitle => 'Náhled G-kódu';

  @override
  String get gcodeViewerOpen => 'Zobrazit G-kód';

  @override
  String get gcodeViewerError => 'Náhled G-kódu se nepodařilo načíst.';

  @override
  String get gcodeViewerLoading => 'Stahování G-kódu…';

  @override
  String get gcodeViewerParsing => 'Načítání dráhy nástroje…';

  @override
  String get gcodeViewerTravels => 'Přejezdy';

  @override
  String get gcodeViewerColorByFilament => 'Filament';

  @override
  String get gcodeViewerColorByFeature => 'Typ prvku';

  @override
  String get gcodeViewerColorByHeight => 'Výška';

  @override
  String get gcodeViewerColorByWidth => 'Šířka';

  @override
  String get gcodeSingleLayer => 'jedna vrstva';

  @override
  String gcodeViewerFilamentSlot(int n) {
    return 'Filament $n';
  }

  @override
  String get gcodeViewerEmpty =>
      'Soubor neobsahuje dráhu nástroje – ještě nebyl naslicován.';

  @override
  String gcodeViewerHttpError(int status) {
    return 'Server odmítl poskytnout G-kód tohoto souboru ($status).';
  }

  @override
  String get gcodeFeatureWall => 'Perimetry';

  @override
  String get gcodeFeatureSparseInfill => 'Řídká výplň';

  @override
  String get gcodeFeatureSolidInfill => 'Plná výplň';

  @override
  String get gcodeFeatureSkirt => 'Obrys / límec';

  @override
  String get gcodeFeatureSupport => 'Podpěry';

  @override
  String get gcodeFeatureGapFill => 'Vyplnění mezer';

  @override
  String get gcodeFeatureBridge => 'Most / převis';

  @override
  String get gcodeFeatureIroning => 'Žehlení';

  @override
  String get gcodeFeaturePrimeTower => 'Čisticí věž';

  @override
  String get archiveNo3mfTitle =>
      'Některé nedávné tisky byly archivovány bez náhledů';

  @override
  String get archiveNo3mfBody =>
      'Slicer neuložil soubor .gcode.3mf na kartu tiskárny, takže Bambuddy nemohl získat náhled ani metadata sliceru. Obvykle je na kartě Zařízení ve sliceru vypnutá volba „Store sent files on external storage“.';

  @override
  String get archiveNo3mfTitleInternal =>
      'Některé nedávné tisky zůstaly v interním úložišti tiskárny';

  @override
  String get archiveNo3mfBodyInternal =>
      'Bambu Studio uložilo naslicovaný soubor do interního úložiště tiskárny místo na kartu, takže přes FTP nebylo co načíst. U řady H2 a P2S to tlačítko Tisk provede vždy – zapnutí volby ve sliceru nic nezmění. Tyto tisky se přesto archivují s názvem a časovými údaji, ale bez náhledu a metadat sliceru. Pro úplný archiv spouštějte tisk z Bambuddy nebo slicujte v OrcaSliceru. V obou případech musí být v tiskárně karta nebo USB disk.';

  @override
  String get archiveNo3mfTitleNoStorage =>
      'Některé nedávné tisky nebylo možné archivovat – tiskárna nemá úložiště';

  @override
  String get archiveNo3mfBodyNoStorage =>
      'Tiskárna nehlásí vloženou kartu ani USB disk. Naslicovaný soubor proto nebylo kam uložit a Bambuddy neměl co načíst. Vložte úložiště a příští tisk se zaarchivuje celý.';

  @override
  String get archiveNo3mfDocs => 'Zobrazit 4. krok instalace';

  @override
  String get archiveNo3mfDocsWhy => 'Proč k tomu dochází';

  @override
  String get archiveNo3mfDismiss => 'Zavřít upozornění';

  @override
  String get archiveNotSliceable =>
      'Tento tisk nemá zdrojový soubor ani model, takže ho nelze znovu naslicovat.';

  @override
  String get archiveDelete => 'Smazat';

  @override
  String get archiveDeleteTitle => 'Smazat tisk?';

  @override
  String archiveDeleteBody(String name) {
    return 'Odstranit „$name“ z archivu.';
  }

  @override
  String get archiveDeletePurgeStats => 'Odstranit také ze statistik';

  @override
  String get archiveDeletePurgeStatsHint =>
      'Jinak tisk zůstane zahrnutý v souhrnných statistikách.';

  @override
  String get archiveDeleted => 'Tisk smazán';

  @override
  String get archiveDeleteFailed => 'Tisk se nepodařilo smazat';

  @override
  String get archiveSelectAll => 'Vybrat vše';

  @override
  String archiveSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vybráno $count tisků',
      few: 'Vybrány $count tisky',
      one: 'Vybrán 1 tisk',
    );
    return '$_temp0';
  }

  @override
  String archiveDeleteSelectedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Smazat $count tisků?',
      few: 'Smazat $count tisky?',
      one: 'Smazat 1 tisk?',
    );
    return '$_temp0';
  }

  @override
  String get archiveDeleteSelectedBody => 'Odstranit vybrané tisky z archivu.';

  @override
  String archiveDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tisků smazáno',
      few: '$count tisky smazány',
      one: '1 tisk smazán',
    );
    return '$_temp0';
  }

  @override
  String archiveDeleteSomeFailed(int ok, int failed) {
    return 'Smazáno: $ok, selhalo: $failed';
  }

  @override
  String get archivePurgeOlder => 'Smazat staré tisky…';

  @override
  String get archivePurgeTitle => 'Smazat staré tisky';

  @override
  String get archivePurgeOlderThan => 'Starší než';

  @override
  String archivePurgeDaysOption(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days dní',
      few: '$days dny',
      one: '1 den',
    );
    return '$_temp0';
  }

  @override
  String archivePurgePreview(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tisků · $size',
      few: '$count tisky · $size',
      one: '1 tisk · $size',
    );
    return '$_temp0';
  }

  @override
  String get archivePurgeNothing => 'Žádné starší tisky.';

  @override
  String get archivePurgePreviewError => 'Náhled se nepodařilo načíst.';

  @override
  String archivePurgeResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tisků smazáno',
      few: '$count tisky smazány',
      one: '1 tisk smazán',
      zero: 'Žádné tisky nesmazány',
    );
    return '$_temp0';
  }

  @override
  String get pickPrinterTitle => 'Vybrat tiskárnu';

  @override
  String get detailsShow => 'Podrobnosti';

  @override
  String get detailsHide => 'Skrýt podrobnosti';

  @override
  String get cameraTooltip => 'Kamera';

  @override
  String get cameraConnecting => 'Připojování ke kameře…';

  @override
  String get cameraError => 'Přenos z kamery se nepodařilo načíst';

  @override
  String get cameraDemoUnavailable =>
      'Tato ukázková tiskárna je odpojená, proto nemá obraz z kamery.';

  @override
  String get nozzleRack => 'Zásobník trysek';

  @override
  String get nozzleRackMounted => 'na tiskové hlavě';

  @override
  String nozzleRackPosition(int position, String diameter) {
    return 'Pozice $position: $diameter mm';
  }

  @override
  String nozzleRackPositionEmpty(int position) {
    return 'Pozice $position: prázdná';
  }

  @override
  String get externalInputs => 'Externí vstupy';

  @override
  String externalInputsEmpty(int count) {
    return 'Všechny externí vstupy ($count) jsou prázdné';
  }

  @override
  String get externalSpool => 'Externí cívka';

  @override
  String get traySlotEmpty => 'Prázdný';

  @override
  String get traySlotUnconfigured => 'Nenastaveno';

  @override
  String get amsSlotFilament => 'Filament';

  @override
  String get amsLoad => 'Zavést';

  @override
  String get amsUnload => 'Vysunout';

  @override
  String get amsRfidReread => 'Znovu načíst štítek';

  @override
  String get amsLoadStarted => 'Zavádění filamentu…';

  @override
  String get amsUnloadStarted => 'Vysouvání filamentu…';

  @override
  String get amsRfidRereadStarted => 'Opětovné načítání štítku…';

  @override
  String amsFeedTitle(String slot) {
    return 'Do které trysky zavést $slot?';
  }

  @override
  String get amsFeedPrompt =>
      'Filament Track Switch může tento slot přesměrovat do kterékoli trysky, takže tiskárna sama neurčí, kam má filament vést.';

  @override
  String get amsFeedAlreadyLoaded => 'již zavedeno';

  @override
  String get amsSwitchNotReady =>
      'Filament Track Switch ještě není nastavený. Přiřaďte každé AMS ke vstupu tiskárny a zkuste to znovu.';

  @override
  String get amsUnloadSlotNotLoaded =>
      'Z tohoto slotu není zaveden filament do žádné trysky';

  @override
  String amsUnloadAms3h(int slot) {
    return 'Vysouvání ze slotu $slot. Až vás tiskárna vyzve, ručně vytáhněte filament zpět z AMS 3H.';
  }

  @override
  String amsLoadAms3hEmpty(int slot) {
    return 'Slot $slot neobsahuje filament. Zasuňte ho do vstupu, dokud ho AMS 3H nevtáhne, a pak ho znovu zaveďte.';
  }

  @override
  String dryAms3hSlots(int a, int b) {
    return 'AMS 3H suší pouze sloty $a a $b';
  }

  @override
  String get amsActionsWhilePrinting => 'Nedostupné během tisku';

  @override
  String get amsSlotConfigure => 'Nastavit slot';

  @override
  String get amsSlotConfigTitle => 'Nastavení slotu';

  @override
  String get amsSlotConfigSearch => 'Hledat předvolby';

  @override
  String get amsSlotConfigColour => 'Barva';

  @override
  String get amsSlotConfigApply => 'Zapsat do tiskárny';

  @override
  String get amsSlotConfigStarted => 'Nastavování slotu…';

  @override
  String get amsSlotConfigNameNotSaved =>
      'Slot nastaven, ale název předvolby se nepodařilo uložit';

  @override
  String get amsSlotConfigEmpty => 'Nejsou dostupné žádné předvolby filamentu';

  @override
  String get amsSlotConfigNoMatch => 'Hledání neodpovídá žádná předvolba';

  @override
  String get amsSlotConfigCloudHint =>
      'Pro výběr vlastních předvoleb se přihlaste do Bambu Cloud.';

  @override
  String get amsSlotConfigCloudAction => 'Přihlásit se';

  @override
  String get amsSlotConfigTierLocal => 'Importované';

  @override
  String get amsSlotConfigTierCloud => 'Bambu Cloud';

  @override
  String get amsSlotConfigTierBuiltin => 'Vestavěné';

  @override
  String amsSlotConfigOnlyPrinter(String model) {
    return 'Pouze pro $model';
  }

  @override
  String amsSlotConfigOnlyPrinterHiding(String model, int hidden) {
    return 'Pouze pro $model (skryto: $hidden)';
  }

  @override
  String get amsSlotConfigModelUnknown =>
      'Neznámý model tiskárny – zobrazeny všechny předvolby';

  @override
  String get amsSlotConfigCurrent => 'Aktuálně nastaveno';

  @override
  String get amsSlotConfigKProfile => 'Profil K';

  @override
  String amsSlotConfigKProfileDefault(String value) {
    return 'Výchozí (K $value)';
  }

  @override
  String get amsSlotConfigKProfileOther => 'Další profily';

  @override
  String get amsSlotConfigKProfileNone =>
      'Tato tiskárna nemá pro tuto trysku uložené profily K';

  @override
  String get amsSlotConfigKProfileUnavailable =>
      'Profily K tiskárny se nepodařilo načíst';

  @override
  String amsSlotConfigNozzleGuess(String diameter) {
    return 'Tiskárna neoznámila průměr trysky – předpokládá se $diameter mm';
  }

  @override
  String amsSlotConfigKProfileValue(String value) {
    return 'K $value';
  }

  @override
  String get amsSlotConfigColourCatalogue => 'Katalogové barvy';

  @override
  String get amsSlotReset => 'Vymazat slot';

  @override
  String get amsSlotResetConfirmTitle => 'Vymazat tento slot?';

  @override
  String get amsSlotResetConfirmMessage =>
      'Tiskárna zapomene nastavený filament a bambuddy zapomene přiřazenou předvolbu.';

  @override
  String get amsSlotResetStarted => 'Mazání slotu…';

  @override
  String get extruderLeft => 'Levý extrudér';

  @override
  String get extruderRight => 'Pravý extrudér';

  @override
  String get extruderLeftShort => 'L';

  @override
  String get extruderRightShort => 'P';

  @override
  String amsHistoryTitle(String ams) {
    return 'Historie $ams';
  }

  @override
  String get amsHistoryHumidity => 'Vlhkost';

  @override
  String get amsHistoryTemperature => 'Teplota';

  @override
  String get sensorHistoryCurrent => 'Aktuální';

  @override
  String get sensorHistoryAverage => 'Průměr';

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
  String get amsHistoryGood => 'Dobrá';

  @override
  String get amsHistoryFair => 'Přijatelná';

  @override
  String get sensorHistoryEmpty => 'Pro toto období nejsou data';

  @override
  String get sensorHistoryError => 'Historii se nepodařilo načíst';

  @override
  String get amsHistoryRecordingInfo =>
      'Zaznamenává se každých 5 minut, když je tiskárna připojená';

  @override
  String get heaterHistoryTitle => 'Historie teplot';

  @override
  String get heaterHistoryReading => 'Naměřená';

  @override
  String get heaterHistoryTarget => 'Cílová';

  @override
  String get heaterHistoryRecordingInfo =>
      'Zaznamenává se každou minutu, když je tiskárna připojená';

  @override
  String get doorOpen => 'Dvířka otevřená';

  @override
  String get doorClosed => 'Dvířka zavřená';

  @override
  String get firmwareUpToDate => 'Firmware je aktuální';

  @override
  String firmwareUpdateAvailable(String version) {
    return 'Dostupná aktualizace firmwaru: $version';
  }

  @override
  String get statusUnavailable => 'stav není dostupný';

  @override
  String get statusOffline => 'ODPOJENÁ';

  @override
  String get online => 'připojená';

  @override
  String get offline => 'odpojená';

  @override
  String get widgetNoPrinter => 'Žádná tiskárna';

  @override
  String get widgetStatusPrinting => 'Tiskne';

  @override
  String get widgetStatusPaused => 'Pozastaveno';

  @override
  String get widgetStatusFinished => 'Dokončeno';

  @override
  String get widgetStatusIdle => 'Nečinná';

  @override
  String get widgetStatusOffline => 'Odpojená';

  @override
  String get widgetStatusError => 'Chyba';

  @override
  String get widgetMultiTitle => 'Tiskárny';

  @override
  String widgetMultiActive(int active, int total) {
    return 'Aktivní: $active/$total';
  }

  @override
  String widgetMultiIdleCount(int count) {
    return 'Nečinné: $count';
  }

  @override
  String widgetMultiOfflineCount(int count) {
    return 'Odpojené: $count';
  }

  @override
  String remaining(String time) {
    return 'Zbývá $time';
  }

  @override
  String eta(String time) {
    return 'Dokončení $time';
  }

  @override
  String durationMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String durationHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String durationHours(int hours) {
    return '$hours h';
  }

  @override
  String durationSeconds(int seconds) {
    return '$seconds s';
  }

  @override
  String get connectToServer => 'Připojit k serveru';

  @override
  String get serverAddressLabel => 'Adresa serveru bambuddy';

  @override
  String get serverAddressHint => 'např. 192.168.1.10:8000';

  @override
  String get serverAddressHelper =>
      'Vzdálený přístup: použijte HTTPS přes reverzní proxy';

  @override
  String get testConnection => 'Otestovat spojení';

  @override
  String get serverRequiresAuth => 'Server vyžaduje ověření';

  @override
  String get authModeApiKey => 'Klíč API (doporučeno)';

  @override
  String get authModeLogin => 'Uživatelské jméno a heslo';

  @override
  String get apiKeyExplain =>
      'Klíč API nevyprší a má omezená oprávnění. Vytvořte ho na serveru: Nastavení → Klíče API.';

  @override
  String get apiKeyLabel => 'Klíč API';

  @override
  String get saveAndConnect => 'Uložit a připojit';

  @override
  String get loginExplain =>
      'Přihlašovací relace vyprší po 24 h. Zaškrtněte „Zapamatovat si mě“, aby se aplikace znovu přihlásila automaticky.';

  @override
  String get usernameLabel => 'Uživatelské jméno nebo e-mail';

  @override
  String get passwordLabel => 'Heslo';

  @override
  String get rememberMe => 'Zapamatovat si mě';

  @override
  String get rememberMeSubtitle =>
      'Heslo se ukládá do šifrovaného úložiště (Android Keystore)';

  @override
  String get signInAndConnect => 'Přihlásit a připojit';

  @override
  String get twoFactorTitle => 'Dvoufázové ověření';

  @override
  String get twoFactorMethodTotp => 'Ověřovací aplikace';

  @override
  String get twoFactorMethodEmail => 'E-mail';

  @override
  String get twoFactorMethodBackup => 'Záložní kód';

  @override
  String get twoFactorExplainTotp =>
      'Zadejte šestimístný kód z ověřovací aplikace.';

  @override
  String get twoFactorExplainEmail =>
      'Nechte si ze serveru poslat šestimístný kód e-mailem a zadejte ho sem.';

  @override
  String get twoFactorExplainEmailSent =>
      'Šestimístný kód byl odeslán na adresu vašeho účtu. Vyprší za 10 minut.';

  @override
  String get twoFactorExplainBackup =>
      'Zadejte jeden z osmiznakových záložních kódů uložených při nastavení dvoufázového ověření. Každý lze použít jen jednou.';

  @override
  String get twoFactorCodeLabel => 'Kód';

  @override
  String get twoFactorSendEmail => 'Poslat kód e-mailem';

  @override
  String get twoFactorResendEmail => 'Poslat další kód';

  @override
  String get twoFactorVerify => 'Potvrdit a připojit';

  @override
  String get twoFactorBack => 'Použít jiný účet';

  @override
  String get twoFactorSessionNote =>
      'Aplikace nemůže sama obnovit relaci s dvoufázovým ověřením, proto vás po vypršení požádá o nové přihlášení. Klíč API nevyprší a tento krok nevyžaduje.';

  @override
  String get tryDemo => 'Vyzkoušet ukázku';

  @override
  String customCaTrusted(String name) {
    return 'Důvěryhodná CA: $name';
  }

  @override
  String get customCaRemove => 'Odstranit certifikát CA';

  @override
  String get certificateImport => 'Importovat certifikát';

  @override
  String get certificateInvalid => 'Soubor neobsahuje certifikát';

  @override
  String get clientCertInvalid => 'Soubor neobsahuje certifikát s klíčem';

  @override
  String get customCaPickFailed => 'Soubor se nepodařilo otevřít';

  @override
  String clientCertInUse(String name) {
    return 'Klientský certifikát: $name';
  }

  @override
  String get clientCertRemove => 'Odstranit klientský certifikát';

  @override
  String get clientCertWrongPassword => 'Nesprávné heslo certifikátu';

  @override
  String get clientCertPasswordTitle => 'Heslo certifikátu';

  @override
  String get certificatesTitle => 'Certifikáty';

  @override
  String get customCaRemoveTitle => 'Odstranit certifikát CA?';

  @override
  String get customCaRemoveMessage =>
      'Aplikace přestane důvěřovat serverům s certifikátem podepsaným touto autoritou.';

  @override
  String get clientCertRemoveTitle => 'Odstranit klientský certifikát?';

  @override
  String get clientCertRemoveMessage =>
      'Server, který ho vyžaduje, aplikaci odmítne.';

  @override
  String get certificatesRemoveAll => 'Odstranit všechny certifikáty';

  @override
  String get certificatesRemoveAllTitle => 'Odstranit všechny certifikáty?';

  @override
  String get certificatesRemoveAllMessage =>
      'Aplikace se přestane připojovat k serverům, které je vyžadují.';

  @override
  String get certificateRemoveConfirm => 'Odstranit';

  @override
  String get scanApiKeyTitle => 'Naskenovat klíč API';

  @override
  String get scanApiKeyHint => 'Namiřte kameru na QR kód klíče API';

  @override
  String get cameraPermissionTitle => 'Je potřeba přístup ke kameře';

  @override
  String get cameraPermissionBody =>
      'Povolte přístup ke kameře pro skenování QR kódů.';

  @override
  String get scannerTorch => 'Svítilna';

  @override
  String get errMissingUrl => 'Zadejte adresu serveru';

  @override
  String get errMissingApiKey => 'Zadejte klíč API';

  @override
  String get errMissingCredentials => 'Zadejte uživatelské jméno a heslo';

  @override
  String get errRequiresServerSetup =>
      'Server vyžaduje úvodní nastavení. Dokončete ho v prohlížeči a vraťte se sem.';

  @override
  String get errServerUnreachable => 'Server je nedostupný';

  @override
  String get errUnauthorized => 'Nejste přihlášeni';

  @override
  String get errForbidden => 'Nepovoleno – server tuto akci odmítl';

  @override
  String errForbiddenDetail(String reason) {
    return 'Nepovoleno: $reason';
  }

  @override
  String get errApiKeyOwnerDisabled =>
      'Účet vlastníka tohoto klíče API byl deaktivován nebo smazán. Klíč bude odmítán, dokud nebude účet obnoven.';

  @override
  String errBadResponse(int code) {
    return 'Server vrátil chybu $code';
  }

  @override
  String get errBadCertificate => 'Certifikát serveru není důvěryhodný';

  @override
  String get errClientCertRefused =>
      'Server vyžaduje platný klientský certifikát';

  @override
  String get errConnection => 'Chyba spojení';

  @override
  String get errMalformedResponse => 'Nesprávný formát odpovědi serveru';

  @override
  String get errNotBambuddy =>
      'Na této adrese není server kompatibilní s Bambuddy. Zkontrolujte port a odstraňte cestu za ním.';

  @override
  String get errInvalidCredentials => 'Nesprávné uživatelské jméno nebo heslo';

  @override
  String get errTwoFactorUnsupported =>
      'Účet vyžaduje dvoufázové ověření, které tato verze nepodporuje. Použijte klíč API (na serveru Nastavení → Klíče API).';

  @override
  String get errTwoFactorCodeRejected =>
      'Nesprávný kód – zkontrolujte ho a zkuste to znovu.';

  @override
  String get errTwoFactorChallengeExpired =>
      'Pokus o přihlášení vypršel. Pro získání nového kódu zadejte znovu heslo.';

  @override
  String get errTwoFactorMethodUnavailable =>
      'Tato metoda není pro váš účet dostupná. Vyberte jinou.';

  @override
  String get errTwoFactorEmailUnavailable =>
      'Server nemohl odeslat kód – nemá nastavený e-mail nebo váš účet nemá adresu. Použijte jinou metodu.';

  @override
  String get errMissingTwoFactorCode => 'Zadejte kód';

  @override
  String get errApiKeyRejected =>
      'Klíč API odmítnut – zkontrolujte klíč a jeho rozsah (vyžaduje can_read_status)';

  @override
  String get errTooManyAttempts =>
      'Příliš mnoho pokusů – server na několik minut zablokoval přihlašování. Vyčkejte a zkuste to znovu nebo použijte klíč API.';

  @override
  String notifOngoingBody(int percent, String eta) {
    return '$percent% · Dokončení $eta';
  }

  @override
  String get demoSettingsSection => 'Ukázka';

  @override
  String get demoPrintingCountTitle => 'Tisknoucí tiskárny';

  @override
  String get demoPrintingCountDesc =>
      'Kolik ukázkových tiskáren tiskne současně. Uvidíte tak, jak více tisků ovlivní přehled a průběžné oznámení.';

  @override
  String notifOngoingMultiBody(String printer, int percent, String eta) {
    return '$printer ($percent% · Dokončení $eta)';
  }

  @override
  String notifOngoingMultiBodyNoEta(String printer, int percent) {
    return '$printer ($percent%)';
  }

  @override
  String get printFinishedTitle => 'Tisk dokončen';

  @override
  String printFinishedBody(String name) {
    return 'Tisk $name je dokončen';
  }

  @override
  String get printFailedTitle => 'Tisk selhal';

  @override
  String printFailedBody(String name) {
    return 'Tisk $name selhal';
  }

  @override
  String get notifStartedTitle => 'Tisk spuštěn';

  @override
  String notifStartedBody(String name) {
    return 'Začal tisk $name';
  }

  @override
  String get notifFirstLayerTitle => 'První vrstva dokončena';

  @override
  String notifFirstLayerBody(String name) {
    return '$name má dokončenou první vrstvu';
  }

  @override
  String notifMilestoneTitle(int percent) {
    return 'Vytištěno $percent%';
  }

  @override
  String notifMilestoneBody(String name, int percent) {
    return 'Tisk $name: hotovo $percent%';
  }

  @override
  String get notifPlateTitle => 'Podložka není prázdná';

  @override
  String notifPlateBody(String printer) {
    return 'Před další úlohou vyprázdněte podložku tiskárny $printer';
  }

  @override
  String get notifOfflineTitle => 'Tiskárna odpojena';

  @override
  String notifOfflineBody(String printer) {
    return '$printer ztratila spojení';
  }

  @override
  String get notifErrorTitle => 'Chyba tiskárny';

  @override
  String notifErrorBody(String printer, String detail) {
    return '$printer: $detail';
  }

  @override
  String get notifLowFilamentTitle => 'Dochází filament';

  @override
  String notifLowFilamentBody(String printer, int percent) {
    return '$printer: zbývá $percent% filamentu';
  }

  @override
  String get notifHumidityTitle => 'Vysoká vlhkost AMS';

  @override
  String get notifHumidityHtTitle => 'Vysoká vlhkost AMS-HT';

  @override
  String notifHumidityBody(String printer, int value) {
    return '$printer: vlhkost AMS je $value%';
  }

  @override
  String get notifBedCooledTitle => 'Podložka vychladla';

  @override
  String notifBedCooledBody(String printer, int temp) {
    return '$printer: podložka vychladla na $temp°C';
  }

  @override
  String get notifSettingsTitle => 'Oznámení';

  @override
  String get notifSettingsHint =>
      'Vyberte události, které vyvolají oznámení. Změny se projeví při příštím spuštění sledování na pozadí.';

  @override
  String get notifMasterTitle => 'Oznámení událostí';

  @override
  String get notifMasterDesc =>
      'Vypnutím ztišíte všechna upozornění. Průběžné oznámení o tisku zůstane.';

  @override
  String get notifEventsHeader => 'Události';

  @override
  String get notifExtrasHeader => 'Podrobnosti';

  @override
  String get notifFinishPhotoTitle => 'Fotografie dokončeného výtisku';

  @override
  String get notifFinishPhotoDesc =>
      'Do oznámení o dokončení nebo selhání přidá snímek pořízený serverem při ukončení tisku, jakmile bude dostupný';

  @override
  String get alarmHeader => 'Budík';

  @override
  String get alarmTitle => 'Probudit budíkem';

  @override
  String get alarmDesc => 'Zvoní přes zamykací obrazovku, dokud ho nezastavíte';

  @override
  String get alarmEvtFinished => 'Tisk dokončen';

  @override
  String get alarmEvtFinishedDesc => 'Tisk úspěšně skončil';

  @override
  String get alarmEvtBlocked => 'Tisk zastaven závadou';

  @override
  String get alarmEvtBlockedDesc =>
      'Závada pozastavila nebo zastavila tisk nebo tisk selhal';

  @override
  String get alarmEvtDrying => 'Sušení dokončeno';

  @override
  String get alarmEvtDryingDesc => 'Cyklus sušení AMS doběhl do konce';

  @override
  String get alarmWindowTitle => 'Pouze v určené hodiny';

  @override
  String get alarmWindowDesc => 'Mimo tyto hodiny budík nezvoní';

  @override
  String get alarmWindowFrom => 'Od';

  @override
  String get alarmWindowTo => 'Do';

  @override
  String alarmRingFor(int minutes) {
    return 'Doba zvonění: $minutes min';
  }

  @override
  String get alarmRingForDesc => 'Pak se sám zastaví';

  @override
  String alarmMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get alarmStop => 'Zastavit';

  @override
  String get alarmTest => 'Vyzkoušet budík';

  @override
  String get alarmTestBody => 'Takto zní budík';

  @override
  String get alarmTestFailed =>
      'Budík se nemohl rozezvonit. Ověřte, že jsou povolená oznámení.';

  @override
  String get alarmFullScreenNeeded =>
      'Bez oprávnění budík nepřekryje zamykací obrazovku';

  @override
  String get alarmFullScreenAllow => 'Povolit';

  @override
  String get alarmHoursHeader => 'Hodiny';

  @override
  String get alarmLengthHeader => 'Doba zvonění';

  @override
  String get alarmSettingsSubtitle =>
      'Co ho spustí, v jaké hodiny a na jak dlouho';

  @override
  String get alarmExcludedLocationsHeader => 'Vyloučená umístění';

  @override
  String get alarmExcludedPrintersHeader => 'Vyloučené tiskárny';

  @override
  String get alarmExcludeLocationDesc => 'Žádná zdejší tiskárna nespustí budík';

  @override
  String get alarmExcludePrinterDesc => 'Tato tiskárna nikdy nespustí budík';

  @override
  String alarmExcludedWithLocation(String location) {
    return 'Vyloučena spolu s umístěním $location';
  }

  @override
  String get notifThresholdsHeader => 'Mezní hodnoty';

  @override
  String get notifEvtStarted => 'Tisk spuštěn';

  @override
  String get notifEvtStartedDesc => 'Při zahájení tisku';

  @override
  String get notifEvtFinished => 'Tisk dokončen';

  @override
  String get notifEvtFinishedDesc => 'Při úspěšném dokončení tisku';

  @override
  String get notifEvtFailed => 'Tisk selhal';

  @override
  String get notifEvtFailedDesc => 'Při selhání tisku';

  @override
  String get notifEvtFirstLayer => 'První vrstva dokončena';

  @override
  String get notifEvtFirstLayerDesc => 'Při dokončení první vrstvy';

  @override
  String get notifEvtMilestones => 'Milníky průběhu';

  @override
  String get notifEvtMilestonesDesc => 'Při 25%, 50% a 75%';

  @override
  String get notifEvtPlate => 'Podložka není prázdná';

  @override
  String get notifEvtPlateDesc =>
      'Když je třeba před další úlohou vyprázdnit podložku';

  @override
  String get notifEvtOffline => 'Tiskárna odpojena';

  @override
  String get notifEvtOfflineDesc => 'Při ztrátě spojení s tiskárnou';

  @override
  String get notifEvtError => 'Chyba tiskárny (HMS)';

  @override
  String get notifEvtErrorDesc => 'Když tiskárna oznámí chybu HMS';

  @override
  String get notifEvtLowFilament => 'Dochází filament';

  @override
  String get notifEvtLowFilamentDesc =>
      'Když zbývající filament klesne pod mezní hodnotu';

  @override
  String get notifEvtHumidity => 'Vysoká vlhkost AMS';

  @override
  String get notifEvtHumidityDesc => 'Když vlhkost AMS překročí mezní hodnotu';

  @override
  String get notifEvtBedCooled => 'Podložka vychladla';

  @override
  String get notifEvtBedCooledDesc => 'Když podložka po tisku vychladne';

  @override
  String notifBedCooledThreshold(int temp) {
    return 'Podložka vychladla pod $temp°C';
  }

  @override
  String printPauseAtLayer(int layer) {
    return 'vrstva $layer';
  }

  @override
  String printPauseA11yIn(String duration, int layer) {
    return 'Další pozastavení za $duration, ve vrstvě $layer';
  }

  @override
  String printPauseA11yLayer(int layer) {
    return 'Další pozastavení ve vrstvě $layer';
  }

  @override
  String get serverSettingsPauseWarningSubtitle =>
      'Jak dlouho před pozastavením upozornit';

  @override
  String get pauseWarningTitle => 'Upozornění na pozastavení';

  @override
  String pauseWarningLabel(String duration) {
    return 'Upozornit $duration před pozastavením';
  }

  @override
  String get pauseWarningDesc =>
      'Nastavení serveru: určuje také, kdy upozorní sám server, a platí pro všechna zařízení.';

  @override
  String get notifEvtPauseUpcoming => 'Blíží se pozastavení';

  @override
  String get notifEvtPauseUpcomingDesc =>
      'Upozorní před pozastavením vloženým do tisku slicerem';

  @override
  String get notifPauseUpcomingTitle => 'Blíží se pozastavení';

  @override
  String notifPauseUpcomingBody(String name, int minutes, int layer) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minut',
      few: '$minutes minuty',
      one: '$minutes minutu',
      zero: 'méně než minutu',
    );
    return '$name: pozastavení za $_temp0, ve vrstvě $layer';
  }

  @override
  String notifHumidityThreshold(int value) {
    return 'Vlhkost AMS nad $value%';
  }

  @override
  String notifLowFilamentThreshold(int percent) {
    return 'Zbývající filament pod $percent%';
  }

  @override
  String get notifEventsMenu => 'Události oznámení';

  @override
  String get hmsViewInWiki => 'Otevřít na wiki Bambu';

  @override
  String hmsErrorsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chyb',
      few: '$count chyby',
      one: '1 chyba',
    );
    return '$_temp0';
  }

  @override
  String get hmsDismissAll => 'Vymazat vše';

  @override
  String get hmsDismissed => 'Chyby na tiskárně vymazány';

  @override
  String hmsStillReported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tiskárna stále hlásí $count chyb',
      few: 'Tiskárna stále hlásí $count chyby',
      one: 'Tiskárna stále hlásí 1 chybu',
    );
    return '$_temp0';
  }

  @override
  String get hmsActionSent => 'Odesláno do tiskárny';

  @override
  String get hmsActionNotAcknowledged =>
      'Tiskárna akci nepotvrdila – zkontrolujte její displej';

  @override
  String get hmsStopConfirmTitle => 'Zastavit tisk?';

  @override
  String hmsStopConfirmBody(String printer) {
    return '$printer ukončí tiskovou úlohu. Tuto akci nelze vrátit.';
  }

  @override
  String get hmsStopConfirmAction => 'Zastavit tisk';

  @override
  String get hmsActionResume => 'Pokračovat';

  @override
  String get hmsActionResumeDefects => 'Přesto pokračovat';

  @override
  String get hmsActionResumeSolved => 'Pokračovat po opravě';

  @override
  String get hmsActionProblemSolvedResume => 'Pokračovat po opravě';

  @override
  String get hmsActionFilamentLoadedResume => 'Pokračovat po zavedení';

  @override
  String get hmsActionProceed => 'Pokračovat';

  @override
  String get hmsActionStopPrinting => 'Zastavit';

  @override
  String get hmsActionIgnoreResume => 'Ignorovat a pokračovat';

  @override
  String get hmsActionIgnoreNoReminder => 'Vždy ignorovat';

  @override
  String get hmsActionDontRemind => 'Nepřipomínat';

  @override
  String get hmsActionNoReminder => 'Zavřít';

  @override
  String get hmsActionFilamentExtruded => 'Potvrdit vytlačení';

  @override
  String get hmsActionRetryFilamentExtruded => 'Zkusit vytlačit znovu';

  @override
  String get hmsActionContinue => 'Hotovo, pokračovat';

  @override
  String get hmsActionRetrySolved => 'Zkusit znovu po opravě';

  @override
  String get hmsActionDone => 'Hotovo';

  @override
  String get hmsActionRetry => 'Zkusit znovu';

  @override
  String get hmsActionResumePlain => 'Pokračovat';

  @override
  String get hmsActionConfirm => 'Potvrdit';

  @override
  String get hmsActionAbort => 'Přerušit';

  @override
  String get hmsActionOk => 'OK';

  @override
  String get hmsActionRecheck => 'Znovu zkontrolovat';

  @override
  String get hmsActionTurnOffFireAlarm => 'Vypnout alarm';

  @override
  String get hmsActionStopDrying => 'Zastavit sušení';

  @override
  String get hmsActionDisablePurification => 'Vypnout čištění vzduchu';

  @override
  String get batteryOptTitle => 'Spolehlivá oznámení na pozadí';

  @override
  String get batteryOptBody =>
      'Aby oznámení o tisku fungovala i na pozadí, povolte Bambuddy běh bez omezení baterie. Na telefonech Samsung je to nezbytné.';

  @override
  String get batteryOptAllow => 'Otevřít nastavení';

  @override
  String get batteryOptLater => 'Později';

  @override
  String get batteryOptMenu => 'Oznámení na pozadí';

  @override
  String get notificationsReady => 'Oznámení jsou připravena';

  @override
  String get notificationsBlocked =>
      'Oznámení jsou vypnutá – povolte je v nastavení systému';

  @override
  String get bgServiceTitle => 'Bambuddy';

  @override
  String get bgServiceText => 'Sledování tiskáren';

  @override
  String get wearOngoingChannel => 'Průběh tisku';

  @override
  String get bgMonitoringToggle => 'Sledování na pozadí';

  @override
  String get bgMonitoringSubtitle =>
      'Sleduje tisky i po zavření aplikace. Zobrazuje trvalé oznámení.';

  @override
  String get bgMonitoringOn => 'Sledování na pozadí zapnuto';

  @override
  String get bgMonitoringOff => 'Sledování na pozadí vypnuto';

  @override
  String get navDashboard => 'Tiskárny';

  @override
  String get navQueue => 'Fronta';

  @override
  String get navArchive => 'Archiv';

  @override
  String get navMaintenance => 'Údržba';

  @override
  String get navFilaments => 'Filamenty';

  @override
  String get inventoryEmpty => 'Ve skladu nejsou žádné cívky';

  @override
  String get inventoryNoMatches => 'Hledání neodpovídá žádný filament';

  @override
  String get inventorySearchHint => 'Hledat ID, materiál, značku, barvu…';

  @override
  String get inventoryLowStock => 'Dochází';

  @override
  String get inventoryFilters => 'Filtry';

  @override
  String get inventoryFilterStatus => 'Stav';

  @override
  String get inventoryStatusActive => 'Aktivní';

  @override
  String get inventoryStatusArchived => 'Archivované';

  @override
  String get inventoryFilterStock => 'Zásoby';

  @override
  String get inventoryStockAll => 'Všechny';

  @override
  String get inventoryStockLow => 'Nízké zásoby';

  @override
  String get inventoryFilterMaterial => 'Materiál';

  @override
  String get inventoryFilterBrand => 'Značka';

  @override
  String get inventoryFiltersClear => 'Vymazat vše';

  @override
  String get inventorySortLabel => 'Řadit podle';

  @override
  String get inventorySortStandard => 'Výchozí';

  @override
  String get inventorySortUsage => 'Spotřeba';

  @override
  String get inventorySortAdded => 'Datum přidání';

  @override
  String get inventorySortPrice => 'Cena/kg';

  @override
  String get inventorySortId => 'ID';

  @override
  String inventorySpoolCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'cívek',
      few: 'cívky',
      one: 'cívka',
    );
    return '$count $_temp0';
  }

  @override
  String inventoryRemaining(String grams) {
    return 'Zbývá $grams g';
  }

  @override
  String inventoryTotalConsumed(String weight) {
    return 'Spotřebováno $weight';
  }

  @override
  String inventoryOfTotal(int total) {
    return 'z $total g';
  }

  @override
  String get inventoryLocation => 'Umístění';

  @override
  String get inventoryNozzleTemp => 'Teplota trysky';

  @override
  String get inventoryNote => 'Poznámka';

  @override
  String get inventoryTag => 'Štítek';

  @override
  String get inventoryUsageHistory => 'Historie spotřeby';

  @override
  String get inventoryUsageEmpty => 'Zatím není zaznamenána spotřeba';

  @override
  String inventoryUsageWeight(String grams) {
    return '$grams g';
  }

  @override
  String get inventoryKProfiles => 'Kalibrace (K)';

  @override
  String inventoryKProfileLine(String nozzle, String k) {
    return '$nozzle mm · K $k';
  }

  @override
  String get inventoryAddSpool => 'Přidat cívku';

  @override
  String inventoryAddSpools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'cívek',
      few: 'cívky',
      one: 'cívku',
    );
    return 'Přidat $count $_temp0';
  }

  @override
  String get inventoryNewSpool => 'Nová cívka';

  @override
  String get inventoryEditSpool => 'Upravit cívku';

  @override
  String get inventorySave => 'Uložit';

  @override
  String get inventoryQuantityHint =>
      'Vytvořit několik stejných cívek najednou';

  @override
  String get inventoryEdit => 'Upravit';

  @override
  String get inventoryDuplicate => 'Duplikovat';

  @override
  String get inventoryDelete => 'Smazat';

  @override
  String get inventoryArchive => 'Archivovat';

  @override
  String get inventoryRestore => 'Obnovit';

  @override
  String get inventoryResetUsage => 'Vynulovat spotřebu';

  @override
  String get inventoryFieldSlicerPreset => 'Předvolba sliceru';

  @override
  String get inventorySlicerPresetHint =>
      'Tiskový profil použitý při přidání této cívky';

  @override
  String get inventorySlicerPresetNone => 'Bez předvolby';

  @override
  String get inventorySlicerPresetSearch => 'Hledat předvolby…';

  @override
  String get inventorySlicerPresetUnavailable =>
      'Nejsou dostupné předvolby sliceru. Povolte slicování na serveru (a pro cloudové předvolby připojte Bambu Cloud).';

  @override
  String get inventorySectionPrinterPresets =>
      'Předvolby podle modelu tiskárny';

  @override
  String get inventoryPrinterPresetsHint =>
      'Zdejší výběr má přednost před vlastní předvolbou cívky.';

  @override
  String get inventoryPrinterPresetDefault => 'Podle cívky';

  @override
  String inventoryPrinterPresetNozzle(String model, String diameter) {
    return '$model · tryska $diameter';
  }

  @override
  String get inventoryPrinterPresetsLoadFailed =>
      'Nenačteno – uložením se nezmění.';

  @override
  String inventoryProfileDefaultPrefilled(String product) {
    return 'Vyplněno z výchozího nastavení pro $product';
  }

  @override
  String get inventoryProfileDefaultUse => 'Použít jako výchozí';

  @override
  String inventoryProfileDefaultFor(String product) {
    return 'pro $product';
  }

  @override
  String get inventoryProfileDefaultNeedsMaterial => 'Nejprve zadejte materiál';

  @override
  String get inventoryProfileDefaultScope => 'Platí pro';

  @override
  String get inventoryProfileDefaultAllColors => 'Všechny barvy';

  @override
  String inventoryProfileDefaultColorOnly(String color) {
    return 'Pouze $color';
  }

  @override
  String get inventoryProfileDefaultSaveFailed =>
      'Cívka uložena, její výchozí nastavení nikoli.';

  @override
  String get serverSettingsProfileDefaultsSubtitle =>
      'S čím začínají nové cívky';

  @override
  String get profileDefaultsTitle => 'Výchozí nastavení profilů';

  @override
  String get profileDefaultsDescription =>
      'Uložte nastavení přepínačem „Použít jako výchozí“ ve formuláři cívky. Použitím se doplní pouze to, co cívkám chybí.';

  @override
  String get profileDefaultsEmpty => 'Zatím nejsou uložená výchozí nastavení';

  @override
  String get profileDefaultsApply => 'Použít na cívky';

  @override
  String profileDefaultsApplied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Doplněno $count cívek',
      few: 'Doplněny $count cívky',
      one: 'Doplněna $count cívka',
      zero: 'Žádná cívka nepotřebovala doplnit',
    );
    return '$_temp0';
  }

  @override
  String get profileDefaultsDeleteTitle => 'Smazat toto výchozí nastavení?';

  @override
  String profileDefaultsDeleteBody(String product) {
    return '$product: nové cívky ho přestanou používat. U cívek, které ho již získaly, zůstane zachováno.';
  }

  @override
  String profileDefaultsModelPresets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count předvoleb modelů',
      few: '$count předvolby modelu',
      one: '$count předvolba modelu',
    );
    return '$_temp0';
  }

  @override
  String profileDefaultsKProfiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count profilů K',
      few: '$count profily K',
      one: '$count profil K',
    );
    return '$_temp0';
  }

  @override
  String get inventoryFieldMaterial => 'Materiál';

  @override
  String get inventoryFieldBrand => 'Značka';

  @override
  String get inventoryFieldSubtype => 'Varianta';

  @override
  String get inventoryFieldColorName => 'Název barvy';

  @override
  String get inventoryFieldColorHex => 'Barva (hex)';

  @override
  String get inventoryFieldLabelWeight => 'Hmotnost cívky (g)';

  @override
  String get inventoryFieldCostPerKg => 'Cena za kg';

  @override
  String get inventoryFieldLowStock => 'Mez nízkých zásob (%)';

  @override
  String get inventoryFieldLocation => 'Umístění ve skladu';

  @override
  String get inventoryFieldNote => 'Poznámka';

  @override
  String get inventoryFieldRequired => 'Povinné';

  @override
  String get inventoryFieldInvalidNumber => 'Zadejte číslo';

  @override
  String inventoryFieldRange(int min, int max) {
    return 'Zadejte hodnotu od $min do $max';
  }

  @override
  String get inventoryFieldNegative => 'Zadejte hodnotu 0 nebo vyšší';

  @override
  String get inventorySectionFilament => 'Filament';

  @override
  String get inventorySectionColor => 'Barva';

  @override
  String get inventorySectionAdditional => 'Další údaje';

  @override
  String get inventoryFieldEmptySpoolWeight => 'Hmotnost prázdné cívky (g)';

  @override
  String get inventoryCoreWeightSelect => 'Vybrat…';

  @override
  String get inventoryCoreWeightSearch => 'Hledat cívky…';

  @override
  String get inventoryFieldRemainingWeight => 'Zbývající hmotnost (g)';

  @override
  String get inventoryFieldMeasuredWeight => 'Naměřená hmotnost (g)';

  @override
  String get inventoryFieldCategory => 'Kategorie';

  @override
  String get inventoryFieldMaterialNumber => 'Číslo materiálu';

  @override
  String get inventoryMaterialNumberHint =>
      'Společné pro všechny cívky stejného výrobku.';

  @override
  String get inventorySpoolmanCannotClear =>
      'Spoolman tuto hodnotu nemůže odstranit. Místo toho ji změňte na jinou.';

  @override
  String get inventoryFieldExtraColors => 'Další barvy';

  @override
  String get inventoryExtraColorsHint =>
      '2–8 barevných bodů v hex zápisu, oddělených čárkami';

  @override
  String get inventoryFieldEffect => 'Efekt';

  @override
  String get inventoryEffectNone => 'Žádný';

  @override
  String get inventoryColorCatalog => 'Katalog barev';

  @override
  String get inventoryColorSearchHint => 'Hledat barvy…';

  @override
  String get inventoryColorPickTitle => 'Vybrat barvu';

  @override
  String get inventoryColorSelect => 'Vybrat';

  @override
  String get inventoryColorNone => 'Bez barvy';

  @override
  String get inventoryLowStockHint =>
      'Pro použití globální meze ponechte prázdné';

  @override
  String inventoryRemainingOfLabel(int total) {
    return 'z $total g';
  }

  @override
  String get inventoryDeleteTitle => 'Smazat cívku?';

  @override
  String inventoryDeleteConfirm(String name) {
    return 'Trvale smazat $name? Tuto akci nelze vrátit.';
  }

  @override
  String get inventoryResetUsageConfirm =>
      'Vynulovat počítadlo spotřebovaného filamentu? Další tisky se budou počítat znovu od nuly. Zbývající hmotnost se nezmění.';

  @override
  String get inventorySpoolCreated => 'Cívka přidána';

  @override
  String inventorySpoolsCreated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'cívek přidáno',
      few: 'cívky přidány',
      one: 'cívka přidána',
    );
    return '$count $_temp0';
  }

  @override
  String get inventorySpoolUpdated => 'Cívka aktualizována';

  @override
  String get inventorySpoolDeleted => 'Cívka smazána';

  @override
  String get inventorySpoolArchived => 'Cívka archivována';

  @override
  String get inventorySpoolRestored => 'Cívka obnovena';

  @override
  String get inventoryUsageReset => 'Počítadlo vynulováno';

  @override
  String get inventoryUnassign => 'Zrušit přiřazení';

  @override
  String get inventoryAssign => 'Přiřadit ke slotu';

  @override
  String get inventoryAssignPrinter => 'Tiskárna';

  @override
  String get inventoryAssignNoPrinters => 'Nejsou dostupné žádné tiskárny';

  @override
  String get inventorySlotAms => 'Slot AMS';

  @override
  String get inventoryAssignUnit => 'Jednotka AMS';

  @override
  String get inventoryAssignSlot => 'Slot';

  @override
  String get inventoryAssignInput => 'Vstup';

  @override
  String get inventoryAssignExtruder => 'Extrudér';

  @override
  String get inventoryAssignExternalHint => 'Přiřadí k držáku externí cívky';

  @override
  String get inventoryAssignConfirm => 'Přiřadit';

  @override
  String get inventoryAssignTitle => 'Přiřadit cívku';

  @override
  String get inventoryAssignCurrent => 'Nyní v tomto slotu';

  @override
  String get inventoryAssignPick => 'Vybrat cívku';

  @override
  String get inventoryTagBound =>
      'Cívka v tomto slotu má štítek, proto je propojena přes něj a nelze ji přiřadit zde.';

  @override
  String get inventoryReassignTitle => 'Přesunout cívku?';

  @override
  String inventoryReassignMessage(String slot) {
    return 'Tato cívka je nyní ve slotu $slot. Bude odtud odebrána a přiřazena k tomuto slotu.';
  }

  @override
  String get inventoryReassignAction => 'Přesunout';

  @override
  String get inventorySpoolAssigned => 'Cívka přiřazena';

  @override
  String get inventorySpoolUnassigned => 'Přiřazení cívky zrušeno';

  @override
  String get inventoryFromSlot => 'Přidat do skladu';

  @override
  String get inventoryFromSlotHint =>
      'Zaregistrovat cívku se štítkem, kterou tiskárna hlásí v tomto slotu';

  @override
  String get inventoryFromSlotDone => 'Cívka přidána a přiřazena ke slotu';

  @override
  String get inventoryFromSlotNoTag =>
      'Tiskárna již v tomto slotu nehlásí cívku se štítkem';

  @override
  String get inventoryFromSlotOffline =>
      'Tiskárna není připojená, proto nemůže určit obsah slotu';

  @override
  String get inventoryFromSlotUnsupported =>
      'Tato verze serveru neumí přidat cívku přímo ze slotu';

  @override
  String get inventoryScanSpool => 'Naskenovat QR';

  @override
  String get inventoryScanTitle => 'Naskenovat QR kód cívky';

  @override
  String get inventoryScanHint => 'Namiřte kameru na QR kód cívky';

  @override
  String inventoryScanNotFound(int id) {
    return 'Cívka č. $id nenalezena';
  }

  @override
  String inventorySelectedCount(int count) {
    return 'Vybráno: $count';
  }

  @override
  String get inventorySelectAll => 'Vybrat vše';

  @override
  String inventoryBulkArchiveTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'cívek',
      few: 'cívky',
      one: 'cívku',
    );
    return 'Archivovat $count $_temp0?';
  }

  @override
  String get inventoryBulkArchiveBody =>
      'Budou skryty ze seznamu aktivních cívek. Později je můžete obnovit.';

  @override
  String inventoryBulkRestoreTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'cívek',
      few: 'cívky',
      one: 'cívku',
    );
    return 'Obnovit $count $_temp0?';
  }

  @override
  String get inventoryBulkRestoreBody => 'Vrátí se do seznamu aktivních cívek.';

  @override
  String inventoryBulkDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'cívek',
      few: 'cívky',
      one: 'cívku',
    );
    return 'Smazat $count $_temp0?';
  }

  @override
  String get inventoryBulkDeleteBody =>
      'Cívky budou trvale odstraněny. Tuto akci nelze vrátit.';

  @override
  String inventoryBulkResetTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'cívek',
      few: 'cívek',
      one: 'cívky',
    );
    return 'Vynulovat spotřebu u $count $_temp0?';
  }

  @override
  String get inventoryBulkResetBody =>
      'Počítadla spotřebovaného filamentu se vynulují. Zbývající hmotnosti se nezmění.';

  @override
  String inventoryBulkDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'cívek aktualizováno',
      few: 'cívky aktualizovány',
      one: 'cívka aktualizována',
    );
    return '$count $_temp0';
  }

  @override
  String inventoryBulkPartial(int ok, int failed) {
    return 'Hotovo: $ok, selhalo: $failed';
  }

  @override
  String inventoryBulkSkipped(int ok, int skipped) {
    return 'Hotovo: $ok, již v cílovém stavu: $skipped';
  }

  @override
  String inventoryBulkPartialSkipped(int ok, int skipped, int failed) {
    return 'Hotovo: $ok, již v cílovém stavu: $skipped, selhalo: $failed';
  }

  @override
  String get inventoryBulkEdit => 'Upravit pole';

  @override
  String inventoryBulkEditTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'cívek',
      few: 'cívky',
      one: 'cívku',
    );
    return 'Upravit $count $_temp0';
  }

  @override
  String get inventoryBulkEditHint =>
      'Změní se pouze vyplněná pole. Ostatní ponechte prázdná.';

  @override
  String get inventoryBulkEditUnchanged => 'Beze změny';

  @override
  String inventoryBulkEditApply(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'cívek',
      few: 'cívky',
      one: 'cívku',
    );
    return 'Použít na $count $_temp0';
  }

  @override
  String inventoryBulkEditConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'cívek',
      few: 'cívky',
      one: 'cívku',
    );
    return 'Změnit $count $_temp0?';
  }

  @override
  String inventoryBulkEditConfirmBody(int fields) {
    String _temp0 = intl.Intl.pluralLogic(
      fields,
      locale: localeName,
      other: 'U každé vybrané cívky se přepíše $fields polí.',
      few: 'U každé vybrané cívky se přepíší $fields pole.',
      one: 'U každé vybrané cívky se přepíše $fields pole.',
    );
    return '$_temp0';
  }

  @override
  String get inventoryBulkEditUnsupported =>
      'Tento server je pro hromadné úpravy příliš starý. Aktualizujte server nebo upravujte cívky jednotlivě.';

  @override
  String get inventoryBulkEditConfirmSuppliers =>
      'Dodavatelé budou přidáni ke všem vybraným cívkám.';

  @override
  String get inventoryApply => 'Použít';

  @override
  String get inventoryLabelsTitle => 'Tisk štítků cívek';

  @override
  String get inventoryLabelsPrint => 'Vytisknout štítky';

  @override
  String get inventoryLabelsPrintAll => 'Vytisknout štítky pro všechny';

  @override
  String get inventoryClimateTitle => 'Podmínky skladování';

  @override
  String get inventoryClimateTitleAlerting =>
      'Podmínky skladování: mimo povolený rozsah';

  @override
  String get inventoryClimateSource =>
      'Server tyto údaje čte z Home Assistant. Senzory se přiřazují k umístění ve webovém rozhraní Bambuddy.';

  @override
  String get inventoryClimateNoReading => 'bez měření';

  @override
  String inventoryClimateReading(String name, String value) {
    return '$name: $value';
  }

  @override
  String inventoryClimateReadingAlerting(String name, String value) {
    return '$name: $value, mimo povolený rozsah';
  }

  @override
  String inventoryClimateReadingStale(String name, String value) {
    return '$name: $value, senzor nedostupný';
  }

  @override
  String get inventoryLabelsSearchHint => 'Hledat název, značku nebo #ID';

  @override
  String get inventoryLabelsPickSpools =>
      'Vyberte cívky, pro které chcete vytisknout štítky:';

  @override
  String get inventoryLabelsMaterial => 'Materiál:';

  @override
  String get inventoryLabelsAllMaterials => 'Všechny';

  @override
  String get inventoryLabelsSort => 'Řazení:';

  @override
  String get inventoryLabelsSortById => 'Podle ID';

  @override
  String get inventoryLabelsSortByColor => 'Podle barvy';

  @override
  String get inventoryLabelsSelectVisible => 'Vybrat viditelné';

  @override
  String get inventoryLabelsDeselectVisible => 'Zrušit výběr viditelných';

  @override
  String get inventoryLabelsClearAll => 'Vymazat vše';

  @override
  String get inventoryLabelsNoMatches =>
      'Hledání ani filtru neodpovídají žádné cívky.';

  @override
  String get inventoryLabelsMonochrome => 'Jednobarevně (černobílá tiskárna)';

  @override
  String get inventoryLabelsMonochromeHint =>
      'Vynechá vzorek barvy a rozšíří text';

  @override
  String get inventoryLabelsShare => 'Sdílet PDF místo tisku';

  @override
  String get inventoryLabelsPickTemplate => 'Na co budete tisknout?';

  @override
  String inventoryLabelsTooMany(int max) {
    return 'Vyberte nejvýše $max cívek na jeden tisk';
  }

  @override
  String get inventoryLabelsFailed => 'Štítky se nepodařilo vytvořit';

  @override
  String get inventoryLabelsAmsSmall => 'Držák AMS – malý (74 × 33 mm)';

  @override
  String get inventoryLabelsAmsSmallHint =>
      'Jeden na stránku; odpovídá tisknutelnému štítku modelu 752566 z MakerWorld.';

  @override
  String get inventoryLabelsAmsLarge => 'Držák AMS – velký (75 × 55 mm)';

  @override
  String get inventoryLabelsAmsLargeHint =>
      'Jeden na stránku; pro variantu téhož držáku s papírovou vložkou.';

  @override
  String get inventoryLabelsBox40 => 'Štítek na krabici (40 × 30 mm)';

  @override
  String get inventoryLabelsBox40Hint =>
      'Jeden na stránku; běžný rozměr role DK/Brother, vhodný na sáčky a boxy.';

  @override
  String get inventoryLabelsBox62 => 'Štítek na krabici (62 × 29 mm)';

  @override
  String get inventoryLabelsBox62Hint =>
      'Jeden na stránku; pro Brother PT/QL a malé štítky Dymo.';

  @override
  String get inventoryLabelsAveryL7160 =>
      'Avery L7160 – arch A4 (38,1 × 63,5 mm × 21)';

  @override
  String get inventoryLabelsAveryL7160Hint =>
      'Evropský arch; 21 štítků na stránku A4.';

  @override
  String get inventoryLabelsAvery5160 =>
      'Avery 5160 – arch US Letter (25,4 × 66,7 mm × 30)';

  @override
  String get inventoryLabelsAvery5160Hint =>
      'Americký arch; 30 štítků na stránku Letter.';

  @override
  String get inventoryLabelsStartTitle => 'První volný štítek';

  @override
  String get inventoryLabelsStartHint =>
      'Klepněte na pozici pro první štítek. Předchozí pozice zůstanou prázdné, takže využijete i částečně potištěný arch.';

  @override
  String inventoryLabelsStartSlot(int position) {
    return 'Pozice $position';
  }

  @override
  String get labelSheetCustom => 'Vlastní arch';

  @override
  String get labelSheetCustomHint =>
      'Vlastní stránka, velikost štítku a mřížka';

  @override
  String get labelSheetSavedTitle => 'Uložené šablony';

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
      other: '$count štítků',
      few: '$count štítky',
      one: '$count štítek',
    );
    return '$page · $width × $height mm · $_temp0 ($columns × $rows)';
  }

  @override
  String get labelSheetPageA4 => 'A4';

  @override
  String get labelSheetPageLetter => 'Letter';

  @override
  String get labelSheetPage => 'Stránka';

  @override
  String get labelSheetLabelWidth => 'Šířka štítku, mm';

  @override
  String get labelSheetLabelHeight => 'Výška štítku, mm';

  @override
  String get labelSheetColumns => 'Sloupce';

  @override
  String get labelSheetRows => 'Řádky';

  @override
  String get labelSheetTopMargin => 'Horní okraj, mm';

  @override
  String get labelSheetLeftMargin => 'Levý okraj, mm';

  @override
  String get labelSheetColumnGap => 'Mezera mezi sloupci, mm';

  @override
  String get labelSheetRowGap => 'Mezera mezi řádky, mm';

  @override
  String get labelSheetIncomplete => 'Vyplňte všechna pole číslem.';

  @override
  String labelSheetTooSmall(int minWidth, int minHeight) {
    return 'Štítky musí být široké alespoň $minWidth mm a vysoké $minHeight mm.';
  }

  @override
  String labelSheetTooLong(int max) {
    return 'Rozměry, okraje a mezery mohou mít nejvýše $max mm.';
  }

  @override
  String labelSheetColumnsRange(int max) {
    return 'Počet sloupců musí být celé číslo od 1 do $max.';
  }

  @override
  String labelSheetRowsRange(int max) {
    return 'Počet řádků musí být celé číslo od 1 do $max.';
  }

  @override
  String get labelSheetNegative => 'Okraje a mezery nesmí být záporné.';

  @override
  String labelSheetTooWide(String size, String page) {
    return 'Štítky s levým okrajem mají šířku $size mm, ale stránka má $page mm.';
  }

  @override
  String labelSheetTooTall(String size, String page) {
    return 'Štítky s horním okrajem mají výšku $size mm, ale stránka má $page mm.';
  }

  @override
  String get labelSheetUse => 'Použít tento arch';

  @override
  String get labelSheetName => 'Název šablony';

  @override
  String get labelSheetNameTaken => 'Šablona s tímto názvem již existuje.';

  @override
  String get labelSheetSaveAs => 'Uložit jako šablonu';

  @override
  String get labelSheetSaveChanges => 'Uložit změny';

  @override
  String get labelSheetDelete => 'Smazat šablonu';

  @override
  String labelSheetSaved(String name) {
    return 'Šablona „$name“ uložena';
  }

  @override
  String labelSheetDeleted(String name) {
    return 'Šablona „$name“ smazána';
  }

  @override
  String labelSheetDeleteTitle(String name) {
    return 'Smazat „$name“?';
  }

  @override
  String get labelSheetDeleteBody => 'Již vytištěné štítky se nezmění.';

  @override
  String get labelSheetEdit => 'Upravit šablonu';

  @override
  String get labelSheetSaveAsNew => 'Uložit jako novou';

  @override
  String labelPngTooLarge(int maxPages, int dpi, int pages) {
    return 'PNG je omezeno na $maxPages stránek archu při $dpi dpi, ale potřebujete $pages. Použijte PDF, nižší rozlišení nebo méně cívek.';
  }

  @override
  String get maintenanceEmpty => 'Žádná data o údržbě';

  @override
  String maintenanceTotalHours(int hours) {
    return 'Celkem $hours h';
  }

  @override
  String maintenanceDueBadge(int count) {
    return 'K provedení: $count';
  }

  @override
  String maintenanceDueIn(String duration) {
    return 'Termín za $duration';
  }

  @override
  String maintenanceOverdueBy(String duration) {
    return 'Po termínu o $duration';
  }

  @override
  String get maintenancePerform => 'Označit jako hotové';

  @override
  String get maintenancePerformConfirm => 'Vynulovat počítadlo této údržby?';

  @override
  String get maintenanceNotesHint => 'Poznámky (volitelné)';

  @override
  String get maintenanceHistory => 'Historie';

  @override
  String get maintenanceHistoryEmpty => 'Zatím bez historie';

  @override
  String get maintenanceDone => 'Údržba označena jako hotová';

  @override
  String get maintenanceSaved => 'Uloženo';

  @override
  String get maintenanceSettingsTitle => 'Nastavení údržby';

  @override
  String get maintenanceOverridesTitle => 'Vlastní intervaly';

  @override
  String get maintenanceOverridesSubtitle =>
      'Ztišit úkoly nebo upravit intervaly pro jednotlivé tiskárny';

  @override
  String get maintenanceMute => 'Ztišit';

  @override
  String get maintenanceUnmute => 'Zrušit ztišení';

  @override
  String get maintenanceMuted => 'Úkol ztišen';

  @override
  String get maintenanceUnmuted => 'Ztišení úkolu zrušeno';

  @override
  String get maintenanceEditInterval => 'Upravit interval';

  @override
  String get maintenanceResetInterval => 'Obnovit výchozí';

  @override
  String get maintenanceTypesTitle => 'Typy údržby';

  @override
  String get maintenanceTypesSubtitle => 'Systémové typy a vaše vlastní úkoly';

  @override
  String get maintenanceRestoreDefaults => 'Obnovit výchozí';

  @override
  String get maintenanceRestoreConfirm =>
      'Obnovit všechny skryté výchozí typy údržby?';

  @override
  String get maintenanceAddType => 'Přidat vlastní typ';

  @override
  String get maintenanceEditType => 'Upravit typ';

  @override
  String get maintenanceSystemType => 'Systémový';

  @override
  String maintenanceEveryHours(int count) {
    return 'Každých $count h';
  }

  @override
  String maintenanceEveryDays(int count) {
    return 'Každých $count d';
  }

  @override
  String get maintenanceDeleteTypeTitle => 'Smazat typ údržby?';

  @override
  String maintenanceDeleteTypeConfirm(String name) {
    return 'Smazat „$name“? Tuto akci nelze vrátit.';
  }

  @override
  String maintenanceHideTypeConfirm(String name) {
    return 'Skrýt výchozí typ „$name“? Později ho můžete obnovit.';
  }

  @override
  String get maintenanceFieldName => 'Název';

  @override
  String get maintenanceFieldNameHint => 'např. Výměna filtru HEPA';

  @override
  String get maintenanceFieldIntervalType => 'Typ intervalu';

  @override
  String get maintenanceFieldInterval => 'Interval';

  @override
  String get maintenanceIntervalHours => 'Hodiny tisku';

  @override
  String get maintenanceIntervalDays => 'Dny';

  @override
  String get maintenanceIntervalInvalid => 'Zadejte hodnotu ≥ 1';

  @override
  String get maintenanceFieldIcon => 'Ikona';

  @override
  String get maintenanceFieldDocLink => 'Odkaz na dokumentaci (volitelné)';

  @override
  String get maintenanceAssignPrinters => 'Přiřadit k tiskárnám';

  @override
  String get maintenanceSelectPrinter => 'Vyberte alespoň jednu tiskárnu';

  @override
  String get notifEvtMaintenance => 'Termín údržby';

  @override
  String get notifEvtMaintenanceDesc => 'Když uplyne termín údržby';

  @override
  String get maintenanceNotifTitle => 'Termín údržby';

  @override
  String maintenanceNotifBody(String printer, String task) {
    return '$printer: $task';
  }

  @override
  String get maintenanceReminderTitle => 'Připomenutí údržby';

  @override
  String maintenanceReminderBody(String printer, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'úkolů údržby',
      few: 'úkoly údržby',
      one: 'úkol údržby',
    );
    return '$printer má po termínu $count $_temp0';
  }

  @override
  String get maintenanceNotifAction => 'Označit jako hotové';

  @override
  String get menuStatistics => 'Statistiky';

  @override
  String get statsTitle => 'Statistiky';

  @override
  String get statsRangeAllTime => 'Celé období';

  @override
  String get statsRangeLast7Days => 'Posledních 7 dní';

  @override
  String get statsRangeLast30Days => 'Posledních 30 dní';

  @override
  String get statsRangeLast90Days => 'Posledních 90 dní';

  @override
  String get statsRangeThisYear => 'Tento rok';

  @override
  String get statsRangeCustom => 'Vlastní období';

  @override
  String get statsEmpty => 'V tomto období nejsou žádné tisky';

  @override
  String get statsLoadFailed => 'Statistiky se nepodařilo načíst';

  @override
  String get statsOverview => 'Přehled';

  @override
  String get statsTotalPrints => 'Celkem tisků';

  @override
  String get statsPrintTime => 'Doba tisku';

  @override
  String get statsFilamentUsed => 'Spotřebovaný filament';

  @override
  String get statsFilamentCost => 'Náklady na filament';

  @override
  String get statsEnergyUsed => 'Spotřebovaná energie';

  @override
  String get statsEnergyCost => 'Náklady na energii';

  @override
  String get statsWearCost => 'Náklady na opotřebení';

  @override
  String get statsTotalCost => 'Celkové náklady';

  @override
  String get statsEnergyWarmingUp => 'Údaje o energii se teprve shromažďují';

  @override
  String get statsSuccessRate => 'Úspěšnost';

  @override
  String statsSuccessful(int count) {
    return 'Úspěšné: $count';
  }

  @override
  String statsFailed(int count) {
    return 'Selhané: $count';
  }

  @override
  String statsCancelled(int count) {
    return 'Zrušené: $count';
  }

  @override
  String get statsAllUsers => 'Všichni uživatelé';

  @override
  String get statsNoUser => 'Bez uživatele (systém)';

  @override
  String get statsTimeAccuracy => 'Přesnost času';

  @override
  String get statsTimeAccuracyHint => '100% = přesný odhad';

  @override
  String get statsByPrinter => 'Tisky podle tiskárny';

  @override
  String statsPrintsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tisků',
      few: '$count tisky',
      one: '$count tisk',
    );
    return '$_temp0';
  }

  @override
  String statsHours(String hours) {
    return '$hours h';
  }

  @override
  String statsPrinterFallback(String id) {
    return 'Tiskárna č. $id';
  }

  @override
  String get statsMetricWeight => 'Hmotnost';

  @override
  String get statsMetricPrints => 'Tisky';

  @override
  String get statsMetricTime => 'Čas';

  @override
  String get statsFailureAnalysis => 'Analýza selhání';

  @override
  String statsFailedOfTotal(int failed, int total) {
    return 'Selhané tisky: $failed / $total';
  }

  @override
  String get statsTopFailureReasons => 'Nejčastější příčiny selhání';

  @override
  String get statsNoFailures => 'V tomto období žádná selhání';

  @override
  String get statsPrintActivity => 'Tisková aktivita';

  @override
  String get statsHeatmapLess => 'Méně';

  @override
  String get statsHeatmapMore => 'Více';

  @override
  String get statsRecords => 'Rekordy';

  @override
  String get statsLongestPrint => 'Nejdelší tisk';

  @override
  String get statsHeaviestPrint => 'Nejtěžší výtisk';

  @override
  String get statsMostExpensive => 'Nejdražší tisk';

  @override
  String get statsBusiestDay => 'Nejvytíženější den';

  @override
  String get statsSuccessStreak => 'Série úspěchů';

  @override
  String statsConsecutive(int count) {
    return 'V řadě: $count';
  }

  @override
  String get statsFilamentTrends => 'Vývoj spotřeby filamentu';

  @override
  String get statsPeriodFilament => 'Filament za období';

  @override
  String get statsPeriodCost => 'Náklady za období';

  @override
  String get statsAvgPerPrint => 'Průměr na tisk';

  @override
  String get statsUsageOverTime => 'Spotřeba v čase';

  @override
  String get statsEnergyOverTime => 'Energie v čase';

  @override
  String get statsMostEnergy => 'Nejvyšší spotřeba energie';

  @override
  String statsKwh(String value) {
    return '$value kWh';
  }

  @override
  String get statsByMaterialTitle => 'Podle materiálu';

  @override
  String get statsSuccessByMaterial => 'Úspěšnost podle materiálu';

  @override
  String get statsColorDistribution => 'Rozložení barev';

  @override
  String get statsColorShareHint =>
      'Podíl spotřebovaného filamentu podle hmotnosti';

  @override
  String statsColorsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'barev',
      few: 'barvy',
      one: 'barva',
    );
    return '$count $_temp0';
  }

  @override
  String statsMoreCount(int count) {
    return '+$count dalších';
  }

  @override
  String get statsPrintDuration => 'Délka tisku';

  @override
  String get statsPrintHabits => 'Tiskové návyky';

  @override
  String get statsPrintTimeOfDay => 'Tisk podle denní doby';

  @override
  String get aboutMenu => 'O aplikaci';

  @override
  String get aboutTitle => 'O aplikaci';

  @override
  String get aboutTagline =>
      'Nativní klient pro Android k bambuddy – správci tiskáren Bambu Lab na vlastním serveru.';

  @override
  String appVersionLabel(String version) {
    return 'Aplikace $version';
  }

  @override
  String serverVersionLabel(String version) {
    return 'Server $version';
  }

  @override
  String get serverVersionUnknown => 'Verze serveru neznámá';

  @override
  String get aboutLicenseHeader => 'Licence';

  @override
  String get aboutLicenseBody =>
      'Bambuddy je svobodný software vydaný pod licencí GNU Affero General Public License v3.0 (AGPL-3.0). Můžete ho používat, zkoumat, sdílet a upravovat. Pokud upravenou verzi provozujete jako síťovou službu, musíte jejím uživatelům nabídnout zdrojový kód.';

  @override
  String get aboutViewLicense => 'Přečíst licenci AGPL-3.0';

  @override
  String get aboutSourceHeader => 'Zdrojový kód';

  @override
  String get aboutSourceBody => 'Úplný zdrojový kód je dostupný na GitHubu.';

  @override
  String get aboutSourceLink => 'Otevřít repozitář zdrojového kódu';

  @override
  String get aboutThirdParty => 'Licence otevřeného softwaru';

  @override
  String get aboutThirdPartySubtitle => 'Licence přibalených knihoven';

  @override
  String get fileManagerMenu => 'Správce souborů';

  @override
  String get fileManagerTitle => 'Správce souborů';

  @override
  String get fmRoot => 'Všechny soubory';

  @override
  String get fmSearchHint => 'Hledat soubory…';

  @override
  String get fmEmpty => 'Tato složka je prázdná';

  @override
  String get fmNoMatches => 'Filtrům neodpovídají žádné soubory';

  @override
  String get fmSortBy => 'Řadit podle';

  @override
  String get fmSortDateNewest => 'Od nejnovějších';

  @override
  String get fmSortDateOldest => 'Od nejstarších';

  @override
  String get fmSortNameAZ => 'Název A–Z';

  @override
  String get fmSortNameZA => 'Název Z–A';

  @override
  String get fmSortSizeLargest => 'Od největších';

  @override
  String get fmSortSizeSmallest => 'Od nejmenších';

  @override
  String get fmFilterType => 'Typ souboru';

  @override
  String get fmAllTypes => 'Všechny typy';

  @override
  String get fmNewFolder => 'Nová složka';

  @override
  String get fmFolderName => 'Název složky';

  @override
  String get fmFileName => 'Název souboru';

  @override
  String get fmSave => 'Uložit';

  @override
  String get fmRename => 'Přejmenovat';

  @override
  String get fmRenameFolder => 'Přejmenovat složku';

  @override
  String get fmRenameFile => 'Přejmenovat soubor';

  @override
  String get fmRenamed => 'Přejmenováno';

  @override
  String get fmFolderCreated => 'Složka vytvořena';

  @override
  String get fmDelete => 'Smazat';

  @override
  String get fmDeleted => 'Přesunuto do koše';

  @override
  String get fmDeleteFile => 'Smazat soubor';

  @override
  String fmDeleteFileConfirm(String name) {
    return 'Přesunout „$name“ do koše?';
  }

  @override
  String get fmDeleteFolder => 'Smazat složku';

  @override
  String fmDeleteFolderConfirm(String name) {
    return 'Smazat složku „$name“ i s veškerým obsahem?';
  }

  @override
  String fmDeleteSelectedConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'souborů',
      few: 'soubory',
      one: 'soubor',
    );
    return 'Přesunout $count $_temp0 do koše?';
  }

  @override
  String get fmMoveTo => 'Přesunout do…';

  @override
  String get fmMoved => 'Přesunuto';

  @override
  String fmFolderItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'položek',
      few: 'položky',
      one: 'položka',
    );
    return '$count $_temp0';
  }

  @override
  String get fmPrint => 'Vytisknout';

  @override
  String get fmAddToQueue => 'Přidat do fronty';

  @override
  String get fmAddedToQueue => 'Přidáno do fronty';

  @override
  String fmQueueTargetTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Kde vytisknout $count souborů?',
      few: 'Kde vytisknout $count soubory?',
      one: 'Kde vytisknout tento soubor?',
    );
    return '$_temp0';
  }

  @override
  String fmQueueCostCenterTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Kterému nákladovému středisku naúčtovat těchto $count úloh?',
      few: 'Kterému nákladovému středisku naúčtovat tyto $count úlohy?',
      one: 'Kterému nákladovému středisku naúčtovat tuto úlohu?',
    );
    return '$_temp0';
  }

  @override
  String get fmQueueTargetAuto => 'Model podle souboru';

  @override
  String get fmQueueTargetAutoHint =>
      'Každý soubor čeká na tiskárnu modelu, pro který byl naslicován';

  @override
  String fmAddedToQueuePartial(int added, int total, String reason) {
    return 'Do fronty přidáno $added z $total souborů. $reason';
  }

  @override
  String get fmQueueErrWrongModel => 'Naslicováno pro jiný model tiskárny.';

  @override
  String get fmQueueErrNotSliced =>
      'Nenaslicováno – do fronty lze přidat jen soubory s G-kódem.';

  @override
  String get fmFileDetails => 'Fotografie, odkaz a poznámky';

  @override
  String get fmPhotosEmpty => 'Zatím žádné fotografie výtisku';

  @override
  String get fmPhotoAdd => 'Přidat fotografii';

  @override
  String get fmPhotoFromCamera => 'Vyfotit';

  @override
  String get fmPhotoFromGallery => 'Vybrat z galerie';

  @override
  String get fmPhotoFromFiles => 'Vybrat ze souborů';

  @override
  String get fmPhotoAdded => 'Fotografie přidána';

  @override
  String get fmPhotoDelete => 'Smazat fotografii';

  @override
  String get fmPhotoDeleteConfirm => 'Smazat tuto fotografii ze souboru?';

  @override
  String get fmPhotoDeleted => 'Fotografie smazána';

  @override
  String get fmPhotoErrType =>
      'Lze přidat pouze fotografie JPG, PNG nebo WebP.';

  @override
  String get fmPhotoErrTooLarge => 'Fotografie je větší než 10 MB.';

  @override
  String get fmPhotoPickFailed =>
      'Kameru nebo výběr souboru se nepodařilo otevřít.';

  @override
  String get fmLink => 'Odkaz';

  @override
  String get fmLinkNone => 'Bez odkazu';

  @override
  String get fmLinkEdit => 'Upravit odkaz';

  @override
  String get fmLinkField => 'Adresa';

  @override
  String get fmLinkSaved => 'Odkaz uložen';

  @override
  String get fmLinkErrScheme => 'Odkaz musí začínat http:// nebo https://.';

  @override
  String get linkOpenFailed => 'Odkaz se nepodařilo otevřít.';

  @override
  String get fmSource => 'Importováno z';

  @override
  String get fmNotes => 'Poznámky';

  @override
  String get fmNotesNone => 'Bez poznámek';

  @override
  String get fmNotesEdit => 'Upravit poznámky';

  @override
  String get fmNotesSaved => 'Poznámky uloženy';

  @override
  String get fmGroupAsVariants => 'Seskupit jako verze';

  @override
  String get fmQueueAsVariants => 'Zařadit jako jednu úlohu';

  @override
  String get fmUngroupVariants => 'Zrušit seskupení';

  @override
  String fmVariantsGrouped(int count) {
    return 'Soubory seskupeny jako verze: $count';
  }

  @override
  String get fmVariantsUngrouped => 'Seskupení verzí zrušeno';

  @override
  String fmVariantsMemberCount(int count) {
    return 'Počet verzí: $count';
  }

  @override
  String get fmVariantsGone => 'Tato skupina již neexistuje';

  @override
  String get fmUpload => 'Nahrát soubor';

  @override
  String get fmAddFiles => 'Přidat soubory';

  @override
  String get fmUploading => 'Nahrávání…';

  @override
  String fmUploaded(String name) {
    return 'Nahráno: $name';
  }

  @override
  String get fmUploadFailed => 'Nahrávání selhalo';

  @override
  String fmSelectedCount(int count) {
    return 'Vybráno: $count';
  }

  @override
  String fmStatsFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'souborů',
      few: 'soubory',
      one: 'soubor',
    );
    return '$count $_temp0';
  }

  @override
  String fmStatsFolders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'složek',
      few: 'složky',
      one: 'složka',
    );
    return '$count $_temp0';
  }

  @override
  String fmStatsFree(String size) {
    return 'Volné místo: $size';
  }

  @override
  String get fmTrash => 'Koš';

  @override
  String get fmTrashTitle => 'Koš';

  @override
  String get fmTrashEmpty => 'Koš je prázdný';

  @override
  String get fmRestore => 'Obnovit';

  @override
  String get fmRestored => 'Obnoveno';

  @override
  String get fmEmptyTrash => 'Vysypat koš';

  @override
  String get fmEmptyTrashConfirm =>
      'Trvale smazat všechny soubory v koši? Tuto akci nelze vrátit.';

  @override
  String get fmHardDelete => 'Trvale smazat';

  @override
  String fmHardDeleteConfirm(String name) {
    return 'Trvale smazat „$name“? Tuto akci nelze vrátit.';
  }

  @override
  String get fmDeletedForever => 'Trvale smazáno';

  @override
  String get fmTags => 'Štítky';

  @override
  String get fmTagsFilterTitle => 'Filtrovat podle štítků';

  @override
  String get fmTagsFilterHint =>
      'Štítky prohledávají celou knihovnu – aktuální složka se ignoruje.';

  @override
  String get fmTagsManage => 'Spravovat štítky';

  @override
  String get fmTagsEmpty => 'Zatím žádné štítky';

  @override
  String get fmTagsNone => 'Bez štítků';

  @override
  String get fmTagsApply => 'Použít';

  @override
  String get fmTagNew => 'Nový štítek';

  @override
  String get fmTagName => 'Název štítku';

  @override
  String get fmTagRename => 'Přejmenovat štítek';

  @override
  String get fmTagDelete => 'Smazat štítek';

  @override
  String fmTagDeleteConfirm(String name) {
    return 'Smazat štítek „$name“? Soubory přijdou pouze o tento štítek, ostatní údaje zůstanou.';
  }

  @override
  String get fmTagCreated => 'Štítek vytvořen';

  @override
  String get fmTagDeleted => 'Štítek smazán';

  @override
  String get fmTagExists => 'Štítek s tímto názvem již existuje';

  @override
  String get fmTagsSaved => 'Štítky aktualizovány';

  @override
  String fmTagsPartial(int count, int total) {
    return 'Aktualizováno $count z $total souborů – ostatní nemáte oprávnění upravovat';
  }

  @override
  String fmTagsBulkTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'souborů',
      few: 'soubory',
      one: 'soubor',
    );
    return 'Označit $count $_temp0';
  }

  @override
  String get fmTagsAdd => 'Přidat';

  @override
  String get fmTagsRemove => 'Odebrat';

  @override
  String get fmTagsReplace => 'Nahradit';

  @override
  String fmTagsReplaceConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'souborů',
      few: 'souborů',
      one: 'souboru',
    );
    return 'Nahradit všechny štítky u $count $_temp0 vybranými štítky?';
  }

  @override
  String get fmTagsPickSome => 'Vyberte alespoň jeden štítek';

  @override
  String get makerworldTitle => 'MakerWorld';

  @override
  String get modelSourcesTitle => 'Zdroje modelů';

  @override
  String get manyfoldTitle => 'Manyfold';

  @override
  String get mfDescription =>
      'Procházejte a prohledávejte knihovnu Manyfold a importujte její soubory pro slicování a tisk.';

  @override
  String get mfNotConnectedTitle => 'Manyfold není připojen';

  @override
  String get mfNotConnectedBody =>
      'Požádejte správce o připojení knihovny Manyfold.';

  @override
  String get mfConnectionTitle => 'Připojení Manyfold';

  @override
  String get mfConnectionHelp =>
      'V Manyfold otevřete Nastavení → API a vytvořte aplikaci s rozsahy „public“ a „read“. Sem zadejte její ID klienta a tajný klíč. Bambuddy uvidí modely dostupné vlastníkovi aplikace.';

  @override
  String get mfUrl => 'URL Manyfold';

  @override
  String get mfUrlPlaceholder => 'http://192.168.1.10:3214';

  @override
  String get mfClientId => 'ID klienta';

  @override
  String get mfClientSecret => 'Tajný klíč klienta';

  @override
  String get mfClientSecretStored => 'Uloženo. Pro zachování ponechte prázdné.';

  @override
  String get mfTest => 'Otestovat spojení';

  @override
  String get mfSave => 'Uložit';

  @override
  String get mfSaved => 'Nastavení uloženo';

  @override
  String mfTestOk(int count) {
    return 'Připojeno. Modely dostupné pro Bambuddy: $count';
  }

  @override
  String get mfDisconnect => 'Odpojit';

  @override
  String get mfDisconnectTitle => 'Odpojit Manyfold?';

  @override
  String get mfDisconnectBody =>
      'Bambuddy zapomene URL Manyfold, ID klienta a tajný klíč. Importované soubory zůstanou v knihovně.';

  @override
  String get mfDisconnected => 'Manyfold odpojen';

  @override
  String get mfEditConnection => 'Připojení';

  @override
  String get mfSearchPlaceholder => 'Hledat modely';

  @override
  String mfModelCount(int count) {
    return 'Modely: $count';
  }

  @override
  String get mfNoModels => 'Žádné modely nenalezeny.';

  @override
  String get mfPrevious => 'Předchozí';

  @override
  String get mfNext => 'Další';

  @override
  String mfPage(int page) {
    return 'Stránka $page';
  }

  @override
  String get mfOpenInManyfold => 'Otevřít v Manyfold';

  @override
  String get mfLicense => 'Licence';

  @override
  String get mfFiles => 'Soubory';

  @override
  String get mfNoFiles => 'Tento model nemá žádné soubory.';

  @override
  String get mfImportTo => 'Importovat do';

  @override
  String get mfFolderAuto => 'Složka Manyfold';

  @override
  String get mfImport => 'Importovat';

  @override
  String get mfImporting => 'Importování…';

  @override
  String mfImported(String filename) {
    return 'Importováno: $filename';
  }

  @override
  String get mfAlreadyInLibrary => 'Již je v knihovně';

  @override
  String get mfInLibrary => 'V knihovně';

  @override
  String get mfShowInLibrary => 'Zobrazit v knihovně';

  @override
  String get mfNotImportable =>
      'Bambuddy tento typ neumí slicovat ani tisknout';

  @override
  String get mfSelectAll => 'Vybrat vše';

  @override
  String mfSelectFile(String name) {
    return 'Vybrat $name';
  }

  @override
  String mfImportSelected(int count) {
    return 'Importovat vybrané ($count)';
  }

  @override
  String get mfImportAll => 'Importovat vše';

  @override
  String mfImportProgress(int current, int total) {
    return 'Importování $current/$total';
  }

  @override
  String mfBulkDone(int imported, int existing, int failed) {
    return 'Importováno: $imported · již v knihovně: $existing · selhalo: $failed';
  }

  @override
  String mfBulkFailed(String names, String reason) {
    return 'Neimportováno: $names. $reason';
  }

  @override
  String get mfBulkNothing =>
      'Není co importovat: všechny tisknutelné soubory již jsou v knihovně.';

  @override
  String mfSelectModel(String name) {
    return 'Vybrat $name';
  }

  @override
  String get mfSelectPage => 'Vybrat stránku';

  @override
  String mfModelsSelected(int count) {
    return 'Vybrané modely: $count';
  }

  @override
  String get mfImportModels => 'Importovat jejich soubory';

  @override
  String get mfClearSelection => 'Zrušit výběr';

  @override
  String mfCollectProgress(int current, int total) {
    return 'Načítání modelů $current/$total';
  }

  @override
  String mfModelsUnreadable(String names) {
    return 'Nepodařilo se načíst: $names';
  }

  @override
  String get mfErrNotConfigured => 'Manyfold není připojen.';

  @override
  String get mfErrCredentials =>
      'Manyfold nepřijal ID klienta nebo tajný klíč.';

  @override
  String get mfErrScope =>
      'Aplikace Manyfold potřebuje rozsah „read“. Upravte ho v Manyfold v Nastavení → API.';

  @override
  String get mfErrRateLimited =>
      'Manyfold omezuje přihlašování. Zkuste to za několik minut.';

  @override
  String get mfErrUnreachable =>
      'Bambuddy se nemůže spojit s Manyfold. Zkontrolujte URL a ověřte, že Manyfold běží.';

  @override
  String get mfErrForbidden =>
      'Manyfold odmítl přístup. Ověřte, že vlastník aplikace má k tomuto modelu přístup.';

  @override
  String get mfErrNotFound => 'Manyfold nemůže najít tento model nebo soubor.';

  @override
  String get mfErrTooLarge => 'Soubor je větší než 200 MB.';

  @override
  String get mfErrNotImportable =>
      'Lze importovat pouze soubory 3MF, STL a STEP.';

  @override
  String get mfErrBadUrl =>
      'Zadejte URL Manyfold začínající http:// nebo https://.';

  @override
  String get mfErrSecretRequired => 'Zadejte tajný klíč klienta.';

  @override
  String get mfErrFailed => 'Manyfold odpověděl chybou.';

  @override
  String get mwUrlHint =>
      'https://makerworld.com/en/models/… nebo libovolný odkaz MakerWorld';

  @override
  String get mwResolve => 'Načíst';

  @override
  String get mwEnterUrl => 'Zadejte URL MakerWorld';

  @override
  String get mwUntitledModel => 'Model bez názvu';

  @override
  String mwPlatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count podložek',
      few: '$count podložky',
      one: '1 podložka',
      zero: 'Žádné podložky',
    );
    return '$_temp0';
  }

  @override
  String get mwNoPlates => 'Pro tento model nebyly nalezeny žádné podložky.';

  @override
  String get mwImport => 'Importovat';

  @override
  String mwShowAllPlates(int count) {
    return 'Zobrazit všechny podložky ($count)';
  }

  @override
  String get mwShowLess => 'Zobrazit méně';

  @override
  String get mwInLibrary => 'V knihovně';

  @override
  String get mwImported => 'Importováno do knihovny';

  @override
  String get mwAlreadyInLibrary => 'Již je v knihovně';

  @override
  String get mwViewInFiles => 'Otevřít soubory';

  @override
  String get mwRecentImports => 'Nedávné importy';

  @override
  String get mwNoRecent => 'Zatím žádné nedávné importy';

  @override
  String get mwOpenOnMakerworld => 'Otevřít na MakerWorld';

  @override
  String get mwLoginRequired =>
      'Pro stahování modelů z MakerWorld se přihlaste k účtu Bambu Cloud.';

  @override
  String get cloudAccountMenu => 'Účet Bambu Cloud';

  @override
  String get cloudAccountTitle => 'Bambu Cloud';

  @override
  String get cloudCredsNote =>
      'Přihlaste se účtem Bambu Lab. Tyto údaje slouží pouze ke stahování modelů z MakerWorld.';

  @override
  String get cloudEmail => 'E-mail';

  @override
  String get cloudPassword => 'Heslo';

  @override
  String get cloudShowPassword => 'Zobrazit heslo';

  @override
  String get cloudHidePassword => 'Skrýt heslo';

  @override
  String get cloudRegionGlobal => 'Celosvětově';

  @override
  String get cloudRegionChina => 'Čína';

  @override
  String get cloudSignIn => 'Přihlásit se';

  @override
  String get cloudSignOut => 'Odhlásit se';

  @override
  String get cloudSignedIn => 'Přihlášeno';

  @override
  String get cloudSignedInOk => 'Přihlášeno do Bambu Cloud';

  @override
  String get cloudSignInFailed => 'Přihlášení selhalo';

  @override
  String get cloudFillCredentials => 'Zadejte e-mail a heslo';

  @override
  String get cloudVerify => 'Ověřit';

  @override
  String get cloudVerificationCode => 'Ověřovací kód';

  @override
  String get cloudVerificationPrompt =>
      'Pro dokončení přihlášení zadejte ověřovací kód.';

  @override
  String get cloudEnterCode => 'Zadejte ověřovací kód';

  @override
  String get swatchCodesMenu => 'Kódy vzorků';

  @override
  String get swatchCodesTitle => 'Kódy vzorků';

  @override
  String get swatchSearchHint => 'Hledat podle kódu nebo názvu';

  @override
  String get swatchSectionCodes => 'Kódy';

  @override
  String get swatchSectionUncoded => 'Filamenty ve skladu bez kódů';

  @override
  String get swatchNoCodes => 'Zatím žádné kódy vzorků';

  @override
  String get swatchNoCodesHint => 'Vytvořte kód pro označení vzorku filamentu.';

  @override
  String swatchNoMatch(String query) {
    return 'Žádné kódy neodpovídají „$query“';
  }

  @override
  String get swatchAllCoded => 'Všechny filamenty ve skladu mají kódy';

  @override
  String get swatchNewCode => 'Nový kód';

  @override
  String get swatchGenerate => 'Vygenerovat';

  @override
  String get swatchGenerateCode => 'Vygenerovat kód';

  @override
  String get swatchExists => 'Tento filament již má kód';

  @override
  String swatchCreatedSnack(String code) {
    return 'Kód $code vytvořen';
  }

  @override
  String swatchUpdatedSnack(String code) {
    return 'Kód $code aktualizován';
  }

  @override
  String swatchCopied(String code) {
    return 'Zkopírováno: $code';
  }

  @override
  String get swatchDelete => 'Smazat';

  @override
  String get swatchDeleteTitle => 'Smazat kód?';

  @override
  String swatchDeleteBody(String code, String name) {
    return 'Kód $code pro $name bude odstraněn.';
  }

  @override
  String get swatchExport => 'Exportovat';

  @override
  String get swatchImport => 'Importovat';

  @override
  String get swatchExportEmpty => 'Žádné kódy k exportu';

  @override
  String swatchExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Exportováno $count kódů',
      few: 'Exportovány $count kódy',
      one: 'Exportován 1 kód',
    );
    return '$_temp0';
  }

  @override
  String get swatchExportFailed => 'Export selhal';

  @override
  String get swatchImportTitle => 'Importovat kódy?';

  @override
  String swatchImportWarning(int existing, int incoming) {
    return 'Stávající kódy (počet: $existing) budou nahrazeny kódy ze souboru (počet: $incoming). Tuto akci nelze vrátit.';
  }

  @override
  String get swatchImportConfirm => 'Nahradit vše';

  @override
  String swatchImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Importováno $count kódů',
      few: 'Importovány $count kódy',
      one: 'Importován 1 kód',
    );
    return '$_temp0';
  }

  @override
  String get swatchImportFailed => 'Soubor se nepodařilo načíst';

  @override
  String get swatchImportEmpty => 'V souboru nebyly nalezeny kódy';

  @override
  String get swatchFormTitle => 'Nový kód vzorku';

  @override
  String get swatchEditTitle => 'Upravit kód';

  @override
  String get swatchSave => 'Uložit';

  @override
  String get swatchRegenerate => 'Vygenerovat znovu';

  @override
  String get swatchFieldCode => 'Kód';

  @override
  String get swatchCodeInvalid =>
      'Použijte 6 znaků: číslice a písmena kromě 0, 1, I, L a O';

  @override
  String get swatchCodeTaken => 'Tento kód se již používá';

  @override
  String get swatchFieldBrand => 'Výrobce';

  @override
  String get swatchFieldMaterial => 'Materiál';

  @override
  String get swatchFieldVariant => 'Varianta';

  @override
  String get swatchFieldColor => 'Barva';

  @override
  String get swatchFieldHex => 'Barva v hex zápisu';

  @override
  String get swatchMaterialRequired => 'Materiál je povinný';

  @override
  String get swatchNoCatalogColors =>
      'Katalogové barvy nejsou dostupné. Zadejte název barvy a hex kód ručně.';

  @override
  String get projectsMenu => 'Projekty';

  @override
  String get projectsTitle => 'Projekty';

  @override
  String get projectsEmpty => 'Zatím žádné projekty';

  @override
  String get projectsFilterAll => 'Všechny';

  @override
  String get projectCreate => 'Nový projekt';

  @override
  String get projectEdit => 'Upravit projekt';

  @override
  String get projectDelete => 'Smazat';

  @override
  String get projectDeleteTitle => 'Smazat projekt?';

  @override
  String projectDeleteBody(String name) {
    return 'Projekt „$name“ bude odstraněn. Propojené tisky zůstanou v archivu.';
  }

  @override
  String get projectDeleted => 'Projekt smazán';

  @override
  String get projectSaved => 'Projekt uložen';

  @override
  String get projectName => 'Název';

  @override
  String get projectNameRequired => 'Název je povinný';

  @override
  String get projectDescription => 'Popis';

  @override
  String get projectNotes => 'Poznámky';

  @override
  String get projectStatus => 'Stav';

  @override
  String get projectPriority => 'Priorita';

  @override
  String get projectColor => 'Barva';

  @override
  String get projectDueDate => 'Termín dokončení';

  @override
  String get projectDueDateClear => 'Vymazat';

  @override
  String get projectBudget => 'Rozpočet';

  @override
  String get projectTargetCount => 'Cílový počet podložek';

  @override
  String get projectTargetPartsCount => 'Cílový počet dílů';

  @override
  String get projectTargetSets => 'Cílový počet sad';

  @override
  String get projectTargetSetsHint =>
      'Kolikrát se má vytisknout každý soubor projektu';

  @override
  String get projectTags => 'Štítky (oddělené čárkami)';

  @override
  String get projectUrl => 'Odkaz';

  @override
  String get projectParent => 'Nadřazený projekt';

  @override
  String get projectParentNone => 'Žádný';

  @override
  String get projectSave => 'Uložit';

  @override
  String get projectStatusPlanning => 'Plánování';

  @override
  String get projectStatusActive => 'Aktivní';

  @override
  String get projectStatusOnHold => 'Odložený';

  @override
  String get projectStatusCompleted => 'Dokončený';

  @override
  String get projectStatusArchived => 'Archivovaný';

  @override
  String get projectPriorityLow => 'Nízká';

  @override
  String get projectPriorityNormal => 'Běžná';

  @override
  String get projectPriorityHigh => 'Vysoká';

  @override
  String get projectPriorityUrgent => 'Naléhavá';

  @override
  String get projectTabBom => 'Kusovník';

  @override
  String get projectTabTimeline => 'Časová osa';

  @override
  String get projectTabFiles => 'Soubory';

  @override
  String get projectTabAttachments => 'Přílohy';

  @override
  String get projectStatProgress => 'Průběh';

  @override
  String get projectStatPartsProgress => 'Díly';

  @override
  String get projectStatSets => 'Úplné sady';

  @override
  String projectSetsOfTarget(int done, int target) {
    return '$done z $target';
  }

  @override
  String get projectStatPrints => 'Podložky';

  @override
  String get projectStatCompleted => 'Dokončené';

  @override
  String get projectStatFailed => 'Selhané';

  @override
  String get projectStatQueued => 'Ve frontě';

  @override
  String get projectStatPrintTime => 'Doba tisku';

  @override
  String get projectStatFilament => 'Filament';

  @override
  String get projectStatCost => 'Odhad nákladů';

  @override
  String get projectStatEnergy => 'Energie';

  @override
  String get projectStatBom => 'Kusovník';

  @override
  String get projectChildren => 'Podprojekty';

  @override
  String projectDueOn(String date) {
    return 'Termín $date';
  }

  @override
  String get projectAddArchives => 'Přidat archivované tisky';

  @override
  String get archiveAddToProject => 'Přidat do projektu';

  @override
  String get projectArchivesAdded => 'Přidáno do projektu';

  @override
  String get projectPickTitle => 'Vybrat projekt';

  @override
  String get projectBomEmpty => 'Kusovník je prázdný';

  @override
  String get bomAdd => 'Přidat položku';

  @override
  String get bomEditTitle => 'Upravit položku';

  @override
  String get bomAddTitle => 'Nová položka';

  @override
  String get bomName => 'Název';

  @override
  String get bomQtyNeeded => 'Množství';

  @override
  String get bomUnitPrice => 'Jednotková cena';

  @override
  String get bomSourcingUrl => 'URL dodavatele';

  @override
  String get bomRemarks => 'Poznámky';

  @override
  String get bomDelete => 'Smazat položku';

  @override
  String get projectTimelineEmpty => 'Zatím žádné události';

  @override
  String get projectAttachmentsEmpty => 'Žádné přílohy';

  @override
  String get projectFilesEmpty => 'Žádné tisknutelné soubory';

  @override
  String get projectAttachmentUpload => 'Nahrát soubor';

  @override
  String get projectAttachmentDownload => 'Stáhnout';

  @override
  String get projectAttachmentDelete => 'Smazat';

  @override
  String get projectAttachmentDeleted => 'Příloha smazána';

  @override
  String get projectAttachmentUploaded => 'Příloha nahrána';

  @override
  String projectFileSaved(String path) {
    return 'Uloženo do $path';
  }

  @override
  String get projectDownloadFailed => 'Stahování selhalo';

  @override
  String get projectCoverUpload => 'Nastavit úvodní obrázek';

  @override
  String get projectCoverDelete => 'Odstranit úvodní obrázek';

  @override
  String get projectCoverUpdated => 'Úvodní obrázek aktualizován';

  @override
  String get projectCoverRemoved => 'Úvodní obrázek odstraněn';

  @override
  String get projectMenuExport => 'Exportovat';

  @override
  String get projectMenuCreateTemplate => 'Uložit jako šablonu';

  @override
  String get projectMenuImport => 'Importovat projekt';

  @override
  String get projectFromTemplate => 'Vytvořit ze šablony';

  @override
  String projectExported(String path) {
    return 'Exportováno do $path';
  }

  @override
  String get projectTemplateCreated => 'Šablona vytvořena';

  @override
  String get projectImported => 'Projekt importován';

  @override
  String get projectImportFailed => 'Import selhal';

  @override
  String get projectUploading => 'Nahrávání…';

  @override
  String get projectLinkFolder => 'Propojit složku';

  @override
  String get projectNoFoldersToLink => 'Nejsou dostupné složky k propojení';

  @override
  String get projectUnlinkFolder => 'Zrušit propojení složky';

  @override
  String get projectFolderLinked => 'Složka propojena';

  @override
  String get projectFolderUnlinked => 'Propojení složky zrušeno';

  @override
  String get projectNotesEmpty => 'Zatím žádné poznámky';

  @override
  String projectFolderFileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count souborů',
      few: '$count soubory',
      one: '$count soubor',
    );
    return '$_temp0';
  }

  @override
  String projectRemainingShort(int count) {
    return 'Zbývá: $count';
  }

  @override
  String get sliceAction => 'Slicovat';

  @override
  String get sliceTitle => 'Slicovat soubor';

  @override
  String get slicePrinter => 'Tiskárna';

  @override
  String get sliceProcess => 'Proces / kvalita';

  @override
  String get sliceBedType => 'Tisková podložka';

  @override
  String get sliceBedDefault => 'Výchozí (z předvolby)';

  @override
  String get sliceFilament => 'Filament';

  @override
  String sliceFilamentNumbered(String n) {
    return 'Filament $n';
  }

  @override
  String get sliceAutoOrient => 'Automaticky orientovat';

  @override
  String get sliceAutoOrientHint =>
      'Otočí každý objekt na nejvhodnější stranu pro tisk.';

  @override
  String get sliceAutoArrange => 'Automaticky rozmístit';

  @override
  String get sliceAutoArrangeHint => 'Znovu rozmístí objekty na podložce.';

  @override
  String sliceDesignedFor(String printer) {
    return 'Tento soubor je pro $printer';
  }

  @override
  String get sliceUseDesignedPrinter => 'Přepnout';

  @override
  String get sliceAsDesigned => 'Použít nastavení ze souboru';

  @override
  String get sliceAsDesignedHint => 'Nastavení autora místo profilů výše.';

  @override
  String get sliceAsDesignedInactive => 'Nepoužívá se – rozhoduje soubor';

  @override
  String get sliceFilamentUnused => 'Tato podložka ho nepoužívá';

  @override
  String get processSettingsTitle => 'Nastavení procesu';

  @override
  String get sliceProcessSettingsNeedsProcess =>
      'Nejprve vyberte předvolbu procesu';

  @override
  String get sliceProcessSettingsUnchanged => 'Předvolba se používá beze změn';

  @override
  String sliceProcessSettingsChanged(int count) {
    return 'Změněno: $count';
  }

  @override
  String get processSettingsModeSimple => 'Jednoduchý';

  @override
  String get processSettingsModeAdvanced => 'Pokročilý';

  @override
  String get processSettingsModeExpert => 'Expertní';

  @override
  String get processSettingsSearchHint => 'Hledat nastavení';

  @override
  String get processSettingsNoMatches => 'Hledání neodpovídá žádné nastavení.';

  @override
  String get processSettingsRevert => 'Obnovit hodnotu z předvolby';

  @override
  String processSettingsRevertAll(int count) {
    return 'Obnovit $count';
  }

  @override
  String processSettingsOutOfRange(String range) {
    return 'Slicer přijímá $range';
  }

  @override
  String get processSettingsDisabledHint =>
      'Slicer toto při aktuálním nastavení ignoruje.';

  @override
  String get processSettingsUnavailable =>
      'Tento server neumí poskytnout nastavení procesu vybrané předvolby.';

  @override
  String get processSettingsDefaultsOutdatedSidecar =>
      'Zobrazeny výchozí hodnoty sliceru: doprovodný kontejner sliceru je starší než tato funkce a neumí poskytnout hodnoty předvolby. Pro jejich zobrazení aktualizujte jeho obraz. Nezměněné hodnoty se nadále přebírají z předvolby.';

  @override
  String get processSettingsDefaultsNotConfigured =>
      'Zobrazeny výchozí hodnoty sliceru: doprovodný kontejner sliceru není nastavený, takže nelze načíst hodnoty předvolby. Nezměněné hodnoty se nadále přebírají z předvolby.';

  @override
  String get processSettingsDefaultsSidecarUnavailable =>
      'Zobrazeny výchozí hodnoty sliceru: doprovodný kontejner sliceru neodpověděl, takže nelze načíst hodnoty předvolby. Nezměněné hodnoty se nadále přebírají z předvolby.';

  @override
  String get processSettingsDefaultsUnavailable =>
      'Zobrazeny výchozí hodnoty sliceru: hodnoty vybrané předvolby se nepodařilo načíst. Nezměněné hodnoty se nadále přebírají z předvolby.';

  @override
  String get processSettingsFilamentDefault =>
      'Výchozí (vlastní filament oblasti)';

  @override
  String processSettingsFilamentSlot(String slot, String name) {
    return '$slot: $name';
  }

  @override
  String processSettingsFilamentSlotMissing(String slot) {
    return 'Slot $slot – soubor takový slot nemá';
  }

  @override
  String get sliceSelect => 'Klepnutím vyberte';

  @override
  String get sliceStart => 'Slicovat';

  @override
  String get sliceShowAll => 'Všechny';

  @override
  String get sliceSearchHint => 'Hledat předvolby';

  @override
  String get sliceOnlyOnline => 'Pouze připojené tiskárny';

  @override
  String get sliceOnlyOnlineHint =>
      'Profily právě připojených modelů tiskáren pro všechny průměry trysek.';

  @override
  String get sliceOnlyLoaded => 'Pouze vložené cívky';

  @override
  String get sliceOnlyLoadedHint =>
      'Profily filamentů z cívek v připojených tiskárnách vybraného modelu. Ručně vybraný profil zůstane zachován.';

  @override
  String get sliceNoneOnline =>
      'Žádná tiskárna není připojená, proto jsou zobrazeny všechny profily.';

  @override
  String get sliceNoneLoaded =>
      'Žádná vložená cívka nemá profil pro tuto tiskárnu, proto jsou zobrazeny všechny profily filamentu.';

  @override
  String get sliceLoadedNoneOfModel =>
      'Žádná tiskárna tohoto modelu není připojená.';

  @override
  String get sliceLoadedNothing => 'Bez AMS a externí cívky.';

  @override
  String get sliceSpoolUnidentified => 'Nerozpoznaná cívka';

  @override
  String get sliceSpoolEmpty => 'Prázdný';

  @override
  String sliceAllPlates(int count) {
    return 'Slicovat všechny podložky ($count)';
  }

  @override
  String get sliceAllPlatesHint =>
      'Všechny podložky do jednoho souboru. Filamenty pokrývají všechny sloty projektu.';

  @override
  String get sliceTabSpools => 'Cívky';

  @override
  String get sliceTabProfiles => 'Profily';

  @override
  String sliceNeedsMaterial(String material) {
    return 'Podložka potřebuje: $material';
  }

  @override
  String get sliceFilterPrinter => 'Tiskárna';

  @override
  String get sliceFilterMaterial => 'Materiál';

  @override
  String get sliceFilterBrand => 'Značka';

  @override
  String sliceProfilesShown(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total profilů',
      few: '$total profilů',
      one: '1 profilu',
    );
    return '$shown z $_temp0';
  }

  @override
  String get sliceSpoolsUnavailable => 'Nedostupné:';

  @override
  String sliceSpoolFrom(String source) {
    return 'Z cívky · $source';
  }

  @override
  String get sliceSpoolNoProfileShort => 'bez profilu';

  @override
  String get sliceOwnedEmpty =>
      'Pro vaši tiskárnu a filamenty nejsou odpovídající předvolby. Zapněte „Všechny“ pro procházení celého katalogu.';

  @override
  String get sliceNoPresets => 'Žádné dostupné předvolby';

  @override
  String get sliceInProgress => 'Slicování…';

  @override
  String get sliceDone => 'Slicování dokončeno';

  @override
  String get sliceFailed => 'Slicování selhalo';

  @override
  String get sliceExternalFallback =>
      'Uloženo do knihovny serveru – původní složka soubor nepřijala.';

  @override
  String get sliceExternalReadonly => 'Tato složka je pouze pro čtení.';

  @override
  String get sliceExternalNoPath => 'Tato složka nemá nastavenou cestu.';

  @override
  String get sliceExternalUnreachable =>
      'Cesta k této složce nyní není dostupná.';

  @override
  String get sliceExternalNotWritable =>
      'Server nemůže do této složky zapisovat.';

  @override
  String get sliceExternalInvalidName => 'Tato složka nepřijala název souboru.';

  @override
  String get sliceClose => 'Zavřít';

  @override
  String sliceResultTime(String time) {
    return 'Odhad času: $time';
  }

  @override
  String get sliceRefusedStep =>
      'Soubory STEP nelze slicovat. Nejprve model exportujte z CADu jako STL nebo 3MF.';

  @override
  String get sliceRefusedFormat => 'Zdroj musí být ve formátu STL nebo 3MF.';

  @override
  String get sliceRefusedNoSource =>
      'Archiv uchoval jen vytištěný G-kód, nikoli model – není co znovu slicovat.';

  @override
  String sliceResultFilament(String grams) {
    return 'Filament: $grams g';
  }

  @override
  String get sliceTierLocal => 'Místní předvolba';

  @override
  String get sliceTierCloud => 'Bambu Cloud';

  @override
  String get sliceTierOrcaCloud => 'Orca Cloud';

  @override
  String get sliceTierStandard => 'Vestavěné';

  @override
  String get pipelineSection => 'Tiskový postup';

  @override
  String get pipelineApply => 'Použít tiskový postup…';

  @override
  String get pipelineApplyEmpty => 'Žádné uložené tiskové postupy';

  @override
  String pipelineApplied(String name) {
    return 'Použit postup „$name“';
  }

  @override
  String get pipelineSaveAs => 'Uložit jako tiskový postup';

  @override
  String get pipelineNameHint => 'Název tiskového postupu';

  @override
  String get pipelineSaveConfirm => 'Uložit';

  @override
  String get pipelineSaved => 'Tiskový postup uložen';

  @override
  String get pipelineSaveHint =>
      'Tiskárna, proces, filamenty a podložka výše pod názvem, který můžete znovu použít pro další soubor.';

  @override
  String get pipelinesMenu => 'Tiskové postupy';

  @override
  String get pipelinesTitle => 'Tiskové postupy';

  @override
  String get pipelinesEmpty => 'Zatím žádné tiskové postupy';

  @override
  String get pipelinesEmptyHint =>
      'Uložte postup z formuláře slicování – tiskárnu, proces, filamenty a podložku jako celek, který znovu použijete jedním klepnutím.';

  @override
  String pipelineFilamentsCount(int count) {
    return 'Filamenty ($count)';
  }

  @override
  String get pipelineHistory => 'Historie spuštění';

  @override
  String get pipelineCardActions => 'Akce tiskového postupu';

  @override
  String pipelineSlotNumbered(int n) {
    return 'Filament $n';
  }

  @override
  String get pipelineBed => 'Podložka';

  @override
  String get pipelinePresetGone => 'Již není v katalogu';

  @override
  String get pipelineNeedsTarget =>
      'Před spuštěním tohoto postupu nastavte cíl.';

  @override
  String get pipelineNoTargetChip => 'Bez cíle';

  @override
  String get pipelineEditTitle => 'Upravit tiskový postup';

  @override
  String get pipelineDescriptionHint => 'Popis (volitelné)';

  @override
  String get pipelineTargetType => 'Cíl';

  @override
  String get pipelineTargetSpecific => 'Jedna tiskárna';

  @override
  String get pipelineTargetClass => 'Model tiskárny';

  @override
  String get pipelineTargetPickPrinter => 'Vybrat tiskárnu';

  @override
  String get pipelineTargetPickClass => 'Vybrat model';

  @override
  String get pipelineTargetNone => '– bez cíle –';

  @override
  String pipelineTargetPrinterGone(int id) {
    return 'Tiskárna č. $id (odstraněná)';
  }

  @override
  String get pipelineFanout => 'Rozdělení kopií';

  @override
  String get pipelineFanoutMaxParallel =>
      'Co nejvíce souběžně – na všechny vyhovující volné tiskárny';

  @override
  String get pipelineFanoutRoundRobin =>
      'Střídavě – postupně na jednotlivé vyhovující tiskárny';

  @override
  String get pipelineFanoutFillOneFirst =>
      'Nejprve zaplnit jednu – všechny kopie na jedné tiskárně';

  @override
  String get pipelineDelete => 'Smazat tiskový postup';

  @override
  String pipelineDeleteConfirm(String name) {
    return 'Smazat „$name“? Již provedená spuštění si název zachovají.';
  }

  @override
  String get pipelineDeleted => 'Tiskový postup smazán';

  @override
  String get pipelineRun => 'Spustit';

  @override
  String get pipelineRunCopies => 'Kopie';

  @override
  String get pipelineRunStart => 'Spustit';

  @override
  String get pipelineRunStarted => 'Spuštěno';

  @override
  String get pipelineRunAnyway => 'Přesto spustit';

  @override
  String pipelineRunMaxCopies(int max) {
    return 'Tento server povoluje nejvýše $max.';
  }

  @override
  String get pipelineEligibilityOk => 'Připraveno ke spuštění.';

  @override
  String pipelineEligibilityClassCount(int ok, int total) {
    return 'Připravené tiskárny: $ok z $total';
  }

  @override
  String get pipelineEligibilityBlocked =>
      'Toto spuštění nyní nemůže přijmout žádná tiskárna.';

  @override
  String get pipelineEligibilityAdvisory => 'Před spuštěním zkontrolujte.';

  @override
  String get pipelineIssuePrinterNotSet =>
      'Tento postup nemá cílovou tiskárnu.';

  @override
  String get pipelineIssuePrinterNotFound => 'Cílová tiskárna již neexistuje.';

  @override
  String get pipelineIssuePrinterDisabled =>
      'Cílová tiskárna je v bambuddy vypnutá.';

  @override
  String get pipelineIssuePrinterOffline => 'Cílová tiskárna je odpojená.';

  @override
  String get pipelineIssueFilamentType => 'Vložen nesprávný typ filamentu.';

  @override
  String get pipelineIssueFilamentColor => 'Vložený filament má jinou barvu.';

  @override
  String get pipelineIssueAmsSlotMissing =>
      'AMS má méně slotů, než tento postup potřebuje.';

  @override
  String get pipelineIssueFilamentUnverified =>
      'Tuto předvolbu filamentu zde nelze ověřit – zkontrolujte ji sami.';

  @override
  String get pipelineIssueNoClassMatches =>
      'Není přidaná žádná tiskárna tohoto modelu.';

  @override
  String get pipelineIssueClassNotSet =>
      'Tento postup nemá nastavený model tiskárny.';

  @override
  String pipelineIssueSlot(int n) {
    return 'Slot $n';
  }

  @override
  String pipelineIssueWantedGot(String expected, String actual) {
    return 'požadováno $expected, vloženo $actual';
  }

  @override
  String pipelineIssueWanted(String expected) {
    return 'požadováno $expected';
  }

  @override
  String get pipelineRunsTitle => 'Spuštění tiskových postupů';

  @override
  String get pipelineRunsEmpty => 'Zatím žádná spuštění';

  @override
  String get pipelineRunsNoneMatch => 'Filtrům neodpovídá žádné spuštění';

  @override
  String get pipelineRunsFilter => 'Filtrovat spuštění';

  @override
  String get copiesLess => 'O jednu kopii méně';

  @override
  String get copiesMore => 'O jednu kopii více';

  @override
  String get pipelineEligible => 'Připraveno';

  @override
  String get pipelineIneligible => 'Nepřipraveno';

  @override
  String pipelineRunsFilterActive(int count) {
    return 'Filtrovat spuštění (aktivní: $count)';
  }

  @override
  String get pipelineRunsFilterAny => 'Libovolný';

  @override
  String get pipelineRunsFilterStatus => 'Stav';

  @override
  String get pipelineRunsFilterStatusHint =>
      'Odpovídá poslednímu zapsanému stavu. Spuštění tak může stále odpovídat předchozímu kroku.';

  @override
  String get pipelineRunsFilterTarget => 'Cíl';

  @override
  String get pipelineRunsFilterTargetHint =>
      'Aktuální cíl postupu – změna cíle přesune celou jeho historii.';

  @override
  String get pipelineRunsFilterPipelineHint =>
      'Podle smazaného postupu nelze filtrovat spuštění.';

  @override
  String get pipelineRunsFilterClear => 'Vymazat filtry';

  @override
  String get pipelineRunsLoadMore => 'Načíst další';

  @override
  String pipelineRunsShowingAll(int count) {
    return 'Zobrazeno vše ($count)';
  }

  @override
  String get pipelineRunsDone => 'Hotovo';

  @override
  String get pipelineRunsClear => 'Vymazat dokončené';

  @override
  String pipelineRunsCleared(int count) {
    return 'Odstraněno: $count';
  }

  @override
  String get pipelineRunsClearConfirm =>
      'Odstranit ze seznamu všechna dokončená spuštění?';

  @override
  String pipelineRunCopiesProgress(int done, int total) {
    return 'Kopie: $done z $total';
  }

  @override
  String get pipelineRunCancel => 'Zrušit spuštění';

  @override
  String get pipelineRunCancelConfirm =>
      'Zrušit toto spuštění? Neodeslané kopie budou zahozeny. Již probíhající tisk je nutné zastavit přímo na tiskárně.';

  @override
  String get pipelineRunCancelled => 'Spuštění zrušeno';

  @override
  String get pipelineRunRetry => 'Zopakovat selhané';

  @override
  String pipelineRunRetryStarted(int count) {
    return 'Opakování kopií: $count';
  }

  @override
  String get pipelineRunOverridden => 'Spuštěno navzdory neúspěšné kontrole';

  @override
  String get pipelineRunDeletedPipeline => 'Smazaný tiskový postup';

  @override
  String pipelineRunSource(String name) {
    return 'Ze souboru $name';
  }

  @override
  String pipelineRunRetryOf(int id) {
    return 'Opakování spuštění č. $id';
  }

  @override
  String pipelineRunOnPrinter(String printer) {
    return 'Na tiskárně $printer';
  }

  @override
  String pipelineRunOnClass(String model) {
    return 'Na libovolné tiskárně $model';
  }

  @override
  String get pipelineStatusQueued => 'Ve frontě';

  @override
  String get pipelineStatusSlicing => 'Slicování';

  @override
  String get pipelineStatusDispatching => 'Odesílání';

  @override
  String get pipelineStatusInProgress => 'Tiskne';

  @override
  String get pipelineStatusCompleted => 'Dokončeno';

  @override
  String get pipelineStatusFailed => 'Selhalo';

  @override
  String get pipelineStatusPartial => 'Částečně selhalo';

  @override
  String get pipelineStatusCancelled => 'Zrušeno';

  @override
  String get pipelineStatusUnknown => 'Neznámý';

  @override
  String pipelineJobCopy(int n) {
    return 'Kopie $n';
  }

  @override
  String get pipelineJobPending => 'Čeká';

  @override
  String get pipelineJobAwaitingPrinter => 'Čekání na tiskárnu';

  @override
  String get pipelineJobQueued => 'Ve frontě';

  @override
  String get pipelineJobPrinting => 'Tiskne';

  @override
  String get pipelineJobCompleted => 'Hotovo';

  @override
  String get pipelineJobFailed => 'Selhalo';

  @override
  String get pipelineJobCancelled => 'Zrušeno';

  @override
  String get pipelineJobUnknown => 'Neznámý';

  @override
  String get queueFilamentMapping => 'Přiřazení filamentů';

  @override
  String get mappingNoSlots => 'Soubor nemá údaje o filamentu.';

  @override
  String mappingNoAms(String printer) {
    return 'V AMS tiskárny $printer nejsou vložené filamenty.';
  }

  @override
  String get mappingPickTray => 'Vybrat slot AMS';

  @override
  String get mappingExternalSpool => 'Externí cívka';

  @override
  String get mappingSaved => 'Přiřazení filamentů uloženo';

  @override
  String get mappingStatusReady => 'Připraveno';

  @override
  String get mappingStatusColorMismatch => 'Neshoda barev';

  @override
  String get mappingStatusTypeNotFound => 'Typ nenalezen';

  @override
  String get mappingTapToChange => 'Klepnutím na filament změníte jeho slot';

  @override
  String get mappingExactColor => 'Přesná shoda barvy';

  @override
  String mappingSameTypeOtherColor(String required, String loaded) {
    return 'Stejný typ, jiná barva: požadováno $required, ve slotu je $loaded';
  }

  @override
  String get mappingTypeNotLoaded => 'Typ filamentu není vložen';

  @override
  String get mappingManual => 'Vybrán ručně';

  @override
  String mappingRequired(String name, String color) {
    return 'Požadováno: $name, $color';
  }

  @override
  String get mappingUseSlicer => 'Přiřazení ze sliceru';

  @override
  String get mappingUseSlicerHint =>
      'Použije pro všechny sloty přiřazení AMS uložené slicerem s tímto tiskem místo hledání shody typu a barvy.';

  @override
  String get mappingReRead => 'Načíst znovu';

  @override
  String mappingFtsSameInlet(String inlet) {
    return 'Všechny filamenty tohoto tisku jsou na vstupu IN-$inlet zařízení Filament Track Switch. Přepínání filamentů na stejném vstupu je pomalejší. Pro urychlení přesuňte jeden do AMS na druhém vstupu.';
  }

  @override
  String get mappingRackPosition => 'Pozice v zásobníku';

  @override
  String get mappingRackPositionHint =>
      'Která tryska v zásobníku tiskne tento filament. Pozice jsou číslované stejně jako na tiskárně.';

  @override
  String mappingRackNeeds(String nozzle) {
    return 'Tento filament vyžaduje trysku $nozzle.';
  }

  @override
  String get mappingRackEmptyPosition => 'Tato pozice zásobníku je prázdná';

  @override
  String mappingRackWrongNozzle(String has, String needs) {
    return 'Obsahuje trysku $has; tento filament vyžaduje $needs';
  }

  @override
  String mappingRackSlot(int position) {
    return 'R$position';
  }

  @override
  String get colorFamilyRed => 'Červená';

  @override
  String get colorFamilyOrange => 'Oranžová';

  @override
  String get colorFamilyYellow => 'Žlutá';

  @override
  String get colorFamilyGreen => 'Zelená';

  @override
  String get colorFamilyCyan => 'Azurová';

  @override
  String get colorFamilyBlue => 'Modrá';

  @override
  String get colorFamilyPurple => 'Fialová';

  @override
  String get colorFamilyPink => 'Růžová';

  @override
  String get colorFamilyBrown => 'Hnědá';

  @override
  String get colorFamilyWhite => 'Bílá';

  @override
  String get colorFamilyLightGray => 'Světle šedá';

  @override
  String get colorFamilyGray => 'Šedá';

  @override
  String get colorFamilyDarkGray => 'Tmavě šedá';

  @override
  String get colorFamilyBlack => 'Černá';

  @override
  String get colorFamilyClear => 'Průhledná';

  @override
  String get colorFamilyUnknown => 'Neznámá';

  @override
  String get plateClearTitle => 'Je podložka prázdná?';

  @override
  String get plateClearBody =>
      'Před spuštěním tisku ověřte, že je tisková podložka prázdná.';

  @override
  String get plateClearConfirm => 'Podložka je prázdná';

  @override
  String get plateClearAction => 'Označit podložku jako prázdnou';

  @override
  String get plateClearBadge => 'Podložka není vyprázdněná';

  @override
  String get plateClearedSnack => 'Podložka označena jako prázdná';

  @override
  String get plateClearNeedsOnline =>
      'Tento server uvolní podložku pouze u připojené tiskárny. Pro použití u vypnuté tiskárny aktualizujte server.';

  @override
  String get pfmTitle => 'Správce souborů';

  @override
  String get pfmTooltip => 'Soubory v tiskárně';

  @override
  String pfmStorageUsed(String size) {
    return 'Využito: $size';
  }

  @override
  String get pfmTabRoot => 'Kořenová složka';

  @override
  String get pfmTabCache => 'Mezipaměť';

  @override
  String get pfmTabModels => 'Modely';

  @override
  String get pfmTabTimelapse => 'Časosběry';

  @override
  String get pfmSearchHint => 'Filtrovat soubory…';

  @override
  String get pfmSortTooltip => 'Seřadit';

  @override
  String get pfmRefreshTooltip => 'Obnovit';

  @override
  String get pfmSortNameAsc => 'Název (A–Z)';

  @override
  String get pfmSortNameDesc => 'Název (Z–A)';

  @override
  String get pfmSortSizeLargest => 'Velikost (od největších)';

  @override
  String get pfmSortSizeSmallest => 'Velikost (od nejmenších)';

  @override
  String get pfmSortDateNewest => 'Datum (od nejnovějších)';

  @override
  String get pfmSortDateOldest => 'Datum (od nejstarších)';

  @override
  String get pfmUp => 'O složku výše';

  @override
  String get pfmSelectAll => 'Vybrat vše';

  @override
  String get pfmDeselectAll => 'Zrušit celý výběr';

  @override
  String pfmSelected(int count) {
    return 'Vybráno: $count';
  }

  @override
  String get pfmEmpty => 'Tato složka je prázdná';

  @override
  String get pfmNoMatches => 'Filtru neodpovídají žádné soubory';

  @override
  String get pfmPrinterUnavailable =>
      'Tiskárna neodpověděla, proto nelze vypsat její soubory';

  @override
  String get pfmDownloadTooLarge =>
      'Výběr je příliš velký na zabalení serverem';

  @override
  String get pfmDownloadNoServerSpace =>
      'Server nemá místo pro přípravu tohoto stažení';

  @override
  String get pfmDownloadTookTooLong =>
      'Příprava stažení trvala příliš dlouho a server ji ukončil';

  @override
  String get pfmPreparingOnServer => 'Příprava na serveru…';

  @override
  String get pfmDownloading => 'Stahování…';

  @override
  String get pfmDownloadCancelled => 'Stahování zrušeno';

  @override
  String get pfmDownloadPrepareFailed => 'Server nemohl připravit toto stažení';

  @override
  String pfmDownloadPartial(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vynecháno $count souborů, které se nepodařilo načíst z tiskárny',
      few: 'Vynechány $count soubory, které se nepodařilo načíst z tiskárny',
      one: 'Vynechán jeden soubor, který se nepodařilo načíst z tiskárny',
    );
    return '$_temp0';
  }

  @override
  String get pfmDownloadSaved => 'Soubor uložen';

  @override
  String get pfmDownloadNotSaved =>
      'Soubor se nepodařilo uložit na vybrané místo';

  @override
  String get pfmDownload => 'Stáhnout';

  @override
  String get pfmDelete => 'Smazat';

  @override
  String get pfmDeleteConfirmTitle => 'Smazat soubory?';

  @override
  String pfmDeleteConfirmBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'souborů',
      few: 'soubory',
      one: 'soubor',
    );
    return 'Trvale smazat $count $_temp0 z tiskárny? Tuto akci nelze vrátit.';
  }

  @override
  String pfmDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Smazáno $count souborů',
      few: 'Smazány $count soubory',
      one: 'Smazán $count soubor',
    );
    return '$_temp0';
  }

  @override
  String get wearConnectionFailed => 'Spojení selhalo';

  @override
  String get wearNoPrinters => 'Žádné tiskárny';

  @override
  String get wearPrinterUnavailable => 'Tiskárna nedostupná';

  @override
  String get wearWaitingForState => 'Čekání na stav';

  @override
  String get wearNoActions => 'Žádné dostupné akce';

  @override
  String get wearClearPlate => 'Vyprázdnit podložku';

  @override
  String get wearPlateCleared => 'Podložka prázdná';

  @override
  String get wearPlateNeedsOnline => 'Server vyžaduje připojenou tiskárnu';

  @override
  String get wearStarted => 'Spuštěno';

  @override
  String get wearNothingQueuedHere => 'Pro tuto tiskárnu nic ve frontě';

  @override
  String get wearPhoneUnreachable => 'Telefon nedostupný';

  @override
  String get wearPhoneNoResponse => 'Telefon neodpověděl';

  @override
  String get wearConfirm => 'Potvrdit';

  @override
  String get wearAuthKey => 'Klíč';

  @override
  String get wearAuthLogin => 'Přihlášení';

  @override
  String get wearSetupPhoneTitle => 'Nastavit z telefonu';

  @override
  String get wearSetupPhoneBody =>
      'Otevřete Bambuddy na spárovaném telefonu. Hodinky z něj převezmou server a přihlášení.';

  @override
  String get wearSetupPhoneCheck => 'Zkontrolovat znovu';

  @override
  String get wearSetupPhoneEmpty => 'Zatím nic z telefonu.';

  @override
  String get wearPhoneAppMissing => 'Ještě není v telefonu?';

  @override
  String get wearPhoneAppInstall => 'Nainstalovat do telefonu';

  @override
  String get wearPhoneAppOpened => 'Pokračujte na telefonu';

  @override
  String get wearPhoneAppOpenFailed => 'Telefon není dostupný.';

  @override
  String get wearSetupDemo => 'Ukázka';

  @override
  String get wearSettingsTitle => 'Nastavení';

  @override
  String get wearFromPhone => 'Z telefonu';

  @override
  String get wearFromPhoneUse => 'Použít tento server';

  @override
  String get wearFromPhoneLater => 'Teď ne';

  @override
  String get wearAuthNone => 'Bez přihlášení';

  @override
  String get wearFromPhoneWaiting => 'Telefon nabízí jiný server.';

  @override
  String get wearCurrentServer => 'Aktuální server';

  @override
  String get wearOk => 'OK';

  @override
  String get commonOn => 'Zapnuto';

  @override
  String get commonOff => 'Vypnuto';

  @override
  String get commonAuto => 'Automaticky';

  @override
  String get queueEdit => 'Upravit';

  @override
  String get queueEditTitle => 'Upravit položku fronty';

  @override
  String get queueEditSave => 'Uložit';

  @override
  String get queueEditSaved => 'Položka fronty aktualizována';

  @override
  String get queueCreateTitle => 'Tisk';

  @override
  String get queueCreateSubmit => 'Vytisknout';

  @override
  String get queueCreateAdded => 'Přidáno do fronty';

  @override
  String get queueEditPrintJob => 'Tisková úloha';

  @override
  String get queueEditTarget => 'Cíl';

  @override
  String get queueEditSpecificPrinter => 'Konkrétní tiskárna';

  @override
  String get queueEditPrinter => 'Tiskárna';

  @override
  String queueEditAnyModel(String model) {
    return 'Libovolná tiskárna $model';
  }

  @override
  String get queueEditAnyModelGeneric => 'Libovolný model';

  @override
  String get queueEditTargetModel => 'Model';

  @override
  String get queueEditTargetLocation => 'Umístění';

  @override
  String get queueEditAnyLocation => 'Libovolné umístění';

  @override
  String get queueEditMappingNeedsPrinter =>
      'Pro přiřazení filamentů vyberte tiskárnu';

  @override
  String queueEditMappingSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'slotů',
      few: 'sloty',
      one: 'slot',
    );
    return 'Přiřazeno: $count $_temp0';
  }

  @override
  String get queueEditMappingAuto => 'Automaticky (bez ručního přiřazení)';

  @override
  String get queueEditPlate => 'Podložka';

  @override
  String queueEditPlateSelected(int plate) {
    return 'Podložka $plate';
  }

  @override
  String queueEditPlateNamed(int plate, String name) {
    return 'Podložka $plate · $name';
  }

  @override
  String queueEditPlateFixed(int plate) {
    return 'Tato úloha tiskne podložku $plate';
  }

  @override
  String get queuePlatePickTitle => 'Kterou podložku?';

  @override
  String queuePlateObjects(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count objektů',
      few: '$count objekty',
      one: '1 objekt',
      zero: 'Žádné objekty',
    );
    return '$_temp0';
  }

  @override
  String get queueEditPrintOptions => 'Možnosti tisku';

  @override
  String get queueOptBedLevelling => 'Vyrovnání podložky';

  @override
  String get queueOptBedLevellingDesc =>
      'Automaticky vyrovnat podložku před tiskem';

  @override
  String get queueOptFlowCali => 'Kalibrace průtoku';

  @override
  String get queueOptFlowCaliDesc => 'Kalibrovat průtok extruze';

  @override
  String get queueOptVibrationCali => 'Kalibrace vibrací';

  @override
  String get queueOptVibrationCaliDesc => 'Omezit zvlnění povrchu';

  @override
  String get queueOptLayerInspect => 'Kontrola první vrstvy';

  @override
  String get queueOptLayerInspectDesc =>
      'Kontrola první vrstvy pomocí umělé inteligence';

  @override
  String get queueOptTimelapse => 'Časosběr';

  @override
  String get queueOptTimelapseDesc => 'Zaznamenat časosběrné video';

  @override
  String get queueOptNozzleOffset => 'Kalibrace posunu trysek';

  @override
  String get queueOptNozzleOffsetDesc =>
      'Kalibrovat vzájemný posun trysek extrudérů';

  @override
  String get queueEditPreheat => 'Předehřev a prohřátí';

  @override
  String get queueEditPreheatDesc =>
      'Před zahájením tisku nahřeje podložku a komoru. Výchozí stav určuje globální přepínač v Nastavení → Pracovní postup.';

  @override
  String get queuePreheatInherit => 'Výchozí';

  @override
  String get queueEditChamberTarget =>
      'Vlastní cílová teplota komory (°C, prázdné = dle filamentu)';

  @override
  String queueEditChamberTargetRange(int max) {
    return '0–$max °C';
  }

  @override
  String get queueEditWhenToPrint => 'Kdy tisknout';

  @override
  String get queueScheduleAsap => 'Co nejdříve';

  @override
  String get queueScheduleQueue => 'Do fronty';

  @override
  String get queueScheduleSchedule => 'Naplánovat';

  @override
  String get queueEditPickTime => 'Vybrat datum a čas';

  @override
  String get queueEditRequireManualStart => 'Vyžadovat ruční spuštění';

  @override
  String get queueBadgeStaged => 'Připraveno';

  @override
  String get queueBadgeAwaitingReview => 'Čeká na schválení';

  @override
  String get queueAwaitingReviewRefused =>
      'Tato úloha čeká na schválení: musí ji spustit někdo, kdo spravuje frontu.';

  @override
  String get queueEditAwaitingReviewNote =>
      'Váš tisk čeká na schválení: začne, až ho spustí někdo, kdo spravuje frontu.';

  @override
  String get queueEditRequirePrevious =>
      'Spustit jen po úspěšném předchozím tisku';

  @override
  String get queueEditPowerOff => 'Po dokončení vypnout tiskárnu';

  @override
  String get queueEditGcodeInjection => 'Vložit G-kód pro automatický tisk';

  @override
  String queueEditGcodeInjectionNoSnippet(String model) {
    return 'Pro $model není úryvek G-kódu – nic nebude vloženo.';
  }

  @override
  String get queueEditNoModel => 'Vyberte cílový model';

  @override
  String get queueEditNoPrinter => 'Vyberte tiskárnu';

  @override
  String get queueEditFilamentOverride => 'Vlastní požadavky na filament';

  @override
  String get queueEditFilamentOverrideDesc =>
      'Volitelně změňte filamenty pro přiřazení podle modelu. Plánovač bude hledat shodu s vybranými filamenty místo původních hodnot 3MF.';

  @override
  String get queueEditNoFilamentReqs =>
      'Tato úloha nemá požadavky na filament.';

  @override
  String get queueEditOriginal => 'Původní';

  @override
  String queueEditSlotLabel(String slot, String type) {
    return 'Slot $slot · $type';
  }

  @override
  String get queueEditForceColorMatch => 'Vynutit shodu barvy';

  @override
  String get queueEditRackPickStale =>
      'Vybraná pozice již nevyhovuje tomuto filamentu. Vyberte jinou, jinak bude spuštění tisku odmítnuto.';

  @override
  String queueEditRackNoFit(String nozzle) {
    return 'Žádná pozice zásobníku neobsahuje trysku $nozzle. Vložte ji, jinak rozhodne sama tiskárna.';
  }

  @override
  String get nozzleFlowStandard => 'Standardní';

  @override
  String get nozzleFlowHigh => 'Vysoký průtok';

  @override
  String get bugReportMenu => 'Nahlásit chybu nebo nápad';

  @override
  String get bugReportTitle => 'Nahlásit chybu nebo nápad';

  @override
  String get bugReportLogScreens => 'Otevřené obrazovky a stisknutá tlačítka';

  @override
  String get bugReportLogRequests => 'Požadavky na server a jeho odpovědi';

  @override
  String get bugReportLogService =>
      'Živý náhled a oznámení, která služba na pozadí zobrazila nebo vynechala';

  @override
  String get bugReportLogErrors =>
      'Chyby a pády včetně těch, které nikdy neuvidíte';

  @override
  String get bugReportLogSetup =>
      'Verze aplikace a serveru, váš telefon a jazyk';

  @override
  String get bugReportLogNoKey => 'Váš klíč API nebo heslo';

  @override
  String get bugReportLogNoTyping => 'Text, který zadáváte';

  @override
  String get bugReportLogNoAddress =>
      'Adresa vašeho serveru – zaznamená se jen http nebo https, název či IP a port';

  @override
  String get bugReportLogNoData =>
      'Sériová čísla tiskáren ani názvy vašich souborů, modelů a cívek';

  @override
  String get bugReportRequestNoData => 'Nic o vašich tiskárnách ani telefonu';

  @override
  String get usersTitle => 'Uživatelé';

  @override
  String get usersEmpty => 'Na tomto serveru nejsou účty.';

  @override
  String get usersYou => 'vy';

  @override
  String get usersRoleAdmin => 'Správce';

  @override
  String get usersRoleUser => 'Uživatel';

  @override
  String get usersInactive => 'Neaktivní';

  @override
  String get usersEmailLabel => 'E-mail';

  @override
  String get usersEmailNone => 'žádný';

  @override
  String get usersGroupsLabel => 'Skupiny';

  @override
  String get usersNoGroups => 'žádné';

  @override
  String get usersPermissionsLabel => 'Oprávnění';

  @override
  String usersPermissionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count oprávnění',
      few: '$count oprávnění',
      one: '1 oprávnění',
      zero: 'žádná',
    );
    return '$_temp0';
  }

  @override
  String get usersPermissionsUnknown => 'server je neposkytl';

  @override
  String get usersAuthSourceLabel => 'Přihlášení';

  @override
  String get usersAuthSourceLocal => 'Místní účet';

  @override
  String get usersCreatedLabel => 'Vytvořen';

  @override
  String get usersOwnedTitle => 'Vytvořeno tímto účtem';

  @override
  String get usersOwnedArchives => 'Tisky';

  @override
  String get usersOwnedQueue => 'Fronta';

  @override
  String get usersOwnedLibrary => 'Soubory';

  @override
  String get usersOwnedFailed =>
      'Položky vlastněné tímto účtem se nepodařilo načíst.';

  @override
  String get usersCreate => 'Přidat účet';

  @override
  String get usersCreateTitle => 'Nový účet';

  @override
  String get usersEdit => 'Upravit';

  @override
  String get usersEditTitle => 'Upravit účet';

  @override
  String get usersDelete => 'Smazat';

  @override
  String get usersSave => 'Uložit';

  @override
  String get usersSaved => 'Účet uložen';

  @override
  String get usersSaveFailed => 'Účet se nepodařilo uložit.';

  @override
  String get usersDeleted => 'Účet smazán';

  @override
  String get usersFieldUsername => 'Uživatelské jméno';

  @override
  String get usersFieldEmail => 'E-mail (volitelné)';

  @override
  String get usersFieldEmailRequired => 'E-mail';

  @override
  String get usersFieldPassword => 'Heslo';

  @override
  String get usersFieldNewPassword => 'Nové heslo';

  @override
  String get usersFieldConfirmPassword => 'Zopakovat heslo';

  @override
  String get usersFieldActive => 'Aktivní';

  @override
  String get usersFieldGroups => 'Skupiny';

  @override
  String get usersGroupSystem => '(vestavěná)';

  @override
  String get usersFieldRequired => 'Vyplňte toto pole';

  @override
  String get usersPasswordsDoNotMatch => 'Hesla se neshodují.';

  @override
  String get usersGroupsAdminHint =>
      'Členství ve skupině Administrators dává účtu roli správce.';

  @override
  String get usersActiveHint => 'Neaktivní účet se nemůže přihlásit.';

  @override
  String get usersEmailAdvancedHint =>
      'Tento server posílá heslo e-mailem, proto potřebuje adresu.';

  @override
  String get usersPasswordMailed =>
      'Server sám zvolí heslo a pošle ho na tuto adresu. Nikdo jiný, ani vy, ho neuvidí.';

  @override
  String get usersNoSmtpWarning =>
      'Není nastavený poštovní server, takže zpráva nedorazí. Účet by vznikl s heslem, které nikdo nezná.';

  @override
  String get usersLdapPasswordNote =>
      'Tento účet se přihlašuje přes adresář (LDAP). Heslo je uložené tam a zde ho nelze nastavit.';

  @override
  String get usersPasswordKeepHint =>
      'Pro zachování stávajícího hesla ponechte prázdné.';

  @override
  String get usersPasswordRulesHint =>
      'Alespoň 8 znaků, velké i malé písmeno, číslice a symbol.';

  @override
  String get usersPasswordTooShort => 'Alespoň 8 znaků.';

  @override
  String get usersPasswordNoUppercase => 'Přidejte velké písmeno.';

  @override
  String get usersPasswordNoLowercase => 'Přidejte malé písmeno.';

  @override
  String get usersPasswordNoDigit => 'Přidejte číslici.';

  @override
  String get usersPasswordNoSpecial => 'Přidejte symbol.';

  @override
  String usersDeleteTitle(String username) {
    return 'Smazat $username?';
  }

  @override
  String get usersDeleteBody =>
      'Účet, jeho klíče API a přihlašovací relace budou odstraněny. Tuto akci nelze vrátit.';

  @override
  String usersDeleteOwnsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tento účet vytvořil $count položek',
      few: 'Tento účet vytvořil $count položky',
      one: 'Tento účet vytvořil 1 položku',
    );
    return '$_temp0';
  }

  @override
  String get usersDeleteItemsToo => 'Smazat i jeho položky';

  @override
  String get usersDeleteItemsTooHint =>
      'Tisky, položky fronty a soubory účtu budou smazány spolu s ním.';

  @override
  String get usersDeleteItemsKeepHint =>
      'Tisky, položky fronty a soubory účtu zůstanou bez vlastníka.';

  @override
  String get usersDeleteConfirm => 'Smazat';

  @override
  String get usersErrLastAdmin =>
      'Toto je poslední správce – server jednoho zachovává.';

  @override
  String get usersErrLastAdminDelete =>
      'Posledního správce nelze smazat – nezůstal by nikdo, kdo může spravovat server.';

  @override
  String get usersErrLastAdminDeactivate =>
      'Posledního správce nelze deaktivovat – nezůstal by nikdo, kdo může spravovat server.';

  @override
  String get usersErrLastAdminRole =>
      'Poslednímu správci nelze odebrat roli – nezůstal by nikdo, kdo může spravovat server.';

  @override
  String get usersErrSelfDelete => 'Nelze smazat účet, kterým jste přihlášeni.';

  @override
  String get usersErrUsernameTaken => 'Toto uživatelské jméno je obsazené.';

  @override
  String get usersErrEmailTaken => 'Tento e-mail již používá jiný účet.';

  @override
  String get usersErrLdapPassword =>
      'Heslo adresářového účtu (LDAP) zde nelze nastavit.';

  @override
  String get usersErrEmailRequired =>
      'Tento server vyžaduje pro nový účet e-mailovou adresu.';

  @override
  String get usersErrPasswordRequired =>
      'Tento server vyžaduje pro nový účet heslo.';

  @override
  String get usersErrGroupsInvalid =>
      'Jedna ze skupin již neexistuje – otevřete formulář znovu.';

  @override
  String get groupsTitle => 'Skupiny';

  @override
  String get groupsEmpty => 'Na tomto serveru nejsou skupiny.';

  @override
  String get groupsNoDescription => 'Bez popisu';

  @override
  String get groupsSystemPill => 'Vestavěná';

  @override
  String get groupsSystemNote =>
      'Vestavěnou skupinu nelze přejmenovat a její oprávnění jsou pevná. Měnit lze pouze členství.';

  @override
  String groupsMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count účtů',
      few: '$count účty',
      one: '1 účet',
      zero: 'žádné účty',
    );
    return '$_temp0';
  }

  @override
  String groupsPermissionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count oprávnění',
      few: '$count oprávnění',
      one: '1 oprávnění',
      zero: 'žádná oprávnění',
    );
    return '$_temp0';
  }

  @override
  String get groupsMembersHeader => 'Členové';

  @override
  String get groupsNoMembers => 'Tato skupina nemá členy.';

  @override
  String get groupsAddMember => 'Přidat člena';

  @override
  String groupsAddMemberTitle(String group) {
    return 'Přidat do $group';
  }

  @override
  String get groupsEveryoneIsIn => 'Všechny účty již jsou v této skupině.';

  @override
  String get groupsRemoveMember => 'Odebrat';

  @override
  String groupsRemoveMemberQuestion(String username, String group) {
    return 'Odebrat $username ze skupiny $group?';
  }

  @override
  String get groupsRemoveMemberBody =>
      'Účet zůstane zachován a ztratí oprávnění udělená touto skupinou.';

  @override
  String get groupsCreate => 'Nová skupina';

  @override
  String get groupsCreateTitle => 'Nová skupina';

  @override
  String get groupsEditTitle => 'Upravit skupinu';

  @override
  String get groupsDelete => 'Smazat skupinu';

  @override
  String get groupsSaved => 'Skupina uložena';

  @override
  String get groupsDeleted => 'Skupina smazána';

  @override
  String groupsDeleteQuestion(String group) {
    return 'Smazat $group?';
  }

  @override
  String get groupsDeleteBody =>
      'Oprávnění udělená skupinou zaniknou spolu s ní.';

  @override
  String groupsDeleteBodyWithMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Jejích $count účtů zůstane zachováno, pouze ztratí oprávnění udělená touto skupinou.',
      few:
          'Její $count účty zůstanou zachovány, pouze ztratí oprávnění udělená touto skupinou.',
      one:
          'Její 1 účet zůstane zachován, pouze ztratí oprávnění udělená touto skupinou.',
    );
    return '$_temp0';
  }

  @override
  String get groupsFieldName => 'Název';

  @override
  String get groupsFieldDescription => 'K čemu slouží';

  @override
  String get groupsSystemFormNote =>
      'Vestavěná skupina: její název a oprávnění určuje server. Zde lze změnit pouze popis.';

  @override
  String get groupsPermissionsHeader => 'Oprávnění';

  @override
  String groupsPermissionsSelected(int count) {
    return 'Vybráno: $count';
  }

  @override
  String get groupsAdvancedPermissions => 'Správa serveru';

  @override
  String get groupsAdvancedHint =>
      'Uživatelé, klíče API, nastavení, zálohy – vše, pro co aplikace nemá vlastní obrazovku.';

  @override
  String get serverSettingsMenu => 'Nastavení serveru';

  @override
  String get serverSettingsTitle => 'Nastavení serveru';

  @override
  String get serverSettingsQueueSubtitle =>
      'Plánování, předehřev, udržování teplé podložky mezi tisky a dotazy na výsledek tisku';

  @override
  String get serverSettingsMaintenanceSubtitle =>
      'Typy úkolů a intervaly jednotlivých tiskáren';

  @override
  String get serverSettingsAdminSubtitle => 'Účty, skupiny a klíče API';

  @override
  String get serverSettingsCloudSubtitle =>
      'Účet Bambu používaný serverem ke stahování';

  @override
  String get queueSettingsTitle => 'Fronta a předehřev';

  @override
  String get queueSettingsReadOnlyApiKey =>
      'Klíč API nemůže měnit nastavení serveru. Pro změny se přihlaste účtem.';

  @override
  String get queueSettingsReadOnlyPermission =>
      'Váš účet může tato nastavení číst, ale nemůže je měnit.';

  @override
  String get queueSettingsUnavailable =>
      'Server neposkytl žádné z těchto nastavení. Je starší nebo se je nepodařilo načíst. Tažením dolů to zkuste znovu.';

  @override
  String get queueSettingsQueueHeader => 'Fronta';

  @override
  String get queueSettingsPlateClearTitle => 'Potvrzovat prázdnou podložku';

  @override
  String get queueSettingsPlateClearDesc =>
      'Po tisku tiskárna čeká, dokud někdo nepotvrdí, že je podložka prázdná.';

  @override
  String get queueSettingsShortestFirstTitle => 'Nejkratší úloha první';

  @override
  String get queueSettingsShortestFirstDesc =>
      'Vybere nejkratší čekající úlohu místo té, která čeká nejdéle.';

  @override
  String queueSettingsMaxUploads(int count) {
    return 'Souběžně nahrávané soubory: $count';
  }

  @override
  String get queueSettingsPreheatHeader => 'Předehřev';

  @override
  String get queueSettingsPreheatTitle => 'Předehřát před úlohou';

  @override
  String get queueSettingsPreheatDesc =>
      'Před odesláním souboru nahřeje komoru. Jednotlivá úloha ve frontě může toto nastavení změnit.';

  @override
  String queueSettingsPreheatMaxWait(String duration) {
    return 'Limit čekání na komoru: $duration';
  }

  @override
  String queueSettingsPreheatSoak(String duration) {
    return 'Prohřátí po dosažení teploty: $duration';
  }

  @override
  String get queueSettingsNoSoak => 'bez prohřátí';

  @override
  String get queueSettingsPreheatOffNote =>
      'Předehřev je vypnutý, proto nastavení níže nic nemění.';

  @override
  String get queueSettingsKeepWarmHeader => 'Udržování teploty';

  @override
  String get queueSettingsKeepWarmTitle =>
      'Udržovat podložku teplou mezi tisky';

  @override
  String get queueSettingsKeepWarmDesc =>
      'Dokud někdo neodebere hotový výtisk, podložka zůstane horká. Další úloha s ohřevem komory tak nezačne za studena. Pro PLA a PETG se vynechává.';

  @override
  String queueSettingsKeepWarmTemp(int temp) {
    return 'Teplota podložky pro ohřev komory: $temp °C';
  }

  @override
  String queueSettingsKeepWarmMax(String duration) {
    return 'Nejdelší doba udržování teploty: $duration';
  }

  @override
  String get queueSettingsMaxUploadsDesc =>
      'Před spuštěním úlohy ve frontě se její soubor přes FTP odešle do tiskárny. To může trvat několik minut. Zde určíte počet souběžných přenosů – má to vliv jen při více tiskárnách.';

  @override
  String get queueSettingsPreheatMaxWaitDesc =>
      'X1C ani P2S nemají ohřev komory. Komora se ohřívá od podložky, což může trvat 15–30 minut. Po uplynutí tohoto limitu fronta přestane čekat a přejde k prohřátí.';

  @override
  String get queueSettingsPreheatSoakDesc =>
      'Dodatečná doba prohřátí po dosažení teploty komory nebo vypršení výše uvedeného čekání. Nula ji vynechá.';

  @override
  String get queueSettingsKeepWarmTempDesc =>
      '90 udržuje teplo komory v uzavřené tiskárně a spouští přídavná topení komory, která se obvykle zapínají při teplotě podložky 80. Vyšší teplota podložky ze souboru má vždy přednost.';

  @override
  String get queueSettingsKeepWarmMaxDesc =>
      'Nastavte reálnou dobu, za kterou se dostanete k tiskárně. Příliš krátká doba znamená jen nové prohřátí od studeného stavu pro další tisk. Bez limitu by nevyprázdněná podložka zůstala horká neomezeně.';

  @override
  String get queueSettingsKeepWarmOffNote =>
      'Udržování teploty je vypnuté. Výše uvedená teplota podložky stále platí pro předehřev.';

  @override
  String get adminTitle => 'Správa';

  @override
  String adminSignedInAs(String username) {
    return 'Přihlášeno jako $username';
  }

  @override
  String get adminUsersSubtitle => 'Kdo má účet a co smí dělat';

  @override
  String get adminGroupsSubtitle => 'Sady oprávnění a jejich držitelé';

  @override
  String get adminApiKeysSubtitle => 'Přihlašovací údaje pro jiné aplikace';

  @override
  String get apiKeysTitle => 'Klíče API';

  @override
  String get apiKeysEmpty => 'Nebyly vydány žádné klíče.';

  @override
  String get apiKeysCreate => 'Nový klíč';

  @override
  String get apiKeysCreateTitle => 'Nový klíč API';

  @override
  String get apiKeysEditTitle => 'Upravit klíč';

  @override
  String get apiKeysSaved => 'Klíč uložen';

  @override
  String get apiKeysRevoke => 'Zneplatnit';

  @override
  String get apiKeysRevoked => 'Klíč zneplatněn';

  @override
  String apiKeysRevokeQuestion(String name) {
    return 'Zneplatnit $name?';
  }

  @override
  String get apiKeysRevokeBody =>
      'Vše, co tento klíč používá, okamžitě přestane fungovat. Akci nelze vrátit – bude nutné vydat nový klíč.';

  @override
  String apiKeysLastUsed(String date) {
    return 'naposledy použit $date';
  }

  @override
  String get apiKeysNeverUsed => 'nikdy nepoužit';

  @override
  String get apiKeysDisabled => 'Vypnutý';

  @override
  String get apiKeysExpired => 'Vypršel';

  @override
  String apiKeysExpiresOn(String date) {
    return 'do $date';
  }

  @override
  String apiKeysPrinterLimited(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tiskáren',
      few: '$count tiskárny',
      one: '1 tiskárna',
    );
    return '$_temp0';
  }

  @override
  String get apiKeysLegacy => 'Bez vlastníka';

  @override
  String get apiKeysFieldName => 'Název';

  @override
  String get apiKeysFieldNameHint =>
      'Co klíč používá – „Home Assistant“, „SpoolBuddy“.';

  @override
  String get apiKeysFieldEnabled => 'Aktivní';

  @override
  String get apiKeysFieldEnabledHint =>
      'Vypnutím přestane klíč fungovat, aniž by se smazal.';

  @override
  String get apiKeysScopesHeader => 'Co smí dělat';

  @override
  String get apiKeysScopesHint =>
      'Klíč nemůže spravovat účty, skupiny, klíče ani nastavení. Server to odmítá u všech klíčů.';

  @override
  String get apiKeysPrintersHeader => 'Tiskárny';

  @override
  String get apiKeysAllPrinters => 'Všechny tiskárny';

  @override
  String get apiKeysAllPrintersHint =>
      'Vypnuto: vyberte, ke kterým tiskárnám má klíč přístup.';

  @override
  String get apiKeysExpiryHeader => 'Platnost';

  @override
  String get apiKeysNoExpiry => 'Nevyprší';

  @override
  String get apiKeysExpiryHint =>
      'Klepnutím vyberte datum, po kterém klíč přestane fungovat.';

  @override
  String get apiKeysExpiryClear => 'Bez omezení platnosti';

  @override
  String get apiKeysCreatedTitle => 'Klíč vytvořen';

  @override
  String get apiKeysCreatedWarning =>
      'Nyní ho zkopírujte. Server uchovává pouze otisk – toto je poslední možnost klíč zobrazit.';

  @override
  String get apiKeysCopy => 'Zkopírovat';

  @override
  String get apiKeysCopied => 'Klíč zkopírován';

  @override
  String get apiKeysCreatedDone => 'Hotovo';

  @override
  String get apiKeyScopeRead => 'Číst stav';

  @override
  String get apiKeyScopeReadHint =>
      'Tiskárny, fronta, archiv, knihovna, statistiky – pouze čtení.';

  @override
  String get apiKeyScopeQueue => 'Fronta';

  @override
  String get apiKeyScopeControl => 'Ovládat tiskárny';

  @override
  String get apiKeyScopeControlHint =>
      'Pozastavení, zastavení, teploty, AMS, chytré zásuvky.';

  @override
  String get apiKeyScopeLibrary => 'Soubory';

  @override
  String get apiKeyScopeInventory => 'Filamenty';

  @override
  String get apiKeyScopeMaintenance => 'Údržba';

  @override
  String get apiKeyScopeArchives => 'Archiv';

  @override
  String get apiKeyScopeProjects => 'Projekty';

  @override
  String get apiKeyScopeCloud => 'Bambu Cloud';

  @override
  String get apiKeyScopeCloudHint =>
      'Čte cloud jménem účtu, který klíč vytvořil. Vyžaduje zapnuté ověřování na serveru.';

  @override
  String get apiKeyScopeEnergy => 'Cena energie';

  @override
  String get apiKeyScopeEnergyHint =>
      'Jediná hodnota nastavení, kterou klíč smí měnit – pro dynamický tarif.';

  @override
  String get apiKeyScopeNotifications => 'Posílat oznámení';

  @override
  String get apiKeyScopeNotificationsHint =>
      'Umožní jiné aplikaci posílat zprávy do kanálů oznámení, které přijímají zprávy z připojených aplikací. Vlastník klíče také potřebuje oprávnění spravovat oznámení.';

  @override
  String get printLogTitle => 'Záznam tisků';

  @override
  String get printLogSearchHint => 'Hledat tisky';

  @override
  String get printLogEmpty => 'Zatím žádné zaznamenané tisky';

  @override
  String get printLogNoMatches => 'Filtrům neodpovídají žádné tisky';

  @override
  String get printLogLoadFailed => 'Záznam tisků se nepodařilo načíst';

  @override
  String get printLogFilters => 'Filtry';

  @override
  String get printLogFilterPrinter => 'Tiskárna';

  @override
  String get printLogFilterUser => 'Uživatel';

  @override
  String get printLogFilterStatus => 'Stav';

  @override
  String get printLogFilterDates => 'Období';

  @override
  String get printLogAnyPrinter => 'Libovolná tiskárna';

  @override
  String get printLogAnyUser => 'Kdokoli';

  @override
  String get printLogAnyStatus => 'Libovolný stav';

  @override
  String get printLogNoUser => 'Bez uživatele';

  @override
  String get printLogOrphan => 'Archiv smazán';

  @override
  String printLogShowing(int loaded, int total) {
    return '$loaded z $total';
  }

  @override
  String get printLogLoadMore => 'Načíst další';

  @override
  String get printLogSort => 'Řadit podle';

  @override
  String get printLogSortDate => 'Datum';

  @override
  String get printLogSortName => 'Název';

  @override
  String get printLogSortPrinter => 'Tiskárna';

  @override
  String get printLogSortUser => 'Uživatel';

  @override
  String get printLogSortStatus => 'Stav';

  @override
  String get printLogSortDuration => 'Doba trvání';

  @override
  String get printLogSortFilament => 'Spotřebovaný filament';

  @override
  String get printLogSortCost => 'Náklady';

  @override
  String get printLogSortEnergy => 'Energie';

  @override
  String get printLogSortDirection => 'Směr';

  @override
  String get printLogSortDescending => 'Sestupně';

  @override
  String get printLogSortAscending => 'Vzestupně';

  @override
  String get printLogStatusCompleted => 'Dokončeno';

  @override
  String get printLogStatusFailed => 'Selhalo';

  @override
  String get printLogStatusStopped => 'Zastaveno';

  @override
  String get printLogStatusCancelled => 'Zrušeno';

  @override
  String get printLogStatusSkipped => 'Přeskočeno';

  @override
  String get printLogStatusAborted => 'Přerušeno';

  @override
  String printLogEnergy(String value) {
    return '$value kWh';
  }

  @override
  String get printLogClassifyTitle => 'Zařadit tento tisk';

  @override
  String get printLogDetailStarted => 'Zahájení';

  @override
  String get printLogDetailFinished => 'Dokončení';

  @override
  String get printLogDetailDuration => 'Doba trvání';

  @override
  String get printLogDetailFilament => 'Filament';

  @override
  String get printLogDetailCost => 'Náklady';

  @override
  String get printLogDetailEnergy => 'Energie';

  @override
  String get printLogFailureCause => 'Příčina selhání';

  @override
  String get printLogNoClassification => 'Nezařazeno';

  @override
  String get printLogStatusLabel => 'Stav';

  @override
  String get printLogCountsAsFailure =>
      'Počítá se jako selhání – tento tisk a jeho příčina se objeví v analýze selhání.';

  @override
  String get printLogNotCountedAsFailure =>
      'Nepočítá se jako selhání, proto příčina nebude zahrnuta do analýzy selhání.';

  @override
  String printLogStatusOneWay(String status) {
    return 'Tento server neumí znovu uložit stav „$status“. Po změně se k němu nelze vrátit.';
  }

  @override
  String get printLogSave => 'Uložit';

  @override
  String get printLogSaveFailed => 'Zařazení se nepodařilo uložit';

  @override
  String get printLogDelete => 'Smazat tisk';

  @override
  String get printLogDeleteTitle => 'Smazat tento tisk?';

  @override
  String get printLogDeleteBody =>
      'Tisk zmizí ze záznamu a jeho filament, náklady a čas ze statistik. Archiv, na který odkazuje, zůstane.';

  @override
  String get printLogDeleteFailed => 'Tisk se nepodařilo smazat';

  @override
  String get printLogClear => 'Vymazat záznam tisků';

  @override
  String get printLogClearTitle => 'Vymazat celý záznam tisků?';

  @override
  String printLogClearBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Všech $count tisků ze záznamu bude odstraněno',
      few: 'Všechny $count tisky ze záznamu budou odstraněny',
      one: 'Jediný tisk ze záznamu bude odstraněn',
    );
    return '$_temp0 – všech uživatelů, nejen vaše. Jejich filament, náklady a čas zmizí ze statistik. Archivy ani fronta se nezmění. Tuto akci nelze vrátit.';
  }

  @override
  String get printLogClearBodyFiltered =>
      'Ze záznamu budou odstraněny všechny tisky všech uživatelů, nejen vaše. Aktivní filtr rozsah mazání neomezuje. Jejich filament, náklady a čas zmizí ze statistik. Archivy ani fronta se nezmění. Tuto akci nelze vrátit.';

  @override
  String printLogCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tisků smazáno',
      few: '$count tisky smazány',
      one: '$count tisk smazán',
    );
    return '$_temp0';
  }

  @override
  String get printLogClearFailed => 'Záznam tisků se nepodařilo vymazat';

  @override
  String get failureReasonAdhesion => 'Nedostatečná přilnavost';

  @override
  String get failureReasonSpaghetti => 'Špagety / odlepený výtisk';

  @override
  String get failureReasonLayerShift => 'Posun vrstev';

  @override
  String get failureReasonCloggedNozzle => 'Ucpaná tryska';

  @override
  String get failureReasonFilamentRunout => 'Došel filament';

  @override
  String get failureReasonWarping => 'Kroucení výtisku';

  @override
  String get failureReasonStringing => 'Vlásečnice';

  @override
  String get failureReasonUnderExtrusion => 'Nedostatečná extruze';

  @override
  String get failureReasonPowerFailure => 'Výpadek napájení';

  @override
  String get failureReasonUserCancelled => 'Zrušeno uživatelem';

  @override
  String get failureReasonOther => 'Jiná';

  @override
  String get failureReasonUnknown => 'Neznámá';

  @override
  String get appSettingsMenu => 'Nastavení aplikace';

  @override
  String get appSettingsTitle => 'Nastavení aplikace';

  @override
  String get appearanceTitle => 'Vzhled';

  @override
  String get appearanceAccent => 'Barva zvýraznění';

  @override
  String get appearanceAccentBambuddy => 'Zelená Bambuddy';

  @override
  String get appearanceAccentSystem => 'Systémová (Material You)';

  @override
  String get appearanceAccentBlue => 'Modrá';

  @override
  String get appearanceAccentPurple => 'Fialová';

  @override
  String get appearanceAccentOrange => 'Oranžová';

  @override
  String get appearanceAccentPink => 'Růžová';

  @override
  String get appearanceAccentGraphite => 'Grafitová';

  @override
  String get appearanceMode => 'Motiv';

  @override
  String get appearanceModeSystem => 'Podle systému';

  @override
  String get appearanceModeLight => 'Světlý';

  @override
  String get appearanceModeDark => 'Tmavý';

  @override
  String get appSettingsPhone => 'Telefon';

  @override
  String get appSettingsLabelPrinter => 'Tiskárna';

  @override
  String get watchSettingsTitle => 'Hodinky';

  @override
  String get watchThemeFromFace => 'Motiv z ciferníku';

  @override
  String get watchThemeFromFaceDesc =>
      'Wear OS 6 nebo novější. Pokud ciferník neposkytuje barvy, hodinky převezmou motiv z telefonu.';

  @override
  String get watchThemeFromPhone => 'Motiv z telefonu';

  @override
  String get watchThemeFromPhoneDesc =>
      'Stejná barva zvýraznění jako v této aplikaci.';

  @override
  String get appSettingsNotificationsSubtitle =>
      'Které události posílají oznámení a při jakých mezních hodnotách';

  @override
  String get collapsePrinterCardsTitle => 'Sbalené karty tiskáren';

  @override
  String get collapsePrinterCardsDesc =>
      'Karty se otevírají pouze s názvem, stavem a průběhem tisku. Každou kartu lze nadále rozbalit.';

  @override
  String get printerCardExpand => 'Rozbalit kartu';

  @override
  String get printerCardCollapse => 'Sbalit kartu';

  @override
  String get ordersTitle => 'Hromadné objednávky';

  @override
  String get ordersEmpty => 'Žádné hromadné objednávky s tímto stavem.';

  @override
  String get ordersFilterActive => 'Aktivní';

  @override
  String get ordersFilterCompleted => 'Dokončené';

  @override
  String get ordersFilterCancelled => 'Zrušené';

  @override
  String get ordersFilterAll => 'Všechny';

  @override
  String get ordersStatusActive => 'Aktivní';

  @override
  String get ordersStatusCompleted => 'Dokončená';

  @override
  String get ordersStatusCancelled => 'Zrušená';

  @override
  String get ordersStatusUnknown => 'Neznámý stav';

  @override
  String get ordersGroupingOnly => 'Pouze seskupení';

  @override
  String ordersBy(String name) {
    return 'Přidal(a) $name';
  }

  @override
  String ordersDue(String date) {
    return 'Termín $date';
  }

  @override
  String ordersProgress(int completed, int total) {
    return 'Hotovo $completed z $total';
  }

  @override
  String ordersPrinting(int count) {
    return 'Tiskne se: $count';
  }

  @override
  String ordersPending(int count) {
    return 'Čeká: $count';
  }

  @override
  String ordersFailed(int count) {
    return 'Selhalo: $count';
  }

  @override
  String ordersOwed(int count) {
    return 'Zbývá dodat: $count';
  }

  @override
  String ordersCostSoFar(String amount) {
    return 'Dosud $amount';
  }

  @override
  String ordersStrandedNotice(int runs, int owed) {
    return 'Zbývající tisky ($runs z $owed) nelze zařadit: vložte jejich podložku jednou do fronty ze souboru.';
  }

  @override
  String get ordersStrandedPlate =>
      'Vložit tuto podložku jednou do fronty ze souboru';

  @override
  String ordersPlateProgress(int completed, int target) {
    return '$completed z $target';
  }

  @override
  String get ordersWholeFile => 'Celý soubor';

  @override
  String ordersDispatchRemaining(int count) {
    return 'Zařadit zbývající ($count)';
  }

  @override
  String get ordersDispatchPlate => 'Zařadit zbývající';

  @override
  String ordersDispatched(String name) {
    return 'Zbývající tisky objednávky $name zařazeny do fronty';
  }

  @override
  String get ordersCancel => 'Zrušit objednávku';

  @override
  String get ordersCancelTitle => 'Zrušit tuto objednávku?';

  @override
  String get ordersCancelBody =>
      'Tisky čekající ve frontě budou zrušeny a objednávka přestane požadovat nedodané kusy. Již probíhající tisk bude pokračovat.';

  @override
  String get ordersCancelled => 'Objednávka zrušena';

  @override
  String get ordersUngroup => 'Zrušit seskupení';

  @override
  String get ordersUngroupTitle => 'Zrušit seskupení této dávky?';

  @override
  String get ordersUngroupBody =>
      'Položky zůstanou ve frontě jako samostatné úlohy.';

  @override
  String get ordersUngroupOrderBody =>
      'Položky zůstanou ve frontě jako samostatné úlohy. Jakmile v ní žádná nezůstane, objednávka bude smazána včetně cílů a průběhu. Položky jiných uživatelů, které nesmíte měnit, ji zachovají.';

  @override
  String ordersUngrouped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Seskupení $count položek zrušeno',
      few: 'Seskupení $count položek zrušeno',
      one: 'Seskupení 1 položky zrušeno',
      zero: 'Není co rozdělit',
    );
    return '$_temp0';
  }

  @override
  String ordersErrStranded(String plates) {
    return 'Pro podložky $plates nezůstal ve frontě ani mezi dokončenými žádný tisk, ze kterého by šlo převzít nastavení. Zařaďte podložku jednou ze souboru, pak zde zařaďte zbývající tisky.';
  }

  @override
  String get ordersErrCancelled => 'Tato objednávka je zrušená.';

  @override
  String get ordersErrGone => 'Tato objednávka již neexistuje.';

  @override
  String queueInBatch(String name) {
    return 'Dávka: $name';
  }

  @override
  String get orderEditTitle => 'Upravit objednávku';

  @override
  String get orderEditSave => 'Uložit';

  @override
  String get orderEditName => 'Název';

  @override
  String get orderEditErrName => 'Objednávka musí mít název.';

  @override
  String get orderEditDue => 'Termín dokončení';

  @override
  String get orderEditDueNone => 'Bez termínu';

  @override
  String get orderEditDueHint =>
      'Server umí termín změnit, ale neumí ho odstranit.';

  @override
  String get orderEditProject => 'Projekt';

  @override
  String get orderEditProjectNone => 'Bez projektu';

  @override
  String get orderEditProjectHint =>
      'Server umí přesunout objednávku do jiného projektu, ale neumí ji z projektu odebrat.';

  @override
  String get orderEditNotes => 'Poznámky';

  @override
  String get orderEditTargets => 'Počet tisků na podložku';

  @override
  String get orderEditTargetsHint =>
      'Snížení cíle nezruší již zařazené tisky. Hodnota 0 označí podložku jako nepotřebnou.';

  @override
  String orderEditPlateDone(int count) {
    return 'Dosud hotovo: $count';
  }

  @override
  String get orderEditSaved => 'Objednávka uložena';

  @override
  String get orderEditErrNothingAsked =>
      'Alespoň jedna podložka musí mít cíl vyšší než 0.';

  @override
  String get orderEditErrProject => 'Tento projekt již neexistuje.';

  @override
  String get ordersEdit => 'Upravit';

  @override
  String get ordersReopen => 'Znovu otevřít objednávku';

  @override
  String get ordersReopened => 'Objednávka znovu otevřena';

  @override
  String get ordersGroup => 'Seskupit položky fronty';

  @override
  String get ordersGroupName => 'Název dávky';

  @override
  String get ordersGroupHint =>
      'Vyberte alespoň dvě čekající úlohy, které ještě nejsou v dávce.';

  @override
  String get ordersGroupEmpty =>
      'Není co seskupit: mimo dávku jsou méně než dvě čekající úlohy.';

  @override
  String get ordersGroupConfirm => 'Seskupit';

  @override
  String ordersGrouped(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count úloh seskupeno jako $name',
      few: '$count úlohy seskupeny jako $name',
      one: '1 úloha seskupena jako $name',
    );
    return '$_temp0';
  }

  @override
  String ordersPlateDispatched(String plate, String name) {
    return 'Zbývající tisky podložky $plate ($name) zařazeny do fronty';
  }

  @override
  String get queueEditCopies => 'Kopie';

  @override
  String get queueEditCopiesHint => 'Kopie budou zařazeny jako jedna dávka.';

  @override
  String get queueEditCopiesOrder =>
      'Vznikne objednávka: selhanou kopii lze znovu zařadit v Hromadných objednávkách.';

  @override
  String get ordersGroupedNone => 'Žádnou úlohu se nepodařilo seskupit.';

  @override
  String get orderEditTargetLess => 'O jeden tisk méně';

  @override
  String get orderEditTargetMore => 'O jeden tisk více';

  @override
  String get queueEditOrderRefused =>
      'Objednávku se nepodařilo vytvořit, proto byly kopie zařazeny jako běžná dávka.';

  @override
  String get inventoryQuantityLess => 'Přidat o jednu cívku méně';

  @override
  String get inventoryQuantityMore => 'Přidat o jednu cívku více';

  @override
  String get outcomeGoodPart => 'Dobrý výtisk';

  @override
  String get outcomeRejected => 'Zmetek';

  @override
  String get outcomeAwaiting => 'Čeká na hodnocení';

  @override
  String get outcomeNotRecorded => 'Hodnocení nezaznamenáno';

  @override
  String get outcomeSourceDialog => 'Zaznamenáno v aplikaci.';

  @override
  String get outcomeSourceLink => 'Zaznamenáno odkazem na jedno klepnutí.';

  @override
  String get outcomeSourcePlateClear => 'Zaznamenáno při vyprázdnění podložky.';

  @override
  String get outcomeSourcePrinterCard => 'Zaznamenáno z karty tiskárny.';

  @override
  String get outcomeSourceApi => 'Zaznamenáno přes API.';

  @override
  String get outcomeSourceReaction => 'Zaznamenáno reakcí v chatu.';

  @override
  String get outcomeTitle => 'Jak dopadl váš tisk?';

  @override
  String get outcomeGood => 'Dobrý';

  @override
  String get outcomeReject => 'Zmetek';

  @override
  String get outcomeLater => 'Zeptat se později';

  @override
  String get outcomeClear => 'Vymazat hodnocení';

  @override
  String get outcomeRejectReason => 'Důvod vyřazení (volitelné)';

  @override
  String get outcomeNoReason => 'Bez důvodu';

  @override
  String get outcomeSaveReject => 'Uložit';

  @override
  String get outcomeRejectAndReprint => 'Vytisknout znovu';

  @override
  String get outcomeSavedGood => 'Označeno jako dobrý výtisk';

  @override
  String get outcomeSavedReject => 'Označeno jako zmetek';

  @override
  String get outcomeCleared => 'Hodnocení odstraněno';

  @override
  String get outcomeUnsupported =>
      'Server hodnocení neuložil. Pro zaznamenávání výsledků tisku aktualizujte server.';

  @override
  String get queueOptConfirmOutcome => 'Zeptat se na výsledek';

  @override
  String get queueOptConfirmOutcomeDesc =>
      'Po dokončení se zeptat, zda tisk dopadl dobře';

  @override
  String get queueSettingsOutcomeHeader => 'Výsledek tisku';

  @override
  String get queueSettingsOutcomeDefaultTitle =>
      'Ptát se na výsledek nových tisků';

  @override
  String get queueSettingsOutcomeDefaultDesc =>
      'Nové úlohy se ve výchozím stavu ptají na výsledek. Platí to ve formuláři tisku, kde to lze pro úlohu změnit, i bez formuláře, například při hromadném přidání souborů do fronty nebo spuštění tiskového postupu.';

  @override
  String get queueSettingsOutcomeExternalTitle =>
      'Ptát se také na tisky spuštěné jinde';

  @override
  String get queueSettingsOutcomeExternalDesc =>
      'Otázku na výsledek dostane i tisk spuštěný na tiskárně, v Bambu Studio nebo Bambu Handy, který Bambuddy zaarchivuje.';

  @override
  String get queueSettingsOutcomePlateClearTitle =>
      'Po potvrzení prázdné podložky počítat neohodnocený tisk jako dobrý';

  @override
  String get queueSettingsOutcomePlateClearDesc =>
      'Když někdo potvrdí prázdnou podložku, dokončený tisk čekající na hodnocení se zaznamená jako dobrý výtisk. Při vypnutém potvrzování se to stane odesláním další úlohy do tiskárny. Později otevřený odkaz z oznámení už jen zobrazí uložené hodnocení.';

  @override
  String get notifEvtOutcome => 'Otázka na výsledek';

  @override
  String get notifEvtOutcomeDesc =>
      'Po dokončení tisku, který žádá o hodnocení – přímo z oznámení ho označte jako dobrý nebo jako zmetek';

  @override
  String get notifEvtBilling => 'Problémy s účtováním';

  @override
  String get notifEvtBillingDesc =>
      'Když server zastaví neoprávněný tisk nebo nedokáže naúčtovat dokončený';

  @override
  String get notifBillingKillTitle => 'Neoprávněný tisk zastaven';

  @override
  String notifBillingKillBody(String printer, String filename) {
    return 'Ochrana účtování zastavila neoprávněný tisk na tiskárně $printer: $filename';
  }

  @override
  String get notifBillingChargeTitle => 'Účtování selhalo';

  @override
  String notifBillingChargeBody(String printer, String filename) {
    return 'Účtování souboru $filename na tiskárně $printer selhalo. Rezervace rozpočtu zůstala zachována; zkontrolujte záznamy serveru.';
  }

  @override
  String get notifBillingUnknownFile => 'neznámý soubor';

  @override
  String outcomeNotifTitle(String name) {
    return 'Jak dopadl tisk $name?';
  }

  @override
  String get outcomeNotifBody =>
      'Odpovězte zde nebo klepnutím nejprve zobrazte fotografii hotového výtisku.';

  @override
  String get queueOptConfirmOutcomeSticky =>
      'Tento tisk již žádá o hodnocení výsledku, stejně jako každý jeho opakovaný tisk';

  @override
  String get wallModeTitle => 'Nástěnný režim';

  @override
  String get wallModeExit => 'Ukončit nástěnný režim';

  @override
  String get wallKeepAwakeTitle => 'Ponechat obrazovku zapnutou';

  @override
  String get wallKeepAwakeDesc =>
      'Při otevřeném nástěnném režimu zůstane obrazovka zapnutá. Po vypnutí platí časový limit zařízení.';

  @override
  String get wallPanelFarm => 'Farma';

  @override
  String get wallPanelSettings => 'Nastavení';

  @override
  String get wallPanelExpand => 'Rozbalit panel';

  @override
  String get wallPanelCollapse => 'Sbalit panel';

  @override
  String get wallErrorsTitle => 'Chyby';

  @override
  String get wallNoFaults => 'Žádné aktivní chyby';

  @override
  String wallQueueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ve frontě',
      few: '$count ve frontě',
      one: '1 ve frontě',
    );
    return '$_temp0';
  }

  @override
  String get wallLivePaused => 'Přenos pozastaven';

  @override
  String get wallLiveCameraTitle => 'Živá kamera';

  @override
  String get wallLiveCameraDesc =>
      'Vypnuto zobrazuje pouze stav tiskáren a neotevírá přenosy z kamer.';

  @override
  String get wallPrintersTitle => 'Tiskárny na stěně';

  @override
  String get wallAllHidden =>
      'Všechny tiskárny jsou na této stěně skryté – zobrazte je v nastavení.';

  @override
  String get controllerTitle => 'Ovládací panel';

  @override
  String get controllerExit => 'Ukončit ovládací panel';

  @override
  String get controllerSwitchPrinter => 'Změnit tiskárnu';

  @override
  String get controllerTabOverview => 'Přehled';

  @override
  String get controllerPrinterGone => 'Tato tiskárna již není na serveru.';

  @override
  String get controllerLiveBadge => 'ŽIVĚ';

  @override
  String get controllerPreviewBadge => 'NÁHLED SOUBORU';

  @override
  String get controllerNoPreview => 'Bez náhledu';

  @override
  String get controllerPower => 'Napájení';

  @override
  String get controllerTabHeat => 'Ohřev';

  @override
  String get controllerNoChamberHeater => 'Bez ohřevu komory';

  @override
  String get controllerMoveLocked => 'Osy jsou během tisku uzamčené';

  @override
  String get controllerTabFilament => 'Filament';

  @override
  String get controllerTabFiles => 'Soubory';

  @override
  String get controllerTabPrints => 'Tisky';

  @override
  String controllerQueueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count úloh',
      few: '$count úlohy',
      one: '1 úloha',
      zero: 'Žádné úlohy',
    );
    return '$_temp0';
  }

  @override
  String get controllerQueueEmpty => 'Na tuto tiskárnu nečekají žádné úlohy';

  @override
  String get controllerQueueCrossModel =>
      'Tato úloha má více možných tiskáren a spustí se na první volné.';

  @override
  String get controllerQueueNoStart => 'Váš účet nemůže spustit tuto úlohu.';

  @override
  String get controllerArchiveEmpty =>
      'Na této tiskárně se zatím nic nevytisklo';

  @override
  String get controllerArchiveLoadingMore => 'Načítání starších tisků…';

  @override
  String get controllerFileNotSliced => 'Nenaslicováno';

  @override
  String get controllerFileReasonNotSliced =>
      'Tisknout lze pouze naslicované soubory.';

  @override
  String controllerFileReasonModel(String model) {
    return 'Naslicováno pro $model. Tato tiskárna soubor nepřijme.';
  }

  @override
  String get controllerFilesReadOnly => 'Tato složka je pouze pro čtení.';

  @override
  String get controllerPrintTitle => 'Nastavení tisku';

  @override
  String get controllerPrintNow => 'Nyní';

  @override
  String get controllerPrintNowAction => 'Vytisknout nyní';

  @override
  String controllerPrintAutoMatched(String printer) {
    return 'Automaticky přiřazeno k tiskárně $printer';
  }

  @override
  String get controllerPrintManualMapping => 'Ruční přiřazení';

  @override
  String get controllerPrintResetMapping => 'Obnovit automatické';

  @override
  String get controllerPrintNotLoaded => 'Nevloženo';

  @override
  String controllerPrintUnmapped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filamentů nemá odpovídající slot',
      few: '$count filamenty nemají odpovídající slot',
      one: '1 filament nemá odpovídající slot',
    );
    return '$_temp0';
  }

  @override
  String get controllerPrintBusy =>
      'Tiskárna je zaneprázdněná. Úloha začne, až se uvolní.';

  @override
  String get controllerPrintOffline =>
      'Tiskárna je odpojená. Úloha počká na její připojení.';

  @override
  String get controllerPrintJob => 'Úloha';

  @override
  String get controllerPrintOptions => 'Možnosti';

  @override
  String get controllerPrintMore => 'Další';

  @override
  String get controllerPrintMoreTitle => 'Další možnosti';

  @override
  String controllerPrintCostCenter(String name) {
    return 'Nákladové středisko: $name';
  }

  @override
  String get controllerPrintNoCostCenter =>
      'Pro tisk není dostupné nákladové středisko';

  @override
  String get controllerPrintCostCentersRefused =>
      'S tímto přihlášením nelze načíst nákladová střediska';

  @override
  String get controllerPrintChamber => 'Cílová teplota komory';

  @override
  String controllerPrintWrongModel(String model, String printer) {
    return 'Naslicováno pro $model; tato tiskárna je $printer.';
  }

  @override
  String get controllerExtruder => 'Extrudér';

  @override
  String get controllerEditSlot => 'Upravit slot';

  @override
  String get controllerTouchToWake => 'Probudit dotykem';

  @override
  String get controllerPrintPaused => 'Tisk pozastaven';

  @override
  String get controllerTabSettings => 'Nastavení';

  @override
  String get controllerSaverTitle => 'Spořič obrazovky';

  @override
  String get controllerSaverAfter => 'Spustí se po';

  @override
  String get controllerSaverNever => 'Nikdy';

  @override
  String get controllerSaverNeverTitle => 'Nikdy neztlumit obrazovku?';

  @override
  String get controllerSaverNeverBody =>
      'Nehybný obraz se může vypálit do obrazovky, zejména u panelů OLED. Spořič vypněte pouze tehdy, pokud toto riziko přijímáte.';

  @override
  String get controllerSaverNeverConfirm => 'Vypnout';

  @override
  String get controllerSaverBrightness => 'Jas';

  @override
  String get controllerSaverBrightnessHint =>
      'Jas obrazovky při zobrazení spořiče';

  @override
  String get controllerWakeOnWarnings => 'Probudit při upozornění';

  @override
  String get controllerWakeOnWarningsHint =>
      'Závady, které pozastaví tisk, obrazovku vždy probudí.';

  @override
  String get controllerSaverPreview => 'Náhled';

  @override
  String get controllerDisplayTitle => 'Displej';

  @override
  String get controllerKeepAwakeHint =>
      'Telefon nevypne obrazovku. Spořič zůstane funkční.';

  @override
  String get controllerLiveCameraHint =>
      'Při vypnutí se zobrazí náhled souboru.';

  @override
  String get controllerKeepAwake => 'Obrazovka stále zapnutá';

  @override
  String get controllerSaverNeedsAwake => 'Bez této volby je spořič vypnutý.';

  @override
  String get inventorySuppliersTitle => 'Dodavatelé';

  @override
  String get inventorySuppliersHint =>
      'Dodavatelé jsou prodejci filamentu, nikoli jeho výrobci. Přiřaďte je k cívce v jejím formuláři. Dodavatele přiřazeného k cívce nelze smazat.';

  @override
  String get inventorySuppliersEmpty => 'Zatím žádní dodavatelé';

  @override
  String get inventorySuppliersLoadFailed => 'Dodavatele se nepodařilo načíst';

  @override
  String get inventorySupplierAdd => 'Přidat';

  @override
  String get inventorySupplierNew => 'Nový dodavatel';

  @override
  String get inventorySupplierEdit => 'Upravit dodavatele';

  @override
  String get inventorySupplierFieldName => 'Název';

  @override
  String get inventorySupplierFieldWebsite => 'Web';

  @override
  String get inventorySupplierFieldCustomerNumber => 'Vaše zákaznické číslo';

  @override
  String inventorySupplierCustomerNumberValue(String number) {
    return 'Zákaznické č. $number';
  }

  @override
  String get inventorySupplierNameSeparator => 'Název nesmí obsahovat středník';

  @override
  String get inventorySupplierNameTaken =>
      'Dodavatel s tímto názvem již existuje';

  @override
  String get inventorySupplierSaved => 'Dodavatel uložen';

  @override
  String get inventorySupplierDeleted => 'Dodavatel smazán';

  @override
  String inventorySupplierDeleteTitle(String name) {
    return 'Smazat $name?';
  }

  @override
  String get inventorySupplierDeleteBody =>
      'Bude odstraněn ze seznamu dodavatelů.';

  @override
  String inventorySupplierInUse(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Přiřazen k $count cívkám – nejprve ho u nich odeberte',
      few: 'Přiřazen ke $count cívkám – nejprve ho u nich odeberte',
      one: 'Přiřazen k 1 cívce – nejprve ho u ní odeberte',
    );
    return '$_temp0';
  }

  @override
  String get inventorySupplierInUseUnknown =>
      'Stále je přiřazen k cívce – nejprve ho u ní odeberte';

  @override
  String get inventorySupplierBoughtHere => 'Zakoupena zde';

  @override
  String inventorySupplierArticleValue(String number) {
    return 'Č. položky $number';
  }

  @override
  String inventorySupplierQuotedPrice(String price) {
    return 'nabídková cena $price/kg';
  }

  @override
  String get inventorySupplierLinksHint =>
      'Kde lze tento výrobek koupit. Označte dodavatele, od kterého jste koupili tuto cívku.';

  @override
  String get inventoryBulkSupplierLinksHint =>
      'Přidají se ke všem vybraným cívkám; stávající dodavatelé zůstanou. „Zakoupena zde“ nahradí aktuální zdroj nákupu.';

  @override
  String get inventorySupplierAssign => 'Přidat dodavatele';

  @override
  String get inventorySupplierUnassign => 'Odebrat z této cívky';

  @override
  String get inventorySupplierFieldArticle => 'Číslo položky';

  @override
  String get inventorySupplierFieldQuotedPrice => 'Nabídková cena/kg';

  @override
  String get inventorySupplierNoneLeft =>
      'Všichni dodavatelé již jsou u této cívky';

  @override
  String get statsBySupplier => 'Podle dodavatele';

  @override
  String get statsBySupplierHint =>
      'Filament spotřebovaný z cívek zakoupených u jednotlivých dodavatelů a jeho náklady. Zásoby zahrnují aktivní cívky bez ohledu na období.';

  @override
  String get statsBySupplierFailed =>
      'Údaje podle dodavatelů se nepodařilo načíst';

  @override
  String get statsByMaterialNumber => 'Podle čísla materiálu';

  @override
  String get statsByMaterialNumberHint =>
      'Filament spotřebovaný z cívek se stejným číslem materiálu a jeho náklady. Zásoby zahrnují aktivní cívky bez ohledu na období.';

  @override
  String get statsByMaterialNumberFailed =>
      'Údaje podle čísel materiálu se nepodařilo načíst';

  @override
  String statsSupplierDetail(String spools, String remaining, String cost) {
    return '$spools · skladem $remaining · náklady $cost';
  }

  @override
  String get inventoryDetailSlot => 'Slot';

  @override
  String get inventoryDetailNotLoaded => 'Nevložená';

  @override
  String get inventoryDetailConsumedSinceReset => 'Spotřeba od vynulování';

  @override
  String get inventoryLastDried => 'Poslední sušení';

  @override
  String get inventoryLastDriedNow => 'Nyní';

  @override
  String get inventoryLastDriedHelp =>
      'Vyplní se po sušení v AMS. U cívky sušené jinde nastavte ručně.';

  @override
  String inventorySupplierArchivedCount(int count) {
    return 'Archivované: $count';
  }

  @override
  String get timeJustNow => 'Právě teď';

  @override
  String get timeNow => 'Nyní';

  @override
  String timeMinutesAgo(int count) {
    return 'před $count min';
  }

  @override
  String timeInMinutes(int count) {
    return 'za $count min';
  }

  @override
  String timeHoursAgo(int count) {
    return 'před $count h';
  }

  @override
  String timeInHours(int count) {
    return 'za $count h';
  }

  @override
  String timeDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'před $count dny',
      few: 'před $count dny',
      one: 'před 1 dnem',
    );
    return '$_temp0';
  }

  @override
  String timeInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'za $count dní',
      few: 'za $count dny',
      one: 'za 1 den',
    );
    return '$_temp0';
  }

  @override
  String get queueHistory => 'Historie';

  @override
  String queueItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count položek',
      few: '$count položky',
      one: '1 položka',
    );
    return '$_temp0';
  }

  @override
  String get queueHistoryEmpty =>
      'Zatím žádná historie. Zde se zobrazí dokončené, zrušené a selhané tisky.';

  @override
  String get queueHistoryShowMore => 'Zobrazit další';

  @override
  String queueHistoryShowing(int shown, int total) {
    return 'Zobrazeno $shown z $total';
  }

  @override
  String get queueHistorySort => 'Seřadit';

  @override
  String get queueHistorySortDate => 'Podle data';

  @override
  String get queueHistorySortName => 'Podle názvu';

  @override
  String get queueHistorySortPrinter => 'Podle tiskárny';

  @override
  String get queueHistoryNewestFirst => 'Od nejnovějších';

  @override
  String get queueHistoryOldestFirst => 'Od nejstarších';

  @override
  String get queueHistoryClear => 'Vymazat historii';

  @override
  String get queueHistoryClearTitle => 'Vymazat historii';

  @override
  String queueHistoryClearMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Odstranit všech $count položek z historie?',
      few: 'Odstranit všechny $count položky z historie?',
      one: 'Odstranit 1 položku z historie?',
    );
    return '$_temp0';
  }

  @override
  String queueHistoryCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vymazáno $count položek historie.',
      few: 'Vymazány $count položky historie.',
      one: 'Vymazána 1 položka historie.',
    );
    return '$_temp0';
  }

  @override
  String queueHistoryKeptForOrders(int kept) {
    return 'Zachované položky potřebné pro hromadné objednávky: $kept';
  }

  @override
  String get queueHistoryClearFailed => 'Historii se nepodařilo vymazat.';

  @override
  String get queueHistoryNoClear => 'Nemáte oprávnění vymazat celou historii';

  @override
  String get queueHistoryRequeue => 'Znovu zařadit';

  @override
  String get queueHistoryNoRequeue =>
      'Nemáte oprávnění znovu zařazovat položky';

  @override
  String get queueHistoryRemove => 'Odstranit';

  @override
  String get queueHistoryNoRemove =>
      'Nemáte oprávnění odstranit tuto položku fronty';

  @override
  String get queueHistoryRemoveTitle => 'Odstranit z historie';

  @override
  String queueHistoryRemoveMessage(String name) {
    return 'Odstranit „$name“ z historie fronty?';
  }

  @override
  String queueHistoryAddedBy(String name) {
    return 'Přidal(a) $name';
  }

  @override
  String get queueHistoryBatch => 'Dávka';

  @override
  String get queueHistoryRemoved => 'Položka fronty odstraněna';

  @override
  String get queueHistoryKeptForOrder =>
      'Zrušeno místo odstranění: pouze z tohoto tisku může hromadná objednávka znovu zařadit tuto podložku';

  @override
  String get queueBillingUseWeb =>
      'Na serveru je zapnuté účtování, proto každá tisková úloha potřebuje nákladové středisko. Tato akce ho neumí nastavit. Otevřete úlohu v aplikaci a vyberte ho nebo použijte Bambuddy v prohlížeči.';

  @override
  String get financeMenu => 'Finance';

  @override
  String get financeTitle => 'Finance';

  @override
  String get financeBalance => 'Zůstatek osobního účtu';

  @override
  String get financeMyCostCenters => 'Moje nákladová střediska';

  @override
  String get financeNoCostCenters => 'Žádná nákladová střediska nenalezena.';

  @override
  String financeAccountBalance(String amount) {
    return 'Zůstatek účtu: $amount';
  }

  @override
  String get financeUnlimited => 'Neomezený';

  @override
  String get financeBudgetMonthly => 'Měsíční rozpočet';

  @override
  String get financeBudgetTotal => 'Celkový rozpočet';

  @override
  String get financeBudgetNone => 'Bez rozpočtu';

  @override
  String get financeRecentTransactions => 'Nedávné transakce';

  @override
  String get financeType => 'Typ';

  @override
  String get financeAllTypes => 'Všechny typy';

  @override
  String get financeCostCenter => 'Nákladové středisko';

  @override
  String get financeAllCostCenters => 'Všechna nákladová střediska';

  @override
  String get financeTypePrintCharge => 'Poplatek za tisk';

  @override
  String get financeTypeDeposit => 'Vklad';

  @override
  String get financeTypeWithdraw => 'Výběr';

  @override
  String get financeTypeAdjustment => 'Úprava';

  @override
  String get financeNoTransactions => 'Žádné dostupné transakce.';

  @override
  String get financeNoTransactionsForFilter =>
      'Vybraným filtrům neodpovídají žádné transakce.';

  @override
  String financeBalanceAfter(String amount) {
    return 'Zůstatek po transakci: $amount';
  }

  @override
  String get financePartialAborted => 'Přerušeno';

  @override
  String get financePartialFailed => 'Selhalo';

  @override
  String get financePartialCancelled => 'Zrušeno';

  @override
  String get financeLoadMore => 'Načíst další';

  @override
  String financeShowing(int shown, int total) {
    return '$shown z $total';
  }

  @override
  String get financeLoadFailed => 'Vaše finance se nepodařilo načíst.';

  @override
  String get financeAddCharge => 'Přidat poplatek';

  @override
  String get financeButtonNewCenter => 'Nové středisko';

  @override
  String get financeButtonWallet => 'Peněženka';

  @override
  String get financeButtonManualPrint => 'Ruční tisk';

  @override
  String get financeAddManualPrint => 'Přidat ruční tisk';

  @override
  String get financeAddMember => 'Přidat člena';

  @override
  String get financeAdjustWallet => 'Upravit peněženku';

  @override
  String get financeAdminView => 'Pohled správce';

  @override
  String get financeAmount => 'Částka';

  @override
  String get financeAmountInvalid => 'Částka musí být platné číslo';

  @override
  String get financeAmountPositive => 'Částka musí být větší než nula';

  @override
  String get financeApplyAdjustment => 'Provést úpravu';

  @override
  String get financeBudgetType => 'Typ rozpočtu';

  @override
  String get financeCanPrint => 'Smí tisknout';

  @override
  String financeConfirmDeleteCostCenter(String name) {
    return 'Smazat nákladové středisko „$name“?';
  }

  @override
  String get financeCostCenterCreated => 'Nákladové středisko vytvořeno';

  @override
  String get financeCostCenterDeleted => 'Nákladové středisko smazáno';

  @override
  String get financeCostCenterName => 'Název';

  @override
  String get financeCostCenterNameRequired =>
      'Název nákladového střediska je povinný';

  @override
  String get financeCostCenterRequired => 'Vyberte nákladové středisko';

  @override
  String get financeCostCenters => 'Nákladová střediska';

  @override
  String get financeCostCenterUpdated => 'Nákladové středisko aktualizováno';

  @override
  String get financeCreate => 'Vytvořit';

  @override
  String get financeCreateCostCenter => 'Vytvořit nákladové středisko';

  @override
  String get financeDelete => 'Smazat';

  @override
  String get financeDeleteBlockedReservations =>
      'Toto nákladové středisko nelze smazat, dokud úlohy ve frontě rezervují část jeho rozpočtu.';

  @override
  String get financeDeleteBlockedTransactions =>
      'Toto nákladové středisko nelze smazat, dokud na něj odkazují transakce.';

  @override
  String get financeDeleteCostCenter => 'Smazat nákladové středisko';

  @override
  String get financeDeleteTransaction => 'Smazat transakci';

  @override
  String get financeDeleteTransactionConfirm =>
      'Smazat tuto transakci? Zůstatky se automaticky přepočítají.';

  @override
  String get financeRebuildLedger => 'Přepočítat účetní knihu peněženky';

  @override
  String get financeRebuildLedgerConfirm =>
      'Přepočítá průběžné zůstatky v účetní knize peněženky a opraví historické hodnoty. Spusťte pouze tehdy, pokud víte, co děláte.';

  @override
  String get financeRebuildLedgerRun => 'Spustit';

  @override
  String get financeLedgerRebuilt => 'Účetní kniha peněženky přepočítána';

  @override
  String get financeDepositDone => 'Vklad proběhl úspěšně';

  @override
  String get financeDescription => 'Popis (volitelné)';

  @override
  String get financeEdit => 'Upravit';

  @override
  String get financeEditCostCenter => 'Upravit nákladové středisko';

  @override
  String get financeEditTransaction => 'Upravit transakci';

  @override
  String get financeManageMembers => 'Spravovat členy nákladového střediska';

  @override
  String get financeManualPrintDone =>
      'Poplatek za ruční tisk přidán a účetní kniha přepočítána';

  @override
  String get financeMemberCanPrint => 'Člen smí tisknout';

  @override
  String get financeMemberCanPrintHint =>
      'Bez tohoto oprávnění člen středisko uvidí, ale nemůže na něj účtovat tisky.';

  @override
  String get financeMemberRemoved => 'Člen odebrán';

  @override
  String get financeMembers => 'Členové';

  @override
  String get financeMemberSaved => 'Člen uložen';

  @override
  String get financeNoCostCenter => 'Bez nákladového střediska';

  @override
  String get financeNoEligibleUsers => 'Nejsou dostupní způsobilí uživatelé';

  @override
  String get financeNoMembers => 'Žádní přiřazení členové.';

  @override
  String get financePersonalView => 'Osobní pohled';

  @override
  String get financePrivateBudgetOnly =>
      'Osobní nákladové středisko si zachovává název. Měnit lze pouze rozpočet. Nastavením na 0 zakážete tisk.';

  @override
  String get financeRemoveMember => 'Odebrat člena';

  @override
  String get financeSave => 'Uložit';

  @override
  String get financeNoUser => 'Bez uživatele';

  @override
  String get financeDeletedUser => 'Smazaný uživatel';

  @override
  String get financeShared => 'Sdílené';

  @override
  String get financeTransactionDeleted => 'Transakce smazána';

  @override
  String get financeTransactionEdited =>
      'Transakce aktualizována a účetní kniha přepočítána';

  @override
  String get financeTransactions => 'Transakce';

  @override
  String get financeUser => 'Uživatel';

  @override
  String get financeUserRequired => 'Vyberte uživatele';

  @override
  String financeUserWithId(int id) {
    return 'Uživatel č. $id';
  }

  @override
  String get financeWithdrawDone => 'Výběr proběhl úspěšně';

  @override
  String get queueBillingCostCentersRefused =>
      'Na serveru je zapnuté účtování, proto každá tisková úloha potřebuje nákladové středisko. Tento účet ale neumí načíst svá střediska v aplikaci. Úlohu zařaďte, upravte a spusťte v Bambuddy v prohlížeči.';

  @override
  String get queueBillingNoCostCenter =>
      'Pro tisk není dostupné žádné aktivní nákladové středisko. Požádejte správce o oprávnění k tisku.';

  @override
  String get queueCostCenterTitle => 'Nákladové středisko';

  @override
  String queueCostCenterPersonal(String name) {
    return '$name (osobní)';
  }

  @override
  String get queueCostCenterUnlimited =>
      'Neomezený – není nastaven limit rozpočtu.';

  @override
  String get queueCostCenterLoadFailed =>
      'Vaše nákladová střediska se nepodařilo načíst.';

  @override
  String queueEstimatedCost(String amount) {
    return 'Odhad nákladů: $amount';
  }

  @override
  String get queueCostNotAvailable => '–';

  @override
  String queueEstimatedCostForCopies(String amount) {
    return 'celkem: $amount';
  }

  @override
  String get queueInsufficientBudget =>
      'Rozpočet tohoto nákladového střediska byl překročen.';

  @override
  String get queueBillingEstimateRequired =>
      'Server nedokázal určit náklady úlohy, protože soubor neuvádí spotřebu filamentu. Nákladové středisko tento údaj vyžaduje.';

  @override
  String get queueBillingCostCenterInactive =>
      'Toto nákladové středisko již není aktivní. Vyberte jiné.';

  @override
  String get queueBillingCostCenterNoAccess =>
      'Nemáte oprávnění tisknout na toto nákladové středisko. Vyberte jiné.';

  @override
  String get queueBillingBudgetExceeded =>
      'Náklady této úlohy převyšují zbývající rozpočet nákladového střediska.';

  @override
  String get labelPrinterTitle => 'Tiskárna štítků';

  @override
  String get labelPrinterIntro =>
      'Samostatný tiskový server pro tiskárny štítků Brother QL. Štítky cívek se posílají přímo na něj místo do systémového tiskového dialogu.';

  @override
  String get labelPrinterNotSet => 'Není vybraná tiskárna štítků';

  @override
  String labelPrinterReady(String model, String label) {
    return '$model · štítky $label';
  }

  @override
  String get labelPrinterPrinterOff =>
      'Server odpovídá, ale tiskárna není připojená';

  @override
  String get labelPrinterOffline => 'Neodpovídá';

  @override
  String labelPrinterWrongStock(String label) {
    return 'Vloženy štítky $label; štítky cívek vyžadují 62 × 29 mm';
  }

  @override
  String get labelPrinterSearch => 'Prohledat síť';

  @override
  String get labelPrinterSearching => 'Vyhledávání…';

  @override
  String get labelPrinterNoneFound =>
      'Nic nenalezeno. Ověřte, že je telefon na stejné Wi-Fi, nebo zadejte adresu níže.';

  @override
  String get labelPrinterDiscoveryFailed =>
      'Vyhledávání v síti není na tomto zařízení dostupné';

  @override
  String get labelPrinterAddress => 'Adresa serveru';

  @override
  String get labelPrinterSave => 'Uložit';

  @override
  String get labelPrinterRemove => 'Odstranit';

  @override
  String get labelPrinterNotAServer =>
      'Na této adrese neodpovídá tiskový server štítků';

  @override
  String get labelPrinterVlanNote =>
      'Vyhledávání neprochází mezi VLAN ani přes Wi-Fi pro hosty; tam zadejte adresu ručně.';

  @override
  String get labelPrinterPrintOn => 'Vytisknout na tiskárně štítků';

  @override
  String get labelPrinterSent => 'Odesláno na tiskárnu štítků';

  @override
  String get labelPrinterFailed => 'Tiskárna štítků nepřijala úlohu';

  @override
  String get labelPrinterUnreachable => 'Tiskárna štítků neodpovídá';

  @override
  String labelPrinterRefused(String detail) {
    return 'Tiskárna štítků odmítla úlohu: $detail';
  }

  @override
  String get labelPrinterSetUp => 'Nastavit tiskárnu štítků';

  @override
  String get labelPrinterSetUpHint =>
      'Vytisknout tyto štítky na tiskovém serveru Brother QL ve vaší síti';

  @override
  String get labelOptionsTitle => 'Možnosti tisku';

  @override
  String get labelFieldsTitle => 'Údaje na štítku';

  @override
  String get labelFieldsReset => 'Obnovit výchozí';

  @override
  String get labelFieldBrand => 'Značka';

  @override
  String get labelFieldMaterial => 'Materiál a podtyp';

  @override
  String get labelFieldHex => 'Kód barvy';

  @override
  String get labelFieldName => 'Název barvy nebo filamentu';

  @override
  String get labelFieldLocation => 'Umístění ve skladu';

  @override
  String get labelFieldMaterialNumber => 'Číslo materiálu';

  @override
  String get labelFieldTemps => 'Teplota trysky';

  @override
  String get labelFieldWeight => 'Čistá hmotnost';

  @override
  String get labelFieldNote => 'Poznámka';

  @override
  String get labelFieldAdded => 'Datum přidání';

  @override
  String get labelFieldQr => 'QR kód';

  @override
  String get labelFieldSpoolId => 'ID cívky';

  @override
  String get labelFormatTitle => 'Výstup';

  @override
  String get labelFormatPngHint =>
      'Zvolte rozlišení své tiskárny. Více štítků obdržíte v archivu ZIP.';

  @override
  String get labelDpiTitle => 'Rozlišení';

  @override
  String get labelSendToTitle => 'Odeslat do';

  @override
  String get labelSendSystem => 'Tiskový dialog';

  @override
  String get labelSendShare => 'Sdílení';

  @override
  String get labelSendSave => 'Soubor';

  @override
  String get labelSendPrinter => 'Tiskárna štítků';

  @override
  String get labelPrinterCopies => 'Kopie';

  @override
  String get labelPrinterCutAtEnd => 'Odstřihnout po posledním štítku';

  @override
  String get labelPrinterCutEvery => 'Počet štítků mezi odstřiženími';

  @override
  String get labelPrinterCutEveryHint =>
      '0 znamená žádné odstřižení mezi štítky.';

  @override
  String get labelCutEveryLess => 'O jeden štítek méně mezi odstřiženími';

  @override
  String get labelCutEveryMore => 'O jeden štítek více mezi odstřiženími';

  @override
  String get labelSaved => 'Štítky uloženy';

  @override
  String get printerLocationsMenu => 'Umístění tiskáren';

  @override
  String printerLocationsSubtitle(int grouped, int ungrouped) {
    return 'V umístění: $grouped, bez umístění: $ungrouped';
  }

  @override
  String get printerLocationsSearch => 'Hledat umístění';

  @override
  String get printerLocationsHideEmpty => 'Skrýt prázdná';

  @override
  String get printerLocationsSortNameAsc => 'Název A→Z';

  @override
  String get printerLocationsSortNameDesc => 'Název Z→A';

  @override
  String get printerLocationsSortCountAsc => 'Od nejméně tiskáren';

  @override
  String get printerLocationsSortCountDesc => 'Od nejvíce tiskáren';

  @override
  String get printerLocationsSort => 'Seřadit';

  @override
  String get printerLocationsSelect => 'Vybrat';

  @override
  String get printerLocationsDone => 'Hotovo';

  @override
  String get printerLocationsNew => 'Nové umístění';

  @override
  String get printerLocationsCreateTitle => 'Vytvořit umístění';

  @override
  String get printerLocationsEditTitle => 'Upravit umístění';

  @override
  String get printerLocationsCreate => 'Vytvořit';

  @override
  String get printerLocationsSave => 'Uložit';

  @override
  String get printerLocationsFieldName => 'Název umístění';

  @override
  String get printerLocationsFieldIcon => 'Ikona';

  @override
  String get printerLocationsFieldColor => 'Barva';

  @override
  String get printerLocationsNoColor => 'Bez barvy';

  @override
  String get printerLocationsEmpty => 'Zatím žádná umístění tiskáren';

  @override
  String get printerLocationsNoResults => 'Hledání neodpovídá žádné umístění';

  @override
  String printerLocationsPrinterCount(int count) {
    return 'Tiskárny: $count';
  }

  @override
  String get printerLocationsNoPrinters => 'V tomto umístění nejsou tiskárny';

  @override
  String get printerLocationsSelectPrinter => 'Vybrat tiskárnu';

  @override
  String get printerLocationsMove => 'Přesunout do jiného umístění';

  @override
  String get printerLocationsMoveButton => 'Přesunout';

  @override
  String get printerLocationsRemoveFromLocation => 'Odebrat z umístění';

  @override
  String printerLocationsUngrouped(int count) {
    return 'Tiskárny bez umístění: $count';
  }

  @override
  String get printerLocationsSelectAll => 'Vybrat vše';

  @override
  String get printerLocationsDeselectAll => 'Zrušit celý výběr';

  @override
  String printerLocationsSelected(int count) {
    return 'Vybráno: $count';
  }

  @override
  String get printerLocationsDeleteSelected => 'Smazat vybraná';

  @override
  String get printerLocationsMoveTitle => 'Přesunout tiskárnu';

  @override
  String printerLocationsMoveTitleMany(int count) {
    return 'Přesunout tiskárny ($count)';
  }

  @override
  String get printerLocationsTargetHint => 'Vyberte umístění';

  @override
  String get printerLocationsNoLocation => 'Bez umístění';

  @override
  String get printerLocationsDeleteTitle => 'Smazat umístění';

  @override
  String printerLocationsDeleteTitleMany(int count) {
    return 'Smazat umístění ($count)';
  }

  @override
  String printerLocationsDeleteMessage(String names, int count) {
    return 'Smazat $names? Tiskárny, které zůstanou bez umístění: $count.';
  }

  @override
  String get printerLocationsCreated => 'Umístění vytvořeno';

  @override
  String get printerLocationsSaved => 'Umístění uloženo';

  @override
  String printerLocationsDeleted(int count) {
    return 'Smazaná umístění: $count';
  }

  @override
  String printerLocationsMoved(int count) {
    return 'Přesunuté tiskárny: $count';
  }

  @override
  String get printerLocationsNameTaken =>
      'Umístění s tímto názvem již existuje';

  @override
  String get printerLocationsReadOnly =>
      'Umístění může měnit pouze uživatelský účet; klíč API je může jen číst.';

  @override
  String get dashboardSortTitle => 'Řadit podle';

  @override
  String get dashboardSortName => 'Název';

  @override
  String get dashboardSortModel => 'Model';

  @override
  String get dashboardSortLocation => 'Umístění';

  @override
  String get dashboardSortEta => 'Zbývající čas';

  @override
  String get dashboardSortAscending => 'Vzestupně';

  @override
  String get dashboardSortDescending => 'Sestupně';

  @override
  String get dashboardLocationAll => 'Všechna umístění';

  @override
  String get dashboardGroupUngrouped => 'Bez umístění';

  @override
  String get dashboardGroupUnknownModel => 'Neznámý model';

  @override
  String get announcementsTitle => 'Zprávy';

  @override
  String announcementsUnread(int count) {
    return 'Nepřečtené zprávy: $count';
  }

  @override
  String get announcementsEmpty => 'Nyní nejsou žádné zprávy.';

  @override
  String get linkedAppsTitle => 'Propojené aplikace';

  @override
  String get linkedAppsEmpty => 'Žádné propojené aplikace.';

  @override
  String announcementsEarlier(int count) {
    return 'Starší ($count)';
  }

  @override
  String get announcementsNew => 'Nová';

  @override
  String get announcementsReadMore => 'Číst dále';

  @override
  String get announcementsSource =>
      'Zprávy Bambuddy pocházejí od jeho správců a načítají se z GitHubu.';

  @override
  String get announcementLevelInfo => 'Informace';

  @override
  String get announcementLevelImportant => 'Důležitá';

  @override
  String get announcementLevelCritical => 'Kritická';

  @override
  String get announcementsMarkAllRead => 'Označit vše jako přečtené';

  @override
  String archiveRunCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tisků',
      few: '$count tisky',
      one: '1 tisk',
    );
    return '$_temp0';
  }

  @override
  String archiveLayerCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vrstev',
      few: '$count vrstvy',
      one: '1 vrstva',
    );
    return '$_temp0';
  }

  @override
  String archiveObjectCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count objektů',
      few: '$count objekty',
      one: '1 objekt',
    );
    return '$_temp0';
  }

  @override
  String get archivePrintCost => 'Náklady na tisk';

  @override
  String archiveSlicedFor(String model) {
    return 'Naslicováno pro $model';
  }

  @override
  String archiveTimeDetail(String estimated, String actual) {
    return 'Odhad $estimated, skutečnost $actual';
  }

  @override
  String get archiveOpenLink => 'Odkaz';

  @override
  String archiveSlot(int slot) {
    return 'slot $slot';
  }

  @override
  String get tourDemoNote =>
      'Ukázková data: nic, co zde uděláte, neovlivní vaše tiskárny.';

  @override
  String get tourSkip => 'Přeskočit průvodce';

  @override
  String get tourNext => 'Další';

  @override
  String get tourFinish => 'Dokončit';

  @override
  String tourStepCounter(int current, int total) {
    return 'Krok $current z $total';
  }

  @override
  String get tourStepTabs =>
      'Lišta dole obsahuje hlavní části: Fronta, Archiv, Údržba a Filamenty. Otevřete každou z nich.';

  @override
  String get tourStepDrawer =>
      'Otevřete nabídku. Jsou v ní další části: Správce souborů, Statistiky, Projekty, Zdroje modelů a nastavení.';

  @override
  String get tourStepEditPrinter =>
      'Podržením názvu tiskárny otevřete její úpravy.';

  @override
  String get tourStepReorder =>
      'Uchopte úchyt a přetažením úlohy změňte pořadí tisku.';

  @override
  String get tourStepSwipe => 'Přejetím úlohy doleva ji odeberete z fronty.';

  @override
  String get tourStepSelect =>
      'Podržením tisku vyberete více položek najednou. Správce souborů a Filamenty fungují stejně.';

  @override
  String get tourStepWall =>
      'Nástěnný režim ukazuje celou farmu na jedné obrazovce, například na tabletu u tiskáren. Otevřete ho z této nabídky.';

  @override
  String get tourStepStats =>
      'Statistiky ukazují spotřebu filamentu, náklady a úspěšnost tisků. Klepnutím na Statistiky je otevřete.';

  @override
  String get tourStepDone =>
      'To je vše. Všechna gesta najdete v Nastavení aplikace → Tipy, kde můžete průvodce spustit znovu.';

  @override
  String get tipsTitle => 'Tipy';

  @override
  String get tipsSubtitle => 'Skrytá gesta a průvodce';

  @override
  String get tipsRunTour => 'Spustit průvodce';

  @override
  String get tipsEditPrinterTitle => 'Úprava tiskárny';

  @override
  String get tipsEditPrinterBody => 'Podržte název tiskárny na její kartě.';

  @override
  String get tipsReorderTitle => 'Pořadí tisku';

  @override
  String get tipsReorderBody =>
      'Ve Frontě přetáhněte úlohu pomocí úchytu vlevo.';

  @override
  String get tipsSwipeTitle => 'Odebírání';

  @override
  String get tipsSwipeBody =>
      'Přejeďte doleva po úloze ve Frontě nebo po tisku v Archivu.';

  @override
  String get tipsSelectTitle => 'Výběr více položek';

  @override
  String get tipsSelectBody =>
      'Podržte položku v Archivu, Správci souborů nebo Filamentech.';

  @override
  String get tipsZoomTitle => 'Přeskakování objektů';

  @override
  String get tipsZoomBody =>
      'Roztažením prstů přibližte podložku; dvojitým klepnutím ji opět oddálíte.';

  @override
  String get tipsTrimTitle => 'Oříznutí časosběru';

  @override
  String get tipsTrimBody =>
      'Přetahujte úchyty na filmovém pásu. Klepnutím nebo tažením kdekoli jinde změníte pozici přehrávání.';

  @override
  String get tipsWallTitle => 'Nástěnný režim';

  @override
  String get tipsWallBody =>
      'Na obrazovce Tiskárny otevřete nabídku ⋮ a vyberte Nástěnný režim.';

  @override
  String get archiveRunsTitle => 'Historie tisků';

  @override
  String get archiveRunsEmpty => 'Tento soubor ještě nebyl vytištěn.';

  @override
  String archiveRunsBeforeLog(String status) {
    return 'Vytištěno před zavedením záznamu jednotlivých tisků v Bambuddy: $status.';
  }

  @override
  String get archiveRunsPlateEmpty => 'Tato podložka ještě nebyla vytištěna.';

  @override
  String get archiveRunsAllPlates => 'Všechny podložky';

  @override
  String archiveRunPlate(int plate) {
    return 'Podložka $plate';
  }

  @override
  String get archiveRunNoPrinter => 'Tiskárna odstraněna';

  @override
  String archiveRunWithEstimate(String value, String estimate) {
    return '$value (odhad $estimate)';
  }

  @override
  String archiveRunTimeVsEstimate(String value, String estimate, String delta) {
    return '$value oproti $estimate ($delta)';
  }

  @override
  String archiveRunTimeOf(String value, String estimate) {
    return '$value z $estimate';
  }

  @override
  String get archiveRunStartedEnded => 'Zahájení / ukončení';

  @override
  String get archiveRunEnergy => 'Energie';

  @override
  String get archiveRunFailureReason => 'Příčina selhání';

  @override
  String get archiveRunStartedBy => 'Spustil(a)';

  @override
  String get archiveRunNote => 'Poznámka k tomuto tisku';

  @override
  String get archiveRunVideo => 'Časosběrné video';

  @override
  String archiveRunPhotos(int count) {
    return 'Fotografie ($count)';
  }

  @override
  String archiveGoodCount(int count) {
    return 'Dobré: $count';
  }

  @override
  String archiveFailedCount(int count) {
    return 'Selhané: $count';
  }

  @override
  String get archiveRunSetOutcome => 'Zadat výsledek';

  @override
  String get archiveRunChangeOutcome => 'Změnit výsledek';

  @override
  String get archiveRunAddNote => 'Přidat poznámku';

  @override
  String get archiveRunEditNote => 'Upravit poznámku';

  @override
  String get archiveRunNoteSaved => 'Poznámka uložena';

  @override
  String get archivePlatesTitle => 'Podložky';

  @override
  String archivePlateEstimate(String value) {
    return 'Odhad $value';
  }

  @override
  String archivePlateLastVsEstimate(String value) {
    return 'Poslední tisk oproti odhadu: $value';
  }

  @override
  String get archivePrintThisPlate => 'Vytisknout tuto podložku';

  @override
  String get archiveShowPlatePrints => 'Zobrazit její tisky';

  @override
  String get archiveRunReprint => 'Zopakovat tento tisk';

  @override
  String archiveMergeBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count skupin duplicitních archivů',
      few: '$count skupiny duplicitních archivů',
      one: '1 skupina duplicitních archivů',
    );
    return '$_temp0';
  }

  @override
  String get archiveMergeButton => 'Sloučit';

  @override
  String get archiveMergeDismiss => 'Zavřít';

  @override
  String get archiveMergeMenu => 'Sloučit duplicity';

  @override
  String get archiveMergeTitle => 'Sloučit duplicitní archivy';

  @override
  String get archiveMergeEffectKeep =>
      'Nejstarší archiv každé skupiny zůstane a převezme všechny tisky ostatních včetně fotografií, videí a souborů.';

  @override
  String get archiveMergeEffectLinks =>
      'Ostatní archivy zmizí. Jejich původní odkazy otevřou archiv, do kterého byly sloučeny.';

  @override
  String get archiveMergeEffectMoney =>
      'Poplatky peněženky a rezervace rozpočtu zůstanou tam, kde byly zaúčtovány.';

  @override
  String get archiveMergeNone => 'Žádné duplicity ke sloučení.';

  @override
  String archiveMergeMember(String name, String date, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tisků',
      few: '$count tisky',
      one: '1 tisk',
    );
    return '$name · vytvořen $date · $_temp0';
  }

  @override
  String get archiveMergeStays => 'Zůstane';

  @override
  String get archiveMergeWaiting => 'Prozatím vynechané';

  @override
  String get archiveMergeLeftOut => 'Vynechané při sloučení';

  @override
  String get archiveMergeSkipBusy =>
      'Používá se: tiskne se, je ve frontě nebo se právě dotiskl. Zkuste to později.';

  @override
  String get archiveMergeSkipConflicting =>
      'Archivy mají různé zdrojové či návrhové soubory nebo videa. Nejprve ručně ponechte jen jeden.';

  @override
  String get archiveMergeSkipFailed => 'Sloučení selhalo.';

  @override
  String get archiveMergeSkipNotAGroup => 'Již nejde o skupinu duplicit.';

  @override
  String archiveMergeAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sloučit $count skupin',
      few: 'Sloučit $count skupiny',
      one: 'Sloučit 1 skupinu',
    );
    return '$_temp0';
  }

  @override
  String get archiveMergeConfirmBody => 'Tuto akci nelze v aplikaci vrátit.';

  @override
  String archiveMergeDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sloučeno $count skupin.',
      few: 'Sloučeny $count skupiny.',
      one: 'Sloučena 1 skupina.',
    );
    return '$_temp0';
  }

  @override
  String archiveMergeDoneSome(int count, int left) {
    return 'Sloučeno: $count. Vynecháno: $left.';
  }

  @override
  String get archiveCalendarView => 'Zobrazení kalendáře';

  @override
  String get archiveListView => 'Zobrazení seznamu';

  @override
  String get archiveCalendarToday => 'Dnes';

  @override
  String get archiveCalendarPrevious => 'Předchozí měsíc';

  @override
  String get archiveCalendarNext => 'Další měsíc';

  @override
  String get archiveCalendarPrints => 'Tisky tento měsíc';

  @override
  String get archiveCalendarSuccessful => 'Úspěšné';

  @override
  String get archiveCalendarFailed => 'Selhané';

  @override
  String get archiveCalendarNoPrints => 'V tento den žádné tisky';

  @override
  String get archiveCalendarSelectDay => 'Vyberte den pro zobrazení tisků';

  @override
  String archiveCalendarDay(String date, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tisků',
      few: '$count tisky',
      one: '1 tisk',
      zero: 'žádné tisky',
    );
    return '$date: $_temp0';
  }

  @override
  String get serverSettingsWledSubtitle =>
      'Předvolby osvětlení pro stavy tiskárny';

  @override
  String get wledTitle => 'WLED';

  @override
  String get wledDescription =>
      'Barvy a efekty se nastavují ve WLED. Server pouze přepíná na předvolbu přiřazenou ke stavu tiskárny.';

  @override
  String get wledPrinter => 'Tiskárna';

  @override
  String get wledEnabled => 'Integrace WLED';

  @override
  String get wledEnabledDesc =>
      'Přepínat předvolby při změně stavu této tiskárny';

  @override
  String get wledUrl => 'Adresa WLED';

  @override
  String get wledUrlRequired => 'Povinná při zapnuté integraci';

  @override
  String get wledLoadPresets => 'Načíst předvolby';

  @override
  String get wledTestConnection => 'Otestovat spojení';

  @override
  String wledConnected(String name) {
    return 'Připojeno k $name';
  }

  @override
  String wledConnectedVersion(String name, String version) {
    return 'Připojeno k $name, verze $version';
  }

  @override
  String get wledUnreachable => 'WLED neodpovědělo';

  @override
  String wledPresetsLoaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Načteno $count předvoleb',
      few: 'Načteny $count předvolby',
      one: 'Načtena 1 předvolba',
      zero: 'WLED nemá předvolby',
    );
    return '$_temp0';
  }

  @override
  String get wledPresetsOffline =>
      'WLED je nedostupné. Uložené předvolby zůstaly zachovány.';

  @override
  String get wledMappingHeader => 'Předvolba pro každý stav';

  @override
  String get wledSegmentHint =>
      'Při vytváření předvolby ve WLED vyberte její segment a zapněte „Checked segments only“.';

  @override
  String get wledNoPreset => 'Bez předvolby';

  @override
  String wledPresetSaved(int id) {
    return 'Uložená předvolba $id';
  }

  @override
  String wledPresetOption(String name, int id) {
    return '$name ($id)';
  }

  @override
  String wledTestPreset(String state) {
    return 'Vyzkoušet předvolbu pro stav $state';
  }

  @override
  String get wledPresetTested => 'Předvolba zapnuta';

  @override
  String get wledPresetTestFailed => 'WLED nepřepnulo předvolbu';

  @override
  String get wledFinishedTimeout => 'Návrat do stavu Nečinná po (s)';

  @override
  String get wledFinishedTimeoutHint =>
      'Počet sekund od dokončení tisku do přepnutí na předvolbu Nečinná. Hodnota 0 tuto funkci vypne.';

  @override
  String get wledFinishedTimeoutInvalid => 'Celé číslo od 0 do 86400';

  @override
  String get wledSave => 'Uložit';

  @override
  String get wledSaved => 'Nastavení WLED uloženo';

  @override
  String wledRefused(String reason) {
    return 'Nepřijato: $reason';
  }

  @override
  String get wledNoPrinters => 'Žádné tiskárny k nastavení';

  @override
  String get wledStateIdle => 'Nečinná';

  @override
  String get wledStatePrepare => 'Příprava';

  @override
  String get wledStatePrinting => 'Tiskne';

  @override
  String get wledStatePaused => 'Pozastaveno';

  @override
  String get wledStateFinished => 'Dokončeno';

  @override
  String get wledStateError => 'Selhalo';

  @override
  String get wledStateQueueWaiting => 'Čekání na vyprázdnění podložky';

  @override
  String get wledStateFilamentProblem => 'Problém s filamentem';

  @override
  String get wledStateHmsError => 'Chyba HMS';

  @override
  String get wledStateOffline => 'Odpojená';

  @override
  String get fmMoveBlockedCurrent => 'Již je zde';

  @override
  String get fmMoveBlockedSelf => 'Přesouvaná složka';

  @override
  String get fmMoveBlockedInside => 'Uvnitř přesouvané složky';

  @override
  String get fmMoveBlockedExternal => 'Externí složka';

  @override
  String get fmMoveBlockedNotWritable => 'Není vaše ani sdílená';

  @override
  String get fmMoveBlockedReadOnly => 'Složka pouze pro čtení';

  @override
  String get fmNotMoved => 'Soubor nepřesunut';

  @override
  String fmNotMovedReason(String reason) {
    return 'Soubor nepřesunut: $reason';
  }

  @override
  String get aiDetectionSafe => 'V pořádku';

  @override
  String get aiDetectionWarning => 'Upozornění';

  @override
  String get aiDetectionFailure => 'Selhání';

  @override
  String get aiDetectionNotChecking => 'Nekontroluje se';

  @override
  String get aiDetectionStarting => 'Spouštění';

  @override
  String aiDetectionTipStatus(String status) {
    return 'Detekce selhání pomocí AI: $status';
  }

  @override
  String aiDetectionTipScore(String status, String score) {
    return 'Detekce selhání pomocí AI: $status (skóre $score)';
  }

  @override
  String aiDetectionTipQuality(String status, int quality) {
    return 'Detekce selhání pomocí AI: $status (kvalita tisku $quality/10)';
  }

  @override
  String aiDetectionTipError(String reason) {
    return 'Detekce selhání pomocí AI tento tisk nekontroluje: $reason';
  }

  @override
  String get aiDetectionTipErrorNoReason =>
      'Detekce selhání pomocí AI tento tisk nekontroluje';

  @override
  String get aiDetectionTipStarting =>
      'Detekce selhání pomocí AI: čekání na první výsledek';

  @override
  String get aiDetectionLimitReached => 'dosažen limit používání';

  @override
  String notifLowStockTitle(String percent) {
    return 'Zbývající filament pod $percent%';
  }

  @override
  String get notifLowStockDesc =>
      'Nastaveno na serveru pro všechny. Vlastní mez cívky má přednost.';

  @override
  String get notifLowStockEdit => 'Změnit mez nízké zásoby filamentu';

  @override
  String get notifLowStockInputLabel => 'Procenta z hmotnosti na štítku';

  @override
  String get notifLowStockInvalid => 'Zadejte číslo od 0,1 do 99,9.';

  @override
  String get pandaBreath => 'Panda Breath';

  @override
  String get pandaBreathSent => 'Odesláno do Panda Breath';

  @override
  String get pandaBreathOffline => 'Topení je odpojené';

  @override
  String get pandaBreathTurnOn => 'Zapnout';

  @override
  String get pandaBreathTurnOff => 'Vypnout';

  @override
  String get pandaBreathMode => 'Režim';

  @override
  String get pandaBreathModeOn => 'Stále zapnuto';

  @override
  String get pandaBreathModeDrying => 'Sušení';

  @override
  String pandaBreathDryingLeft(int minutes) {
    return 'Sušení, zbývá $minutes min';
  }

  @override
  String pandaBreathTarget(int max) {
    return 'Cílová teplota 0–$max °C';
  }

  @override
  String get queueSettingsDispatchLabel => 'Tiskárna pro úlohy podle modelu';

  @override
  String get queueSettingsDispatchDesc =>
      'Která tiskárna převezme úlohu určenou pro celý model. Zaneprázdněné a odpojené tiskárny se vynechávají.';

  @override
  String get queueSettingsDispatchFewestHours => 'Nejméně hodin tisku';

  @override
  String get queueSettingsDispatchMostHours => 'Nejvíce hodin tisku';

  @override
  String get queueSettingsDispatchLeastRecentlyUsed => 'Nejdéle nečinná';

  @override
  String get queueSettingsDispatchPriority => 'Priorita tiskárny';

  @override
  String get editPrinterDispatchPriority => 'Priorita pro úlohy podle modelu';

  @override
  String get editPrinterDispatchPriorityHelp =>
      'Nejnižší číslo má přednost, prázdné pole jde na konec. Platí při řazení úloh podle modelu prioritou tiskárny.';

  @override
  String get editPrinterDispatchPriorityInvalid =>
      'Zadejte celé číslo od 0 do 100000';

  @override
  String nozzleSheetTitle(int position) {
    return 'Pozice $position';
  }

  @override
  String get nozzleSectionTitle => 'Tryska';

  @override
  String get nozzleLabelDiameter => 'Průměr';

  @override
  String get nozzleLabelType => 'Typ';

  @override
  String get nozzleLabelFlow => 'Průtok';

  @override
  String get nozzleLabelStatus => 'Stav';

  @override
  String get nozzleLabelWear => 'Opotřebení';

  @override
  String get nozzleLabelPrintTime => 'Doba tisku';

  @override
  String get nozzleLabelMaxTemp => 'Max. teplota';

  @override
  String get nozzleLabelSerial => 'Sériové číslo';

  @override
  String get nozzleLabelFilament => 'Filament';

  @override
  String get nozzleMaterialStainless => 'Nerezová ocel';

  @override
  String get nozzleMaterialHardened => 'Kalená ocel';

  @override
  String get nozzleMaterialTungsten => 'Karbid wolframu';

  @override
  String get nozzleStatusDocked => 'V zásobníku';

  @override
  String get nozzleStatusMounted => 'Na tiskové hlavě';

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
  String get errEdgeAccessRequired => 'Server je za Cloudflare Access';

  @override
  String get errEdgeAccessRejected =>
      'Cloudflare Access nepřijal uložený přihlašovací údaj';

  @override
  String get edgeAccessTitle => 'Cloudflare Access';

  @override
  String get edgeAccessSetUp => 'Nastavit';

  @override
  String get edgeAccessServiceToken => 'Služební token';

  @override
  String get edgeAccessServiceTokenHint =>
      'Funguje na pozadí, takže upozornění i hodinky zůstanou funkční.';

  @override
  String get edgeAccessClientId => 'ID klienta';

  @override
  String get edgeAccessClientSecret => 'Tajný klíč klienta';

  @override
  String edgeAccessFor(String host) {
    return 'Pro $host';
  }

  @override
  String edgeAccessConfigured(String host) {
    return 'Služební token pro $host';
  }

  @override
  String get edgeAccessSave => 'Uložit';

  @override
  String get edgeAccessRemove => 'Odstranit';

  @override
  String get edgeAccessRemoveTitle => 'Odstranit Cloudflare Access?';

  @override
  String get edgeAccessRemoveMessage =>
      'Aplikace se k tomuto serveru nepřipojí, dokud přístup znovu nenastavíte.';

  @override
  String get edgeAccessRecommended => 'Doporučeno';

  @override
  String get edgeAccessBrowser => 'Přihlášení v prohlížeči';

  @override
  String get edgeAccessBrowserHint =>
      'Vyprší. Musíte se znovu ručně přihlásit.';

  @override
  String get edgeAccessSignIn => 'Přihlásit se';

  @override
  String get edgeAccessWarnTitle => 'Přihlášení v prohlížeči vyprší';

  @override
  String get edgeAccessWarnMessage =>
      'Po skončení relace Cloudflare přestanou fungovat upozornění, průběžné oznámení, widgety a hodinky, dokud se znovu nepřihlásíte. Služební token přihlášení nevyžaduje. Někteří poskytovatelé včetně Googlu odmítají přihlášení ve vestavěném prohlížeči; v takovém případě použijte služební token.';

  @override
  String get edgeAccessWarnConfirm => 'Přesto pokračovat';

  @override
  String get edgeAccessWarnUseToken => 'Použít služební token';

  @override
  String get edgeAccessSignInFailed => 'Stránka se nenačetla.';

  @override
  String edgeAccessConfiguredBrowser(String host) {
    return 'Přihlášení v prohlížeči pro $host';
  }

  @override
  String get notifEdgeSessionTitle => 'Relace Cloudflare vypršela';

  @override
  String get notifEdgeSessionBody =>
      'Upozornění jsou vypnutá. Pro jejich obnovení se znovu přihlaste.';

  @override
  String get notifEvtEdgeSession => 'Cloudflare Access';

  @override
  String get notifEvtEdgeSessionDesc =>
      'Když Cloudflare přestane přijímat přihlášení nebo služební token aplikace a přestanou fungovat upozornění';

  @override
  String get edgeSessionBanner => 'Relace Cloudflare vypršela';

  @override
  String get notifEdgeTokenTitle => 'Cloudflare odmítl služební token';

  @override
  String get notifEdgeTokenBody =>
      'Upozornění jsou vypnutá. Pro jejich obnovení nahraďte služební token.';

  @override
  String get edgeTokenBanner => 'Cloudflare odmítl služební token';

  @override
  String get amsUnloadAll => 'Vysunout vše';

  @override
  String get amsUnloadAllTitle => 'Vysunout všechny sloty?';

  @override
  String amsUnloadAllMessage(String unit) {
    return 'Tiskárna postupně vysune filament ze všech zavedených slotů jednotky $unit. Na její výzvu ručně vytáhněte filament zpět z jednotky $unit, proto zůstaňte u tiskárny.';
  }

  @override
  String amsUnloadAllStarted(String unit) {
    return 'Vysouvání všech zavedených slotů. Na výzvu tiskárny ručně vytáhněte filament z jednotky $unit.';
  }

  @override
  String get amsUnloadAllNoneLoaded =>
      'Žádný slot nemá filament zavedený v hotendu';

  @override
  String queueDuplicateAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Na konec fronty přidáno $count kopií',
      few: 'Na konec fronty přidány $count kopie',
      one: 'Na konec fronty přidána 1 kopie',
    );
    return '$_temp0';
  }

  @override
  String queueDuplicateSkipped(int count, int skipped) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Přidáno $count kopií',
      few: 'Přidány $count kopie',
      one: 'Přidána 1 kopie',
    );
    String _temp1 = intl.Intl.pluralLogic(
      skipped,
      locale: localeName,
      other: '$skipped úloh nelze duplikovat',
      few: '$skipped úlohy nelze duplikovat',
      one: '1 úlohu nelze duplikovat',
    );
    return '$_temp0; $_temp1';
  }

  @override
  String get queueDuplicateNone => 'Žádnou z těchto úloh nelze duplikovat';

  @override
  String get queueDuplicate => 'Duplikovat';

  @override
  String get maintenanceLog => 'Záznam údržby';

  @override
  String maintenanceLogTitle(String printer) {
    return 'Záznam · $printer';
  }

  @override
  String get maintenanceLogEmpty =>
      'Pro tuto tiskárnu zatím nebyla zaznamenána údržba';

  @override
  String maintenanceLogLoadMore(int shown, int total) {
    return 'Načíst další · $shown z $total';
  }

  @override
  String maintenanceLogHours(int hours) {
    return '$hours h';
  }

  @override
  String get maintenanceLogExportPrinter => 'Exportovat CSV pro tuto tiskárnu';

  @override
  String get maintenanceLogExportAll => 'Exportovat CSV pro všechny tiskárny';

  @override
  String get maintenanceLogCleanUpPrinter => 'Promazat záznam této tiskárny…';

  @override
  String get maintenanceLogCleanUpAll => 'Promazat záznam všech tiskáren…';

  @override
  String maintenanceLogSaved(String name) {
    return 'Záznam uložen: $name';
  }

  @override
  String get maintenanceLogCleanUpTitle => 'Smazat staré záznamy?';

  @override
  String maintenanceLogCleanUpMessage(String printer) {
    return 'Trvale smaže záznamy tiskárny $printer starší než zvolené období. Poslední den vždy zůstane a počítadla úkolů se nezmění. Pro zachování kopie nejprve záznam exportujte.';
  }

  @override
  String get maintenanceLogCleanUpMessageAll =>
      'Trvale smaže záznamy všech dostupných tiskáren starší než zvolené období. Poslední den vždy zůstane a počítadla úkolů se nezmění. Pro zachování kopie nejprve záznam exportujte.';

  @override
  String maintenanceLogAge(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days dní',
      few: '$days dny',
      one: '$days den',
    );
    return '$_temp0';
  }

  @override
  String maintenanceLogCleanedUp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Smazáno $count záznamů',
      few: 'Smazány $count záznamy',
      one: 'Smazán 1 záznam',
      zero: 'Žádné záznamy nesmazány',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceLogDeleteEntryTitle => 'Smazat tento záznam?';

  @override
  String maintenanceLogDeleteEntryMessage(String task, String date) {
    return 'Úkol „$task“ ze dne $date bude trvale odstraněn ze záznamu. Poslední vynulování úkolu zůstane zachováno – smazání ho nevrátí.';
  }

  @override
  String get maintenanceLogEntryDeleted => 'Záznam smazán';

  @override
  String get maintenanceLogDelete => 'Smazat';

  @override
  String get maintenanceLogYear => '1 rok';

  @override
  String get spoolScanTitle => 'Naskenovat cívku';

  @override
  String get spoolScanModeCamera => 'Kamera';

  @override
  String get spoolScanModeNfc => 'NFC';

  @override
  String get spoolScanNfcHint => 'Přiložte cívku k zadní straně telefonu';

  @override
  String get spoolScanNfcHelp =>
      'Štítek se čte v místě antény NFC, obvykle poblíž fotoaparátu.';

  @override
  String get spoolScanNfcOff => 'NFC je vypnuté';

  @override
  String get spoolScanNfcOffHelp =>
      'Pro skenování štítků ho zapněte v nastavení systému.';

  @override
  String get spoolScanNfcOpenSettings => 'Otevřít nastavení';

  @override
  String get spoolScanTagUnknown => 'Žádná cívka nemá tento štítek';

  @override
  String spoolScanTagUnknownHelp(String tag) {
    return 'Štítek $tag není propojený s žádnou cívkou ve Filamentech. Propojte ho pomocí SpoolBuddy a zkuste to znovu.';
  }

  @override
  String spoolScanOpening(String name) {
    return 'Otevírání $name';
  }

  @override
  String get maintenanceLogPrinter => 'Tiskárna';

  @override
  String get externalSpoolShort => 'E';

  @override
  String get announcementsSourceMobile => 'Mobilní aplikace';

  @override
  String get appUpdateTitle => 'Dostupná nová verze aplikace';

  @override
  String get appUpdateBody => 'K dispozici na Google Play.';

  @override
  String get appUpdateDownloading => 'Stahování…';

  @override
  String get appUpdateButton => 'Aktualizovat';

  @override
  String get appUpdateReady => 'Aktualizace stažena';

  @override
  String get appUpdateRestart => 'Restartovat';

  @override
  String get mwBrowse => 'Procházet MakerWorld';

  @override
  String get mwOrPaste => 'Nebo vložte odkaz na model';

  @override
  String get mwImportToBambuddy => 'Importovat do Bambuddy';

  @override
  String get mwSelectedOnMakerworld => 'Vybráno na MakerWorld';

  @override
  String get mwNotAModel => 'Nejprve otevřete stránku modelu';

  @override
  String get mappingAuto => 'Automaticky';

  @override
  String get mappingNeedsShort => 'Potřebuje:';

  @override
  String amsLoadAms3pEmpty(int slot) {
    return 'Slot $slot neobsahuje filament. Vložte do slotu cívku, nastavte její filament a znovu ho zaveďte.';
  }

  @override
  String get maintenanceIntervalPrints => 'Počet tisků';

  @override
  String get maintenanceIntervalGrams => 'Filament (g)';

  @override
  String maintenanceEveryPrints(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Po každých $count tiscích',
      few: 'Po každých $count tiscích',
      one: 'Po každém tisku',
    );
    return '$_temp0';
  }

  @override
  String maintenanceEveryWeight(String weight) {
    return 'Po každých $weight';
  }

  @override
  String maintenanceDurationPrints(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tisků',
      few: '$count tisky',
      one: '$count tisk',
    );
    return '$_temp0';
  }

  @override
  String maintenanceDurationDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dní',
      few: '$count dny',
      one: '$count den',
    );
    return '$_temp0';
  }

  @override
  String maintenanceDurationWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count týdnů',
      few: '$count týdny',
      one: '$count týden',
    );
    return '$_temp0';
  }

  @override
  String maintenanceDurationMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count měsíců',
      few: '$count měsíce',
      one: '$count měsíc',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceDueToday => 'Termín dnes';

  @override
  String get maintenanceOverdueNow => 'Po termínu';

  @override
  String maintenanceTimeLeft(String duration) {
    return 'Zbývá $duration';
  }

  @override
  String get maintenanceDisabled => 'Vypnuto';

  @override
  String archivePurgeFavoritesKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count oblíbených tisků zachováno',
      few: '$count oblíbené tisky zachovány',
      one: '1 oblíbený tisk zachován',
    );
    return '$_temp0';
  }

  @override
  String get inventorySpoolAssignedWaitsPrinter =>
      'Přiřazeno. Slot se nastaví, až se tiskárna znovu připojí.';

  @override
  String get inventorySpoolAssignedWaitsSpool =>
      'Přiřazeno. Slot se nastaví po vložení cívky.';

  @override
  String get queueSettingsRereadSpoolsTitle => 'Načíst nové cívky před úlohou';

  @override
  String get queueSettingsRereadSpoolsDesc =>
      'Načte cívky AMS vložené během tisku. Pozdrží tiskárnu až na 2 minuty.';

  @override
  String get printerCardLayoutTitle => 'Rozložení karty tiskárny';

  @override
  String get printerCardLayoutPreview =>
      'Obrazovka tiskáren s jednou tiskárnou a AMS';

  @override
  String get printerCardLayoutStandard => 'Standardní';

  @override
  String get printerCardLayoutStandardDesc =>
      'Ovládací prvky s popisky. Filament v Podrobnostech.';

  @override
  String get printerCardLayoutDense => 'Kompaktní';

  @override
  String get printerCardLayoutDenseDesc =>
      'Stav v ikoně tiskárny, nástroje v jednom řádku, filament vždy viditelný.';

  @override
  String get ctrlFans => 'Ventilátory';

  @override
  String get amsViewTitle => 'Zobrazení filamentů AMS';

  @override
  String get amsViewHint =>
      'Jak se zobrazují sloty filamentu na každé kartě tiskárny.';

  @override
  String get amsViewList => 'Podrobný seznam';

  @override
  String get amsViewListDesc => 'Jeden řádek na slot s názvem filamentu.';

  @override
  String get amsViewTiles => 'Dlaždice';

  @override
  String get amsViewTilesDesc => 'Barva, materiál, název a množství.';

  @override
  String get amsViewShort => 'Stručné dlaždice';

  @override
  String get amsViewShortDesc => 'Barva, materiál a množství bez názvu.';

  @override
  String get amsQuickLook => 'Podrobný seznam filamentů';

  @override
  String get editPrinterPlateClear => 'Vyžadovat prázdnou podložku';

  @override
  String get editPrinterPlateClearFollowOn => 'Podle nastavení (zapnuto)';

  @override
  String get editPrinterPlateClearFollowOff => 'Podle nastavení (vypnuto)';

  @override
  String get editPrinterPlateClearOn => 'Zapnuto';

  @override
  String get editPrinterPlateClearOff => 'Vypnuto';

  @override
  String get editPrinterPlateClearHelp =>
      'Přepíše nastavení serveru pro tuto tiskárnu. Vypnutí se hodí pro tiskárnu s automatickým měničem podložek.';

  @override
  String get editPrinterPlateCapacity => 'Kapacita měniče podložek';

  @override
  String get editPrinterPlateCapacityHelp =>
      'Počet podložek v měniči. Bez měniče ponechte prázdné.';

  @override
  String get editPrinterPlateCapacityInvalid =>
      'Zadejte celé číslo od 1 do 999';

  @override
  String get editPrinterPlateShowCount => 'Zobrazovat počet na kartě';

  @override
  String get editPrinterPlateShowCountHelp =>
      'Prázdný měnič se zobrazuje vždy.';

  @override
  String get plateRefillAction => 'Doplnit';

  @override
  String get plateRefillTitle => 'Doplnit měnič podložek?';

  @override
  String plateRefillBody(String printer, int capacity) {
    return 'Obnoví počet podložek tiskárny $printer na $capacity. Úlohy ve frontě této tiskárny se znovu spustí.';
  }

  @override
  String get plateRefilledSnack => 'Měnič podložek doplněn';

  @override
  String plateChangerLast(int remaining, int capacity) {
    return 'Poslední podložka · $remaining/$capacity';
  }

  @override
  String plateChangerEmpty(int remaining, int capacity) {
    return 'Měnič prázdný · $remaining/$capacity';
  }

  @override
  String plateChangerLabel(int remaining, int capacity) {
    return 'Měnič podložek: zbývá $remaining z $capacity. Klepnutím doplníte.';
  }

  @override
  String get queueOptClearsPlate => 'Sama vyprázdní podložku';

  @override
  String get queueClearsPlateSome =>
      'Na některých tiskárnách sama vyprázdní podložku';

  @override
  String get queueTodoTab => 'K vyřízení';

  @override
  String queueTodoTabLabel(int count) {
    return 'K vyřízení: $count';
  }

  @override
  String get queueTodoEmpty => 'Není co vyřídit. Fronta na nikoho nečeká.';

  @override
  String get queueTodoPlateClear => 'Potvrdit prázdnou podložku';

  @override
  String get queueTodoPlateChangerEmpty => 'Měnič podložek je prázdný';

  @override
  String get queueTodoLoadFilament => 'Zavést filament';

  @override
  String queueTodoLoadFilamentOn(String printers) {
    return 'Zavést filament na $printers';
  }

  @override
  String get queueTodoReplaceSpool => 'Vyměnit cívku';

  @override
  String queueTodoReplaceSpoolOn(String printers) {
    return 'Vyměnit cívku na $printers';
  }

  @override
  String get queueTodoOr => 'nebo';

  @override
  String get queueTodoStartStaged => 'Spustit připravenou úlohu';

  @override
  String get queueTodoSensor => 'Blokováno senzorem';

  @override
  String get queueTodoPowerOnFailed => 'Tiskárna se nezapnula';

  @override
  String get queueTodoUnknown => 'Vyžaduje pozornost';

  @override
  String queueTodoJobs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count úloh',
      few: '$count úlohy',
      one: '1 úloha',
    );
    return '$_temp0';
  }

  @override
  String get queueTodoNoStock => 've skladu nic nezbývá';

  @override
  String queueTodoShortPlain(String filament) {
    return 'Nedostatek filamentu $filament';
  }

  @override
  String queueTodoShortIn(String filament, String slots) {
    return 'Nedostatek filamentu $filament ve slotech $slots';
  }

  @override
  String queueTodoShortHas(String filament, String slots, int remaining) {
    return 'Nedostatek filamentu $filament: ve slotech $slots zbývá $remaining g';
  }

  @override
  String queueTodoShortNeeds(
    String filament,
    String slots,
    int remaining,
    int required,
  ) {
    return 'Nedostatek filamentu $filament: ve slotech $slots zbývá $remaining g, úloha potřebuje $required g';
  }

  @override
  String queuePrinterWrongGcode(String model) {
    return 'nepodporuje G-kód pro $model';
  }

  @override
  String queuePrinterWrongGcodeNote(String sliced, String model) {
    return 'Naslicováno pro $sliced, nelze tisknout na $model';
  }

  @override
  String get wearPrinterOtherModel => 'Jiný model';

  @override
  String get inventoryFieldNozzleMin => 'Min. teplota trysky';

  @override
  String get inventoryFieldNozzleMax => 'Max.';

  @override
  String get inventoryNozzleFromPreset => 'Z předvolby';

  @override
  String get inventoryNozzleIncomplete => 'Zadejte obě teploty, nebo žádnou';

  @override
  String get inventoryNozzleInvalid =>
      'Celé stupně 1–500, minimum nesmí překročit maximum';

  @override
  String get sliceNozzle => 'Tryska';

  @override
  String get sliceNozzles => 'Trysky';

  @override
  String sliceNozzleAsFitted(String name) {
    return 'Dle osazení tiskárny $name';
  }

  @override
  String get sliceNozzleFlowUnknown => 'Žádná tiskárna nehlásí průtok trysky';

  @override
  String get sliceNozzleFlowSection => 'Průtok';

  @override
  String get sliceNozzleSideSection => 'Strana pro každý filament';

  @override
  String get sliceSideLeft => 'Levá';

  @override
  String get sliceSideRight => 'Pravá';

  @override
  String get sliceSideAuto => 'Automaticky';

  @override
  String sliceSideAutoTo(String side) {
    return 'Automaticky: $side';
  }

  @override
  String sliceNozzleMisfit(String printer, String size, String profile) {
    return '$printer tam má trysku $size mm, profil je pro $profile mm';
  }

  @override
  String sliceNozzleMisfitRow(
    String n,
    String side,
    String size,
    String profile,
  ) {
    return 'Filament $n, $side: tryska $size mm, profil $profile mm';
  }

  @override
  String get queueLabelField => 'Štítek';

  @override
  String get queueLabelPlaceholder => 'např. #7652';

  @override
  String get queueLabelFilterHint => 'Filtrovat podle štítku';

  @override
  String get queueLabelSet => 'Nastavit na';

  @override
  String get queueLabelRemove => 'Odstranit';

  @override
  String queueLabelSemantic(String label) {
    return 'Štítek: $label';
  }

  @override
  String queueHistoryClearLabelledMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Odstranit z historie $count úloh zobrazených tímto filtrem?',
      few: 'Odstranit z historie $count úlohy zobrazené tímto filtrem?',
      one: 'Odstranit z historie 1 úlohu zobrazenou tímto filtrem?',
    );
    return '$_temp0';
  }

  @override
  String projectFileDoneOfTarget(int done, int target) {
    return 'Hotovo $done / $target';
  }

  @override
  String projectFileDoneCount(int count) {
    return 'Hotovo: $count';
  }

  @override
  String projectFilePrinting(int count) {
    return 'Tiskne se: $count';
  }

  @override
  String projectFileQueued(int count) {
    return 'Ve frontě: $count';
  }

  @override
  String projectFileFailed(int count) {
    return 'Selhalo: $count';
  }

  @override
  String projectFileRejected(int count) {
    return 'Zmetky: $count';
  }

  @override
  String projectPlannedSets(int count) {
    return 'Naplánováno: $count';
  }

  @override
  String get projectFileFilterLabel => 'Stav tisku';

  @override
  String get projectFileFilterAll => 'Všechny';

  @override
  String get projectFileFilterNotStarted => 'Nezahájené';

  @override
  String get projectFileFilterQueued => 'Ve frontě';

  @override
  String get projectFileFilterPrinting => 'Tiskne se';

  @override
  String get projectFileFilterFailed => 'Selhané';

  @override
  String get projectFileFilterDone => 'Hotové';

  @override
  String get projectFileFilterRemaining => 'Zbývající';

  @override
  String projectFileFilterOption(String name, int count) {
    return '$name ($count)';
  }

  @override
  String get projectFileFilterNoMatch => 'Filtru neodpovídají žádné soubory.';

  @override
  String get queueVersions => 'Verze';

  @override
  String get queueVersionsNote =>
      'Tyto verze byly nastaveny při zařazení úlohy do fronty. Pro změnu úlohu zrušte a znovu zařaďte.';

  @override
  String get fmVersionsDeleteAll => 'Smazat všechny verze';

  @override
  String fmVersionsDeleteConfirm(int count, String name) {
    return 'Smaže všechny verze souboru „$name“ ($count).';
  }

  @override
  String fmVersionsDeleteElsewhere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count z nich je v jiných složkách.',
      few: '$count z nich jsou v jiných složkách.',
      one: '$count z nich je v jiné složce.',
    );
    return '$_temp0';
  }

  @override
  String fmVersionsUngroupConfirm(int count, String name) {
    return 'Verze souboru „$name“ ($count) se opět stanou samostatnými soubory. Žádný soubor se nesmaže.';
  }

  @override
  String get fmVersionsRemove => 'Odebrat ze skupiny';

  @override
  String get fmVersionsRemoved => 'Odebráno ze skupiny';

  @override
  String get fmVersionsLocked => 'Nemáte oprávnění měnit tuto skupinu';

  @override
  String get fmVersionsDeleteDenied => 'Nemáte oprávnění smazat všechny verze';

  @override
  String fmVersionsInFolder(String folder) {
    return 've složce $folder';
  }

  @override
  String get fmVersionsInRoot => 'v kořenové složce knihovny';

  @override
  String get fmVersionsElsewhere => 'v jiné složce';

  @override
  String get fmVersionsMixed => 'Smíšené';

  @override
  String get fmVersionsPartialTitle => 'Přidat jako jednu úlohu?';

  @override
  String fmVersionsPartialMessage(int selected, int total, String name) {
    return 'Vybráno $selected z $total verzí souboru „$name“. Přidat všechny verze ($total) jako jednu úlohu s alternativními tiskárnami?';
  }

  @override
  String get fmVersionsAsOneJob => 'Jako jednu úlohu';

  @override
  String get fmVersionsSelectedOnly => 'Pouze vybrané';

  @override
  String get preheatHeating => 'Předehřívání';

  @override
  String get preheatSoaking => 'Prohřívání';

  @override
  String preheatSoakLeft(String time) {
    return 'Zbývá $time';
  }

  @override
  String preheatBed(String now, int target) {
    return 'Podložka $now / $target °C';
  }

  @override
  String preheatChamber(String now, int target) {
    return 'Komora $now / $target °C';
  }

  @override
  String get preheatStartNow => 'Spustit nyní';

  @override
  String get preheatGone => 'Úloha se již nepředehřívá';

  @override
  String preheatShortChamber(int reached, int target) {
    return 'Komora dosáhla $reached z $target °C, přesto se spouští';
  }

  @override
  String preheatShortBed(int reached, int target) {
    return 'Podložka dosáhla $reached z $target °C, přesto se spouští';
  }

  @override
  String preheatNoteChamber(int minutes, int reached, int target) {
    return 'Po $minutes min předehřevu měla komora $reached z $target °C. Přesto odesláno.';
  }

  @override
  String preheatNoteBed(int minutes, int reached, int target) {
    return 'Po $minutes min předehřevu měla podložka $reached z $target °C. Přesto odesláno.';
  }

  @override
  String get threedfpDescription =>
      'Vyhledávejte filamenty podle čárového kódu a prohlížejte ceny obchodů s odkazem Objednat znovu ve formuláři cívky. Každý uživatel připojuje vlastní účet. Bezplatný účet umožňuje 100 vyhledání měsíčně.';

  @override
  String get threedfpConnected => 'Připojeno';

  @override
  String threedfpConnectedAs(String email) {
    return 'Připojeno jako $email';
  }

  @override
  String get threedfpConnectedToast => 'Připojeno k 3D Filament Profiles';

  @override
  String threedfpPlan(String plan) {
    return 'Tarif: $plan';
  }

  @override
  String get threedfpPlanFree => 'Bezplatný';

  @override
  String get threedfpPlanApi => 'Přístup k API';

  @override
  String threedfpQuota(int remaining, int limit) {
    return 'Tento měsíc zbývá $remaining z $limit požadavků';
  }

  @override
  String get threedfpSyncNeedsApi =>
      'Synchronizace cívek vyžaduje přístup k API na 3D Filament Profiles.';

  @override
  String get threedfpUpgrade => 'Získat přístup k API';

  @override
  String get threedfpDisconnect => 'Odpojit';

  @override
  String get threedfpDisconnected => 'Odpojeno od 3D Filament Profiles';

  @override
  String get threedfpDeviceInstruction =>
      'Otevřete 3D Filament Profiles, ověřte zobrazení tohoto kódu a schvalte připojení. Bambuddy se poté připojí.';

  @override
  String get threedfpDeviceOpen => 'Otevřít 3D Filament Profiles';

  @override
  String threedfpDeviceWaiting(String time) {
    return 'Čekání na schválení… (kód vyprší za $time)';
  }

  @override
  String get threedfpStartFailed =>
      'Připojování k 3D Filament Profiles se nepodařilo zahájit.';

  @override
  String get threedfpDenied =>
      'Připojení bylo na 3D Filament Profiles zamítnuto.';

  @override
  String get threedfpExpired =>
      'Kód vypršel. Klepněte na Připojit a zkuste to znovu.';

  @override
  String get threedfpPollFailed =>
      'Při čekání na schválení se přerušilo spojení. Zkuste to znovu.';

  @override
  String get threedfpAccountFailed =>
      'Údaje účtu z 3D Filament Profiles se nepodařilo načíst.';

  @override
  String get threedfpDisconnectFailed =>
      'Odpojení od 3D Filament Profiles se nepodařilo.';

  @override
  String get threedfpPlaceholder => 'Čárový kód, ID filamentu nebo odkaz';

  @override
  String get threedfpLookup => 'Vyhledat';

  @override
  String get threedfpPick => 'Odpovídá více filamentů. Vyberte jeden:';

  @override
  String get threedfpNoResults => 'Na 3D Filament Profiles nic nenalezeno.';

  @override
  String get threedfpApplied => 'Vyplněno z 3D Filament Profiles';

  @override
  String threedfpLinkedTo(int id) {
    return 'Propojeno s filamentem č. $id na 3D Filament Profiles';
  }

  @override
  String get threedfpViewOn => 'Zobrazit na 3D Filament Profiles';

  @override
  String get threedfpUnlink => 'Zrušit propojení';

  @override
  String get threedfpReorder => 'Objednat znovu';

  @override
  String get threedfpNoStores => 'Nejsou známé ceny obchodů.';

  @override
  String get threedfpDiscontinued => 'Výroba ukončena';

  @override
  String get threedfpInStock => 'skladem';

  @override
  String get threedfpOutOfStock => 'není skladem';

  @override
  String get threedfpLinkSaveFailed =>
      'Cívka byla uložena, ale její propojení s 3D Filament Profiles nikoli.';

  @override
  String get threedfpErrorDisconnected =>
      '3D Filament Profiles již nepřijímá připojení. Připojte službu znovu v Nastavení.';

  @override
  String get threedfpErrorNoAccess =>
      'Váš tarif 3D Filament Profiles tuto funkci nezahrnuje.';

  @override
  String get threedfpErrorRateLimited =>
      'Dosažen limit požadavků 3D Filament Profiles. Zkuste to později.';

  @override
  String get threedfpErrorBadQuery =>
      'Zadejte čárový kód, ID filamentu nebo odkaz na filament.';

  @override
  String get threedfpErrorFailed => '3D Filament Profiles není dostupné.';

  @override
  String get serverSettingsThreedfpSubtitle =>
      'Vyhledávání filamentů podle čárového kódu a ceny obchodů';

  @override
  String get threedfpConnect => 'Připojit';

  @override
  String get threedfpConnectHint =>
      'Pro vyhledávání cívek připojte službu v nastavení serveru';

  @override
  String get threedfpFill => 'Vyplnit podle čárového kódu, ID nebo odkazu';

  @override
  String get threedfpScan => 'Naskenovat čárový kód';

  @override
  String get threedfpScanHint =>
      'Namiřte kameru na čárový kód na krabici nebo cívce';

  @override
  String threedfpShops(int count) {
    return 'Obchody: $count';
  }

  @override
  String get threedfpSearchAnother => 'Hledat jiný';

  @override
  String get threedfpTitle => '3D Filament Profiles';

  @override
  String get threedfpLinkReadFailed =>
      'Propojení této cívky se nepodařilo načíst. Klepnutím to zkuste znovu.';

  @override
  String get cameraNoPermission => 'Nemáte oprávnění sledovat kamery';

  @override
  String get cameraOwnPrintOnly =>
      'Kameru můžete sledovat jen během tisku úlohy, kterou jste sem sami zařadili';

  @override
  String get groupCameraViewOwnHint =>
      'Pouze během tisku úlohy, kterou sami zařadili do fronty.';

  @override
  String get queueSettingsInventoryColoursTitle => 'Zobrazovat barvy ze skladu';

  @override
  String get queueSettingsInventoryColoursDesc =>
      'U úloh pro libovolnou tiskárnu modelu nabídne i barvy ze skladu, které nejsou vložené v žádné tiskárně, včetně jejich zásob.';

  @override
  String get queueOverrideGroupLoaded => 'Právě vložené';

  @override
  String get queueOverrideGroupInventory => 'Ve skladu, nevložené';

  @override
  String get queueOverrideGroupSaved => 'Uložené s touto úlohou';

  @override
  String queueStockSpools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cívek',
      few: '$count cívky',
      one: '1 cívka',
    );
    return '$_temp0';
  }

  @override
  String get queueStockNone => 've skladu nic nezbývá';

  @override
  String get queueStockNoneWarning => 'Tento filament už ve skladu není.';

  @override
  String get queueStockNoneWaits => 'Úloha počká, dokud nebude vložen.';

  @override
  String queueStockShortWarning(int required, int remaining) {
    return 'Tato úloha potřebuje $required g tohoto filamentu; ve skladu je $remaining g.';
  }

  @override
  String get notifEvtFilamentWait => 'Úloha čeká na filament';

  @override
  String get notifEvtFilamentWaitDesc =>
      'Úloha ve frontě potřebuje vložit nebo koupit filament';

  @override
  String get notifFilamentWaitWhen => 'Upozornění na filament';

  @override
  String get notifFilamentWaitAlways => 'Vždy';

  @override
  String get notifFilamentWaitNoStock => 'Žádný skladem';

  @override
  String get notifFilamentWaitNeedsSetting =>
      'Odesílá se jen při zapnuté volbě „Zobrazovat barvy ze skladu“.';

  @override
  String get notifFilamentOutOfStockTitle => 'Filament není skladem';

  @override
  String notifFilamentWaitLoadBody(
    String jobs,
    String printer,
    String filament,
  ) {
    return '$jobs ($printer): vložte $filament';
  }

  @override
  String notifFilamentWaitNoStockBody(
    String jobs,
    String printer,
    String filament,
  ) {
    return '$jobs ($printer): čekání na $filament';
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
    return 'Vaše skupina nesmí používat $filament';
  }

  @override
  String filamentBlockedFile(String filaments) {
    return 'Tento soubor používá filament, se kterým vaše skupina nesmí tisknout: $filaments';
  }

  @override
  String get mappingStatusBlocked => 'Blokováno';

  @override
  String get groupFilamentsTitle => 'Přístup k filamentům';

  @override
  String get groupFilamentsAdmins =>
      'Správci mohou vždy používat všechny filamenty.';

  @override
  String get groupFilamentsLimit => 'Omezit filamenty';

  @override
  String get groupFilamentsOpen =>
      'Bez omezení: členové mohou tisknout s libovolným filamentem.';

  @override
  String get groupFilamentsBlockMode => 'Blokovat tyto filamenty';

  @override
  String get groupFilamentsAllowMode => 'Povolit pouze tyto filamenty';

  @override
  String get groupFilamentsMaterial => 'Typ materiálu';

  @override
  String get groupFilamentsId => 'ID filamentu';

  @override
  String get groupFilamentsValue => 'Hodnota pravidla';

  @override
  String get groupFilamentsMaterialExample => 'např. PETG';

  @override
  String get groupFilamentsIdExample => 'např. GFG03';

  @override
  String get groupFilamentsAddRule => 'Přidat pravidlo';

  @override
  String groupFilamentsRemoveRule(String value) {
    return 'Odstranit $value';
  }

  @override
  String get groupFilamentsNoRules => 'Zatím žádná pravidla.';

  @override
  String get groupFilamentsEmptyAllow =>
      'Seznam povolených filamentů bez pravidel blokuje všechny filamenty.';

  @override
  String get groupFilamentsHint =>
      'Typ materiálu se porovnává podle názvu (PETG neodpovídá PETG-CF). PA-CF, PA12-CF a PAHT-CF se počítají jako jeden materiál stejně jako v tiskárně. ID filamentu je ID předvolby sliceru, např. GFG03 pro Bambu PETG Matte. Člen smí použít filament, pokud ho povoluje kterákoli z jeho omezených skupin.';

  @override
  String get groupFilamentsSummaryOpen => 'Bez omezení';

  @override
  String groupFilamentsSummaryBlock(String values) {
    return 'Blokuje: $values';
  }

  @override
  String groupFilamentsSummaryAllow(String values) {
    return 'Pouze: $values';
  }

  @override
  String get groupFilamentsDone => 'Hotovo';

  @override
  String get nozzleFlowTpuHigh => 'TPU s vysokým průtokem';

  @override
  String get nozzleFlowTpu285 => 'TPU 2,85 mm';

  @override
  String get nozzleFlowE3dHigh => 'E3D s vysokým průtokem';

  @override
  String get serverLabelPrinterSubtitle =>
      'Brother QL v síti serveru pro všechny';

  @override
  String get serverLabelPrinterType => 'Typ tiskárny';

  @override
  String get serverLabelPrinterOff => 'Vypnuto';

  @override
  String get serverLabelPrinterBrotherQl => 'Brother QL (síťová)';

  @override
  String get serverLabelPrinterAddress => 'Adresa';

  @override
  String get serverLabelPrinterModel => 'Model tiskárny';

  @override
  String get serverLabelPrinterTape => 'Vložená páska';

  @override
  String get serverLabelPrinterTest => 'Zkušební tisk';

  @override
  String get serverLabelPrinterTestSent => 'Zkušební štítek odeslán.';

  @override
  String serverLabelPrinterTestAnswered(int width, String media) {
    return 'Zkušební štítek odeslán. Tiskárna odpověděla: páska $width mm $media';
  }

  @override
  String serverLabelPrinterTestErrors(String errors) {
    return 'Tiskárna hlásí: $errors';
  }

  @override
  String get serverLabelPrinterSaved => 'Tiskárna štítků uložena';

  @override
  String get labelRollTemplate => 'Role (páska tiskárny štítků)';

  @override
  String get labelRollTemplateHint =>
      'Souvislá páska odstřižená na zvolenou délku.';

  @override
  String get labelRollMedia => 'Velikost média';

  @override
  String get labelRollLength => 'Délka (mm)';

  @override
  String labelRollLengthInvalid(int min, int max) {
    return 'Zadejte délku od $min do $max mm.';
  }

  @override
  String get labelSendServerPrinter => 'Tiskárna serveru';

  @override
  String get labelServerPrintNote =>
      'Vytiskne se černobíle na tiskárně štítků.';

  @override
  String labelServerPrintWrongTape(String media) {
    return 'Tiskárna štítků obsahuje pásku $media.';
  }

  @override
  String labelServerPrintTooMany(int max) {
    return 'Nejvýše $max štítků najednou. Vyberte méně cívek.';
  }

  @override
  String labelServerPrintTooLong(int total, int max) {
    return 'Délka pásky $total mm překračuje limit $max mm na jeden tisk. Vyberte méně štítků nebo kratší štítky.';
  }

  @override
  String labelJobPrinting(int count) {
    return 'Tisk štítků: $count…';
  }

  @override
  String labelJobPrinted(int count) {
    return 'Vytištěné štítky: $count';
  }

  @override
  String labelJobError(String reason) {
    return 'Tisk se nepodařil: $reason';
  }

  @override
  String get labelJobFailed => 'Štítky nebyly vytištěny.';

  @override
  String get labelJobUnknown =>
      'Server již tento tisk nezná. Zkontrolujte, zda se štítky vytiskly.';

  @override
  String get labelJobTimedOut =>
      'Tisk stále běží po 30 minutách. Zkontrolujte tiskárnu štítků.';

  @override
  String get labelJobUnreachable =>
      'Server přestal odpovídat. Zkontrolujte, zda se štítky vytiskly.';

  @override
  String get spoolPrintLabelAfterSave => 'Vytisknout štítek po uložení';

  @override
  String get spoolPrintLabelAfterSaveHint => 'Na tiskárně štítků serveru';

  @override
  String spoolLabelPrintFailed(String reason) {
    return 'Cívka uložena, ale štítek se nevytiskl: $reason';
  }

  @override
  String spoolLabelPrintPartial(int printed, int total, String reason) {
    return 'Cívky uloženy, ale tisk se zastavil po $printed z $total štítků: $reason';
  }

  @override
  String get projectLabelAction => 'Vytisknout štítek';

  @override
  String get projectLabelTitle => 'Štítek projektu';

  @override
  String get projectLabelQuantity => 'Počet kusů v sáčku';

  @override
  String get projectLabelQuantityHint => 'Pro vynechání počtu ponechte prázdné';

  @override
  String projectLabelQuantityInvalid(int max) {
    return 'Zadejte celé číslo od 1 do $max.';
  }

  @override
  String get projectLabelNote => 'Poznámka';

  @override
  String get projectLabelCopies => 'Počet štítků';

  @override
  String get projectLabelPrint => 'Vytisknout na tiskárně serveru';

  @override
  String get labelServerPrintRollOnly =>
      'Tiskárna serveru přijímá pouze formát role.';

  @override
  String labelServerPrintTooLongFixed(int total, int max) {
    return 'Délka štítků $total mm překračuje limit $max mm na jeden tisk. Vyberte jich méně.';
  }

  @override
  String spoolLabelsPrintFailed(String reason) {
    return 'Cívky uloženy, ale štítky se nevytiskly: $reason';
  }

  @override
  String get newsTitle => 'DoYouHost news';

  @override
  String get newsDesc =>
      'Zprávy o aplikaci načítané z news.doyouhost.dev. Vypnuto: aplikace tento server nekontaktuje.';

  @override
  String get newsTurnOff => 'Vypnout DoYouHost news';

  @override
  String get newsOffNote => 'DoYouHost news je vypnuto.';

  @override
  String get newsTurnOn => 'Zapnout';

  @override
  String get newsLoadFailed => 'Příspěvek se nepodařilo načíst';

  @override
  String get newsVideoFailed => 'Video se nepodařilo stáhnout';

  @override
  String newsDownloading(String received, String total) {
    return '$received z $total';
  }

  @override
  String get newsPostGone => 'Tento příspěvek již není dostupný.';

  @override
  String get usageSectionTitle => 'Statistiky používání';

  @override
  String get usageSwitchTitle => 'Anonymní statistiky používání';

  @override
  String get usageSwitchDesc =>
      'Jednou denně: používané obrazovky a tlačítka. Bez názvů tiskáren, souborů a hesel. Vypnuto: nic se neodesílá.';

  @override
  String get usageDetailsTitle => 'Co se odesílá';

  @override
  String get usageDetailsSubtitle => 'Seznam a příklad';

  @override
  String get usagePromptTitle => 'Pomoci zlepšit aplikaci?';

  @override
  String get usagePromptBody =>
      'Jednou denně odešleme anonymní záznam používaných obrazovek a tlačítek. Bez názvů tiskáren, souborů a hesel.';

  @override
  String get usagePromptDetails => 'Co přesně se odesílá';

  @override
  String get usagePromptAllow => 'Souhlasím';

  @override
  String get usagePromptDecline => 'Ne, děkuji';

  @override
  String get usageSentHeader => 'Odesílá se';

  @override
  String get usageSentScreens => 'Otevřené obrazovky';

  @override
  String get usageSentScreensEx => 'např. Fronta';

  @override
  String get usageSentTaps => 'Stisknutá tlačítka';

  @override
  String get usageSentTapsEx => 'např. Přidat do fronty';

  @override
  String get usageSentWrites => 'Zápisy přijaté serverem';

  @override
  String get usageSentWritesEx => 'např. Spustit tisk';

  @override
  String get usageSentSystem => 'Verze aplikace a Androidu, jazyk';

  @override
  String get usageSentNote =>
      'Nejvýše jednou denně, bez počtu použití a časových údajů.';

  @override
  String get usageExampleHeader => 'Příklad: jeden den';

  @override
  String get usageNotSentHeader => 'Neodesílá se';

  @override
  String get usageNotSentNames => 'Názvy tiskáren, souborů a filamentů';

  @override
  String get usageNotSentSecrets => 'Adresa serveru, hesla a klíče';

  @override
  String get usageNotSentDevice => 'Model telefonu';

  @override
  String get usageSentServer => 'Verze vašeho serveru bambuddy, pouze čísla';

  @override
  String get usageServerNote =>
      'Počítáno pomocí otevřeného softwaru Aptabase na vlastním serveru vývojáře.';

  @override
  String get addPrinterType => 'Typ tiskárny';

  @override
  String get addPrinterHost => 'Název hostitele nebo IP adresa';

  @override
  String get addPrinterPrinterUuid => 'UUID tiskárny';

  @override
  String get addPrinterOctoprintUrl => 'URL OctoPrintu';

  @override
  String get addPrinterApiUrl => 'URL rozhraní API (volitelné)';

  @override
  String get addPrinterApiUrlHelp => 'Jen pro jiný port nebo reverzní proxy.';

  @override
  String get addPrinterTokenOptional => 'Token API (volitelný)';

  @override
  String get addPrinterApiKey => 'Klíč API';

  @override
  String get addPrinterPassword => 'Heslo nebo klíč API';

  @override
  String get addPrinterAccessToken => 'Přístupový token';

  @override
  String get addPrinterUsername => 'Uživatelské jméno';

  @override
  String get addPrinterUsernameHelp => 'Prázdné pole znamená maker.';

  @override
  String get addPrinterRevealSecret => 'Zobrazit klíč nebo token';

  @override
  String get addPrinterHideSecret => 'Skrýt klíč nebo token';

  @override
  String get addPrinterConnectionNoteHttp =>
      'Server před uložením ověří spojení. Při chybné adrese nebo klíči zobrazí chybu a nic nevytvoří.';

  @override
  String get addPrinterErrConnectionHttp =>
      'Nepodařilo se připojit k tiskárně. Zkontrolujte adresu a klíč nebo token.';

  @override
  String get addPrinterErrOctoprintKey =>
      'OctoPrint klíč API nepřijal. Zkopírujte uživatelský nebo aplikační klíč z jeho nastavení.';

  @override
  String addPrinterErrOctoprintPermissions(String permissions) {
    return 'Klíči OctoPrintu chybí oprávnění: $permissions.';
  }

  @override
  String get editPrinterPowerWatts => 'Příkon při tisku (W)';

  @override
  String get editPrinterPowerWattsHelp =>
      'Průměrný odběr pro odhad energie. Bez odhadu ponechte prázdné.';

  @override
  String get editPrinterPowerWattsInvalid => 'Zadejte číslo od 0 do 10000';

  @override
  String get controllerMoveUnsupported =>
      'Firmware této tiskárny nepřijímá příkazy pohybu.';

  @override
  String get controllerNoTargetControl =>
      'Firmware této tiskárny tady nepřijímá cílovou hodnotu.';

  @override
  String get cameraNotSetUp => 'Pro tuto tiskárnu není nastavená kamera';

  @override
  String get pfmUpload => 'Nahrát soubor';

  @override
  String get pfmUploading => 'Nahrávání…';

  @override
  String get pfmUploadUnsupported =>
      'Do tiskárny lze posílat jen soubory G-code, BGCode a 3MF';

  @override
  String pfmUploaded(String name) {
    return 'Soubor $name nahrán';
  }

  @override
  String get pfmUploadExistsTitle => 'Už je v tiskárně';

  @override
  String pfmUploadExistsBody(String name) {
    return '$name už v této složce je.';
  }

  @override
  String get pfmKeepBoth => 'Ponechat oba';

  @override
  String get pfmReplace => 'Nahradit';

  @override
  String get pfmKeepBothDesc => 'Uloží nový soubor jako očíslovanou kopii.';

  @override
  String get pfmReplaceDesc => 'Přepíše soubor v tiskárně.';

  @override
  String get pfmPrint => 'Tisknout';

  @override
  String get pfmPrintConfirmTitle => 'Spustit tisk?';

  @override
  String pfmPrintConfirmBody(String file, String printer) {
    return 'Vytisknout $file na tiskárně $printer hned? Tisk začne po potvrzení.';
  }

  @override
  String pfmPrintStarted(String file) {
    return 'Tiskne se $file';
  }

  @override
  String get demoServerBody => 'Který server používáte?';

  @override
  String get demoBambuddyDesc => 'Tiskárny Bambu Lab';

  @override
  String get demoPrintbuddyDesc => 'Také Klipper a OctoPrint';

  @override
  String editPrinterAbrasiveWearCost(String currency) {
    return 'Náklady na abrazivní opotřebení za hodinu tisku ($currency)';
  }

  @override
  String get editPrinterAbrasiveWearCostHelp =>
      'Pro filamenty s uhlíkovým nebo skleněným vláknem (CF, GF): účtuje se z jejich podílu na tisku. Prázdné pole použije běžnou sazbu.';

  @override
  String queueTimeUpTo(String duration) {
    return 'až $duration';
  }

  @override
  String get queueSortPosition => 'Pořadí';

  @override
  String get queueSortSchedule => 'Plán';

  @override
  String get queueSortPrintTime => 'Doba tisku';

  @override
  String get queueSortShortestFirst =>
      'Je zapnuto „Nejkratší úloha první“, pořadí proto určuje server.';

  @override
  String get queueTimesTitle => 'Doba tisku podle modelu tiskárny';

  @override
  String get ctrlDryDryerSlots => 'Sloty sušičky';

  @override
  String get ctrlDrySlotNotLoaded => 'nezavedená';

  @override
  String get ctrlDrySlotBypass => 'bypass';

  @override
  String ctrlDryAgoDays(int count) {
    return 'před $count d';
  }

  @override
  String ctrlDryAgoHours(int count) {
    return 'před $count h';
  }

  @override
  String get ctrlDryPlanLoading => 'Načítám doporučená nastavení…';

  @override
  String get ctrlDryPlanFailed =>
      'Doporučená nastavení se nepodařilo načíst, zobrazuji předvolbu materiálu';

  @override
  String get ctrlDryPlanNoSettings =>
      'Žádná cívka v sušičce nemá nastavení sušení, zobrazuji předvolbu materiálu';

  @override
  String ctrlDryOverLimit(int count, int temp, String slots) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$temp °C je nad limitem slotů $slots',
      many: '$temp °C je nad limitem slotů $slots',
      few: '$temp °C je nad limitem slotů $slots',
      one: '$temp °C je nad limitem slotu $slots',
    );
    return '$_temp0';
  }

  @override
  String ctrlDryWantsTemp(String spool, int temp) {
    return '$spool potřebuje $temp °C a vyschne jen částečně';
  }

  @override
  String ctrlDryWantsTempSlots(String slots, int temp) {
    return 'Sloty $slots potřebují $temp °C a vyschnou jen částečně';
  }

  @override
  String ctrlDryTimeBy(int count, int hours, String slots) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$hours h určují sloty $slots',
      many: '$hours h určují sloty $slots',
      few: '$hours h určují sloty $slots',
      one: '$hours h určuje slot $slots',
    );
    return '$_temp0';
  }

  @override
  String ctrlDryPullOut(int temp, String spools, int safeTemp) {
    return '$temp °C vyžaduje vytáhnout konec filamentu ($spools) ze vstupu AMS; dokud zůstává zavedený, drží sušička $safeTemp °C.';
  }

  @override
  String ctrlDryPullOutFirst(int temp) {
    return 'Použít $temp °C, vytáhnu ho';
  }

  @override
  String ctrlDryKeepLoaded(int temp) {
    return 'Použít $temp °C, nechat zavedený';
  }

  @override
  String ctrlDryNotFullyDryable(String spool) {
    return 'Tento AMS nedokáže $spool vysušit úplně.';
  }

  @override
  String ctrlDryNoSettingsFor(String spool) {
    return 'Pro $spool nejsou nastavení sušení, nepočítá se do teploty.';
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
  String get ctrlDryStatNow => 'Nyní';

  @override
  String ctrlDryLeft(String time) {
    return 'zbývá $time';
  }

  @override
  String ctrlDryOfTotal(String time) {
    return 'z $time';
  }

  @override
  String get ctrlDryRestart => 'Restartovat';

  @override
  String get ctrlDryRestartNotIdle =>
      'AMS ještě nedokončil zastavení posledního cyklu, nový se proto nespustil. Zkuste to za chvíli.';

  @override
  String ctrlDrySpools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cívek',
      many: '$count cívky',
      few: '$count cívky',
      one: '$count cívka',
    );
    return '$_temp0';
  }

  @override
  String get ctrlDryStopTitle => 'Zastavit sušení?';

  @override
  String ctrlDryStopBody(String ams) {
    return '$ams přestane hřát a cyklus skončí.';
  }

  @override
  String get ctrlDrySlotAssign => 'Otevře slot pro přiřazení cívky';

  @override
  String get ctrlDryDryerSlotsUnknown =>
      'AMS zatím nehlásil, které sloty jeho sušička ohřívá';

  @override
  String get ctrlDryRotate => 'Otáčet cívkami během sušení';

  @override
  String get ctrlDryRotateUnavailable =>
      'Slot v tomto AMS je zavedený do tiskové hlavy, cívky se proto nemohou otáčet. Nejprve filament zatáhněte.';

  @override
  String get externalSlotsTitle => 'Externí sloty';

  @override
  String get externalSlotsEdit => 'Názvy a odkazy externích slotů';

  @override
  String get externalSlotsIntro =>
      'Dejte každému externímu vstupu název a případně odkaz na stránku zařízení, které ho napájí (podavač, sušička). Odkaz se otevírá z listu slotu.';

  @override
  String get externalSlotNameLink => 'Název a odkaz';

  @override
  String get externalSlotName => 'Název';

  @override
  String get externalSlotLink => 'Odkaz (volitelný)';

  @override
  String get externalSlotLinkInvalid =>
      'Zadejte adresu začínající http:// nebo https://.';

  @override
  String get externalSlotSave => 'Uložit';

  @override
  String get externalSlotSaveFailed =>
      'Uložení se nepodařilo. Zkontrolujte odkazy a zkuste to znovu.';

  @override
  String get externalSlotSaveError => 'Uložení se nepodařilo. Zkuste to znovu.';

  @override
  String get externalSlotLoadFailed =>
      'Názvy se nepodařilo načíst. Zkuste to znovu.';

  @override
  String externalSlotOpen(String name) {
    return 'Otevřít $name';
  }

  @override
  String get externalSlotHasLink => 'Má odkaz';

  @override
  String sliceMixedHeading(int count) {
    return 'Míchaný filament · $count';
  }

  @override
  String get sliceMixedHint =>
      'Tiskne se střídáním tenkých vrstev filamentů výše. Není zavedený do slotu.';

  @override
  String sliceMixedSlot(String n) {
    return 'Slot $n';
  }

  @override
  String get sliceMixedTuned => 'Upraveno';

  @override
  String get sliceMixedUnused => 'Není na této desce';

  @override
  String sliceMixedTuneTitle(String n) {
    return 'Upravit slot $n';
  }

  @override
  String sliceMixedShareOf(String name) {
    return 'Podíl: $name';
  }

  @override
  String sliceMixedRemainder(String name, int percent) {
    return '$name: $percent% (zbytek)';
  }

  @override
  String sliceMixedGradientStart(String name) {
    return 'Začátek · $name';
  }

  @override
  String sliceMixedGradientEnd(String name) {
    return 'Konec · $name';
  }

  @override
  String get sliceMixedMinShare => 'Každý filament si ponechá alespoň 1 %.';

  @override
  String get sliceMixedBefore => 'Před';

  @override
  String get sliceMixedAfter => 'Nový';

  @override
  String get sliceMixedReset => 'Obnovit';

  @override
  String get sliceMixedSave => 'Uložit';

  @override
  String get sliceMixedTune => 'Upravit';

  @override
  String get sliceMixedSublayerOff =>
      'Barevné přechody se tisknou jako střídavé vrstvy 50/50, když jsou podvrstvy míchaných barev vypnuté.';

  @override
  String get sliceMixedTurnOn => 'Zapnout';

  @override
  String get sliceMixedVariableLayer =>
      'Podvrstva míchaných barev je zapnutá. S proměnnou výškou vrstvy může zhoršit kvalitu tisku.';

  @override
  String get sliceMixedOrca =>
      'OrcaSlicer neumí slicovat míchané filamenty. Přepněte slicer na Bambu Studio v nastavení, abyste tento projekt nařezali.';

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
    return 'Nastavení filamentu: $slot';
  }

  @override
  String sliceFilamentSettingsTitle(String slot) {
    return '$slot: nastavení';
  }

  @override
  String get sliceFilamentSettingsHint =>
      'Jen pro toto slicování. Prázdná pole si ponechají hodnotu z profilu.';

  @override
  String sliceFilamentSettingsUseFile(int count) {
    return 'Použít nastavení filamentu ze souboru ($count)';
  }

  @override
  String get sliceFilamentSettingsUseFileHint =>
      'Co autor souboru změnil u tohoto filamentu, vyladěno pro tiskárnu, pro kterou soubor vznikl. Zadaná hodnota má přednost.';

  @override
  String sliceFilamentSettingsFileValue(String value) {
    return 'Soubor: $value';
  }

  @override
  String sliceFilamentSettingsUseFileValue(
    String setting,
    String value,
    String slot,
  ) {
    return 'Použít ze souboru: $setting ($value) pro $slot';
  }

  @override
  String get sliceFilamentSettingsFromPreset => 'Z profilu';

  @override
  String get sliceFilamentSettingsNotNumber => 'Zadejte číslo';

  @override
  String get sliceFilamentSettingsNotWhole => 'Zadejte celé číslo';

  @override
  String sliceFilamentSettingsRange(String min, String max) {
    return 'Od $min do $max';
  }

  @override
  String sliceFilamentSettingsRangeAbove(String min, String max) {
    return 'Více než $min, nejvýše $max';
  }

  @override
  String get sliceFilamentSettingsReset => 'Obnovit';

  @override
  String sliceFilamentSettingsResetField(String setting) {
    return 'Obnovit: $setting';
  }

  @override
  String get sliceFilamentSettingsSave => 'Uložit';

  @override
  String get sliceFilamentSettingNozzleTemperature => 'Teplota trysky';

  @override
  String get sliceFilamentSettingNozzleTemperatureFirstLayer =>
      'Teplota trysky, první vrstva';

  @override
  String get sliceFilamentSettingFlowRatio => 'Poměr průtoku';

  @override
  String get sliceFilamentSettingRetractionLength => 'Délka retrakce';

  @override
  String get sliceFilamentSettingMaxVolumetricSpeed =>
      'Maximální objemová rychlost';

  @override
  String get certProblemTitle => 'Problém s certifikátem';

  @override
  String get certCauseWrongAddress => 'Certifikát je pro jinou adresu';

  @override
  String get certCauseExpired => 'Certifikát vypršel';

  @override
  String get certCauseNotYetValid => 'Certifikát ještě neplatí';

  @override
  String get certCauseIncompleteChain =>
      'Server neposílá celý řetězec certifikátů';

  @override
  String get certCauseUnknownIssuer => 'Tento telefon nedůvěřuje vydavateli';

  @override
  String certHintWrongAddress(String name, String host) {
    return 'Server poslal certifikát vydaný pro $name. Připojili jste se k $host. Použijte místo toho tento název.';
  }

  @override
  String get certHintWrongAddressNoName =>
      'Certifikát byl vydán pro jiný název, než ke kterému jste se připojili. Použijte název z certifikátu.';

  @override
  String get certHintIncompleteChain =>
      'Server posílá jen vlastní certifikát. Měl by poslat celý řetězec: použijte fullchain.pem místo cert.pem.';

  @override
  String get certHintUnknownIssuer =>
      'Pokud jde o vaši vlastní certifikační autoritu, importujte její certifikát. Stejně může selhat i veřejná autorita, když server vynechá zprostředkující certifikát.';

  @override
  String certHintExpired(String date) {
    return 'Vypršel $date. Zkontrolujte server a hodiny v tomto telefonu.';
  }

  @override
  String certHintNotYetValid(String date) {
    return 'Začne platit $date. Zkontrolujte hodiny v tomto telefonu.';
  }

  @override
  String get certHintOther =>
      'Telefon certifikát nedokázal ověřit. Porovnejte ho s tím, který očekáváte.';

  @override
  String get certSheetSent => 'Co server poslal';

  @override
  String get certIssuedTo => 'Vydán pro';

  @override
  String get certIssuedBy => 'Vydal';

  @override
  String get certValid => 'Platnost';

  @override
  String get certFingerprint => 'Otisk (SHA-256)';

  @override
  String get certCopyFingerprint => 'Kopírovat otisk';

  @override
  String get certFingerprintCopied => 'Otisk zkopírován';

  @override
  String get certViewNote =>
      'Prohlédnutí certifikátu neznamená, že mu důvěřujete.';

  @override
  String get certUnavailable => 'Certifikát se nepodařilo načíst ze serveru.';

  @override
  String get certHintClock => 'Zkontrolujte server a hodiny v tomto telefonu.';

  @override
  String get queueSettingsWakeTitle => 'Zapnout tiskárnu čekající na podložku';

  @override
  String get queueSettingsWakeDesc =>
      'Pro úlohu zařazenou na jednu tiskárnu. Vypnuto: vypnutá tiskárna zůstane vypnutá, dokud není potvrzena podložka. Zapnuto: zapne se i tak, například ke kontrole podložky kamerou.';

  @override
  String get archiveSettingsTitle => 'Archiv';

  @override
  String get serverSettingsArchiveSubtitle => 'Časosběry na tiskárně';

  @override
  String get archiveDeleteTimelapseTitle => 'Mazat časosběry z tiskárny';

  @override
  String get archiveDeleteTimelapseDesc =>
      'Časosběr se z úložiště tiskárny odstraní, jakmile je v archivu a ověří se jeho velikost. Vypnuto nechá videa na tiskárně.';

  @override
  String get sliceOnePerPlate => 'Jeden soubor na podložku';

  @override
  String get sliceOnePerPlateHint =>
      'Každá podložka jako vlastní očíslovaný soubor.';

  @override
  String get sliceAllPlatesSeparateHint =>
      'Filamenty pokrývají všechny sloty projektu.';

  @override
  String sliceAllPlatesSeparate(int count) {
    return 'Slicovat podložky do samostatných souborů ($count)';
  }

  @override
  String sliceDoneFiles(int count) {
    return 'Uložené soubory: $count';
  }

  @override
  String get queueEditAlsoPrintOn => 'Tisknout také na';

  @override
  String sliceObjectCount(int count) {
    return 'Úpravy: $count';
  }

  @override
  String get sliceObjectNoSource =>
      'Pro tento archiv není uložen žádný zdrojový soubor před slicováním. Ovládání geometrie není k dispozici.';

  @override
  String sliceObjectFallback(int index) {
    return 'Objekt $index';
  }

  @override
  String get sliceObjectsEmpty =>
      'V tomto souboru nebyly nalezeny žádné objekty, které lze otáčet.';

  @override
  String sliceObjectRotationAxis(String axis) {
    return 'Otáčení kolem osy $axis ve stupních';
  }

  @override
  String sliceObjectRotateMinus(String axis, int degrees) {
    return 'Otočit kolem osy $axis o −$degrees stupňů';
  }

  @override
  String sliceObjectRotatePlus(String axis, int degrees) {
    return 'Otočit kolem osy $axis o +$degrees stupňů';
  }

  @override
  String sliceObjectPositionAxis(String axis) {
    return 'Poloha $axis (mm)';
  }

  @override
  String get sliceObjectReset => 'Resetovat objekt';

  @override
  String get sliceObjectResetAll => 'Vrátit všechny změny zpět';

  @override
  String get sliceObjectRotate => 'Otočit';

  @override
  String get sliceObjectMove => 'Přesunout';

  @override
  String get sliceObjectDegreesHint =>
      'Otáčení používá souřadnice tiskárny v pořadí X, Y a poté Z. Posuny polohy jsou v milimetrech vzhledem ke zdrojovému souboru.';

  @override
  String get sliceObjectOrientLocked =>
      'Automatická orientace řídí otáčení během náhledu a slicování. Ruční úpravy otáčení jsou dočasně ignorovány.';

  @override
  String get sliceObjectArrangeLocked =>
      'Automatické rozmístění řídí polohu objektů během náhledu a slicování. Ruční přesuny jsou dočasně ignorovány.';

  @override
  String get sliceObjects => 'Otočit a přesunout objekty';

  @override
  String get sliceObjectsDone => 'Hotovo';

  @override
  String get sliceModelError => 'Model se nepodařilo načíst';

  @override
  String sliceModelHttpError(int status) {
    return 'Server nevydal soubor modelu ($status).';
  }

  @override
  String get labelGroupPrinter => 'Tiskárna štítků';

  @override
  String get labelGroupSheet => 'Arch samolepek, běžná tiskárna';

  @override
  String get labelGroupAms => 'Držák AMS';

  @override
  String get labelMoreOptions => 'Další možnosti';

  @override
  String get labelServerPrinterSetUp => 'Nastavit tiskárnu serveru';

  @override
  String get inventoryLabelsDymo99012 => 'DYMO 99012 / 99013 (89 × 36 mm)';

  @override
  String get inventoryLabelsDymo11352 => 'DYMO 11352 (54 × 25 mm)';

  @override
  String get inventoryLabelsDymoHint =>
      'Jeden na stránku; tiskněte přes ovladač DYMO.';

  @override
  String get labelSheetPage4x6 => '4 × 6 palce';

  @override
  String stepLower(String step) {
    return 'Snížit o $step';
  }

  @override
  String stepRaise(String step) {
    return 'Zvýšit o $step';
  }

  @override
  String stepDecrease(String step) {
    return 'Zmenšit o $step';
  }

  @override
  String stepIncrease(String step) {
    return 'Zvětšit o $step';
  }

  @override
  String get dryTempLess => 'Teplota: snížit o 1°C';

  @override
  String get dryTempMore => 'Teplota: zvýšit o 1°C';

  @override
  String get dryTimeLess => 'Čas: zkrátit o hodinu';

  @override
  String get dryTimeMore => 'Čas: prodloužit o hodinu';

  @override
  String get colorNameTeal => 'Modrozelená';

  @override
  String get colorWheelHint =>
      'Barevné kolo. Barvu můžete zadat i jako HEX kód';

  @override
  String pickerIconName(String icon) {
    String _temp0 = intl.Intl.selectLogic(icon, {
      'droplet': 'Kapka',
      'flame': 'Plamen',
      'ruler': 'Pravítko',
      'sparkles': 'Jiskry',
      'square': 'Čtverec',
      'cable': 'Kabel',
      'wrench': 'Klíč',
      'calendar': 'Kalendář',
      'timer': 'Časovač',
      'cog': 'Ozubené kolo',
      'fan': 'Ventilátor',
      'zap': 'Blesk',
      'wind': 'Vítr',
      'thermometer': 'Teploměr',
      'layers': 'Vrstvy',
      'box': 'Krabice',
      'target': 'Terč',
      'refreshcw': 'Obnovení',
      'settings': 'Nastavení',
      'filter': 'Filtr',
      'circledot': 'Tečka v kruhu',
      'globe': 'Glóbus',
      'link': 'Odkaz',
      'externallink': 'Externí odkaz',
      'book': 'Kniha',
      'filetext': 'Dokument',
      'home': 'Dům',
      'star': 'Hvězda',
      'heart': 'Srdce',
      'bookmark': 'Záložka',
      'shoppingcart': 'Nákupní košík',
      'music': 'Nota',
      'video': 'Video',
      'image': 'Obrázek',
      'camera': 'Fotoaparát',
      'map': 'Mapa',
      'compass': 'Kompas',
      'coffee': 'Káva',
      'gift': 'Dárek',
      'cloud': 'Mrak',
      'database': 'Databáze',
      'folder': 'Složka',
      'mail': 'Obálka',
      'phone': 'Telefon',
      'user': 'Osoba',
      'users': 'Osoby',
      'server': 'Server',
      'terminal': 'Terminál',
      'code': 'Kód',
      'other': 'Ikona',
    });
    return '$_temp0';
  }

  @override
  String get sliceCopies => 'Kopie podložky';

  @override
  String get sliceCopiesHint =>
      'Slicer je rozmístí na jednu podložku. Selže, pokud se nevejdou.';

  @override
  String get sliceObjectCopiesLocked =>
      'Kopie rozmisťuje slicer, ruční posun se ignoruje.';

  @override
  String get airPurifier => 'Čistička vzduchu';

  @override
  String get airPurifierFan => 'Ventilátor';

  @override
  String airPurifierFanRpm(String rpm) {
    return '$rpm ot/min';
  }

  @override
  String get airPurifierFilterUsed => 'Opotřebení filtru';

  @override
  String get airPurifierModeMax => 'Max.';

  @override
  String get airPurifierModeStandard => 'Standardní';

  @override
  String get airPurifierModeSilent => 'Tichý';

  @override
  String get airPurifierModeOff => 'Vypnuto';

  @override
  String get spoolbuddyTitle => 'SpoolBuddy';

  @override
  String get serverSettingsSpoolbuddySubtitle =>
      'Hmotnost, od které začne skenování';

  @override
  String get scanStartWeight => 'Skenovat od';

  @override
  String get scanStartWeightDesc =>
      'Lehčí věci, např. kryt proti prachu, se ignorují.';

  @override
  String get scanStartWeightFailed => 'Hmotnost se nepodařilo uložit';

  @override
  String get scanStartWeightLess => 'Nižší hmotnost';

  @override
  String get scanStartWeightMore => 'Vyšší hmotnost';

  @override
  String get spoolbuddyNone => 'Žádný SpoolBuddy s tímto nastavením';

  @override
  String get liveviewChamber => 'Komora';

  @override
  String liveviewNow(String camera) {
    return 'Živý náhled: $camera';
  }

  @override
  String liveviewSwitching(String camera) {
    return 'Přepínání na: $camera…';
  }

  @override
  String liveviewSwitched(String camera) {
    return 'Živý náhled: $camera. Přepnuly se i Bambu Studio a Handy.';
  }

  @override
  String get liveviewNotConfirmed =>
      'Tiskárna přepnutí nepotvrdila. Možná je zaneprázdněná.';

  @override
  String liveviewChangedElsewhere(String camera) {
    return 'Živý náhled byl přepnut jinde: $camera';
  }

  @override
  String get editPrinterDetectionCamera => 'Kamera pro detekci chyb';

  @override
  String get editPrinterDetectionCameraHelp =>
      'Detekce funguje, když je tato kamera v živém náhledu.';

  @override
  String get editPrinterDetectionAtStart => 'Zapínat ji při tisku';

  @override
  String get editPrinterDetectionAtStartHelp =>
      'Přepnou se i Bambu Studio a Handy.';

  @override
  String get aiDetectionPaused => 'Detekce pozastavena';

  @override
  String aiDetectionPausedWhy(String wanted, String live) {
    return 'Detekce selhání sleduje kameru $wanted, ale živě běží $live.';
  }

  @override
  String aiDetectionSwitchBack(String camera) {
    return 'Přepnout na: $camera';
  }

  @override
  String aiDetectionReadLive(String camera) {
    return 'Detekovat přes: $camera';
  }

  @override
  String get aiDetectionReadLiveHelp => 'Živý náhled se nezmění.';

  @override
  String get plateCheckTitle => 'Kontrola podložky';

  @override
  String get plateCheckSwitch => 'Kontrolovat před tiskem';

  @override
  String get plateCheckSwitchHint =>
      'Když na podložce něco leží, server tisk pozastaví.';

  @override
  String get plateCheckEmpty => 'Podložka vypadá prázdná';

  @override
  String get plateCheckNotEmpty => 'Na podložce něco leží';

  @override
  String plateCheckDifference(String difference) {
    return 'Rozdíl: $difference';
  }

  @override
  String plateCheckConfidence(String confidence) {
    return 'Jistota: $confidence';
  }

  @override
  String get plateCheckNow => 'Zkontrolovat';

  @override
  String get plateCheckRunning => 'Kontroluje se podložka';

  @override
  String get plateCheckEditArea => 'Změnit oblast';

  @override
  String plateCheckPhotos(int count, int max) {
    return 'Fotky prázdné podložky ($count z $max)';
  }

  @override
  String get plateCheckUnnamed => 'Bez názvu';

  @override
  String get plateCheckAddPhoto => 'Přidat fotku';

  @override
  String get plateCheckFirstTitle => 'Vyfoťte prázdnou podložku';

  @override
  String get plateCheckFirstBody =>
      'Sundejte z ní všechno. Server s touto fotkou porovná podložku před každým tiskem.';

  @override
  String plateCheckNoPhotoFrom(String camera) {
    return 'Z této kamery zatím není žádná fotka: $camera';
  }

  @override
  String get plateCheckTakePhoto => 'Vyfotit';

  @override
  String get plateCheckPhotoSaved => 'Fotka uložena';

  @override
  String get plateCheckPhotoFailed => 'Fotku se nepodařilo uložit';

  @override
  String get plateCheckDeleteTitle => 'Smazat tuto fotku?';

  @override
  String get plateCheckDeleteBody =>
      'Server už s ní podložku nebude porovnávat.';

  @override
  String get plateCheckArea => 'Oblast podložky';

  @override
  String get plateCheckAreaHint =>
      'Přetáhněte rámeček nebo jeho rohy tak, aby zahrnoval jen podložku.';

  @override
  String plateCheckAreaLeft(int percent) {
    return 'Zleva: $percent %';
  }

  @override
  String plateCheckAreaTop(int percent) {
    return 'Shora: $percent %';
  }

  @override
  String plateCheckAreaWidth(int percent) {
    return 'Šířka: $percent %';
  }

  @override
  String plateCheckAreaHeight(int percent) {
    return 'Výška: $percent %';
  }

  @override
  String get plateCheckNotRun => 'Podložku se nepodařilo zkontrolovat';

  @override
  String plateCheckFailedBody(String printer, String reason) {
    return '$printer tiskne dál. Důvod: $reason';
  }

  @override
  String get plateCheckNoFrame => 'kamera neposlala obraz';

  @override
  String get plateCheckBadFrame => 'obraz z kamery se nepodařilo přečíst';

  @override
  String get plateCheckAnalysisFailed => 'obraz se nepodařilo vyhodnotit';

  @override
  String get plateCheckNoAnalysis =>
      'na serveru není nainstalovaná analýza obrazu';

  @override
  String get plateCheckNoPhoto => 'chybí fotka prázdné podložky';

  @override
  String get plateCheckNoCameraPhoto => 'z živé kamery zatím není žádná fotka';

  @override
  String get plateCheckError => 'neočekávaná chyba';

  @override
  String get plateCheckListChanged =>
      'Seznam fotek se právě obnovil. Zkuste to znovu.';

  @override
  String widgetUntil(String time) {
    return 'do $time';
  }

  @override
  String widgetStale(String hours) {
    return 'Data stará $hours h';
  }

  @override
  String widgetLastState(String state) {
    return 'Naposledy: $state. Klepnutím obnovíte.';
  }

  @override
  String get widgetSettingsTitle => 'Widget';

  @override
  String get widgetSettingsAuto => 'Ta, která tiskne';

  @override
  String get widgetSettingsPrinter => 'Tiskárna';

  @override
  String get widgetSettingsSave => 'Uložit';

  @override
  String get inventoryGroupSpools => 'Seskupit shodné cívky';

  @override
  String get inventoryStockByColour => 'Zásoby podle barvy';
}
