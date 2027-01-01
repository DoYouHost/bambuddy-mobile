// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Polish (`pl`).
class AppLocalizationsPl extends AppLocalizations {
  AppLocalizationsPl([String locale = 'pl']) : super(locale);

  @override
  String get printersTitle => 'Drukarki';

  @override
  String get changeServer => 'Zmień serwer';

  @override
  String get sessionExpired => 'Sesja wygasła — zaloguj się ponownie';

  @override
  String get signInRequiredTitle => 'Zaloguj się ponownie';

  @override
  String get signInRequiredBody =>
      'Serwer odrzucił zapisane hasło, więc aplikacja przestała je wysyłać — kolejne próby blokują konto. Zaloguj się ponownie, a jeśli hasło zostało zmienione, podaj nowe.';

  @override
  String get signInRequiredAction => 'Zaloguj';

  @override
  String get signInRequiredTwoFactorBody =>
      'Konto wymaga teraz drugiego składnika, a aplikacja nie poda go w tle — więc przestała logować się sama. Zaloguj się ponownie i wpisz kod.';

  @override
  String get signInRequiredMissingBody =>
      'Klucz, którym zaszyfrowano zapisane logowanie, unieważniła aktualizacja zabezpieczeń albo przywrócenie kopii zapasowej. Nic poza tym nie zniknęło.';

  @override
  String get serverUnreachableStale =>
      'Serwer nieosiągalny — dane mogą być nieaktualne';

  @override
  String get wsReconnecting => 'Brak połączenia na żywo — odświeżanie co 5 s';

  @override
  String get connLive => 'Na żywo';

  @override
  String get connLiveTooltip =>
      'Aktualizacje w czasie rzeczywistym przez WebSocket';

  @override
  String get connPolling => 'Odświeżanie';

  @override
  String get connPollingTooltip =>
      'Brak łącza na żywo — odświeżanie co 5 s (REST)';

  @override
  String get connectFailed => 'Nie udało się połączyć z serwerem';

  @override
  String get filePickerFailed => 'Nie udało się otworzyć okna wyboru pliku';

  @override
  String get retry => 'Spróbuj ponownie';

  @override
  String get back => 'Wróć';

  @override
  String get searchPrinters => 'Szukaj drukarek…';

  @override
  String get noPrinters => 'Brak drukarek — dodaj je na serwerze';

  @override
  String noSearchResults(String query) {
    return 'Brak wyników dla „$query”';
  }

  @override
  String get noPrintersMatchFilters => 'Żadna drukarka nie pasuje do filtrów';

  @override
  String get dashboardFilters => 'Filtry i sortowanie';

  @override
  String get filterStatus => 'Status';

  @override
  String get filtersClear => 'Wyczyść';

  @override
  String get hideOffline => 'Ukryj offline';

  @override
  String get statusAll => 'Wszystkie';

  @override
  String get statusPrinting => 'Drukuje';

  @override
  String get statusIdle => 'Bezczynna';

  @override
  String get statusPaused => 'Wstrzymana';

  @override
  String get statusFinished => 'Zakończone';

  @override
  String get statusErrorFilter => 'Błąd';

  @override
  String get statusOfflineFilter => 'Offline';

  @override
  String get addPrinterTitle => 'Dodaj drukarkę';

  @override
  String get addPrinterName => 'Nazwa';

  @override
  String get addPrinterIp => 'Adres IP';

  @override
  String get addPrinterSerial => 'Numer seryjny';

  @override
  String get addPrinterAccessCode => 'Kod dostępu';

  @override
  String get addPrinterRevealAccessCode => 'Pokaż kod dostępu';

  @override
  String get addPrinterHideAccessCode => 'Ukryj kod dostępu';

  @override
  String get addPrinterModel => 'Model';

  @override
  String get addPrinterModelOptional => 'Opcjonalnie';

  @override
  String get addPrinterModelNone => 'Nie ustawiono';

  @override
  String get addPrinterLocation => 'Lokalizacja';

  @override
  String get addPrinterLocationOptional => 'Opcjonalnie';

  @override
  String get printerLocationsManage => 'Zarządzaj lokalizacjami';

  @override
  String get addPrinterSubmit => 'Dodaj drukarkę';

  @override
  String get addPrinterConnectionNote =>
      'Serwer sprawdza połączenie przed zapisaniem, więc błędny adres IP lub kod dostępu zostanie zgłoszony i nic nie zostanie utworzone.';

  @override
  String get addPrinterRequiredField => 'Wymagane';

  @override
  String get addPrinterSuccess => 'Dodano drukarkę';

  @override
  String get addPrinterErrConnection =>
      'Nie udało się połączyć z drukarką. Sprawdź adres IP, numer seryjny i kod dostępu oraz upewnij się, że tryb LAN-only jest włączony.';

  @override
  String get addPrinterErrDuplicate =>
      'Drukarka o tym numerze seryjnym już istnieje';

  @override
  String get addPrinterErrForbidden =>
      'Nie masz uprawnień do dodawania drukarek';

  @override
  String get addPrinterErrGeneric =>
      'Nie udało się dodać drukarki. Spróbuj ponownie.';

  @override
  String get addPrinterAutoArchive =>
      'Automatycznie archiwizuj ukończone wydruki';

  @override
  String get editPrinterTitle => 'Edytuj drukarkę';

  @override
  String get editPrinterSubmit => 'Zapisz zmiany';

  @override
  String get editPrinterSaved => 'Zapisano drukarkę';

  @override
  String get editPrinterSerialLocked => 'Numeru seryjnego nie można zmienić';

  @override
  String get editPrinterAccessCodeKeep => 'Zostaw puste, aby zachować obecny';

  @override
  String get editPrinterMaintenance => 'Tryb konserwacji';

  @override
  String get editPrinterMaintenanceHelp =>
      'Wstrzymuje połączenie, kolejkę i powiadomienia tej drukarki.';

  @override
  String editPrinterWearCost(String currency) {
    return 'Koszt zużycia za godzinę druku ($currency)';
  }

  @override
  String get editPrinterWearCostHelp =>
      'Dolicza się tylko do nowych wydruków. Puste pole wyłącza.';

  @override
  String get editPrinterWearCostInvalid => 'Wpisz liczbę od 0 do 100000';

  @override
  String get editPrinterPreflightWarning =>
      'Część testów połączenia nie przeszła. Drukarka może być widoczna jako offline. Przejrzyj wyniki poniżej, popraw, co się da, albo zapisz mimo to.';

  @override
  String get editPrinterSaveAnyway => 'Zapisz mimo to';

  @override
  String get addPrinterScanTitle => 'Znajdź drukarki w sieci';

  @override
  String get addPrinterSubnet => 'Podsieć do skanowania';

  @override
  String get addPrinterScanButton => 'Skanuj podsieć w poszukiwaniu drukarek';

  @override
  String get addPrinterDiscoverNetwork => 'Wyszukaj drukarki w sieci';

  @override
  String addPrinterScanning(int scanned, int total) {
    return 'Skanowanie… $scanned/$total';
  }

  @override
  String get addPrinterScanningPlain => 'Skanowanie…';

  @override
  String get addPrinterScanNoResults => 'Nie znaleziono drukarek';

  @override
  String get addPrinterScanError =>
      'Skanowanie nie powiodło się. Spróbuj ponownie.';

  @override
  String get addPrinterSubnetCustomOption => 'Własna podsieć…';

  @override
  String get addPrinterSubnetCustomLabel => 'Własna podsieć (CIDR)';

  @override
  String get addPrinterSubnetDockerNote =>
      'Wykryto Docker. Podaj podsieć drukarki w notacji CIDR. Wymaga network_mode: host w docker-compose.yml.';

  @override
  String get addPrinterSubnetCustomNote =>
      'Użyj własnej podsieci, jeśli drukarka jest w innej sieci niż serwer. Porty FTP (990) i MQTT (8883) muszą być osiągalne przez granicę routingu.';

  @override
  String get addPrinterDiagnostic => 'Uruchom diagnostykę';

  @override
  String get addPrinterDiagnosticRunning => 'Trwa diagnostyka…';

  @override
  String get addPrinterDiagnosticError =>
      'Diagnostyka nie powiodła się. Spróbuj ponownie.';

  @override
  String get diagOverallOk => 'Wszystkie testy zaliczone';

  @override
  String get diagOverallWarnings => 'Ukończono z ostrzeżeniami';

  @override
  String get diagOverallProblems => 'Wykryto problemy';

  @override
  String get diagCheckPortMqtt => 'Port MQTT (8883)';

  @override
  String get diagCheckPortFtps => 'Port FTPS (990)';

  @override
  String get diagCheckPortRtsps => 'Port kamery (322)';

  @override
  String get diagCheckNetworkMode => 'Tryb sieci';

  @override
  String get diagCheckSubnet => 'Dostępność podsieci';

  @override
  String get diagCheckMqttAuth => 'Dane logowania MQTT';

  @override
  String get diagCheckDeveloperMode => 'Tryb deweloperski / LAN';

  @override
  String get changeServerQuestion => 'Zmienić serwer?';

  @override
  String get changeServerWarning =>
      'Zapisany profil i poświadczenia zostaną usunięte.';

  @override
  String get cancel => 'Anuluj';

  @override
  String get clear => 'Wyczyść';

  @override
  String get change => 'Zmień';

  @override
  String get noActivePrints => 'Brak aktywnych wydruków';

  @override
  String printingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count drukuje',
      many: '$count drukuje',
      few: '$count drukują',
      one: '$count drukuje',
    );
    return '$_temp0';
  }

  @override
  String get nextAvailableLabel => 'Następna wolna: ';

  @override
  String get tempNozzle => 'Dysza';

  @override
  String get tempBed => 'Stół';

  @override
  String get tempChamber => 'Komora';

  @override
  String tempNozzleNumbered(String n) {
    return 'Dysza $n';
  }

  @override
  String get ctrlFanPart => 'Wentylator chłodzący wydruk';

  @override
  String get ctrlFanAux => 'Wentylator pomocniczy';

  @override
  String get ctrlFanAux2 => 'Lewy wentylator pomocniczy';

  @override
  String get ctrlFanChamber => 'Wentylator komory';

  @override
  String get ctrlFanExhaust => 'Wentylator wyciągowy';

  @override
  String get ctrlFanPartShort => 'Wydruk';

  @override
  String get ctrlFanAuxShort => 'Pomoc.';

  @override
  String get ctrlFanAux2Short => 'Pomoc. L';

  @override
  String get ctrlFanChamberShort => 'Komora';

  @override
  String get ctrlFanExhaustShort => 'Wyciąg';

  @override
  String get ctrlFanPartLabel => 'Chłodzenie wydruku';

  @override
  String get ctrlFanAuxLabel => 'Pomocniczy';

  @override
  String get ctrlFanAux2Label => 'Lewy pomocniczy';

  @override
  String get ctrlFanChamberLabel => 'Komora';

  @override
  String get ctrlFanExhaustLabel => 'Wyciąg';

  @override
  String get ctrlSpeed => 'Prędkość';

  @override
  String get ctrlLight => 'Światło komory';

  @override
  String get ctrlAirduct => 'Nawiew';

  @override
  String get ctrlAirductCooling => 'Chłodzenie';

  @override
  String get ctrlAirductHeating => 'Grzanie';

  @override
  String get ctrlAirductPrintTitle => 'Przełączyć komorę w trakcie druku?';

  @override
  String get ctrlAirductPrintBody =>
      'Zmiana między grzaniem a chłodzeniem w trakcie druku zmienia temperaturę, w której powstaje wydruk, i może go zepsuć.';

  @override
  String get ctrlOff => 'Wył.';

  @override
  String get ctrlSet => 'Ustaw';

  @override
  String get ctrlActivate => 'Aktywuj';

  @override
  String get ctrlNozzleActive => 'Aktywna';

  @override
  String get amsDryer => 'Suszarka';

  @override
  String get ctrlDry => 'Suszenie';

  @override
  String get ctrlDrying => 'Suszenie';

  @override
  String get ctrlDryNotRunning => 'Nie suszy';

  @override
  String get ctrlDryNotRunningHint =>
      'Drukarka ma ustawiony czas suszenia, ale nie odlicza go, a AMS nie zgłasza suszenia. Cykl nie wystartował albo został wstrzymany, na przykład przez limit mocy lub trwający wydruk.';

  @override
  String get ctrlDryStart => 'Start';

  @override
  String get ctrlDryFilament => 'Filament';

  @override
  String get ctrlDryTemp => 'Temperatura';

  @override
  String get ctrlDryDuration => 'Czas';

  @override
  String ctrlDryHours(int h) {
    return '$h godz';
  }

  @override
  String get ctrlDryAutoIdle => 'Auto-suszenie przy wysokiej wilgotności.';

  @override
  String get ctrlDryAutoQueue => 'Auto-suszenie między wydrukami.';

  @override
  String get ctrlDryAutoWhilePrinting => 'Także w druku.';

  @override
  String get ctrlDryStartWhen => 'Kiedy zacząć';

  @override
  String get ctrlDryStartNow => 'Teraz';

  @override
  String get ctrlDryStartAfter => 'Później';

  @override
  String get ctrlDryStartAt => 'O godzinie';

  @override
  String get ctrlDryPickTime => 'Wybierz termin';

  @override
  String get ctrlDrySchedule => 'Zaplanuj';

  @override
  String get ctrlDryScheduled => 'Suszenie zaplanowane';

  @override
  String get ctrlDryScheduleTimePast => 'Wybierz termin w przyszłości';

  @override
  String ctrlDryScheduledFor(String time) {
    return 'Suszenie: $time';
  }

  @override
  String get ctrlDryScheduledAsap => 'Suszenie zaplanowane, czeka na drukarkę';

  @override
  String get ctrlDryScheduleCancel => 'Anuluj zaplanowane suszenie';

  @override
  String get ctrlDryScheduleDismiss => 'Odrzuć';

  @override
  String ctrlDryScheduleFailed(String reason) {
    return 'Zaplanowane suszenie nie ruszyło: $reason';
  }

  @override
  String get ctrlDryScheduleFailedUnknown => 'nieznany błąd';

  @override
  String get ctrlDryWaitPower => 'Podłącz zasilacz AMS';

  @override
  String get ctrlDryWaitRetract => 'Wycofaj filament z wylotu AMS';

  @override
  String get ctrlDryWaitBlocked => 'AMS nie może teraz zacząć suszyć';

  @override
  String get ctrlDryWaitAmsNotFound => 'Czeka na wykrycie AMS';

  @override
  String get ctrlDryWaitOffline => 'Czeka na połączenie z drukarką';

  @override
  String get ctrlDryWaitBusy => 'Czeka, aż drukarka będzie wolna';

  @override
  String get ctrlDryWaitAlreadyDrying => 'Czeka na koniec trwającego cyklu';

  @override
  String get ctrlDryWaitInterrupted =>
      'Przerwane, wznowi się, gdy drukarka będzie wolna';

  @override
  String get ctrlMove => 'Ruch';

  @override
  String get ctrlMoveHome => 'Bazuj osie';

  @override
  String get ctrlMoveHomeStarted => 'Rozpoczęto bazowanie';

  @override
  String get ctrlMoveStep => 'Krok';

  @override
  String get ctrlMoveZ => 'Z';

  @override
  String get ctrlMoveZUp => 'W górę';

  @override
  String get ctrlMoveZDown => 'W dół';

  @override
  String get ctrlMoveZUnknownDirection =>
      'Kierunek osi Z tej drukarki zależy od wersji serwera, której nie udało się potwierdzić, dlatego ruch w osi Z jest tu wyłączony. Zaktualizuj serwer albo otwórz panel ponownie, gdy serwer będzie osiągalny.';

  @override
  String get ctrlMoveZNoModel =>
      'Ta drukarka nie ma ustawionego modelu w Bambuddy, więc aplikacja nie wie, czy oś Z przesuwa stół, czy głowicę, i ruch w osi Z jest tu wyłączony. Ustaw model drukarki w Bambuddy, aby go używać.';

  @override
  String get ctrlMoveExtrude => 'Wytłocz';

  @override
  String get ctrlMoveRetract => 'Wycofaj';

  @override
  String get ctrlMoveLength => 'Długość';

  @override
  String ctrlMoveMm(int d) {
    return '$d mm';
  }

  @override
  String ctrlMoveAxisPlus(String axis) {
    return 'Ruch $axis, kierunek dodatni';
  }

  @override
  String ctrlMoveAxisMinus(String axis) {
    return 'Ruch $axis, kierunek ujemny';
  }

  @override
  String get ctrlPause => 'Pauza';

  @override
  String get ctrlResume => 'Wznów';

  @override
  String get ctrlStop => 'Zatrzymaj';

  @override
  String get ctrlStopConfirmTitle => 'Zatrzymać wydruk?';

  @override
  String get ctrlStopConfirmBody =>
      'To anuluje bieżący wydruk. Nie da się go wznowić.';

  @override
  String get ctrlForbidden => 'Brak uprawnień do sterowania tą drukarką';

  @override
  String get ctrlFailed => 'Nie udało się wysłać polecenia';

  @override
  String get skipObjectsTitle => 'Pomiń obiekty';

  @override
  String get skipObjectsSkip => 'Pomiń';

  @override
  String get skipObjectsSkippedTag => 'Pominięto';

  @override
  String skipObjectsSkippedToast(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Pominięto $count obiektów',
      many: 'Pominięto $count obiektów',
      few: 'Pominięto $count obiekty',
      one: 'Pominięto „$names”',
    );
    return '$_temp0';
  }

  @override
  String skipObjectsConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Pominąć $count obiektów?',
      many: 'Pominąć $count obiektów?',
      few: 'Pominąć $count obiekty?',
      one: 'Pominąć ten obiekt?',
    );
    return '$_temp0';
  }

  @override
  String skipObjectsConfirmBody(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '„$names” zostaną pominięte do końca tego wydruku. Nie można tego cofnąć.',
      one:
          '„$names” zostanie pominięty do końca tego wydruku. Nie można tego cofnąć.',
    );
    return '$_temp0';
  }

  @override
  String skipObjectsSelectedCount(int count) {
    return 'Zaznaczono: $count';
  }

  @override
  String get skipObjectsSelectHint =>
      'Dotknij obiektu powyżej lub poniżej, aby zaznaczyć go do pominięcia';

  @override
  String get skipObjectsMatchInfo => 'Dopasuj ID do ekranu drukarki';

  @override
  String get skipObjectsMatchHint =>
      'Ekran drukarki pokazuje ID obiektów na stole';

  @override
  String skipObjectsCounter(int skipped, int total) {
    return '$skipped/$total pominięto';
  }

  @override
  String skipObjectsActiveCount(int count) {
    return '$count aktywnych';
  }

  @override
  String skipObjectsWaitForLayer(int layer) {
    return 'Pomijanie dostępne od warstwy 2 (obecnie warstwa $layer)';
  }

  @override
  String get skipObjectsEmpty => 'Brak obiektów do druku';

  @override
  String get skipObjectsEmptyHint =>
      'Obiekty wczytują się po rozpoczęciu wydruku. Odśwież, jeśli druk trwa.';

  @override
  String get skipObjectsReload => 'Odśwież';

  @override
  String get skipObjectsLoadFailed => 'Nie udało się wczytać obiektów.';

  @override
  String get speedSilent => 'Cichy';

  @override
  String get speedStandard => 'Standard';

  @override
  String get speedSport => 'Sport';

  @override
  String get speedLudicrous => 'Ekstremalny';

  @override
  String get smartPlugOn => 'Wł.';

  @override
  String get smartPlugOff => 'Wył.';

  @override
  String get smartPlugUnreachable => 'Niedostępne';

  @override
  String get smartPlugMonitorOnly => 'Tylko podgląd';

  @override
  String get smartPlugCantPowerOff =>
      'Nie można odciąć zasilania w trakcie druku';

  @override
  String get smartPlugOffConfirmTitle => 'Odciąć zasilanie?';

  @override
  String get smartPlugOffConfirmBody =>
      'Drukarka natychmiast straci zasilanie.';

  @override
  String get smartPlugTurnOff => 'Wyłącz';

  @override
  String get smartPlugOnConfirmTitle => 'Załączyć zasilanie?';

  @override
  String get smartPlugOnConfirmBody => 'Drukarka zostanie zasilona.';

  @override
  String get smartPlugTurnOn => 'Włącz';

  @override
  String powerWatts(int watts) {
    return '$watts W';
  }

  @override
  String get totalPowerTooltip => 'Łączny pobór mocy ze wszystkich gniazdek';

  @override
  String get powerBreakdownTitle => 'Pobór mocy';

  @override
  String get powerUnassignedPlugs => 'Bez przypisanej drukarki';

  @override
  String get plugStateOn => 'Włączone';

  @override
  String get plugStateOff => 'Wyłączone';

  @override
  String get queueEmpty => 'Kolejka jest pusta';

  @override
  String get queueAmsFromSlicer => 'AMS ze slicera';

  @override
  String queueColorSubstitution(int slot, String got, String wanted) {
    return 'Slot $slot: wydrukowano w kolorze $got, plik wymaga $wanted';
  }

  @override
  String queueColorSubstitutionSlots(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sloty',
      many: '$count slotów',
      few: '$count sloty',
      one: '$count slot',
    );
    return '$_temp0';
  }

  @override
  String get queueColorSubstitutionTitle => 'Wydrukowano w innym kolorze';

  @override
  String get queueColorSubstitutionWhy =>
      'Nie było szpuli w kolorze z pliku albo slot wybrano ręcznie.';

  @override
  String queueColorSubstitutionSlot(int slot) {
    return 'Slot $slot';
  }

  @override
  String get queueColorSubstitutionPrinted => 'Wydrukowano w';

  @override
  String get queueColorSubstitutionWanted => 'Plik wymaga';

  @override
  String queueAnyOfModels(String models) {
    return 'Dowolny z: $models';
  }

  @override
  String get queueDeleteTitle => 'Usunąć z kolejki?';

  @override
  String get queueDeleteBody => 'Element zostanie usunięty z kolejki wydruku.';

  @override
  String get queueDeleteConfirm => 'Usuń';

  @override
  String get queueStart => 'Uruchom teraz';

  @override
  String get queueStartNext => 'Uruchom następny';

  @override
  String get queueCancel => 'Anuluj';

  @override
  String get queueStop => 'Zatrzymaj wydruk';

  @override
  String get queueStopTitle => 'Zatrzymać ten wydruk?';

  @override
  String get queueStopBody =>
      'Drukarka przerwie drukowanie, a element zniknie z kolejki. Tego, co już się wydrukowało, nie da się wznowić.';

  @override
  String get queueStopConfirm => 'Zatrzymaj';

  @override
  String get queueRemove => 'Usuń z kolejki';

  @override
  String get queueRemoveStoppedTitle => 'Usunąć z kolejki?';

  @override
  String get queueRemoveStoppedBody =>
      'Drukarka nie pokazuje tego wydruku jako trwającego. Element zniknie z kolejki.';

  @override
  String get queueStopped => 'Wydruk zatrzymany';

  @override
  String get queueRemoved => 'Usunięto z kolejki';

  @override
  String get queueRemovalStatusChanged =>
      'Ten element ma już inny status niż pokazany. Odśwież kolejkę i spróbuj ponownie.';

  @override
  String queueResumeBanner(String printer, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zadania pominiętego',
      many: '$count zadań pominiętych',
      few: '$count zadania pominięte',
      one: '1 zadanie pominięte',
    );
    return '$printer: $_temp0 po nieudanym druku';
  }

  @override
  String queueResumeModelBanner(String model, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zadania czeka',
      many: '$count zadań czeka',
      few: '$count zadania czekają',
      one: '1 zadanie czeka',
    );
    return 'Dowolna $model: $_temp0 po nieudanym druku';
  }

  @override
  String queueResumeModelConfirmBody(String model) {
    return 'Czekające zadania ruszą na pierwszej wolnej drukarce $model. Czy drukarki są gotowe?';
  }

  @override
  String get queueResumeButton => 'Wznów';

  @override
  String get queueResumeConfirmTitle => 'Wznowić kolejkę po awarii?';

  @override
  String queueResumeConfirmBody(int count, String printer) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pominiętego zadania wróci',
      many: '$count pominiętych zadań wróci',
      few: '$count pominięte zadania wrócą',
      one: '1 pominięte zadanie wróci',
    );
    return '$_temp0 do kolejki drukarki $printer. Czy drukarka jest gotowa?';
  }

  @override
  String queueResumed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zadania wróciło do kolejki',
      many: '$count zadań wróciło do kolejki',
      few: '$count zadania wróciły do kolejki',
      one: '1 zadanie wróciło do kolejki',
      zero: 'Kolejka wznowiona',
    );
    return '$_temp0';
  }

  @override
  String queueSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zaznaczono $count',
      many: 'Zaznaczono $count',
      few: 'Zaznaczono $count',
      one: 'Zaznaczono 1',
    );
    return '$_temp0';
  }

  @override
  String get queueSelectAll => 'Zaznacz wszystkie oczekujące';

  @override
  String get queueBulkEdit => 'Edytuj zaznaczone';

  @override
  String queueBulkTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Edycja $count elementu',
      many: 'Edycja $count elementów',
      few: 'Edycja $count elementów',
      one: 'Edycja 1 elementu',
    );
    return '$_temp0';
  }

  @override
  String get queueBulkIntro =>
      'Zmieni się tylko to, co wybierzesz. Dotknij wyboru ponownie, żeby go cofnąć.';

  @override
  String get queueBulkNoChange => 'Bez zmian';

  @override
  String get queueBulkUnassigned => 'Bez drukarki (nieprzypisane)';

  @override
  String get queueBulkQueueOptions => 'Opcje kolejki';

  @override
  String get queueBulkApply => 'Zastosuj zmiany';

  @override
  String get queueOptUseAms => 'Użyj AMS';

  @override
  String queueBulkUpdated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zmieniono $count elementu',
      many: 'Zmieniono $count elementów',
      few: 'Zmieniono $count elementy',
      one: 'Zmieniono 1 element',
    );
    return '$_temp0';
  }

  @override
  String get queueBulkNothingUpdated => 'Nic nie zmieniono';

  @override
  String queueBulkSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'pominięto $count',
      many: 'pominięto $count',
      few: 'pominięto $count',
      one: 'pominięto 1',
    );
    return '$_temp0';
  }

  @override
  String get queueNoFreePrinters => 'Brak wolnych drukarek';

  @override
  String get queuePrintStarted => 'Wydruk uruchomiony';

  @override
  String get queueStatusPending => 'Oczekuje';

  @override
  String get queueStatusScheduled => 'Zaplanowany';

  @override
  String get queueStatusPrinting => 'Drukuje';

  @override
  String get queueStatusPaused => 'Wstrzymany';

  @override
  String get archiveSearchHint => 'Szukaj w archiwum';

  @override
  String get archiveEmpty => 'Brak zarchiwizowanych wydruków';

  @override
  String get archiveNoMatches => 'Żaden wydruk nie pasuje do filtrów';

  @override
  String get archiveFilters => 'Filtry';

  @override
  String get archiveFiltersClear => 'Wyczyść filtry';

  @override
  String get archiveSortLabel => 'Sortuj wg';

  @override
  String get archiveSortDateDesc => 'Najnowsze';

  @override
  String get archiveSortDateAsc => 'Najstarsze';

  @override
  String get archiveSortNameAsc => 'Nazwa A–Z';

  @override
  String get archiveSortNameDesc => 'Nazwa Z–A';

  @override
  String get archiveSortSizeDesc => 'Największe';

  @override
  String get archiveSortSizeAsc => 'Najmniejsze';

  @override
  String get archiveFilterFileType => 'Pliki';

  @override
  String get archiveFileTypeAll => 'Wszystkie';

  @override
  String get archiveFileTypeGcode => 'Pocięte';

  @override
  String get archiveFileTypeSource => 'Źródłowe';

  @override
  String get archiveFilterFlags => 'Pokaż';

  @override
  String get archiveFilterFavorites => 'Ulubione';

  @override
  String get archiveFilterHideFailed => 'Ukryj nieudane';

  @override
  String get archiveFilterHideDuplicates => 'Ukryj duplikaty';

  @override
  String get archiveFilterPrinter => 'Drukarka';

  @override
  String get archiveFilterMaterial => 'Materiał';

  @override
  String get archiveFilterColors => 'Kolory';

  @override
  String get archiveColorModeAny => 'Dowolny';

  @override
  String get archiveColorModeAll => 'Wszystkie';

  @override
  String get archiveFavorite => 'Dodaj do ulubionych';

  @override
  String get archiveUnfavorite => 'Usuń z ulubionych';

  @override
  String get archiveFavoriteFailed => 'Nie udało się zmienić ulubionego';

  @override
  String get archiveReprint => 'Drukuj ponownie';

  @override
  String get archiveAddToQueue => 'Dodaj do kolejki';

  @override
  String get archiveReprintNoQueue =>
      'Nie masz uprawnień do dodawania do kolejki';

  @override
  String get archiveReprintNotAllowed =>
      'Nie masz uprawnień do ponownego druku';

  @override
  String get archiveTimelapse => 'Obejrzyj timelapse';

  @override
  String archivePhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zobacz zdjęcia ($count)',
      many: 'Zobacz zdjęcia ($count)',
      few: 'Zobacz zdjęcia ($count)',
      one: 'Zobacz zdjęcie',
    );
    return '$_temp0';
  }

  @override
  String get archiveMediaAction => 'Nagrania i zdjęcia';

  @override
  String get archiveMediaOnServer => 'Na serwerze';

  @override
  String archiveMediaOnPrinter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Na drukarce ($count)',
      zero: 'Na drukarce',
    );
    return '$_temp0';
  }

  @override
  String get archiveMediaSearching => 'Szukam na drukarce…';

  @override
  String get archiveMediaNothingOnPrinter => 'Nic na drukarce';

  @override
  String archiveMediaPhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zdjęcia',
      many: '$count zdjęć',
      few: '$count zdjęcia',
      one: 'jedno zdjęcie',
    );
    return '$_temp0';
  }

  @override
  String get archiveMediaKindTimelapse => 'Timelapse';

  @override
  String get archiveMediaKindIpcam => 'Kamera';

  @override
  String archiveMediaDownloadSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pliku',
      many: '$count plików',
      few: '$count pliki',
      one: 'jeden plik',
      zero: 'zaznaczone',
    );
    return 'Pobierz $_temp0';
  }

  @override
  String get archiveMediaSaved => 'Zapisano film';

  @override
  String get archiveMediaNoFilePermission =>
      'Brak uprawnień do plików drukarki';

  @override
  String get archiveMediaPrinterMissing => 'Drukarki już nie ma';

  @override
  String get archiveMediaTimelapseUnavailable =>
      'Timelapse: drukarka nie odpowiedziała';

  @override
  String get archiveMediaIpcamUnavailable =>
      'Kamera: drukarka nie odpowiedziała';

  @override
  String archivePlate(int plate) {
    return 'Płyta $plate';
  }

  @override
  String archivePlateDetail(int plate) {
    return 'Płyta $plate z pliku wielopłytowego';
  }

  @override
  String get archivePhotosTitle => 'Zdjęcia';

  @override
  String get archivePhotosEmpty => 'Ten wydruk nie ma zdjęć';

  @override
  String get archivePhotoFailed => 'Nie udało się wczytać tego zdjęcia.';

  @override
  String get archiveFilamentUsed => 'Zużycie filamentu';

  @override
  String archiveFilamentGrams(String grams) {
    return '$grams g';
  }

  @override
  String archiveFilamentActual(String grams, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zużyto $grams w $count przebiegach',
      many: 'Zużyto $grams w $count przebiegach',
      few: 'Zużyto $grams w $count przebiegach',
      one: 'Zużyto $grams',
    );
    return '$_temp0';
  }

  @override
  String get archiveFilamentNoActual => 'Bez zapisanego zużycia';

  @override
  String get archiveFilamentSaving => 'Zapisywanie';

  @override
  String get archiveFilamentNone => 'Nie zapisano';

  @override
  String get archiveFilamentLabel => 'Masa (g)';

  @override
  String get archiveFilamentNotANumber =>
      'Podaj liczbę albo zostaw puste, żeby wyczyścić masę.';

  @override
  String archiveFilamentOutOfRange(String max) {
    return 'Masa od 0 do $max g.';
  }

  @override
  String get archiveFilamentSaved => 'Zapisano masę filamentu';

  @override
  String get archiveFilamentUnsupported =>
      'Ten serwer nie zapisuje jeszcze ręcznie podanej masy filamentu. Zaktualizuj serwer.';

  @override
  String get archiveHasTimelapse => 'Ma timelapse';

  @override
  String archiveHasPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ma $count zdjęć',
      many: 'Ma $count zdjęć',
      few: 'Ma $count zdjęcia',
      one: 'Ma zdjęcie',
    );
    return '$_temp0';
  }

  @override
  String get timelapseTitle => 'Timelapse';

  @override
  String get timelapseError => 'Nie udało się odtworzyć tego timelapse.';

  @override
  String timelapseHttpError(int status) {
    return 'Serwer nie wydał tego timelapse ($status).';
  }

  @override
  String get timelapseStalled =>
      'Serwer wydaje wideo, ale odtwarzacz go nie uruchomił.';

  @override
  String get timelapsePlay => 'Odtwórz';

  @override
  String get timelapsePause => 'Wstrzymaj';

  @override
  String get timelapseSave => 'Zapisz w galerii';

  @override
  String get timelapseShare => 'Udostępnij';

  @override
  String get timelapseSaved => 'Zapisano w galerii';

  @override
  String get timelapseSaveFailed => 'Nie udało się zapisać filmu';

  @override
  String get timelapseSaveDenied =>
      'Na tej wersji Androida zapis w galerii wymaga zgody na dostęp do plików.';

  @override
  String get timelapseEdit => 'Edytuj';

  @override
  String get timelapseEditSave => 'Zapisz';

  @override
  String get timelapseEditTitle => 'Edycja timelapse';

  @override
  String get timelapseEditTrim => 'Przycięcie';

  @override
  String get timelapseEditSpeed => 'Prędkość';

  @override
  String timelapseEditOutput(String length) {
    return 'Wynik: $length';
  }

  @override
  String timelapseEditSource(String length, int width, int height) {
    return 'Oryginał: $length w $width×$height';
  }

  @override
  String get timelapseEditSaveTitle => 'Nadpisać nagranie?';

  @override
  String get timelapseEditSaveMessage =>
      'Serwer przekoduje timelapse i zastąpi oryginał. Nie ma kopii, do której da się wrócić.';

  @override
  String get timelapseEditProcessing =>
      'Serwer przekodowuje film. Na słabszym sprzęcie to kilka minut — wyjście z tego ekranu tego nie przerwie.';

  @override
  String get timelapseEdited => 'Timelapse zaktualizowany';

  @override
  String get gcodeViewerTitle => 'Podgląd G-code';

  @override
  String get gcodeViewerOpen => 'Podgląd G-code';

  @override
  String get gcodeViewerError => 'Nie udało się załadować podglądu G-code.';

  @override
  String get gcodeViewerLoading => 'Pobieranie G-code…';

  @override
  String get gcodeViewerParsing => 'Wczytywanie ścieżki narzędzia…';

  @override
  String get gcodeViewerTravels => 'Ruchy jałowe';

  @override
  String get gcodeViewerColorByFilament => 'Filament';

  @override
  String get gcodeViewerColorByFeature => 'Cechy';

  @override
  String get gcodeViewerColorByHeight => 'Wysokość';

  @override
  String get gcodeViewerColorByWidth => 'Szerokość';

  @override
  String get gcodeSingleLayer => 'jedna warstwa';

  @override
  String gcodeViewerFilamentSlot(int n) {
    return 'Filament $n';
  }

  @override
  String get gcodeViewerEmpty =>
      'W tym pliku nie ma ścieżki narzędzia — nie został jeszcze pocięty.';

  @override
  String gcodeViewerHttpError(int status) {
    return 'Serwer nie wydał G-code tego pliku ($status).';
  }

  @override
  String get gcodeFeatureWall => 'Ściany';

  @override
  String get gcodeFeatureSparseInfill => 'Wypełnienie rzadkie';

  @override
  String get gcodeFeatureSolidInfill => 'Wypełnienie pełne';

  @override
  String get gcodeFeatureSkirt => 'Obwódka / rant';

  @override
  String get gcodeFeatureSupport => 'Podpory';

  @override
  String get gcodeFeatureGapFill => 'Wypełnianie szczelin';

  @override
  String get gcodeFeatureBridge => 'Mosty / nawisy';

  @override
  String get gcodeFeatureIroning => 'Prasowanie';

  @override
  String get gcodeFeaturePrimeTower => 'Wieża czyszcząca';

  @override
  String get archiveNo3mfTitle =>
      'Część ostatnich wydruków zarchiwizowała się bez miniatur';

  @override
  String get archiveNo3mfBody =>
      'Slicer nie zostawił pliku .gcode.3mf na karcie drukarki, więc Bambuddy nie miał skąd wziąć miniatury ani danych ze slicera. Zwykle znaczy to, że w slicerze (zakładka Device) jest wyłączone „Store sent files on external storage”.';

  @override
  String get archiveNo3mfTitleInternal =>
      'Część ostatnich wydruków została w pamięci wewnętrznej drukarki';

  @override
  String get archiveNo3mfBodyInternal =>
      'Bambu Studio wysłało pocięty plik do pamięci wewnętrznej drukarki, a nie na kartę — przez FTP nie ma tam czego czytać. W H2 i P2S przycisk Drukuj zawsze robi to tak, więc włączanie ustawienia w slicerze nic nie zmieni. Takie wydruki i tak trafiają do archiwum z nazwą i czasem, tylko bez miniatury i danych ze slicera. Żeby archiwum było pełne, zaczynaj wydruk z Bambuddy albo tnij w OrcaSlicerze — w obu przypadkach z kartą lub pendrivem w drukarce.';

  @override
  String get archiveNo3mfTitleNoStorage =>
      'Część ostatnich wydruków nie mogła się zarchiwizować — brak nośnika w drukarce';

  @override
  String get archiveNo3mfBodyNoStorage =>
      'Drukarka nie widzi karty ani pendrive\'a w gnieździe, więc pocięty plik nie miał gdzie wylądować, a Bambuddy nie miał czego czytać. Włóż nośnik i kolejny wydruk zarchiwizuje się w całości.';

  @override
  String get archiveNo3mfDocs => 'Zobacz krok 4 instalacji';

  @override
  String get archiveNo3mfDocsWhy => 'Dlaczego tak się dzieje';

  @override
  String get archiveNo3mfDismiss => 'Zamknij tę informację';

  @override
  String get archiveNotSliceable =>
      'Ten wydruk nie ma pliku źródłowego ani modelu, więc nie da się go pociąć ponownie.';

  @override
  String get archiveDelete => 'Usuń';

  @override
  String get archiveDeleteTitle => 'Usunąć wydruk?';

  @override
  String archiveDeleteBody(String name) {
    return 'Usuń „$name” z archiwum.';
  }

  @override
  String get archiveDeletePurgeStats => 'Usuń też ze statystyk';

  @override
  String get archiveDeletePurgeStatsHint =>
      'W przeciwnym razie wydruk pozostanie w podsumowaniach statystyk.';

  @override
  String get archiveDeleted => 'Wydruk usunięty';

  @override
  String get archiveDeleteFailed => 'Nie udało się usunąć wydruku';

  @override
  String get archiveSelectAll => 'Zaznacz wszystko';

  @override
  String archiveSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zaznaczonych',
      many: '$count zaznaczonych',
      few: '$count zaznaczone',
      one: '1 zaznaczony',
    );
    return '$_temp0';
  }

  @override
  String archiveDeleteSelectedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Usunąć $count wydruków?',
      many: 'Usunąć $count wydruków?',
      few: 'Usunąć $count wydruki?',
      one: 'Usunąć 1 wydruk?',
    );
    return '$_temp0';
  }

  @override
  String get archiveDeleteSelectedBody => 'Usuń zaznaczone wydruki z archiwum.';

  @override
  String archiveDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Usunięto $count wydruków',
      many: 'Usunięto $count wydruków',
      few: 'Usunięto $count wydruki',
      one: 'Usunięto 1 wydruk',
    );
    return '$_temp0';
  }

  @override
  String archiveDeleteSomeFailed(int ok, int failed) {
    return 'Usunięto $ok, nie udało się $failed';
  }

  @override
  String get archivePurgeOlder => 'Usuń stare wydruki…';

  @override
  String get archivePurgeTitle => 'Usuń stare wydruki';

  @override
  String get archivePurgeOlderThan => 'Starsze niż';

  @override
  String archivePurgeDaysOption(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days dni',
      many: '$days dni',
      few: '$days dni',
      one: '1 dzień',
    );
    return '$_temp0';
  }

  @override
  String archivePurgePreview(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wydruków · $size',
      many: '$count wydruków · $size',
      few: '$count wydruki · $size',
      one: '1 wydruk · $size',
    );
    return '$_temp0';
  }

  @override
  String get archivePurgeNothing => 'Brak wydruków starszych niż tyle.';

  @override
  String get archivePurgePreviewError => 'Nie udało się wczytać podglądu.';

  @override
  String archivePurgeResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Usunięto $count wydruków',
      many: 'Usunięto $count wydruków',
      few: 'Usunięto $count wydruki',
      one: 'Usunięto 1 wydruk',
      zero: 'Nie usunięto żadnych wydruków',
    );
    return '$_temp0';
  }

  @override
  String get pickPrinterTitle => 'Wybierz drukarkę';

  @override
  String get detailsShow => 'Szczegóły';

  @override
  String get detailsHide => 'Ukryj szczegóły';

  @override
  String get cameraTooltip => 'Kamera';

  @override
  String get cameraConnecting => 'Łączenie z kamerą…';

  @override
  String get cameraError => 'Nie udało się wczytać strumienia kamery';

  @override
  String get cameraDemoUnavailable =>
      'Ta drukarka demo jest offline, więc nie ma obrazu z kamery.';

  @override
  String get nozzleRack => 'Magazyn dysz';

  @override
  String get nozzleRackMounted => 'na głowicy';

  @override
  String nozzleRackPosition(int position, String diameter) {
    return 'Pozycja $position: $diameter mm';
  }

  @override
  String nozzleRackPositionEmpty(int position) {
    return 'Pozycja $position: pusta';
  }

  @override
  String get externalInputs => 'Wejścia zewnętrzne';

  @override
  String externalInputsEmpty(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Wszystkie $count wejścia zewnętrzne są puste',
      many: 'Wszystkie $count wejść zewnętrznych jest pustych',
      few: 'Wszystkie $count wejścia zewnętrzne są puste',
    );
    return '$_temp0';
  }

  @override
  String get externalSpool => 'Szpula zewnętrzna';

  @override
  String get traySlotEmpty => 'Pusty';

  @override
  String get traySlotUnconfigured => 'Nieskonfigurowany';

  @override
  String get amsSlotFilament => 'Filament';

  @override
  String get amsLoad => 'Załaduj';

  @override
  String get amsUnload => 'Wyładuj';

  @override
  String get amsRfidReread => 'Odczytaj tag';

  @override
  String get amsLoadStarted => 'Ładowanie filamentu…';

  @override
  String get amsUnloadStarted => 'Wyładowywanie filamentu…';

  @override
  String get amsRfidRereadStarted => 'Ponowny odczyt tagu…';

  @override
  String amsFeedTitle(String slot) {
    return 'Do której dyszy podać $slot?';
  }

  @override
  String get amsFeedPrompt =>
      'Filament Track Switch może poprowadzić ten slot do obu dysz, więc drukarka sama nie ustali, dokąd ma trafić filament.';

  @override
  String get amsFeedAlreadyLoaded => 'już załadowany';

  @override
  String get amsSwitchNotReady =>
      'Filament Track Switch nie jest jeszcze skonfigurowany. Przypisz każdy AMS do wejścia na drukarce i spróbuj ponownie.';

  @override
  String get amsUnloadSlotNotLoaded =>
      'Z tego slotu nie jest zasilana żadna dysza';

  @override
  String amsUnloadAms3h(int slot) {
    return 'Wyładowywanie slotu $slot. Gdy drukarka o to poprosi, wyciągnij filament z AMS 3H ręcznie.';
  }

  @override
  String amsLoadAms3hEmpty(int slot) {
    return 'W slocie $slot nie ma filamentu. Wsuń go we wlot, aż AMS 3H go wciągnie, i załaduj ponownie.';
  }

  @override
  String dryAms3hSlots(int a, int b) {
    return 'AMS 3H suszy tylko sloty $a i $b';
  }

  @override
  String get amsActionsWhilePrinting => 'Niedostępne, gdy drukarka drukuje';

  @override
  String get amsSlotConfigure => 'Skonfiguruj slot';

  @override
  String get amsSlotConfigTitle => 'Konfiguracja slotu';

  @override
  String get amsSlotConfigSearch => 'Szukaj presetu';

  @override
  String get amsSlotConfigColour => 'Kolor';

  @override
  String get amsSlotConfigApply => 'Zapisz w drukarce';

  @override
  String get amsSlotConfigStarted => 'Konfigurowanie slotu…';

  @override
  String get amsSlotConfigNameNotSaved =>
      'Slot skonfigurowany, ale nazwy presetu nie udało się zapisać';

  @override
  String get amsSlotConfigEmpty => 'Brak dostępnych presetów filamentu';

  @override
  String get amsSlotConfigNoMatch => 'Żaden preset nie pasuje do wyszukiwania';

  @override
  String get amsSlotConfigCloudHint =>
      'Zaloguj się do Bambu Cloud, żeby wybierać spośród własnych presetów.';

  @override
  String get amsSlotConfigCloudAction => 'Zaloguj';

  @override
  String get amsSlotConfigTierLocal => 'Zaimportowane';

  @override
  String get amsSlotConfigTierCloud => 'Bambu Cloud';

  @override
  String get amsSlotConfigTierBuiltin => 'Wbudowane';

  @override
  String amsSlotConfigOnlyPrinter(String model) {
    return 'Tylko dla $model';
  }

  @override
  String amsSlotConfigOnlyPrinterHiding(String model, int hidden) {
    return 'Tylko dla $model (ukryto $hidden)';
  }

  @override
  String get amsSlotConfigModelUnknown =>
      'Nieznany model drukarki — pokazuję wszystkie presety';

  @override
  String get amsSlotConfigCurrent => 'Ustawiony teraz';

  @override
  String get amsSlotConfigKProfile => 'Profil K';

  @override
  String amsSlotConfigKProfileDefault(String value) {
    return 'Domyślny (K $value)';
  }

  @override
  String get amsSlotConfigKProfileOther => 'Pozostałe profile';

  @override
  String get amsSlotConfigKProfileNone =>
      'Drukarka nie ma zapisanych profili K dla tej dyszy';

  @override
  String get amsSlotConfigKProfileUnavailable =>
      'Nie udało się odczytać profili K z drukarki';

  @override
  String amsSlotConfigNozzleGuess(String diameter) {
    return 'Drukarka nie podała średnicy dyszy — przyjmuję $diameter mm';
  }

  @override
  String amsSlotConfigKProfileValue(String value) {
    return 'K $value';
  }

  @override
  String get amsSlotConfigColourCatalogue => 'Kolory z katalogu';

  @override
  String get amsSlotReset => 'Wyczyść slot';

  @override
  String get amsSlotResetConfirmTitle => 'Wyczyścić slot?';

  @override
  String get amsSlotResetConfirmMessage =>
      'Drukarka zapomni skonfigurowany tu filament, a bambuddy zapomni, jaki to był preset.';

  @override
  String get amsSlotResetStarted => 'Czyszczenie slotu…';

  @override
  String get extruderLeft => 'Lewy ekstruder';

  @override
  String get extruderRight => 'Prawy ekstruder';

  @override
  String get extruderLeftShort => 'L';

  @override
  String get extruderRightShort => 'P';

  @override
  String amsHistoryTitle(String ams) {
    return 'Historia $ams';
  }

  @override
  String get amsHistoryHumidity => 'Wilgotność';

  @override
  String get amsHistoryTemperature => 'Temperatura';

  @override
  String get sensorHistoryCurrent => 'Aktualnie';

  @override
  String get sensorHistoryAverage => 'Średnia';

  @override
  String get sensorHistoryMin => 'Min';

  @override
  String get sensorHistoryMax => 'Maks';

  @override
  String get sensorHistoryRange6h => '6 h';

  @override
  String get sensorHistoryRange24h => '24 h';

  @override
  String get sensorHistoryRange48h => '48 h';

  @override
  String get sensorHistoryRange7d => '7 d';

  @override
  String get amsHistoryGood => 'Dobra';

  @override
  String get amsHistoryFair => 'Umiarkowana';

  @override
  String get sensorHistoryEmpty => 'Brak danych w tym zakresie';

  @override
  String get sensorHistoryError => 'Nie udało się wczytać historii';

  @override
  String get amsHistoryRecordingInfo =>
      'Zapisywane co 5 minut, gdy drukarka jest połączona';

  @override
  String get heaterHistoryTitle => 'Historia temperatur';

  @override
  String get heaterHistoryReading => 'Odczyt';

  @override
  String get heaterHistoryTarget => 'Zadana';

  @override
  String get heaterHistoryRecordingInfo =>
      'Zapisywane co minutę, gdy drukarka jest połączona';

  @override
  String get doorOpen => 'Drzwiczki otwarte';

  @override
  String get doorClosed => 'Drzwiczki zamknięte';

  @override
  String get firmwareUpToDate => 'Oprogramowanie aktualne';

  @override
  String firmwareUpdateAvailable(String version) {
    return 'Dostępna aktualizacja oprogramowania: $version';
  }

  @override
  String get statusUnavailable => 'status niedostępny';

  @override
  String get statusOffline => 'OFFLINE';

  @override
  String get online => 'online';

  @override
  String get offline => 'offline';

  @override
  String get widgetNoPrinter => 'Brak drukarki';

  @override
  String get widgetStatusPrinting => 'Drukuje';

  @override
  String get widgetStatusPaused => 'Wstrzymano';

  @override
  String get widgetStatusFinished => 'Zakończono';

  @override
  String get widgetStatusIdle => 'Bezczynna';

  @override
  String get widgetStatusOffline => 'Offline';

  @override
  String get widgetStatusError => 'Błąd';

  @override
  String get widgetMultiTitle => 'Drukarki';

  @override
  String widgetMultiActive(int active, int total) {
    return '$active/$total aktywne';
  }

  @override
  String widgetMultiIdleCount(int count) {
    return 'Bezczynne: $count';
  }

  @override
  String widgetMultiOfflineCount(int count) {
    return 'Offline: $count';
  }

  @override
  String remaining(String time) {
    return 'pozostało $time';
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
  String get connectToServer => 'Połącz z serwerem';

  @override
  String get serverAddressLabel => 'Adres serwera bambuddy';

  @override
  String get serverAddressHint => 'np. 192.168.1.10:8000';

  @override
  String get serverAddressHelper =>
      'Dostęp zdalny: użyj HTTPS przez reverse proxy';

  @override
  String get testConnection => 'Testuj połączenie';

  @override
  String get serverRequiresAuth => 'Serwer wymaga uwierzytelnienia';

  @override
  String get authModeApiKey => 'Klucz API (zalecane)';

  @override
  String get authModeLogin => 'Login i hasło';

  @override
  String get apiKeyExplain =>
      'Klucz API nie wygasa i ma ograniczone uprawnienia — utwórz go na serwerze: Settings → API Keys.';

  @override
  String get apiKeyLabel => 'Klucz API';

  @override
  String get saveAndConnect => 'Zapisz i połącz';

  @override
  String get loginExplain =>
      'Sesja logowania wygasa po 24 h. Zaznacz „Zapamiętaj mnie”, żeby aplikacja logowała się ponownie automatycznie.';

  @override
  String get usernameLabel => 'Login lub e-mail';

  @override
  String get passwordLabel => 'Hasło';

  @override
  String get rememberMe => 'Zapamiętaj mnie';

  @override
  String get rememberMeSubtitle =>
      'Hasło trafi do szyfrowanego magazynu (Android Keystore)';

  @override
  String get signInAndConnect => 'Zaloguj i połącz';

  @override
  String get twoFactorTitle => 'Uwierzytelnianie dwuskładnikowe';

  @override
  String get twoFactorMethodTotp => 'Aplikacja';

  @override
  String get twoFactorMethodEmail => 'E-mail';

  @override
  String get twoFactorMethodBackup => 'Kod zapasowy';

  @override
  String get twoFactorExplainTotp =>
      'Wpisz 6-cyfrowy kod z aplikacji uwierzytelniającej.';

  @override
  String get twoFactorExplainEmail =>
      'Poproś serwer o wysłanie 6-cyfrowego kodu na e-mail i wpisz go tutaj.';

  @override
  String get twoFactorExplainEmailSent =>
      '6-cyfrowy kod poszedł na adres przypisany do konta. Wygasa po 10 minutach.';

  @override
  String get twoFactorExplainBackup =>
      'Wpisz jeden z 8-znakowych kodów zapasowych zapisanych przy włączaniu 2FA. Każdy działa raz.';

  @override
  String get twoFactorCodeLabel => 'Kod';

  @override
  String get twoFactorSendEmail => 'Wyślij kod na e-mail';

  @override
  String get twoFactorResendEmail => 'Wyślij kolejny kod';

  @override
  String get twoFactorVerify => 'Potwierdź i połącz';

  @override
  String get twoFactorBack => 'Zaloguj się na inne konto';

  @override
  String get twoFactorSessionNote =>
      'Aplikacja nie odnowi sesji z 2FA sama, więc po jej wygaśnięciu zapyta ponownie. Klucz API nie wygasa i pomija ten krok.';

  @override
  String get tryDemo => 'Wypróbuj wersję demo';

  @override
  String customCaTrusted(String name) {
    return 'Zaufany CA: $name';
  }

  @override
  String get customCaRemove => 'Usuń certyfikat CA';

  @override
  String get certificateImport => 'Importuj certyfikat';

  @override
  String get certificateInvalid => 'Ten plik nie zawiera certyfikatu';

  @override
  String get clientCertInvalid => 'Ten plik nie zawiera certyfikatu z kluczem';

  @override
  String get customCaPickFailed => 'Nie udało się otworzyć pliku';

  @override
  String clientCertInUse(String name) {
    return 'Certyfikat klienta: $name';
  }

  @override
  String get clientCertRemove => 'Usuń certyfikat klienta';

  @override
  String get clientCertWrongPassword => 'Błędne hasło certyfikatu';

  @override
  String get clientCertPasswordTitle => 'Hasło certyfikatu';

  @override
  String get certificatesTitle => 'Certyfikaty';

  @override
  String get customCaRemoveTitle => 'Usunąć certyfikat CA?';

  @override
  String get customCaRemoveMessage =>
      'Aplikacja przestanie ufać serwerom, które podpisał.';

  @override
  String get clientCertRemoveTitle => 'Usunąć certyfikat klienta?';

  @override
  String get clientCertRemoveMessage =>
      'Serwer, który go wymaga, odrzuci aplikację.';

  @override
  String get certificatesRemoveAll => 'Usuń wszystkie certyfikaty';

  @override
  String get certificatesRemoveAllTitle => 'Usunąć wszystkie certyfikaty?';

  @override
  String get certificatesRemoveAllMessage =>
      'Aplikacja przestanie łączyć się z serwerami, które ich wymagają.';

  @override
  String get certificateRemoveConfirm => 'Usuń';

  @override
  String get scanApiKeyTitle => 'Zeskanuj klucz API';

  @override
  String get scanApiKeyHint => 'Skieruj aparat na kod QR z kluczem API';

  @override
  String get cameraPermissionTitle => 'Potrzebny dostęp do aparatu';

  @override
  String get cameraPermissionBody =>
      'Zezwól na dostęp do aparatu, aby skanować kody QR.';

  @override
  String get scannerTorch => 'Latarka';

  @override
  String get errMissingUrl => 'Podaj adres serwera';

  @override
  String get errMissingApiKey => 'Podaj klucz API';

  @override
  String get errMissingCredentials => 'Podaj login i hasło';

  @override
  String get errRequiresServerSetup =>
      'Serwer wymaga początkowej konfiguracji — dokończ ją w przeglądarce i wróć tutaj.';

  @override
  String get errServerUnreachable => 'Serwer nieosiągalny';

  @override
  String get errUnauthorized => 'Brak autoryzacji';

  @override
  String get errForbidden =>
      'Brak uprawnień — serwer odmówił wykonania tej akcji';

  @override
  String errForbiddenDetail(String reason) {
    return 'Brak uprawnień: $reason';
  }

  @override
  String get errApiKeyOwnerDisabled =>
      'Konto właściciela tego klucza API zostało wyłączone lub usunięte — klucz będzie odrzucany, dopóki to konto nie wróci.';

  @override
  String errBadResponse(int code) {
    return 'Serwer odpowiedział błędem $code';
  }

  @override
  String get errBadCertificate => 'Certyfikat serwera nie jest zaufany';

  @override
  String get errClientCertRefused =>
      'Serwer wymaga ważnego certyfikatu klienta';

  @override
  String get errConnection => 'Błąd połączenia';

  @override
  String get errMalformedResponse => 'Nieprawidłowa odpowiedź serwera';

  @override
  String get errNotBambuddy =>
      'Pod tym adresem nie ma serwera zgodnego z Bambuddy — sprawdź port i usuń ewentualną ścieżkę za nim.';

  @override
  String get errInvalidCredentials => 'Nieprawidłowy login lub hasło';

  @override
  String get errTwoFactorUnsupported =>
      'Konto wymaga 2FA — nieobsługiwane w tej wersji. Użyj klucza API (Ustawienia → API Keys na serwerze).';

  @override
  String get errTwoFactorCodeRejected =>
      'Zły kod — sprawdź go i spróbuj ponownie.';

  @override
  String get errTwoFactorChallengeExpired =>
      'Próba logowania wygasła — podaj hasło jeszcze raz, żeby dostać nowy kod.';

  @override
  String get errTwoFactorMethodUnavailable =>
      'Ta metoda nie jest dostępna na tym koncie — wybierz inną.';

  @override
  String get errTwoFactorEmailUnavailable =>
      'Serwer nie wysłał kodu — nie ma skonfigurowanej poczty albo konto nie ma adresu. Użyj innej metody.';

  @override
  String get errMissingTwoFactorCode => 'Wpisz kod';

  @override
  String get errApiKeyRejected =>
      'Klucz API odrzucony — sprawdź klucz i jego scope (wymagany can_read_status)';

  @override
  String get errTooManyAttempts =>
      'Za dużo prób — serwer blokuje logowanie na kilka minut. Odczekaj i spróbuj ponownie albo użyj klucza API.';

  @override
  String notifOngoingBody(int percent, String eta) {
    return '$percent% · ETA $eta';
  }

  @override
  String get demoSettingsSection => 'Demo';

  @override
  String get demoPrintingCountTitle => 'Drukarki w trakcie druku';

  @override
  String get demoPrintingCountDesc =>
      'Ile drukarek w demo drukuje jednocześnie — do zobaczenia, co kilka naraz robi z pulpitem i ze stałym powiadomieniem.';

  @override
  String notifOngoingMultiBody(String printer, int percent, String eta) {
    return '$printer ($percent% · ETA $eta)';
  }

  @override
  String notifOngoingMultiBodyNoEta(String printer, int percent) {
    return '$printer ($percent%)';
  }

  @override
  String get printFinishedTitle => 'Wydruk zakończony';

  @override
  String printFinishedBody(String name) {
    return '$name gotowe';
  }

  @override
  String get printFailedTitle => 'Wydruk nieudany';

  @override
  String printFailedBody(String name) {
    return '$name — błąd';
  }

  @override
  String get notifStartedTitle => 'Wydruk rozpoczęty';

  @override
  String notifStartedBody(String name) {
    return '$name rozpoczął drukowanie';
  }

  @override
  String get notifFirstLayerTitle => 'Pierwsza warstwa gotowa';

  @override
  String notifFirstLayerBody(String name) {
    return '$name ukończył pierwszą warstwę';
  }

  @override
  String notifMilestoneTitle(int percent) {
    return 'Wydrukowano $percent%';
  }

  @override
  String notifMilestoneBody(String name, int percent) {
    return '$name — postęp $percent%';
  }

  @override
  String get notifPlateTitle => 'Płyta niepusta';

  @override
  String notifPlateBody(String printer) {
    return '$printer wymaga zdjęcia wydruku przed kolejnym zadaniem';
  }

  @override
  String get notifOfflineTitle => 'Drukarka offline';

  @override
  String notifOfflineBody(String printer) {
    return '$printer utraciła połączenie';
  }

  @override
  String get notifErrorTitle => 'Błąd drukarki';

  @override
  String notifErrorBody(String printer, String detail) {
    return '$printer: $detail';
  }

  @override
  String get notifLowFilamentTitle => 'Niski filament';

  @override
  String notifLowFilamentBody(String printer, int percent) {
    return '$printer — pozostało $percent% filamentu';
  }

  @override
  String get notifHumidityTitle => 'Wysoka wilgotność AMS';

  @override
  String get notifHumidityHtTitle => 'Wysoka wilgotność AMS-HT';

  @override
  String notifHumidityBody(String printer, int value) {
    return '$printer — wilgotność AMS $value%';
  }

  @override
  String get notifBedCooledTitle => 'Stół wystygł';

  @override
  String notifBedCooledBody(String printer, int temp) {
    return '$printer — stół wystygł do $temp°C';
  }

  @override
  String get notifSettingsTitle => 'Powiadomienia';

  @override
  String get notifSettingsHint =>
      'Wybierz, które zdarzenia mają wywoływać powiadomienie. Zmiany działają od następnego uruchomienia monitoringu w tle.';

  @override
  String get notifMasterTitle => 'Powiadomienia o zdarzeniach';

  @override
  String get notifMasterDesc =>
      'Wyłącz, aby wyciszyć wszystkie alerty. Wiszące powiadomienie o postępie wydruku pozostaje.';

  @override
  String get notifEventsHeader => 'Zdarzenia';

  @override
  String get notifExtrasHeader => 'Szczegóły';

  @override
  String get notifFinishPhotoTitle => 'Zdjęcie skończonego wydruku';

  @override
  String get notifFinishPhotoDesc =>
      'Dokłada do powiadomienia o zakończeniu lub błędzie zdjęcie, które serwer robi po wydruku — gdy tylko dojdzie';

  @override
  String get alarmHeader => 'Alarm';

  @override
  String get alarmTitle => 'Budź mnie alarmem';

  @override
  String get alarmDesc => 'Dzwoni na ekranie blokady, aż go wyłączysz';

  @override
  String get alarmEvtFinished => 'Wydruk zakończony';

  @override
  String get alarmEvtFinishedDesc => 'Wydruk skończył się powodzeniem';

  @override
  String get alarmEvtBlocked => 'Wydruk zatrzymany przez błąd';

  @override
  String get alarmEvtBlockedDesc =>
      'Błąd wstrzymał lub przerwał wydruk albo wydruk się nie udał';

  @override
  String get alarmEvtDrying => 'Suszenie zakończone';

  @override
  String get alarmEvtDryingDesc => 'Cykl suszenia w AMS dobiegł końca';

  @override
  String get alarmWindowTitle => 'Tylko w wybranych godzinach';

  @override
  String get alarmWindowDesc => 'Poza tymi godzinami alarm nie dzwoni';

  @override
  String get alarmWindowFrom => 'Od';

  @override
  String get alarmWindowTo => 'Do';

  @override
  String alarmRingFor(int minutes) {
    return 'Dzwoni przez $minutes min';
  }

  @override
  String get alarmRingForDesc => 'Potem sam ucichnie';

  @override
  String alarmMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get alarmStop => 'Stop';

  @override
  String get alarmTest => 'Testuj alarm';

  @override
  String get alarmTestBody => 'Tak brzmi alarm';

  @override
  String get alarmTestFailed =>
      'Alarm nie mógł zadzwonić. Sprawdź, czy powiadomienia są włączone.';

  @override
  String get alarmFullScreenNeeded =>
      'Bez zgody alarm nie zasłoni ekranu blokady';

  @override
  String get alarmFullScreenAllow => 'Zezwól';

  @override
  String get alarmHoursHeader => 'Godziny';

  @override
  String get alarmLengthHeader => 'Jak długo';

  @override
  String get alarmSettingsSubtitle =>
      'Co go uruchamia, w jakich godzinach i na jak długo';

  @override
  String get alarmExcludedLocationsHeader => 'Wykluczone lokalizacje';

  @override
  String get alarmExcludedPrintersHeader => 'Wykluczone drukarki';

  @override
  String get alarmExcludeLocationDesc =>
      'Żadna drukarka stąd nie włączy alarmu';

  @override
  String get alarmExcludePrinterDesc => 'Ta drukarka nigdy nie włączy alarmu';

  @override
  String alarmExcludedWithLocation(String location) {
    return 'Wykluczona razem z lokalizacją $location';
  }

  @override
  String get notifThresholdsHeader => 'Progi';

  @override
  String get notifEvtStarted => 'Wydruk rozpoczęty';

  @override
  String get notifEvtStartedDesc => 'Gdy rozpoczyna się wydruk';

  @override
  String get notifEvtFinished => 'Wydruk zakończony';

  @override
  String get notifEvtFinishedDesc => 'Gdy wydruk zakończy się sukcesem';

  @override
  String get notifEvtFailed => 'Wydruk nieudany';

  @override
  String get notifEvtFailedDesc => 'Gdy wydruk się nie powiedzie';

  @override
  String get notifEvtFirstLayer => 'Pierwsza warstwa gotowa';

  @override
  String get notifEvtFirstLayerDesc => 'Gdy ukończy się pierwsza warstwa';

  @override
  String get notifEvtMilestones => 'Kamienie milowe postępu';

  @override
  String get notifEvtMilestonesDesc => 'Przy 25%, 50% i 75%';

  @override
  String get notifEvtPlate => 'Płyta niepusta';

  @override
  String get notifEvtPlateDesc =>
      'Gdy trzeba zdjąć wydruk przed kolejnym zadaniem';

  @override
  String get notifEvtOffline => 'Drukarka offline';

  @override
  String get notifEvtOfflineDesc => 'Gdy drukarka traci połączenie';

  @override
  String get notifEvtError => 'Błąd drukarki (HMS)';

  @override
  String get notifEvtErrorDesc => 'Gdy drukarka zgłosi błąd HMS';

  @override
  String get notifEvtLowFilament => 'Niski filament';

  @override
  String get notifEvtLowFilamentDesc =>
      'Gdy pozostały filament spadnie poniżej progu';

  @override
  String get notifEvtHumidity => 'Wysoka wilgotność AMS';

  @override
  String get notifEvtHumidityDesc => 'Gdy wilgotność AMS przekroczy próg';

  @override
  String get notifEvtBedCooled => 'Stół wystygł';

  @override
  String get notifEvtBedCooledDesc => 'Gdy stół wystygnie po wydruku';

  @override
  String notifBedCooledThreshold(int temp) {
    return 'Stół wystygł poniżej $temp°C';
  }

  @override
  String printPauseAtLayer(int layer) {
    return 'warstwa $layer';
  }

  @override
  String printPauseA11yIn(String duration, int layer) {
    return 'Następna pauza za $duration, na warstwie $layer';
  }

  @override
  String printPauseA11yLayer(int layer) {
    return 'Następna pauza na warstwie $layer';
  }

  @override
  String get serverSettingsPauseWarningSubtitle => 'Ile przed pauzą ostrzegać';

  @override
  String get pauseWarningTitle => 'Ostrzeżenie o pauzie';

  @override
  String pauseWarningLabel(String duration) {
    return 'Ostrzegaj $duration przed pauzą';
  }

  @override
  String get pauseWarningDesc =>
      'Ustawienie serwera: wyznacza też, kiedy ostrzega sam serwer, i obowiązuje na każdym urządzeniu.';

  @override
  String get notifEvtPauseUpcoming => 'Zbliża się pauza';

  @override
  String get notifEvtPauseUpcomingDesc =>
      'Ostrzega przed pauzą wstawioną w slicerze';

  @override
  String get notifPauseUpcomingTitle => 'Zbliża się pauza';

  @override
  String notifPauseUpcomingBody(String name, int minutes, int layer) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minut',
      few: '$minutes minuty',
      one: '$minutes minutę',
      zero: 'mniej niż minutę',
    );
    return '$name: pauza za $_temp0, warstwa $layer';
  }

  @override
  String notifHumidityThreshold(int value) {
    return 'Wilgotność AMS powyżej $value%';
  }

  @override
  String notifLowFilamentThreshold(int percent) {
    return 'Niski filament poniżej $percent%';
  }

  @override
  String get notifEventsMenu => 'Zdarzenia powiadomień';

  @override
  String get hmsViewInWiki => 'Otwórz w wiki Bambu';

  @override
  String hmsErrorsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count błędu',
      many: '$count błędów',
      few: '$count błędy',
      one: '1 błąd',
    );
    return '$_temp0';
  }

  @override
  String get hmsDismissAll => 'Odrzuć wszystkie';

  @override
  String get hmsDismissed => 'Błędy wyczyszczone na drukarce';

  @override
  String hmsStillReported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Drukarka nadal zgłasza $count błędu',
      many: 'Drukarka nadal zgłasza $count błędów',
      few: 'Drukarka nadal zgłasza $count błędy',
      one: 'Drukarka nadal zgłasza 1 błąd',
    );
    return '$_temp0';
  }

  @override
  String get hmsActionSent => 'Wysłano do drukarki';

  @override
  String get hmsActionNotAcknowledged =>
      'Drukarka nie potwierdziła akcji — sprawdź jej ekran';

  @override
  String get hmsStopConfirmTitle => 'Zatrzymać wydruk?';

  @override
  String hmsStopConfirmBody(String printer) {
    return '$printer porzuci bieżące zadanie. Tego nie da się cofnąć.';
  }

  @override
  String get hmsStopConfirmAction => 'Zatrzymaj wydruk';

  @override
  String get hmsActionResume => 'Wznów';

  @override
  String get hmsActionResumeDefects => 'Wznów mimo wad';

  @override
  String get hmsActionResumeSolved => 'Naprawione, wznów';

  @override
  String get hmsActionProblemSolvedResume => 'Naprawione, wznów';

  @override
  String get hmsActionFilamentLoadedResume => 'Załadowany, wznów';

  @override
  String get hmsActionProceed => 'Kontynuuj';

  @override
  String get hmsActionStopPrinting => 'Zatrzymaj';

  @override
  String get hmsActionIgnoreResume => 'Zignoruj i wznów';

  @override
  String get hmsActionIgnoreNoReminder => 'Zignoruj na stałe';

  @override
  String get hmsActionDontRemind => 'Nie przypominaj';

  @override
  String get hmsActionNoReminder => 'Ukryj ostrzeżenie';

  @override
  String get hmsActionFilamentExtruded => 'Wytłoczony';

  @override
  String get hmsActionRetryFilamentExtruded => 'Jeszcze nie, ponów';

  @override
  String get hmsActionContinue => 'Gotowe, kontynuuj';

  @override
  String get hmsActionRetrySolved => 'Naprawione, ponów';

  @override
  String get hmsActionDone => 'Gotowe';

  @override
  String get hmsActionRetry => 'Ponów';

  @override
  String get hmsActionResumePlain => 'Wznów';

  @override
  String get hmsActionConfirm => 'Potwierdź';

  @override
  String get hmsActionAbort => 'Przerwij';

  @override
  String get hmsActionOk => 'OK';

  @override
  String get hmsActionRecheck => 'Sprawdź';

  @override
  String get hmsActionTurnOffFireAlarm => 'Wyłącz alarm';

  @override
  String get hmsActionStopDrying => 'Zatrzymaj suszenie';

  @override
  String get hmsActionDisablePurification => 'Wyłącz oczyszczanie';

  @override
  String get batteryOptTitle => 'Niezawodne powiadomienia w tle';

  @override
  String get batteryOptBody =>
      'Aby powiadomienia o wydruku działały, gdy aplikacja jest w tle, zezwól Bambuddy na pracę bez ograniczeń baterii. Na telefonach Samsung to konieczne.';

  @override
  String get batteryOptAllow => 'Otwórz ustawienia';

  @override
  String get batteryOptLater => 'Później';

  @override
  String get batteryOptMenu => 'Powiadomienia w tle';

  @override
  String get notificationsReady => 'Powiadomienia są skonfigurowane';

  @override
  String get notificationsBlocked =>
      'Powiadomienia są wyłączone — włącz je w ustawieniach systemu';

  @override
  String get bgServiceTitle => 'Bambuddy';

  @override
  String get bgServiceText => 'Monitoruję drukarki';

  @override
  String get wearOngoingChannel => 'Postęp druku';

  @override
  String get bgMonitoringToggle => 'Monitorowanie w tle';

  @override
  String get bgMonitoringSubtitle =>
      'Śledź wydruki, gdy aplikacja jest zamknięta. Pokazuje stałe powiadomienie.';

  @override
  String get bgMonitoringOn => 'Monitorowanie w tle włączone';

  @override
  String get bgMonitoringOff => 'Monitorowanie w tle wyłączone';

  @override
  String get navDashboard => 'Drukarki';

  @override
  String get navQueue => 'Kolejka';

  @override
  String get navArchive => 'Archiwum';

  @override
  String get navMaintenance => 'Konserwacja';

  @override
  String get navFilaments => 'Filamenty';

  @override
  String get inventoryEmpty => 'Brak szpul w magazynie';

  @override
  String get inventoryNoMatches => 'Brak filamentów pasujących do wyszukiwania';

  @override
  String get inventorySearchHint => 'Szukaj: ID, materiał, marka, kolor…';

  @override
  String get inventoryLowStock => 'Mało';

  @override
  String get inventoryFilters => 'Filtry';

  @override
  String get inventoryFilterStatus => 'Status';

  @override
  String get inventoryStatusActive => 'Aktywne';

  @override
  String get inventoryStatusArchived => 'Archiwum';

  @override
  String get inventoryFilterStock => 'Zapas';

  @override
  String get inventoryStockAll => 'Wszystkie';

  @override
  String get inventoryStockLow => 'Mało';

  @override
  String get inventoryFilterMaterial => 'Materiał';

  @override
  String get inventoryFilterBrand => 'Marka';

  @override
  String get inventoryFiltersClear => 'Wyczyść';

  @override
  String get inventorySortLabel => 'Sortuj wg';

  @override
  String get inventorySortStandard => 'Domyślnie';

  @override
  String get inventorySortUsage => 'Zużycie';

  @override
  String get inventorySortAdded => 'Data dodania';

  @override
  String get inventorySortPrice => 'Cena/kg';

  @override
  String get inventorySortId => 'ID';

  @override
  String inventorySpoolCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count szpul',
      few: '$count szpule',
      one: '$count szpula',
    );
    return '$_temp0';
  }

  @override
  String inventoryRemaining(String grams) {
    return 'zostało $grams g';
  }

  @override
  String inventoryTotalConsumed(String weight) {
    return 'zużyto $weight';
  }

  @override
  String inventoryOfTotal(int total) {
    return 'z $total g';
  }

  @override
  String get inventoryLocation => 'Lokalizacja';

  @override
  String get inventoryNozzleTemp => 'Temp. dyszy';

  @override
  String get inventoryNote => 'Notatka';

  @override
  String get inventoryTag => 'Tag';

  @override
  String get inventoryUsageHistory => 'Historia zużycia';

  @override
  String get inventoryUsageEmpty => 'Brak zapisanego zużycia';

  @override
  String inventoryUsageWeight(String grams) {
    return '$grams g';
  }

  @override
  String get inventoryKProfiles => 'Kalibracja (K)';

  @override
  String inventoryKProfileLine(String nozzle, String k) {
    return '$nozzle mm · K $k';
  }

  @override
  String get inventoryAddSpool => 'Dodaj szpulę';

  @override
  String inventoryAddSpools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'szpuli',
      many: 'szpul',
      few: 'szpule',
      one: 'szpulę',
    );
    return 'Dodaj $count $_temp0';
  }

  @override
  String get inventoryNewSpool => 'Nowa szpula';

  @override
  String get inventoryEditSpool => 'Edytuj szpulę';

  @override
  String get inventorySave => 'Zapisz';

  @override
  String get inventoryQuantityHint => 'Dodaj naraz kilka identycznych szpul';

  @override
  String get inventoryEdit => 'Edytuj';

  @override
  String get inventoryDuplicate => 'Duplikuj';

  @override
  String get inventoryDelete => 'Usuń';

  @override
  String get inventoryArchive => 'Archiwizuj';

  @override
  String get inventoryRestore => 'Przywróć';

  @override
  String get inventoryResetUsage => 'Resetuj zużycie';

  @override
  String get inventoryFieldSlicerPreset => 'Profil slicera';

  @override
  String get inventorySlicerPresetHint =>
      'Profil druku, z jakim dodawana jest szpula';

  @override
  String get inventorySlicerPresetNone => 'Brak profilu';

  @override
  String get inventorySlicerPresetSearch => 'Szukaj profili…';

  @override
  String get inventorySlicerPresetUnavailable =>
      'Brak dostępnych profili slicera. Włącz krojenie na serwerze (i połącz Bambu Cloud, aby mieć profile z chmury).';

  @override
  String get inventorySectionPrinterPresets => 'Presety wg modelu drukarki';

  @override
  String get inventoryPrinterPresetsHint =>
      'Wybór tutaj wygrywa z presetem szpuli.';

  @override
  String get inventoryPrinterPresetDefault => 'Jak na szpuli';

  @override
  String inventoryPrinterPresetNozzle(String model, String diameter) {
    return '$model · dysza $diameter';
  }

  @override
  String get inventoryPrinterPresetsLoadFailed =>
      'Nie odczytano — zapis ich nie ruszy.';

  @override
  String inventoryProfileDefaultPrefilled(String product) {
    return 'Wypełniono z ustawień domyślnych dla $product';
  }

  @override
  String get inventoryProfileDefaultUse => 'Użyj jako domyślnych';

  @override
  String inventoryProfileDefaultFor(String product) {
    return 'dla $product';
  }

  @override
  String get inventoryProfileDefaultNeedsMaterial => 'Najpierw podaj materiał';

  @override
  String get inventoryProfileDefaultScope => 'Dotyczy';

  @override
  String get inventoryProfileDefaultAllColors => 'Wszystkie kolory';

  @override
  String inventoryProfileDefaultColorOnly(String color) {
    return 'Tylko $color';
  }

  @override
  String get inventoryProfileDefaultSaveFailed =>
      'Szpula zapisana, ustawienia domyślne — nie.';

  @override
  String get serverSettingsProfileDefaultsSubtitle =>
      'Od czego startują nowe szpule';

  @override
  String get profileDefaultsTitle => 'Ustawienia domyślne profili';

  @override
  String get profileDefaultsDescription =>
      'Zapisz je przełącznikiem „Użyj jako domyślnych” w formularzu szpuli. Zastosowanie uzupełnia tylko to, czego szpulom brakuje.';

  @override
  String get profileDefaultsEmpty => 'Nie zapisano jeszcze ustawień domyślnych';

  @override
  String get profileDefaultsApply => 'Zastosuj do szpul';

  @override
  String profileDefaultsApplied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Uzupełniono $count szpul',
      few: 'Uzupełniono $count szpule',
      one: 'Uzupełniono $count szpulę',
      zero: 'Żadna szpula tego nie potrzebowała',
    );
    return '$_temp0';
  }

  @override
  String get profileDefaultsDeleteTitle => 'Usunąć te ustawienia domyślne?';

  @override
  String profileDefaultsDeleteBody(String product) {
    return '$product: nowe szpule przestaną z nich startować. Szpule, które już je dostały, je zachowują.';
  }

  @override
  String profileDefaultsModelPresets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count presetów wg modelu',
      few: '$count presety wg modelu',
      one: '$count preset wg modelu',
    );
    return '$_temp0';
  }

  @override
  String profileDefaultsKProfiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count profili K',
      few: '$count profile K',
      one: '$count profil K',
    );
    return '$_temp0';
  }

  @override
  String get inventoryFieldMaterial => 'Materiał';

  @override
  String get inventoryFieldBrand => 'Marka';

  @override
  String get inventoryFieldSubtype => 'Wariant';

  @override
  String get inventoryFieldColorName => 'Nazwa koloru';

  @override
  String get inventoryFieldColorHex => 'Kolor (hex)';

  @override
  String get inventoryFieldLabelWeight => 'Waga szpuli (g)';

  @override
  String get inventoryFieldCostPerKg => 'Cena za kg';

  @override
  String get inventoryFieldLowStock => 'Próg niskiego zapasu (%)';

  @override
  String get inventoryFieldLocation => 'Miejsce przechowywania';

  @override
  String get inventoryFieldNote => 'Notatka';

  @override
  String get inventoryFieldRequired => 'Wymagane';

  @override
  String get inventoryFieldInvalidNumber => 'Podaj liczbę';

  @override
  String inventoryFieldRange(int min, int max) {
    return 'Podaj wartość od $min do $max';
  }

  @override
  String get inventoryFieldNegative => 'Podaj wartość 0 lub większą';

  @override
  String get inventorySectionFilament => 'Filament';

  @override
  String get inventorySectionColor => 'Kolor';

  @override
  String get inventorySectionAdditional => 'Dodatkowe';

  @override
  String get inventoryFieldEmptySpoolWeight => 'Waga pustej szpuli (g)';

  @override
  String get inventoryCoreWeightSelect => 'Wybierz…';

  @override
  String get inventoryCoreWeightSearch => 'Szukaj szpul…';

  @override
  String get inventoryFieldRemainingWeight => 'Pozostała waga (g)';

  @override
  String get inventoryFieldMeasuredWeight => 'Zmierzona waga (g)';

  @override
  String get inventoryFieldCategory => 'Kategoria';

  @override
  String get inventoryFieldMaterialNumber => 'Numer materiałowy';

  @override
  String get inventoryMaterialNumberHint =>
      'Wspólny dla wszystkich szpul tego produktu.';

  @override
  String get inventorySpoolmanCannotClear =>
      'Spoolman nie pozwala usunąć tej wartości. Zmień ją na inną.';

  @override
  String get inventoryFieldExtraColors => 'Dodatkowe kolory';

  @override
  String get inventoryExtraColorsHint => '2–8 hexów koloru, po przecinku';

  @override
  String get inventoryFieldEffect => 'Efekt';

  @override
  String get inventoryEffectNone => 'Brak';

  @override
  String get inventoryColorCatalog => 'Katalog kolorów';

  @override
  String get inventoryColorSearchHint => 'Szukaj kolorów…';

  @override
  String get inventoryColorPickTitle => 'Wybierz kolor';

  @override
  String get inventoryColorSelect => 'Wybierz';

  @override
  String get inventoryColorNone => 'Brak koloru';

  @override
  String get inventoryLowStockHint => 'Puste = próg globalny';

  @override
  String inventoryRemainingOfLabel(int total) {
    return 'z $total g';
  }

  @override
  String get inventoryDeleteTitle => 'Usunąć szpulę?';

  @override
  String inventoryDeleteConfirm(String name) {
    return 'Trwale usunąć $name? Tej operacji nie można cofnąć.';
  }

  @override
  String get inventoryResetUsageConfirm =>
      'Wyzerować licznik zużytego filamentu? Kolejne wydruki znów będą liczone od zera — pozostała waga zostaje bez zmian.';

  @override
  String get inventorySpoolCreated => 'Dodano szpulę';

  @override
  String inventorySpoolsCreated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'szpuli',
      many: 'szpul',
      few: 'szpule',
      one: 'szpulę',
    );
    return 'Dodano $count $_temp0';
  }

  @override
  String get inventorySpoolUpdated => 'Zaktualizowano szpulę';

  @override
  String get inventorySpoolDeleted => 'Usunięto szpulę';

  @override
  String get inventorySpoolArchived => 'Zarchiwizowano szpulę';

  @override
  String get inventorySpoolRestored => 'Przywrócono szpulę';

  @override
  String get inventoryUsageReset => 'Wyzerowano licznik';

  @override
  String get inventoryUnassign => 'Odepnij';

  @override
  String get inventoryAssign => 'Przypisz do slotu';

  @override
  String get inventoryAssignPrinter => 'Drukarka';

  @override
  String get inventoryAssignNoPrinters => 'Brak dostępnych drukarek';

  @override
  String get inventorySlotAms => 'Slot AMS';

  @override
  String get inventoryAssignUnit => 'Jednostka AMS';

  @override
  String get inventoryAssignSlot => 'Slot';

  @override
  String get inventoryAssignInput => 'Wejście';

  @override
  String get inventoryAssignExtruder => 'Ekstruder';

  @override
  String get inventoryAssignExternalHint =>
      'Przypisze do zewnętrznego uchwytu szpuli';

  @override
  String get inventoryAssignConfirm => 'Przypisz';

  @override
  String get inventoryAssignTitle => 'Przypisz szpulę';

  @override
  String get inventoryAssignCurrent => 'Obecnie w tym slocie';

  @override
  String get inventoryAssignPick => 'Wybierz szpulę';

  @override
  String get inventoryTagBound =>
      'Szpula w tym slocie ma czip, więc jest wiązana po tagu, a nie przypisywana tutaj.';

  @override
  String get inventoryReassignTitle => 'Przenieść szpulę?';

  @override
  String inventoryReassignMessage(String slot) {
    return 'Ta szpula jest teraz w $slot. Zostanie stamtąd odpięta i przypisana do tego slotu.';
  }

  @override
  String get inventoryReassignAction => 'Przenieś';

  @override
  String get inventorySpoolAssigned => 'Szpula przypisana';

  @override
  String get inventorySpoolUnassigned => 'Szpula odpięta';

  @override
  String get inventoryFromSlot => 'Dodaj do magazynu';

  @override
  String get inventoryFromSlotHint =>
      'Zapisz szpulę z czipem, którą drukarka widzi w tym slocie';

  @override
  String get inventoryFromSlotDone => 'Szpula dodana i przypisana do slotu';

  @override
  String get inventoryFromSlotNoTag =>
      'Drukarka nie widzi już w tym slocie szpuli z czipem';

  @override
  String get inventoryFromSlotOffline =>
      'Drukarka nie jest połączona, więc nie powie, co jest w slocie';

  @override
  String get inventoryFromSlotUnsupported =>
      'Ta wersja serwera nie potrafi dodać szpuli prosto ze slotu';

  @override
  String get inventoryScanSpool => 'Skanuj QR';

  @override
  String get inventoryScanTitle => 'Skanuj kod QR szpuli';

  @override
  String get inventoryScanHint => 'Skieruj aparat na kod QR szpuli';

  @override
  String inventoryScanNotFound(int id) {
    return 'Nie znaleziono szpuli #$id';
  }

  @override
  String inventorySelectedCount(int count) {
    return 'Zaznaczono: $count';
  }

  @override
  String get inventorySelectAll => 'Zaznacz wszystkie';

  @override
  String inventoryBulkArchiveTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'szpul',
      few: 'szpule',
      one: 'szpulę',
    );
    return 'Zarchiwizować $_temp0?';
  }

  @override
  String get inventoryBulkArchiveBody =>
      'Znikną z listy aktywnych. Możesz je później przywrócić.';

  @override
  String inventoryBulkRestoreTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'szpul',
      few: 'szpule',
      one: 'szpulę',
    );
    return 'Przywrócić $_temp0?';
  }

  @override
  String get inventoryBulkRestoreBody => 'Wrócą na listę aktywnych.';

  @override
  String inventoryBulkDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'szpul',
      few: 'szpule',
      one: 'szpulę',
    );
    return 'Usunąć $_temp0?';
  }

  @override
  String get inventoryBulkDeleteBody =>
      'Trwale je usuwa — tej operacji nie da się cofnąć.';

  @override
  String inventoryBulkResetTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count szpul',
      one: 'szpuli',
    );
    return 'Zresetować zużycie $_temp0?';
  }

  @override
  String get inventoryBulkResetBody =>
      'Ich liczniki zużytego filamentu wrócą do zera. Pozostałe wagi zostają bez zmian.';

  @override
  String inventoryBulkDone(int count) {
    return 'Zaktualizowano: $count';
  }

  @override
  String inventoryBulkPartial(int ok, int failed) {
    return 'Udało się: $ok, błędów: $failed';
  }

  @override
  String inventoryBulkSkipped(int ok, int skipped) {
    return 'Udało się: $ok, już tak było: $skipped';
  }

  @override
  String inventoryBulkPartialSkipped(int ok, int skipped, int failed) {
    return 'Udało się: $ok, już tak było: $skipped, błędów: $failed';
  }

  @override
  String get inventoryBulkEdit => 'Edytuj pola';

  @override
  String inventoryBulkEditTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count szpul',
      one: 'szpuli',
    );
    return 'Edycja $_temp0';
  }

  @override
  String get inventoryBulkEditHint =>
      'Zmieniają się tylko pola, które wypełnisz. Reszta zostaje bez zmian.';

  @override
  String get inventoryBulkEditUnchanged => 'Bez zmian';

  @override
  String inventoryBulkEditApply(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count szpul',
      one: 'szpuli',
    );
    return 'Zastosuj do $_temp0';
  }

  @override
  String inventoryBulkEditConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'szpul',
      few: 'szpule',
      one: 'szpulę',
    );
    return 'Zmienić $_temp0?';
  }

  @override
  String inventoryBulkEditConfirmBody(int fields) {
    String _temp0 = intl.Intl.pluralLogic(
      fields,
      locale: localeName,
      other: '$fields pól',
      few: '$fields pola',
      one: 'Jedno pole',
    );
    return '$_temp0 zostanie nadpisane w każdej wybranej szpuli.';
  }

  @override
  String get inventoryBulkEditUnsupported =>
      'Ten serwer jest za stary na edycję masową. Zaktualizuj serwer albo edytuj szpule pojedynczo.';

  @override
  String get inventoryBulkEditConfirmSuppliers =>
      'Dostawcy zostaną dopisani do każdej wybranej szpuli.';

  @override
  String get inventoryApply => 'Zastosuj';

  @override
  String get inventoryLabelsTitle => 'Drukuj etykiety szpul';

  @override
  String get inventoryLabelsPrint => 'Drukuj etykiety';

  @override
  String get inventoryLabelsPrintAll => 'Drukuj etykiety wszystkich';

  @override
  String get inventoryClimateTitle => 'Warunki przechowywania';

  @override
  String get inventoryClimateTitleAlerting =>
      'Warunki przechowywania: poza zakresem alertu';

  @override
  String get inventoryClimateSource =>
      'Serwer odczytuje je z Home Assistant. Czujniki przypisuje się do miejsca w interfejsie webowym Bambuddy.';

  @override
  String get inventoryClimateNoReading => 'brak odczytu';

  @override
  String inventoryClimateReading(String name, String value) {
    return '$name: $value';
  }

  @override
  String inventoryClimateReadingAlerting(String name, String value) {
    return '$name: $value, poza zakresem alertu';
  }

  @override
  String inventoryClimateReadingStale(String name, String value) {
    return '$name: $value, czujnik nieosiągalny';
  }

  @override
  String get inventoryLabelsSearchHint => 'Szukaj: nazwa, marka lub #ID';

  @override
  String get inventoryLabelsPickSpools =>
      'Wybierz szpule do wydrukowania etykiet:';

  @override
  String get inventoryLabelsMaterial => 'Materiał:';

  @override
  String get inventoryLabelsAllMaterials => 'Wszystkie';

  @override
  String get inventoryLabelsSort => 'Sortuj:';

  @override
  String get inventoryLabelsSortById => 'Po ID';

  @override
  String get inventoryLabelsSortByColor => 'Po kolorze';

  @override
  String get inventoryLabelsSelectVisible => 'Zaznacz widoczne';

  @override
  String get inventoryLabelsDeselectVisible => 'Odznacz widoczne';

  @override
  String get inventoryLabelsClearAll => 'Wyczyść';

  @override
  String get inventoryLabelsNoMatches =>
      'Żadna szpula nie pasuje do wyszukiwania ani filtra.';

  @override
  String get inventoryLabelsMonochrome =>
      'Monochromatycznie (drukarka czarno-biała)';

  @override
  String get inventoryLabelsMonochromeHint =>
      'Pomija próbkę koloru i poszerza tekst';

  @override
  String get inventoryLabelsShare => 'Udostępnij PDF zamiast drukować';

  @override
  String get inventoryLabelsPickTemplate => 'Na czym drukujesz?';

  @override
  String inventoryLabelsTooMany(int max) {
    return 'Wybierz maksymalnie $max szpul na jeden wydruk';
  }

  @override
  String get inventoryLabelsFailed => 'Nie udało się wygenerować etykiet';

  @override
  String get inventoryLabelsAmsSmall => 'Uchwyt AMS — mały (74 × 33 mm)';

  @override
  String get inventoryLabelsAmsSmallHint =>
      'Jedna na stronę; pasuje do etykiety z modelu MakerWorld 752566.';

  @override
  String get inventoryLabelsAmsLarge => 'Uchwyt AMS — duży (75 × 55 mm)';

  @override
  String get inventoryLabelsAmsLargeHint =>
      'Jedna na stronę; pasuje do wersji z wkładką z kartonu tego samego uchwytu.';

  @override
  String get inventoryLabelsBox40 => 'Etykieta pudełkowa (40 × 30 mm)';

  @override
  String get inventoryLabelsBox40Hint =>
      'Jedna na stronę; typowy rozmiar rolki DK/Brother, dobra na woreczki i pojemniki.';

  @override
  String get inventoryLabelsBox62 => 'Etykieta pudełkowa (62 × 29 mm)';

  @override
  String get inventoryLabelsBox62Hint =>
      'Jedna na stronę; pod Brother PT/QL i małe etykiety Dymo.';

  @override
  String get inventoryLabelsAveryL7160 =>
      'Avery L7160 — arkusz A4 (38,1 × 63,5 mm × 21)';

  @override
  String get inventoryLabelsAveryL7160Hint =>
      'Arkusze europejskie; 21 etykiet na stronie A4.';

  @override
  String get inventoryLabelsAvery5160 =>
      'Avery 5160 — arkusz US Letter (25,4 × 66,7 mm × 30)';

  @override
  String get inventoryLabelsAvery5160Hint =>
      'Arkusze amerykańskie; 30 etykiet na stronie Letter.';

  @override
  String get inventoryLabelsStartTitle => 'Pierwsza wolna etykieta';

  @override
  String get inventoryLabelsStartHint =>
      'Dotknij pola, w którym ma się wydrukować pierwsza etykieta — wcześniejsze zostaną puste, więc napoczęty arkusz da się dokończyć zamiast zaczynać nowy.';

  @override
  String inventoryLabelsStartSlot(int position) {
    return 'Pozycja $position';
  }

  @override
  String get labelSheetCustom => 'Własny arkusz';

  @override
  String get labelSheetCustomHint => 'Własna strona, rozmiar etykiety i siatka';

  @override
  String get labelSheetSavedTitle => 'Zapisane szablony';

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
      other: '$count etykiety',
      many: '$count etykiet',
      few: '$count etykiety',
      one: '$count etykieta',
    );
    return '$page · $width × $height mm · $_temp0 ($columns × $rows)';
  }

  @override
  String get labelSheetPageA4 => 'A4';

  @override
  String get labelSheetPageLetter => 'Letter';

  @override
  String get labelSheetPage => 'Strona';

  @override
  String get labelSheetLabelWidth => 'Szerokość etykiety, mm';

  @override
  String get labelSheetLabelHeight => 'Wysokość etykiety, mm';

  @override
  String get labelSheetColumns => 'Kolumny';

  @override
  String get labelSheetRows => 'Wiersze';

  @override
  String get labelSheetTopMargin => 'Margines górny, mm';

  @override
  String get labelSheetLeftMargin => 'Margines lewy, mm';

  @override
  String get labelSheetColumnGap => 'Odstęp między kolumnami, mm';

  @override
  String get labelSheetRowGap => 'Odstęp między wierszami, mm';

  @override
  String get labelSheetIncomplete => 'Wpisz liczbę w każde pole.';

  @override
  String labelSheetTooSmall(int minWidth, int minHeight) {
    return 'Etykieta musi mieć co najmniej $minWidth mm szerokości i $minHeight mm wysokości.';
  }

  @override
  String labelSheetTooLong(int max) {
    return 'Rozmiary, marginesy i odstępy mogą mieć najwyżej $max mm.';
  }

  @override
  String labelSheetColumnsRange(int max) {
    return 'Liczba kolumn musi być całkowita, od 1 do $max.';
  }

  @override
  String labelSheetRowsRange(int max) {
    return 'Liczba wierszy musi być całkowita, od 1 do $max.';
  }

  @override
  String get labelSheetNegative => 'Marginesy i odstępy nie mogą być ujemne.';

  @override
  String labelSheetTooWide(String size, String page) {
    return 'Etykiety razem z lewym marginesem mają $size mm szerokości, a strona tylko $page mm.';
  }

  @override
  String labelSheetTooTall(String size, String page) {
    return 'Etykiety razem z górnym marginesem mają $size mm wysokości, a strona tylko $page mm.';
  }

  @override
  String get labelSheetUse => 'Użyj tego arkusza';

  @override
  String get labelSheetName => 'Nazwa szablonu';

  @override
  String get labelSheetNameTaken => 'Szablon o tej nazwie już istnieje.';

  @override
  String get labelSheetSaveAs => 'Zapisz jako szablon';

  @override
  String get labelSheetSaveChanges => 'Zapisz zmiany';

  @override
  String get labelSheetDelete => 'Usuń szablon';

  @override
  String labelSheetSaved(String name) {
    return 'Zapisano szablon „$name”';
  }

  @override
  String labelSheetDeleted(String name) {
    return 'Usunięto szablon „$name”';
  }

  @override
  String labelSheetDeleteTitle(String name) {
    return 'Usunąć „$name”?';
  }

  @override
  String get labelSheetDeleteBody =>
      'Etykiety wydrukowane wcześniej zostają bez zmian.';

  @override
  String get labelSheetEdit => 'Edytuj szablon';

  @override
  String get labelSheetSaveAsNew => 'Zapisz jako nowy';

  @override
  String labelPngTooLarge(int maxPages, int dpi, int pages) {
    return 'PNG ma limit $maxPages stron arkusza przy $dpi dpi, a ten wydruk potrzebuje $pages. Użyj PDF, niższej rozdzielczości albo mniej szpul.';
  }

  @override
  String get maintenanceEmpty => 'Brak danych o konserwacji';

  @override
  String maintenanceTotalHours(int hours) {
    return '$hours h łącznie';
  }

  @override
  String maintenanceDueBadge(int count) {
    return '$count zaległe';
  }

  @override
  String maintenanceDueIn(String duration) {
    return 'Za $duration';
  }

  @override
  String maintenanceOverdueBy(String duration) {
    return 'Przeterminowane o $duration';
  }

  @override
  String get maintenancePerform => 'Oznacz wykonane';

  @override
  String get maintenancePerformConfirm =>
      'Zresetować licznik dla tej czynności konserwacji?';

  @override
  String get maintenanceNotesHint => 'Notatka (opcjonalnie)';

  @override
  String get maintenanceHistory => 'Historia';

  @override
  String get maintenanceHistoryEmpty => 'Brak historii';

  @override
  String get maintenanceDone => 'Konserwacja oznaczona jako wykonana';

  @override
  String get maintenanceSaved => 'Zapisano';

  @override
  String get maintenanceSettingsTitle => 'Ustawienia konserwacji';

  @override
  String get maintenanceOverridesTitle => 'Nadpisania interwałów';

  @override
  String get maintenanceOverridesSubtitle =>
      'Wycisz zadania lub dostosuj interwały per drukarka';

  @override
  String get maintenanceMute => 'Wycisz';

  @override
  String get maintenanceUnmute => 'Wznów';

  @override
  String get maintenanceMuted => 'Zadanie wyciszone';

  @override
  String get maintenanceUnmuted => 'Zadanie wznowione';

  @override
  String get maintenanceEditInterval => 'Edytuj interwał';

  @override
  String get maintenanceResetInterval => 'Przywróć domyślny';

  @override
  String get maintenanceTypesTitle => 'Typy konserwacji';

  @override
  String get maintenanceTypesSubtitle => 'Typy systemowe i własne zadania';

  @override
  String get maintenanceRestoreDefaults => 'Przywróć domyślne';

  @override
  String get maintenanceRestoreConfirm =>
      'Przywrócić wszystkie ukryte domyślne typy konserwacji?';

  @override
  String get maintenanceAddType => 'Dodaj własny typ';

  @override
  String get maintenanceEditType => 'Edytuj typ';

  @override
  String get maintenanceSystemType => 'Systemowy';

  @override
  String maintenanceEveryHours(int count) {
    return 'Co $count h';
  }

  @override
  String maintenanceEveryDays(int count) {
    return 'Co $count dni';
  }

  @override
  String get maintenanceDeleteTypeTitle => 'Usunąć typ konserwacji?';

  @override
  String maintenanceDeleteTypeConfirm(String name) {
    return 'Usunąć „$name\"? Tej operacji nie można cofnąć.';
  }

  @override
  String maintenanceHideTypeConfirm(String name) {
    return 'Ukryć domyślny typ „$name\"? Możesz go później przywrócić.';
  }

  @override
  String get maintenanceFieldName => 'Nazwa';

  @override
  String get maintenanceFieldNameHint => 'np. Wymiana filtra HEPA';

  @override
  String get maintenanceFieldIntervalType => 'Typ interwału';

  @override
  String get maintenanceFieldInterval => 'Interwał';

  @override
  String get maintenanceIntervalHours => 'Godziny druku';

  @override
  String get maintenanceIntervalDays => 'Dni';

  @override
  String get maintenanceIntervalInvalid => 'Podaj wartość ≥ 1';

  @override
  String get maintenanceFieldIcon => 'Ikona';

  @override
  String get maintenanceFieldDocLink => 'Link do dokumentacji (opcjonalnie)';

  @override
  String get maintenanceAssignPrinters => 'Przypisz do drukarek';

  @override
  String get maintenanceSelectPrinter => 'Wybierz co najmniej jedną drukarkę';

  @override
  String get notifEvtMaintenance => 'Konserwacja zaległa';

  @override
  String get notifEvtMaintenanceDesc =>
      'Gdy czynność konserwacji staje się przeterminowana';

  @override
  String get maintenanceNotifTitle => 'Konserwacja zaległa';

  @override
  String maintenanceNotifBody(String printer, String task) {
    return '$printer: $task';
  }

  @override
  String get maintenanceReminderTitle => 'Przypomnienie o konserwacji';

  @override
  String maintenanceReminderBody(String printer, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'zaległych czynności',
      many: 'zaległych czynności',
      few: 'zaległe czynności',
      one: 'zaległą czynność',
    );
    return '$printer ma $count $_temp0 konserwacji';
  }

  @override
  String get maintenanceNotifAction => 'Oznacz wykonane';

  @override
  String get menuStatistics => 'Statystyki';

  @override
  String get statsTitle => 'Statystyki';

  @override
  String get statsRangeAllTime => 'Cały okres';

  @override
  String get statsRangeLast7Days => 'Ostatnie 7 dni';

  @override
  String get statsRangeLast30Days => 'Ostatnie 30 dni';

  @override
  String get statsRangeLast90Days => 'Ostatnie 90 dni';

  @override
  String get statsRangeThisYear => 'Ten rok';

  @override
  String get statsRangeCustom => 'Własny zakres';

  @override
  String get statsEmpty => 'Brak wydruków w tym okresie';

  @override
  String get statsLoadFailed => 'Nie udało się wczytać statystyk';

  @override
  String get statsOverview => 'Przegląd';

  @override
  String get statsTotalPrints => 'Wydruki łącznie';

  @override
  String get statsPrintTime => 'Czas druku';

  @override
  String get statsFilamentUsed => 'Zużyty filament';

  @override
  String get statsFilamentCost => 'Koszt filamentu';

  @override
  String get statsEnergyUsed => 'Zużyta energia';

  @override
  String get statsEnergyCost => 'Koszt energii';

  @override
  String get statsWearCost => 'Koszt zużycia';

  @override
  String get statsTotalCost => 'Koszt łącznie';

  @override
  String get statsEnergyWarmingUp => 'Dane o energii dopiero się zbierają';

  @override
  String get statsSuccessRate => 'Skuteczność';

  @override
  String statsSuccessful(int count) {
    return 'Udane: $count';
  }

  @override
  String statsFailed(int count) {
    return 'Nieudane: $count';
  }

  @override
  String statsCancelled(int count) {
    return 'Anulowane: $count';
  }

  @override
  String get statsAllUsers => 'Wszyscy użytkownicy';

  @override
  String get statsNoUser => 'Brak użytkownika (system)';

  @override
  String get statsTimeAccuracy => 'Dokładność czasu';

  @override
  String get statsTimeAccuracyHint => '100% = idealny szacunek';

  @override
  String get statsByPrinter => 'Wydruki wg drukarki';

  @override
  String statsPrintsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wydruku',
      many: '$count wydruków',
      few: '$count wydruki',
      one: '$count wydruk',
    );
    return '$_temp0';
  }

  @override
  String statsHours(String hours) {
    return '$hours h';
  }

  @override
  String statsPrinterFallback(String id) {
    return 'Drukarka #$id';
  }

  @override
  String get statsMetricWeight => 'Waga';

  @override
  String get statsMetricPrints => 'Wydruki';

  @override
  String get statsMetricTime => 'Czas';

  @override
  String get statsFailureAnalysis => 'Analiza niepowodzeń';

  @override
  String statsFailedOfTotal(int failed, int total) {
    return '$failed / $total wydruków nieudanych';
  }

  @override
  String get statsTopFailureReasons => 'Najczęstsze powody';

  @override
  String get statsNoFailures => 'Brak niepowodzeń w tym okresie';

  @override
  String get statsPrintActivity => 'Aktywność wydruków';

  @override
  String get statsHeatmapLess => 'Mniej';

  @override
  String get statsHeatmapMore => 'Więcej';

  @override
  String get statsRecords => 'Rekordy';

  @override
  String get statsLongestPrint => 'Najdłuższy wydruk';

  @override
  String get statsHeaviestPrint => 'Najcięższy wydruk';

  @override
  String get statsMostExpensive => 'Najdroższy';

  @override
  String get statsBusiestDay => 'Najbardziej zajęty dzień';

  @override
  String get statsSuccessStreak => 'Seria sukcesów';

  @override
  String statsConsecutive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count z rzędu',
      one: '$count z rzędu',
    );
    return '$_temp0';
  }

  @override
  String get statsFilamentTrends => 'Trendy filamentu';

  @override
  String get statsPeriodFilament => 'Filament w okresie';

  @override
  String get statsPeriodCost => 'Koszt w okresie';

  @override
  String get statsAvgPerPrint => 'Średnio na wydruk';

  @override
  String get statsUsageOverTime => 'Zużycie w czasie';

  @override
  String get statsEnergyOverTime => 'Energia w czasie';

  @override
  String get statsMostEnergy => 'Najwięcej energii';

  @override
  String statsKwh(String value) {
    return '$value kWh';
  }

  @override
  String get statsByMaterialTitle => 'Wg materiału';

  @override
  String get statsSuccessByMaterial => 'Skuteczność wg materiału';

  @override
  String get statsColorDistribution => 'Rozkład kolorów';

  @override
  String get statsColorShareHint => 'Udział zużytego filamentu, wagowo';

  @override
  String statsColorsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count koloru',
      many: '$count kolorów',
      few: '$count kolory',
      one: '$count kolor',
    );
    return '$_temp0';
  }

  @override
  String statsMoreCount(int count) {
    return '+$count więcej';
  }

  @override
  String get statsPrintDuration => 'Czas trwania wydruku';

  @override
  String get statsPrintHabits => 'Nawyki drukowania';

  @override
  String get statsPrintTimeOfDay => 'Pora dnia wydruku';

  @override
  String get aboutMenu => 'O aplikacji';

  @override
  String get aboutTitle => 'O aplikacji';

  @override
  String get aboutTagline =>
      'Natywny klient Android dla bambuddy — self-hostowanego menedżera drukarek Bambu Lab.';

  @override
  String appVersionLabel(String version) {
    return 'Aplikacja $version';
  }

  @override
  String serverVersionLabel(String version) {
    return 'Serwer $version';
  }

  @override
  String get serverVersionUnknown => 'Nieznana wersja serwera';

  @override
  String get aboutLicenseHeader => 'Licencja';

  @override
  String get aboutLicenseBody =>
      'Bambuddy to wolne oprogramowanie wydane na licencji GNU Affero General Public License v3.0 (AGPL-3.0). Możesz go używać, badać, udostępniać i modyfikować; jeśli uruchamiasz zmodyfikowaną wersję jako usługę sieciową, musisz udostępnić jej źródła użytkownikom.';

  @override
  String get aboutViewLicense => 'Przeczytaj licencję AGPL-3.0';

  @override
  String get aboutSourceHeader => 'Kod źródłowy';

  @override
  String get aboutSourceBody => 'Pełne źródła są dostępne na GitHubie.';

  @override
  String get aboutSourceLink => 'Otwórz repozytorium źródeł';

  @override
  String get aboutThirdParty => 'Licencje open-source';

  @override
  String get aboutThirdPartySubtitle => 'Licencje dołączonych bibliotek';

  @override
  String get fileManagerMenu => 'Menedżer plików';

  @override
  String get fileManagerTitle => 'Menedżer plików';

  @override
  String get fmRoot => 'Wszystkie pliki';

  @override
  String get fmSearchHint => 'Szukaj plików…';

  @override
  String get fmEmpty => 'Ten folder jest pusty';

  @override
  String get fmNoMatches => 'Brak plików pasujących do filtrów';

  @override
  String get fmSortBy => 'Sortuj według';

  @override
  String get fmSortDateNewest => 'Najnowsze';

  @override
  String get fmSortDateOldest => 'Najstarsze';

  @override
  String get fmSortNameAZ => 'Nazwa A–Z';

  @override
  String get fmSortNameZA => 'Nazwa Z–A';

  @override
  String get fmSortSizeLargest => 'Największe';

  @override
  String get fmSortSizeSmallest => 'Najmniejsze';

  @override
  String get fmFilterType => 'Typ pliku';

  @override
  String get fmAllTypes => 'Wszystkie typy';

  @override
  String get fmNewFolder => 'Nowy folder';

  @override
  String get fmFolderName => 'Nazwa folderu';

  @override
  String get fmFileName => 'Nazwa pliku';

  @override
  String get fmSave => 'Zapisz';

  @override
  String get fmRename => 'Zmień nazwę';

  @override
  String get fmRenameFolder => 'Zmień nazwę folderu';

  @override
  String get fmRenameFile => 'Zmień nazwę pliku';

  @override
  String get fmRenamed => 'Zmieniono nazwę';

  @override
  String get fmFolderCreated => 'Utworzono folder';

  @override
  String get fmDelete => 'Usuń';

  @override
  String get fmDeleted => 'Przeniesiono do kosza';

  @override
  String get fmDeleteFile => 'Usuń plik';

  @override
  String fmDeleteFileConfirm(String name) {
    return 'Przenieść „$name” do kosza?';
  }

  @override
  String get fmDeleteFolder => 'Usuń folder';

  @override
  String fmDeleteFolderConfirm(String name) {
    return 'Usunąć folder „$name” wraz z całą zawartością?';
  }

  @override
  String fmDeleteSelectedConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'pliku',
      many: 'plików',
      few: 'pliki',
      one: 'plik',
    );
    return 'Przenieść $count $_temp0 do kosza?';
  }

  @override
  String get fmMoveTo => 'Przenieś do…';

  @override
  String get fmMoved => 'Przeniesiono';

  @override
  String fmFolderItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'elementu',
      many: 'elementów',
      few: 'elementy',
      one: 'element',
    );
    return '$count $_temp0';
  }

  @override
  String get fmPrint => 'Drukuj';

  @override
  String get fmAddToQueue => 'Dodaj do kolejki';

  @override
  String get fmAddedToQueue => 'Dodano do kolejki';

  @override
  String fmQueueTargetTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Gdzie wydrukować $count pliku?',
      many: 'Gdzie wydrukować $count plików?',
      few: 'Gdzie wydrukować $count pliki?',
      one: 'Gdzie wydrukować ten plik?',
    );
    return '$_temp0';
  }

  @override
  String fmQueueCostCenterTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Na które centrum kosztów zapisać tego $count zadania?',
      many: 'Na które centrum kosztów zapisać tych $count zadań?',
      few: 'Na które centrum kosztów zapisać te $count zadania?',
      one: 'Na które centrum kosztów zapisać to zadanie?',
    );
    return '$_temp0';
  }

  @override
  String get fmQueueTargetAuto => 'Model zapisany w pliku';

  @override
  String get fmQueueTargetAutoHint =>
      'Każdy plik czeka na drukarkę tego modelu, pod który go pocięto';

  @override
  String fmAddedToQueuePartial(int added, int total, String reason) {
    return 'Dodano do kolejki $added z $total plików. $reason';
  }

  @override
  String get fmQueueErrWrongModel => 'Pocięto pod inny model drukarki.';

  @override
  String get fmQueueErrNotSliced =>
      'Nie pocięto — do kolejki trafiają tylko pliki G-code.';

  @override
  String get fmFileDetails => 'Zdjęcia, link i notatki';

  @override
  String get fmPhotosEmpty => 'Brak zdjęć wydruku';

  @override
  String get fmPhotoAdd => 'Dodaj zdjęcie';

  @override
  String get fmPhotoFromCamera => 'Zrób zdjęcie';

  @override
  String get fmPhotoFromGallery => 'Wybierz z galerii';

  @override
  String get fmPhotoFromFiles => 'Wybierz z plików';

  @override
  String get fmPhotoAdded => 'Dodano zdjęcie';

  @override
  String get fmPhotoDelete => 'Usuń zdjęcie';

  @override
  String get fmPhotoDeleteConfirm => 'Usunąć to zdjęcie z pliku?';

  @override
  String get fmPhotoDeleted => 'Usunięto zdjęcie';

  @override
  String get fmPhotoErrType => 'Można dodać tylko zdjęcia JPG, PNG lub WebP.';

  @override
  String get fmPhotoErrTooLarge => 'Zdjęcie jest większe niż 10 MB.';

  @override
  String get fmPhotoPickFailed =>
      'Nie udało się otworzyć aparatu ani okna wyboru pliku.';

  @override
  String get fmLink => 'Link';

  @override
  String get fmLinkNone => 'Brak linku';

  @override
  String get fmLinkEdit => 'Edytuj link';

  @override
  String get fmLinkField => 'Adres';

  @override
  String get fmLinkSaved => 'Zapisano link';

  @override
  String get fmLinkErrScheme =>
      'Link musi zaczynać się od http:// lub https://.';

  @override
  String get linkOpenFailed => 'Nie udało się otworzyć linku.';

  @override
  String get fmSource => 'Zaimportowano z';

  @override
  String get fmNotes => 'Notatki';

  @override
  String get fmNotesNone => 'Brak notatek';

  @override
  String get fmNotesEdit => 'Edytuj notatki';

  @override
  String get fmNotesSaved => 'Zapisano notatki';

  @override
  String get fmGroupAsVariants => 'Grupuj jako wersje';

  @override
  String get fmQueueAsVariants => 'Dodaj do kolejki jako jedno zadanie';

  @override
  String get fmUngroupVariants => 'Rozgrupuj';

  @override
  String fmVariantsGrouped(int count) {
    return 'Zgrupowano pliki jako wersje: $count';
  }

  @override
  String get fmVariantsUngrouped => 'Rozgrupowano wersje';

  @override
  String fmVariantsMemberCount(int count) {
    return 'Wersje: $count';
  }

  @override
  String get fmVariantsGone => 'Ta grupa już nie istnieje';

  @override
  String get fmUpload => 'Wgraj plik';

  @override
  String get fmAddFiles => 'Dodaj pliki';

  @override
  String get fmUploading => 'Wgrywanie…';

  @override
  String fmUploaded(String name) {
    return 'Wgrano $name';
  }

  @override
  String get fmUploadFailed => 'Nie udało się wgrać pliku';

  @override
  String fmSelectedCount(int count) {
    return 'Zaznaczono: $count';
  }

  @override
  String fmStatsFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'pliku',
      many: 'plików',
      few: 'pliki',
      one: 'plik',
    );
    return '$count $_temp0';
  }

  @override
  String fmStatsFolders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'folderu',
      many: 'folderów',
      few: 'foldery',
      one: 'folder',
    );
    return '$count $_temp0';
  }

  @override
  String fmStatsFree(String size) {
    return '$size wolnego';
  }

  @override
  String get fmTrash => 'Kosz';

  @override
  String get fmTrashTitle => 'Kosz';

  @override
  String get fmTrashEmpty => 'Kosz jest pusty';

  @override
  String get fmRestore => 'Przywróć';

  @override
  String get fmRestored => 'Przywrócono';

  @override
  String get fmEmptyTrash => 'Opróżnij kosz';

  @override
  String get fmEmptyTrashConfirm =>
      'Trwale usunąć wszystkie pliki z kosza? Tej operacji nie można cofnąć.';

  @override
  String get fmHardDelete => 'Usuń trwale';

  @override
  String fmHardDeleteConfirm(String name) {
    return 'Trwale usunąć „$name”? Tej operacji nie można cofnąć.';
  }

  @override
  String get fmDeletedForever => 'Usunięto trwale';

  @override
  String get fmTags => 'Tagi';

  @override
  String get fmTagsFilterTitle => 'Filtruj po tagach';

  @override
  String get fmTagsFilterHint =>
      'Tagi przeszukują całą bibliotekę — bieżący folder nie ma znaczenia.';

  @override
  String get fmTagsManage => 'Zarządzaj tagami';

  @override
  String get fmTagsEmpty => 'Nie ma jeszcze tagów';

  @override
  String get fmTagsNone => 'Bez tagów';

  @override
  String get fmTagsApply => 'Zastosuj';

  @override
  String get fmTagNew => 'Nowy tag';

  @override
  String get fmTagName => 'Nazwa tagu';

  @override
  String get fmTagRename => 'Zmień nazwę tagu';

  @override
  String get fmTagDelete => 'Usuń tag';

  @override
  String fmTagDeleteConfirm(String name) {
    return 'Usunąć tag „$name\"? Pliki zostają — tracą tylko tę etykietę.';
  }

  @override
  String get fmTagCreated => 'Tag utworzony';

  @override
  String get fmTagDeleted => 'Tag usunięty';

  @override
  String get fmTagExists => 'Tag o tej nazwie już istnieje';

  @override
  String get fmTagsSaved => 'Tagi zapisane';

  @override
  String fmTagsPartial(int count, int total) {
    return 'Zmieniono $count z $total plików — pozostałych nie możesz edytować';
  }

  @override
  String fmTagsBulkTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'pliku',
      many: 'plików',
      few: 'pliki',
      one: 'plik',
    );
    return 'Otaguj $count $_temp0';
  }

  @override
  String get fmTagsAdd => 'Dodaj';

  @override
  String get fmTagsRemove => 'Usuń';

  @override
  String get fmTagsReplace => 'Zastąp';

  @override
  String fmTagsReplaceConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'pliku',
      many: 'plikach',
      few: 'plikach',
      one: 'pliku',
    );
    return 'Zastąpić wszystkie tagi na $count $_temp0 wybranymi?';
  }

  @override
  String get fmTagsPickSome => 'Wybierz przynajmniej jeden tag';

  @override
  String get makerworldTitle => 'MakerWorld';

  @override
  String get modelSourcesTitle => 'Źródła modeli';

  @override
  String get manyfoldTitle => 'Manyfold';

  @override
  String get mfDescription =>
      'Przeglądaj i przeszukuj swoją bibliotekę Manyfold oraz importuj z niej pliki, aby je pociąć i wydrukować.';

  @override
  String get mfNotConnectedTitle => 'Manyfold nie jest połączony';

  @override
  String get mfNotConnectedBody =>
      'Poproś administratora o połączenie Twojej biblioteki Manyfold.';

  @override
  String get mfConnectionTitle => 'Połączenie z Manyfold';

  @override
  String get mfConnectionHelp =>
      'W Manyfold otwórz Ustawienia → API i utwórz aplikację z uprawnieniami „public” i „read”. Wpisz tu jej identyfikator klienta i sekret. Bambuddy widzi modele, które widzi właściciel aplikacji.';

  @override
  String get mfUrl => 'Adres URL Manyfold';

  @override
  String get mfUrlPlaceholder => 'http://192.168.1.10:3214';

  @override
  String get mfClientId => 'Identyfikator klienta';

  @override
  String get mfClientSecret => 'Sekret klienta';

  @override
  String get mfClientSecretStored => 'Zapisany. Zostaw puste, aby go zachować.';

  @override
  String get mfTest => 'Testuj połączenie';

  @override
  String get mfSave => 'Zapisz';

  @override
  String get mfSaved => 'Zapisano ustawienia';

  @override
  String mfTestOk(int count) {
    return 'Połączono. Modele widoczne dla Bambuddy: $count';
  }

  @override
  String get mfDisconnect => 'Rozłącz';

  @override
  String get mfDisconnectTitle => 'Rozłączyć Manyfold?';

  @override
  String get mfDisconnectBody =>
      'Bambuddy zapomni adres URL, identyfikator klienta i sekret Manyfold. Zaimportowane pliki zostaną w bibliotece.';

  @override
  String get mfDisconnected => 'Rozłączono Manyfold';

  @override
  String get mfEditConnection => 'Połączenie';

  @override
  String get mfSearchPlaceholder => 'Szukaj modeli';

  @override
  String mfModelCount(int count) {
    return 'Modele: $count';
  }

  @override
  String get mfNoModels => 'Nie znaleziono modeli.';

  @override
  String get mfPrevious => 'Poprzednia';

  @override
  String get mfNext => 'Następna';

  @override
  String mfPage(int page) {
    return 'Strona $page';
  }

  @override
  String get mfOpenInManyfold => 'Otwórz w Manyfold';

  @override
  String get mfLicense => 'Licencja';

  @override
  String get mfFiles => 'Pliki';

  @override
  String get mfNoFiles => 'Ten model nie ma plików.';

  @override
  String get mfImportTo => 'Folder docelowy';

  @override
  String get mfFolderAuto => 'Folder „Manyfold”';

  @override
  String get mfImport => 'Importuj';

  @override
  String get mfImporting => 'Importowanie…';

  @override
  String mfImported(String filename) {
    return 'Zaimportowano $filename';
  }

  @override
  String get mfAlreadyInLibrary => 'Już jest w Twojej bibliotece';

  @override
  String get mfInLibrary => 'W bibliotece';

  @override
  String get mfShowInLibrary => 'Pokaż w bibliotece';

  @override
  String get mfNotImportable =>
      'Bambuddy nie potrafi pociąć ani wydrukować tego typu pliku';

  @override
  String get mfSelectAll => 'Zaznacz wszystkie';

  @override
  String mfSelectFile(String name) {
    return 'Zaznacz $name';
  }

  @override
  String mfImportSelected(int count) {
    return 'Importuj zaznaczone ($count)';
  }

  @override
  String get mfImportAll => 'Importuj wszystkie';

  @override
  String mfImportProgress(int current, int total) {
    return 'Importowanie $current/$total';
  }

  @override
  String mfBulkDone(int imported, int existing, int failed) {
    return 'Zaimportowane: $imported · już w bibliotece: $existing · nieudane: $failed';
  }

  @override
  String mfBulkFailed(String names, String reason) {
    return 'Nie zaimportowano: $names. $reason';
  }

  @override
  String get mfBulkNothing =>
      'Nie ma czego importować: każdy plik do druku jest już w Twojej bibliotece.';

  @override
  String mfSelectModel(String name) {
    return 'Zaznacz $name';
  }

  @override
  String get mfSelectPage => 'Zaznacz całą stronę';

  @override
  String mfModelsSelected(int count) {
    return 'Zaznaczone modele: $count';
  }

  @override
  String get mfImportModels => 'Importuj ich pliki';

  @override
  String get mfClearSelection => 'Wyczyść zaznaczenie';

  @override
  String mfCollectProgress(int current, int total) {
    return 'Odczytywanie modeli $current/$total';
  }

  @override
  String mfModelsUnreadable(String names) {
    return 'Nie udało się odczytać: $names';
  }

  @override
  String get mfErrNotConfigured => 'Manyfold nie jest połączony.';

  @override
  String get mfErrCredentials =>
      'Manyfold nie przyjął identyfikatora klienta lub sekretu.';

  @override
  String get mfErrScope =>
      'Aplikacja Manyfold potrzebuje uprawnienia „read”. Zmień to w Manyfold w Ustawienia → API.';

  @override
  String get mfErrRateLimited =>
      'Manyfold ogranicza logowania. Spróbuj ponownie za kilka minut.';

  @override
  String get mfErrUnreachable =>
      'Bambuddy nie może połączyć się z Manyfold. Sprawdź adres URL i czy Manyfold działa.';

  @override
  String get mfErrForbidden =>
      'Manyfold odmówił dostępu. Sprawdź, czy właściciel aplikacji widzi ten model.';

  @override
  String get mfErrNotFound =>
      'Manyfold nie może znaleźć tego modelu ani pliku.';

  @override
  String get mfErrTooLarge => 'Plik ma więcej niż 200 MB.';

  @override
  String get mfErrNotImportable =>
      'Importować można tylko pliki 3MF, STL i STEP.';

  @override
  String get mfErrBadUrl =>
      'Wpisz adres URL Manyfold zaczynający się od http:// lub https://.';

  @override
  String get mfErrSecretRequired => 'Wpisz sekret klienta.';

  @override
  String get mfErrFailed => 'Manyfold odpowiedział błędem.';

  @override
  String get mwUrlHint =>
      'https://makerworld.com/pl/models/… lub dowolny link MakerWorld';

  @override
  String get mwResolve => 'Rozwiąż';

  @override
  String get mwEnterUrl => 'Wpisz link do MakerWorld';

  @override
  String get mwUntitledModel => 'Model bez nazwy';

  @override
  String mwPlatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count płyty',
      many: '$count płyt',
      few: '$count płyty',
      one: '1 płyta',
      zero: 'Brak płyt',
    );
    return '$_temp0';
  }

  @override
  String get mwNoPlates => 'Nie znaleziono płyt dla tego modelu.';

  @override
  String get mwImport => 'Importuj';

  @override
  String mwShowAllPlates(int count) {
    return 'Pokaż wszystkie ($count)';
  }

  @override
  String get mwShowLess => 'Pokaż mniej';

  @override
  String get mwInLibrary => 'W bibliotece';

  @override
  String get mwImported => 'Zaimportowano do biblioteki';

  @override
  String get mwAlreadyInLibrary => 'Już jest w bibliotece';

  @override
  String get mwViewInFiles => 'Otwórz pliki';

  @override
  String get mwRecentImports => 'Ostatnie importy';

  @override
  String get mwNoRecent => 'Brak ostatnich importów';

  @override
  String get mwOpenOnMakerworld => 'Otwórz w MakerWorld';

  @override
  String get mwLoginRequired =>
      'Zaloguj się do konta Bambu Cloud, aby pobierać modele z MakerWorld.';

  @override
  String get cloudAccountMenu => 'Konto Bambu Cloud';

  @override
  String get cloudAccountTitle => 'Bambu Cloud';

  @override
  String get cloudCredsNote =>
      'Zaloguj się kontem Bambu Lab. Dane logowania służą wyłącznie do pobierania modeli z MakerWorld.';

  @override
  String get cloudEmail => 'E-mail';

  @override
  String get cloudPassword => 'Hasło';

  @override
  String get cloudShowPassword => 'Pokaż hasło';

  @override
  String get cloudHidePassword => 'Ukryj hasło';

  @override
  String get cloudRegionGlobal => 'Globalny';

  @override
  String get cloudRegionChina => 'Chiny';

  @override
  String get cloudSignIn => 'Zaloguj';

  @override
  String get cloudSignOut => 'Wyloguj';

  @override
  String get cloudSignedIn => 'Zalogowano';

  @override
  String get cloudSignedInOk => 'Zalogowano do Bambu Cloud';

  @override
  String get cloudSignInFailed => 'Logowanie nie powiodło się';

  @override
  String get cloudFillCredentials => 'Podaj e-mail i hasło';

  @override
  String get cloudVerify => 'Zweryfikuj';

  @override
  String get cloudVerificationCode => 'Kod weryfikacyjny';

  @override
  String get cloudVerificationPrompt =>
      'Wpisz kod weryfikacyjny, aby dokończyć logowanie.';

  @override
  String get cloudEnterCode => 'Wpisz kod weryfikacyjny';

  @override
  String get swatchCodesMenu => 'Kody próbek';

  @override
  String get swatchCodesTitle => 'Kody próbek';

  @override
  String get swatchSearchHint => 'Szukaj po kodzie lub nazwie';

  @override
  String get swatchSectionCodes => 'Kody';

  @override
  String get swatchSectionUncoded => 'Filamenty z magazynu bez kodu';

  @override
  String get swatchNoCodes => 'Brak kodów próbek';

  @override
  String get swatchNoCodesHint => 'Utwórz kod, aby oznaczyć próbkę filamentu.';

  @override
  String swatchNoMatch(String query) {
    return 'Brak kodów pasujących do „$query”';
  }

  @override
  String get swatchAllCoded => 'Wszystkie filamenty z magazynu mają kody';

  @override
  String get swatchNewCode => 'Nowy kod';

  @override
  String get swatchGenerate => 'Generuj';

  @override
  String get swatchGenerateCode => 'Generuj kod';

  @override
  String get swatchExists => 'Ten filament ma już kod';

  @override
  String swatchCreatedSnack(String code) {
    return 'Utworzono kod $code';
  }

  @override
  String swatchUpdatedSnack(String code) {
    return 'Zaktualizowano kod $code';
  }

  @override
  String swatchCopied(String code) {
    return 'Skopiowano $code';
  }

  @override
  String get swatchDelete => 'Usuń';

  @override
  String get swatchDeleteTitle => 'Usunąć kod?';

  @override
  String swatchDeleteBody(String code, String name) {
    return 'Kod $code dla $name zostanie usunięty.';
  }

  @override
  String get swatchExport => 'Eksport';

  @override
  String get swatchImport => 'Import';

  @override
  String get swatchExportEmpty => 'Brak kodów do eksportu';

  @override
  String swatchExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kodu',
      many: '$count kodów',
      few: '$count kody',
      one: '1 kod',
    );
    return 'Wyeksportowano $_temp0';
  }

  @override
  String get swatchExportFailed => 'Eksport nie powiódł się';

  @override
  String get swatchImportTitle => 'Zaimportować kody?';

  @override
  String swatchImportWarning(int existing, int incoming) {
    return 'To zastąpi wszystkie obecne kody ($existing) kodami z pliku ($incoming). Tej operacji nie można cofnąć.';
  }

  @override
  String get swatchImportConfirm => 'Zastąp wszystkie';

  @override
  String swatchImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kodu',
      many: '$count kodów',
      few: '$count kody',
      one: '1 kod',
    );
    return 'Zaimportowano $_temp0';
  }

  @override
  String get swatchImportFailed => 'Nie udało się odczytać pliku';

  @override
  String get swatchImportEmpty => 'Nie znaleziono kodów w pliku';

  @override
  String get swatchFormTitle => 'Nowy kod próbki';

  @override
  String get swatchEditTitle => 'Edytuj kod';

  @override
  String get swatchSave => 'Zapisz';

  @override
  String get swatchRegenerate => 'Wygeneruj ponownie';

  @override
  String get swatchFieldCode => 'Kod';

  @override
  String get swatchCodeInvalid =>
      'Użyj 6 znaków: cyfry i litery, bez 0, 1, I, L i O';

  @override
  String get swatchCodeTaken => 'Ten kod jest już używany';

  @override
  String get swatchFieldBrand => 'Producent';

  @override
  String get swatchFieldMaterial => 'Materiał';

  @override
  String get swatchFieldVariant => 'Wariant';

  @override
  String get swatchFieldColor => 'Kolor';

  @override
  String get swatchFieldHex => 'Kolor hex';

  @override
  String get swatchMaterialRequired => 'Materiał jest wymagany';

  @override
  String get swatchNoCatalogColors =>
      'Brak kolorów w katalogu. Wpisz nazwę i hex ręcznie.';

  @override
  String get projectsMenu => 'Projekty';

  @override
  String get projectsTitle => 'Projekty';

  @override
  String get projectsEmpty => 'Brak projektów';

  @override
  String get projectsFilterAll => 'Wszystkie';

  @override
  String get projectCreate => 'Nowy projekt';

  @override
  String get projectEdit => 'Edytuj projekt';

  @override
  String get projectDelete => 'Usuń';

  @override
  String get projectDeleteTitle => 'Usunąć projekt?';

  @override
  String projectDeleteBody(String name) {
    return '„$name” zostanie usunięty. Powiązane wydruki pozostaną w archiwum.';
  }

  @override
  String get projectDeleted => 'Projekt usunięty';

  @override
  String get projectSaved => 'Projekt zapisany';

  @override
  String get projectName => 'Nazwa';

  @override
  String get projectNameRequired => 'Nazwa jest wymagana';

  @override
  String get projectDescription => 'Opis';

  @override
  String get projectNotes => 'Notatki';

  @override
  String get projectStatus => 'Status';

  @override
  String get projectPriority => 'Priorytet';

  @override
  String get projectColor => 'Kolor';

  @override
  String get projectDueDate => 'Termin';

  @override
  String get projectDueDateClear => 'Wyczyść';

  @override
  String get projectBudget => 'Budżet';

  @override
  String get projectTargetCount => 'Docelowe płyty';

  @override
  String get projectTargetPartsCount => 'Docelowa liczba części';

  @override
  String get projectTargetSets => 'Docelowa liczba kompletów';

  @override
  String get projectTargetSetsHint =>
      'Ile razy ma zostać wydrukowany każdy plik projektu';

  @override
  String get projectTags => 'Tagi (po przecinku)';

  @override
  String get projectUrl => 'Link';

  @override
  String get projectParent => 'Projekt nadrzędny';

  @override
  String get projectParentNone => 'Brak';

  @override
  String get projectSave => 'Zapisz';

  @override
  String get projectStatusPlanning => 'Planowanie';

  @override
  String get projectStatusActive => 'Aktywny';

  @override
  String get projectStatusOnHold => 'Wstrzymany';

  @override
  String get projectStatusCompleted => 'Ukończony';

  @override
  String get projectStatusArchived => 'Zarchiwizowany';

  @override
  String get projectPriorityLow => 'Niski';

  @override
  String get projectPriorityNormal => 'Normalny';

  @override
  String get projectPriorityHigh => 'Wysoki';

  @override
  String get projectPriorityUrgent => 'Pilny';

  @override
  String get projectTabBom => 'BOM';

  @override
  String get projectTabTimeline => 'Oś czasu';

  @override
  String get projectTabFiles => 'Pliki';

  @override
  String get projectTabAttachments => 'Załączniki';

  @override
  String get projectStatProgress => 'Postęp';

  @override
  String get projectStatPartsProgress => 'Części';

  @override
  String get projectStatSets => 'Pełne komplety';

  @override
  String projectSetsOfTarget(int done, int target) {
    return '$done z $target';
  }

  @override
  String get projectStatPrints => 'Płyty';

  @override
  String get projectStatCompleted => 'Ukończone';

  @override
  String get projectStatFailed => 'Nieudane';

  @override
  String get projectStatQueued => 'W kolejce';

  @override
  String get projectStatPrintTime => 'Czas druku';

  @override
  String get projectStatFilament => 'Filament';

  @override
  String get projectStatCost => 'Szac. koszt';

  @override
  String get projectStatEnergy => 'Energia';

  @override
  String get projectStatBom => 'BOM';

  @override
  String get projectChildren => 'Podprojekty';

  @override
  String projectDueOn(String date) {
    return 'Termin $date';
  }

  @override
  String get projectAddArchives => 'Dodaj archiwa';

  @override
  String get archiveAddToProject => 'Dodaj do projektu';

  @override
  String get projectArchivesAdded => 'Dodano do projektu';

  @override
  String get projectPickTitle => 'Wybierz projekt';

  @override
  String get projectBomEmpty => 'Brak pozycji BOM';

  @override
  String get bomAdd => 'Dodaj pozycję';

  @override
  String get bomEditTitle => 'Edytuj pozycję';

  @override
  String get bomAddTitle => 'Nowa pozycja';

  @override
  String get bomName => 'Nazwa';

  @override
  String get bomQtyNeeded => 'Ilość';

  @override
  String get bomUnitPrice => 'Cena jedn.';

  @override
  String get bomSourcingUrl => 'Link do źródła';

  @override
  String get bomRemarks => 'Uwagi';

  @override
  String get bomDelete => 'Usuń pozycję';

  @override
  String get projectTimelineEmpty => 'Brak zdarzeń';

  @override
  String get projectAttachmentsEmpty => 'Brak załączników';

  @override
  String get projectFilesEmpty => 'Brak plików do druku';

  @override
  String get projectAttachmentUpload => 'Wgraj plik';

  @override
  String get projectAttachmentDownload => 'Pobierz';

  @override
  String get projectAttachmentDelete => 'Usuń';

  @override
  String get projectAttachmentDeleted => 'Załącznik usunięty';

  @override
  String get projectAttachmentUploaded => 'Załącznik wgrany';

  @override
  String projectFileSaved(String path) {
    return 'Zapisano w $path';
  }

  @override
  String get projectDownloadFailed => 'Pobieranie nie powiodło się';

  @override
  String get projectCoverUpload => 'Ustaw okładkę';

  @override
  String get projectCoverDelete => 'Usuń okładkę';

  @override
  String get projectCoverUpdated => 'Okładka zaktualizowana';

  @override
  String get projectCoverRemoved => 'Okładka usunięta';

  @override
  String get projectMenuExport => 'Eksportuj';

  @override
  String get projectMenuCreateTemplate => 'Zapisz jako szablon';

  @override
  String get projectMenuImport => 'Importuj projekt';

  @override
  String get projectFromTemplate => 'Utwórz z szablonu';

  @override
  String projectExported(String path) {
    return 'Wyeksportowano do $path';
  }

  @override
  String get projectTemplateCreated => 'Szablon utworzony';

  @override
  String get projectImported => 'Projekt zaimportowany';

  @override
  String get projectImportFailed => 'Import nie powiódł się';

  @override
  String get projectUploading => 'Wysyłanie…';

  @override
  String get projectLinkFolder => 'Podłącz folder';

  @override
  String get projectNoFoldersToLink => 'Brak folderów do podłączenia';

  @override
  String get projectUnlinkFolder => 'Odłącz folder';

  @override
  String get projectFolderLinked => 'Folder podłączony';

  @override
  String get projectFolderUnlinked => 'Folder odłączony';

  @override
  String get projectNotesEmpty => 'Brak notatek';

  @override
  String projectFolderFileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plików',
      many: '$count plików',
      few: '$count pliki',
      one: '$count plik',
    );
    return '$_temp0';
  }

  @override
  String projectRemainingShort(int count) {
    return 'pozostało $count';
  }

  @override
  String get sliceAction => 'Potnij';

  @override
  String get sliceTitle => 'Potnij plik';

  @override
  String get slicePrinter => 'Drukarka';

  @override
  String get sliceProcess => 'Proces / Jakość';

  @override
  String get sliceBedType => 'Płyta robocza';

  @override
  String get sliceBedDefault => 'Domyślna (z profilu)';

  @override
  String get sliceFilament => 'Filament';

  @override
  String sliceFilamentNumbered(String n) {
    return 'Filament $n';
  }

  @override
  String get sliceAutoOrient => 'Automatyczna orientacja';

  @override
  String get sliceAutoOrientHint =>
      'Obraca obiekty na najlepszą stronę do druku.';

  @override
  String get sliceAutoArrange => 'Automatyczne rozmieszczenie';

  @override
  String get sliceAutoArrangeHint => 'Rozkłada obiekty na stole od nowa.';

  @override
  String sliceDesignedFor(String printer) {
    return 'Plik jest pod $printer';
  }

  @override
  String get sliceUseDesignedPrinter => 'Przełącz';

  @override
  String get sliceAsDesigned => 'Użyj ustawień z pliku';

  @override
  String get sliceAsDesignedHint =>
      'Ustawienia projektanta zamiast profili powyżej.';

  @override
  String get sliceAsDesignedInactive => 'Nieużywane — decyduje plik';

  @override
  String get sliceFilamentUnused => 'Nieużywany na tej płycie';

  @override
  String get processSettingsTitle => 'Ustawienia procesu';

  @override
  String get sliceProcessSettingsNeedsProcess =>
      'Najpierw wybierz preset procesu';

  @override
  String get sliceProcessSettingsUnchanged => 'Preset bez zmian';

  @override
  String sliceProcessSettingsChanged(int count) {
    return 'Zmienione: $count';
  }

  @override
  String get processSettingsModeSimple => 'Proste';

  @override
  String get processSettingsModeAdvanced => 'Zaawansowane';

  @override
  String get processSettingsModeExpert => 'Eksperckie';

  @override
  String get processSettingsSearchHint => 'Szukaj ustawień';

  @override
  String get processSettingsNoMatches =>
      'Żadne ustawienie nie pasuje do zapytania.';

  @override
  String get processSettingsRevert => 'Przywróć wartość z presetu';

  @override
  String processSettingsRevertAll(int count) {
    return 'Przywróć $count';
  }

  @override
  String processSettingsOutOfRange(String range) {
    return 'Slicer przyjmuje $range';
  }

  @override
  String get processSettingsDisabledHint =>
      'Przy obecnych ustawieniach slicer to pomija.';

  @override
  String get processSettingsUnavailable =>
      'Ten serwer nie potrafi podać ustawień procesu dla wybranego presetu.';

  @override
  String get processSettingsDefaultsOutdatedSidecar =>
      'Pokazujemy wartości domyślne slicera: kontener slicera jest starszy niż ta funkcja i nie potrafi podać wartości presetu. Zaktualizuj jego obraz, żeby je zobaczyć. Wszystko, czego nie zmienisz, nadal bierze się z presetu.';

  @override
  String get processSettingsDefaultsNotConfigured =>
      'Pokazujemy wartości domyślne slicera: żaden kontener slicera nie jest skonfigurowany, więc nie da się odczytać wartości presetu. Wszystko, czego nie zmienisz, nadal bierze się z presetu.';

  @override
  String get processSettingsDefaultsSidecarUnavailable =>
      'Pokazujemy wartości domyślne slicera: kontener slicera nie odpowiedział, więc nie da się odczytać wartości presetu. Wszystko, czego nie zmienisz, nadal bierze się z presetu.';

  @override
  String get processSettingsDefaultsUnavailable =>
      'Pokazujemy wartości domyślne slicera: nie udało się odczytać własnych wartości wybranego presetu. Wszystko, czego nie zmienisz, nadal bierze się z presetu.';

  @override
  String get processSettingsFilamentDefault =>
      'Domyślny (filament danego obszaru)';

  @override
  String processSettingsFilamentSlot(String slot, String name) {
    return '$slot: $name';
  }

  @override
  String processSettingsFilamentSlotMissing(String slot) {
    return 'Slot $slot — ten plik nie ma takiego slotu';
  }

  @override
  String get sliceSelect => 'Dotknij, aby wybrać';

  @override
  String get sliceStart => 'Potnij';

  @override
  String get sliceShowAll => 'Wszystkie';

  @override
  String get sliceSearchHint => 'Szukaj profili';

  @override
  String get sliceOnlyOnline => 'Tylko drukarki online';

  @override
  String get sliceOnlyOnlineHint =>
      'Profile drukarek dla modeli, które są teraz online, we wszystkich rozmiarach dysz.';

  @override
  String get sliceOnlyLoaded => 'Tylko załadowane szpule';

  @override
  String get sliceOnlyLoadedHint =>
      'Profile filamentów ze szpul w drukarkach online wybranego modelu. Profil wybrany ręcznie zostaje.';

  @override
  String get sliceNoneOnline =>
      'Żadna drukarka nie jest online, więc widać wszystkie profile.';

  @override
  String get sliceNoneLoaded =>
      'Żadna załadowana szpula nie ma profilu dla tej drukarki, więc widać wszystkie profile filamentów.';

  @override
  String get sliceLoadedNoneOfModel =>
      'Żadna drukarka tego modelu nie jest online.';

  @override
  String get sliceLoadedNothing => 'Brak AMS i szpuli zewnętrznej.';

  @override
  String get sliceSpoolUnidentified => 'Nierozpoznana szpula';

  @override
  String get sliceSpoolEmpty => 'Pusty';

  @override
  String sliceAllPlates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Potnij wszystkie $count płyt',
      few: 'Potnij wszystkie $count płyty',
      one: 'Potnij $count płytę',
    );
    return '$_temp0';
  }

  @override
  String get sliceAllPlatesHint =>
      'Wszystkie płyty w jednym pliku. Filamenty obejmują każdy slot projektu.';

  @override
  String get sliceTabSpools => 'Szpule';

  @override
  String get sliceTabProfiles => 'Profile';

  @override
  String sliceNeedsMaterial(String material) {
    return 'Płyta potrzebuje: $material';
  }

  @override
  String get sliceFilterPrinter => 'Drukarka';

  @override
  String get sliceFilterMaterial => 'Materiał';

  @override
  String get sliceFilterBrand => 'Producent';

  @override
  String sliceProfilesShown(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total profili',
      one: '1 profilu',
    );
    return '$shown z $_temp0';
  }

  @override
  String get sliceSpoolsUnavailable => 'Niedostępne:';

  @override
  String sliceSpoolFrom(String source) {
    return 'Ze szpuli · $source';
  }

  @override
  String get sliceSpoolNoProfileShort => 'brak profilu';

  @override
  String get sliceOwnedEmpty =>
      'Brak pasujących profili dla Twojej drukarki i filamentów. Włącz „Wszystkie”, aby przeglądać pełny katalog.';

  @override
  String get sliceNoPresets => 'Brak dostępnych profili';

  @override
  String get sliceInProgress => 'Cięcie…';

  @override
  String get sliceDone => 'Cięcie zakończone';

  @override
  String get sliceFailed => 'Cięcie nie powiodło się';

  @override
  String get sliceExternalFallback =>
      'Zapisano w bibliotece serwera — folder tego pliku nie mógł go przyjąć.';

  @override
  String get sliceExternalReadonly => 'Ten folder jest tylko do odczytu.';

  @override
  String get sliceExternalNoPath => 'Ten folder nie ma ustawionej ścieżki.';

  @override
  String get sliceExternalUnreachable =>
      'Ścieżka tego folderu jest teraz nieosiągalna.';

  @override
  String get sliceExternalNotWritable =>
      'Serwer nie ma prawa zapisu do tego folderu.';

  @override
  String get sliceExternalInvalidName =>
      'Ten folder nie przyjąłby nazwy tego pliku.';

  @override
  String get sliceClose => 'Zamknij';

  @override
  String sliceResultTime(String time) {
    return 'Szacowany czas: $time';
  }

  @override
  String get sliceRefusedStep =>
      'Plików STEP nie da się pociąć. Wyeksportuj model z CAD-a jako STL albo 3MF.';

  @override
  String get sliceRefusedFormat => 'Źródło musi być plikiem STL albo 3MF.';

  @override
  String get sliceRefusedNoSource =>
      'To archiwum zachowało tylko wydrukowany G-code, nie model — nie ma czego pociąć ponownie.';

  @override
  String sliceResultFilament(String grams) {
    return 'Filament: $grams g';
  }

  @override
  String get sliceTierLocal => 'Profil lokalny';

  @override
  String get sliceTierCloud => 'Bambu Cloud';

  @override
  String get sliceTierOrcaCloud => 'Orca Cloud';

  @override
  String get sliceTierStandard => 'Wbudowany';

  @override
  String get pipelineSection => 'Pipeline';

  @override
  String get pipelineApply => 'Zastosuj pipeline…';

  @override
  String get pipelineApplyEmpty => 'Brak zapisanych pipeline\'ów';

  @override
  String pipelineApplied(String name) {
    return 'Zastosowano „$name”';
  }

  @override
  String get pipelineSaveAs => 'Zapisz jako pipeline';

  @override
  String get pipelineNameHint => 'Nazwa pipeline\'u';

  @override
  String get pipelineSaveConfirm => 'Zapisz';

  @override
  String get pipelineSaved => 'Zapisano pipeline';

  @override
  String get pipelineSaveHint =>
      'Drukarka, proces, filamenty i stół z góry — pod nazwą, którą zastosujesz do kolejnego pliku.';

  @override
  String get pipelinesMenu => 'Pipeline\'y';

  @override
  String get pipelinesTitle => 'Pipeline\'y';

  @override
  String get pipelinesEmpty => 'Nie ma jeszcze pipeline\'ów';

  @override
  String get pipelinesEmptyHint =>
      'Zapisz pierwszy z formularza cięcia — drukarka, proces, filamenty i stół w komplecie, który zastosujesz jednym dotknięciem.';

  @override
  String pipelineFilamentsCount(int count) {
    return 'Filamenty ($count)';
  }

  @override
  String get pipelineHistory => 'Historia przebiegów';

  @override
  String get pipelineCardActions => 'Akcje pipeline\'u';

  @override
  String pipelineSlotNumbered(int n) {
    return 'Filament $n';
  }

  @override
  String get pipelineBed => 'Stół';

  @override
  String get pipelinePresetGone => 'Nie ma go już w katalogu';

  @override
  String get pipelineNeedsTarget => 'Ustaw cel, zanim uruchomisz ten pipeline.';

  @override
  String get pipelineNoTargetChip => 'Bez celu';

  @override
  String get pipelineEditTitle => 'Edytuj pipeline';

  @override
  String get pipelineDescriptionHint => 'Opis (opcjonalnie)';

  @override
  String get pipelineTargetType => 'Cel';

  @override
  String get pipelineTargetSpecific => 'Konkretna drukarka';

  @override
  String get pipelineTargetClass => 'Model drukarki';

  @override
  String get pipelineTargetPickPrinter => 'Wybierz drukarkę';

  @override
  String get pipelineTargetPickClass => 'Wybierz model';

  @override
  String get pipelineTargetNone => '— bez celu —';

  @override
  String pipelineTargetPrinterGone(int id) {
    return 'Drukarka #$id (już jej nie ma)';
  }

  @override
  String get pipelineFanout => 'Rozkład kopii';

  @override
  String get pipelineFanoutMaxParallel =>
      'Maksymalnie równolegle — na dowolnej wolnej pasującej drukarce';

  @override
  String get pipelineFanoutRoundRobin =>
      'Po kolei — cyklicznie po pasujących drukarkach';

  @override
  String get pipelineFanoutFillOneFirst =>
      'Najpierw jedna — wszystkie kopie na jednej drukarce';

  @override
  String get pipelineDelete => 'Usuń pipeline';

  @override
  String pipelineDeleteConfirm(String name) {
    return 'Usunąć „$name”? Wykonane już przebiegi zachowają nazwę.';
  }

  @override
  String get pipelineDeleted => 'Usunięto pipeline';

  @override
  String get pipelineRun => 'Uruchom';

  @override
  String get pipelineRunCopies => 'Kopie';

  @override
  String get pipelineRunStart => 'Start';

  @override
  String get pipelineRunStarted => 'Przebieg wystartował';

  @override
  String get pipelineRunAnyway => 'Uruchom mimo to';

  @override
  String pipelineRunMaxCopies(int max) {
    return 'Ten serwer pozwala najwyżej na $max.';
  }

  @override
  String get pipelineEligibilityOk => 'Można uruchamiać.';

  @override
  String pipelineEligibilityClassCount(int ok, int total) {
    return 'Gotowe drukarki: $ok z $total';
  }

  @override
  String get pipelineEligibilityBlocked =>
      'Nic nie przyjmie teraz tego przebiegu.';

  @override
  String get pipelineEligibilityAdvisory => 'Warto rzucić okiem przed startem.';

  @override
  String get pipelineIssuePrinterNotSet =>
      'Ten pipeline nie ma ustawionej drukarki docelowej.';

  @override
  String get pipelineIssuePrinterNotFound => 'Drukarki docelowej już nie ma.';

  @override
  String get pipelineIssuePrinterDisabled =>
      'Drukarka docelowa jest wyłączona w bambuddy.';

  @override
  String get pipelineIssuePrinterOffline => 'Drukarka docelowa jest offline.';

  @override
  String get pipelineIssueFilamentType =>
      'Założony jest filament niewłaściwego typu.';

  @override
  String get pipelineIssueFilamentColor => 'Założony filament ma inny kolor.';

  @override
  String get pipelineIssueAmsSlotMissing =>
      'AMS ma mniej slotów, niż potrzebuje ten pipeline.';

  @override
  String get pipelineIssueFilamentUnverified =>
      'Tego profilu filamentu nie da się stąd sprawdzić — warto zweryfikować samemu.';

  @override
  String get pipelineIssueNoClassMatches =>
      'Nie ma zainstalowanej żadnej drukarki tego modelu.';

  @override
  String get pipelineIssueClassNotSet =>
      'Ten pipeline nie ma ustawionego modelu drukarki.';

  @override
  String pipelineIssueSlot(int n) {
    return 'Slot $n';
  }

  @override
  String pipelineIssueWantedGot(String expected, String actual) {
    return 'oczekiwano $expected, założony $actual';
  }

  @override
  String pipelineIssueWanted(String expected) {
    return 'oczekiwano $expected';
  }

  @override
  String get pipelineRunsTitle => 'Przebiegi pipeline\'ów';

  @override
  String get pipelineRunsEmpty => 'Nie ma jeszcze przebiegów';

  @override
  String get pipelineRunsNoneMatch =>
      'Żaden przebieg nie pasuje do tych filtrów';

  @override
  String get pipelineRunsFilter => 'Filtruj przebiegi';

  @override
  String get copiesLess => 'O jedną kopię mniej';

  @override
  String get copiesMore => 'O jedną kopię więcej';

  @override
  String get pipelineEligible => 'Gotowa';

  @override
  String get pipelineIneligible => 'Nie gotowa';

  @override
  String pipelineRunsFilterActive(int count) {
    return 'Filtruj przebiegi (aktywne: $count)';
  }

  @override
  String get pipelineRunsFilterAny => 'Dowolny';

  @override
  String get pipelineRunsFilterStatus => 'Status';

  @override
  String get pipelineRunsFilterStatusHint =>
      'Dopasowuje ostatnio zapisany status, więc przebieg może jeszcze odpowiadać na krok przed tym, na którym jest.';

  @override
  String get pipelineRunsFilterTarget => 'Cel';

  @override
  String get pipelineRunsFilterTargetHint =>
      'Tam, gdzie pipeline wskazuje teraz — zmiana celu przenosi całą jego historię.';

  @override
  String get pipelineRunsFilterPipelineHint =>
      'Przebiegów usuniętego pipeline\'u nie da się odfiltrować.';

  @override
  String get pipelineRunsFilterClear => 'Wyczyść filtry';

  @override
  String get pipelineRunsLoadMore => 'Wczytaj więcej';

  @override
  String pipelineRunsShowingAll(int count) {
    return 'Wszystkie $count widoczne';
  }

  @override
  String get pipelineRunsDone => 'Gotowe';

  @override
  String get pipelineRunsClear => 'Wyczyść zakończone';

  @override
  String pipelineRunsCleared(int count) {
    return 'Usunięto: $count';
  }

  @override
  String get pipelineRunsClearConfirm =>
      'Usunąć z tej listy wszystkie zakończone przebiegi?';

  @override
  String pipelineRunCopiesProgress(int done, int total) {
    return '$done z $total kopii';
  }

  @override
  String get pipelineRunCancel => 'Anuluj przebieg';

  @override
  String get pipelineRunCancelConfirm =>
      'Anulować ten przebieg? Kopie jeszcze niewysłane przepadną, a to, co już się drukuje, trzeba zatrzymać na samej drukarce.';

  @override
  String get pipelineRunCancelled => 'Anulowano przebieg';

  @override
  String get pipelineRunRetry => 'Ponów nieudane';

  @override
  String pipelineRunRetryStarted(int count) {
    return 'Ponawiam kopie: $count';
  }

  @override
  String get pipelineRunOverridden => 'Uruchomiony mimo nieudanego sprawdzenia';

  @override
  String get pipelineRunDeletedPipeline => 'Usunięty pipeline';

  @override
  String pipelineRunSource(String name) {
    return 'Z $name';
  }

  @override
  String pipelineRunRetryOf(int id) {
    return 'Ponowienie przebiegu #$id';
  }

  @override
  String pipelineRunOnPrinter(String printer) {
    return 'Na $printer';
  }

  @override
  String pipelineRunOnClass(String model) {
    return 'Na dowolnej $model';
  }

  @override
  String get pipelineStatusQueued => 'W kolejce';

  @override
  String get pipelineStatusSlicing => 'Cięcie';

  @override
  String get pipelineStatusDispatching => 'Wysyłanie';

  @override
  String get pipelineStatusInProgress => 'Drukowanie';

  @override
  String get pipelineStatusCompleted => 'Zakończony';

  @override
  String get pipelineStatusFailed => 'Nieudany';

  @override
  String get pipelineStatusPartial => 'Częściowo nieudany';

  @override
  String get pipelineStatusCancelled => 'Anulowany';

  @override
  String get pipelineStatusUnknown => 'Nieznany';

  @override
  String pipelineJobCopy(int n) {
    return 'Kopia $n';
  }

  @override
  String get pipelineJobPending => 'Oczekuje';

  @override
  String get pipelineJobAwaitingPrinter => 'Czeka na drukarkę';

  @override
  String get pipelineJobQueued => 'W kolejce';

  @override
  String get pipelineJobPrinting => 'Drukowanie';

  @override
  String get pipelineJobCompleted => 'Gotowe';

  @override
  String get pipelineJobFailed => 'Nieudana';

  @override
  String get pipelineJobCancelled => 'Anulowana';

  @override
  String get pipelineJobUnknown => 'Nieznany';

  @override
  String get queueFilamentMapping => 'Mapowanie filamentów';

  @override
  String get mappingNoSlots => 'Brak informacji o filamentach dla tego pliku.';

  @override
  String mappingNoAms(String printer) {
    return 'Brak filamentów w AMS drukarki $printer.';
  }

  @override
  String get mappingPickTray => 'Wybierz slot AMS';

  @override
  String get mappingExternalSpool => 'Szpula zewnętrzna';

  @override
  String get mappingSaved => 'Zapisano mapowanie filamentów';

  @override
  String get mappingStatusReady => 'Gotowe';

  @override
  String get mappingStatusColorMismatch => 'Inny kolor';

  @override
  String get mappingStatusTypeNotFound => 'Brak filamentu tego typu';

  @override
  String get mappingTapToChange => 'Dotknij filamentu, aby zmienić jego slot';

  @override
  String get mappingExactColor => 'Dokładnie ten kolor';

  @override
  String mappingSameTypeOtherColor(String required, String loaded) {
    return 'Ten sam typ, inny kolor: potrzebny $required, w slocie $loaded';
  }

  @override
  String get mappingTypeNotLoaded => 'Ten typ filamentu nie jest załadowany';

  @override
  String get mappingManual => 'Wybrany ręcznie';

  @override
  String mappingRequired(String name, String color) {
    return 'Wymagany: $name, $color';
  }

  @override
  String get mappingUseSlicer => 'Mapowanie ze slicera';

  @override
  String get mappingUseSlicerHint =>
      'Wybierz każdy slot z mapowania AMS, które slicer zapisał razem z tym wydrukiem, zamiast dopasowywać po typie i kolorze.';

  @override
  String get mappingReRead => 'Odczytaj ponownie';

  @override
  String mappingFtsSameInlet(String inlet) {
    return 'Wszystkie filamenty tego wydruku są na wlocie IN-$inlet przełącznika Filament Track Switch. Zmiana filamentu na tym samym wlocie trwa dłużej — przenieś jeden do AMS na drugim wlocie, żeby ją przyspieszyć.';
  }

  @override
  String get mappingRackPosition => 'Pozycja w magazynie';

  @override
  String get mappingRackPositionHint =>
      'Wybierz, która dysza z magazynu drukuje ten filament. Pozycje są numerowane jak na drukarce.';

  @override
  String mappingRackNeeds(String nozzle) {
    return 'Ten filament potrzebuje dyszy $nozzle.';
  }

  @override
  String get mappingRackEmptyPosition => 'Ta pozycja w magazynie jest pusta';

  @override
  String mappingRackWrongNozzle(String has, String needs) {
    return 'Ma dyszę $has, a ten filament potrzebuje $needs';
  }

  @override
  String mappingRackSlot(int position) {
    return 'R$position';
  }

  @override
  String get colorFamilyRed => 'Czerwony';

  @override
  String get colorFamilyOrange => 'Pomarańczowy';

  @override
  String get colorFamilyYellow => 'Żółty';

  @override
  String get colorFamilyGreen => 'Zielony';

  @override
  String get colorFamilyCyan => 'Cyjan';

  @override
  String get colorFamilyBlue => 'Niebieski';

  @override
  String get colorFamilyPurple => 'Fioletowy';

  @override
  String get colorFamilyPink => 'Różowy';

  @override
  String get colorFamilyBrown => 'Brązowy';

  @override
  String get colorFamilyWhite => 'Biały';

  @override
  String get colorFamilyLightGray => 'Jasnoszary';

  @override
  String get colorFamilyGray => 'Szary';

  @override
  String get colorFamilyDarkGray => 'Ciemnoszary';

  @override
  String get colorFamilyBlack => 'Czarny';

  @override
  String get colorFamilyClear => 'Przezroczysty';

  @override
  String get colorFamilyUnknown => 'Nieznany';

  @override
  String get plateClearTitle => 'Czy płyta jest pusta?';

  @override
  String get plateClearBody =>
      'Upewnij się, że płyta robocza jest pusta przed rozpoczęciem tego wydruku.';

  @override
  String get plateClearConfirm => 'Płyta jest pusta';

  @override
  String get plateClearAction => 'Oznacz płytę jako pustą';

  @override
  String get plateClearBadge => 'Płyta niewyczyszczona';

  @override
  String get plateClearedSnack => 'Oznaczono płytę jako pustą';

  @override
  String get plateClearNeedsOnline =>
      'Ten serwer zwalnia płytę tylko przy podłączonej drukarce. Zaktualizuj serwer, aby robić to na wyłączonej.';

  @override
  String get pfmTitle => 'Menedżer plików';

  @override
  String get pfmTooltip => 'Pliki na drukarce';

  @override
  String pfmStorageUsed(String size) {
    return 'Użyto: $size';
  }

  @override
  String get pfmTabRoot => 'Główny';

  @override
  String get pfmTabCache => 'Cache';

  @override
  String get pfmTabModels => 'Modele';

  @override
  String get pfmTabTimelapse => 'Timelapse';

  @override
  String get pfmSearchHint => 'Filtruj pliki…';

  @override
  String get pfmSortTooltip => 'Sortuj';

  @override
  String get pfmRefreshTooltip => 'Odśwież';

  @override
  String get pfmSortNameAsc => 'Nazwa (A–Z)';

  @override
  String get pfmSortNameDesc => 'Nazwa (Z–A)';

  @override
  String get pfmSortSizeLargest => 'Rozmiar (największe)';

  @override
  String get pfmSortSizeSmallest => 'Rozmiar (najmniejsze)';

  @override
  String get pfmSortDateNewest => 'Data (najnowsze)';

  @override
  String get pfmSortDateOldest => 'Data (najstarsze)';

  @override
  String get pfmUp => 'Folder wyżej';

  @override
  String get pfmSelectAll => 'Zaznacz wszystko';

  @override
  String get pfmDeselectAll => 'Odznacz wszystko';

  @override
  String pfmSelected(int count) {
    return 'Zaznaczono: $count';
  }

  @override
  String get pfmEmpty => 'Ten folder jest pusty';

  @override
  String get pfmNoMatches => 'Brak plików pasujących do filtra';

  @override
  String get pfmPrinterUnavailable =>
      'Drukarka nie odpowiedziała, więc nie udało się wylistować jej plików';

  @override
  String get pfmDownloadTooLarge =>
      'Wybór jest za duży, żeby serwer spakował go w paczkę';

  @override
  String get pfmDownloadNoServerSpace =>
      'Serwer nie ma miejsca na przygotowanie tego pobrania';

  @override
  String get pfmDownloadTookTooLong =>
      'Przygotowanie pobrania trwało zbyt długo i serwer je przerwał';

  @override
  String get pfmPreparingOnServer => 'Przygotowywanie na serwerze…';

  @override
  String get pfmDownloading => 'Pobieranie…';

  @override
  String get pfmDownloadCancelled => 'Pobieranie anulowane';

  @override
  String get pfmDownloadPrepareFailed =>
      'Serwer nie zdołał przygotować tego pobierania';

  @override
  String pfmDownloadPartial(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plików',
      few: '$count pliki',
      one: '$count plik',
    );
    return 'Pominięto $_temp0, których nie udało się odczytać z drukarki';
  }

  @override
  String get pfmDownloadSaved => 'Zapisano plik';

  @override
  String get pfmDownloadNotSaved =>
      'Nie udało się zapisać pliku we wskazanym miejscu';

  @override
  String get pfmDownload => 'Pobierz';

  @override
  String get pfmDelete => 'Usuń';

  @override
  String get pfmDeleteConfirmTitle => 'Usunąć pliki?';

  @override
  String pfmDeleteConfirmBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plików',
      few: '$count pliki',
      one: '$count plik',
    );
    return 'Trwale usunąć $_temp0 z drukarki? Tej operacji nie można cofnąć.';
  }

  @override
  String pfmDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plików',
      few: '$count pliki',
      one: '$count plik',
    );
    return 'Usunięto $_temp0';
  }

  @override
  String get wearConnectionFailed => 'Błąd połączenia';

  @override
  String get wearNoPrinters => 'Brak drukarek';

  @override
  String get wearPrinterUnavailable => 'Drukarka niedostępna';

  @override
  String get wearWaitingForState => 'Oczekiwanie na aktualny stan';

  @override
  String get wearNoActions => 'Brak dostępnych akcji';

  @override
  String get wearClearPlate => 'Zwolnij płytę';

  @override
  String get wearPlateCleared => 'Płyta zwolniona';

  @override
  String get wearPlateNeedsOnline => 'Ten serwer wymaga drukarki online';

  @override
  String get wearStarted => 'Uruchomiono';

  @override
  String get wearNothingQueuedHere => 'W kolejce nie ma nic dla tej drukarki';

  @override
  String get wearPhoneUnreachable => 'Telefon nieosiągalny';

  @override
  String get wearPhoneNoResponse => 'Telefon nie odpowiedział';

  @override
  String get wearConfirm => 'Potwierdź';

  @override
  String get wearAuthKey => 'Klucz';

  @override
  String get wearAuthLogin => 'Logowanie';

  @override
  String get wearSetupPhoneTitle => 'Ustaw z telefonu';

  @override
  String get wearSetupPhoneBody =>
      'Otwórz Bambuddy na sparowanym telefonie — zegarek sam pobierze z niego serwer i logowanie.';

  @override
  String get wearSetupPhoneCheck => 'Sprawdź ponownie';

  @override
  String get wearSetupPhoneEmpty => 'Telefon jeszcze nic nie przysłał.';

  @override
  String get wearPhoneAppMissing => 'Nie masz Bambuddy na telefonie?';

  @override
  String get wearPhoneAppInstall => 'Zainstaluj na telefonie';

  @override
  String get wearPhoneAppOpened => 'Dokończ na telefonie';

  @override
  String get wearPhoneAppOpenFailed => 'Nie udało się połączyć z telefonem.';

  @override
  String get wearSetupDemo => 'Demo';

  @override
  String get wearSettingsTitle => 'Ustawienia';

  @override
  String get wearFromPhone => 'Z telefonu';

  @override
  String get wearFromPhoneUse => 'Użyj tego serwera';

  @override
  String get wearFromPhoneLater => 'Nie teraz';

  @override
  String get wearAuthNone => 'Bez logowania';

  @override
  String get wearFromPhoneWaiting => 'Telefon proponuje inny serwer.';

  @override
  String get wearCurrentServer => 'Obecny serwer';

  @override
  String get wearOk => 'OK';

  @override
  String get commonOn => 'Wł.';

  @override
  String get commonOff => 'Wył.';

  @override
  String get commonAuto => 'Auto';

  @override
  String get queueEdit => 'Edytuj';

  @override
  String get queueEditTitle => 'Edytuj pozycję kolejki';

  @override
  String get queueEditSave => 'Zapisz';

  @override
  String get queueEditSaved => 'Zaktualizowano pozycję kolejki';

  @override
  String get queueCreateTitle => 'Drukuj';

  @override
  String get queueCreateSubmit => 'Drukuj';

  @override
  String get queueCreateAdded => 'Dodano do kolejki';

  @override
  String get queueEditPrintJob => 'Zadanie druku';

  @override
  String get queueEditTarget => 'Cel';

  @override
  String get queueEditSpecificPrinter => 'Konkretna drukarka';

  @override
  String get queueEditPrinter => 'Drukarka';

  @override
  String queueEditAnyModel(String model) {
    return 'Dowolna $model';
  }

  @override
  String get queueEditAnyModelGeneric => 'Dowolny model';

  @override
  String get queueEditTargetModel => 'Model';

  @override
  String get queueEditTargetLocation => 'Lokalizacja';

  @override
  String get queueEditAnyLocation => 'Dowolna lokalizacja';

  @override
  String get queueEditMappingNeedsPrinter =>
      'Wybierz drukarkę, aby zmapować filamenty';

  @override
  String queueEditMappingSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count slotu',
      many: '$count slotów',
      few: '$count sloty',
      one: '$count slot',
    );
    return 'Zmapowano $_temp0';
  }

  @override
  String get queueEditMappingAuto => 'Automatycznie (bez ręcznego mapowania)';

  @override
  String get queueEditPlate => 'Płyta';

  @override
  String queueEditPlateSelected(int plate) {
    return 'Płyta $plate';
  }

  @override
  String queueEditPlateNamed(int plate, String name) {
    return 'Płyta $plate · $name';
  }

  @override
  String queueEditPlateFixed(int plate) {
    return 'To zadanie drukuje płytę $plate';
  }

  @override
  String get queuePlatePickTitle => 'Która płyta?';

  @override
  String queuePlateObjects(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count obiektu',
      many: '$count obiektów',
      few: '$count obiekty',
      one: '1 obiekt',
      zero: 'Brak obiektów',
    );
    return '$_temp0';
  }

  @override
  String get queueEditPrintOptions => 'Opcje druku';

  @override
  String get queueOptBedLevelling => 'Poziomowanie stołu';

  @override
  String get queueOptBedLevellingDesc =>
      'Automatyczne poziomowanie przed drukiem';

  @override
  String get queueOptFlowCali => 'Kalibracja przepływu';

  @override
  String get queueOptFlowCaliDesc => 'Kalibracja przepływu ekstruzji';

  @override
  String get queueOptVibrationCali => 'Kalibracja drgań';

  @override
  String get queueOptVibrationCaliDesc => 'Redukcja artefaktów rezonansu';

  @override
  String get queueOptLayerInspect => 'Inspekcja pierwszej warstwy';

  @override
  String get queueOptLayerInspectDesc => 'Inspekcja AI pierwszej warstwy';

  @override
  String get queueOptTimelapse => 'Timelapse';

  @override
  String get queueOptTimelapseDesc => 'Nagrywanie filmu timelapse';

  @override
  String get queueOptNozzleOffset => 'Kalibracja offsetu dysz';

  @override
  String get queueOptNozzleOffsetDesc =>
      'Kalibracja offsetów dysz między ekstruderami';

  @override
  String get queueEditPreheat => 'Nagrzewanie i wygrzewanie';

  @override
  String get queueEditPreheatDesc =>
      'Nagrzej stół i komorę przed startem druku. Domyślnie z globalnego przełącznika Ustawienia → Workflow.';

  @override
  String get queuePreheatInherit => 'Dziedzicz';

  @override
  String get queueEditChamberTarget =>
      'Nadpisanie temp. komory (°C, puste = domyślna filamentu)';

  @override
  String queueEditChamberTargetRange(int max) {
    return '0–$max °C';
  }

  @override
  String get queueEditWhenToPrint => 'Kiedy drukować';

  @override
  String get queueScheduleAsap => 'ASAP';

  @override
  String get queueScheduleQueue => 'Kolejka';

  @override
  String get queueScheduleSchedule => 'Zaplanuj';

  @override
  String get queueEditPickTime => 'Wybierz datę i godzinę';

  @override
  String get queueEditRequireManualStart => 'Wymagaj ręcznego startu';

  @override
  String get queueBadgeStaged => 'Ręczny start';

  @override
  String get queueBadgeAwaitingReview => 'Czeka na akceptację';

  @override
  String get queueAwaitingReviewRefused =>
      'To zadanie czeka na akceptację: musi je uruchomić ktoś, kto zarządza kolejką.';

  @override
  String get queueEditAwaitingReviewNote =>
      'Twój wydruk czeka na akceptację: ruszy, gdy uruchomi go ktoś, kto zarządza kolejką.';

  @override
  String get queueEditRequirePrevious =>
      'Startuj tylko jeśli poprzedni druk się powiódł';

  @override
  String get queueEditPowerOff => 'Wyłącz drukarkę po zakończeniu';

  @override
  String get queueEditGcodeInjection => 'Wstrzyknij G-code auto-druku';

  @override
  String queueEditGcodeInjectionNoSnippet(String model) {
    return 'Brak G-code dla modelu $model — nic nie zostanie wstrzyknięte.';
  }

  @override
  String get queueEditNoModel => 'Wybierz docelowy model';

  @override
  String get queueEditNoPrinter => 'Wybierz drukarkę';

  @override
  String get queueEditFilamentOverride => 'Nadpisanie filamentu';

  @override
  String get queueEditFilamentOverrideDesc =>
      'Opcjonalnie nadpisz filamenty dla przypisania po modelu. Scheduler dopasuje wybrane filamenty zamiast oryginalnych wartości z 3MF.';

  @override
  String get queueEditNoFilamentReqs =>
      'Brak wymagań filamentowych dla tego zadania.';

  @override
  String get queueEditOriginal => 'Oryginał';

  @override
  String queueEditSlotLabel(String slot, String type) {
    return 'Slot $slot · $type';
  }

  @override
  String get queueEditForceColorMatch => 'Wymuś zgodność koloru';

  @override
  String get queueEditRackPickStale =>
      'Wybrana pozycja już nie pasuje do tego filamentu — wybierz inną, inaczej wydruk zostanie odrzucony przy starcie.';

  @override
  String queueEditRackNoFit(String nozzle) {
    return 'Żadna pozycja w magazynie nie ma dyszy $nozzle — włóż taką albo drukarka wybierze sama.';
  }

  @override
  String get nozzleFlowStandard => 'Standardowa';

  @override
  String get nozzleFlowHigh => 'Wysoki przepływ';

  @override
  String get bugReportMenu => 'Zgłoś błąd lub pomysł';

  @override
  String get bugReportTitle => 'Zgłoś błąd lub pomysł';

  @override
  String get bugReportLogScreens => 'Otwierane ekrany i naciskane przyciski';

  @override
  String get bugReportLogRequests => 'Zapytania do serwera i jego odpowiedzi';

  @override
  String get bugReportLogService =>
      'Podgląd na żywo i to, które powiadomienia usługa w tle wystawiła, a które pominęła';

  @override
  String get bugReportLogErrors =>
      'Błędy i awarie, także te, których nie widzisz';

  @override
  String get bugReportLogSetup =>
      'Wersja aplikacji i serwera, Twój telefon, Twój język';

  @override
  String get bugReportLogNoKey => 'Klucz API ani hasło';

  @override
  String get bugReportLogNoTyping => 'Tekst, który wpisujesz';

  @override
  String get bugReportLogNoAddress =>
      'Adres serwera — tylko http albo https, nazwa albo IP, i port';

  @override
  String get bugReportLogNoData =>
      'Numery seryjne drukarek ani nazwy Twoich plików, modeli i szpul';

  @override
  String get bugReportRequestNoData => 'Nic o Twoich drukarkach ani telefonie';

  @override
  String get usersTitle => 'Użytkownicy';

  @override
  String get usersEmpty => 'Na tym serwerze nie ma kont.';

  @override
  String get usersYou => 'ty';

  @override
  String get usersRoleAdmin => 'Administrator';

  @override
  String get usersRoleUser => 'Użytkownik';

  @override
  String get usersInactive => 'Nieaktywne';

  @override
  String get usersEmailLabel => 'E-mail';

  @override
  String get usersEmailNone => 'brak';

  @override
  String get usersGroupsLabel => 'Grupy';

  @override
  String get usersNoGroups => 'brak';

  @override
  String get usersPermissionsLabel => 'Uprawnienia';

  @override
  String usersPermissionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count uprawnień',
      many: '$count uprawnień',
      few: '$count uprawnienia',
      one: '1 uprawnienie',
      zero: 'brak',
    );
    return '$_temp0';
  }

  @override
  String get usersPermissionsUnknown => 'serwer ich nie podał';

  @override
  String get usersAuthSourceLabel => 'Logowanie';

  @override
  String get usersAuthSourceLocal => 'Konto lokalne';

  @override
  String get usersCreatedLabel => 'Utworzone';

  @override
  String get usersOwnedTitle => 'UTWORZONE PRZEZ TO KONTO';

  @override
  String get usersOwnedArchives => 'Wydruki';

  @override
  String get usersOwnedQueue => 'Kolejka';

  @override
  String get usersOwnedLibrary => 'Pliki';

  @override
  String get usersOwnedFailed =>
      'Nie udało się odczytać, co należy do tego konta.';

  @override
  String get usersCreate => 'Dodaj konto';

  @override
  String get usersCreateTitle => 'Nowe konto';

  @override
  String get usersEdit => 'Edytuj';

  @override
  String get usersEditTitle => 'Edycja konta';

  @override
  String get usersDelete => 'Usuń';

  @override
  String get usersSave => 'Zapisz';

  @override
  String get usersSaved => 'Zapisano konto';

  @override
  String get usersSaveFailed => 'Nie udało się zapisać konta.';

  @override
  String get usersDeleted => 'Konto usunięte';

  @override
  String get usersFieldUsername => 'Nazwa użytkownika';

  @override
  String get usersFieldEmail => 'E-mail (opcjonalnie)';

  @override
  String get usersFieldEmailRequired => 'E-mail';

  @override
  String get usersFieldPassword => 'Hasło';

  @override
  String get usersFieldNewPassword => 'Nowe hasło';

  @override
  String get usersFieldConfirmPassword => 'Powtórz hasło';

  @override
  String get usersFieldActive => 'Aktywne';

  @override
  String get usersFieldGroups => 'Grupy';

  @override
  String get usersGroupSystem => '(wbudowana)';

  @override
  String get usersFieldRequired => 'Uzupełnij to pole';

  @override
  String get usersPasswordsDoNotMatch => 'Hasła się różnią.';

  @override
  String get usersGroupsAdminHint =>
      'Administratorem czyni konto członkostwo w grupie Administrators.';

  @override
  String get usersActiveHint => 'Nieaktywne konto nie zaloguje się.';

  @override
  String get usersEmailAdvancedHint =>
      'Ten serwer wysyła hasło mailem, więc potrzebuje adresu.';

  @override
  String get usersPasswordMailed =>
      'Serwer sam ustala hasło i wysyła je na ten adres. Nikt go nie zobaczy — Ty też nie.';

  @override
  String get usersNoSmtpWarning =>
      'Serwer poczty nie jest skonfigurowany, więc ta wiadomość nie dojdzie — konto powstanie z hasłem, którego nikt nie zna.';

  @override
  String get usersLdapPasswordNote =>
      'To konto loguje się przez katalog (LDAP). Hasło jest po jego stronie i nie ustawisz go stąd.';

  @override
  String get usersPasswordKeepHint => 'Zostaw puste, żeby nie zmieniać hasła.';

  @override
  String get usersPasswordRulesHint =>
      'Co najmniej 8 znaków, w tym wielka i mała litera, cyfra i znak specjalny.';

  @override
  String get usersPasswordTooShort => 'Co najmniej 8 znaków.';

  @override
  String get usersPasswordNoUppercase => 'Dodaj wielką literę.';

  @override
  String get usersPasswordNoLowercase => 'Dodaj małą literę.';

  @override
  String get usersPasswordNoDigit => 'Dodaj cyfrę.';

  @override
  String get usersPasswordNoSpecial => 'Dodaj znak specjalny.';

  @override
  String usersDeleteTitle(String username) {
    return 'Usunąć $username?';
  }

  @override
  String get usersDeleteBody =>
      'Konto, jego klucze API i stan logowania znikają. Tego nie da się cofnąć.';

  @override
  String usersDeleteOwnsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'To konto utworzyło $count rzeczy',
      many: 'To konto utworzyło $count rzeczy',
      few: 'To konto utworzyło $count rzeczy',
      one: 'To konto utworzyło 1 rzecz',
    );
    return '$_temp0';
  }

  @override
  String get usersDeleteItemsToo => 'Usuń je razem z kontem';

  @override
  String get usersDeleteItemsTooHint =>
      'Wydruki, pozycje w kolejce i pliki znikną razem z kontem.';

  @override
  String get usersDeleteItemsKeepHint =>
      'Wydruki, pozycje w kolejce i pliki zostaną, bez właściciela.';

  @override
  String get usersDeleteConfirm => 'Usuń';

  @override
  String get usersErrLastAdmin =>
      'To ostatni administrator — serwer musi mieć jednego.';

  @override
  String get usersErrLastAdminDelete =>
      'Nie można usunąć ostatniego administratora — nie zostałby nikt do zarządzania serwerem.';

  @override
  String get usersErrLastAdminDeactivate =>
      'Nie można wyłączyć ostatniego administratora — nie zostałby nikt do zarządzania serwerem.';

  @override
  String get usersErrLastAdminRole =>
      'Nie można odebrać roli ostatniemu administratorowi — nie zostałby nikt do zarządzania serwerem.';

  @override
  String get usersErrSelfDelete =>
      'Nie usuniesz konta, na którym jesteś zalogowany.';

  @override
  String get usersErrUsernameTaken => 'Ta nazwa jest już zajęta.';

  @override
  String get usersErrEmailTaken =>
      'Ten e-mail jest już przypisany do innego konta.';

  @override
  String get usersErrLdapPassword =>
      'Hasła konta z katalogu (LDAP) nie ustawisz tutaj.';

  @override
  String get usersErrEmailRequired =>
      'Ten serwer wymaga adresu e-mail dla nowego konta.';

  @override
  String get usersErrPasswordRequired =>
      'Ten serwer wymaga hasła dla nowego konta.';

  @override
  String get usersErrGroupsInvalid =>
      'Którejś z grup już nie ma — otwórz formularz jeszcze raz.';

  @override
  String get groupsTitle => 'Grupy';

  @override
  String get groupsEmpty => 'Na tym serwerze nie ma grup.';

  @override
  String get groupsNoDescription => 'Bez opisu';

  @override
  String get groupsSystemPill => 'Wbudowana';

  @override
  String get groupsSystemNote =>
      'Wbudowanej grupy nie zmienisz z nazwy ani z uprawnień — zmienić można tylko to, kto do niej należy.';

  @override
  String groupsMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count konta',
      many: '$count kont',
      few: '$count konta',
      one: '1 konto',
      zero: 'brak kont',
    );
    return '$_temp0';
  }

  @override
  String groupsPermissionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count uprawnienia',
      many: '$count uprawnień',
      few: '$count uprawnienia',
      one: '1 uprawnienie',
      zero: 'brak uprawnień',
    );
    return '$_temp0';
  }

  @override
  String get groupsMembersHeader => 'CZŁONKOWIE';

  @override
  String get groupsNoMembers => 'Nikt nie należy do tej grupy.';

  @override
  String get groupsAddMember => 'Dodaj konto';

  @override
  String groupsAddMemberTitle(String group) {
    return 'Dodaj do: $group';
  }

  @override
  String get groupsEveryoneIsIn => 'Wszystkie konta są już w tej grupie.';

  @override
  String get groupsRemoveMember => 'Usuń z grupy';

  @override
  String groupsRemoveMemberQuestion(String username, String group) {
    return 'Usunąć $username z grupy $group?';
  }

  @override
  String get groupsRemoveMemberBody =>
      'Konto zostaje i traci to, co dawała mu ta grupa.';

  @override
  String get groupsCreate => 'Nowa grupa';

  @override
  String get groupsCreateTitle => 'Nowa grupa';

  @override
  String get groupsEditTitle => 'Edycja grupy';

  @override
  String get groupsDelete => 'Usuń grupę';

  @override
  String get groupsSaved => 'Zapisano grupę';

  @override
  String get groupsDeleted => 'Grupa usunięta';

  @override
  String groupsDeleteQuestion(String group) {
    return 'Usunąć grupę $group?';
  }

  @override
  String get groupsDeleteBody =>
      'Uprawnienia, które dawała, znikają razem z nią.';

  @override
  String groupsDeleteBodyWithMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Należy do niej $count konta i zostają — tracą tylko to, co dawała ta grupa.',
      many:
          'Należy do niej $count kont i zostają — tracą tylko to, co dawała ta grupa.',
      few:
          'Należą do niej $count konta i zostają — tracą tylko to, co dawała ta grupa.',
      one:
          'Należy do niej 1 konto i zostaje — traci tylko to, co dawała ta grupa.',
    );
    return '$_temp0';
  }

  @override
  String get groupsFieldName => 'Nazwa';

  @override
  String get groupsFieldDescription => 'Do czego służy';

  @override
  String get groupsSystemFormNote =>
      'Grupa wbudowana: nazwę i uprawnienia ustala serwer. Stąd zmienisz tylko opis.';

  @override
  String get groupsPermissionsHeader => 'UPRAWNIENIA';

  @override
  String groupsPermissionsSelected(int count) {
    return 'zaznaczono $count';
  }

  @override
  String get groupsAdvancedPermissions => 'Administracja serwerem';

  @override
  String get groupsAdvancedHint =>
      'Użytkownicy, klucze API, ustawienia, kopie zapasowe — to, na co sama apka nie ma ekranów.';

  @override
  String get serverSettingsMenu => 'Ustawienia serwera';

  @override
  String get serverSettingsTitle => 'Ustawienia serwera';

  @override
  String get serverSettingsQueueSubtitle =>
      'Planowanie, nagrzewanie, trzymanie ciepłego stołu i pytanie o wynik wydruku';

  @override
  String get serverSettingsMaintenanceSubtitle =>
      'Typy zadań i interwały dla poszczególnych drukarek';

  @override
  String get serverSettingsAdminSubtitle => 'Konta, grupy i klucze API';

  @override
  String get serverSettingsCloudSubtitle =>
      'Konto Bambu, z którego serwer pobiera modele';

  @override
  String get queueSettingsTitle => 'Kolejka i nagrzewanie';

  @override
  String get queueSettingsReadOnlyApiKey =>
      'Klucz API nigdy nie zapisze ustawień serwera. Żeby je zmienić, zaloguj się kontem.';

  @override
  String get queueSettingsReadOnlyPermission =>
      'Twoje konto może te ustawienia czytać, ale nie zmieniać.';

  @override
  String get queueSettingsUnavailable =>
      'Ten serwer nie zgłasza żadnego z tych ustawień. Albo jest od nich starszy, albo nie udało się ich odczytać — pociągnij w dół, żeby spróbować ponownie.';

  @override
  String get queueSettingsQueueHeader => 'Kolejka';

  @override
  String get queueSettingsPlateClearTitle => 'Potwierdzenie pustego stołu';

  @override
  String get queueSettingsPlateClearDesc =>
      'Po wydruku drukarka czeka, aż ktoś potwierdzi, że stół jest pusty.';

  @override
  String get queueSettingsShortestFirstTitle => 'Najkrótsze zadanie pierwsze';

  @override
  String get queueSettingsShortestFirstDesc =>
      'Bierze najkrótsze czekające zadanie zamiast tego, które czeka najdłużej.';

  @override
  String queueSettingsMaxUploads(int count) {
    return 'Pliki wysyłane równocześnie: $count';
  }

  @override
  String get queueSettingsPreheatHeader => 'Nagrzewanie wstępne';

  @override
  String get queueSettingsPreheatTitle => 'Nagrzewaj przed zadaniem';

  @override
  String get queueSettingsPreheatDesc =>
      'Rozgrzewa komorę, zanim plik pójdzie na drukarkę. Pojedyncze zadanie w kolejce może to nadpisać.';

  @override
  String queueSettingsPreheatMaxWait(String duration) {
    return 'Limit czekania na komorę: $duration';
  }

  @override
  String queueSettingsPreheatSoak(String duration) {
    return 'Wygrzewanie po osiągnięciu temperatury: $duration';
  }

  @override
  String get queueSettingsNoSoak => 'bez wygrzewania';

  @override
  String get queueSettingsPreheatOffNote =>
      'Nagrzewanie jest wyłączone, więc poniższe ustawienia nic nie zmieniają.';

  @override
  String get queueSettingsKeepWarmHeader => 'Utrzymywanie ciepła';

  @override
  String get queueSettingsKeepWarmTitle =>
      'Trzymaj stół ciepły między wydrukami';

  @override
  String get queueSettingsKeepWarmDesc =>
      'Dopóki nikt nie zdejmie gotowego wydruku, stół zostaje gorący — kolejne zadanie z grzaną komorą nie startuje wtedy z zimnego. Przy PLA i PETG pomijane.';

  @override
  String queueSettingsKeepWarmTemp(int temp) {
    return 'Temperatura stołu grzejącego komorę: $temp °C';
  }

  @override
  String queueSettingsKeepWarmMax(String duration) {
    return 'Maksymalny czas utrzymywania ciepła: $duration';
  }

  @override
  String get queueSettingsMaxUploadsDesc =>
      'Zanim zadanie z kolejki wystartuje, jego plik idzie na drukarkę przez FTP, co potrafi trwać minuty. To jest liczba takich transferów naraz — ma znaczenie dopiero przy kilku drukarkach.';

  @override
  String get queueSettingsPreheatMaxWaitDesc =>
      'X1C i P2S nie mają grzałki komory — komora nagrzewa się od stołu, co potrafi zająć 15–30 minut. Po tym czasie kolejka przestaje czekać i przechodzi do wygrzewania.';

  @override
  String get queueSettingsPreheatSoakDesc =>
      'Dodatkowy czas w temperaturze po osiągnięciu jej przez komorę albo po wyczerpaniu limitu powyżej. Zero pomija ten etap.';

  @override
  String get queueSettingsKeepWarmTempDesc =>
      '90 podtrzymuje ciepło komory w zamkniętej drukarce i wyzwala dokupione grzałki komory, które zwykle załączają się przy stole 80. Wyższa temperatura stołu z pliku i tak wygrywa.';

  @override
  String get queueSettingsKeepWarmMaxDesc =>
      'Ustaw tyle, ile realnie zajmuje Ci dojście do drukarki. Za krótko kosztuje tylko tyle, że kolejny wydruk grzeje od zera; bez limitu nieodebrany wydruk trzymałby stół gorący w nieskończoność.';

  @override
  String get queueSettingsKeepWarmOffNote =>
      'Utrzymywanie ciepła jest wyłączone. Temperatura stołu powyżej działa też przy nagrzewaniu wstępnym.';

  @override
  String get adminTitle => 'Administracja';

  @override
  String adminSignedInAs(String username) {
    return 'Zalogowany jako $username';
  }

  @override
  String get adminUsersSubtitle => 'Kto ma konto i co każdemu wolno';

  @override
  String get adminGroupsSubtitle => 'Zestawy uprawnień i kto je ma';

  @override
  String get adminApiKeysSubtitle =>
      'Dostęp dla wszystkiego, co nie jest tą apką';

  @override
  String get apiKeysTitle => 'Klucze API';

  @override
  String get apiKeysEmpty => 'Nie wydano żadnego klucza.';

  @override
  String get apiKeysCreate => 'Nowy klucz';

  @override
  String get apiKeysCreateTitle => 'Nowy klucz API';

  @override
  String get apiKeysEditTitle => 'Edycja klucza';

  @override
  String get apiKeysSaved => 'Zapisano klucz';

  @override
  String get apiKeysRevoke => 'Odwołaj';

  @override
  String get apiKeysRevoked => 'Klucz odwołany';

  @override
  String apiKeysRevokeQuestion(String name) {
    return 'Odwołać klucz $name?';
  }

  @override
  String get apiKeysRevokeBody =>
      'Wszystko, co go używa, przestanie działać natychmiast. Tego nie da się cofnąć — trzeba będzie wydać nowy klucz.';

  @override
  String apiKeysLastUsed(String date) {
    return 'użyty $date';
  }

  @override
  String get apiKeysNeverUsed => 'nieużywany';

  @override
  String get apiKeysDisabled => 'Wyłączony';

  @override
  String get apiKeysExpired => 'Wygasł';

  @override
  String apiKeysExpiresOn(String date) {
    return 'do $date';
  }

  @override
  String apiKeysPrinterLimited(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count drukarki',
      many: '$count drukarek',
      few: '$count drukarki',
      one: '1 drukarka',
    );
    return '$_temp0';
  }

  @override
  String get apiKeysLegacy => 'Bez właściciela';

  @override
  String get apiKeysFieldName => 'Nazwa';

  @override
  String get apiKeysFieldNameHint =>
      'Co go trzyma — „Home Assistant”, „SpoolBuddy”.';

  @override
  String get apiKeysFieldEnabled => 'Aktywny';

  @override
  String get apiKeysFieldEnabledHint =>
      'Wyłączenie zatrzymuje klucz bez kasowania go.';

  @override
  String get apiKeysScopesHeader => 'CO MU WOLNO';

  @override
  String get apiKeysScopesHint =>
      'Klucz nigdy nie zarządza kontami, grupami, kluczami ani ustawieniami — serwer odmawia tego każdemu kluczowi.';

  @override
  String get apiKeysPrintersHeader => 'DRUKARKI';

  @override
  String get apiKeysAllPrinters => 'Wszystkie drukarki';

  @override
  String get apiKeysAllPrintersHint =>
      'Wyłącz, żeby wskazać, których drukarek klucz dotyczy.';

  @override
  String get apiKeysExpiryHeader => 'WAŻNOŚĆ';

  @override
  String get apiKeysNoExpiry => 'Bezterminowy';

  @override
  String get apiKeysExpiryHint =>
      'Dotknij, aby wybrać datę, po której klucz przestanie działać.';

  @override
  String get apiKeysExpiryClear => 'Bezterminowy';

  @override
  String get apiKeysCreatedTitle => 'Klucz utworzony';

  @override
  String get apiKeysCreatedWarning =>
      'Skopiuj go teraz. Serwer trzyma tylko skrót — to ostatni moment, kiedy można go pokazać.';

  @override
  String get apiKeysCopy => 'Kopiuj';

  @override
  String get apiKeysCopied => 'Skopiowano klucz';

  @override
  String get apiKeysCreatedDone => 'Gotowe';

  @override
  String get apiKeyScopeRead => 'Odczyt stanu';

  @override
  String get apiKeyScopeReadHint =>
      'Drukarki, kolejka, archiwum, pliki, statystyki — tylko odczyt.';

  @override
  String get apiKeyScopeQueue => 'Kolejka';

  @override
  String get apiKeyScopeControl => 'Sterowanie drukarkami';

  @override
  String get apiKeyScopeControlHint =>
      'Pauza, stop, temperatury, AMS, gniazdka.';

  @override
  String get apiKeyScopeLibrary => 'Pliki';

  @override
  String get apiKeyScopeInventory => 'Filamenty';

  @override
  String get apiKeyScopeMaintenance => 'Konserwacja';

  @override
  String get apiKeyScopeArchives => 'Archiwum';

  @override
  String get apiKeyScopeProjects => 'Projekty';

  @override
  String get apiKeyScopeCloud => 'Bambu Cloud';

  @override
  String get apiKeyScopeCloudHint =>
      'Czyta chmurę w imieniu konta, które wydaje klucz. Wymaga włączonego logowania po stronie serwera.';

  @override
  String get apiKeyScopeEnergy => 'Cena energii';

  @override
  String get apiKeyScopeEnergyHint =>
      'Jedyne ustawienie, które klucz może zapisać — do taryfy dynamicznej.';

  @override
  String get apiKeyScopeNotifications => 'Wysyłanie powiadomień';

  @override
  String get apiKeyScopeNotificationsHint =>
      'Pozwala innej aplikacji wysłać wiadomość do kanałów powiadomień, które przyjmują wiadomości od połączonych aplikacji. Właściciel klucza musi też mieć uprawnienie do zarządzania powiadomieniami.';

  @override
  String get printLogTitle => 'Log wydruków';

  @override
  String get printLogSearchHint => 'Szukaj przebiegów';

  @override
  String get printLogEmpty => 'Brak zapisanych przebiegów';

  @override
  String get printLogNoMatches => 'Żaden przebieg nie pasuje do filtrów';

  @override
  String get printLogLoadFailed => 'Nie udało się wczytać logu wydruków';

  @override
  String get printLogFilters => 'Filtry';

  @override
  String get printLogFilterPrinter => 'Drukarka';

  @override
  String get printLogFilterUser => 'Użytkownik';

  @override
  String get printLogFilterStatus => 'Status';

  @override
  String get printLogFilterDates => 'Zakres dat';

  @override
  String get printLogAnyPrinter => 'Dowolna drukarka';

  @override
  String get printLogAnyUser => 'Dowolny';

  @override
  String get printLogAnyStatus => 'Dowolny status';

  @override
  String get printLogNoUser => 'Bez użytkownika';

  @override
  String get printLogOrphan => 'Archiwum usunięte';

  @override
  String printLogShowing(int loaded, int total) {
    return '$loaded z $total';
  }

  @override
  String get printLogLoadMore => 'Wczytaj więcej';

  @override
  String get printLogSort => 'Sortuj według';

  @override
  String get printLogSortDate => 'Data';

  @override
  String get printLogSortName => 'Nazwa';

  @override
  String get printLogSortPrinter => 'Drukarka';

  @override
  String get printLogSortUser => 'Użytkownik';

  @override
  String get printLogSortStatus => 'Status';

  @override
  String get printLogSortDuration => 'Czas trwania';

  @override
  String get printLogSortFilament => 'Zużycie filamentu';

  @override
  String get printLogSortCost => 'Koszt';

  @override
  String get printLogSortEnergy => 'Energia';

  @override
  String get printLogSortDirection => 'Kierunek';

  @override
  String get printLogSortDescending => 'Malejąco';

  @override
  String get printLogSortAscending => 'Rosnąco';

  @override
  String get printLogStatusCompleted => 'Ukończony';

  @override
  String get printLogStatusFailed => 'Nieudany';

  @override
  String get printLogStatusStopped => 'Zatrzymany';

  @override
  String get printLogStatusCancelled => 'Anulowany';

  @override
  String get printLogStatusSkipped => 'Pominięty';

  @override
  String get printLogStatusAborted => 'Przerwany';

  @override
  String printLogEnergy(String value) {
    return '$value kWh';
  }

  @override
  String get printLogClassifyTitle => 'Sklasyfikuj przebieg';

  @override
  String get printLogDetailStarted => 'Rozpoczęto';

  @override
  String get printLogDetailFinished => 'Zakończono';

  @override
  String get printLogDetailDuration => 'Czas trwania';

  @override
  String get printLogDetailFilament => 'Filament';

  @override
  String get printLogDetailCost => 'Koszt';

  @override
  String get printLogDetailEnergy => 'Energia';

  @override
  String get printLogFailureCause => 'Przyczyna niepowodzenia';

  @override
  String get printLogNoClassification => 'Bez klasyfikacji';

  @override
  String get printLogStatusLabel => 'Status';

  @override
  String get printLogCountsAsFailure =>
      'Liczy się jako niepowodzenie — ten przebieg i jego przyczyna trafiają do analizy awarii.';

  @override
  String get printLogNotCountedAsFailure =>
      'Nie liczy się jako niepowodzenie, więc przyczyna nie trafi do analizy awarii.';

  @override
  String printLogStatusOneWay(String status) {
    return 'Ten serwer nie potrafi zapisać z powrotem „$status”. Po zmianie nie da się tam wrócić.';
  }

  @override
  String get printLogSave => 'Zapisz';

  @override
  String get printLogSaveFailed => 'Nie udało się zapisać klasyfikacji';

  @override
  String get printLogDelete => 'Usuń przebieg';

  @override
  String get printLogDeleteTitle => 'Usunąć ten przebieg?';

  @override
  String get printLogDeleteBody =>
      'Zniknie z logu, a jego filament, koszt i czas znikną ze statystyk. Archiwum, do którego wskazuje, zostaje.';

  @override
  String get printLogDeleteFailed => 'Nie udało się usunąć przebiegu';

  @override
  String get printLogClear => 'Wyczyść log wydruków';

  @override
  String get printLogClearTitle => 'Wyczyścić cały log wydruków?';

  @override
  String printLogClearBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zniknie wszystkie $count przebiegów',
      many: 'Zniknie wszystkie $count przebiegów',
      few: 'Znikną wszystkie $count przebiegi',
      one: 'Zniknie jedyny przebieg w logu',
    );
    return '$_temp0 — wszystkich użytkowników, nie tylko Twoje — a ich filament, koszt i czas znikną ze statystyk. Archiwum i kolejka zostają nietknięte. Tego nie da się cofnąć.';
  }

  @override
  String get printLogClearBodyFiltered =>
      'Zniknie każdy przebieg w logu — wszystkich użytkowników, nie tylko Twoje, i włączony filtr tego nie zawęża — a ich filament, koszt i czas znikną ze statystyk. Archiwum i kolejka zostają nietknięte. Tego nie da się cofnąć.';

  @override
  String printLogCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Usunięto $count przebiegów',
      many: 'Usunięto $count przebiegów',
      few: 'Usunięto $count przebiegi',
      one: 'Usunięto $count przebieg',
    );
    return '$_temp0';
  }

  @override
  String get printLogClearFailed => 'Nie udało się wyczyścić logu wydruków';

  @override
  String get failureReasonAdhesion => 'Brak przyczepności do stołu';

  @override
  String get failureReasonSpaghetti => 'Spaghetti / oderwany wydruk';

  @override
  String get failureReasonLayerShift => 'Przesunięcie warstw';

  @override
  String get failureReasonCloggedNozzle => 'Zapchana dysza';

  @override
  String get failureReasonFilamentRunout => 'Koniec filamentu';

  @override
  String get failureReasonWarping => 'Odkształcenie (warping)';

  @override
  String get failureReasonStringing => 'Nitkowanie';

  @override
  String get failureReasonUnderExtrusion => 'Niedomiar ekstruzji';

  @override
  String get failureReasonPowerFailure => 'Zanik zasilania';

  @override
  String get failureReasonUserCancelled => 'Anulowany przez użytkownika';

  @override
  String get failureReasonOther => 'Inna';

  @override
  String get failureReasonUnknown => 'Nieznana';

  @override
  String get appSettingsMenu => 'Ustawienia aplikacji';

  @override
  String get appSettingsTitle => 'Ustawienia aplikacji';

  @override
  String get appearanceTitle => 'Wygląd';

  @override
  String get appearanceAccent => 'Kolor akcentu';

  @override
  String get appearanceAccentBambuddy => 'Zieleń Bambuddy';

  @override
  String get appearanceAccentSystem => 'Systemowy (Material You)';

  @override
  String get appearanceAccentBlue => 'Niebieski';

  @override
  String get appearanceAccentPurple => 'Fioletowy';

  @override
  String get appearanceAccentOrange => 'Pomarańczowy';

  @override
  String get appearanceAccentPink => 'Różowy';

  @override
  String get appearanceAccentGraphite => 'Grafitowy';

  @override
  String get appearanceMode => 'Motyw';

  @override
  String get appearanceModeSystem => 'Systemowy';

  @override
  String get appearanceModeLight => 'Jasny';

  @override
  String get appearanceModeDark => 'Ciemny';

  @override
  String get appSettingsPhone => 'Telefon';

  @override
  String get appSettingsLabelPrinter => 'Drukarka';

  @override
  String get watchSettingsTitle => 'Zegarek';

  @override
  String get watchThemeFromFace => 'Motyw z tarczy';

  @override
  String get watchThemeFromFaceDesc =>
      'Wear OS 6 lub nowszy. Gdy tarcza nie daje kolorów, zegarek bierze motyw z telefonu.';

  @override
  String get watchThemeFromPhone => 'Motyw z telefonu';

  @override
  String get watchThemeFromPhoneDesc =>
      'Ten sam kolor akcentu co w tej aplikacji.';

  @override
  String get appSettingsNotificationsSubtitle =>
      'Które zdarzenia wysyłają powiadomienie i przy jakich progach';

  @override
  String get collapsePrinterCardsTitle => 'Zwinięte karty drukarek';

  @override
  String get collapsePrinterCardsDesc =>
      'Karty otwierają się z samą nazwą, statusem i postępem wydruku. Każdą nadal można rozwinąć.';

  @override
  String get printerCardExpand => 'Rozwiń kartę';

  @override
  String get printerCardCollapse => 'Zwiń kartę';

  @override
  String get ordersTitle => 'Zamówienia';

  @override
  String get ordersEmpty => 'Brak zamówień o tym statusie.';

  @override
  String get ordersFilterActive => 'Aktywne';

  @override
  String get ordersFilterCompleted => 'Ukończone';

  @override
  String get ordersFilterCancelled => 'Anulowane';

  @override
  String get ordersFilterAll => 'Wszystkie';

  @override
  String get ordersStatusActive => 'Aktywne';

  @override
  String get ordersStatusCompleted => 'Ukończone';

  @override
  String get ordersStatusCancelled => 'Anulowane';

  @override
  String get ordersStatusUnknown => 'Nieznany status';

  @override
  String get ordersGroupingOnly => 'Tylko grupowanie';

  @override
  String ordersBy(String name) {
    return 'Dodane przez $name';
  }

  @override
  String ordersDue(String date) {
    return 'Termin: $date';
  }

  @override
  String ordersProgress(int completed, int total) {
    return 'Gotowe: $completed z $total';
  }

  @override
  String ordersPrinting(int count) {
    return 'W druku: $count';
  }

  @override
  String ordersPending(int count) {
    return 'Czeka: $count';
  }

  @override
  String ordersFailed(int count) {
    return 'Nieudane: $count';
  }

  @override
  String ordersOwed(int count) {
    return 'Do zrobienia: $count';
  }

  @override
  String ordersCostSoFar(String amount) {
    return 'Koszt dotąd: $amount';
  }

  @override
  String ordersStrandedNotice(int runs, int owed) {
    return '$runs z $owed wydruków nie da się dodać: dodaj ich płytę raz z pliku.';
  }

  @override
  String get ordersStrandedPlate => 'Dodaj tę płytę raz z pliku';

  @override
  String ordersPlateProgress(int completed, int target) {
    return '$completed z $target';
  }

  @override
  String get ordersWholeFile => 'Cały plik';

  @override
  String ordersDispatchRemaining(int count) {
    return 'Dodaj brakujące ($count)';
  }

  @override
  String get ordersDispatchPlate => 'Dodaj brakujące';

  @override
  String ordersDispatched(String name) {
    return 'Dodano do kolejki brakujące wydruki zamówienia $name';
  }

  @override
  String get ordersCancel => 'Anuluj zamówienie';

  @override
  String get ordersCancelTitle => 'Anulować to zamówienie?';

  @override
  String get ordersCancelBody =>
      'Wydruki czekające w kolejce zostaną anulowane, a zamówienie przestanie wymagać tego, czego jeszcze nie wyprodukowano. Wydruk, który już trwa, będzie kontynuowany.';

  @override
  String get ordersCancelled => 'Zamówienie anulowane';

  @override
  String get ordersUngroup => 'Rozgrupuj';

  @override
  String get ordersUngroupTitle => 'Rozgrupować tę partię?';

  @override
  String get ordersUngroupBody =>
      'Jej pozycje zostaną w kolejce jako osobne zadania.';

  @override
  String get ordersUngroupOrderBody =>
      'Jej pozycje zostaną w kolejce jako osobne zadania. Gdy żadna nie zostanie w zamówieniu, zostanie ono usunięte razem z celami i postępem; pozycje innych użytkowników, których nie możesz zmieniać, utrzymają je.';

  @override
  String ordersUngrouped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Rozgrupowano $count pozycji',
      many: 'Rozgrupowano $count pozycji',
      few: 'Rozgrupowano $count pozycje',
      one: 'Rozgrupowano 1 pozycję',
      zero: 'Nie było czego rozgrupować',
    );
    return '$_temp0';
  }

  @override
  String ordersErrStranded(String plates) {
    return 'Dla: $plates nie ma już zadania w kolejce ani ukończonego wydruku, z którego można skopiować ustawienia. Dodaj płytę raz z pliku, a resztę stąd.';
  }

  @override
  String get ordersErrCancelled => 'To zamówienie jest anulowane.';

  @override
  String get ordersErrGone => 'To zamówienie już nie istnieje.';

  @override
  String queueInBatch(String name) {
    return 'Partia: $name';
  }

  @override
  String get orderEditTitle => 'Edytuj zamówienie';

  @override
  String get orderEditSave => 'Zapisz';

  @override
  String get orderEditName => 'Nazwa';

  @override
  String get orderEditErrName => 'Zamówienie musi mieć nazwę.';

  @override
  String get orderEditDue => 'Termin';

  @override
  String get orderEditDueNone => 'Bez terminu';

  @override
  String get orderEditDueHint =>
      'Serwer pozwala zmienić termin, ale nie usunąć go.';

  @override
  String get orderEditProject => 'Projekt';

  @override
  String get orderEditProjectNone => 'Bez projektu';

  @override
  String get orderEditProjectHint =>
      'Serwer pozwala przenieść zamówienie do innego projektu, ale nie wyjąć go z projektu.';

  @override
  String get orderEditNotes => 'Notatki';

  @override
  String get orderEditTargets => 'Wydruki na płytę';

  @override
  String get orderEditTargetsHint =>
      'Obniżenie celu nie anuluje wydruków już dodanych do kolejki; 0 oznacza, że płyta nie jest potrzebna.';

  @override
  String orderEditPlateDone(int count) {
    return 'Gotowe dotąd: $count';
  }

  @override
  String get orderEditSaved => 'Zamówienie zapisane';

  @override
  String get orderEditErrNothingAsked =>
      'Co najmniej jedna płyta musi mieć cel większy od 0.';

  @override
  String get orderEditErrProject => 'Ten projekt już nie istnieje.';

  @override
  String get ordersEdit => 'Edytuj';

  @override
  String get ordersReopen => 'Wznów zamówienie';

  @override
  String get ordersReopened => 'Zamówienie wznowione';

  @override
  String get ordersGroup => 'Grupuj zadania z kolejki';

  @override
  String get ordersGroupName => 'Nazwa partii';

  @override
  String get ordersGroupHint =>
      'Wybierz co najmniej dwa czekające zadania, które nie są jeszcze w partii.';

  @override
  String get ordersGroupEmpty =>
      'Nie ma czego grupować: poza partiami czeka mniej niż dwa zadania.';

  @override
  String get ordersGroupConfirm => 'Grupuj';

  @override
  String ordersGrouped(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zgrupowano $count zadania jako $name',
      many: 'Zgrupowano $count zadań jako $name',
      few: 'Zgrupowano $count zadania jako $name',
      one: 'Zgrupowano 1 zadanie jako $name',
    );
    return '$_temp0';
  }

  @override
  String ordersPlateDispatched(String plate, String name) {
    return 'Dodano do kolejki brakujące wydruki płyty $plate ($name)';
  }

  @override
  String get queueEditCopies => 'Kopie';

  @override
  String get queueEditCopiesHint =>
      'Kopie trafią do kolejki jako jedna partia.';

  @override
  String get queueEditCopiesOrder =>
      'Powstanie zamówienie: nieudaną kopię dodasz ponownie w Zamówieniach.';

  @override
  String get ordersGroupedNone => 'Nie udało się zgrupować żadnego zadania.';

  @override
  String get orderEditTargetLess => 'O jeden wydruk mniej';

  @override
  String get orderEditTargetMore => 'O jeden wydruk więcej';

  @override
  String get queueEditOrderRefused =>
      'Nie udało się utworzyć zamówienia, więc kopie trafiły do kolejki jako zwykła partia.';

  @override
  String get inventoryQuantityLess => 'O jedną szpulę mniej do dodania';

  @override
  String get inventoryQuantityMore => 'O jedną szpulę więcej do dodania';

  @override
  String get outcomeGoodPart => 'Udany';

  @override
  String get outcomeRejected => 'Odrzucony';

  @override
  String get outcomeAwaiting => 'Czeka na ocenę';

  @override
  String get outcomeNotRecorded => 'Bez oceny';

  @override
  String get outcomeSourceDialog => 'Zapisano w aplikacji.';

  @override
  String get outcomeSourceLink => 'Zapisano linkiem z powiadomienia.';

  @override
  String get outcomeSourcePlateClear =>
      'Zapisano przy oznaczeniu płyty jako pustej.';

  @override
  String get outcomeSourcePrinterCard => 'Zapisano z karty drukarki.';

  @override
  String get outcomeSourceApi => 'Zapisano przez API.';

  @override
  String get outcomeSourceReaction => 'Zapisano reakcją na czacie.';

  @override
  String get outcomeTitle => 'Jak wyszedł wydruk?';

  @override
  String get outcomeGood => 'Udany';

  @override
  String get outcomeReject => 'Odrzucony';

  @override
  String get outcomeLater => 'Zapytaj później';

  @override
  String get outcomeClear => 'Usuń ocenę';

  @override
  String get outcomeRejectReason => 'Powód odrzucenia (opcjonalnie)';

  @override
  String get outcomeNoReason => 'Bez powodu';

  @override
  String get outcomeSaveReject => 'Zapisz';

  @override
  String get outcomeRejectAndReprint => 'Drukuj ponownie';

  @override
  String get outcomeSavedGood => 'Oznaczono jako udany';

  @override
  String get outcomeSavedReject => 'Oznaczono jako odrzucony';

  @override
  String get outcomeCleared => 'Usunięto ocenę';

  @override
  String get outcomeUnsupported =>
      'Serwer nie zapisał oceny. Zaktualizuj serwer, aby zapisywać oceny wydruków.';

  @override
  String get queueOptConfirmOutcome => 'Zapytaj o wynik';

  @override
  String get queueOptConfirmOutcomeDesc =>
      'Po zakończeniu zapyta, czy wydruk wyszedł dobrze';

  @override
  String get queueSettingsOutcomeHeader => 'Ocena wydruku';

  @override
  String get queueSettingsOutcomeDefaultTitle =>
      'Pytaj o wynik nowych wydruków';

  @override
  String get queueSettingsOutcomeDefaultDesc =>
      'Nowe zadania domyślnie pytają o wynik — w formularzu druku, gdzie każde zadanie może to zmienić, i tam, gdzie formularza nie ma, jak przy dodaniu kilku plików naraz do kolejki czy uruchomieniu pipeline’u.';

  @override
  String get queueSettingsOutcomeExternalTitle =>
      'Pytaj też o wydruki spoza Bambuddy';

  @override
  String get queueSettingsOutcomeExternalDesc =>
      'Wydruk uruchomiony na drukarce, w Bambu Studio albo w Bambu Handy, który Bambuddy zapisuje w archiwum, też dostaje pytanie o wynik.';

  @override
  String get queueSettingsOutcomePlateClearTitle =>
      'Uznaj wydruk bez oceny za udany po potwierdzeniu pustego stołu';

  @override
  String get queueSettingsOutcomePlateClearDesc =>
      'Gdy ktoś potwierdzi, że stół jest pusty — a przy wyłączonym potwierdzaniu, gdy na tę drukarkę trafi kolejne zadanie z kolejki — ukończony wydruk wciąż czekający na ocenę zostaje zapisany jako udany. Link z powiadomienia otwarty później pokaże już tylko zapisany wynik.';

  @override
  String get notifEvtOutcome => 'Pytanie o wynik';

  @override
  String get notifEvtOutcomeDesc =>
      'Gdy skończy się wydruk, który pyta o wynik — odpowiedź „Udany” lub „Odrzucony” prosto z powiadomienia';

  @override
  String get notifEvtBilling => 'Problemy z rozliczeniem';

  @override
  String get notifEvtBillingDesc =>
      'Gdy serwer zatrzyma nieautoryzowany wydruk albo nie zdoła rozliczyć zakończonego';

  @override
  String get notifBillingKillTitle => 'Zatrzymano nieautoryzowany wydruk';

  @override
  String notifBillingKillBody(String printer, String filename) {
    return 'Wyłącznik bezpieczeństwa zatrzymał nieautoryzowany wydruk na $printer: $filename';
  }

  @override
  String get notifBillingChargeTitle => 'Nie rozliczono wydruku';

  @override
  String notifBillingChargeBody(String printer, String filename) {
    return 'Nie udało się rozliczyć $filename na $printer. Rezerwacja budżetu została zachowana – sprawdź logi serwera.';
  }

  @override
  String get notifBillingUnknownFile => 'nieznany plik';

  @override
  String outcomeNotifTitle(String name) {
    return 'Jak wyszedł wydruk $name?';
  }

  @override
  String get outcomeNotifBody =>
      'Odpowiedz tutaj albo dotknij, żeby najpierw zobaczyć zdjęcie wydruku.';

  @override
  String get queueOptConfirmOutcomeSticky =>
      'Ten wydruk już pyta o wynik i tak samo każdy jego ponowny druk';

  @override
  String get wallModeTitle => 'Tryb ściany';

  @override
  String get wallModeExit => 'Wyjdź z trybu ściany';

  @override
  String get wallKeepAwakeTitle => 'Nie wygaszaj ekranu';

  @override
  String get wallKeepAwakeDesc =>
      'Ekran nie gaśnie, dopóki tryb ściany jest otwarty. Po wyłączeniu obowiązuje wygaszanie ustawione w urządzeniu.';

  @override
  String get wallPanelFarm => 'Farma';

  @override
  String get wallPanelSettings => 'Ustawienia';

  @override
  String get wallPanelExpand => 'Rozwiń panel';

  @override
  String get wallPanelCollapse => 'Zwiń panel';

  @override
  String get wallErrorsTitle => 'Błędy';

  @override
  String get wallNoFaults => 'Brak aktywnych błędów';

  @override
  String wallQueueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count w kolejce',
      many: '$count w kolejce',
      few: '$count w kolejce',
      one: '1 w kolejce',
    );
    return '$_temp0';
  }

  @override
  String get wallLivePaused => 'Podgląd wstrzymany';

  @override
  String get wallLiveCameraTitle => 'Kamera na żywo';

  @override
  String get wallLiveCameraDesc =>
      'Po wyłączeniu kafle pokazują sam status drukarki i nie otwierają strumienia kamery.';

  @override
  String get wallPrintersTitle => 'Drukarki na ścianie';

  @override
  String get wallAllHidden =>
      'Wszystkie drukarki są ukryte na tej ścianie — pokaż je w ustawieniach.';

  @override
  String get controllerTitle => 'Kontroler';

  @override
  String get controllerExit => 'Zamknij kontroler';

  @override
  String get controllerSwitchPrinter => 'Zmień drukarkę';

  @override
  String get controllerTabOverview => 'Przegląd';

  @override
  String get controllerPrinterGone => 'Tej drukarki nie ma już na serwerze.';

  @override
  String get controllerLiveBadge => 'NA ŻYWO';

  @override
  String get controllerPreviewBadge => 'PODGLĄD PLIKU';

  @override
  String get controllerNoPreview => 'Brak podglądu';

  @override
  String get controllerPower => 'Zasilanie';

  @override
  String get controllerTabHeat => 'Grzanie';

  @override
  String get controllerNoChamberHeater => 'Komora bez grzałki';

  @override
  String get controllerMoveLocked => 'Osie są zablokowane podczas druku';

  @override
  String get controllerTabFilament => 'Filament';

  @override
  String get controllerTabFiles => 'Pliki';

  @override
  String get controllerTabPrints => 'Wydruki';

  @override
  String controllerQueueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zadania',
      many: '$count zadań',
      few: '$count zadania',
      one: '1 zadanie',
      zero: 'Brak zadań',
    );
    return '$_temp0';
  }

  @override
  String get controllerQueueEmpty => 'Na tę drukarkę nie czeka żadne zadanie';

  @override
  String get controllerQueueCrossModel =>
      'To zadanie ma kilka drukarek do wyboru i ruszy na pierwszej wolnej.';

  @override
  String get controllerQueueNoStart =>
      'Twoje konto nie może uruchomić tego zadania.';

  @override
  String get controllerArchiveEmpty =>
      'Na tej drukarce nic jeszcze nie wydrukowano';

  @override
  String get controllerArchiveLoadingMore => 'Wczytywanie starszych wydruków…';

  @override
  String get controllerFileNotSliced => 'Nie pocięto';

  @override
  String get controllerFileReasonNotSliced =>
      'Drukować można tylko pocięte pliki.';

  @override
  String controllerFileReasonModel(String model) {
    return 'Pocięty pod $model. Ta drukarka go nie przyjmie.';
  }

  @override
  String get controllerFilesReadOnly => 'Ten folder jest tylko do odczytu.';

  @override
  String get controllerPrintTitle => 'Ustawienia wydruku';

  @override
  String get controllerPrintNow => 'Teraz';

  @override
  String get controllerPrintNowAction => 'Drukuj teraz';

  @override
  String controllerPrintAutoMatched(String printer) {
    return 'Dopasowano automatycznie do $printer';
  }

  @override
  String get controllerPrintManualMapping => 'Mapowanie ręczne';

  @override
  String get controllerPrintResetMapping => 'Wróć do automatu';

  @override
  String get controllerPrintNotLoaded => 'Nie załadowano';

  @override
  String controllerPrintUnmapped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filamentu nie ma pasującego slotu',
      many: '$count filamentów nie ma pasującego slotu',
      few: '$count filamenty nie mają pasującego slotu',
      one: '1 filament nie ma pasującego slotu',
    );
    return '$_temp0';
  }

  @override
  String get controllerPrintBusy =>
      'Drukarka jest zajęta. Zadanie ruszy, gdy się zwolni.';

  @override
  String get controllerPrintOffline =>
      'Drukarka jest offline. Zadanie poczeka, aż wróci.';

  @override
  String get controllerPrintJob => 'Zadanie';

  @override
  String get controllerPrintOptions => 'Opcje';

  @override
  String get controllerPrintMore => 'Więcej';

  @override
  String get controllerPrintMoreTitle => 'Więcej opcji';

  @override
  String controllerPrintCostCenter(String name) {
    return 'Centrum kosztów: $name';
  }

  @override
  String get controllerPrintNoCostCenter => 'Brak centrum kosztów do druku';

  @override
  String get controllerPrintCostCentersRefused =>
      'Ten login nie widzi centrów kosztów';

  @override
  String get controllerPrintChamber => 'Temp. komory';

  @override
  String controllerPrintWrongModel(String model, String printer) {
    return 'Pocięty dla $model; ta drukarka to $printer.';
  }

  @override
  String get controllerExtruder => 'Ekstruder';

  @override
  String get controllerEditSlot => 'Edytuj slot';

  @override
  String get controllerTouchToWake => 'Dotknij, aby wybudzić';

  @override
  String get controllerPrintPaused => 'Wydruk wstrzymany';

  @override
  String get controllerTabSettings => 'Ustawienia';

  @override
  String get controllerSaverTitle => 'Wygaszacz ekranu';

  @override
  String get controllerSaverAfter => 'Włącza się po';

  @override
  String get controllerSaverNever => 'Nigdy';

  @override
  String get controllerSaverNeverTitle => 'Nigdy nie wygaszać ekranu?';

  @override
  String get controllerSaverNeverBody =>
      'Obraz, który się nie zmienia, może wypalić się na ekranie, zwłaszcza OLED. Wyłącz wygaszacz tylko wtedy, gdy akceptujesz to ryzyko.';

  @override
  String get controllerSaverNeverConfirm => 'Wyłącz';

  @override
  String get controllerSaverBrightness => 'Jasność';

  @override
  String get controllerSaverBrightnessHint =>
      'Jasność ekranu, gdy działa wygaszacz';

  @override
  String get controllerWakeOnWarnings => 'Budź przy ostrzeżeniach';

  @override
  String get controllerWakeOnWarningsHint =>
      'Błędy, które wstrzymują wydruk, budzą go zawsze.';

  @override
  String get controllerSaverPreview => 'Podgląd';

  @override
  String get controllerDisplayTitle => 'Ekran';

  @override
  String get controllerKeepAwakeHint =>
      'Telefon nie wyłączy ekranu sam. Wygaszacz nadal działa.';

  @override
  String get controllerLiveCameraHint => 'Po wyłączeniu widać podgląd z pliku.';

  @override
  String get controllerKeepAwake => 'Ekran zawsze włączony';

  @override
  String get controllerSaverNeedsAwake => 'Bez tej opcji wygaszacz nie działa.';

  @override
  String get inventorySuppliersTitle => 'Dostawcy';

  @override
  String get inventorySuppliersHint =>
      'Dostawca to sklep, w którym kupujesz filament, a nie marka, która go wyprodukowała. Przypisujesz go w formularzu szpuli; dostawcy przypisanego do szpuli nie da się usunąć.';

  @override
  String get inventorySuppliersEmpty => 'Nie masz jeszcze dostawców';

  @override
  String get inventorySuppliersLoadFailed => 'Nie udało się wczytać dostawców';

  @override
  String get inventorySupplierAdd => 'Dodaj';

  @override
  String get inventorySupplierNew => 'Nowy dostawca';

  @override
  String get inventorySupplierEdit => 'Edytuj dostawcę';

  @override
  String get inventorySupplierFieldName => 'Nazwa';

  @override
  String get inventorySupplierFieldWebsite => 'Strona internetowa';

  @override
  String get inventorySupplierFieldCustomerNumber => 'Twój numer klienta';

  @override
  String inventorySupplierCustomerNumberValue(String number) {
    return 'Nr klienta: $number';
  }

  @override
  String get inventorySupplierNameSeparator =>
      'Nazwa nie może zawierać średnika';

  @override
  String get inventorySupplierNameTaken => 'Dostawca o tej nazwie już istnieje';

  @override
  String get inventorySupplierSaved => 'Zapisano dostawcę';

  @override
  String get inventorySupplierDeleted => 'Usunięto dostawcę';

  @override
  String inventorySupplierDeleteTitle(String name) {
    return 'Usunąć $name?';
  }

  @override
  String get inventorySupplierDeleteBody => 'Zniknie z listy dostawców.';

  @override
  String inventorySupplierInUse(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Przypisany do $count szpuli — najpierw usuń go z nich',
      many: 'Przypisany do $count szpul — najpierw usuń go z nich',
      few: 'Przypisany do $count szpul — najpierw usuń go z nich',
      one: 'Przypisany do 1 szpuli — najpierw usuń go z niej',
    );
    return '$_temp0';
  }

  @override
  String get inventorySupplierInUseUnknown =>
      'Nadal jest przypisany do szpuli — najpierw usuń go stamtąd';

  @override
  String get inventorySupplierBoughtHere => 'Kupiona tutaj';

  @override
  String inventorySupplierArticleValue(String number) {
    return 'Nr art. $number';
  }

  @override
  String inventorySupplierQuotedPrice(String price) {
    return 'cena ofertowa $price/kg';
  }

  @override
  String get inventorySupplierLinksHint =>
      'Gdzie można kupić ten produkt. Zaznacz sklep, w którym kupiono tę szpulę.';

  @override
  String get inventoryBulkSupplierLinksHint =>
      'Dostawcy dopisują się do każdej wybranej szpuli, a ci, których szpula już ma, zostają. „Kupiona tutaj” zastępuje sklep, w którym ją kupiono.';

  @override
  String get inventorySupplierAssign => 'Dodaj dostawcę';

  @override
  String get inventorySupplierUnassign => 'Usuń z tej szpuli';

  @override
  String get inventorySupplierFieldArticle => 'Nr artykułu';

  @override
  String get inventorySupplierFieldQuotedPrice => 'Cena ofertowa/kg';

  @override
  String get inventorySupplierNoneLeft =>
      'Wszyscy dostawcy są już przypisani do tej szpuli';

  @override
  String get statsBySupplier => 'Wg dostawcy';

  @override
  String get statsBySupplierHint =>
      'Zużycie filamentu ze szpul kupionych u danego dostawcy i jego koszt. Zapas liczy aktywne szpule i nie zależy od zakresu dat.';

  @override
  String get statsBySupplierFailed => 'Nie udało się wczytać danych dostawców';

  @override
  String get statsByMaterialNumber => 'Wg numeru materiałowego';

  @override
  String get statsByMaterialNumberHint =>
      'Zużycie filamentu ze szpul o danym numerze materiałowym i jego koszt. Zapas liczy aktywne szpule i nie zależy od zakresu dat.';

  @override
  String get statsByMaterialNumberFailed =>
      'Nie udało się wczytać danych numerów materiałowych';

  @override
  String statsSupplierDetail(String spools, String remaining, String cost) {
    return '$spools · $remaining na stanie · koszt $cost';
  }

  @override
  String get inventoryDetailSlot => 'Slot';

  @override
  String get inventoryDetailNotLoaded => 'Nie załadowana';

  @override
  String get inventoryDetailConsumedSinceReset => 'Zużyte od resetu';

  @override
  String get inventoryLastDried => 'Ostatnie suszenie';

  @override
  String get inventoryLastDriedNow => 'Teraz';

  @override
  String get inventoryLastDriedHelp =>
      'Wpisywane po suszeniu w AMS. Ustaw ręcznie dla szpuli suszonej gdzie indziej.';

  @override
  String inventorySupplierArchivedCount(int count) {
    return '$count w archiwum';
  }

  @override
  String get timeJustNow => 'Przed chwilą';

  @override
  String get timeNow => 'Teraz';

  @override
  String timeMinutesAgo(int count) {
    return '$count min temu';
  }

  @override
  String timeInMinutes(int count) {
    return 'za $count min';
  }

  @override
  String timeHoursAgo(int count) {
    return '$count godz. temu';
  }

  @override
  String timeInHours(int count) {
    return 'za $count godz.';
  }

  @override
  String timeDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dni temu',
      one: '1 dzień temu',
    );
    return '$_temp0';
  }

  @override
  String timeInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'za $count dni',
      one: 'za 1 dzień',
    );
    return '$_temp0';
  }

  @override
  String get queueHistory => 'Historia';

  @override
  String queueItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementów',
      few: '$count elementy',
      one: '1 element',
    );
    return '$_temp0';
  }

  @override
  String get queueHistoryEmpty =>
      'Historia jest pusta. Pojawią się tu zakończone, anulowane i nieudane wydruki.';

  @override
  String get queueHistoryShowMore => 'Pokaż więcej';

  @override
  String queueHistoryShowing(int shown, int total) {
    return 'Widoczne: $shown z $total';
  }

  @override
  String get queueHistorySort => 'Sortowanie';

  @override
  String get queueHistorySortDate => 'Według daty';

  @override
  String get queueHistorySortName => 'Według nazwy';

  @override
  String get queueHistorySortPrinter => 'Według drukarki';

  @override
  String get queueHistoryNewestFirst => 'Najnowsze najpierw';

  @override
  String get queueHistoryOldestFirst => 'Najstarsze najpierw';

  @override
  String get queueHistoryClear => 'Wyczyść historię';

  @override
  String get queueHistoryClearTitle => 'Wyczyścić historię?';

  @override
  String queueHistoryClearMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Usunąć wszystkie $count elementów z historii?',
      few: 'Usunąć wszystkie $count elementy z historii?',
      one: 'Usunąć 1 element z historii?',
    );
    return '$_temp0';
  }

  @override
  String queueHistoryCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Usunięto $count elementów historii.',
      few: 'Usunięto $count elementy historii.',
      one: 'Usunięto 1 element historii.',
    );
    return '$_temp0';
  }

  @override
  String queueHistoryKeptForOrders(int kept) {
    return 'Zostawiono $kept, bo zamówienia nadal ich potrzebują.';
  }

  @override
  String get queueHistoryClearFailed => 'Nie udało się wyczyścić historii.';

  @override
  String get queueHistoryNoClear =>
      'Nie masz uprawnień do wyczyszczenia całej historii';

  @override
  String get queueHistoryRequeue => 'Dodaj ponownie do kolejki';

  @override
  String get queueHistoryNoRequeue =>
      'Nie masz uprawnień do ponownego dodawania do kolejki';

  @override
  String get queueHistoryRemove => 'Usuń';

  @override
  String get queueHistoryNoRemove =>
      'Nie masz uprawnień do usunięcia tego elementu';

  @override
  String get queueHistoryRemoveTitle => 'Usunąć z historii?';

  @override
  String queueHistoryRemoveMessage(String name) {
    return 'Usunąć „$name” z historii kolejki?';
  }

  @override
  String queueHistoryAddedBy(String name) {
    return 'Dodane przez: $name';
  }

  @override
  String get queueHistoryBatch => 'Partia';

  @override
  String get queueHistoryRemoved => 'Usunięto element kolejki';

  @override
  String get queueHistoryKeptForOrder =>
      'Anulowano, zamiast usunąć: tylko z tego wydruku zamówienie może ponownie dodać tę płytę do kolejki';

  @override
  String get queueBillingUseWeb =>
      'Na tym serwerze jest włączony billing, więc każde zadanie wymaga centrum kosztów, a ta akcja go nie ustawia. Otwórz zadanie w aplikacji, żeby je wybrać, albo użyj Bambuddy w przeglądarce.';

  @override
  String get financeMenu => 'Finanse';

  @override
  String get financeTitle => 'Finanse';

  @override
  String get financeBalance => 'Saldo konta osobistego';

  @override
  String get financeMyCostCenters => 'Moje centra kosztów';

  @override
  String get financeNoCostCenters => 'Nie znaleziono centrów kosztów.';

  @override
  String financeAccountBalance(String amount) {
    return 'Saldo konta: $amount';
  }

  @override
  String get financeUnlimited => 'Bez limitu';

  @override
  String get financeBudgetMonthly => 'Budżet miesięczny';

  @override
  String get financeBudgetTotal => 'Budżet łączny';

  @override
  String get financeBudgetNone => 'Brak budżetu';

  @override
  String get financeRecentTransactions => 'Ostatnie transakcje';

  @override
  String get financeType => 'Typ';

  @override
  String get financeAllTypes => 'Wszystkie typy';

  @override
  String get financeCostCenter => 'Centrum kosztów';

  @override
  String get financeAllCostCenters => 'Wszystkie centra kosztów';

  @override
  String get financeTypePrintCharge => 'Opłata za wydruk';

  @override
  String get financeTypeDeposit => 'Wpłata';

  @override
  String get financeTypeWithdraw => 'Wypłata';

  @override
  String get financeTypeAdjustment => 'Korekta';

  @override
  String get financeNoTransactions => 'Brak transakcji.';

  @override
  String get financeNoTransactionsForFilter =>
      'Żadna transakcja nie pasuje do wybranych filtrów.';

  @override
  String financeBalanceAfter(String amount) {
    return 'Saldo po: $amount';
  }

  @override
  String get financePartialAborted => 'Przerwany';

  @override
  String get financePartialFailed => 'Nieudany';

  @override
  String get financePartialCancelled => 'Anulowany';

  @override
  String get financeLoadMore => 'Wczytaj więcej';

  @override
  String financeShowing(int shown, int total) {
    return '$shown z $total';
  }

  @override
  String get financeLoadFailed => 'Nie udało się wczytać finansów.';

  @override
  String get financeAddCharge => 'Dodaj obciążenie';

  @override
  String get financeButtonNewCenter => 'Nowe centrum';

  @override
  String get financeButtonWallet => 'Portfel';

  @override
  String get financeButtonManualPrint => 'Ręczny wydruk';

  @override
  String get financeAddManualPrint => 'Dodaj ręczny wydruk';

  @override
  String get financeAddMember => 'Dodaj członka';

  @override
  String get financeAdjustWallet => 'Koryguj portfel';

  @override
  String get financeAdminView => 'Widok administratora';

  @override
  String get financeAmount => 'Kwota';

  @override
  String get financeAmountInvalid => 'Kwota musi być poprawną liczbą';

  @override
  String get financeAmountPositive => 'Kwota musi być większa od zera';

  @override
  String get financeApplyAdjustment => 'Zastosuj korektę';

  @override
  String get financeBudgetType => 'Rodzaj budżetu';

  @override
  String get financeCanPrint => 'Może drukować';

  @override
  String financeConfirmDeleteCostCenter(String name) {
    return 'Usunąć centrum kosztów „$name”?';
  }

  @override
  String get financeCostCenterCreated => 'Utworzono centrum kosztów';

  @override
  String get financeCostCenterDeleted => 'Usunięto centrum kosztów';

  @override
  String get financeCostCenterName => 'Nazwa';

  @override
  String get financeCostCenterNameRequired =>
      'Nazwa centrum kosztów jest wymagana';

  @override
  String get financeCostCenterRequired => 'Wybierz centrum kosztów';

  @override
  String get financeCostCenters => 'Centra kosztów';

  @override
  String get financeCostCenterUpdated => 'Zaktualizowano centrum kosztów';

  @override
  String get financeCreate => 'Utwórz';

  @override
  String get financeCreateCostCenter => 'Utwórz centrum kosztów';

  @override
  String get financeDelete => 'Usuń';

  @override
  String get financeDeleteBlockedReservations =>
      'Tego centrum kosztów nie można usunąć, dopóki zadania w kolejce zajmują część jego budżetu.';

  @override
  String get financeDeleteBlockedTransactions =>
      'Tego centrum kosztów nie można usunąć, dopóki odwołują się do niego transakcje.';

  @override
  String get financeDeleteCostCenter => 'Usuń centrum kosztów';

  @override
  String get financeDeleteTransaction => 'Usuń transakcję';

  @override
  String get financeDeleteTransactionConfirm =>
      'Usunąć tę transakcję? Salda zostaną przeliczone automatycznie.';

  @override
  String get financeRebuildLedger => 'Przebuduj księgę sald portfela';

  @override
  String get financeRebuildLedgerConfirm =>
      'To przebuduje bieżące salda w księdze portfela, żeby naprawić wartości historyczne. Uruchom to tylko wtedy, gdy wiesz, co robisz.';

  @override
  String get financeRebuildLedgerRun => 'Uruchom';

  @override
  String get financeLedgerRebuilt => 'Księga sald portfela przebudowana';

  @override
  String get financeDepositDone => 'Wpłata zaksięgowana';

  @override
  String get financeDescription => 'Opis (opcjonalnie)';

  @override
  String get financeEdit => 'Edytuj';

  @override
  String get financeEditCostCenter => 'Edytuj centrum kosztów';

  @override
  String get financeEditTransaction => 'Edytuj transakcję';

  @override
  String get financeManageMembers => 'Zarządzaj członkami centrum kosztów';

  @override
  String get financeManualPrintDone =>
      'Dodano ręczne obciążenie za wydruk, księga przeliczona';

  @override
  String get financeMemberCanPrint => 'Członek może drukować';

  @override
  String get financeMemberCanPrintHint =>
      'Bez tego członek widzi centrum kosztów, ale nie może na nie księgować wydruków.';

  @override
  String get financeMemberRemoved => 'Usunięto członka';

  @override
  String get financeMembers => 'Członkowie';

  @override
  String get financeMemberSaved => 'Zapisano członka';

  @override
  String get financeNoCostCenter => 'Brak centrum kosztów';

  @override
  String get financeNoEligibleUsers => 'Brak użytkowników do dodania';

  @override
  String get financeNoMembers => 'Brak przypisanych członków.';

  @override
  String get financePersonalView => 'Widok osobisty';

  @override
  String get financePrivateBudgetOnly =>
      'Osobiste centrum kosztów zachowuje nazwę; zmienić można tylko jego budżet. Ustaw 0, żeby zablokować drukowanie.';

  @override
  String get financeRemoveMember => 'Usuń członka';

  @override
  String get financeSave => 'Zapisz';

  @override
  String get financeNoUser => 'Brak użytkownika';

  @override
  String get financeDeletedUser => 'Usunięty użytkownik';

  @override
  String get financeShared => 'Wspólne';

  @override
  String get financeTransactionDeleted => 'Usunięto transakcję';

  @override
  String get financeTransactionEdited =>
      'Zaktualizowano transakcję, księga przeliczona';

  @override
  String get financeTransactions => 'Transakcje';

  @override
  String get financeUser => 'Użytkownik';

  @override
  String get financeUserRequired => 'Wybierz użytkownika';

  @override
  String financeUserWithId(int id) {
    return 'Użytkownik nr $id';
  }

  @override
  String get financeWithdrawDone => 'Wypłata zaksięgowana';

  @override
  String get queueBillingCostCentersRefused =>
      'Na tym serwerze jest włączony billing, więc każde zadanie wymaga centrum kosztów, ale to konto nie może w aplikacji wyświetlić swoich centrów kosztów. Dodaj, edytuj i uruchom to zadanie w Bambuddy w przeglądarce.';

  @override
  String get queueBillingNoCostCenter =>
      'Żadne aktywne centrum kosztów nie jest dostępne do drukowania. Poproś administratora o przyznanie dostępu do druku.';

  @override
  String get queueCostCenterTitle => 'Centrum kosztów';

  @override
  String queueCostCenterPersonal(String name) {
    return '$name (osobiste)';
  }

  @override
  String get queueCostCenterUnlimited => 'Bez limitu – nie ustawiono budżetu.';

  @override
  String get queueCostCenterLoadFailed =>
      'Nie udało się wczytać centrów kosztów.';

  @override
  String queueEstimatedCost(String amount) {
    return 'Szacowany koszt: $amount';
  }

  @override
  String get queueCostNotAvailable => 'brak danych';

  @override
  String queueEstimatedCostForCopies(String amount) {
    return 'razem: $amount';
  }

  @override
  String get queueInsufficientBudget =>
      'Budżet tego centrum kosztów został przekroczony.';

  @override
  String get queueBillingEstimateRequired =>
      'Serwer nie potrafił policzyć kosztu tego zadania, bo plik nie podaje zużycia filamentu, a centrum kosztów tego wymaga.';

  @override
  String get queueBillingCostCenterInactive =>
      'To centrum kosztów nie jest już aktywne. Wybierz inne.';

  @override
  String get queueBillingCostCenterNoAccess =>
      'Nie masz uprawnień do drukowania z tego centrum kosztów. Wybierz inne.';

  @override
  String get queueBillingBudgetExceeded =>
      'To zadanie kosztuje więcej, niż zostało w budżecie tego centrum kosztów.';

  @override
  String get labelPrinterTitle => 'Drukarka etykiet';

  @override
  String get labelPrinterIntro =>
      'Osobny serwer druku dla drukarek etykiet Brother QL. Etykiety szpul trafiają prosto do niego, z pominięciem systemowego okna drukowania.';

  @override
  String get labelPrinterNotSet => 'Nie wybrano drukarki etykiet';

  @override
  String labelPrinterReady(String model, String label) {
    return '$model · etykiety $label';
  }

  @override
  String get labelPrinterPrinterOff =>
      'Serwer odpowiada, ale drukarka nie jest podłączona';

  @override
  String get labelPrinterOffline => 'Brak odpowiedzi';

  @override
  String labelPrinterWrongStock(String label) {
    return 'Załadowane są etykiety $label, a etykiety szpul wymagają 62 × 29 mm';
  }

  @override
  String get labelPrinterSearch => 'Szukaj w sieci';

  @override
  String get labelPrinterSearching => 'Szukam…';

  @override
  String get labelPrinterNoneFound =>
      'Nic nie znaleziono. Sprawdź, czy telefon jest w tej samej sieci Wi-Fi, albo wpisz adres poniżej.';

  @override
  String get labelPrinterDiscoveryFailed =>
      'Wyszukiwanie w sieci jest niedostępne na tym urządzeniu';

  @override
  String get labelPrinterAddress => 'Adres serwera';

  @override
  String get labelPrinterSave => 'Zapisz';

  @override
  String get labelPrinterRemove => 'Usuń';

  @override
  String get labelPrinterNotAServer =>
      'Pod tym adresem nie odpowiada serwer druku etykiet';

  @override
  String get labelPrinterVlanNote =>
      'Wykrywanie nie przechodzi przez VLAN-y ani sieć gości; w takiej sieci wpisz adres ręcznie.';

  @override
  String get labelPrinterPrintOn => 'Drukuj na drukarce etykiet';

  @override
  String get labelPrinterSent => 'Wysłano do drukarki etykiet';

  @override
  String get labelPrinterFailed => 'Drukarka etykiet nie przyjęła zadania';

  @override
  String get labelPrinterUnreachable => 'Drukarka etykiet nie odpowiada';

  @override
  String labelPrinterRefused(String detail) {
    return 'Drukarka etykiet odrzuciła zadanie: $detail';
  }

  @override
  String get labelPrinterSetUp => 'Skonfiguruj drukarkę etykiet';

  @override
  String get labelPrinterSetUpHint =>
      'Drukuj te etykiety na serwerze druku Brother QL w Twojej sieci';

  @override
  String get labelOptionsTitle => 'Opcje wydruku';

  @override
  String get labelFieldsTitle => 'Co wydrukować na etykiecie';

  @override
  String get labelFieldsReset => 'Przywróć domyślne';

  @override
  String get labelFieldBrand => 'Marka';

  @override
  String get labelFieldMaterial => 'Materiał i podtyp';

  @override
  String get labelFieldHex => 'Kod koloru';

  @override
  String get labelFieldName => 'Kolor lub nazwa filamentu';

  @override
  String get labelFieldLocation => 'Miejsce przechowywania';

  @override
  String get labelFieldMaterialNumber => 'Numer materiału';

  @override
  String get labelFieldTemps => 'Temperatura dyszy';

  @override
  String get labelFieldWeight => 'Masa netto';

  @override
  String get labelFieldNote => 'Notatka';

  @override
  String get labelFieldAdded => 'Data dodania';

  @override
  String get labelFieldQr => 'Kod QR';

  @override
  String get labelFieldSpoolId => 'ID szpuli';

  @override
  String get labelFormatTitle => 'Wynik';

  @override
  String get labelFormatPngHint =>
      'Dopasuj rozdzielczość do drukarki. Kilka etykiet trafia do archiwum ZIP.';

  @override
  String get labelDpiTitle => 'Rozdzielczość';

  @override
  String get labelSendToTitle => 'Wyślij do';

  @override
  String get labelSendSystem => 'Okno drukowania';

  @override
  String get labelSendShare => 'Udostępnij';

  @override
  String get labelSendSave => 'Zapisz do pliku';

  @override
  String get labelSendPrinter => 'Drukarka etykiet';

  @override
  String get labelPrinterCopies => 'Kopie';

  @override
  String get labelPrinterCutAtEnd => 'Cięcie po ostatniej etykiecie';

  @override
  String get labelPrinterCutEvery => 'Etykiet między cięciami';

  @override
  String get labelPrinterCutEveryHint =>
      '0 oznacza brak cięcia między etykietami.';

  @override
  String get labelCutEveryLess => 'Jedna etykieta mniej między cięciami';

  @override
  String get labelCutEveryMore => 'Jedna etykieta więcej między cięciami';

  @override
  String get labelSaved => 'Zapisano etykiety';

  @override
  String get printerLocationsMenu => 'Lokalizacje drukarek';

  @override
  String printerLocationsSubtitle(int grouped, int ungrouped) {
    return 'W lokalizacji: $grouped, bez lokalizacji: $ungrouped';
  }

  @override
  String get printerLocationsSearch => 'Szukaj lokalizacji';

  @override
  String get printerLocationsHideEmpty => 'Ukryj puste';

  @override
  String get printerLocationsSortNameAsc => 'Nazwa A→Z';

  @override
  String get printerLocationsSortNameDesc => 'Nazwa Z→A';

  @override
  String get printerLocationsSortCountAsc => 'Najmniej drukarek';

  @override
  String get printerLocationsSortCountDesc => 'Najwięcej drukarek';

  @override
  String get printerLocationsSort => 'Sortuj';

  @override
  String get printerLocationsSelect => 'Zaznacz';

  @override
  String get printerLocationsDone => 'Gotowe';

  @override
  String get printerLocationsNew => 'Nowa lokalizacja';

  @override
  String get printerLocationsCreateTitle => 'Nowa lokalizacja';

  @override
  String get printerLocationsEditTitle => 'Edycja lokalizacji';

  @override
  String get printerLocationsCreate => 'Utwórz';

  @override
  String get printerLocationsSave => 'Zapisz';

  @override
  String get printerLocationsFieldName => 'Nazwa lokalizacji';

  @override
  String get printerLocationsFieldIcon => 'Ikona';

  @override
  String get printerLocationsFieldColor => 'Kolor';

  @override
  String get printerLocationsNoColor => 'Bez koloru';

  @override
  String get printerLocationsEmpty => 'Brak lokalizacji drukarek';

  @override
  String get printerLocationsNoResults =>
      'Żadna lokalizacja nie pasuje do wyszukiwania';

  @override
  String printerLocationsPrinterCount(int count) {
    return 'Drukarki: $count';
  }

  @override
  String get printerLocationsNoPrinters => 'Brak drukarek w tej lokalizacji';

  @override
  String get printerLocationsSelectPrinter => 'Zaznacz drukarkę';

  @override
  String get printerLocationsMove => 'Przenieś do innej lokalizacji';

  @override
  String get printerLocationsMoveButton => 'Przenieś';

  @override
  String get printerLocationsRemoveFromLocation => 'Usuń z lokalizacji';

  @override
  String printerLocationsUngrouped(int count) {
    return 'Drukarki bez lokalizacji: $count';
  }

  @override
  String get printerLocationsSelectAll => 'Zaznacz wszystkie';

  @override
  String get printerLocationsDeselectAll => 'Odznacz wszystkie';

  @override
  String printerLocationsSelected(int count) {
    return 'Zaznaczono: $count';
  }

  @override
  String get printerLocationsDeleteSelected => 'Usuń zaznaczone';

  @override
  String get printerLocationsMoveTitle => 'Przenieś drukarkę';

  @override
  String printerLocationsMoveTitleMany(int count) {
    return 'Przenieś drukarki ($count)';
  }

  @override
  String get printerLocationsTargetHint => 'Wybierz lokalizację';

  @override
  String get printerLocationsNoLocation => 'Bez lokalizacji';

  @override
  String get printerLocationsDeleteTitle => 'Usuń lokalizację';

  @override
  String printerLocationsDeleteTitleMany(int count) {
    return 'Usuń lokalizacje ($count)';
  }

  @override
  String printerLocationsDeleteMessage(String names, int count) {
    return 'Usunąć $names? Drukarki bez lokalizacji po usunięciu: $count.';
  }

  @override
  String get printerLocationsCreated => 'Utworzono lokalizację';

  @override
  String get printerLocationsSaved => 'Zapisano lokalizację';

  @override
  String printerLocationsDeleted(int count) {
    return 'Usunięte lokalizacje: $count';
  }

  @override
  String printerLocationsMoved(int count) {
    return 'Przeniesione drukarki: $count';
  }

  @override
  String get printerLocationsNameTaken =>
      'Lokalizacja o tej nazwie już istnieje';

  @override
  String get printerLocationsReadOnly =>
      'Lokalizacje może zmieniać tylko konto użytkownika — klucz API może je jedynie odczytać.';

  @override
  String get dashboardSortTitle => 'Sortuj wg';

  @override
  String get dashboardSortName => 'Nazwa';

  @override
  String get dashboardSortModel => 'Model';

  @override
  String get dashboardSortLocation => 'Lokalizacja';

  @override
  String get dashboardSortEta => 'Pozostały czas';

  @override
  String get dashboardSortAscending => 'Rosnąco';

  @override
  String get dashboardSortDescending => 'Malejąco';

  @override
  String get dashboardLocationAll => 'Wszystkie lokalizacje';

  @override
  String get dashboardGroupUngrouped => 'Bez lokalizacji';

  @override
  String get dashboardGroupUnknownModel => 'Nieznany model';

  @override
  String get announcementsTitle => 'Ogłoszenia';

  @override
  String announcementsUnread(int count) {
    return 'Nieprzeczytane ogłoszenia: $count';
  }

  @override
  String get announcementsEmpty => 'Na razie nie ma żadnych ogłoszeń.';

  @override
  String get linkedAppsTitle => 'Powiązane aplikacje';

  @override
  String get linkedAppsEmpty => 'Brak powiązanych aplikacji.';

  @override
  String announcementsEarlier(int count) {
    return 'Wcześniejsze ($count)';
  }

  @override
  String get announcementsNew => 'Nowe';

  @override
  String get announcementsReadMore => 'Czytaj więcej';

  @override
  String get announcementsSource =>
      'Wpisy Bambuddy pochodzą od jego twórców i są pobierane z GitHuba.';

  @override
  String get announcementLevelInfo => 'Informacja';

  @override
  String get announcementLevelImportant => 'Ważne';

  @override
  String get announcementLevelCritical => 'Krytyczne';

  @override
  String get announcementsMarkAllRead => 'Oznacz wszystkie jako przeczytane';

  @override
  String archiveRunCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count przebiegu',
      many: '$count przebiegów',
      few: '$count przebiegi',
      one: '1 przebieg',
    );
    return '$_temp0';
  }

  @override
  String archiveLayerCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count warstwy',
      many: '$count warstw',
      few: '$count warstwy',
      one: '1 warstwa',
    );
    return '$_temp0';
  }

  @override
  String archiveObjectCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count obiektu',
      many: '$count obiektów',
      few: '$count obiekty',
      one: '1 obiekt',
    );
    return '$_temp0';
  }

  @override
  String get archivePrintCost => 'Koszt wydruku';

  @override
  String archiveSlicedFor(String model) {
    return 'Pocięto dla $model';
  }

  @override
  String archiveTimeDetail(String estimated, String actual) {
    return 'Szacowany czas $estimated, rzeczywisty $actual';
  }

  @override
  String get archiveOpenLink => 'Link';

  @override
  String archiveSlot(int slot) {
    return 'slot $slot';
  }

  @override
  String get tourDemoNote =>
      'Dane demo: nic, co tu zrobisz, nie trafi do Twoich drukarek.';

  @override
  String get tourSkip => 'Pomiń przewodnik';

  @override
  String get tourNext => 'Dalej';

  @override
  String get tourFinish => 'Zakończ';

  @override
  String tourStepCounter(int current, int total) {
    return 'Krok $current z $total';
  }

  @override
  String get tourStepTabs =>
      'Na dolnym pasku są główne sekcje: Kolejka, Archiwum, Konserwacja i Filamenty. Zajrzyj do każdej.';

  @override
  String get tourStepDrawer =>
      'Otwórz menu. Są w nim pozostałe sekcje: Menedżer plików, Statystyki, Projekty, Źródła modeli i ustawienia.';

  @override
  String get tourStepEditPrinter =>
      'Przytrzymaj nazwę drukarki, żeby ją edytować.';

  @override
  String get tourStepReorder =>
      'Złap za uchwyt i przeciągnij zadanie, żeby zmienić kolejność druku.';

  @override
  String get tourStepSwipe =>
      'Przesuń zadanie w lewo, żeby usunąć je z kolejki.';

  @override
  String get tourStepSelect =>
      'Przytrzymaj wydruk, żeby zaznaczyć kilka naraz. Tak samo działa to w Menedżerze plików i w Filamentach.';

  @override
  String get tourStepWall =>
      'Tryb ściany pokazuje całą farmę na jednym ekranie, np. na tablecie przy drukarkach. Włączysz go z tego menu.';

  @override
  String get tourStepStats =>
      'Statystyki pokazują zużycie filamentu, koszty i to, ile wydruków się udaje. Stuknij Statystyki, żeby je otworzyć.';

  @override
  String get tourStepDone =>
      'To wszystko. Wszystkie gesty znajdziesz w Ustawieniach aplikacji → Wskazówki. Stamtąd uruchomisz też ten przewodnik ponownie.';

  @override
  String get tipsTitle => 'Wskazówki';

  @override
  String get tipsSubtitle => 'Ukryte gesty i przewodnik';

  @override
  String get tipsRunTour => 'Uruchom przewodnik';

  @override
  String get tipsEditPrinterTitle => 'Edycja drukarki';

  @override
  String get tipsEditPrinterBody => 'Przytrzymaj nazwę drukarki na jej karcie.';

  @override
  String get tipsReorderTitle => 'Kolejność druku';

  @override
  String get tipsReorderBody =>
      'W Kolejce przeciągnij zadanie za uchwyt po lewej.';

  @override
  String get tipsSwipeTitle => 'Usuwanie';

  @override
  String get tipsSwipeBody =>
      'Przesuń w lewo zadanie w Kolejce albo wydruk w Archiwum.';

  @override
  String get tipsSelectTitle => 'Zaznaczanie kilku pozycji';

  @override
  String get tipsSelectBody =>
      'Przytrzymaj pozycję w Archiwum, Menedżerze plików albo Filamentach.';

  @override
  String get tipsZoomTitle => 'Pomijanie obiektów';

  @override
  String get tipsZoomBody =>
      'Rozsuń palce, żeby powiększyć płytę; stuknij dwukrotnie, żeby wrócić do całości.';

  @override
  String get tipsTrimTitle => 'Przycinanie timelapse\'a';

  @override
  String get tipsTrimBody =>
      'Przeciągnij uchwyty na pasku klatek; stuknij albo przeciągnij w innym miejscu, żeby przesunąć znacznik odtwarzania.';

  @override
  String get tipsWallTitle => 'Tryb ściany';

  @override
  String get tipsWallBody =>
      'Na ekranie Drukarki otwórz menu ⋮ i wybierz Tryb ściany.';

  @override
  String get archiveRunsTitle => 'Historia wydruków';

  @override
  String get archiveRunsEmpty => 'Ten plik nie został jeszcze wydrukowany.';

  @override
  String archiveRunsBeforeLog(String status) {
    return 'Wydrukowano, zanim Bambuddy zaczęło rejestrować każdy wydruk: $status.';
  }

  @override
  String get archiveRunsPlateEmpty => 'Brak jeszcze wydruków tej płyty.';

  @override
  String get archiveRunsAllPlates => 'Wszystkie płyty';

  @override
  String archiveRunPlate(int plate) {
    return 'Płyta $plate';
  }

  @override
  String get archiveRunNoPrinter => 'Drukarka usunięta';

  @override
  String archiveRunWithEstimate(String value, String estimate) {
    return '$value (szac. $estimate)';
  }

  @override
  String archiveRunTimeVsEstimate(String value, String estimate, String delta) {
    return '$value wobec $estimate ($delta)';
  }

  @override
  String archiveRunTimeOf(String value, String estimate) {
    return '$value z $estimate';
  }

  @override
  String get archiveRunStartedEnded => 'Rozpoczęto / zakończono';

  @override
  String get archiveRunEnergy => 'Energia';

  @override
  String get archiveRunFailureReason => 'Przyczyna niepowodzenia';

  @override
  String get archiveRunStartedBy => 'Uruchomił(a)';

  @override
  String get archiveRunNote => 'Notatka do tego wydruku';

  @override
  String get archiveRunVideo => 'Film timelapse';

  @override
  String archiveRunPhotos(int count) {
    return 'Zdjęcia ($count)';
  }

  @override
  String archiveGoodCount(int count) {
    return 'Udane: $count';
  }

  @override
  String archiveFailedCount(int count) {
    return 'Nieudane: $count';
  }

  @override
  String get archiveRunSetOutcome => 'Ustaw wynik';

  @override
  String get archiveRunChangeOutcome => 'Zmień wynik';

  @override
  String get archiveRunAddNote => 'Dodaj notatkę';

  @override
  String get archiveRunEditNote => 'Edytuj notatkę';

  @override
  String get archiveRunNoteSaved => 'Notatka zapisana';

  @override
  String get archivePlatesTitle => 'Płyty';

  @override
  String archivePlateEstimate(String value) {
    return 'Szacunek $value';
  }

  @override
  String archivePlateLastVsEstimate(String value) {
    return 'Ostatni wydruk a szacunek: $value';
  }

  @override
  String get archivePrintThisPlate => 'Drukuj tę płytę';

  @override
  String get archiveShowPlatePrints => 'Pokaż jej wydruki';

  @override
  String get archiveRunReprint => 'Wydrukuj ponownie';

  @override
  String archiveMergeBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count grupy zduplikowanych archiwów',
      many: '$count grup zduplikowanych archiwów',
      few: '$count grupy zduplikowanych archiwów',
      one: '1 grupa zduplikowanych archiwów',
    );
    return '$_temp0';
  }

  @override
  String get archiveMergeButton => 'Scal';

  @override
  String get archiveMergeDismiss => 'Odrzuć';

  @override
  String get archiveMergeMenu => 'Scal duplikaty';

  @override
  String get archiveMergeTitle => 'Scal zduplikowane archiwa';

  @override
  String get archiveMergeEffectKeep =>
      'Najstarsze archiwum każdej grupy pozostaje i przejmuje wszystkie wydruki pozostałych archiwów, wraz z ich zdjęciami, filmami i plikami.';

  @override
  String get archiveMergeEffectLinks =>
      'Pozostałe znikają z archiwów; ich stare linki otwierają archiwum, do którego zostały scalone.';

  @override
  String get archiveMergeEffectMoney =>
      'Obciążenia portfela i rezerwacje budżetu pozostają tam, gdzie zostały zaksięgowane.';

  @override
  String get archiveMergeNone => 'Brak duplikatów do scalenia.';

  @override
  String archiveMergeMember(String name, String date, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wydruku',
      many: '$count wydruków',
      few: '$count wydruki',
      one: '1 wydruk',
    );
    return '$name · utworzono $date · $_temp0';
  }

  @override
  String get archiveMergeStays => 'Pozostaje';

  @override
  String get archiveMergeWaiting => 'Na razie pominięte';

  @override
  String get archiveMergeLeftOut => 'Pominięte przy scalaniu';

  @override
  String get archiveMergeSkipBusy =>
      'W użyciu: drukowane, w kolejce lub właśnie wydrukowane. Spróbuj później.';

  @override
  String get archiveMergeSkipConflicting =>
      'Archiwa zawierają różne pliki źródłowe, pliki projektu lub filmy. Najpierw zachowaj jedno ręcznie.';

  @override
  String get archiveMergeSkipFailed => 'Scalanie nie powiodło się.';

  @override
  String get archiveMergeSkipNotAGroup => 'To już nie jest grupa duplikatów.';

  @override
  String archiveMergeAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Scal $count grupy',
      many: 'Scal $count grup',
      few: 'Scal $count grupy',
      one: 'Scal 1 grupę',
    );
    return '$_temp0';
  }

  @override
  String get archiveMergeConfirmBody => 'Tego nie można cofnąć w aplikacji.';

  @override
  String archiveMergeDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Scalono $count grupy.',
      many: 'Scalono $count grup.',
      few: 'Scalono $count grupy.',
      one: 'Scalono 1 grupę.',
    );
    return '$_temp0';
  }

  @override
  String archiveMergeDoneSome(int count, int left) {
    return 'Scalone: $count. Pominięte: $left.';
  }

  @override
  String get archiveCalendarView => 'Widok kalendarza';

  @override
  String get archiveListView => 'Widok listy';

  @override
  String get archiveCalendarToday => 'Dzisiaj';

  @override
  String get archiveCalendarPrevious => 'Poprzedni miesiąc';

  @override
  String get archiveCalendarNext => 'Następny miesiąc';

  @override
  String get archiveCalendarPrints => 'Wydruki w tym miesiącu';

  @override
  String get archiveCalendarSuccessful => 'Udane';

  @override
  String get archiveCalendarFailed => 'Nieudane';

  @override
  String get archiveCalendarNoPrints => 'Brak wydruków tego dnia';

  @override
  String get archiveCalendarSelectDay =>
      'Wybierz dzień, aby zobaczyć jego wydruki';

  @override
  String archiveCalendarDay(String date, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wydruku',
      many: '$count wydruków',
      few: '$count wydruki',
      one: '1 wydruk',
      zero: 'brak wydruków',
    );
    return '$date: $_temp0';
  }

  @override
  String get serverSettingsWledSubtitle =>
      'Presety oświetlenia dla stanów drukarki';

  @override
  String get wledTitle => 'WLED';

  @override
  String get wledDescription =>
      'Kolory i efekty ustawiasz w WLED. Serwer tylko przełącza na preset przypisany do stanu drukarki.';

  @override
  String get wledPrinter => 'Drukarka';

  @override
  String get wledEnabled => 'Integracja z WLED';

  @override
  String get wledEnabledDesc =>
      'Przełączaj presety wraz ze zmianą stanu drukarki';

  @override
  String get wledUrl => 'Adres WLED';

  @override
  String get wledUrlRequired => 'Wymagany, gdy integracja jest włączona';

  @override
  String get wledLoadPresets => 'Wczytaj presety';

  @override
  String get wledTestConnection => 'Testuj połączenie';

  @override
  String wledConnected(String name) {
    return 'Połączono z $name';
  }

  @override
  String wledConnectedVersion(String name, String version) {
    return 'Połączono z $name, wersja $version';
  }

  @override
  String get wledUnreachable => 'WLED nie odpowiada';

  @override
  String wledPresetsLoaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Wczytano $count presetu',
      many: 'Wczytano $count presetów',
      few: 'Wczytano $count presety',
      one: 'Wczytano 1 preset',
      zero: 'WLED nie ma presetów',
    );
    return '$_temp0';
  }

  @override
  String get wledPresetsOffline =>
      'WLED jest nieosiągalny. Zapisane presety zostają.';

  @override
  String get wledMappingHeader => 'Preset dla stanu';

  @override
  String get wledSegmentHint =>
      'Tworząc preset w WLED, zaznacz jego segment i włącz „Checked segments only”.';

  @override
  String get wledNoPreset => 'Bez presetu';

  @override
  String wledPresetSaved(int id) {
    return 'Zapisany preset $id';
  }

  @override
  String wledPresetOption(String name, int id) {
    return '$name ($id)';
  }

  @override
  String wledTestPreset(String state) {
    return 'Testuj preset dla stanu $state';
  }

  @override
  String get wledPresetTested => 'Preset włączony';

  @override
  String get wledPresetTestFailed => 'WLED nie przełączył presetu';

  @override
  String get wledFinishedTimeout => 'Powrót do „Bezczynna” po (sekundach)';

  @override
  String get wledFinishedTimeoutHint =>
      'Tyle sekund po końcu wydruku włącza się preset stanu „Bezczynna”. 0 wyłącza powrót.';

  @override
  String get wledFinishedTimeoutInvalid => 'Liczba całkowita od 0 do 86400';

  @override
  String get wledSave => 'Zapisz';

  @override
  String get wledSaved => 'Zapisano ustawienia WLED';

  @override
  String wledRefused(String reason) {
    return 'Nie przyjęto: $reason';
  }

  @override
  String get wledNoPrinters => 'Brak drukarek do skonfigurowania';

  @override
  String get wledStateIdle => 'Bezczynna';

  @override
  String get wledStatePrepare => 'Przygotowanie';

  @override
  String get wledStatePrinting => 'Drukuje';

  @override
  String get wledStatePaused => 'Wstrzymana';

  @override
  String get wledStateFinished => 'Zakończone';

  @override
  String get wledStateError => 'Błąd';

  @override
  String get wledStateQueueWaiting => 'Czeka na zdjęcie wydruku';

  @override
  String get wledStateFilamentProblem => 'Problem z filamentem';

  @override
  String get wledStateHmsError => 'Błąd HMS';

  @override
  String get wledStateOffline => 'Offline';

  @override
  String get fmMoveBlockedCurrent => 'Już tutaj';

  @override
  String get fmMoveBlockedSelf => 'Przenoszony folder';

  @override
  String get fmMoveBlockedInside => 'Wewnątrz przenoszonego folderu';

  @override
  String get fmMoveBlockedExternal => 'Folder zewnętrzny';

  @override
  String get fmMoveBlockedNotWritable => 'Nie twój i nieudostępniony';

  @override
  String get fmMoveBlockedReadOnly => 'Folder tylko do odczytu';

  @override
  String get fmNotMoved => 'Nie przeniesiono pliku';

  @override
  String fmNotMovedReason(String reason) {
    return 'Nie przeniesiono pliku: $reason';
  }

  @override
  String get aiDetectionSafe => 'Bezpieczny';

  @override
  String get aiDetectionWarning => 'Ostrzeżenie';

  @override
  String get aiDetectionFailure => 'Awaria';

  @override
  String get aiDetectionNotChecking => 'Nie sprawdza';

  @override
  String get aiDetectionStarting => 'Uruchamianie';

  @override
  String aiDetectionTipStatus(String status) {
    return 'Wykrywanie awarii AI: $status';
  }

  @override
  String aiDetectionTipScore(String status, String score) {
    return 'Wykrywanie awarii AI: $status (wynik $score)';
  }

  @override
  String aiDetectionTipQuality(String status, int quality) {
    return 'Wykrywanie awarii AI: $status (jakość wydruku $quality/10)';
  }

  @override
  String aiDetectionTipError(String reason) {
    return 'Wykrywanie awarii AI nie sprawdza tego wydruku: $reason';
  }

  @override
  String get aiDetectionTipErrorNoReason =>
      'Wykrywanie awarii AI nie sprawdza tego wydruku';

  @override
  String get aiDetectionTipStarting =>
      'Wykrywanie awarii AI: oczekiwanie na pierwszy wynik';

  @override
  String get aiDetectionLimitReached => 'osiągnięto limit użycia';

  @override
  String notifLowStockTitle(String percent) {
    return 'Niski filament poniżej $percent%';
  }

  @override
  String get notifLowStockDesc =>
      'Ustawiane na serwerze dla wszystkich. Własny próg szpuli ma pierwszeństwo.';

  @override
  String get notifLowStockEdit => 'Zmień próg niskiego filamentu';

  @override
  String get notifLowStockInputLabel => 'Procent wagi z etykiety';

  @override
  String get notifLowStockInvalid => 'Podaj liczbę od 0,1 do 99,9.';

  @override
  String get pandaBreath => 'Panda Breath';

  @override
  String get pandaBreathSent => 'Wysłano do grzałki Panda Breath';

  @override
  String get pandaBreathOffline => 'Grzałka offline';

  @override
  String get pandaBreathTurnOn => 'Włącz';

  @override
  String get pandaBreathTurnOff => 'Wyłącz';

  @override
  String get pandaBreathMode => 'Tryb';

  @override
  String get pandaBreathModeOn => 'Zawsze włączona';

  @override
  String get pandaBreathModeDrying => 'Suszenie';

  @override
  String pandaBreathDryingLeft(int minutes) {
    return 'Suszenie, zostało $minutes min';
  }

  @override
  String pandaBreathTarget(int max) {
    return 'Temperatura docelowa 0–$max °C';
  }

  @override
  String get queueSettingsDispatchLabel =>
      'Drukarka dla zadań na dowolny model';

  @override
  String get queueSettingsDispatchDesc =>
      'Która drukarka dostaje zadanie z kolejki na cały model. Zajęte i offline są pomijane.';

  @override
  String get queueSettingsDispatchFewestHours => 'Najmniej godzin druku';

  @override
  String get queueSettingsDispatchMostHours => 'Najwięcej godzin druku';

  @override
  String get queueSettingsDispatchLeastRecentlyUsed => 'Nieużywana najdłużej';

  @override
  String get queueSettingsDispatchPriority => 'Priorytet drukarki';

  @override
  String get editPrinterDispatchPriority =>
      'Priorytet dla zadań na dowolny model';

  @override
  String get editPrinterDispatchPriorityHelp =>
      'Najniższy numer idzie pierwszy, puste na koniec. Działa, gdy zadania na dowolny model idą według priorytetu drukarki.';

  @override
  String get editPrinterDispatchPriorityInvalid =>
      'Wpisz liczbę całkowitą od 0 do 100000';

  @override
  String nozzleSheetTitle(int position) {
    return 'Pozycja $position';
  }

  @override
  String get nozzleSectionTitle => 'Dysza';

  @override
  String get nozzleLabelDiameter => 'Średnica';

  @override
  String get nozzleLabelType => 'Typ';

  @override
  String get nozzleLabelFlow => 'Przepływ';

  @override
  String get nozzleLabelStatus => 'Stan';

  @override
  String get nozzleLabelWear => 'Zużycie';

  @override
  String get nozzleLabelPrintTime => 'Czas druku';

  @override
  String get nozzleLabelMaxTemp => 'Maks. temp.';

  @override
  String get nozzleLabelSerial => 'Numer seryjny';

  @override
  String get nozzleLabelFilament => 'Filament';

  @override
  String get nozzleMaterialStainless => 'Stal nierdzewna';

  @override
  String get nozzleMaterialHardened => 'Stal hartowana';

  @override
  String get nozzleMaterialTungsten => 'Węglik wolframu';

  @override
  String get nozzleStatusDocked => 'W magazynie';

  @override
  String get nozzleStatusMounted => 'Na głowicy';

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
  String get errEdgeAccessRequired => 'Serwer jest za Cloudflare Access';

  @override
  String get errEdgeAccessRejected =>
      'Cloudflare Access nie przyjął zapisanych danych dostępu';

  @override
  String get edgeAccessTitle => 'Cloudflare Access';

  @override
  String get edgeAccessSetUp => 'Skonfiguruj';

  @override
  String get edgeAccessServiceToken => 'Token usługi';

  @override
  String get edgeAccessServiceTokenHint =>
      'Działa w tle, więc powiadomienia i zegarek nadal działają.';

  @override
  String get edgeAccessClientId => 'Identyfikator klienta';

  @override
  String get edgeAccessClientSecret => 'Sekret klienta';

  @override
  String edgeAccessFor(String host) {
    return 'Dla $host';
  }

  @override
  String edgeAccessConfigured(String host) {
    return 'Token usługi dla $host';
  }

  @override
  String get edgeAccessSave => 'Zapisz';

  @override
  String get edgeAccessRemove => 'Usuń';

  @override
  String get edgeAccessRemoveTitle => 'Usunąć Cloudflare Access?';

  @override
  String get edgeAccessRemoveMessage =>
      'Aplikacja nie połączy się z tym serwerem, dopóki nie skonfigurujesz go ponownie.';

  @override
  String get edgeAccessRecommended => 'Zalecane';

  @override
  String get edgeAccessBrowser => 'Logowanie w przeglądarce';

  @override
  String get edgeAccessBrowserHint => 'Wygasa. Logujesz się ponownie ręcznie.';

  @override
  String get edgeAccessSignIn => 'Zaloguj';

  @override
  String get edgeAccessWarnTitle => 'Logowanie w przeglądarce wygasa';

  @override
  String get edgeAccessWarnMessage =>
      'Gdy sesja Cloudflare się skończy, powiadomienia, stałe powiadomienie, widżety i zegarek przestaną działać do ponownego zalogowania. Token usługi nie wymaga logowania. Niektórzy dostawcy, w tym Google, odmawiają logowania w osadzonej przeglądarce; wtedy użyj tokenu usługi.';

  @override
  String get edgeAccessWarnConfirm => 'Kontynuuj mimo to';

  @override
  String get edgeAccessWarnUseToken => 'Użyj tokenu usługi';

  @override
  String get edgeAccessSignInFailed => 'Strona się nie załadowała.';

  @override
  String edgeAccessConfiguredBrowser(String host) {
    return 'Logowanie w przeglądarce dla $host';
  }

  @override
  String get notifEdgeSessionTitle => 'Sesja Cloudflare wygasła';

  @override
  String get notifEdgeSessionBody =>
      'Powiadomienia są wyłączone. Zaloguj się ponownie, aby je włączyć.';

  @override
  String get notifEvtEdgeSession => 'Cloudflare Access';

  @override
  String get notifEvtEdgeSessionDesc =>
      'Gdy Cloudflare przestanie przyjmować logowanie lub token usługi aplikacji i powiadomienia ustaną';

  @override
  String get edgeSessionBanner => 'Sesja Cloudflare wygasła';

  @override
  String get notifEdgeTokenTitle => 'Cloudflare odrzucił token usługi';

  @override
  String get notifEdgeTokenBody =>
      'Powiadomienia są wyłączone. Wymień token usługi, aby je włączyć.';

  @override
  String get edgeTokenBanner => 'Cloudflare odrzucił token usługi';

  @override
  String get amsUnloadAll => 'Wyładuj wszystko';

  @override
  String get amsUnloadAllTitle => 'Wyładować wszystkie sloty?';

  @override
  String amsUnloadAllMessage(String unit) {
    return 'Drukarka wyładuje po kolei każdy załadowany slot $unit. Gdy o to poprosi, wyciągnij filament z $unit ręcznie, więc zostań przy drukarce.';
  }

  @override
  String amsUnloadAllStarted(String unit) {
    return 'Wyładowywanie wszystkich załadowanych slotów. Gdy drukarka o to poprosi, wyciągnij filament z $unit ręcznie.';
  }

  @override
  String get amsUnloadAllNoneLoaded => 'Żaden slot nie ma filamentu w dyszy';

  @override
  String queueDuplicateAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dodano $count kopii na koniec kolejki',
      many: 'Dodano $count kopii na koniec kolejki',
      few: 'Dodano $count kopie na koniec kolejki',
      one: 'Dodano 1 kopię na koniec kolejki',
    );
    return '$_temp0';
  }

  @override
  String queueDuplicateSkipped(int count, int skipped) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dodano $count kopii',
      many: 'Dodano $count kopii',
      few: 'Dodano $count kopie',
      one: 'Dodano 1 kopię',
    );
    String _temp1 = intl.Intl.pluralLogic(
      skipped,
      locale: localeName,
      other: '$skipped elementów nie można skopiować',
      many: '$skipped elementów nie można skopiować',
      few: '$skipped elementów nie można skopiować',
      one: '1 elementu nie można skopiować',
    );
    return '$_temp0; $_temp1';
  }

  @override
  String get queueDuplicateNone => 'Żadnego z nich nie można skopiować';

  @override
  String get queueDuplicate => 'Duplikuj';

  @override
  String get maintenanceLog => 'Dziennik konserwacji';

  @override
  String maintenanceLogTitle(String printer) {
    return 'Dziennik · $printer';
  }

  @override
  String get maintenanceLogEmpty =>
      'Nie zapisano jeszcze żadnej konserwacji tej drukarki';

  @override
  String maintenanceLogLoadMore(int shown, int total) {
    return 'Pokaż więcej · $shown z $total';
  }

  @override
  String maintenanceLogHours(int hours) {
    return '$hours h';
  }

  @override
  String get maintenanceLogExportPrinter => 'Eksportuj CSV, ta drukarka';

  @override
  String get maintenanceLogExportAll => 'Eksportuj CSV, wszystkie drukarki';

  @override
  String get maintenanceLogCleanUpPrinter => 'Wyczyść, ta drukarka…';

  @override
  String get maintenanceLogCleanUpAll => 'Wyczyść, wszystkie drukarki…';

  @override
  String maintenanceLogSaved(String name) {
    return 'Zapisano dziennik: $name';
  }

  @override
  String get maintenanceLogCleanUpTitle => 'Usunąć stare wpisy?';

  @override
  String maintenanceLogCleanUpMessage(String printer) {
    return 'Trwale usuwa wpisy starsze niż wybrany wiek z dziennika drukarki $printer. Ostatni dzień zawsze zostaje, a liczniki zadań się nie zmieniają. Najpierw wyeksportuj dziennik, jeśli chcesz mieć kopię.';
  }

  @override
  String get maintenanceLogCleanUpMessageAll =>
      'Trwale usuwa wpisy wszystkich widocznych dla Ciebie drukarek, starsze niż wybrany wiek. Ostatni dzień zawsze zostaje, a liczniki zadań się nie zmieniają. Najpierw wyeksportuj dziennik, jeśli chcesz mieć kopię.';

  @override
  String maintenanceLogAge(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days dnia',
      many: '$days dni',
      few: '$days dni',
      one: '$days dzień',
    );
    return '$_temp0';
  }

  @override
  String maintenanceLogCleanedUp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Usunięto $count wpisu',
      many: 'Usunięto $count wpisów',
      few: 'Usunięto $count wpisy',
      one: 'Usunięto 1 wpis',
      zero: 'Nie usunięto żadnych wpisów',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceLogDeleteEntryTitle => 'Usunąć ten wpis?';

  @override
  String maintenanceLogDeleteEntryMessage(String task, String date) {
    return '„$task” z $date zostanie trwale usunięty z dziennika. Ostatni reset zadania pozostaje bez zmian: usunięcie wpisu go nie cofa.';
  }

  @override
  String get maintenanceLogEntryDeleted => 'Usunięto wpis';

  @override
  String get maintenanceLogDelete => 'Usuń';

  @override
  String get maintenanceLogYear => '1 rok';

  @override
  String get spoolScanTitle => 'Skanuj szpulę';

  @override
  String get spoolScanModeCamera => 'Aparat';

  @override
  String get spoolScanModeNfc => 'NFC';

  @override
  String get spoolScanNfcHint => 'Przyłóż szpulę do tylnej ścianki telefonu';

  @override
  String get spoolScanNfcHelp =>
      'Tag jest odczytywany tam, gdzie leży antena NFC, zwykle przy aparacie.';

  @override
  String get spoolScanNfcOff => 'NFC jest wyłączone';

  @override
  String get spoolScanNfcOffHelp =>
      'Włącz je w ustawieniach systemu, aby skanować tagi.';

  @override
  String get spoolScanNfcOpenSettings => 'Otwórz ustawienia';

  @override
  String get spoolScanTagUnknown => 'Żadna szpula nie ma tego tagu';

  @override
  String spoolScanTagUnknownHelp(String tag) {
    return 'Tag $tag nie jest powiązany z żadną szpulą w Filamentach. Powiąż go w SpoolBuddy i spróbuj ponownie.';
  }

  @override
  String spoolScanOpening(String name) {
    return 'Otwieram $name';
  }

  @override
  String get maintenanceLogPrinter => 'Drukarka';

  @override
  String get externalSpoolShort => 'Z';

  @override
  String get announcementsSourceMobile => 'Aplikacja mobilna';

  @override
  String get appUpdateTitle => 'Dostępna nowa wersja aplikacji';

  @override
  String get appUpdateBody => 'Do pobrania z Google Play.';

  @override
  String get appUpdateDownloading => 'Pobieranie…';

  @override
  String get appUpdateButton => 'Aktualizuj';

  @override
  String get appUpdateReady => 'Aktualizacja pobrana';

  @override
  String get appUpdateRestart => 'Restartuj';

  @override
  String get mwBrowse => 'Przeglądaj MakerWorld';

  @override
  String get mwOrPaste => 'Lub wklej link do modelu';

  @override
  String get mwImportToBambuddy => 'Importuj do Bambuddy';

  @override
  String get mwSelectedOnMakerworld => 'Wybrany na MakerWorld';

  @override
  String get mwNotAModel => 'Najpierw otwórz stronę modelu';

  @override
  String get mappingAuto => 'Automatycznie';

  @override
  String get mappingNeedsShort => 'Wymaga:';

  @override
  String amsLoadAms3pEmpty(int slot) {
    return 'W slocie $slot nie ma filamentu. Włóż szpulę do slotu, ustaw jej filament i załaduj ponownie.';
  }

  @override
  String get maintenanceIntervalPrints => 'Liczba wydruków';

  @override
  String get maintenanceIntervalGrams => 'Filament (g)';

  @override
  String maintenanceEveryPrints(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Co $count wydruku',
      many: 'Co $count wydruków',
      few: 'Co $count wydruki',
      one: 'Co $count wydruk',
    );
    return '$_temp0';
  }

  @override
  String maintenanceEveryWeight(String weight) {
    return 'Co $weight';
  }

  @override
  String maintenanceDurationPrints(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wydruku',
      many: '$count wydruków',
      few: '$count wydruki',
      one: '$count wydruk',
    );
    return '$_temp0';
  }

  @override
  String maintenanceDurationDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dnia',
      many: '$count dni',
      few: '$count dni',
      one: '$count dzień',
    );
    return '$_temp0';
  }

  @override
  String maintenanceDurationWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tygodnia',
      many: '$count tygodni',
      few: '$count tygodnie',
      one: '$count tydzień',
    );
    return '$_temp0';
  }

  @override
  String maintenanceDurationMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count miesiąca',
      many: '$count miesięcy',
      few: '$count miesiące',
      one: '$count miesiąc',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceDueToday => 'Termin dzisiaj';

  @override
  String get maintenanceOverdueNow => 'Przeterminowane';

  @override
  String maintenanceTimeLeft(String duration) {
    return 'Pozostało: $duration';
  }

  @override
  String get maintenanceDisabled => 'Wyłączone';

  @override
  String archivePurgeFavoritesKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ulubionych zostanie zachowanych',
      many: '$count ulubionych zostanie zachowanych',
      few: '$count ulubione zostaną zachowane',
      one: '1 ulubiony zostanie zachowany',
    );
    return '$_temp0';
  }

  @override
  String get inventorySpoolAssignedWaitsPrinter =>
      'Przypisano. Slot zostanie skonfigurowany, gdy drukarka wróci online.';

  @override
  String get inventorySpoolAssignedWaitsSpool =>
      'Przypisano. Slot zostanie skonfigurowany po włożeniu szpuli.';

  @override
  String get queueSettingsRereadSpoolsTitle =>
      'Odczyt nowych szpul przed zadaniem';

  @override
  String get queueSettingsRereadSpoolsDesc =>
      'Odczytuje szpule AMS włożone w trakcie druku. Wstrzymuje drukarkę najwyżej na 2 minuty.';

  @override
  String get printerCardLayoutTitle => 'Układ karty drukarki';

  @override
  String get printerCardLayoutPreview =>
      'Ekran drukarek z jedną drukarką i AMS';

  @override
  String get printerCardLayoutStandard => 'Standardowy';

  @override
  String get printerCardLayoutStandardDesc =>
      'Przyciski z podpisami. Filament w Szczegółach.';

  @override
  String get printerCardLayoutDense => 'Zwarty';

  @override
  String get printerCardLayoutDenseDesc =>
      'Stan w ikonie drukarki, przyciski w jednym rzędzie ikon, filament zawsze widoczny.';

  @override
  String get ctrlFans => 'Wentylatory';

  @override
  String get amsViewTitle => 'Widok filamentu AMS';

  @override
  String get amsViewHint =>
      'Jak wyglądają sloty filamentu na każdej karcie drukarki.';

  @override
  String get amsViewList => 'Lista szczegółowa';

  @override
  String get amsViewListDesc => 'Jeden wiersz na slot, z nazwą filamentu.';

  @override
  String get amsViewTiles => 'Kafelki';

  @override
  String get amsViewTilesDesc => 'Kolor, materiał, nazwa i ilość.';

  @override
  String get amsViewShort => 'Krótkie kafelki';

  @override
  String get amsViewShortDesc => 'Kolor, materiał i ilość, bez nazwy.';

  @override
  String get amsQuickLook => 'Szczegółowa lista filamentu';

  @override
  String get editPrinterPlateClear => 'Potwierdzenie pustego stołu';

  @override
  String get editPrinterPlateClearFollowOn => 'Jak w ustawieniach (włączone)';

  @override
  String get editPrinterPlateClearFollowOff => 'Jak w ustawieniach (wyłączone)';

  @override
  String get editPrinterPlateClearOn => 'Włączone';

  @override
  String get editPrinterPlateClearOff => 'Wyłączone';

  @override
  String get editPrinterPlateClearHelp =>
      'Zastępuje ustawienie serwera dla tej drukarki. Wyłączone pasuje do drukarki z automatyczną wymianą płyt.';

  @override
  String get editPrinterPlateCapacity => 'Pojemność zmieniacza płyt';

  @override
  String get editPrinterPlateCapacityHelp =>
      'Ile płyt mieści zmieniacz. Puste, gdy drukarka go nie ma.';

  @override
  String get editPrinterPlateCapacityInvalid =>
      'Wpisz liczbę całkowitą od 1 do 999';

  @override
  String get editPrinterPlateShowCount => 'Pokaż licznik na karcie';

  @override
  String get editPrinterPlateShowCountHelp =>
      'Pusty zmieniacz pokazuje się zawsze.';

  @override
  String get plateRefillAction => 'Uzupełnij';

  @override
  String get plateRefillTitle => 'Uzupełnić zmieniacz płyt?';

  @override
  String plateRefillBody(String printer, int capacity) {
    return 'Ustawia licznik drukarki $printer z powrotem na $capacity. Zadania w kolejce dla tej drukarki ruszą dalej.';
  }

  @override
  String get plateRefilledSnack => 'Zmieniacz płyt uzupełniony';

  @override
  String plateChangerLast(int remaining, int capacity) {
    return 'Ostatnia płyta · $remaining/$capacity';
  }

  @override
  String plateChangerEmpty(int remaining, int capacity) {
    return 'Zmieniacz pusty · $remaining/$capacity';
  }

  @override
  String plateChangerLabel(int remaining, int capacity) {
    return 'Zmieniacz płyt: zostało $remaining z $capacity. Dotknij, aby uzupełnić.';
  }

  @override
  String get queueOptClearsPlate => 'Sam czyści płytę';

  @override
  String get queueClearsPlateSome => 'Sam czyści płytę na części drukarek';

  @override
  String get queueTodoTab => 'Do zrobienia';

  @override
  String queueTodoTabLabel(int count) {
    return 'Do zrobienia: $count';
  }

  @override
  String get queueTodoEmpty => 'Nic do zrobienia. Kolejka na nikogo nie czeka.';

  @override
  String get queueTodoPlateClear => 'Potwierdź, że płyta jest pusta';

  @override
  String get queueTodoPlateChangerEmpty => 'Zmieniacz płyt pusty';

  @override
  String get queueTodoLoadFilament => 'Załaduj filament';

  @override
  String queueTodoLoadFilamentOn(String printers) {
    return 'Załaduj filament do: $printers';
  }

  @override
  String get queueTodoReplaceSpool => 'Wymień szpulę';

  @override
  String queueTodoReplaceSpoolOn(String printers) {
    return 'Wymień szpulę w: $printers';
  }

  @override
  String get queueTodoOr => 'lub';

  @override
  String get queueTodoStartStaged => 'Uruchom zadanie z ręcznym startem';

  @override
  String get queueTodoSensor => 'Zablokowane przez czujnik';

  @override
  String get queueTodoPowerOnFailed => 'Drukarka się nie włączyła';

  @override
  String get queueTodoUnknown => 'Wymaga uwagi';

  @override
  String queueTodoJobs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zadania',
      many: '$count zadań',
      few: '$count zadania',
      one: '1 zadanie',
    );
    return '$_temp0';
  }

  @override
  String get queueTodoNoStock => 'brak w magazynie';

  @override
  String queueTodoShortPlain(String filament) {
    return 'Za mało $filament';
  }

  @override
  String queueTodoShortIn(String filament, String slots) {
    return 'Za mało $filament w $slots';
  }

  @override
  String queueTodoShortHas(String filament, String slots, int remaining) {
    return 'Za mało $filament: $slots ma $remaining g';
  }

  @override
  String queueTodoShortNeeds(
    String filament,
    String slots,
    int remaining,
    int required,
  ) {
    return 'Za mało $filament: $slots ma $remaining g, zadanie potrzebuje $required g';
  }

  @override
  String queuePrinterWrongGcode(String model) {
    return 'niezgodne z G-code dla $model';
  }

  @override
  String queuePrinterWrongGcodeNote(String sliced, String model) {
    return 'Plik pocięty pod $sliced nie wydrukuje się na $model';
  }

  @override
  String get wearPrinterOtherModel => 'Inny model';

  @override
  String get inventoryFieldNozzleMin => 'Dysza min.';

  @override
  String get inventoryFieldNozzleMax => 'Maks.';

  @override
  String get inventoryNozzleFromPreset => 'Z profilu';

  @override
  String get inventoryNozzleIncomplete => 'Podaj obie temperatury albo żadnej';

  @override
  String get inventoryNozzleInvalid =>
      'Pełne stopnie 1–500, minimum nie wyższe niż maksimum';

  @override
  String get sliceNozzle => 'Dysza';

  @override
  String get sliceNozzles => 'Dysze';

  @override
  String sliceNozzleAsFitted(String name) {
    return 'Jak w $name';
  }

  @override
  String get sliceNozzleFlowUnknown => 'Żadna drukarka nie podaje przepływu';

  @override
  String get sliceNozzleFlowSection => 'Przepływ';

  @override
  String get sliceNozzleSideSection => 'Strona dla filamentu';

  @override
  String get sliceSideLeft => 'Lewa';

  @override
  String get sliceSideRight => 'Prawa';

  @override
  String get sliceSideAuto => 'Auto';

  @override
  String sliceSideAutoTo(String side) {
    return 'Auto: $side';
  }

  @override
  String sliceNozzleMisfit(String printer, String size, String profile) {
    return '$printer ma tam dyszę $size mm, a profil jest dla $profile mm';
  }

  @override
  String sliceNozzleMisfitRow(
    String n,
    String side,
    String size,
    String profile,
  ) {
    return 'Filament $n, $side: dysza $size mm, profil $profile mm';
  }

  @override
  String get queueLabelField => 'Etykieta';

  @override
  String get queueLabelPlaceholder => 'np. #7652';

  @override
  String get queueLabelFilterHint => 'Filtruj według etykiety';

  @override
  String get queueLabelSet => 'Ustaw';

  @override
  String get queueLabelRemove => 'Usuń';

  @override
  String queueLabelSemantic(String label) {
    return 'Etykieta: $label';
  }

  @override
  String queueHistoryClearLabelledMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Usunąć z historii $count zadań pasujących do filtra?',
      few: 'Usunąć z historii $count zadania pasujące do filtra?',
      one: 'Usunąć z historii 1 zadanie pasujące do filtra?',
    );
    return '$_temp0';
  }

  @override
  String projectFileDoneOfTarget(int done, int target) {
    return 'Gotowe $done / $target';
  }

  @override
  String projectFileDoneCount(int count) {
    return 'Gotowe: $count';
  }

  @override
  String projectFilePrinting(int count) {
    return 'Drukowane: $count';
  }

  @override
  String projectFileQueued(int count) {
    return 'W kolejce: $count';
  }

  @override
  String projectFileFailed(int count) {
    return 'Nieudane: $count';
  }

  @override
  String projectFileRejected(int count) {
    return 'Odrzucone: $count';
  }

  @override
  String projectPlannedSets(int count) {
    return 'Zaplanowane: $count';
  }

  @override
  String get projectFileFilterLabel => 'Stan druku';

  @override
  String get projectFileFilterAll => 'Wszystkie';

  @override
  String get projectFileFilterNotStarted => 'Nierozpoczęte';

  @override
  String get projectFileFilterQueued => 'W kolejce';

  @override
  String get projectFileFilterPrinting => 'Drukowane';

  @override
  String get projectFileFilterFailed => 'Nieudane';

  @override
  String get projectFileFilterDone => 'Gotowe';

  @override
  String get projectFileFilterRemaining => 'Pozostałe';

  @override
  String projectFileFilterOption(String name, int count) {
    return '$name ($count)';
  }

  @override
  String get projectFileFilterNoMatch => 'Żaden plik nie pasuje do filtra.';

  @override
  String get queueVersions => 'Wersje';

  @override
  String get queueVersionsNote =>
      'Wersje ustawiono przy dodawaniu zadania do kolejki. Aby je zmienić, anuluj zadanie i dodaj je ponownie.';

  @override
  String get fmVersionsDeleteAll => 'Usuń wszystkie wersje';

  @override
  String fmVersionsDeleteConfirm(int count, String name) {
    return 'To usunie wszystkie wersje ($count) „$name”.';
  }

  @override
  String fmVersionsDeleteElsewhere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Z nich w innych folderach: $count.',
      one: '$count z nich jest w innym folderze.',
    );
    return '$_temp0';
  }

  @override
  String fmVersionsUngroupConfirm(int count, String name) {
    return 'Wersje ($count) „$name” znów będą osobnymi plikami. Żaden plik nie zostanie usunięty.';
  }

  @override
  String get fmVersionsRemove => 'Usuń z grupy';

  @override
  String get fmVersionsRemoved => 'Usunięto z grupy';

  @override
  String get fmVersionsLocked => 'Nie masz uprawnień do zmiany tej grupy';

  @override
  String get fmVersionsDeleteDenied =>
      'Nie masz uprawnień do usunięcia każdej wersji';

  @override
  String fmVersionsInFolder(String folder) {
    return 'w folderze $folder';
  }

  @override
  String get fmVersionsInRoot => 'w katalogu głównym biblioteki';

  @override
  String get fmVersionsElsewhere => 'w innym folderze';

  @override
  String get fmVersionsMixed => 'Mieszane';

  @override
  String get fmVersionsPartialTitle => 'Dodać jako jedno zadanie?';

  @override
  String fmVersionsPartialMessage(int selected, int total, String name) {
    return 'Zaznaczono $selected z $total wersji „$name”. Dodać wszystkie $total jako jedno zadanie z alternatywnymi drukarkami?';
  }

  @override
  String get fmVersionsAsOneJob => 'Jako jedno zadanie';

  @override
  String get fmVersionsSelectedOnly => 'Tylko zaznaczone';

  @override
  String get preheatHeating => 'Nagrzewanie';

  @override
  String get preheatSoaking => 'Wygrzewanie';

  @override
  String preheatSoakLeft(String time) {
    return 'zostało $time';
  }

  @override
  String preheatBed(String now, int target) {
    return 'Stół $now / $target °C';
  }

  @override
  String preheatChamber(String now, int target) {
    return 'Komora $now / $target °C';
  }

  @override
  String get preheatStartNow => 'Uruchom teraz';

  @override
  String get preheatGone => 'Zadanie nie jest już nagrzewane';

  @override
  String preheatShortChamber(int reached, int target) {
    return 'Komora osiągnęła $reached z $target °C, start mimo to';
  }

  @override
  String preheatShortBed(int reached, int target) {
    return 'Stół osiągnął $reached z $target °C, start mimo to';
  }

  @override
  String preheatNoteChamber(int minutes, int reached, int target) {
    return 'Po $minutes min nagrzewania komora miała $reached z $target °C. Wysłano mimo to.';
  }

  @override
  String preheatNoteBed(int minutes, int reached, int target) {
    return 'Po $minutes min nagrzewania stół miał $reached z $target °C. Wysłano mimo to.';
  }

  @override
  String get threedfpDescription =>
      'Wyszukuj filamenty po kodzie kreskowym i sprawdzaj ceny w sklepach z linkiem do ponownego zamówienia w formularzu szpuli. Każdy użytkownik łączy własne konto; darmowe konto pozwala na 100 wyszukiwań miesięcznie.';

  @override
  String get threedfpConnected => 'Połączono';

  @override
  String threedfpConnectedAs(String email) {
    return 'Połączono jako $email';
  }

  @override
  String get threedfpConnectedToast => 'Połączono z 3D Filament Profiles';

  @override
  String threedfpPlan(String plan) {
    return 'Plan: $plan';
  }

  @override
  String get threedfpPlanFree => 'Darmowy';

  @override
  String get threedfpPlanApi => 'Dostęp do API';

  @override
  String threedfpQuota(int remaining, int limit) {
    return 'Pozostało $remaining z $limit zapytań w tym miesiącu';
  }

  @override
  String get threedfpSyncNeedsApi =>
      'Synchronizacja szpul wymaga dostępu do API w 3D Filament Profiles.';

  @override
  String get threedfpUpgrade => 'Uzyskaj dostęp do API';

  @override
  String get threedfpDisconnect => 'Rozłącz';

  @override
  String get threedfpDisconnected => 'Rozłączono z 3D Filament Profiles';

  @override
  String get threedfpDeviceInstruction =>
      'Otwórz 3D Filament Profiles, sprawdź, czy wyświetla ten kod, i zatwierdź. Bambuddy połączy się zaraz potem.';

  @override
  String get threedfpDeviceOpen => 'Otwórz 3D Filament Profiles';

  @override
  String threedfpDeviceWaiting(String time) {
    return 'Oczekiwanie na zatwierdzenie… (kod wygasa za $time)';
  }

  @override
  String get threedfpStartFailed =>
      'Nie udało się rozpocząć łączenia z 3D Filament Profiles.';

  @override
  String get threedfpDenied =>
      'Połączenie zostało odrzucone w 3D Filament Profiles.';

  @override
  String get threedfpExpired =>
      'Kod wygasł. Dotknij „Połącz”, aby spróbować ponownie.';

  @override
  String get threedfpPollFailed =>
      'Utracono kontakt podczas oczekiwania na zatwierdzenie. Spróbuj ponownie.';

  @override
  String get threedfpAccountFailed =>
      'Nie udało się wczytać danych konta z 3D Filament Profiles.';

  @override
  String get threedfpDisconnectFailed =>
      'Nie udało się rozłączyć z 3D Filament Profiles.';

  @override
  String get threedfpPlaceholder => 'Kod kreskowy, ID filamentu lub link';

  @override
  String get threedfpLookup => 'Wyszukaj';

  @override
  String get threedfpPick => 'Pasuje kilka filamentów. Wybierz jeden:';

  @override
  String get threedfpNoResults => 'Nic nie znaleziono w 3D Filament Profiles.';

  @override
  String get threedfpApplied => 'Uzupełniono z 3D Filament Profiles';

  @override
  String threedfpLinkedTo(int id) {
    return 'Powiązano z filamentem nr $id w 3D Filament Profiles';
  }

  @override
  String get threedfpViewOn => 'Zobacz w 3D Filament Profiles';

  @override
  String get threedfpUnlink => 'Odłącz';

  @override
  String get threedfpReorder => 'Zamów ponownie';

  @override
  String get threedfpNoStores => 'Brak znanej ceny w sklepie.';

  @override
  String get threedfpDiscontinued => 'Wycofany';

  @override
  String get threedfpInStock => 'dostępny';

  @override
  String get threedfpOutOfStock => 'niedostępny';

  @override
  String get threedfpLinkSaveFailed =>
      'Szpula została zapisana, ale jej powiązanie z 3D Filament Profiles nie.';

  @override
  String get threedfpErrorDisconnected =>
      '3D Filament Profiles nie akceptuje już połączenia. Połącz ponownie w Ustawieniach.';

  @override
  String get threedfpErrorNoAccess =>
      'Twój plan 3D Filament Profiles tego nie obejmuje.';

  @override
  String get threedfpErrorRateLimited =>
      'Osiągnięto limit zapytań 3D Filament Profiles. Spróbuj później.';

  @override
  String get threedfpErrorBadQuery =>
      'Wpisz kod kreskowy, ID filamentu lub link do filamentu.';

  @override
  String get threedfpErrorFailed =>
      'Nie można połączyć się z 3D Filament Profiles.';

  @override
  String get serverSettingsThreedfpSubtitle =>
      'Wyszukiwanie filamentów po kodzie kreskowym i ceny w sklepach';

  @override
  String get threedfpConnect => 'Połącz';

  @override
  String get threedfpConnectHint =>
      'Połącz konto w ustawieniach serwera, aby wyszukiwać szpule';

  @override
  String get threedfpFill => 'Wypełnij z kodu, ID lub linku';

  @override
  String get threedfpScan => 'Skanuj kod kreskowy';

  @override
  String get threedfpScanHint =>
      'Skieruj aparat na kod kreskowy na pudełku lub szpuli';

  @override
  String threedfpShops(int count) {
    return 'Sklepy: $count';
  }

  @override
  String get threedfpSearchAnother => 'Wyszukaj inny';

  @override
  String get threedfpTitle => '3D Filament Profiles';

  @override
  String get threedfpLinkReadFailed =>
      'Nie udało się odczytać powiązania tej szpuli. Dotknij, aby ponowić.';

  @override
  String get cameraNoPermission => 'Nie masz uprawnień do podglądu kamer';

  @override
  String get cameraOwnPrintOnly =>
      'Kamerę możesz oglądać tylko wtedy, gdy drukuje się tu zadanie dodane przez Ciebie do kolejki';

  @override
  String get groupCameraViewOwnHint =>
      'Tylko podczas wydruków, które użytkownik sam dodał do kolejki.';

  @override
  String get queueSettingsInventoryColoursTitle => 'Pokaż kolory z magazynu';

  @override
  String get queueSettingsInventoryColoursDesc =>
      'Przy druku na dowolną drukarkę modelu proponuje kolory z magazynu, których nie ma w żadnej drukarce, wraz z ich stanem.';

  @override
  String get queueOverrideGroupLoaded => 'Aktualnie załadowane';

  @override
  String get queueOverrideGroupInventory => 'W magazynie, niezaładowane';

  @override
  String get queueOverrideGroupSaved => 'Zapisane z tym zadaniem';

  @override
  String queueStockSpools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count szpuli',
      many: '$count szpul',
      few: '$count szpule',
      one: '1 szpula',
    );
    return '$_temp0';
  }

  @override
  String get queueStockNone => 'brak w magazynie';

  @override
  String get queueStockNoneWarning => 'W magazynie nie ma już tego filamentu.';

  @override
  String get queueStockNoneWaits =>
      'Zadanie będzie czekać, aż zostanie załadowany.';

  @override
  String queueStockShortWarning(int required, int remaining) {
    return 'To zadanie wymaga $required g tego filamentu; w magazynie jest $remaining g.';
  }

  @override
  String get notifEvtFilamentWait => 'Zadanie czeka na filament';

  @override
  String get notifEvtFilamentWaitDesc =>
      'Zadanie w kolejce wymaga załadowania lub kupienia filamentu';

  @override
  String get notifFilamentWaitWhen => 'Alert o filamencie';

  @override
  String get notifFilamentWaitAlways => 'Zawsze';

  @override
  String get notifFilamentWaitNoStock => 'Brak w magazynie';

  @override
  String get notifFilamentWaitNeedsSetting =>
      'Wysyłane tylko wtedy, gdy „Pokaż kolory z magazynu” jest włączone.';

  @override
  String get notifFilamentOutOfStockTitle => 'Brak filamentu w magazynie';

  @override
  String notifFilamentWaitLoadBody(
    String jobs,
    String printer,
    String filament,
  ) {
    return '$jobs ($printer): załaduj $filament';
  }

  @override
  String notifFilamentWaitNoStockBody(
    String jobs,
    String printer,
    String filament,
  ) {
    return '$jobs ($printer) czeka na $filament';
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
    return 'Twoja grupa nie może używać $filament';
  }

  @override
  String filamentBlockedFile(String filaments) {
    return 'Ten plik używa filamentu, którym Twoja grupa nie może drukować: $filaments';
  }

  @override
  String get mappingStatusBlocked => 'Zablokowane';

  @override
  String get groupFilamentsTitle => 'Dostęp do filamentów';

  @override
  String get groupFilamentsAdmins =>
      'Administratorzy zawsze mogą używać wszystkich filamentów.';

  @override
  String get groupFilamentsLimit => 'Ogranicz filamenty';

  @override
  String get groupFilamentsOpen =>
      'Bez ograniczeń: członkowie mogą drukować dowolnym filamentem.';

  @override
  String get groupFilamentsBlockMode => 'Blokuj te filamenty';

  @override
  String get groupFilamentsAllowMode => 'Zezwalaj tylko na te filamenty';

  @override
  String get groupFilamentsMaterial => 'Typ materiału';

  @override
  String get groupFilamentsId => 'ID filamentu';

  @override
  String get groupFilamentsValue => 'Wartość reguły';

  @override
  String get groupFilamentsMaterialExample => 'np. PETG';

  @override
  String get groupFilamentsIdExample => 'np. GFG03';

  @override
  String get groupFilamentsAddRule => 'Dodaj regułę';

  @override
  String groupFilamentsRemoveRule(String value) {
    return 'Usuń $value';
  }

  @override
  String get groupFilamentsNoRules => 'Brak reguł.';

  @override
  String get groupFilamentsEmptyAllow =>
      'Bez reguł lista dozwolonych blokuje wszystkie filamenty.';

  @override
  String get groupFilamentsHint =>
      'Typ materiału jest dopasowywany po nazwie (PETG nie pasuje do PETG-CF); PA-CF, PA12-CF i PAHT-CF liczą się jako jeden materiał, tak jak traktuje je drukarka. ID filamentu to ID profilu slicera, np. GFG03 dla Bambu PETG Matte. Członek może używać filamentu, jeśli zezwala na to którakolwiek z jego ograniczonych grup.';

  @override
  String get groupFilamentsSummaryOpen => 'Bez ograniczeń';

  @override
  String groupFilamentsSummaryBlock(String values) {
    return 'Blokuje: $values';
  }

  @override
  String groupFilamentsSummaryAllow(String values) {
    return 'Tylko: $values';
  }

  @override
  String get groupFilamentsDone => 'Gotowe';

  @override
  String get nozzleFlowTpuHigh => 'TPU wysoki przepływ';

  @override
  String get nozzleFlowTpu285 => 'TPU 2,85 mm';

  @override
  String get nozzleFlowE3dHigh => 'E3D wysoki przepływ';

  @override
  String get serverLabelPrinterSubtitle =>
      'Brother QL w sieci serwera, dla wszystkich';

  @override
  String get serverLabelPrinterType => 'Typ drukarki';

  @override
  String get serverLabelPrinterOff => 'Wyłączona';

  @override
  String get serverLabelPrinterBrotherQl => 'Brother QL (sieć)';

  @override
  String get serverLabelPrinterAddress => 'Adres';

  @override
  String get serverLabelPrinterModel => 'Model drukarki';

  @override
  String get serverLabelPrinterTape => 'Założona taśma';

  @override
  String get serverLabelPrinterTest => 'Wydruk testowy';

  @override
  String get serverLabelPrinterTestSent => 'Wysłano etykietę testową.';

  @override
  String serverLabelPrinterTestAnswered(int width, String media) {
    return 'Wysłano etykietę testową. Drukarka odpowiedziała: taśma $media $width mm';
  }

  @override
  String serverLabelPrinterTestErrors(String errors) {
    return 'Drukarka zgłasza: $errors';
  }

  @override
  String get serverLabelPrinterSaved => 'Zapisano drukarkę etykiet';

  @override
  String get labelRollTemplate => 'Rolka (taśma drukarki etykiet)';

  @override
  String get labelRollTemplateHint =>
      'Taśma ciągła przycięta do wybranej długości.';

  @override
  String get labelRollMedia => 'Rozmiar nośnika';

  @override
  String get labelRollLength => 'Długość (mm)';

  @override
  String labelRollLengthInvalid(int min, int max) {
    return 'Podaj długość od $min do $max mm.';
  }

  @override
  String get labelSendServerPrinter => 'Drukarka serwera';

  @override
  String get labelServerPrintNote =>
      'Drukowane w czerni i bieli na drukarce etykiet.';

  @override
  String labelServerPrintWrongTape(String media) {
    return 'Drukarka etykiet ma taśmę $media.';
  }

  @override
  String labelServerPrintTooMany(int max) {
    return 'Jednorazowo najwyżej $max etykiet. Wybierz mniej szpul.';
  }

  @override
  String labelServerPrintTooLong(int total, int max) {
    return '$total mm taśmy przekracza limit $max mm na jeden wydruk. Wybierz mniej etykiet lub krótsze.';
  }

  @override
  String labelJobPrinting(int count) {
    return 'Drukowanie etykiet: $count…';
  }

  @override
  String labelJobPrinted(int count) {
    return 'Wydrukowano etykiety: $count';
  }

  @override
  String labelJobError(String reason) {
    return 'Nie udało się wydrukować: $reason';
  }

  @override
  String get labelJobFailed => 'Etykiety nie zostały wydrukowane.';

  @override
  String get labelJobUnknown =>
      'Serwer nie zna już tego wydruku. Sprawdź, czy etykiety wyszły.';

  @override
  String get labelJobTimedOut =>
      'Po 30 minutach wciąż drukuje. Sprawdź drukarkę etykiet.';

  @override
  String get labelJobUnreachable =>
      'Serwer przestał odpowiadać. Sprawdź, czy etykiety wyszły.';

  @override
  String get spoolPrintLabelAfterSave => 'Drukuj etykietę po zapisaniu';

  @override
  String get spoolPrintLabelAfterSaveHint => 'Na drukarce etykiet serwera';

  @override
  String spoolLabelPrintFailed(String reason) {
    return 'Szpula zapisana, ale etykieta się nie wydrukowała: $reason';
  }

  @override
  String spoolLabelPrintPartial(int printed, int total, String reason) {
    return 'Szpule zapisane, ale druk stanął po $printed z $total etykiet: $reason';
  }

  @override
  String get projectLabelAction => 'Drukuj etykietę';

  @override
  String get projectLabelTitle => 'Etykieta projektu';

  @override
  String get projectLabelQuantity => 'Ilość w torebce';

  @override
  String get projectLabelQuantityHint => 'Puste, aby nie drukować ilości';

  @override
  String projectLabelQuantityInvalid(int max) {
    return 'Wpisz liczbę całkowitą od 1 do $max.';
  }

  @override
  String get projectLabelNote => 'Notatka';

  @override
  String get projectLabelCopies => 'Liczba etykiet';

  @override
  String get projectLabelPrint => 'Drukuj na drukarce serwera';

  @override
  String get labelServerPrintRollOnly =>
      'Drukarka serwera drukuje tylko format Rolka.';

  @override
  String labelServerPrintTooLongFixed(int total, int max) {
    return '$total mm etykiet przekracza limit $max mm na jeden wydruk. Wybierz mniej.';
  }

  @override
  String spoolLabelsPrintFailed(String reason) {
    return 'Szpule zapisane, ale etykiety się nie wydrukowały: $reason';
  }

  @override
  String get newsTitle => 'DoYouHost news';

  @override
  String get newsDesc =>
      'Ogłoszenia o aplikacji, pobierane z news.doyouhost.dev. Wyłączone: aplikacja nie łączy się z tym serwerem.';

  @override
  String get newsTurnOff => 'Wyłącz DoYouHost news';

  @override
  String get newsOffNote => 'DoYouHost news jest wyłączone.';

  @override
  String get newsTurnOn => 'Włącz';

  @override
  String get newsLoadFailed => 'Nie udało się wczytać tego wpisu';

  @override
  String get newsVideoFailed => 'Nie udało się pobrać wideo';

  @override
  String newsDownloading(String received, String total) {
    return '$received z $total';
  }

  @override
  String get newsPostGone => 'Ten wpis nie jest już dostępny.';

  @override
  String get usageSectionTitle => 'Statystyki użycia';

  @override
  String get usageSwitchTitle => 'Anonimowe statystyki użycia';

  @override
  String get usageSwitchDesc =>
      'Raz dziennie: których ekranów i przycisków używasz. Bez nazw drukarek, plików i haseł. Wyłączone: nic nie jest wysyłane.';

  @override
  String get usageDetailsTitle => 'Co jest wysyłane';

  @override
  String get usageDetailsSubtitle => 'Lista i przykład';

  @override
  String get usagePromptTitle => 'Pomóc rozwijać aplikację?';

  @override
  String get usagePromptBody =>
      'Raz dziennie wyślemy anonimowy zapis, z których ekranów i przycisków korzystasz. Bez nazw drukarek, plików i haseł.';

  @override
  String get usagePromptDetails => 'Co dokładnie jest wysyłane';

  @override
  String get usagePromptAllow => 'Zgadzam się';

  @override
  String get usagePromptDecline => 'Nie, dziękuję';

  @override
  String get usageSentHeader => 'Wysyłamy';

  @override
  String get usageSentScreens => 'Otwarte ekrany';

  @override
  String get usageSentScreensEx => 'np. Kolejka';

  @override
  String get usageSentTaps => 'Naciśnięte przyciski';

  @override
  String get usageSentTapsEx => 'np. Dodaj do kolejki';

  @override
  String get usageSentWrites => 'Zapisy przyjęte przez serwer';

  @override
  String get usageSentWritesEx => 'np. Start wydruku';

  @override
  String get usageSentSystem => 'Wersja aplikacji i Androida, język';

  @override
  String get usageSentNote =>
      'Najwyżej raz dziennie, bez liczby i godziny użycia.';

  @override
  String get usageExampleHeader => 'Przykład: jeden dzień';

  @override
  String get usageNotSentHeader => 'Nie wysyłamy';

  @override
  String get usageNotSentNames => 'Nazw drukarek, plików i filamentów';

  @override
  String get usageNotSentSecrets => 'Adresu serwera, haseł i kluczy';

  @override
  String get usageNotSentDevice => 'Modelu telefonu';

  @override
  String get usageSentServer => 'Wersja serwera bambuddy, same liczby';

  @override
  String get usageServerNote =>
      'Liczymy to w Aptabase, otwartym oprogramowaniu, na serwerze dewelopera.';

  @override
  String get addPrinterType => 'Typ drukarki';

  @override
  String get addPrinterHost => 'Nazwa hosta lub adres IP';

  @override
  String get addPrinterPrinterUuid => 'UUID drukarki';

  @override
  String get addPrinterOctoprintUrl => 'Adres URL OctoPrint';

  @override
  String get addPrinterApiUrl => 'Adres API (opcjonalnie)';

  @override
  String get addPrinterApiUrlHelp =>
      'Tylko dla innego portu albo zwrotnego proxy.';

  @override
  String get addPrinterTokenOptional => 'Token API (opcjonalnie)';

  @override
  String get addPrinterApiKey => 'Klucz API';

  @override
  String get addPrinterPassword => 'Hasło lub klucz API';

  @override
  String get addPrinterAccessToken => 'Token dostępu';

  @override
  String get addPrinterUsername => 'Nazwa użytkownika';

  @override
  String get addPrinterUsernameHelp => 'Zostaw puste, aby użyć maker.';

  @override
  String get addPrinterRevealSecret => 'Pokaż klucz lub token';

  @override
  String get addPrinterHideSecret => 'Ukryj klucz lub token';

  @override
  String get addPrinterConnectionNoteHttp =>
      'Serwer sprawdza połączenie przed zapisem, więc błędny adres lub klucz zostanie zgłoszony i nic nie powstanie.';

  @override
  String get addPrinterErrConnectionHttp =>
      'Nie udało się połączyć z drukarką. Sprawdź adres oraz klucz lub token.';

  @override
  String get addPrinterErrOctoprintKey =>
      'OctoPrint nie przyjął klucza API. Skopiuj klucz użytkownika lub aplikacji z jego ustawień.';

  @override
  String addPrinterErrOctoprintPermissions(String permissions) {
    return 'Kluczowi OctoPrint brakuje uprawnień: $permissions.';
  }

  @override
  String get editPrinterPowerWatts => 'Pobór mocy podczas druku (W)';

  @override
  String get editPrinterPowerWattsHelp =>
      'Średni pobór, do szacowania energii. Puste oznacza brak.';

  @override
  String get editPrinterPowerWattsInvalid => 'Wpisz liczbę od 0 do 10000';

  @override
  String get controllerMoveUnsupported =>
      'Firmware tej drukarki nie przyjmuje poleceń ruchu.';

  @override
  String get controllerNoTargetControl =>
      'Firmware tej drukarki nie przyjmuje tu temperatury docelowej.';

  @override
  String get cameraNotSetUp => 'Ta drukarka nie ma skonfigurowanej kamery';

  @override
  String get pfmUpload => 'Wyślij plik';

  @override
  String get pfmUploading => 'Wysyłanie…';

  @override
  String get pfmUploadUnsupported =>
      'Do drukarki można wysłać tylko pliki G-code, BGCode i 3MF';

  @override
  String pfmUploaded(String name) {
    return 'Wysłano $name';
  }

  @override
  String get pfmUploadExistsTitle => 'Już jest na drukarce';

  @override
  String pfmUploadExistsBody(String name) {
    return '$name już jest w tym folderze.';
  }

  @override
  String get pfmKeepBoth => 'Zachowaj oba';

  @override
  String get pfmReplace => 'Zastąp';

  @override
  String get pfmKeepBothDesc => 'Zapisze nowy plik jako kopię z numerem.';

  @override
  String get pfmReplaceDesc => 'Nadpisze plik na drukarce.';

  @override
  String get pfmPrint => 'Drukuj';

  @override
  String get pfmPrintConfirmTitle => 'Rozpocząć drukowanie?';

  @override
  String pfmPrintConfirmBody(String file, String printer) {
    return 'Wydrukować $file na $printer? Drukarka zacznie od razu po potwierdzeniu.';
  }

  @override
  String pfmPrintStarted(String file) {
    return 'Drukowanie: $file';
  }

  @override
  String get demoServerBody => 'Którego serwera używasz?';

  @override
  String get demoBambuddyDesc => 'Drukarki Bambu Lab';

  @override
  String get demoPrintbuddyDesc => 'Także Klipper i OctoPrint';

  @override
  String editPrinterAbrasiveWearCost(String currency) {
    return 'Koszt zużycia ściernego za godzinę druku ($currency)';
  }

  @override
  String get editPrinterAbrasiveWearCostHelp =>
      'Dla filamentów z włóknem węglowym lub szklanym: liczone od ich udziału w wydruku. Puste pole: stawka zwykła.';

  @override
  String queueTimeUpTo(String duration) {
    return 'do $duration';
  }

  @override
  String get queueSortPosition => 'Pozycja';

  @override
  String get queueSortSchedule => 'Harmonogram';

  @override
  String get queueSortPrintTime => 'Czas druku';

  @override
  String get queueSortShortestFirst =>
      'Włączone jest „najkrótsze zadanie pierwsze”, więc kolejność ustala serwer.';

  @override
  String get queueTimesTitle => 'Czas druku według modelu drukarki';

  @override
  String get ctrlDryDryerSlots => 'Sloty suszarki';

  @override
  String get ctrlDrySlotNotLoaded => 'niezaładowana';

  @override
  String get ctrlDrySlotBypass => 'bypass';

  @override
  String ctrlDryAgoDays(int count) {
    return '$count d temu';
  }

  @override
  String ctrlDryAgoHours(int count) {
    return '$count h temu';
  }

  @override
  String get ctrlDryPlanLoading => 'Wczytuję zalecane ustawienia…';

  @override
  String get ctrlDryPlanFailed =>
      'Nie udało się wczytać zalecanych ustawień, pokazuję ustawienia materiału';

  @override
  String get ctrlDryPlanNoSettings =>
      'Żadna szpula w suszarce nie ma ustawień suszenia, pokazuję ustawienia materiału';

  @override
  String ctrlDryOverLimit(int count, int temp, String slots) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$temp°C jest powyżej limitu slotów $slots',
      many: '$temp°C jest powyżej limitu slotów $slots',
      few: '$temp°C jest powyżej limitu slotów $slots',
      one: '$temp°C jest powyżej limitu slotu $slots',
    );
    return '$_temp0';
  }

  @override
  String ctrlDryWantsTemp(String spool, int temp) {
    return '$spool wymaga $temp°C i wyschnie tylko częściowo';
  }

  @override
  String ctrlDryWantsTempSlots(String slots, int temp) {
    return 'Sloty $slots wymagają $temp°C i wyschną tylko częściowo';
  }

  @override
  String ctrlDryTimeBy(int count, int hours, String slots) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$hours h ustalają sloty $slots',
      many: '$hours h ustalają sloty $slots',
      few: '$hours h ustalają sloty $slots',
      one: '$hours h ustala slot $slots',
    );
    return '$_temp0';
  }

  @override
  String ctrlDryPullOut(int temp, String spools, int safeTemp) {
    return '$temp°C wymaga wyciągnięcia końcówki filamentu ($spools) z wlotu AMS; dopóki jest załadowany, suszarka trzyma $safeTemp°C.';
  }

  @override
  String ctrlDryPullOutFirst(int temp) {
    return 'Użyj $temp°C, wyciągnę filament';
  }

  @override
  String ctrlDryKeepLoaded(int temp) {
    return 'Użyj $temp°C, zostaw filament załadowany';
  }

  @override
  String ctrlDryNotFullyDryable(String spool) {
    return 'Ten AMS nie wysuszy $spool do końca.';
  }

  @override
  String ctrlDryNoSettingsFor(String spool) {
    return 'Brak ustawień suszenia dla $spool, nie wlicza się do temperatury.';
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
  String get ctrlDryStatNow => 'Teraz';

  @override
  String ctrlDryLeft(String time) {
    return 'zostało $time';
  }

  @override
  String ctrlDryOfTotal(String time) {
    return 'z $time';
  }

  @override
  String get ctrlDryRestart => 'Uruchom ponownie';

  @override
  String get ctrlDryRestartNotIdle =>
      'AMS nie skończył zatrzymywać poprzedniego cyklu, więc nowy nie ruszył. Spróbuj za chwilę.';

  @override
  String ctrlDrySpools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count szpuli',
      many: '$count szpul',
      few: '$count szpule',
      one: '$count szpula',
    );
    return '$_temp0';
  }

  @override
  String get ctrlDryStopTitle => 'Zatrzymać suszenie?';

  @override
  String ctrlDryStopBody(String ams) {
    return '$ams przestaje się grzać, a cykl się kończy.';
  }

  @override
  String get ctrlDrySlotAssign => 'Otwiera slot, by przypisać szpulę';

  @override
  String get ctrlDryDryerSlotsUnknown =>
      'AMS nie zgłosił jeszcze, które sloty grzeje jego suszarka';

  @override
  String get ctrlDryRotate => 'Obracaj szpule podczas suszenia';

  @override
  String get ctrlDryRotateUnavailable =>
      'Slot w tym AMS jest załadowany do głowicy, więc szpule nie mogą się obracać. Najpierw wycofaj filament.';

  @override
  String get externalSlotsTitle => 'Zewnętrzne sloty';

  @override
  String get externalSlotsEdit => 'Nazwy i linki zewnętrznych slotów';

  @override
  String get externalSlotsIntro =>
      'Nadaj każdemu zewnętrznemu wejściu nazwę i, jeśli chcesz, link do strony urządzenia, które je zasila (podajnik, suszarka). Link otwiera się z arkusza slotu.';

  @override
  String get externalSlotNameLink => 'Nazwa i link';

  @override
  String get externalSlotName => 'Nazwa';

  @override
  String get externalSlotLink => 'Link (opcjonalnie)';

  @override
  String get externalSlotLinkInvalid =>
      'Podaj adres zaczynający się od http:// lub https://.';

  @override
  String get externalSlotSave => 'Zapisz';

  @override
  String get externalSlotSaveFailed =>
      'Nie udało się zapisać. Sprawdź linki i spróbuj ponownie.';

  @override
  String get externalSlotSaveError =>
      'Nie udało się zapisać. Spróbuj ponownie.';

  @override
  String get externalSlotLoadFailed =>
      'Nie udało się wczytać nazw. Spróbuj ponownie.';

  @override
  String externalSlotOpen(String name) {
    return 'Otwórz $name';
  }

  @override
  String get externalSlotHasLink => 'Ma link';

  @override
  String sliceMixedHeading(int count) {
    return 'Filament mieszany · $count';
  }

  @override
  String get sliceMixedHint =>
      'Drukowany naprzemiennymi cienkimi warstwami filamentów powyżej. Nie jest załadowany do slotu.';

  @override
  String sliceMixedSlot(String n) {
    return 'Slot $n';
  }

  @override
  String get sliceMixedTuned => 'Zmienione';

  @override
  String get sliceMixedUnused => 'Poza tą płytą';

  @override
  String sliceMixedTuneTitle(String n) {
    return 'Dostrój slot $n';
  }

  @override
  String sliceMixedShareOf(String name) {
    return 'Udział: $name';
  }

  @override
  String sliceMixedRemainder(String name, int percent) {
    return '$name: $percent% (reszta)';
  }

  @override
  String sliceMixedGradientStart(String name) {
    return 'Początek · $name';
  }

  @override
  String sliceMixedGradientEnd(String name) {
    return 'Koniec · $name';
  }

  @override
  String get sliceMixedMinShare => 'Każdy filament zachowuje co najmniej 1%.';

  @override
  String get sliceMixedBefore => 'Przed';

  @override
  String get sliceMixedAfter => 'Nowy';

  @override
  String get sliceMixedReset => 'Przywróć';

  @override
  String get sliceMixedSave => 'Zapisz';

  @override
  String get sliceMixedTune => 'Dostrój';

  @override
  String get sliceMixedSublayerOff =>
      'Gradienty drukują się jako naprzemienne warstwy 50/50, gdy podwarstwy mieszanych kolorów są wyłączone.';

  @override
  String get sliceMixedTurnOn => 'Włącz';

  @override
  String get sliceMixedVariableLayer =>
      'Podwarstwa mieszanych kolorów jest włączona. Użycie jej ze zmienną wysokością warstwy może pogorszyć jakość wydruku.';

  @override
  String get sliceMixedOrca =>
      'OrcaSlicer nie potrafi ciąć filamentów mieszanych. Przełącz slicer na Bambu Studio w ustawieniach serwera, aby pociąć ten projekt.';

  @override
  String sliceMixedShare(String name, int percent) {
    return '$name $percent%';
  }

  @override
  String sliceMixedGradientRecipe(String from, String to, int start, int end) {
    return '$from → $to: $start% → $end%';
  }

  @override
  String sliceFilamentSettingsOpen(String slot) {
    return 'Ustawienia filamentu: $slot';
  }

  @override
  String sliceFilamentSettingsTitle(String slot) {
    return '$slot: ustawienia';
  }

  @override
  String get sliceFilamentSettingsHint =>
      'Tylko dla tego cięcia. Puste pola zachowują wartość z presetu.';

  @override
  String sliceFilamentSettingsUseFile(int count) {
    return 'Użyj ustawień filamentu z pliku ($count)';
  }

  @override
  String get sliceFilamentSettingsUseFileHint =>
      'Co autor pliku zmienił dla tego filamentu, dobrane do drukarki, dla której plik powstał. Wpisana wartość ma pierwszeństwo.';

  @override
  String sliceFilamentSettingsFileValue(String value) {
    return 'Plik: $value';
  }

  @override
  String sliceFilamentSettingsUseFileValue(
    String setting,
    String value,
    String slot,
  ) {
    return 'Użyj z pliku: $setting ($value) dla $slot';
  }

  @override
  String get sliceFilamentSettingsFromPreset => 'Z presetu';

  @override
  String get sliceFilamentSettingsNotNumber => 'Wpisz liczbę';

  @override
  String get sliceFilamentSettingsNotWhole => 'Wpisz liczbę całkowitą';

  @override
  String sliceFilamentSettingsRange(String min, String max) {
    return 'Od $min do $max';
  }

  @override
  String sliceFilamentSettingsRangeAbove(String min, String max) {
    return 'Powyżej $min, do $max';
  }

  @override
  String get sliceFilamentSettingsReset => 'Wyczyść';

  @override
  String sliceFilamentSettingsResetField(String setting) {
    return 'Wyczyść: $setting';
  }

  @override
  String get sliceFilamentSettingsSave => 'Zapisz';

  @override
  String get sliceFilamentSettingNozzleTemperature => 'Temperatura dyszy';

  @override
  String get sliceFilamentSettingNozzleTemperatureFirstLayer =>
      'Temperatura dyszy, pierwsza warstwa';

  @override
  String get sliceFilamentSettingFlowRatio => 'Współczynnik przepływu';

  @override
  String get sliceFilamentSettingRetractionLength => 'Długość retrakcji';

  @override
  String get sliceFilamentSettingMaxVolumetricSpeed =>
      'Maksymalna prędkość objętościowa';

  @override
  String get certProblemTitle => 'Problem z certyfikatem';

  @override
  String get certCauseWrongAddress => 'Certyfikat jest dla innego adresu';

  @override
  String get certCauseExpired => 'Certyfikat wygasł';

  @override
  String get certCauseNotYetValid => 'Certyfikat jeszcze nie obowiązuje';

  @override
  String get certCauseIncompleteChain =>
      'Serwer nie wysyła pełnego łańcucha certyfikatów';

  @override
  String get certCauseUnknownIssuer => 'Ten telefon nie ufa wystawcy';

  @override
  String certHintWrongAddress(String name, String host) {
    return 'Serwer wysłał certyfikat wystawiony dla $name. Połączono z $host. Użyj tamtej nazwy.';
  }

  @override
  String get certHintWrongAddressNoName =>
      'Certyfikat wystawiono na inną nazwę niż ta, z którą się łączysz. Użyj nazwy z certyfikatu.';

  @override
  String get certHintIncompleteChain =>
      'Serwer wysyła tylko własny certyfikat. Powinien dołączyć cały łańcuch: użyj fullchain.pem zamiast cert.pem.';

  @override
  String get certHintUnknownIssuer =>
      'Jeśli to Twój własny urząd certyfikacji, zaimportuj jego certyfikat. Publiczny urząd też może zawieść, gdy serwer pomija certyfikat pośredni.';

  @override
  String certHintExpired(String date) {
    return 'Wygasł $date. Sprawdź serwer i zegar w telefonie.';
  }

  @override
  String certHintNotYetValid(String date) {
    return 'Zacznie obowiązywać $date. Sprawdź zegar w telefonie.';
  }

  @override
  String get certHintOther =>
      'Telefon nie zdołał zweryfikować certyfikatu. Porównaj go z oczekiwanym.';

  @override
  String get certSheetSent => 'Co wysłał serwer';

  @override
  String get certIssuedTo => 'Wystawiony dla';

  @override
  String get certIssuedBy => 'Wystawca';

  @override
  String get certValid => 'Ważny';

  @override
  String get certFingerprint => 'Odcisk (SHA-256)';

  @override
  String get certCopyFingerprint => 'Kopiuj odcisk';

  @override
  String get certFingerprintCopied => 'Skopiowano odcisk';

  @override
  String get certViewNote =>
      'Obejrzenie certyfikatu nie oznacza zaufania do niego.';

  @override
  String get certUnavailable => 'Nie udało się odczytać certyfikatu z serwera.';

  @override
  String get certHintClock => 'Sprawdź serwer i zegar w telefonie.';

  @override
  String get queueSettingsWakeTitle => 'Włączaj drukarkę czekającą na stół';

  @override
  String get queueSettingsWakeDesc =>
      'Dotyczy zadania w kolejce jednej drukarki. Wyłączone: wyłączona drukarka zostaje wyłączona, dopóki stół nie zostanie potwierdzony. Włączone: zostanie włączona mimo to, np. żeby sprawdzić stół w kamerze.';

  @override
  String get archiveSettingsTitle => 'Archiwum';

  @override
  String get serverSettingsArchiveSubtitle => 'Timelapse na drukarce';

  @override
  String get archiveDeleteTimelapseTitle => 'Usuwaj timelapse z drukarki';

  @override
  String get archiveDeleteTimelapseDesc =>
      'Timelapse znika z pamięci drukarki, gdy trafi do archiwum i zgodzi się jego rozmiar. Wyłączone zostawia filmy na drukarce.';

  @override
  String get sliceOnePerPlate => 'Jeden plik na płytę';

  @override
  String get sliceOnePerPlateHint => 'Każda płyta w osobnym pliku z numerem.';

  @override
  String get sliceAllPlatesSeparateHint =>
      'Filamenty obejmują każdy slot projektu.';

  @override
  String sliceAllPlatesSeparate(int count) {
    return 'Potnij płyty do osobnych plików ($count)';
  }

  @override
  String sliceDoneFiles(int count) {
    return 'Zapisane pliki: $count';
  }

  @override
  String get queueEditAlsoPrintOn => 'Drukuj też na';

  @override
  String sliceObjectCount(int count) {
    return 'Zmiany: $count';
  }

  @override
  String get sliceObjectNoSource =>
      'W tym archiwum nie zapisano źródła przed cięciem warstwowym. Sterowanie geometrią jest niedostępne.';

  @override
  String sliceObjectFallback(int index) {
    return 'Obiekt $index';
  }

  @override
  String get sliceObjectsEmpty =>
      'W tym pliku nie znaleziono obiektów, które można obracać.';

  @override
  String sliceObjectRotationAxis(String axis) {
    return 'Obrót wokół osi $axis w stopniach';
  }

  @override
  String sliceObjectRotateMinus(String axis, int degrees) {
    return 'Obrót wokół osi $axis: −$degrees stopni';
  }

  @override
  String sliceObjectRotatePlus(String axis, int degrees) {
    return 'Obrót wokół osi $axis: +$degrees stopni';
  }

  @override
  String sliceObjectPositionAxis(String axis) {
    return 'Pozycja $axis (mm)';
  }

  @override
  String get sliceObjectReset => 'Resetuj obiekt';

  @override
  String get sliceObjectResetAll => 'Resetuj wszystkie zmiany';

  @override
  String get sliceObjectRotate => 'Obrót';

  @override
  String get sliceObjectMove => 'Przesunięcie';

  @override
  String get sliceObjectDegreesHint =>
      'Kąty są dodawane do orientacji zapisanej w pliku i stosowane w kolejności X, Y, a następnie Z.';

  @override
  String get sliceObjectOrientLocked =>
      'Automatyczna orientacja kontroluje obroty podczas generowania podglądu i cięcia. Ręczne obroty są tymczasowo ignorowane.';

  @override
  String get sliceObjectArrangeLocked =>
      'Automatyczne rozmieszczenie kontroluje położenie obiektów podczas generowania podglądu i cięcia. Ręczne przesunięcia są tymczasowo ignorowane.';

  @override
  String get sliceObjects => 'Obróć i przesuń obiekty';

  @override
  String get sliceObjectsDone => 'Gotowe';

  @override
  String get sliceModelError => 'Nie udało się wczytać modelu';

  @override
  String sliceModelHttpError(int status) {
    return 'Serwer nie wydał pliku modelu ($status).';
  }

  @override
  String get labelGroupPrinter => 'Drukarka etykiet';

  @override
  String get labelGroupSheet => 'Arkusz naklejek, zwykła drukarka';

  @override
  String get labelGroupAms => 'Uchwyt AMS';

  @override
  String get labelMoreOptions => 'Więcej opcji';

  @override
  String get labelServerPrinterSetUp => 'Skonfiguruj drukarkę serwera';

  @override
  String get inventoryLabelsDymo99012 => 'DYMO 99012 / 99013 (89 × 36 mm)';

  @override
  String get inventoryLabelsDymo11352 => 'DYMO 11352 (54 × 25 mm)';

  @override
  String get inventoryLabelsDymoHint =>
      'Jedna na stronę; drukuj przez sterownik DYMO.';

  @override
  String get labelSheetPage4x6 => '4 × 6 cali';

  @override
  String stepLower(String step) {
    return 'Obniż o $step';
  }

  @override
  String stepRaise(String step) {
    return 'Podnieś o $step';
  }

  @override
  String stepDecrease(String step) {
    return 'Zmniejsz o $step';
  }

  @override
  String stepIncrease(String step) {
    return 'Zwiększ o $step';
  }

  @override
  String get dryTempLess => 'Temperatura: obniż o 1°C';

  @override
  String get dryTempMore => 'Temperatura: podnieś o 1°C';

  @override
  String get dryTimeLess => 'Czas: skróć o godzinę';

  @override
  String get dryTimeMore => 'Czas: wydłuż o godzinę';

  @override
  String get colorNameTeal => 'Morski';

  @override
  String get colorWheelHint =>
      'Koło kolorów. Kolor możesz też wpisać jako kod HEX';

  @override
  String pickerIconName(String icon) {
    String _temp0 = intl.Intl.selectLogic(icon, {
      'droplet': 'Kropla',
      'flame': 'Płomień',
      'ruler': 'Linijka',
      'sparkles': 'Iskierki',
      'square': 'Kwadrat',
      'cable': 'Kabel',
      'wrench': 'Klucz',
      'calendar': 'Kalendarz',
      'timer': 'Minutnik',
      'cog': 'Koło zębate',
      'fan': 'Wentylator',
      'zap': 'Błyskawica',
      'wind': 'Wiatr',
      'thermometer': 'Termometr',
      'layers': 'Warstwy',
      'box': 'Pudełko',
      'target': 'Cel',
      'refreshcw': 'Odświeżanie',
      'settings': 'Ustawienia',
      'filter': 'Filtr',
      'circledot': 'Kropka w kole',
      'globe': 'Kula ziemska',
      'link': 'Łącze',
      'externallink': 'Link zewnętrzny',
      'book': 'Książka',
      'filetext': 'Dokument',
      'home': 'Dom',
      'star': 'Gwiazda',
      'heart': 'Serce',
      'bookmark': 'Zakładka',
      'shoppingcart': 'Koszyk',
      'music': 'Nuta',
      'video': 'Wideo',
      'image': 'Obraz',
      'camera': 'Aparat',
      'map': 'Mapa',
      'compass': 'Kompas',
      'coffee': 'Kawa',
      'gift': 'Prezent',
      'cloud': 'Chmura',
      'database': 'Baza danych',
      'folder': 'Folder',
      'mail': 'Koperta',
      'phone': 'Telefon',
      'user': 'Osoba',
      'users': 'Osoby',
      'server': 'Serwer',
      'terminal': 'Terminal',
      'code': 'Kod',
      'other': 'Ikona',
    });
    return '$_temp0';
  }

  @override
  String get sliceCopies => 'Kopie płyty';

  @override
  String get sliceCopiesHint =>
      'Slicer rozmieszcza je na jednym stole. Błąd, jeśli się nie zmieszczą.';

  @override
  String get sliceObjectCopiesLocked =>
      'Slicer rozmieszcza kopie, więc ręczne przesunięcia są ignorowane.';

  @override
  String get airPurifier => 'Oczyszczacz powietrza';

  @override
  String get airPurifierFan => 'Wentylator';

  @override
  String airPurifierFanRpm(String rpm) {
    return '$rpm obr./min';
  }

  @override
  String get airPurifierFilterUsed => 'Zużycie filtra';

  @override
  String get airPurifierModeMax => 'Maks.';

  @override
  String get airPurifierModeStandard => 'Standardowy';

  @override
  String get airPurifierModeSilent => 'Cichy';

  @override
  String get airPurifierModeOff => 'Wyłączony';

  @override
  String get spoolbuddyTitle => 'SpoolBuddy';

  @override
  String get serverSettingsSpoolbuddySubtitle =>
      'Waga, od której zaczyna się skanowanie';

  @override
  String get scanStartWeight => 'Skanuj od';

  @override
  String get scanStartWeightDesc => 'Lżejsze rzeczy, np. pokrywa, są pomijane.';

  @override
  String get scanStartWeightFailed => 'Nie udało się zapisać wagi';

  @override
  String get scanStartWeightLess => 'Mniejsza waga';

  @override
  String get scanStartWeightMore => 'Większa waga';

  @override
  String get spoolbuddyNone => 'Brak SpoolBuddy z tym ustawieniem';

  @override
  String get liveviewChamber => 'Komora';

  @override
  String liveviewNow(String camera) {
    return 'Podgląd: $camera';
  }

  @override
  String liveviewSwitching(String camera) {
    return 'Przełączanie na: $camera…';
  }

  @override
  String liveviewSwitched(String camera) {
    return 'Podgląd: $camera. Bambu Studio i Handy też się przełączyły.';
  }

  @override
  String get liveviewNotConfirmed =>
      'Drukarka nie potwierdziła przełączenia. Może być zajęta.';

  @override
  String liveviewChangedElsewhere(String camera) {
    return 'Podgląd przełączono gdzie indziej: $camera';
  }

  @override
  String get editPrinterDetectionCamera => 'Kamera wykrywania awarii';

  @override
  String get editPrinterDetectionCameraHelp =>
      'Wykrywanie działa, gdy ta kamera jest na podglądzie.';

  @override
  String get editPrinterDetectionAtStart => 'Włączaj ją na czas wydruku';

  @override
  String get editPrinterDetectionAtStartHelp =>
      'Bambu Studio i Handy też się przełączą.';

  @override
  String get aiDetectionPaused => 'Wykrywanie wstrzymane';

  @override
  String aiDetectionPausedWhy(String wanted, String live) {
    return 'Wykrywanie awarii patrzy przez kamerę $wanted, a na żywo jest $live.';
  }

  @override
  String aiDetectionSwitchBack(String camera) {
    return 'Przełącz na: $camera';
  }

  @override
  String aiDetectionReadLive(String camera) {
    return 'Wykrywaj przez: $camera';
  }

  @override
  String get aiDetectionReadLiveHelp => 'Podgląd się nie zmieni.';

  @override
  String get plateCheckTitle => 'Sprawdzanie płyty';

  @override
  String get plateCheckSwitch => 'Sprawdzaj przed wydrukiem';

  @override
  String get plateCheckSwitchHint =>
      'Gdy coś leży na płycie, serwer wstrzyma wydruk.';

  @override
  String get plateCheckEmpty => 'Płyta wygląda na pustą';

  @override
  String get plateCheckNotEmpty => 'Coś leży na płycie';

  @override
  String plateCheckDifference(String difference) {
    return 'Różnica: $difference';
  }

  @override
  String plateCheckConfidence(String confidence) {
    return 'Pewność: $confidence';
  }

  @override
  String get plateCheckNow => 'Sprawdź teraz';

  @override
  String get plateCheckRunning => 'Sprawdzanie płyty';

  @override
  String get plateCheckEditArea => 'Zmień obszar';

  @override
  String plateCheckPhotos(int count, int max) {
    return 'Zdjęcia pustej płyty ($count z $max)';
  }

  @override
  String get plateCheckUnnamed => 'Bez nazwy';

  @override
  String get plateCheckAddPhoto => 'Dodaj zdjęcie';

  @override
  String get plateCheckFirstTitle => 'Zrób zdjęcie pustej płyty';

  @override
  String get plateCheckFirstBody =>
      'Zdejmij z niej wszystko. Serwer porówna z tym zdjęciem płytę przed każdym wydrukiem.';

  @override
  String plateCheckNoPhotoFrom(String camera) {
    return 'Nie ma jeszcze zdjęcia z tej kamery: $camera';
  }

  @override
  String get plateCheckTakePhoto => 'Zrób zdjęcie';

  @override
  String get plateCheckPhotoSaved => 'Zapisano zdjęcie';

  @override
  String get plateCheckPhotoFailed => 'Nie udało się zapisać zdjęcia';

  @override
  String get plateCheckDeleteTitle => 'Usunąć to zdjęcie?';

  @override
  String get plateCheckDeleteBody =>
      'Serwer nie będzie już porównywał z nim płyty.';

  @override
  String get plateCheckArea => 'Obszar płyty';

  @override
  String get plateCheckAreaHint =>
      'Przeciągnij ramkę albo jej rogi tak, żeby objęła samą płytę.';

  @override
  String plateCheckAreaLeft(int percent) {
    return 'Od lewej: $percent%';
  }

  @override
  String plateCheckAreaTop(int percent) {
    return 'Od góry: $percent%';
  }

  @override
  String plateCheckAreaWidth(int percent) {
    return 'Szerokość: $percent%';
  }

  @override
  String plateCheckAreaHeight(int percent) {
    return 'Wysokość: $percent%';
  }

  @override
  String get plateCheckNotRun => 'Nie udało się sprawdzić płyty';

  @override
  String plateCheckFailedBody(String printer, String reason) {
    return '$printer drukuje dalej. Powód: $reason';
  }

  @override
  String get plateCheckNoFrame => 'brak obrazu z kamery';

  @override
  String get plateCheckBadFrame => 'nie udało się odczytać obrazu z kamery';

  @override
  String get plateCheckAnalysisFailed => 'nie udało się przeanalizować obrazu';

  @override
  String get plateCheckNoAnalysis => 'na serwerze nie ma analizy obrazu';

  @override
  String get plateCheckNoPhoto => 'brak zdjęcia pustej płyty';

  @override
  String get plateCheckNoCameraPhoto =>
      'nie ma jeszcze zdjęcia z kamery na żywo';

  @override
  String get plateCheckError => 'nieoczekiwany błąd';

  @override
  String get plateCheckListChanged =>
      'Lista zdjęć właśnie się odświeżyła. Spróbuj ponownie.';

  @override
  String widgetUntil(String time) {
    return 'do $time';
  }

  @override
  String widgetStale(String hours) {
    return 'Dane sprzed $hours h';
  }

  @override
  String widgetLastState(String state) {
    return 'Ostatnio: $state. Dotknij, aby odświeżyć.';
  }

  @override
  String get widgetSettingsTitle => 'Widget';

  @override
  String get widgetSettingsAuto => 'Ta, która drukuje';

  @override
  String get widgetSettingsPrinter => 'Drukarka';

  @override
  String get widgetSettingsSave => 'Zapisz';

  @override
  String get inventoryGroupSpools => 'Grupuj identyczne szpule';

  @override
  String get inventoryStockByColour => 'Stan wg koloru';
}
