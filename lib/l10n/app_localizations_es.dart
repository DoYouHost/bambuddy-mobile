// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get printersTitle => 'Impresoras';

  @override
  String get changeServer => 'Cambiar de servidor';

  @override
  String get sessionExpired => 'Sesión caducada — inicia sesión de nuevo';

  @override
  String get signInRequiredTitle => 'Iniciar sesión de nuevo';

  @override
  String get signInRequiredBody =>
      'El servidor rechazó tu contraseña guardada, por lo que la aplicación dejó de intentarlo — los intentos repetidos pueden bloquear la cuenta. Inicia sesión de nuevo y usa una nueva contraseña si se ha cambiado.';

  @override
  String get signInRequiredAction => 'Iniciar sesión';

  @override
  String get signInRequiredTwoFactorBody =>
      'Tu cuenta ahora solicita un segundo factor y la aplicación no puede proporcionarlo en segundo plano — por lo que dejó de iniciar sesión automáticamente. Inicia sesión de nuevo e introduce el código.';

  @override
  String get signInRequiredMissingBody =>
      'Una actualización de seguridad o una copia de seguridad restaurada invalidó la clave que cifraba tu inicio de sesión guardado. No se ha perdido nada más.';

  @override
  String get serverUnreachableStale =>
      'Servidor inaccesible — los datos pueden estar desactualizados';

  @override
  String get wsReconnecting =>
      'Sin conexión en tiempo real — actualizando cada 5 s';

  @override
  String get connLive => 'En directo';

  @override
  String get connLiveTooltip =>
      'Actualizaciones en tiempo real a través de WebSocket';

  @override
  String get connPolling => 'Sondeo';

  @override
  String get connPollingTooltip =>
      'Sin enlace en tiempo real — actualizando cada 5 s (REST)';

  @override
  String get connectFailed => 'No se pudo conectar al servidor';

  @override
  String get filePickerFailed => 'No se pudo abrir el selector de archivos';

  @override
  String get retry => 'Reintentar';

  @override
  String get back => 'Atrás';

  @override
  String get searchPrinters => 'Buscar impresoras…';

  @override
  String get noPrinters => 'No hay impresoras — añádelas en el servidor';

  @override
  String noSearchResults(String query) {
    return 'No hay resultados para “$query”';
  }

  @override
  String get noPrintersMatchFilters =>
      'Ninguna impresora coincide con los filtros actuales';

  @override
  String get dashboardFilters => 'Filtros y orden';

  @override
  String get filterStatus => 'Estado';

  @override
  String get filtersClear => 'Borrar';

  @override
  String get hideOffline => 'Ocultar desconectadas';

  @override
  String get statusAll => 'Todas';

  @override
  String get statusPrinting => 'Imprimiendo';

  @override
  String get statusIdle => 'Inactiva';

  @override
  String get statusPaused => 'En pausa';

  @override
  String get statusFinished => 'Finalizada';

  @override
  String get statusErrorFilter => 'Error';

  @override
  String get statusOfflineFilter => 'Desconectada';

  @override
  String get addPrinterTitle => 'Añadir impresora';

  @override
  String get addPrinterName => 'Nombre';

  @override
  String get addPrinterIp => 'Dirección IP';

  @override
  String get addPrinterSerial => 'Número de serie';

  @override
  String get addPrinterAccessCode => 'Código de acceso';

  @override
  String get addPrinterRevealAccessCode => 'Mostrar código de acceso';

  @override
  String get addPrinterHideAccessCode => 'Ocultar código de acceso';

  @override
  String get addPrinterModel => 'Modelo';

  @override
  String get addPrinterModelOptional => 'Opcional';

  @override
  String get addPrinterModelNone => 'Sin definir';

  @override
  String get addPrinterLocation => 'Ubicación';

  @override
  String get addPrinterLocationOptional => 'Opcional';

  @override
  String get printerLocationsManage => 'Gestionar ubicaciones';

  @override
  String get addPrinterSubmit => 'Añadir impresora';

  @override
  String get addPrinterConnectionNote =>
      'El servidor verifica la conexión antes de guardar; si la IP o el código de acceso son incorrectos, se notificará y no se creará nada.';

  @override
  String get addPrinterRequiredField => 'Obligatorio';

  @override
  String get addPrinterSuccess => 'Impresora añadida';

  @override
  String get addPrinterErrConnection =>
      'No se pudo conectar con la impresora. Comprueba la dirección IP, el número de serie y el código de acceso, y asegúrate de que el modo solo LAN esté activado.';

  @override
  String get addPrinterErrDuplicate =>
      'Ya existe una impresora con este número de serie';

  @override
  String get addPrinterErrForbidden =>
      'No tienes permiso para añadir impresoras';

  @override
  String get addPrinterErrGeneric =>
      'No se pudo añadir la impresora. Inténtalo de nuevo.';

  @override
  String get addPrinterAutoArchive =>
      'Archivar automáticamente las impresiones completadas';

  @override
  String get editPrinterTitle => 'Editar impresora';

  @override
  String get editPrinterSubmit => 'Guardar cambios';

  @override
  String get editPrinterSaved => 'Impresora guardada';

  @override
  String get editPrinterSerialLocked =>
      'El número de serie no se puede cambiar';

  @override
  String get editPrinterAccessCodeKeep =>
      'Dejar vacío para conservar el actual';

  @override
  String get editPrinterMaintenance => 'Modo mantenimiento';

  @override
  String get editPrinterMaintenanceHelp =>
      'Pausa la conexión, la cola y las notificaciones de esta impresora.';

  @override
  String editPrinterWearCost(String currency) {
    return 'Coste de desgaste por hora de impresión ($currency)';
  }

  @override
  String get editPrinterWearCostHelp =>
      'Solo se suma a las impresiones nuevas. Déjalo vacío para desactivarlo.';

  @override
  String get editPrinterWearCostInvalid =>
      'Introduce un número entre 0 y 100000';

  @override
  String get editPrinterPreflightWarning =>
      'Algunas comprobaciones de conexión fallaron. Esta impresora podría aparecer como desconectada. Revisa las comprobaciones de abajo, soluciona lo que puedas o guárdala de todos modos.';

  @override
  String get editPrinterSaveAnyway => 'Guardar de todos modos';

  @override
  String get addPrinterScanTitle => 'Buscar impresoras en la red';

  @override
  String get addPrinterSubnet => 'Subred a escanear';

  @override
  String get addPrinterScanButton => 'Escanear subred en busca de impresoras';

  @override
  String get addPrinterDiscoverNetwork => 'Detectar impresoras en la red';

  @override
  String addPrinterScanning(int scanned, int total) {
    return 'Escaneando… $scanned/$total';
  }

  @override
  String get addPrinterScanningPlain => 'Escaneando…';

  @override
  String get addPrinterScanNoResults => 'No se encontraron impresoras';

  @override
  String get addPrinterScanError => 'Error en el escaneo. Inténtalo de nuevo.';

  @override
  String get addPrinterSubnetCustomOption => 'Subred personalizada…';

  @override
  String get addPrinterSubnetCustomLabel => 'Subred personalizada (CIDR)';

  @override
  String get addPrinterSubnetDockerNote =>
      'Docker detectado. Introduce la subred de tu impresora en notación CIDR. Requiere network_mode: host en docker-compose.yml.';

  @override
  String get addPrinterSubnetCustomNote =>
      'Usa una subred personalizada si tu impresora está en una red diferente a la del servidor. Los puertos FTP (990) y MQTT (8883) deben ser accesibles a través de los límites de enrutamiento.';

  @override
  String get addPrinterDiagnostic => 'Ejecutar diagnóstico';

  @override
  String get addPrinterDiagnosticRunning => 'Ejecutando diagnóstico…';

  @override
  String get addPrinterDiagnosticError =>
      'Error en el diagnóstico. Inténtalo de nuevo.';

  @override
  String get diagOverallOk => 'Todas las comprobaciones superadas';

  @override
  String get diagOverallWarnings => 'Completado con advertencias';

  @override
  String get diagOverallProblems => 'Problemas detectados';

  @override
  String get diagCheckPortMqtt => 'Puerto MQTT (8883)';

  @override
  String get diagCheckPortFtps => 'Puerto FTPS (990)';

  @override
  String get diagCheckPortRtsps => 'Puerto de la cámara (322)';

  @override
  String get diagCheckNetworkMode => 'Modo de red';

  @override
  String get diagCheckSubnet => 'Accesibilidad de la subred';

  @override
  String get diagCheckMqttAuth => 'Credenciales MQTT';

  @override
  String get diagCheckDeveloperMode => 'Modo desarrollador / LAN';

  @override
  String get changeServerQuestion => '¿Cambiar de servidor?';

  @override
  String get changeServerWarning =>
      'Se eliminarán el perfil y las credenciales guardadas.';

  @override
  String get cancel => 'Cancelar';

  @override
  String get clear => 'Borrar';

  @override
  String get change => 'Cambiar';

  @override
  String get noActivePrints => 'No hay impresiones activas';

  @override
  String printingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count imprimiendo',
      one: '$count imprimiendo',
    );
    return '$_temp0';
  }

  @override
  String get nextAvailableLabel => 'Siguiente disponible: ';

  @override
  String get tempNozzle => 'Boquilla';

  @override
  String get tempBed => 'Cama';

  @override
  String get tempChamber => 'Cámara';

  @override
  String tempNozzleNumbered(String n) {
    return 'Boquilla $n';
  }

  @override
  String get ctrlFanPart => 'Ventilador de refrigeración de piezas';

  @override
  String get ctrlFanAux => 'Ventilador auxiliar';

  @override
  String get ctrlFanAux2 => 'Ventilador auxiliar izquierdo';

  @override
  String get ctrlFanChamber => 'Ventilador de la cámara';

  @override
  String get ctrlFanExhaust => 'Ventilador de escape';

  @override
  String get ctrlFanPartShort => 'Piezas';

  @override
  String get ctrlFanAuxShort => 'Aux';

  @override
  String get ctrlFanAux2Short => 'Aux izq.';

  @override
  String get ctrlFanChamberShort => 'Cámara';

  @override
  String get ctrlFanExhaustShort => 'Escape';

  @override
  String get ctrlFanPartLabel => 'Refrigeración de piezas';

  @override
  String get ctrlFanAuxLabel => 'Auxiliar';

  @override
  String get ctrlFanAux2Label => 'Auxiliar izquierdo';

  @override
  String get ctrlFanChamberLabel => 'Cámara';

  @override
  String get ctrlFanExhaustLabel => 'Escape';

  @override
  String get ctrlSpeed => 'Velocidad';

  @override
  String get ctrlLight => 'Luz de la cámara';

  @override
  String get ctrlAirduct => 'Conducto de aire';

  @override
  String get ctrlAirductCooling => 'Enfriamiento';

  @override
  String get ctrlAirductHeating => 'Calentamiento';

  @override
  String get ctrlAirductPrintTitle =>
      '¿Cambiar la cámara durante una impresión?';

  @override
  String get ctrlAirductPrintBody =>
      'Cambiar entre calentar y enfriar a mitad de la impresión modifica la temperatura a la que se imprime y puede arruinarla.';

  @override
  String get ctrlOff => 'Apagado';

  @override
  String get ctrlSet => 'Ajustar';

  @override
  String get ctrlActivate => 'Activar';

  @override
  String get ctrlNozzleActive => 'Activa';

  @override
  String get amsDryer => 'Secador';

  @override
  String get ctrlDry => 'Secar';

  @override
  String get ctrlDrying => 'Secando';

  @override
  String get ctrlDryNotRunning => 'Detenido';

  @override
  String get ctrlDryNotRunningHint =>
      'La impresora tiene un temporizador de secado, pero no avanza y el AMS no informa de ningún secado. El ciclo nunca empezó o se pausó, por ejemplo por el límite de potencia o la impresión en curso.';

  @override
  String get ctrlDryStart => 'Iniciar';

  @override
  String get ctrlDryFilament => 'Filamento';

  @override
  String get ctrlDryTemp => 'Temperatura';

  @override
  String get ctrlDryDuration => 'Duración';

  @override
  String ctrlDryHours(int h) {
    return '$h h';
  }

  @override
  String get ctrlDryAutoIdle => 'Secado automático cuando la humedad es alta.';

  @override
  String get ctrlDryAutoQueue => 'Secado automático entre impresiones en cola.';

  @override
  String get ctrlDryAutoWhilePrinting => 'También durante las impresiones.';

  @override
  String get ctrlDryStartWhen => 'Hora de inicio';

  @override
  String get ctrlDryStartNow => 'Ahora';

  @override
  String get ctrlDryStartAfter => 'Más tarde';

  @override
  String get ctrlDryStartAt => 'A una hora';

  @override
  String get ctrlDryPickTime => 'Elegir una hora';

  @override
  String get ctrlDrySchedule => 'Programar';

  @override
  String get ctrlDryScheduled => 'Secado programado';

  @override
  String get ctrlDryScheduleTimePast => 'Elige una hora en el futuro';

  @override
  String ctrlDryScheduledFor(String time) {
    return 'Secado a las $time';
  }

  @override
  String get ctrlDryScheduledAsap =>
      'Secado programado, esperando a la impresora';

  @override
  String get ctrlDryScheduleCancel => 'Cancelar secado programado';

  @override
  String get ctrlDryScheduleDismiss => 'Descartar';

  @override
  String ctrlDryScheduleFailed(String reason) {
    return 'El secado programado falló: $reason';
  }

  @override
  String get ctrlDryScheduleFailedUnknown => 'error desconocido';

  @override
  String get ctrlDryWaitPower => 'Conecta el adaptador de corriente del AMS';

  @override
  String get ctrlDryWaitRetract => 'Retrae el filamento en la salida del AMS';

  @override
  String get ctrlDryWaitBlocked =>
      'El AMS no puede empezar a secar en este momento';

  @override
  String get ctrlDryWaitAmsNotFound => 'Esperando a que se detecte el AMS';

  @override
  String get ctrlDryWaitOffline => 'Esperando a que la impresora se conecte';

  @override
  String get ctrlDryWaitBusy => 'Esperando a que la impresora esté libre';

  @override
  String get ctrlDryWaitAlreadyDrying =>
      'Esperando a que termine el ciclo actual';

  @override
  String get ctrlDryWaitInterrupted =>
      'Interrumpido; se reiniciará cuando la impresora esté libre';

  @override
  String get ctrlMove => 'Mover';

  @override
  String get ctrlMoveHome => 'Ir al origen';

  @override
  String get ctrlMoveHomeStarted => 'Regreso al origen iniciado';

  @override
  String get ctrlMoveStep => 'Paso';

  @override
  String get ctrlMoveZ => 'Z';

  @override
  String get ctrlMoveZUp => 'Subir';

  @override
  String get ctrlMoveZDown => 'Bajar';

  @override
  String get ctrlMoveZUnknownDirection =>
      'La dirección Z de esta impresora depende de la versión del servidor, que no se pudo confirmar, así que los movimientos en Z están desactivados aquí. Actualiza el servidor o vuelve a abrir este panel cuando esté accesible.';

  @override
  String get ctrlMoveZNoModel =>
      'Esta impresora no tiene un modelo configurado en Bambuddy, así que la aplicación no sabe si el eje Z mueve la cama o el cabezal, y los movimientos en Z están desactivados aquí. Configura el modelo de la impresora en Bambuddy para usarlos.';

  @override
  String get ctrlMoveExtrude => 'Extruir';

  @override
  String get ctrlMoveRetract => 'Retraer';

  @override
  String get ctrlMoveLength => 'Longitud';

  @override
  String ctrlMoveMm(int d) {
    return '$d mm';
  }

  @override
  String ctrlMoveAxisPlus(String axis) {
    return 'Mover $axis, sentido positivo';
  }

  @override
  String ctrlMoveAxisMinus(String axis) {
    return 'Mover $axis, sentido negativo';
  }

  @override
  String get ctrlPause => 'Pausar';

  @override
  String get ctrlResume => 'Reanudar';

  @override
  String get ctrlStop => 'Detener';

  @override
  String get ctrlStopConfirmTitle => '¿Detener la impresión?';

  @override
  String get ctrlStopConfirmBody =>
      'Esto cancela la impresión actual. No se puede reanudar.';

  @override
  String get ctrlForbidden => 'No tienes permiso para controlar esta impresora';

  @override
  String get ctrlFailed => 'No se pudo enviar el comando';

  @override
  String get skipObjectsTitle => 'Omitir objetos';

  @override
  String get skipObjectsSkip => 'Omitir';

  @override
  String get skipObjectsSkippedTag => 'Omitido';

  @override
  String skipObjectsSkippedToast(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se omitieron $count objetos',
      one: 'Se omitió “$names”',
    );
    return '$_temp0';
  }

  @override
  String skipObjectsConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Omitir $count objetos?',
      one: '¿Omitir este objeto?',
    );
    return '$_temp0';
  }

  @override
  String skipObjectsConfirmBody(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '“$names” se omitirán durante el resto de esta impresión. Esto no se puede deshacer.',
      one:
          '“$names” se omitirá durante el resto de esta impresión. Esto no se puede deshacer.',
    );
    return '$_temp0';
  }

  @override
  String skipObjectsSelectedCount(int count) {
    return '$count seleccionados';
  }

  @override
  String get skipObjectsSelectHint =>
      'Toca un objeto arriba o abajo para seleccionarlo y omitirlo';

  @override
  String get skipObjectsMatchInfo =>
      'Haz coincidir los ID con la pantalla de la impresora';

  @override
  String get skipObjectsMatchHint =>
      'La pantalla de la impresora muestra los ID de los objetos en la placa de impresión';

  @override
  String skipObjectsCounter(int skipped, int total) {
    return '$skipped/$total omitidos';
  }

  @override
  String skipObjectsActiveCount(int count) {
    return '$count activos';
  }

  @override
  String skipObjectsWaitForLayer(int layer) {
    return 'Se puede omitir a partir de la capa 2 (actualmente capa $layer)';
  }

  @override
  String get skipObjectsEmpty => 'No hay objetos imprimibles';

  @override
  String get skipObjectsEmptyHint =>
      'Los objetos se cargan cuando comienza una impresión. Recarga si hay una impresión en curso.';

  @override
  String get skipObjectsReload => 'Recargar';

  @override
  String get skipObjectsLoadFailed =>
      'No se pudieron cargar los objetos imprimibles.';

  @override
  String get speedSilent => 'Silencioso';

  @override
  String get speedStandard => 'Estándar';

  @override
  String get speedSport => 'Deportivo';

  @override
  String get speedLudicrous => 'Absurdo';

  @override
  String get smartPlugOn => 'Encendido';

  @override
  String get smartPlugOff => 'Apagado';

  @override
  String get smartPlugUnreachable => 'Inaccesible';

  @override
  String get smartPlugMonitorOnly => 'Solo monitorización';

  @override
  String get smartPlugCantPowerOff =>
      'No se puede cortar la corriente mientras la impresora está imprimiendo';

  @override
  String get smartPlugOffConfirmTitle => '¿Cortar la corriente?';

  @override
  String get smartPlugOffConfirmBody =>
      'La impresora perderá la corriente inmediatamente.';

  @override
  String get smartPlugTurnOff => 'Apagar';

  @override
  String get smartPlugOnConfirmTitle => '¿Encender?';

  @override
  String get smartPlugOnConfirmBody => 'La impresora se encenderá.';

  @override
  String get smartPlugTurnOn => 'Encender';

  @override
  String powerWatts(int watts) {
    return '$watts W';
  }

  @override
  String get totalPowerTooltip => 'Consumo total de todos los enchufes';

  @override
  String get powerBreakdownTitle => 'Consumo de energía';

  @override
  String get powerUnassignedPlugs => 'Sin impresora asignada';

  @override
  String get plugStateOn => 'Encendido';

  @override
  String get plugStateOff => 'Apagado';

  @override
  String get queueEmpty => 'La cola está vacía';

  @override
  String get queueAmsFromSlicer => 'AMS del laminador';

  @override
  String queueColorSubstitution(int slot, String got, String wanted) {
    return 'La ranura $slot imprimió en $got, el archivo pide $wanted';
  }

  @override
  String queueColorSubstitutionSlots(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ranuras',
      one: '$count ranura',
    );
    return '$_temp0';
  }

  @override
  String get queueColorSubstitutionTitle => 'Impreso en otro color';

  @override
  String get queueColorSubstitutionWhy =>
      'No había ninguna bobina del color del archivo cargada, o la ranura se eligió a mano.';

  @override
  String queueColorSubstitutionSlot(int slot) {
    return 'Ranura $slot';
  }

  @override
  String get queueColorSubstitutionPrinted => 'Impreso en';

  @override
  String get queueColorSubstitutionWanted => 'El archivo pide';

  @override
  String queueAnyOfModels(String models) {
    return 'Cualquiera de: $models';
  }

  @override
  String get queueDeleteTitle => '¿Eliminar de la cola?';

  @override
  String get queueDeleteBody =>
      'Esto eliminará el elemento de la cola de impresión.';

  @override
  String get queueDeleteConfirm => 'Eliminar';

  @override
  String get queueStart => 'Iniciar ahora';

  @override
  String get queueStartNext => 'Iniciar siguiente';

  @override
  String get queueCancel => 'Cancelar';

  @override
  String get queueStop => 'Detener impresión';

  @override
  String get queueStopTitle => '¿Detener esta impresión?';

  @override
  String get queueStopBody =>
      'La impresora dejará de imprimir y el elemento saldrá de la cola. Lo que se ha impreso hasta ahora no se puede reanudar.';

  @override
  String get queueStopConfirm => 'Detener impresión';

  @override
  String get queueRemove => 'Eliminar de la cola';

  @override
  String get queueRemoveStoppedTitle => '¿Eliminar de la cola?';

  @override
  String get queueRemoveStoppedBody =>
      'La impresora no muestra esta impresión en ejecución. Al eliminarla, se quitará el elemento de la cola.';

  @override
  String get queueStopped => 'Impresión detenida';

  @override
  String get queueRemoved => 'Eliminado de la cola';

  @override
  String get queueRemovalStatusChanged =>
      'Este elemento ya no se encuentra en el estado mostrado. Actualiza la cola e inténtalo de nuevo.';

  @override
  String queueResumeBanner(String printer, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trabajos omitidos',
      one: '1 trabajo omitido',
    );
    return '$printer: $_temp0 tras una impresión fallida';
  }

  @override
  String queueResumeModelBanner(String model, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trabajos esperan',
      one: '1 trabajo espera',
    );
    return 'Cualquier $model: $_temp0 tras una impresión fallida';
  }

  @override
  String queueResumeModelConfirmBody(String model) {
    return 'Los trabajos en espera empezarán en la próxima impresora libre del modelo $model. ¿Están listas las impresoras?';
  }

  @override
  String get queueResumeButton => 'Reanudar';

  @override
  String get queueResumeConfirmTitle => '¿Reanudar la cola tras un fallo?';

  @override
  String queueResumeConfirmBody(int count, String printer) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trabajos omitidos vuelven',
      one: '1 trabajo omitido vuelve',
    );
    return '$_temp0 a la cola de $printer. ¿Está lista la impresora?';
  }

  @override
  String queueResumed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trabajos de vuelta en la cola',
      one: '1 trabajo de vuelta en la cola',
      zero: 'Cola reanudada',
    );
    return '$_temp0';
  }

  @override
  String queueSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seleccionados',
      one: '1 seleccionado',
    );
    return '$_temp0';
  }

  @override
  String get queueSelectAll => 'Seleccionar todos los que esperan';

  @override
  String get queueBulkEdit => 'Editar selección';

  @override
  String queueBulkTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Editar $count elementos',
      one: 'Editar 1 elemento',
    );
    return '$_temp0';
  }

  @override
  String get queueBulkIntro =>
      'Solo cambia lo que elijas. Vuelve a tocar una opción para deshacerla.';

  @override
  String get queueBulkNoChange => 'Sin cambios';

  @override
  String get queueBulkUnassigned => 'Sin impresora (sin asignar)';

  @override
  String get queueBulkQueueOptions => 'Opciones de la cola';

  @override
  String get queueBulkApply => 'Aplicar cambios';

  @override
  String get queueOptUseAms => 'Usar AMS';

  @override
  String queueBulkUpdated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos actualizados',
      one: '1 elemento actualizado',
    );
    return '$_temp0';
  }

  @override
  String get queueBulkNothingUpdated => 'No cambió nada';

  @override
  String queueBulkSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count omitidos',
      one: '1 omitido',
    );
    return '$_temp0';
  }

  @override
  String get queueNoFreePrinters => 'No hay impresoras libres en este momento';

  @override
  String get queuePrintStarted => 'Impresión iniciada';

  @override
  String get queueStatusPending => 'En espera';

  @override
  String get queueStatusScheduled => 'Programada';

  @override
  String get queueStatusPrinting => 'Imprimiendo';

  @override
  String get queueStatusPaused => 'En pausa';

  @override
  String get archiveSearchHint => 'Buscar en el archivo';

  @override
  String get archiveEmpty => 'No hay impresiones archivadas';

  @override
  String get archiveNoMatches => 'Ninguna impresión coincide con los filtros';

  @override
  String get archiveFilters => 'Filtros';

  @override
  String get archiveFiltersClear => 'Borrar filtros';

  @override
  String get archiveSortLabel => 'Ordenar por';

  @override
  String get archiveSortDateDesc => 'Más recientes primero';

  @override
  String get archiveSortDateAsc => 'Más antiguas primero';

  @override
  String get archiveSortNameAsc => 'Nombre A–Z';

  @override
  String get archiveSortNameDesc => 'Nombre Z–A';

  @override
  String get archiveSortSizeDesc => 'Más grandes primero';

  @override
  String get archiveSortSizeAsc => 'Más pequeñas primero';

  @override
  String get archiveFilterFileType => 'Archivos';

  @override
  String get archiveFileTypeAll => 'Todos los archivos';

  @override
  String get archiveFileTypeGcode => 'Laminados';

  @override
  String get archiveFileTypeSource => 'Fuente';

  @override
  String get archiveFilterFlags => 'Mostrar';

  @override
  String get archiveFilterFavorites => 'Favoritos';

  @override
  String get archiveFilterHideFailed => 'Ocultar fallidas';

  @override
  String get archiveFilterHideDuplicates => 'Ocultar duplicados';

  @override
  String get archiveFilterPrinter => 'Impresora';

  @override
  String get archiveFilterMaterial => 'Material';

  @override
  String get archiveFilterColors => 'Colores';

  @override
  String get archiveColorModeAny => 'Cualquiera';

  @override
  String get archiveColorModeAll => 'Todos';

  @override
  String get archiveFavorite => 'Añadir a favoritos';

  @override
  String get archiveUnfavorite => 'Eliminar de favoritos';

  @override
  String get archiveFavoriteFailed => 'No se pudo actualizar el favorito';

  @override
  String get archiveReprint => 'Reimprimir';

  @override
  String get archiveAddToQueue => 'Añadir a la cola';

  @override
  String get archiveReprintNoQueue => 'No tiene permiso para añadir a la cola';

  @override
  String get archiveReprintNotAllowed =>
      'No tiene permiso para reimprimir esto';

  @override
  String get archiveTimelapse => 'Ver timelapse';

  @override
  String archivePhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ver fotos ($count)',
      one: 'Ver foto',
    );
    return '$_temp0';
  }

  @override
  String get archiveMediaAction => 'Grabaciones y fotos';

  @override
  String get archiveMediaOnServer => 'En el servidor';

  @override
  String archiveMediaOnPrinter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'En la impresora ($count)',
      zero: 'En la impresora',
    );
    return '$_temp0';
  }

  @override
  String get archiveMediaSearching => 'Buscando en la impresora…';

  @override
  String get archiveMediaNothingOnPrinter => 'Nada en la impresora';

  @override
  String archiveMediaPhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fotos',
      one: 'una foto',
    );
    return '$_temp0';
  }

  @override
  String get archiveMediaKindTimelapse => 'Timelapse';

  @override
  String get archiveMediaKindIpcam => 'Cámara';

  @override
  String archiveMediaDownloadSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos',
      one: 'un archivo',
      zero: 'seleccionados',
    );
    return 'Descargar $_temp0';
  }

  @override
  String get archiveMediaSaved => 'Vídeo guardado';

  @override
  String get archiveMediaNoFilePermission =>
      'Sin permiso para los archivos de la impresora';

  @override
  String get archiveMediaPrinterMissing => 'La impresora ya no está disponible';

  @override
  String get archiveMediaTimelapseUnavailable =>
      'Timelapses: sin respuesta de la impresora';

  @override
  String get archiveMediaIpcamUnavailable =>
      'Cámara: sin respuesta de la impresora';

  @override
  String archivePlate(int plate) {
    return 'Placa $plate';
  }

  @override
  String archivePlateDetail(int plate) {
    return 'Placa $plate de un archivo multiplaca';
  }

  @override
  String get archivePhotosTitle => 'Fotos';

  @override
  String get archivePhotosEmpty => 'No hay fotos de esta impresión';

  @override
  String get archivePhotoFailed => 'No se pudo cargar esta foto.';

  @override
  String get archiveFilamentUsed => 'Filamento utilizado';

  @override
  String archiveFilamentGrams(String grams) {
    return '$grams g';
  }

  @override
  String archiveFilamentActual(String grams, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$grams consumidos en $count ejecuciones',
      one: '$grams consumidos',
    );
    return '$_temp0';
  }

  @override
  String get archiveFilamentNoActual => 'Sin consumo registrado';

  @override
  String get archiveFilamentSaving => 'Guardando';

  @override
  String get archiveFilamentNone => 'No registrado';

  @override
  String get archiveFilamentLabel => 'Peso (g)';

  @override
  String get archiveFilamentNotANumber =>
      'Introduce un número o déjalo vacío para borrar el peso.';

  @override
  String archiveFilamentOutOfRange(String max) {
    return 'Un peso entre 0 y $max g.';
  }

  @override
  String get archiveFilamentSaved => 'Peso del filamento guardado';

  @override
  String get archiveFilamentUnsupported =>
      'Este servidor aún no almacena el peso del filamento introducido manualmente. Actualiza el servidor.';

  @override
  String get archiveHasTimelapse => 'Tiene un timelapse';

  @override
  String archiveHasPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tiene $count fotos',
      one: 'Tiene una foto',
    );
    return '$_temp0';
  }

  @override
  String get timelapseTitle => 'Timelapse';

  @override
  String get timelapseError => 'No se pudo reproducir este timelapse.';

  @override
  String timelapseHttpError(int status) {
    return 'El servidor no proporcionó este timelapse ($status).';
  }

  @override
  String get timelapseStalled =>
      'El servidor está enviando el vídeo, pero el reproductor nunca inició la reproducción.';

  @override
  String get timelapsePlay => 'Reproducir';

  @override
  String get timelapsePause => 'Pausar';

  @override
  String get timelapseSave => 'Guardar en la galería';

  @override
  String get timelapseShare => 'Compartir';

  @override
  String get timelapseSaved => 'Guardado en la galería';

  @override
  String get timelapseSaveFailed => 'No se pudo guardar el vídeo';

  @override
  String get timelapseSaveDenied =>
      'Bambuddy necesita permiso para escribir en la galería en esta versión de Android.';

  @override
  String get timelapseEdit => 'Editar';

  @override
  String get timelapseEditSave => 'Guardar';

  @override
  String get timelapseEditTitle => 'Editar timelapse';

  @override
  String get timelapseEditTrim => 'Recortar';

  @override
  String get timelapseEditSpeed => 'Velocidad';

  @override
  String timelapseEditOutput(String length) {
    return 'Resultado: $length';
  }

  @override
  String timelapseEditSource(String length, int width, int height) {
    return 'Original: $length a $width×$height';
  }

  @override
  String get timelapseEditSaveTitle => '¿Sobrescribir la grabación?';

  @override
  String get timelapseEditSaveMessage =>
      'El servidor recodifica el timelapse y reemplaza el original. No hay ninguna copia a la que volver.';

  @override
  String get timelapseEditProcessing =>
      'El servidor está recodificando el vídeo. En un servidor modesto esto tarda varios minutos — salir de esta pantalla no lo detiene.';

  @override
  String get timelapseEdited => 'Timelapse actualizado';

  @override
  String get gcodeViewerTitle => 'Vista previa de G-code';

  @override
  String get gcodeViewerOpen => 'Previsualizar G-code';

  @override
  String get gcodeViewerError => 'No se pudo cargar la vista previa de G-code.';

  @override
  String get gcodeViewerLoading => 'Descargando G-code…';

  @override
  String get gcodeViewerParsing => 'Leyendo la trayectoria de la herramienta…';

  @override
  String get gcodeViewerTravels => 'Movimientos de desplazamiento';

  @override
  String get gcodeViewerColorByFilament => 'Filamento';

  @override
  String get gcodeViewerColorByFeature => 'Tipo de línea';

  @override
  String get gcodeViewerColorByHeight => 'Altura';

  @override
  String get gcodeViewerColorByWidth => 'Anchura';

  @override
  String get gcodeSingleLayer => 'capa única';

  @override
  String gcodeViewerFilamentSlot(int n) {
    return 'Filamento $n';
  }

  @override
  String get gcodeViewerEmpty =>
      'No hay trayectoria de herramienta en este archivo — todavía no ha sido laminado.';

  @override
  String gcodeViewerHttpError(int status) {
    return 'El servidor no proporcionó el G-code de este archivo ($status).';
  }

  @override
  String get gcodeFeatureWall => 'Paredes';

  @override
  String get gcodeFeatureSparseInfill => 'Relleno disperso';

  @override
  String get gcodeFeatureSolidInfill => 'Relleno sólido';

  @override
  String get gcodeFeatureSkirt => 'Falda / borde';

  @override
  String get gcodeFeatureSupport => 'Soporte';

  @override
  String get gcodeFeatureGapFill => 'Relleno de huecos';

  @override
  String get gcodeFeatureBridge => 'Puente / voladizo';

  @override
  String get gcodeFeatureIroning => 'Alisado';

  @override
  String get gcodeFeaturePrimeTower => 'Torre de purga';

  @override
  String get archiveNo3mfTitle =>
      'Algunas impresiones recientes se archivaron sin sus miniaturas';

  @override
  String get archiveNo3mfBody =>
      'El laminador no dejó el archivo .gcode.3mf en la tarjeta de la impresora, por lo que Bambuddy no pudo obtener la miniatura ni los metadatos del laminador. Por lo general, “Store sent files on external storage” está desactivado en la pestaña Device del laminador.';

  @override
  String get archiveNo3mfTitleInternal =>
      'Algunas impresiones recientes se quedaron en el almacenamiento interno de la impresora';

  @override
  String get archiveNo3mfBodyInternal =>
      'Bambu Studio guardó el archivo laminado en el almacenamiento interno de la impresora en lugar de en la tarjeta, por lo que no había nada que leer por FTP. En las series H2 y en la P2S, el botón Imprimir siempre hace esto — activar el ajuste del laminador no cambia nada. Esas impresiones se siguen archivando con su nombre y duración, pero sin miniatura ni metadatos del laminador. Para tener archivos completos, inicia la impresión desde Bambuddy o usa OrcaSlicer para laminar — en ambos casos con una tarjeta o memoria USB en la impresora.';

  @override
  String get archiveNo3mfTitleNoStorage =>
      'Algunas impresiones recientes no se pudieron archivar: no hay almacenamiento en la impresora';

  @override
  String get archiveNo3mfBodyNoStorage =>
      'La impresora indica que no hay ninguna tarjeta o memoria USB en su ranura, por lo que el archivo laminado no tenía dónde guardarse y Bambuddy no pudo leer nada. Inserta una y la próxima impresión se archivará completa.';

  @override
  String get archiveNo3mfDocs => 'Ver el paso 4 de instalación';

  @override
  String get archiveNo3mfDocsWhy => 'Por qué sucede esto';

  @override
  String get archiveNo3mfDismiss => 'Descartar este aviso';

  @override
  String get archiveNotSliceable =>
      'Esta impresión no tiene archivo de origen ni modelo, por lo que no se puede volver a laminar.';

  @override
  String get archiveDelete => 'Eliminar';

  @override
  String get archiveDeleteTitle => '¿Eliminar impresión?';

  @override
  String archiveDeleteBody(String name) {
    return 'Eliminar “$name” del archivo.';
  }

  @override
  String get archiveDeletePurgeStats => 'Eliminar también de las estadísticas';

  @override
  String get archiveDeletePurgeStatsHint =>
      'De lo contrario, la impresión se mantendrá en los totales de tus estadísticas.';

  @override
  String get archiveDeleted => 'Impresión eliminada';

  @override
  String get archiveDeleteFailed => 'No se pudo eliminar la impresión';

  @override
  String get archiveSelectAll => 'Seleccionar todo';

  @override
  String archiveSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seleccionados',
      one: '1 seleccionado',
    );
    return '$_temp0';
  }

  @override
  String archiveDeleteSelectedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Eliminar $count impresiones?',
      one: '¿Eliminar 1 impresión?',
    );
    return '$_temp0';
  }

  @override
  String get archiveDeleteSelectedBody =>
      'Eliminar las impresiones seleccionadas del archivo.';

  @override
  String archiveDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impresiones eliminadas',
      one: '1 impresión eliminada',
    );
    return '$_temp0';
  }

  @override
  String archiveDeleteSomeFailed(int ok, int failed) {
    return '$ok eliminadas, $failed fallidas';
  }

  @override
  String get archivePurgeOlder => 'Purgar impresiones antiguas…';

  @override
  String get archivePurgeTitle => 'Purgar impresiones antiguas';

  @override
  String get archivePurgeOlderThan => 'Más antiguas que';

  @override
  String archivePurgeDaysOption(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days días',
      one: '1 día',
    );
    return '$_temp0';
  }

  @override
  String archivePurgePreview(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impresiones · $size',
      one: '1 impresión · $size',
    );
    return '$_temp0';
  }

  @override
  String get archivePurgeNothing => 'No hay impresiones más antiguas que esto.';

  @override
  String get archivePurgePreviewError => 'No se pudo cargar la vista previa.';

  @override
  String archivePurgeResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impresiones purgadas',
      one: '1 impresión purgada',
      zero: 'No se purgó ninguna impresión',
    );
    return '$_temp0';
  }

  @override
  String get pickPrinterTitle => 'Seleccionar una impresora';

  @override
  String get detailsShow => 'Detalles';

  @override
  String get detailsHide => 'Ocultar detalles';

  @override
  String get cameraTooltip => 'Cámara';

  @override
  String get cameraConnecting => 'Conectando con la cámara…';

  @override
  String get cameraError => 'No se pudo cargar la transmisión de la cámara';

  @override
  String get cameraDemoUnavailable =>
      'Esta impresora de demostración está desconectada, así que no hay imagen de cámara.';

  @override
  String get nozzleRack => 'Soporte de boquillas';

  @override
  String get nozzleRackMounted => 'en el cabezal';

  @override
  String nozzleRackPosition(int position, String diameter) {
    return 'Posición $position: $diameter mm';
  }

  @override
  String nozzleRackPositionEmpty(int position) {
    return 'Posición $position: vacía';
  }

  @override
  String get externalInputs => 'Entradas externas';

  @override
  String externalInputsEmpty(int count) {
    return 'Las $count entradas externas están vacías';
  }

  @override
  String get externalSpool => 'Bobina externa';

  @override
  String get traySlotEmpty => 'Vacía';

  @override
  String get traySlotUnconfigured => 'Sin configurar';

  @override
  String get amsSlotFilament => 'Filamento';

  @override
  String get amsLoad => 'Cargar';

  @override
  String get amsUnload => 'Descargar';

  @override
  String get amsRfidReread => 'Releer etiqueta RFID';

  @override
  String get amsLoadStarted => 'Cargando filamento…';

  @override
  String get amsUnloadStarted => 'Descargando filamento…';

  @override
  String get amsRfidRereadStarted => 'Releyendo la etiqueta RFID…';

  @override
  String amsFeedTitle(String slot) {
    return '¿En qué boquilla introducir $slot?';
  }

  @override
  String get amsFeedPrompt =>
      'El Filament Track Switch puede dirigir esta ranura a cualquiera de las dos boquillas, por lo que la impresora no puede determinar adónde debe ir el filamento.';

  @override
  String get amsFeedAlreadyLoaded => 'ya cargado';

  @override
  String get amsSwitchNotReady =>
      'El Filament Track Switch aún no está configurado. Asigna cada AMS a una entrada de la impresora e inténtalo de nuevo.';

  @override
  String get amsUnloadSlotNotLoaded =>
      'Ninguna boquilla se alimenta desde esta ranura';

  @override
  String amsUnloadAms3h(int slot) {
    return 'Descargando la ranura $slot. Cuando la impresora lo pida, retira a mano el filamento del AMS 3H.';
  }

  @override
  String amsLoadAms3hEmpty(int slot) {
    return 'La ranura $slot no tiene filamento. Empújalo en la entrada hasta que el AMS 3H lo recoja y vuelve a cargar.';
  }

  @override
  String dryAms3hSlots(int a, int b) {
    return 'El AMS 3H seca solo las ranuras $a y $b';
  }

  @override
  String get amsActionsWhilePrinting =>
      'No disponible mientras la impresora está imprimiendo';

  @override
  String get amsSlotConfigure => 'Configurar ranura';

  @override
  String get amsSlotConfigTitle => 'Configuración de ranura';

  @override
  String get amsSlotConfigSearch => 'Buscar preajustes';

  @override
  String get amsSlotConfigColour => 'Color';

  @override
  String get amsSlotConfigApply => 'Escribir en la impresora';

  @override
  String get amsSlotConfigStarted => 'Configurando la ranura…';

  @override
  String get amsSlotConfigNameNotSaved =>
      'Ranura configurada, pero no se pudo guardar el nombre del preajuste';

  @override
  String get amsSlotConfigEmpty =>
      'No hay ningún preajuste de filamento disponible';

  @override
  String get amsSlotConfigNoMatch =>
      'Ningún preajuste coincide con la búsqueda';

  @override
  String get amsSlotConfigCloudHint =>
      'Inicia sesión en Bambu Cloud para elegir entre tus propios preajustes.';

  @override
  String get amsSlotConfigCloudAction => 'Iniciar sesión';

  @override
  String get amsSlotConfigTierLocal => 'Importados';

  @override
  String get amsSlotConfigTierCloud => 'Bambu Cloud';

  @override
  String get amsSlotConfigTierBuiltin => 'Integrados';

  @override
  String amsSlotConfigOnlyPrinter(String model) {
    return 'Solo para $model';
  }

  @override
  String amsSlotConfigOnlyPrinterHiding(String model, int hidden) {
    return 'Solo para $model ($hidden ocultos)';
  }

  @override
  String get amsSlotConfigModelUnknown =>
      'Modelo de impresora desconocido — mostrando todos los preajustes';

  @override
  String get amsSlotConfigCurrent => 'Configurado actualmente';

  @override
  String get amsSlotConfigKProfile => 'Perfil K';

  @override
  String amsSlotConfigKProfileDefault(String value) {
    return 'Predeterminado (K $value)';
  }

  @override
  String get amsSlotConfigKProfileOther => 'Otros perfiles';

  @override
  String get amsSlotConfigKProfileNone =>
      'Esta impresora no tiene perfiles K guardados para esta boquilla';

  @override
  String get amsSlotConfigKProfileUnavailable =>
      'No se pudieron leer los perfiles K de la impresora';

  @override
  String amsSlotConfigNozzleGuess(String diameter) {
    return 'La impresora no indicó el tamaño de su boquilla — se asume $diameter mm';
  }

  @override
  String amsSlotConfigKProfileValue(String value) {
    return 'K $value';
  }

  @override
  String get amsSlotConfigColourCatalogue => 'Colores del catálogo';

  @override
  String get amsSlotReset => 'Restablecer ranura';

  @override
  String get amsSlotResetConfirmTitle => '¿Restablecer esta ranura?';

  @override
  String get amsSlotResetConfirmMessage =>
      'La impresora olvidará el filamento configurado aquí y bambuddy olvidará qué preajuste era.';

  @override
  String get amsSlotResetStarted => 'Restableciendo la ranura…';

  @override
  String get extruderLeft => 'Extrusor izquierdo';

  @override
  String get extruderRight => 'Extrusor derecho';

  @override
  String get extruderLeftShort => 'I';

  @override
  String get extruderRightShort => 'D';

  @override
  String amsHistoryTitle(String ams) {
    return 'Historial de $ams';
  }

  @override
  String get amsHistoryHumidity => 'Humedad';

  @override
  String get amsHistoryTemperature => 'Temperatura';

  @override
  String get sensorHistoryCurrent => 'Actual';

  @override
  String get sensorHistoryAverage => 'Promedio';

  @override
  String get sensorHistoryMin => 'Mín.';

  @override
  String get sensorHistoryMax => 'Máx.';

  @override
  String get sensorHistoryRange6h => '6 h';

  @override
  String get sensorHistoryRange24h => '24 h';

  @override
  String get sensorHistoryRange48h => '48 h';

  @override
  String get sensorHistoryRange7d => '7 d';

  @override
  String get amsHistoryGood => 'Buena';

  @override
  String get amsHistoryFair => 'Aceptable';

  @override
  String get sensorHistoryEmpty => 'No hay datos para este intervalo';

  @override
  String get sensorHistoryError => 'No se pudo cargar el historial';

  @override
  String get amsHistoryRecordingInfo =>
      'Se registra cada 5 minutos mientras la impresora está conectada';

  @override
  String get heaterHistoryTitle => 'Historial de temperatura';

  @override
  String get heaterHistoryReading => 'Lectura';

  @override
  String get heaterHistoryTarget => 'Objetivo';

  @override
  String get heaterHistoryRecordingInfo =>
      'Se registra cada minuto mientras la impresora está conectada';

  @override
  String get doorOpen => 'Puerta abierta';

  @override
  String get doorClosed => 'Puerta cerrada';

  @override
  String get firmwareUpToDate => 'Firmware actualizado';

  @override
  String firmwareUpdateAvailable(String version) {
    return 'Actualización de firmware disponible: $version';
  }

  @override
  String get statusUnavailable => 'estado no disponible';

  @override
  String get statusOffline => 'DESCONECTADA';

  @override
  String get online => 'conectada';

  @override
  String get offline => 'desconectada';

  @override
  String get widgetNoPrinter => 'Sin impresora';

  @override
  String get widgetStatusPrinting => 'Imprimiendo';

  @override
  String get widgetStatusPaused => 'En pausa';

  @override
  String get widgetStatusFinished => 'Finalizada';

  @override
  String get widgetStatusIdle => 'Inactiva';

  @override
  String get widgetStatusOffline => 'Desconectada';

  @override
  String get widgetStatusError => 'Error';

  @override
  String get widgetMultiTitle => 'Impresoras';

  @override
  String widgetMultiActive(int active, int total) {
    return '$active/$total activas';
  }

  @override
  String widgetMultiIdleCount(int count) {
    return '$count inactivas';
  }

  @override
  String widgetMultiOfflineCount(int count) {
    return '$count desconectadas';
  }

  @override
  String remaining(String time) {
    return '$time restante';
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
  String get connectToServer => 'Conectar al servidor';

  @override
  String get serverAddressLabel => 'Dirección del servidor bambuddy';

  @override
  String get serverAddressHint => 'p. ej. 192.168.1.10:8000';

  @override
  String get serverAddressHelper =>
      'Acceso remoto: usa HTTPS a través de un proxy inverso';

  @override
  String get testConnection => 'Probar conexión';

  @override
  String get serverRequiresAuth => 'El servidor requiere autenticación';

  @override
  String get authModeApiKey => 'Clave API (recomendado)';

  @override
  String get authModeLogin => 'Usuario y contraseña';

  @override
  String get apiKeyExplain =>
      'Una clave API no caduca y tiene permisos limitados — crea una en el servidor: Ajustes → Claves API.';

  @override
  String get apiKeyLabel => 'Clave API';

  @override
  String get saveAndConnect => 'Guardar y conectar';

  @override
  String get loginExplain =>
      'Una sesión caduca tras 24 h. Marca “Recordarme” para que la aplicación vuelva a iniciar sesión automáticamente.';

  @override
  String get usernameLabel => 'Usuario o correo electrónico';

  @override
  String get passwordLabel => 'Contraseña';

  @override
  String get rememberMe => 'Recordarme';

  @override
  String get rememberMeSubtitle =>
      'La contraseña se guarda en un almacenamiento cifrado (Android Keystore)';

  @override
  String get signInAndConnect => 'Iniciar sesión y conectar';

  @override
  String get twoFactorTitle => 'Autenticación de dos factores';

  @override
  String get twoFactorMethodTotp => 'Authenticator';

  @override
  String get twoFactorMethodEmail => 'Correo electrónico';

  @override
  String get twoFactorMethodBackup => 'Código de respaldo';

  @override
  String get twoFactorExplainTotp =>
      'Introduce el código de 6 dígitos de tu aplicación de autenticación.';

  @override
  String get twoFactorExplainEmail =>
      'Solicita al servidor que te envíe un código de 6 dígitos por correo electrónico y luego introdúcelo aquí.';

  @override
  String get twoFactorExplainEmailSent =>
      'Se ha enviado un código de 6 dígitos a la dirección de tu cuenta. Caduca en 10 minutos.';

  @override
  String get twoFactorExplainBackup =>
      'Introduce uno de los códigos de respaldo de 8 caracteres que guardaste al configurar la 2FA. Cada uno funciona una sola vez.';

  @override
  String get twoFactorCodeLabel => 'Código';

  @override
  String get twoFactorSendEmail => 'Enviarme un código por correo';

  @override
  String get twoFactorResendEmail => 'Enviar otro código';

  @override
  String get twoFactorVerify => 'Confirmar y conectar';

  @override
  String get twoFactorBack => 'Usar otra cuenta';

  @override
  String get twoFactorSessionNote =>
      'La aplicación no puede renovar una sesión con 2FA por sí misma, por lo que volverá a solicitarlo cuando esta expire. Una clave API no caduca y omite este paso.';

  @override
  String get tryDemo => 'Probar la demo';

  @override
  String customCaTrusted(String name) {
    return 'CA de confianza: $name';
  }

  @override
  String get customCaRemove => 'Quitar certificado de CA';

  @override
  String get certificateImport => 'Importar certificado';

  @override
  String get certificateInvalid =>
      'Este archivo no contiene ningún certificado';

  @override
  String get clientCertInvalid =>
      'Este archivo no contiene un certificado con su clave';

  @override
  String get customCaPickFailed => 'No se pudo abrir el archivo';

  @override
  String clientCertInUse(String name) {
    return 'Certificado de cliente: $name';
  }

  @override
  String get clientCertRemove => 'Quitar certificado de cliente';

  @override
  String get clientCertWrongPassword => 'Contraseña del certificado incorrecta';

  @override
  String get clientCertPasswordTitle => 'Contraseña del certificado';

  @override
  String get certificatesTitle => 'Certificados';

  @override
  String get customCaRemoveTitle => '¿Quitar el certificado de CA?';

  @override
  String get customCaRemoveMessage =>
      'La app dejará de confiar en los servidores que firmó.';

  @override
  String get clientCertRemoveTitle => '¿Quitar el certificado de cliente?';

  @override
  String get clientCertRemoveMessage =>
      'Un servidor que lo pida rechazará la app.';

  @override
  String get certificatesRemoveAll => 'Quitar todos los certificados';

  @override
  String get certificatesRemoveAllTitle => '¿Quitar todos los certificados?';

  @override
  String get certificatesRemoveAllMessage =>
      'La app dejará de conectar con los servidores que los necesiten.';

  @override
  String get certificateRemoveConfirm => 'Quitar';

  @override
  String get scanApiKeyTitle => 'Escanear clave API';

  @override
  String get scanApiKeyHint => 'Apunta la cámara al código QR de la clave API';

  @override
  String get cameraPermissionTitle => 'Se necesita acceso a la cámara';

  @override
  String get cameraPermissionBody =>
      'Permite el acceso a la cámara para escanear códigos QR.';

  @override
  String get scannerTorch => 'Linterna';

  @override
  String get errMissingUrl => 'Introduce la dirección del servidor';

  @override
  String get errMissingApiKey => 'Introduce la clave API';

  @override
  String get errMissingCredentials => 'Introduce el usuario y la contraseña';

  @override
  String get errRequiresServerSetup =>
      'El servidor requiere una configuración inicial — complétala en un navegador y vuelve aquí.';

  @override
  String get errServerUnreachable => 'Servidor inaccesible';

  @override
  String get errUnauthorized => 'No autorizado';

  @override
  String get errForbidden => 'No permitido — el servidor rechazó esta acción';

  @override
  String errForbiddenDetail(String reason) {
    return 'No permitido: $reason';
  }

  @override
  String get errApiKeyOwnerDisabled =>
      'La cuenta propietaria de esta clave API ha sido desactivada o eliminada — la clave seguirá siendo rechazada hasta que se restaure la cuenta.';

  @override
  String errBadResponse(int code) {
    return 'El servidor devolvió el error $code';
  }

  @override
  String get errBadCertificate =>
      'El certificado del servidor no es de confianza';

  @override
  String get errClientCertRefused =>
      'El servidor exige un certificado de cliente válido';

  @override
  String get errConnection => 'Error de conexión';

  @override
  String get errMalformedResponse => 'Respuesta del servidor mal formada';

  @override
  String get errNotBambuddy =>
      'Esta dirección no es un servidor compatible con Bambuddy — comprueba el puerto y quita la ruta que lo sigue, si la hay.';

  @override
  String get errInvalidCredentials => 'Usuario o contraseña no válidos';

  @override
  String get errTwoFactorUnsupported =>
      'La cuenta requiere 2FA — no es compatible en esta versión. Usa una clave API (Ajustes → Claves API en el servidor).';

  @override
  String get errTwoFactorCodeRejected =>
      'Código incorrecto — compruébalo e inténtalo de nuevo.';

  @override
  String get errTwoFactorChallengeExpired =>
      'El intento de inicio de sesión ha caducado — introduce tu contraseña de nuevo para obtener un código nuevo.';

  @override
  String get errTwoFactorMethodUnavailable =>
      'Ese método no está disponible en esta cuenta — elige otro.';

  @override
  String get errTwoFactorEmailUnavailable =>
      'El servidor no pudo enviar el código — no tiene el correo electrónico configurado o tu cuenta no tiene ninguna dirección. Usa otro método.';

  @override
  String get errMissingTwoFactorCode => 'Introduce el código';

  @override
  String get errApiKeyRejected =>
      'Clave API rechazada — comprueba la clave y su alcance (se requiere can_read_status)';

  @override
  String get errTooManyAttempts =>
      'Demasiados intentos — el servidor está bloqueando el inicio de sesión durante unos minutos. Espera e inténtalo de nuevo, o usa una clave API.';

  @override
  String notifOngoingBody(int percent, String eta) {
    return '$percent% · ETA $eta';
  }

  @override
  String get demoSettingsSection => 'Demo';

  @override
  String get demoPrintingCountTitle => 'Impresoras imprimiendo';

  @override
  String get demoPrintingCountDesc =>
      'Cuántas impresoras de la demo imprimen a la vez, para ver qué hacen varias con el panel y con la notificación permanente.';

  @override
  String notifOngoingMultiBody(String printer, int percent, String eta) {
    return '$printer ($percent% · ETA $eta)';
  }

  @override
  String notifOngoingMultiBodyNoEta(String printer, int percent) {
    return '$printer ($percent%)';
  }

  @override
  String get printFinishedTitle => 'Impresión finalizada';

  @override
  String printFinishedBody(String name) {
    return '$name ha terminado';
  }

  @override
  String get printFailedTitle => 'Impresión fallida';

  @override
  String printFailedBody(String name) {
    return '$name ha fallado';
  }

  @override
  String get notifStartedTitle => 'Impresión iniciada';

  @override
  String notifStartedBody(String name) {
    return '$name ha comenzado a imprimirse';
  }

  @override
  String get notifFirstLayerTitle => 'Primera capa lista';

  @override
  String notifFirstLayerBody(String name) {
    return '$name ha terminado su primera capa';
  }

  @override
  String notifMilestoneTitle(int percent) {
    return '$percent% impreso';
  }

  @override
  String notifMilestoneBody(String name, int percent) {
    return '$name está al $percent%';
  }

  @override
  String get notifPlateTitle => 'Placa no vacía';

  @override
  String notifPlateBody(String printer) {
    return '$printer necesita que se despeje la placa antes del siguiente trabajo';
  }

  @override
  String get notifOfflineTitle => 'Impresora desconectada';

  @override
  String notifOfflineBody(String printer) {
    return '$printer ha perdido la conexión';
  }

  @override
  String get notifErrorTitle => 'Error de la impresora';

  @override
  String notifErrorBody(String printer, String detail) {
    return '$printer: $detail';
  }

  @override
  String get notifLowFilamentTitle => 'Poco filamento';

  @override
  String notifLowFilamentBody(String printer, int percent) {
    return 'A $printer le queda un $percent% de filamento';
  }

  @override
  String get notifHumidityTitle => 'Humedad alta en el AMS';

  @override
  String get notifHumidityHtTitle => 'Humedad alta en el AMS-HT';

  @override
  String notifHumidityBody(String printer, int value) {
    return 'La humedad del AMS de $printer es del $value%';
  }

  @override
  String get notifBedCooledTitle => 'Cama enfriada';

  @override
  String notifBedCooledBody(String printer, int temp) {
    return 'La cama de $printer se ha enfriado a $temp°C';
  }

  @override
  String get notifSettingsTitle => 'Notificaciones';

  @override
  String get notifSettingsHint =>
      'Elige qué eventos activan una notificación. Los cambios se aplicarán la próxima vez que se inicie la supervisión en segundo plano.';

  @override
  String get notifMasterTitle => 'Notificaciones de eventos';

  @override
  String get notifMasterDesc =>
      'Desactívalo para silenciar todas las alertas. La notificación continua del progreso de impresión se mantiene.';

  @override
  String get notifEventsHeader => 'Eventos';

  @override
  String get notifExtrasHeader => 'Detalles';

  @override
  String get notifFinishPhotoTitle => 'Foto de la impresión finalizada';

  @override
  String get notifFinishPhotoDesc =>
      'Añade la foto que toma el servidor al terminar la impresión a la notificación de finalización o fallo, en cuanto esté disponible';

  @override
  String get alarmHeader => 'Alarma';

  @override
  String get alarmTitle => 'Despertarme con una alarma';

  @override
  String get alarmDesc =>
      'Suena en la pantalla de bloqueo hasta que la detengas';

  @override
  String get alarmEvtFinished => 'Impresión finalizada';

  @override
  String get alarmEvtFinishedDesc => 'Una impresión terminó correctamente';

  @override
  String get alarmEvtBlocked => 'Impresión detenida por un fallo';

  @override
  String get alarmEvtBlockedDesc =>
      'Un fallo pausó o detuvo la impresión, o la impresión falló';

  @override
  String get alarmEvtDrying => 'Secado finalizado';

  @override
  String get alarmEvtDryingDesc => 'Un ciclo de secado del AMS llegó a su fin';

  @override
  String get alarmWindowTitle => 'Solo en las horas elegidas';

  @override
  String get alarmWindowDesc => 'Fuera de este horario la alarma no suena';

  @override
  String get alarmWindowFrom => 'Desde';

  @override
  String get alarmWindowTo => 'Hasta';

  @override
  String alarmRingFor(int minutes) {
    return 'Suena durante $minutes min';
  }

  @override
  String get alarmRingForDesc => 'Después se detiene sola';

  @override
  String alarmMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get alarmStop => 'Detener';

  @override
  String get alarmTest => 'Probar alarma';

  @override
  String get alarmTestBody => 'Así suena la alarma';

  @override
  String get alarmTestFailed =>
      'La alarma no pudo sonar. Comprueba que las notificaciones estén activadas.';

  @override
  String get alarmFullScreenNeeded =>
      'Sin permiso, la alarma no cubrirá la pantalla de bloqueo';

  @override
  String get alarmFullScreenAllow => 'Permitir';

  @override
  String get alarmHoursHeader => 'Horario';

  @override
  String get alarmLengthHeader => 'Duración';

  @override
  String get alarmSettingsSubtitle =>
      'Qué la activa, en qué horario y durante cuánto tiempo';

  @override
  String get alarmExcludedLocationsHeader => 'Ubicaciones excluidas';

  @override
  String get alarmExcludedPrintersHeader => 'Impresoras excluidas';

  @override
  String get alarmExcludeLocationDesc =>
      'Ninguna impresora de aquí activa la alarma';

  @override
  String get alarmExcludePrinterDesc => 'Esta impresora nunca activa la alarma';

  @override
  String alarmExcludedWithLocation(String location) {
    return 'Excluida con la ubicación $location';
  }

  @override
  String get notifThresholdsHeader => 'Umbrales';

  @override
  String get notifEvtStarted => 'Impresión iniciada';

  @override
  String get notifEvtStartedDesc => 'Cuando comienza una impresión';

  @override
  String get notifEvtFinished => 'Impresión finalizada';

  @override
  String get notifEvtFinishedDesc =>
      'Cuando una impresión se completa con éxito';

  @override
  String get notifEvtFailed => 'Impresión fallida';

  @override
  String get notifEvtFailedDesc => 'Cuando falla una impresión';

  @override
  String get notifEvtFirstLayer => 'Primera capa lista';

  @override
  String get notifEvtFirstLayerDesc => 'Cuando finaliza la primera capa';

  @override
  String get notifEvtMilestones => 'Hitos de progreso';

  @override
  String get notifEvtMilestonesDesc => 'Al 25%, 50% y 75%';

  @override
  String get notifEvtPlate => 'Placa no vacía';

  @override
  String get notifEvtPlateDesc =>
      'Cuando se debe despejar la placa antes del siguiente trabajo';

  @override
  String get notifEvtOffline => 'Impresora desconectada';

  @override
  String get notifEvtOfflineDesc => 'Cuando una impresora pierde la conexión';

  @override
  String get notifEvtError => 'Error de la impresora (HMS)';

  @override
  String get notifEvtErrorDesc => 'Cuando la impresora notifica un error HMS';

  @override
  String get notifEvtLowFilament => 'Poco filamento';

  @override
  String get notifEvtLowFilamentDesc =>
      'Cuando el filamento restante cae por debajo del umbral';

  @override
  String get notifEvtHumidity => 'Humedad alta en el AMS';

  @override
  String get notifEvtHumidityDesc =>
      'Cuando la humedad del AMS supera el umbral';

  @override
  String get notifEvtBedCooled => 'Cama enfriada';

  @override
  String get notifEvtBedCooledDesc =>
      'Cuando la cama se enfría tras una impresión';

  @override
  String notifBedCooledThreshold(int temp) {
    return 'Cama enfriada por debajo de $temp°C';
  }

  @override
  String printPauseAtLayer(int layer) {
    return 'capa $layer';
  }

  @override
  String printPauseA11yIn(String duration, int layer) {
    return 'Próxima pausa en $duration, en la capa $layer';
  }

  @override
  String printPauseA11yLayer(int layer) {
    return 'Próxima pausa en la capa $layer';
  }

  @override
  String get serverSettingsPauseWarningSubtitle =>
      'Cuánto antes de una pausa avisar';

  @override
  String get pauseWarningTitle => 'Aviso de pausa';

  @override
  String pauseWarningLabel(String duration) {
    return 'Avisar $duration antes de una pausa';
  }

  @override
  String get pauseWarningDesc =>
      'Es un ajuste del servidor: también fija cuándo avisa el propio servidor y vale para todos los dispositivos.';

  @override
  String get notifEvtPauseUpcoming => 'Pausa próxima';

  @override
  String get notifEvtPauseUpcomingDesc =>
      'Avisa antes de una pausa que el slicer puso en la impresión';

  @override
  String get notifPauseUpcomingTitle => 'Pausa próxima';

  @override
  String notifPauseUpcomingBody(String name, int minutes, int layer) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutos',
      one: '$minutes minuto',
      zero: 'menos de un minuto',
    );
    return '$name: pausa en $_temp0, en la capa $layer';
  }

  @override
  String notifHumidityThreshold(int value) {
    return 'Humedad del AMS por encima del $value%';
  }

  @override
  String notifLowFilamentThreshold(int percent) {
    return 'Poco filamento por debajo del $percent%';
  }

  @override
  String get notifEventsMenu => 'Eventos de notificación';

  @override
  String get hmsViewInWiki => 'Abrir en la wiki de Bambu';

  @override
  String hmsErrorsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count errores',
      one: '1 error',
    );
    return '$_temp0';
  }

  @override
  String get hmsDismissAll => 'Descartar todo';

  @override
  String get hmsDismissed => 'Errores borrados en la impresora';

  @override
  String hmsStillReported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'La impresora sigue notificando $count errores',
      one: 'La impresora sigue notificando 1 error',
    );
    return '$_temp0';
  }

  @override
  String get hmsActionSent => 'Enviado a la impresora';

  @override
  String get hmsActionNotAcknowledged =>
      'La impresora no confirmó la acción — comprueba su pantalla';

  @override
  String get hmsStopConfirmTitle => '¿Detener la impresión?';

  @override
  String hmsStopConfirmBody(String printer) {
    return '$printer cancelará el trabajo de impresión. Esto no se puede deshacer.';
  }

  @override
  String get hmsStopConfirmAction => 'Detener impresión';

  @override
  String get hmsActionResume => 'Reanudar';

  @override
  String get hmsActionResumeDefects => 'Reanudar de todos modos';

  @override
  String get hmsActionResumeSolved => 'Solucionado, reanudar';

  @override
  String get hmsActionProblemSolvedResume => 'Solucionado, reanudar';

  @override
  String get hmsActionFilamentLoadedResume => 'Cargado, reanudar';

  @override
  String get hmsActionProceed => 'Continuar';

  @override
  String get hmsActionStopPrinting => 'Detener';

  @override
  String get hmsActionIgnoreResume => 'Ignorar y reanudar';

  @override
  String get hmsActionIgnoreNoReminder => 'Ignorar siempre';

  @override
  String get hmsActionDontRemind => 'No recordar';

  @override
  String get hmsActionNoReminder => 'Descartar';

  @override
  String get hmsActionFilamentExtruded => 'Extruido';

  @override
  String get hmsActionRetryFilamentExtruded => 'Aún no, reintentar';

  @override
  String get hmsActionContinue => 'Listo, continuar';

  @override
  String get hmsActionRetrySolved => 'Solucionado, reintentar';

  @override
  String get hmsActionDone => 'Listo';

  @override
  String get hmsActionRetry => 'Reintentar';

  @override
  String get hmsActionResumePlain => 'Reanudar';

  @override
  String get hmsActionConfirm => 'Confirmar';

  @override
  String get hmsActionAbort => 'Abortar';

  @override
  String get hmsActionOk => 'Aceptar';

  @override
  String get hmsActionRecheck => 'Volver a comprobar';

  @override
  String get hmsActionTurnOffFireAlarm => 'Apagar alarma';

  @override
  String get hmsActionStopDrying => 'Detener secado';

  @override
  String get hmsActionDisablePurification => 'Desactivar purificación';

  @override
  String get batteryOptTitle => 'Notificaciones fiables en segundo plano';

  @override
  String get batteryOptBody =>
      'Para que las notificaciones de impresión sigan funcionando cuando la aplicación esté en segundo plano, permite que Bambuddy se ejecute sin restricciones de batería. En teléfonos Samsung esto es imprescindible.';

  @override
  String get batteryOptAllow => 'Abrir ajustes';

  @override
  String get batteryOptLater => 'Más tarde';

  @override
  String get batteryOptMenu => 'Notificaciones en segundo plano';

  @override
  String get notificationsReady => 'Las notificaciones están configuradas';

  @override
  String get notificationsBlocked =>
      'Las notificaciones están desactivadas — actívalas en los ajustes del sistema';

  @override
  String get bgServiceTitle => 'Bambuddy';

  @override
  String get bgServiceText => 'Supervisando impresoras';

  @override
  String get wearOngoingChannel => 'Progreso de impresión';

  @override
  String get bgMonitoringToggle => 'Supervisión en segundo plano';

  @override
  String get bgMonitoringSubtitle =>
      'Sigue supervisando las impresiones mientras la aplicación está cerrada. Muestra una notificación persistente.';

  @override
  String get bgMonitoringOn => 'Supervisión en segundo plano activada';

  @override
  String get bgMonitoringOff => 'Supervisión en segundo plano desactivada';

  @override
  String get navDashboard => 'Impresoras';

  @override
  String get navQueue => 'Cola';

  @override
  String get navArchive => 'Archivo';

  @override
  String get navMaintenance => 'Mantenimiento';

  @override
  String get navFilaments => 'Filamentos';

  @override
  String get inventoryEmpty => 'No hay bobinas en el inventario';

  @override
  String get inventoryNoMatches => 'Ningún filamento coincide con tu búsqueda';

  @override
  String get inventorySearchHint => 'Buscar ID, material, marca, color…';

  @override
  String get inventoryLowStock => 'Bajo';

  @override
  String get inventoryFilters => 'Filtros';

  @override
  String get inventoryFilterStatus => 'Estado';

  @override
  String get inventoryStatusActive => 'Activas';

  @override
  String get inventoryStatusArchived => 'Archivadas';

  @override
  String get inventoryFilterStock => 'Stock';

  @override
  String get inventoryStockAll => 'Todos';

  @override
  String get inventoryStockLow => 'Stock bajo';

  @override
  String get inventoryFilterMaterial => 'Material';

  @override
  String get inventoryFilterBrand => 'Marca';

  @override
  String get inventoryFiltersClear => 'Borrar todo';

  @override
  String get inventorySortLabel => 'Ordenar por';

  @override
  String get inventorySortStandard => 'Predeterminado';

  @override
  String get inventorySortUsage => 'Uso';

  @override
  String get inventorySortAdded => 'Fecha de alta';

  @override
  String get inventorySortPrice => 'Precio/kg';

  @override
  String get inventorySortId => 'ID';

  @override
  String inventorySpoolCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobinas',
      one: 'bobina',
    );
    return '$count $_temp0';
  }

  @override
  String inventoryRemaining(String grams) {
    return '$grams g restantes';
  }

  @override
  String inventoryTotalConsumed(String weight) {
    return '$weight consumidos';
  }

  @override
  String inventoryOfTotal(int total) {
    return 'de $total g';
  }

  @override
  String get inventoryLocation => 'Ubicación';

  @override
  String get inventoryNozzleTemp => 'Temp. de boquilla';

  @override
  String get inventoryNote => 'Nota';

  @override
  String get inventoryTag => 'Etiqueta';

  @override
  String get inventoryUsageHistory => 'Historial de uso';

  @override
  String get inventoryUsageEmpty => 'Aún no hay uso registrado';

  @override
  String inventoryUsageWeight(String grams) {
    return '$grams g';
  }

  @override
  String get inventoryKProfiles => 'Calibración (K)';

  @override
  String inventoryKProfileLine(String nozzle, String k) {
    return '$nozzle mm · K $k';
  }

  @override
  String get inventoryAddSpool => 'Añadir bobina';

  @override
  String inventoryAddSpools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobinas',
      one: 'bobina',
    );
    return 'Añadir $count $_temp0';
  }

  @override
  String get inventoryNewSpool => 'Nueva bobina';

  @override
  String get inventoryEditSpool => 'Editar bobina';

  @override
  String get inventorySave => 'Guardar';

  @override
  String get inventoryQuantityHint => 'Crear varias bobinas idénticas a la vez';

  @override
  String get inventoryEdit => 'Editar';

  @override
  String get inventoryDuplicate => 'Duplicar';

  @override
  String get inventoryDelete => 'Eliminar';

  @override
  String get inventoryArchive => 'Archivar';

  @override
  String get inventoryRestore => 'Restaurar';

  @override
  String get inventoryResetUsage => 'Restablecer uso';

  @override
  String get inventoryFieldSlicerPreset => 'Preajuste del laminador';

  @override
  String get inventorySlicerPresetHint =>
      'Preajuste de impresión con el que se añade esta bobina';

  @override
  String get inventorySlicerPresetNone => 'Sin preajuste';

  @override
  String get inventorySlicerPresetSearch => 'Buscar preajustes…';

  @override
  String get inventorySlicerPresetUnavailable =>
      'No hay ningún preajuste del laminador disponible. Habilita el laminado en el servidor (y conecta Bambu Cloud para obtener preajustes de la nube).';

  @override
  String get inventorySectionPrinterPresets =>
      'Preajustes por modelo de impresora';

  @override
  String get inventoryPrinterPresetsHint =>
      'La opción elegida aquí tiene prioridad sobre el preajuste de la bobina.';

  @override
  String get inventoryPrinterPresetDefault => 'Igual que en la bobina';

  @override
  String inventoryPrinterPresetNozzle(String model, String diameter) {
    return '$model · boquilla de $diameter';
  }

  @override
  String get inventoryPrinterPresetsLoadFailed =>
      'No se pudieron leer — al guardar no se modificarán.';

  @override
  String inventoryProfileDefaultPrefilled(String product) {
    return 'Rellenado con lo predeterminado de $product';
  }

  @override
  String get inventoryProfileDefaultUse => 'Usar como predeterminado';

  @override
  String inventoryProfileDefaultFor(String product) {
    return 'para $product';
  }

  @override
  String get inventoryProfileDefaultNeedsMaterial =>
      'Indica primero el material';

  @override
  String get inventoryProfileDefaultScope => 'Se aplica a';

  @override
  String get inventoryProfileDefaultAllColors => 'Todos los colores';

  @override
  String inventoryProfileDefaultColorOnly(String color) {
    return 'Solo $color';
  }

  @override
  String get inventoryProfileDefaultSaveFailed =>
      'Bobina guardada, pero no sus valores predeterminados.';

  @override
  String get serverSettingsProfileDefaultsSubtitle =>
      'Con qué empiezan las bobinas nuevas';

  @override
  String get profileDefaultsTitle => 'Valores predeterminados de perfil';

  @override
  String get profileDefaultsDescription =>
      'Guarda uno con «Usar como predeterminado» en el formulario de la bobina. Aplicar solo rellena lo que a las bobinas les falta.';

  @override
  String get profileDefaultsEmpty =>
      'Aún no hay valores predeterminados guardados';

  @override
  String get profileDefaultsApply => 'Aplicar a las bobinas';

  @override
  String profileDefaultsApplied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bobinas completadas',
      one: '$count bobina completada',
      zero: 'Ninguna bobina lo necesitaba',
    );
    return '$_temp0';
  }

  @override
  String get profileDefaultsDeleteTitle =>
      '¿Eliminar este valor predeterminado?';

  @override
  String profileDefaultsDeleteBody(String product) {
    return '$product: las bobinas nuevas dejarán de empezar con él. Las que ya lo recibieron lo conservan.';
  }

  @override
  String profileDefaultsModelPresets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count preajustes por modelo',
      one: '$count preajuste por modelo',
    );
    return '$_temp0';
  }

  @override
  String profileDefaultsKProfiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count perfiles K',
      one: '$count perfil K',
    );
    return '$_temp0';
  }

  @override
  String get inventoryFieldMaterial => 'Material';

  @override
  String get inventoryFieldBrand => 'Marca';

  @override
  String get inventoryFieldSubtype => 'Variante';

  @override
  String get inventoryFieldColorName => 'Nombre del color';

  @override
  String get inventoryFieldColorHex => 'Color (hex)';

  @override
  String get inventoryFieldLabelWeight => 'Peso de la bobina (g)';

  @override
  String get inventoryFieldCostPerKg => 'Coste por kg';

  @override
  String get inventoryFieldLowStock => 'Umbral de stock bajo (%)';

  @override
  String get inventoryFieldLocation => 'Ubicación de almacenamiento';

  @override
  String get inventoryFieldNote => 'Nota';

  @override
  String get inventoryFieldRequired => 'Obligatorio';

  @override
  String get inventoryFieldInvalidNumber => 'Introduce un número';

  @override
  String inventoryFieldRange(int min, int max) {
    return 'Introduce un valor de $min a $max';
  }

  @override
  String get inventoryFieldNegative => 'Introduce un valor de 0 o más';

  @override
  String get inventorySectionFilament => 'Filamento';

  @override
  String get inventorySectionColor => 'Color';

  @override
  String get inventorySectionAdditional => 'Adicional';

  @override
  String get inventoryFieldEmptySpoolWeight => 'Peso de la bobina vacía (g)';

  @override
  String get inventoryCoreWeightSelect => 'Seleccionar…';

  @override
  String get inventoryCoreWeightSearch => 'Buscar bobinas…';

  @override
  String get inventoryFieldRemainingWeight => 'Peso restante (g)';

  @override
  String get inventoryFieldMeasuredWeight => 'Peso medido (g)';

  @override
  String get inventoryFieldCategory => 'Categoría';

  @override
  String get inventoryFieldMaterialNumber => 'Número de material';

  @override
  String get inventoryMaterialNumberHint =>
      'Común a todas las bobinas de un producto.';

  @override
  String get inventorySpoolmanCannotClear =>
      'Spoolman no permite quitar este valor. Cámbialo por otro.';

  @override
  String get inventoryFieldExtraColors => 'Colores adicionales';

  @override
  String get inventoryExtraColorsHint => '2–8 valores hex, separados por comas';

  @override
  String get inventoryFieldEffect => 'Efecto';

  @override
  String get inventoryEffectNone => 'Ninguno';

  @override
  String get inventoryColorCatalog => 'Catálogo de colores';

  @override
  String get inventoryColorSearchHint => 'Buscar colores…';

  @override
  String get inventoryColorPickTitle => 'Elegir un color';

  @override
  String get inventoryColorSelect => 'Seleccionar';

  @override
  String get inventoryColorNone => 'Sin color';

  @override
  String get inventoryLowStockHint =>
      'Dejar en blanco para usar el umbral global';

  @override
  String inventoryRemainingOfLabel(int total) {
    return 'de $total g';
  }

  @override
  String get inventoryDeleteTitle => '¿Eliminar bobina?';

  @override
  String inventoryDeleteConfirm(String name) {
    return '¿Eliminar $name permanentemente? Esto no se puede deshacer.';
  }

  @override
  String get inventoryResetUsageConfirm =>
      '¿Restablecer el contador de filamento consumido a cero? Las futuras impresiones contarán de nuevo desde cero — el peso restante no se modificará.';

  @override
  String get inventorySpoolCreated => 'Bobina añadida';

  @override
  String inventorySpoolsCreated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobinas añadidas',
      one: 'bobina añadida',
    );
    return '$count $_temp0';
  }

  @override
  String get inventorySpoolUpdated => 'Bobina actualizada';

  @override
  String get inventorySpoolDeleted => 'Bobina eliminada';

  @override
  String get inventorySpoolArchived => 'Bobina archivada';

  @override
  String get inventorySpoolRestored => 'Bobina restaurada';

  @override
  String get inventoryUsageReset => 'Contador restablecido';

  @override
  String get inventoryUnassign => 'Desasignar';

  @override
  String get inventoryAssign => 'Asignar a ranura';

  @override
  String get inventoryAssignPrinter => 'Impresora';

  @override
  String get inventoryAssignNoPrinters => 'No hay impresoras disponibles';

  @override
  String get inventorySlotAms => 'Ranura AMS';

  @override
  String get inventoryAssignUnit => 'Unidad AMS';

  @override
  String get inventoryAssignSlot => 'Ranura';

  @override
  String get inventoryAssignInput => 'Entrada';

  @override
  String get inventoryAssignExtruder => 'Extrusor';

  @override
  String get inventoryAssignExternalHint =>
      'Asigna al soporte de bobina externo';

  @override
  String get inventoryAssignConfirm => 'Asignar';

  @override
  String get inventoryAssignTitle => 'Asignar bobina';

  @override
  String get inventoryAssignCurrent => 'Actualmente en esta ranura';

  @override
  String get inventoryAssignPick => 'Selecciona una bobina';

  @override
  String get inventoryTagBound =>
      'La bobina de esta ranura tiene etiqueta RFID, así que se vincula por la etiqueta y no se asigna aquí.';

  @override
  String get inventoryReassignTitle => '¿Mover bobina?';

  @override
  String inventoryReassignMessage(String slot) {
    return 'Esta bobina está actualmente en $slot. Se retirará de allí y se asignará a esta ranura.';
  }

  @override
  String get inventoryReassignAction => 'Mover';

  @override
  String get inventorySpoolAssigned => 'Bobina asignada';

  @override
  String get inventorySpoolUnassigned => 'Bobina desasignada';

  @override
  String get inventoryFromSlot => 'Añadir al inventario';

  @override
  String get inventoryFromSlotHint =>
      'Registra la bobina con etiqueta RFID que la impresora notifica en esta ranura';

  @override
  String get inventoryFromSlotDone => 'Bobina añadida y asignada a la ranura';

  @override
  String get inventoryFromSlotNoTag =>
      'La impresora ya no notifica una bobina con etiqueta RFID en esta ranura';

  @override
  String get inventoryFromSlotOffline =>
      'La impresora no está conectada, por lo que no puede indicar qué hay en la ranura';

  @override
  String get inventoryFromSlotUnsupported =>
      'Esta versión del servidor no puede añadir una bobina directamente desde una ranura';

  @override
  String get inventoryScanSpool => 'Escanear QR';

  @override
  String get inventoryScanTitle => 'Escanear QR de bobina';

  @override
  String get inventoryScanHint =>
      'Apunta con la cámara al código QR de la bobina';

  @override
  String inventoryScanNotFound(int id) {
    return 'Bobina #$id no encontrada';
  }

  @override
  String inventorySelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seleccionadas',
      one: '$count seleccionada',
    );
    return '$_temp0';
  }

  @override
  String get inventorySelectAll => 'Seleccionar todo';

  @override
  String inventoryBulkArchiveTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobinas',
      one: 'bobina',
    );
    return '¿Archivar $count $_temp0?';
  }

  @override
  String get inventoryBulkArchiveBody =>
      'Se ocultarán de la lista activa. Podrás restaurarlas más tarde.';

  @override
  String inventoryBulkRestoreTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobinas',
      one: 'bobina',
    );
    return '¿Restaurar $count $_temp0?';
  }

  @override
  String get inventoryBulkRestoreBody => 'Volverán a la lista activa.';

  @override
  String inventoryBulkDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobinas',
      one: 'bobina',
    );
    return '¿Eliminar $count $_temp0?';
  }

  @override
  String get inventoryBulkDeleteBody =>
      'Esto las eliminará permanentemente y no se puede deshacer.';

  @override
  String inventoryBulkResetTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobinas',
      one: 'bobina',
    );
    return '¿Restablecer el uso de $count $_temp0?';
  }

  @override
  String get inventoryBulkResetBody =>
      'Sus contadores de filamento consumido volverán a cero. Los pesos restantes no cambiarán.';

  @override
  String inventoryBulkDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobinas actualizadas',
      one: 'bobina actualizada',
    );
    return '$count $_temp0';
  }

  @override
  String inventoryBulkPartial(int ok, int failed) {
    return '$ok completadas, $failed fallidas';
  }

  @override
  String inventoryBulkSkipped(int ok, int skipped) {
    return '$ok completadas, $skipped ya estaban ahí';
  }

  @override
  String inventoryBulkPartialSkipped(int ok, int skipped, int failed) {
    return '$ok completadas, $skipped ya estaban ahí, $failed fallidas';
  }

  @override
  String get inventoryBulkEdit => 'Editar campos';

  @override
  String inventoryBulkEditTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobinas',
      one: 'bobina',
    );
    return 'Editar $count $_temp0';
  }

  @override
  String get inventoryBulkEditHint =>
      'Solo cambiarán los campos que rellenes. Deja el resto en blanco.';

  @override
  String get inventoryBulkEditUnchanged => 'Sin cambios';

  @override
  String inventoryBulkEditApply(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobinas',
      one: 'bobina',
    );
    return 'Aplicar a $count $_temp0';
  }

  @override
  String inventoryBulkEditConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobinas',
      one: 'bobina',
    );
    return '¿Modificar $count $_temp0?';
  }

  @override
  String inventoryBulkEditConfirmBody(int fields) {
    String _temp0 = intl.Intl.pluralLogic(
      fields,
      locale: localeName,
      other: 'Se sobrescribirán $fields campos',
      one: 'Se sobrescribirá $fields campo',
    );
    return '$_temp0 en cada bobina seleccionada.';
  }

  @override
  String get inventoryBulkEditUnsupported =>
      'Este servidor es demasiado antiguo para la edición masiva. Actualiza el servidor o edita las bobinas una a una.';

  @override
  String get inventoryBulkEditConfirmSuppliers =>
      'Los proveedores se añadirán a cada bobina seleccionada.';

  @override
  String get inventoryApply => 'Aplicar';

  @override
  String get inventoryLabelsTitle => 'Imprimir etiquetas de bobina';

  @override
  String get inventoryLabelsPrint => 'Imprimir etiquetas';

  @override
  String get inventoryLabelsPrintAll => 'Imprimir etiquetas para todas';

  @override
  String get inventoryClimateTitle => 'Condiciones de almacenamiento';

  @override
  String get inventoryClimateTitleAlerting =>
      'Condiciones de almacenamiento: fuera del rango de alerta';

  @override
  String get inventoryClimateSource =>
      'El servidor lee estos datos de Home Assistant. Los sensores se vinculan a una ubicación en la interfaz web de Bambuddy.';

  @override
  String get inventoryClimateNoReading => 'sin lectura';

  @override
  String inventoryClimateReading(String name, String value) {
    return '$name: $value';
  }

  @override
  String inventoryClimateReadingAlerting(String name, String value) {
    return '$name: $value, fuera del rango de alerta';
  }

  @override
  String inventoryClimateReadingStale(String name, String value) {
    return '$name: $value, sensor inaccesible';
  }

  @override
  String get inventoryLabelsSearchHint => 'Buscar por nombre, marca o #ID';

  @override
  String get inventoryLabelsPickSpools =>
      'Elige para qué bobinas imprimir etiquetas:';

  @override
  String get inventoryLabelsMaterial => 'Material:';

  @override
  String get inventoryLabelsAllMaterials => 'Todos';

  @override
  String get inventoryLabelsSort => 'Ordenar:';

  @override
  String get inventoryLabelsSortById => 'Por ID';

  @override
  String get inventoryLabelsSortByColor => 'Por color';

  @override
  String get inventoryLabelsSelectVisible => 'Seleccionar visibles';

  @override
  String get inventoryLabelsDeselectVisible => 'Deseleccionar visibles';

  @override
  String get inventoryLabelsClearAll => 'Deseleccionar todo';

  @override
  String get inventoryLabelsNoMatches =>
      'Ninguna bobina coincide con la búsqueda o el filtro actual.';

  @override
  String get inventoryLabelsMonochrome =>
      'Monocromo (impresora en blanco y negro)';

  @override
  String get inventoryLabelsMonochromeHint =>
      'Omite la muestra de color y ensancha el texto';

  @override
  String get inventoryLabelsShare => 'Compartir PDF en lugar de imprimir';

  @override
  String get inventoryLabelsPickTemplate => '¿En qué vas a imprimir?';

  @override
  String inventoryLabelsTooMany(int max) {
    return 'Elige como máximo $max bobinas por impresión';
  }

  @override
  String get inventoryLabelsFailed => 'No se pudieron generar las etiquetas';

  @override
  String get inventoryLabelsAmsSmall => 'Soporte AMS — pequeño (74 × 33 mm)';

  @override
  String get inventoryLabelsAmsSmallHint =>
      'Una por página; coincide con la etiqueta imprimible del modelo 752566 de MakerWorld.';

  @override
  String get inventoryLabelsAmsLarge => 'Soporte AMS — grande (75 × 55 mm)';

  @override
  String get inventoryLabelsAmsLargeHint =>
      'Una por página; se adapta a la variante con inserto de cartulina del mismo soporte.';

  @override
  String get inventoryLabelsBox40 => 'Etiqueta para caja (40 × 30 mm)';

  @override
  String get inventoryLabelsBox40Hint =>
      'Una por página; tamaño común de rollo DK/Brother, apto para bolsas y cajas.';

  @override
  String get inventoryLabelsBox62 => 'Etiqueta para caja (62 × 29 mm)';

  @override
  String get inventoryLabelsBox62Hint =>
      'Una por página; adaptada a etiquetas pequeñas Brother PT/QL y Dymo.';

  @override
  String get inventoryLabelsAveryL7160 =>
      'Avery L7160 — hoja A4 (38,1 × 63,5 mm × 21)';

  @override
  String get inventoryLabelsAveryL7160Hint =>
      'Formato de hoja de la UE; 21 etiquetas por página A4.';

  @override
  String get inventoryLabelsAvery5160 =>
      'Avery 5160 — hoja US Letter (25,4 × 66,7 mm × 30)';

  @override
  String get inventoryLabelsAvery5160Hint =>
      'Formato de hoja de EE. UU.; 30 etiquetas por página Letter.';

  @override
  String get inventoryLabelsStartTitle => 'Primera etiqueta libre';

  @override
  String get inventoryLabelsStartHint =>
      'Toca la posición donde debe imprimirse la primera etiqueta: las anteriores quedarán en blanco para poder aprovechar una hoja ya empezada en lugar de comenzar otra.';

  @override
  String inventoryLabelsStartSlot(int position) {
    return 'Posición $position';
  }

  @override
  String get labelSheetCustom => 'Hoja personalizada';

  @override
  String get labelSheetCustomHint =>
      'Tu propia página, tamaño de etiqueta y cuadrícula';

  @override
  String get labelSheetSavedTitle => 'Plantillas guardadas';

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
      other: '$count etiquetas',
      one: '$count etiqueta',
    );
    return '$page · $width × $height mm · $_temp0 ($columns × $rows)';
  }

  @override
  String get labelSheetPageA4 => 'A4';

  @override
  String get labelSheetPageLetter => 'Letter';

  @override
  String get labelSheetPage => 'Página';

  @override
  String get labelSheetLabelWidth => 'Ancho de la etiqueta, mm';

  @override
  String get labelSheetLabelHeight => 'Alto de la etiqueta, mm';

  @override
  String get labelSheetColumns => 'Columnas';

  @override
  String get labelSheetRows => 'Filas';

  @override
  String get labelSheetTopMargin => 'Margen superior, mm';

  @override
  String get labelSheetLeftMargin => 'Margen izquierdo, mm';

  @override
  String get labelSheetColumnGap => 'Espacio entre columnas, mm';

  @override
  String get labelSheetRowGap => 'Espacio entre filas, mm';

  @override
  String get labelSheetIncomplete => 'Escribe un número en cada campo.';

  @override
  String labelSheetTooSmall(int minWidth, int minHeight) {
    return 'Las etiquetas deben medir al menos $minWidth mm de ancho y $minHeight mm de alto.';
  }

  @override
  String labelSheetTooLong(int max) {
    return 'Los tamaños, márgenes y espacios pueden ser de $max mm como máximo.';
  }

  @override
  String labelSheetColumnsRange(int max) {
    return 'Las columnas deben ser un número entero de 1 a $max.';
  }

  @override
  String labelSheetRowsRange(int max) {
    return 'Las filas deben ser un número entero de 1 a $max.';
  }

  @override
  String get labelSheetNegative =>
      'Los márgenes y espacios no pueden ser negativos.';

  @override
  String labelSheetTooWide(String size, String page) {
    return 'Las etiquetas miden $size mm de ancho con el margen izquierdo, pero la página mide $page mm.';
  }

  @override
  String labelSheetTooTall(String size, String page) {
    return 'Las etiquetas miden $size mm de alto con el margen superior, pero la página mide $page mm.';
  }

  @override
  String get labelSheetUse => 'Usar esta hoja';

  @override
  String get labelSheetName => 'Nombre de la plantilla';

  @override
  String get labelSheetNameTaken => 'Ya existe una plantilla con este nombre.';

  @override
  String get labelSheetSaveAs => 'Guardar como plantilla';

  @override
  String get labelSheetSaveChanges => 'Guardar cambios';

  @override
  String get labelSheetDelete => 'Eliminar plantilla';

  @override
  String labelSheetSaved(String name) {
    return 'Plantilla “$name” guardada';
  }

  @override
  String labelSheetDeleted(String name) {
    return 'Plantilla “$name” eliminada';
  }

  @override
  String labelSheetDeleteTitle(String name) {
    return '¿Eliminar “$name”?';
  }

  @override
  String get labelSheetDeleteBody => 'Las etiquetas ya impresas no cambian.';

  @override
  String get labelSheetEdit => 'Editar plantilla';

  @override
  String get labelSheetSaveAsNew => 'Guardar como nueva';

  @override
  String labelPngTooLarge(int maxPages, int dpi, int pages) {
    return 'El PNG se limita a $maxPages páginas de hoja a $dpi dpi, y esta impresión necesita $pages. Usa PDF, una resolución menor o menos bobinas.';
  }

  @override
  String get maintenanceEmpty => 'Sin datos de mantenimiento';

  @override
  String maintenanceTotalHours(int hours) {
    return '$hours h en total';
  }

  @override
  String maintenanceDueBadge(int count) {
    return '$count pendientes';
  }

  @override
  String maintenanceDueIn(String duration) {
    return 'Vence en $duration';
  }

  @override
  String maintenanceOverdueBy(String duration) {
    return 'Vencida por $duration';
  }

  @override
  String get maintenancePerform => 'Marcar como completada';

  @override
  String get maintenancePerformConfirm =>
      '¿Restablecer el contador de esta tarea de mantenimiento?';

  @override
  String get maintenanceNotesHint => 'Notas (opcional)';

  @override
  String get maintenanceHistory => 'Historial';

  @override
  String get maintenanceHistoryEmpty => 'Aún no hay historial';

  @override
  String get maintenanceDone => 'Mantenimiento marcado como completado';

  @override
  String get maintenanceSaved => 'Guardado';

  @override
  String get maintenanceSettingsTitle => 'Ajustes de mantenimiento';

  @override
  String get maintenanceOverridesTitle => 'Intervalos personalizados';

  @override
  String get maintenanceOverridesSubtitle =>
      'Silencia tareas o personaliza intervalos por impresora';

  @override
  String get maintenanceMute => 'Silenciar';

  @override
  String get maintenanceUnmute => 'Reactivar';

  @override
  String get maintenanceMuted => 'Tarea silenciada';

  @override
  String get maintenanceUnmuted => 'Tarea reactivada';

  @override
  String get maintenanceEditInterval => 'Editar intervalo';

  @override
  String get maintenanceResetInterval => 'Restablecer valor predeterminado';

  @override
  String get maintenanceTypesTitle => 'Tipos de mantenimiento';

  @override
  String get maintenanceTypesSubtitle =>
      'Tipos del sistema y tus tareas personalizadas';

  @override
  String get maintenanceRestoreDefaults => 'Restaurar valores predeterminados';

  @override
  String get maintenanceRestoreConfirm =>
      '¿Restaurar todos los tipos de mantenimiento predeterminados ocultos?';

  @override
  String get maintenanceAddType => 'Añadir tipo personalizado';

  @override
  String get maintenanceEditType => 'Editar tipo';

  @override
  String get maintenanceSystemType => 'Sistema';

  @override
  String maintenanceEveryHours(int count) {
    return 'Cada $count h';
  }

  @override
  String maintenanceEveryDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cada $count días',
      one: 'Cada día',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceDeleteTypeTitle => '¿Eliminar tipo de mantenimiento?';

  @override
  String maintenanceDeleteTypeConfirm(String name) {
    return '¿Eliminar “$name”? Esta acción no se puede deshacer.';
  }

  @override
  String maintenanceHideTypeConfirm(String name) {
    return '¿Ocultar el tipo predeterminado “$name”? Podrás restaurarlo más tarde.';
  }

  @override
  String get maintenanceFieldName => 'Nombre';

  @override
  String get maintenanceFieldNameHint => 'p. ej., Cambiar filtro HEPA';

  @override
  String get maintenanceFieldIntervalType => 'Tipo de intervalo';

  @override
  String get maintenanceFieldInterval => 'Intervalo';

  @override
  String get maintenanceIntervalHours => 'Horas de impresión';

  @override
  String get maintenanceIntervalDays => 'Días';

  @override
  String get maintenanceIntervalInvalid => 'Introduce un valor ≥ 1';

  @override
  String get maintenanceFieldIcon => 'Icono';

  @override
  String get maintenanceFieldDocLink => 'Enlace a la documentación (opcional)';

  @override
  String get maintenanceAssignPrinters => 'Asignar a impresoras';

  @override
  String get maintenanceSelectPrinter => 'Selecciona al menos una impresora';

  @override
  String get notifEvtMaintenance => 'Mantenimiento pendiente';

  @override
  String get notifEvtMaintenanceDesc =>
      'Cuando vence una tarea de mantenimiento';

  @override
  String get maintenanceNotifTitle => 'Mantenimiento pendiente';

  @override
  String maintenanceNotifBody(String printer, String task) {
    return '$printer: $task';
  }

  @override
  String get maintenanceReminderTitle => 'Recordatorio de mantenimiento';

  @override
  String maintenanceReminderBody(String printer, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'tareas de mantenimiento vencidas',
      one: 'tarea de mantenimiento vencida',
    );
    return '$printer tiene $count $_temp0';
  }

  @override
  String get maintenanceNotifAction => 'Marcar como completada';

  @override
  String get menuStatistics => 'Estadísticas';

  @override
  String get statsTitle => 'Estadísticas';

  @override
  String get statsRangeAllTime => 'Histórico';

  @override
  String get statsRangeLast7Days => 'Últimos 7 días';

  @override
  String get statsRangeLast30Days => 'Últimos 30 días';

  @override
  String get statsRangeLast90Days => 'Últimos 90 días';

  @override
  String get statsRangeThisYear => 'Este año';

  @override
  String get statsRangeCustom => 'Intervalo personalizado';

  @override
  String get statsEmpty => 'No hay impresiones en este periodo';

  @override
  String get statsLoadFailed => 'No se pudieron cargar las estadísticas';

  @override
  String get statsOverview => 'Resumen';

  @override
  String get statsTotalPrints => 'Impresiones totales';

  @override
  String get statsPrintTime => 'Tiempo de impresión';

  @override
  String get statsFilamentUsed => 'Filamento usado';

  @override
  String get statsFilamentCost => 'Coste de filamento';

  @override
  String get statsEnergyUsed => 'Energía consumida';

  @override
  String get statsEnergyCost => 'Coste energético';

  @override
  String get statsWearCost => 'Coste de desgaste';

  @override
  String get statsTotalCost => 'Coste total';

  @override
  String get statsEnergyWarmingUp =>
      'Los datos de energía aún se están recopilando';

  @override
  String get statsSuccessRate => 'Tasa de éxito';

  @override
  String statsSuccessful(int count) {
    return 'Exitosas: $count';
  }

  @override
  String statsFailed(int count) {
    return 'Fallidas: $count';
  }

  @override
  String statsCancelled(int count) {
    return 'Canceladas: $count';
  }

  @override
  String get statsAllUsers => 'Todos los usuarios';

  @override
  String get statsNoUser => 'Sin usuario (Sistema)';

  @override
  String get statsTimeAccuracy => 'Precisión del tiempo';

  @override
  String get statsTimeAccuracyHint => '100 % = estimación perfecta';

  @override
  String get statsByPrinter => 'Impresiones por impresora';

  @override
  String statsPrintsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impresiones',
      one: '$count impresión',
    );
    return '$_temp0';
  }

  @override
  String statsHours(String hours) {
    return '$hours h';
  }

  @override
  String statsPrinterFallback(String id) {
    return 'Impresora #$id';
  }

  @override
  String get statsMetricWeight => 'Peso';

  @override
  String get statsMetricPrints => 'Impresiones';

  @override
  String get statsMetricTime => 'Tiempo';

  @override
  String get statsFailureAnalysis => 'Análisis de fallos';

  @override
  String statsFailedOfTotal(int failed, int total) {
    return '$failed / $total impresiones fallidas';
  }

  @override
  String get statsTopFailureReasons => 'Principales causas de fallo';

  @override
  String get statsNoFailures => 'Sin fallos en este periodo';

  @override
  String get statsPrintActivity => 'Actividad de impresión';

  @override
  String get statsHeatmapLess => 'Menos';

  @override
  String get statsHeatmapMore => 'Más';

  @override
  String get statsRecords => 'Récords';

  @override
  String get statsLongestPrint => 'Impresión más larga';

  @override
  String get statsHeaviestPrint => 'Impresión más pesada';

  @override
  String get statsMostExpensive => 'Impresión más costosa';

  @override
  String get statsBusiestDay => 'Día con más actividad';

  @override
  String get statsSuccessStreak => 'Racha de éxitos';

  @override
  String statsConsecutive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count consecutivas',
      one: '$count consecutiva',
    );
    return '$_temp0';
  }

  @override
  String get statsFilamentTrends => 'Tendencias de filamento';

  @override
  String get statsPeriodFilament => 'Filamento del periodo';

  @override
  String get statsPeriodCost => 'Coste del periodo';

  @override
  String get statsAvgPerPrint => 'Media por impresión';

  @override
  String get statsUsageOverTime => 'Uso a lo largo del tiempo';

  @override
  String get statsEnergyOverTime => 'Energía a lo largo del tiempo';

  @override
  String get statsMostEnergy => 'Mayor consumo de energía';

  @override
  String statsKwh(String value) {
    return '$value kWh';
  }

  @override
  String get statsByMaterialTitle => 'Por material';

  @override
  String get statsSuccessByMaterial => 'Éxito por material';

  @override
  String get statsColorDistribution => 'Distribución de colores';

  @override
  String get statsColorShareHint =>
      'Proporción de filamento utilizado, por peso';

  @override
  String statsColorsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'colores',
      one: 'color',
    );
    return '$count $_temp0';
  }

  @override
  String statsMoreCount(int count) {
    return '+$count más';
  }

  @override
  String get statsPrintDuration => 'Duración de impresión';

  @override
  String get statsPrintHabits => 'Hábitos de impresión';

  @override
  String get statsPrintTimeOfDay => 'Hora del día de impresión';

  @override
  String get aboutMenu => 'Acerca de';

  @override
  String get aboutTitle => 'Acerca de';

  @override
  String get aboutTagline =>
      'Cliente nativo de Android para Bambuddy: un gestor de impresoras Bambu Lab autoalojado.';

  @override
  String appVersionLabel(String version) {
    return 'App $version';
  }

  @override
  String serverVersionLabel(String version) {
    return 'Servidor $version';
  }

  @override
  String get serverVersionUnknown => 'Versión del servidor desconocida';

  @override
  String get aboutLicenseHeader => 'Licencia';

  @override
  String get aboutLicenseBody =>
      'Bambuddy es software libre publicado bajo la GNU Affero General Public License v3.0 (AGPL-3.0). Puedes usarlo, estudiarlo, compartirlo y modificarlo; si ejecutas una versión modificada como servicio de red, debes ofrecer su código fuente a sus usuarios.';

  @override
  String get aboutViewLicense => 'Leer la licencia AGPL-3.0';

  @override
  String get aboutSourceHeader => 'Código fuente';

  @override
  String get aboutSourceBody =>
      'El código fuente completo está disponible en GitHub.';

  @override
  String get aboutSourceLink => 'Repositorio de código abierto';

  @override
  String get aboutThirdParty => 'Licencias de código abierto';

  @override
  String get aboutThirdPartySubtitle =>
      'Licencias de las bibliotecas incluidas';

  @override
  String get fileManagerMenu => 'Gestor de archivos';

  @override
  String get fileManagerTitle => 'Gestor de archivos';

  @override
  String get fmRoot => 'Todos los archivos';

  @override
  String get fmSearchHint => 'Buscar archivos…';

  @override
  String get fmEmpty => 'Esta carpeta está vacía';

  @override
  String get fmNoMatches => 'Ningún archivo coincide con los filtros';

  @override
  String get fmSortBy => 'Ordenar por';

  @override
  String get fmSortDateNewest => 'Más recientes primero';

  @override
  String get fmSortDateOldest => 'Más antiguos primero';

  @override
  String get fmSortNameAZ => 'Nombre A–Z';

  @override
  String get fmSortNameZA => 'Nombre Z–A';

  @override
  String get fmSortSizeLargest => 'Más grandes primero';

  @override
  String get fmSortSizeSmallest => 'Más pequeños primero';

  @override
  String get fmFilterType => 'Tipo de archivo';

  @override
  String get fmAllTypes => 'Todos los tipos';

  @override
  String get fmNewFolder => 'Nueva carpeta';

  @override
  String get fmFolderName => 'Nombre de la carpeta';

  @override
  String get fmFileName => 'Nombre del archivo';

  @override
  String get fmSave => 'Guardar';

  @override
  String get fmRename => 'Renombrar';

  @override
  String get fmRenameFolder => 'Renombrar carpeta';

  @override
  String get fmRenameFile => 'Renombrar archivo';

  @override
  String get fmRenamed => 'Renombrado';

  @override
  String get fmFolderCreated => 'Carpeta creada';

  @override
  String get fmDelete => 'Eliminar';

  @override
  String get fmDeleted => 'Movido a la papelera';

  @override
  String get fmDeleteFile => 'Eliminar archivo';

  @override
  String fmDeleteFileConfirm(String name) {
    return '¿Mover “$name” a la papelera?';
  }

  @override
  String get fmDeleteFolder => 'Eliminar carpeta';

  @override
  String fmDeleteFolderConfirm(String name) {
    return '¿Eliminar la carpeta “$name” y todo su contenido?';
  }

  @override
  String fmDeleteSelectedConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'archivos',
      one: 'archivo',
    );
    return '¿Mover $count $_temp0 a la papelera?';
  }

  @override
  String get fmMoveTo => 'Mover a…';

  @override
  String get fmMoved => 'Movido';

  @override
  String fmFolderItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'elementos',
      one: 'elemento',
    );
    return '$count $_temp0';
  }

  @override
  String get fmPrint => 'Imprimir';

  @override
  String get fmAddToQueue => 'Añadir a la cola';

  @override
  String get fmAddedToQueue => 'Añadido a la cola';

  @override
  String fmQueueTargetTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Dónde imprimir $count archivos?',
      one: '¿Dónde imprimir este archivo?',
    );
    return '$_temp0';
  }

  @override
  String fmQueueCostCenterTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿A qué centro de costes se cargan estos $count trabajos?',
      one: '¿A qué centro de costes se carga este trabajo?',
    );
    return '$_temp0';
  }

  @override
  String get fmQueueTargetAuto => 'Modelo del archivo';

  @override
  String get fmQueueTargetAutoHint =>
      'Cada archivo espera una impresora del modelo para el que se laminó';

  @override
  String fmAddedToQueuePartial(int added, int total, String reason) {
    String _temp0 = intl.Intl.pluralLogic(
      added,
      locale: localeName,
      other: 'Se añadieron $added de $total archivos a la cola.',
      one: 'Se añadió 1 de $total archivos a la cola.',
    );
    return '$_temp0 $reason';
  }

  @override
  String get fmQueueErrWrongModel => 'Se laminó para otro modelo de impresora.';

  @override
  String get fmQueueErrNotSliced =>
      'Sin laminar: solo los archivos G-code pueden ir a la cola.';

  @override
  String get fmFileDetails => 'Fotos, enlace y notas';

  @override
  String get fmPhotosEmpty => 'Todavía no hay fotos de la impresión';

  @override
  String get fmPhotoAdd => 'Añadir foto';

  @override
  String get fmPhotoFromCamera => 'Hacer una foto';

  @override
  String get fmPhotoFromGallery => 'Elegir de la galería';

  @override
  String get fmPhotoFromFiles => 'Elegir de los archivos';

  @override
  String get fmPhotoAdded => 'Foto añadida';

  @override
  String get fmPhotoDelete => 'Eliminar foto';

  @override
  String get fmPhotoDeleteConfirm => '¿Eliminar esta foto del archivo?';

  @override
  String get fmPhotoDeleted => 'Foto eliminada';

  @override
  String get fmPhotoErrType => 'Solo se pueden añadir fotos JPG, PNG o WebP.';

  @override
  String get fmPhotoErrTooLarge => 'La foto supera los 10 MB.';

  @override
  String get fmPhotoPickFailed => 'No se pudo abrir la cámara ni el selector.';

  @override
  String get fmLink => 'Enlace';

  @override
  String get fmLinkNone => 'Sin enlace';

  @override
  String get fmLinkEdit => 'Editar enlace';

  @override
  String get fmLinkField => 'Dirección';

  @override
  String get fmLinkSaved => 'Enlace guardado';

  @override
  String get fmLinkErrScheme =>
      'El enlace tiene que empezar por http:// o https://.';

  @override
  String get linkOpenFailed => 'No se pudo abrir el enlace.';

  @override
  String get fmSource => 'Importado de';

  @override
  String get fmNotes => 'Notas';

  @override
  String get fmNotesNone => 'Sin notas';

  @override
  String get fmNotesEdit => 'Editar notas';

  @override
  String get fmNotesSaved => 'Notas guardadas';

  @override
  String get fmGroupAsVariants => 'Agrupar como versiones';

  @override
  String get fmQueueAsVariants => 'Añadir a la cola como un solo trabajo';

  @override
  String get fmUngroupVariants => 'Desagrupar';

  @override
  String fmVariantsGrouped(int count) {
    return '$count archivos agrupados como versiones';
  }

  @override
  String get fmVariantsUngrouped => 'Versiones desagrupadas';

  @override
  String fmVariantsMemberCount(int count) {
    return '$count versiones';
  }

  @override
  String get fmVariantsGone => 'Este grupo ya no existe';

  @override
  String get fmUpload => 'Subir archivo';

  @override
  String get fmAddFiles => 'Añadir archivos';

  @override
  String get fmUploading => 'Subiendo…';

  @override
  String fmUploaded(String name) {
    return 'Archivo subido: $name';
  }

  @override
  String get fmUploadFailed => 'Error al subir';

  @override
  String fmSelectedCount(int count) {
    return '$count seleccionados';
  }

  @override
  String fmStatsFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'archivos',
      one: 'archivo',
    );
    return '$count $_temp0';
  }

  @override
  String fmStatsFolders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'carpetas',
      one: 'carpeta',
    );
    return '$count $_temp0';
  }

  @override
  String fmStatsFree(String size) {
    return '$size libres';
  }

  @override
  String get fmTrash => 'Papelera';

  @override
  String get fmTrashTitle => 'Papelera';

  @override
  String get fmTrashEmpty => 'La papelera está vacía';

  @override
  String get fmRestore => 'Restaurar';

  @override
  String get fmRestored => 'Restaurado';

  @override
  String get fmEmptyTrash => 'Vaciar papelera';

  @override
  String get fmEmptyTrashConfirm =>
      '¿Eliminar permanentemente todos los archivos de la papelera? Esta acción no se puede deshacer.';

  @override
  String get fmHardDelete => 'Eliminar permanentemente';

  @override
  String fmHardDeleteConfirm(String name) {
    return '¿Eliminar permanentemente “$name”? Esta acción no se puede deshacer.';
  }

  @override
  String get fmDeletedForever => 'Eliminado permanentemente';

  @override
  String get fmTags => 'Etiquetas';

  @override
  String get fmTagsFilterTitle => 'Filtrar por etiquetas';

  @override
  String get fmTagsFilterHint =>
      'Las etiquetas buscan en toda la biblioteca — se ignora la carpeta actual.';

  @override
  String get fmTagsManage => 'Gestionar etiquetas';

  @override
  String get fmTagsEmpty => 'Aún no hay etiquetas';

  @override
  String get fmTagsNone => 'Sin etiquetas';

  @override
  String get fmTagsApply => 'Aplicar';

  @override
  String get fmTagNew => 'Nueva etiqueta';

  @override
  String get fmTagName => 'Nombre de la etiqueta';

  @override
  String get fmTagRename => 'Renombrar etiqueta';

  @override
  String get fmTagDelete => 'Eliminar etiqueta';

  @override
  String fmTagDeleteConfirm(String name) {
    return '¿Eliminar la etiqueta “$name”? Los archivos conservarán todo lo demás — solo perderán esta etiqueta.';
  }

  @override
  String get fmTagCreated => 'Etiqueta creada';

  @override
  String get fmTagDeleted => 'Etiqueta eliminada';

  @override
  String get fmTagExists => 'Ya existe una etiqueta con este nombre';

  @override
  String get fmTagsSaved => 'Etiquetas actualizadas';

  @override
  String fmTagsPartial(int count, int total) {
    return 'Se actualizaron $count de $total archivos — no puedes editar el resto';
  }

  @override
  String fmTagsBulkTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'archivos',
      one: 'archivo',
    );
    return 'Etiquetar $count $_temp0';
  }

  @override
  String get fmTagsAdd => 'Añadir';

  @override
  String get fmTagsRemove => 'Quitar';

  @override
  String get fmTagsReplace => 'Reemplazar';

  @override
  String fmTagsReplaceConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'archivos',
      one: 'archivo',
    );
    return '¿Reemplazar todas las etiquetas de $count $_temp0 por las seleccionadas?';
  }

  @override
  String get fmTagsPickSome => 'Elige al menos una etiqueta';

  @override
  String get makerworldTitle => 'MakerWorld';

  @override
  String get modelSourcesTitle => 'Fuentes de modelos';

  @override
  String get manyfoldTitle => 'Manyfold';

  @override
  String get mfDescription =>
      'Explora y busca en tu biblioteca de Manyfold e importa sus archivos para laminarlos e imprimirlos.';

  @override
  String get mfNotConnectedTitle => 'Manyfold no está conectado';

  @override
  String get mfNotConnectedBody =>
      'Pide a un administrador que conecte tu biblioteca de Manyfold.';

  @override
  String get mfConnectionTitle => 'Conexión con Manyfold';

  @override
  String get mfConnectionHelp =>
      'En Manyfold, abre Ajustes → API y crea una aplicación con los permisos «public» y «read». Introduce aquí su ID de cliente y su secreto. Bambuddy ve los modelos que puede ver el propietario de la aplicación.';

  @override
  String get mfUrl => 'URL de Manyfold';

  @override
  String get mfUrlPlaceholder => 'http://192.168.1.10:3214';

  @override
  String get mfClientId => 'ID de cliente';

  @override
  String get mfClientSecret => 'Secreto de cliente';

  @override
  String get mfClientSecretStored => 'Guardado. Déjalo vacío para conservarlo.';

  @override
  String get mfTest => 'Probar conexión';

  @override
  String get mfSave => 'Guardar';

  @override
  String get mfSaved => 'Ajustes guardados';

  @override
  String mfTestOk(int count) {
    return 'Conectado. Modelos que Bambuddy puede ver: $count';
  }

  @override
  String get mfDisconnect => 'Desconectar';

  @override
  String get mfDisconnectTitle => '¿Desconectar Manyfold?';

  @override
  String get mfDisconnectBody =>
      'Bambuddy olvida la URL, el ID de cliente y el secreto de Manyfold. Los archivos importados se quedan en tu biblioteca.';

  @override
  String get mfDisconnected => 'Manyfold desconectado';

  @override
  String get mfEditConnection => 'Conexión';

  @override
  String get mfSearchPlaceholder => 'Buscar modelos';

  @override
  String mfModelCount(int count) {
    return 'Modelos: $count';
  }

  @override
  String get mfNoModels => 'No se encontraron modelos.';

  @override
  String get mfPrevious => 'Anterior';

  @override
  String get mfNext => 'Siguiente';

  @override
  String mfPage(int page) {
    return 'Página $page';
  }

  @override
  String get mfOpenInManyfold => 'Abrir en Manyfold';

  @override
  String get mfLicense => 'Licencia';

  @override
  String get mfFiles => 'Archivos';

  @override
  String get mfNoFiles => 'Este modelo no tiene archivos.';

  @override
  String get mfImportTo => 'Importar a';

  @override
  String get mfFolderAuto => 'Carpeta «Manyfold»';

  @override
  String get mfImport => 'Importar';

  @override
  String get mfImporting => 'Importando…';

  @override
  String mfImported(String filename) {
    return '$filename importado';
  }

  @override
  String get mfAlreadyInLibrary => 'Ya está en tu biblioteca';

  @override
  String get mfInLibrary => 'En la biblioteca';

  @override
  String get mfShowInLibrary => 'Mostrar en la biblioteca';

  @override
  String get mfNotImportable =>
      'Bambuddy no puede laminar ni imprimir este tipo de archivo';

  @override
  String get mfSelectAll => 'Seleccionar todo';

  @override
  String mfSelectFile(String name) {
    return 'Seleccionar $name';
  }

  @override
  String mfImportSelected(int count) {
    return 'Importar selección ($count)';
  }

  @override
  String get mfImportAll => 'Importar todo';

  @override
  String mfImportProgress(int current, int total) {
    return 'Importando $current/$total';
  }

  @override
  String mfBulkDone(int imported, int existing, int failed) {
    return 'Importados: $imported · ya en la biblioteca: $existing · fallidos: $failed';
  }

  @override
  String mfBulkFailed(String names, String reason) {
    return 'Sin importar: $names. $reason';
  }

  @override
  String get mfBulkNothing =>
      'Nada que importar: todos los archivos imprimibles ya están en tu biblioteca.';

  @override
  String mfSelectModel(String name) {
    return 'Seleccionar $name';
  }

  @override
  String get mfSelectPage => 'Seleccionar página';

  @override
  String mfModelsSelected(int count) {
    return 'Modelos seleccionados: $count';
  }

  @override
  String get mfImportModels => 'Importar sus archivos';

  @override
  String get mfClearSelection => 'Quitar selección';

  @override
  String mfCollectProgress(int current, int total) {
    return 'Leyendo modelos $current/$total';
  }

  @override
  String mfModelsUnreadable(String names) {
    return 'No se pudieron leer: $names';
  }

  @override
  String get mfErrNotConfigured => 'Manyfold no está conectado.';

  @override
  String get mfErrCredentials =>
      'Manyfold no aceptó el ID de cliente o el secreto.';

  @override
  String get mfErrScope =>
      'La aplicación de Manyfold necesita el permiso «read». Edítala en Manyfold en Ajustes → API.';

  @override
  String get mfErrRateLimited =>
      'Manyfold está limitando los inicios de sesión. Inténtalo de nuevo en unos minutos.';

  @override
  String get mfErrUnreachable =>
      'Bambuddy no puede conectar con Manyfold. Comprueba la URL y que Manyfold esté en marcha.';

  @override
  String get mfErrForbidden =>
      'Manyfold denegó el acceso. Comprueba que el propietario de la aplicación pueda ver este modelo.';

  @override
  String get mfErrNotFound => 'Manyfold no encuentra este modelo o archivo.';

  @override
  String get mfErrTooLarge => 'El archivo ocupa más de 200 MB.';

  @override
  String get mfErrNotImportable =>
      'Solo se pueden importar archivos 3MF, STL y STEP.';

  @override
  String get mfErrBadUrl =>
      'Introduce la URL de Manyfold empezando por http:// o https://.';

  @override
  String get mfErrSecretRequired => 'Introduce el secreto de cliente.';

  @override
  String get mfErrFailed => 'Manyfold respondió con un error.';

  @override
  String get mwUrlHint =>
      'https://makerworld.com/en/models/… o cualquier enlace de MakerWorld';

  @override
  String get mwResolve => 'Resolver';

  @override
  String get mwEnterUrl => 'Introduce una URL de MakerWorld';

  @override
  String get mwUntitledModel => 'Modelo sin título';

  @override
  String mwPlatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count placas',
      one: '1 placa',
      zero: 'Sin placas',
    );
    return '$_temp0';
  }

  @override
  String get mwNoPlates => 'No se encontraron placas para este modelo.';

  @override
  String get mwImport => 'Importar';

  @override
  String mwShowAllPlates(int count) {
    return 'Mostrar las $count placas';
  }

  @override
  String get mwShowLess => 'Mostrar menos';

  @override
  String get mwInLibrary => 'En la biblioteca';

  @override
  String get mwImported => 'Importado a tu biblioteca';

  @override
  String get mwAlreadyInLibrary => 'Ya está en tu biblioteca';

  @override
  String get mwViewInFiles => 'Abrir archivos';

  @override
  String get mwRecentImports => 'Importaciones recientes';

  @override
  String get mwNoRecent => 'Aún no hay importaciones recientes';

  @override
  String get mwOpenOnMakerworld => 'Abrir en MakerWorld';

  @override
  String get mwLoginRequired =>
      'Inicia sesión en tu cuenta de Bambu Cloud para descargar modelos de MakerWorld.';

  @override
  String get cloudAccountMenu => 'Cuenta de Bambu Cloud';

  @override
  String get cloudAccountTitle => 'Bambu Cloud';

  @override
  String get cloudCredsNote =>
      'Inicia sesión con tu cuenta de Bambu Lab. Estas credenciales se utilizan únicamente para descargar modelos de MakerWorld.';

  @override
  String get cloudEmail => 'Correo electrónico';

  @override
  String get cloudPassword => 'Contraseña';

  @override
  String get cloudShowPassword => 'Mostrar contraseña';

  @override
  String get cloudHidePassword => 'Ocultar contraseña';

  @override
  String get cloudRegionGlobal => 'Global';

  @override
  String get cloudRegionChina => 'China';

  @override
  String get cloudSignIn => 'Iniciar sesión';

  @override
  String get cloudSignOut => 'Cerrar sesión';

  @override
  String get cloudSignedIn => 'Sesión iniciada';

  @override
  String get cloudSignedInOk => 'Sesión iniciada en Bambu Cloud';

  @override
  String get cloudSignInFailed => 'Error al iniciar sesión';

  @override
  String get cloudFillCredentials =>
      'Introduce tu correo electrónico y contraseña';

  @override
  String get cloudVerify => 'Verificar';

  @override
  String get cloudVerificationCode => 'Código de verificación';

  @override
  String get cloudVerificationPrompt =>
      'Introduce el código de verificación para completar el inicio de sesión.';

  @override
  String get cloudEnterCode => 'Introduce el código de verificación';

  @override
  String get swatchCodesMenu => 'Códigos de muestras';

  @override
  String get swatchCodesTitle => 'Códigos de muestras';

  @override
  String get swatchSearchHint => 'Buscar por código o nombre';

  @override
  String get swatchSectionCodes => 'Códigos';

  @override
  String get swatchSectionUncoded => 'Filamentos del inventario sin código';

  @override
  String get swatchNoCodes => 'Aún no hay códigos de muestras';

  @override
  String get swatchNoCodesHint =>
      'Crea un código para etiquetar una muestra de filamento.';

  @override
  String swatchNoMatch(String query) {
    return 'Ningún código coincide con “$query”';
  }

  @override
  String get swatchAllCoded =>
      'Todos los filamentos del inventario tienen código';

  @override
  String get swatchNewCode => 'Nuevo código';

  @override
  String get swatchGenerate => 'Generar';

  @override
  String get swatchGenerateCode => 'Generar código';

  @override
  String get swatchExists => 'Ese filamento ya tiene un código';

  @override
  String swatchCreatedSnack(String code) {
    return 'Código $code creado';
  }

  @override
  String swatchUpdatedSnack(String code) {
    return 'Código $code actualizado';
  }

  @override
  String swatchCopied(String code) {
    return '$code copiado';
  }

  @override
  String get swatchDelete => 'Eliminar';

  @override
  String get swatchDeleteTitle => '¿Eliminar código?';

  @override
  String swatchDeleteBody(String code, String name) {
    return 'Se eliminará el código $code para $name.';
  }

  @override
  String get swatchExport => 'Exportar';

  @override
  String get swatchImport => 'Importar';

  @override
  String get swatchExportEmpty => 'No hay códigos para exportar';

  @override
  String swatchExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count códigos exportados',
      one: '1 código exportado',
    );
    return '$_temp0';
  }

  @override
  String get swatchExportFailed => 'Error al exportar';

  @override
  String get swatchImportTitle => '¿Importar códigos?';

  @override
  String swatchImportWarning(int existing, int incoming) {
    return 'Esto reemplazará los $existing códigos existentes por los $incoming códigos del archivo. Esta acción no se puede deshacer.';
  }

  @override
  String get swatchImportConfirm => 'Reemplazar todo';

  @override
  String swatchImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count códigos importados',
      one: '1 código importado',
    );
    return '$_temp0';
  }

  @override
  String get swatchImportFailed => 'No se pudo leer el archivo';

  @override
  String get swatchImportEmpty => 'No se encontraron códigos en el archivo';

  @override
  String get swatchFormTitle => 'Nuevo código de muestra';

  @override
  String get swatchEditTitle => 'Editar código';

  @override
  String get swatchSave => 'Guardar';

  @override
  String get swatchRegenerate => 'Regenerar';

  @override
  String get swatchFieldCode => 'Código';

  @override
  String get swatchCodeInvalid =>
      'Usa 6 caracteres: dígitos y letras, sin 0, 1, I, L ni O';

  @override
  String get swatchCodeTaken => 'Ese código ya está en uso';

  @override
  String get swatchFieldBrand => 'Fabricante';

  @override
  String get swatchFieldMaterial => 'Material';

  @override
  String get swatchFieldVariant => 'Variante';

  @override
  String get swatchFieldColor => 'Color';

  @override
  String get swatchFieldHex => 'Color hexadecimal';

  @override
  String get swatchMaterialRequired => 'El material es obligatorio';

  @override
  String get swatchNoCatalogColors =>
      'No hay colores de catálogo disponibles. Introduce el nombre del color y el código hexadecimal manualmente.';

  @override
  String get projectsMenu => 'Proyectos';

  @override
  String get projectsTitle => 'Proyectos';

  @override
  String get projectsEmpty => 'Aún no hay proyectos';

  @override
  String get projectsFilterAll => 'Todos';

  @override
  String get projectCreate => 'Nuevo proyecto';

  @override
  String get projectEdit => 'Editar proyecto';

  @override
  String get projectDelete => 'Eliminar';

  @override
  String get projectDeleteTitle => '¿Eliminar proyecto?';

  @override
  String projectDeleteBody(String name) {
    return '“$name” se eliminará. Las impresiones vinculadas permanecerán en el archivo.';
  }

  @override
  String get projectDeleted => 'Proyecto eliminado';

  @override
  String get projectSaved => 'Proyecto guardado';

  @override
  String get projectName => 'Nombre';

  @override
  String get projectNameRequired => 'El nombre es obligatorio';

  @override
  String get projectDescription => 'Descripción';

  @override
  String get projectNotes => 'Notas';

  @override
  String get projectStatus => 'Estado';

  @override
  String get projectPriority => 'Prioridad';

  @override
  String get projectColor => 'Color';

  @override
  String get projectDueDate => 'Fecha límite';

  @override
  String get projectDueDateClear => 'Borrar';

  @override
  String get projectBudget => 'Presupuesto';

  @override
  String get projectTargetCount => 'Objetivo de placas';

  @override
  String get projectTargetPartsCount => 'Objetivo de piezas';

  @override
  String get projectTargetSets => 'Objetivo de juegos';

  @override
  String get projectTargetSetsHint =>
      'Cuántas veces se debe imprimir cada archivo del proyecto';

  @override
  String get projectTags => 'Etiquetas (separadas por comas)';

  @override
  String get projectUrl => 'Enlace';

  @override
  String get projectParent => 'Proyecto principal';

  @override
  String get projectParentNone => 'Ninguno';

  @override
  String get projectSave => 'Guardar';

  @override
  String get projectStatusPlanning => 'Planificación';

  @override
  String get projectStatusActive => 'Activo';

  @override
  String get projectStatusOnHold => 'En espera';

  @override
  String get projectStatusCompleted => 'Completado';

  @override
  String get projectStatusArchived => 'Archivado';

  @override
  String get projectPriorityLow => 'Baja';

  @override
  String get projectPriorityNormal => 'Normal';

  @override
  String get projectPriorityHigh => 'Alta';

  @override
  String get projectPriorityUrgent => 'Urgente';

  @override
  String get projectTabBom => 'BOM';

  @override
  String get projectTabTimeline => 'Cronología';

  @override
  String get projectTabFiles => 'Archivos';

  @override
  String get projectTabAttachments => 'Adjuntos';

  @override
  String get projectStatProgress => 'Progreso';

  @override
  String get projectStatPartsProgress => 'Piezas';

  @override
  String get projectStatSets => 'Juegos completos';

  @override
  String projectSetsOfTarget(int done, int target) {
    return '$done de $target';
  }

  @override
  String get projectStatPrints => 'Placas';

  @override
  String get projectStatCompleted => 'Completados';

  @override
  String get projectStatFailed => 'Fallidos';

  @override
  String get projectStatQueued => 'En cola';

  @override
  String get projectStatPrintTime => 'Tiempo de impresión';

  @override
  String get projectStatFilament => 'Filamento';

  @override
  String get projectStatCost => 'Coste est.';

  @override
  String get projectStatEnergy => 'Energía';

  @override
  String get projectStatBom => 'BOM';

  @override
  String get projectChildren => 'Subproyectos';

  @override
  String projectDueOn(String date) {
    return 'Fecha límite: $date';
  }

  @override
  String get projectAddArchives => 'Añadir archivos';

  @override
  String get archiveAddToProject => 'Añadir al proyecto';

  @override
  String get projectArchivesAdded => 'Añadido al proyecto';

  @override
  String get projectPickTitle => 'Elige un proyecto';

  @override
  String get projectBomEmpty => 'No hay elementos en el BOM';

  @override
  String get bomAdd => 'Añadir elemento';

  @override
  String get bomEditTitle => 'Editar elemento';

  @override
  String get bomAddTitle => 'Nuevo elemento';

  @override
  String get bomName => 'Nombre';

  @override
  String get bomQtyNeeded => 'Cantidad';

  @override
  String get bomUnitPrice => 'Precio unitario';

  @override
  String get bomSourcingUrl => 'URL de origen';

  @override
  String get bomRemarks => 'Observaciones';

  @override
  String get bomDelete => 'Eliminar elemento';

  @override
  String get projectTimelineEmpty => 'Aún no hay eventos';

  @override
  String get projectAttachmentsEmpty => 'Sin adjuntos';

  @override
  String get projectFilesEmpty => 'Sin archivos imprimibles';

  @override
  String get projectAttachmentUpload => 'Subir archivo';

  @override
  String get projectAttachmentDownload => 'Descargar';

  @override
  String get projectAttachmentDelete => 'Eliminar';

  @override
  String get projectAttachmentDeleted => 'Adjunto eliminado';

  @override
  String get projectAttachmentUploaded => 'Adjunto subido';

  @override
  String projectFileSaved(String path) {
    return 'Guardado en $path';
  }

  @override
  String get projectDownloadFailed => 'Error al descargar';

  @override
  String get projectCoverUpload => 'Establecer imagen de portada';

  @override
  String get projectCoverDelete => 'Eliminar imagen de portada';

  @override
  String get projectCoverUpdated => 'Portada actualizada';

  @override
  String get projectCoverRemoved => 'Portada eliminada';

  @override
  String get projectMenuExport => 'Exportar';

  @override
  String get projectMenuCreateTemplate => 'Guardar como plantilla';

  @override
  String get projectMenuImport => 'Importar proyecto';

  @override
  String get projectFromTemplate => 'Crear desde plantilla';

  @override
  String projectExported(String path) {
    return 'Exportado a $path';
  }

  @override
  String get projectTemplateCreated => 'Plantilla creada';

  @override
  String get projectImported => 'Proyecto importado';

  @override
  String get projectImportFailed => 'Error al importar';

  @override
  String get projectUploading => 'Subiendo…';

  @override
  String get projectLinkFolder => 'Vincular carpeta';

  @override
  String get projectNoFoldersToLink =>
      'No hay carpetas disponibles para vincular';

  @override
  String get projectUnlinkFolder => 'Desvincular carpeta';

  @override
  String get projectFolderLinked => 'Carpeta vinculada';

  @override
  String get projectFolderUnlinked => 'Carpeta desvinculada';

  @override
  String get projectNotesEmpty => 'Aún no hay notas';

  @override
  String projectFolderFileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos',
      one: '$count archivo',
    );
    return '$_temp0';
  }

  @override
  String projectRemainingShort(int count) {
    return 'Quedan $count';
  }

  @override
  String get sliceAction => 'Laminar';

  @override
  String get sliceTitle => 'Laminar archivo';

  @override
  String get slicePrinter => 'Impresora';

  @override
  String get sliceProcess => 'Proceso / Calidad';

  @override
  String get sliceBedType => 'Placa de impresión';

  @override
  String get sliceBedDefault => 'Predeterminada (del preajuste)';

  @override
  String get sliceFilament => 'Filamento';

  @override
  String sliceFilamentNumbered(String n) {
    return 'Filamento $n';
  }

  @override
  String get sliceAutoOrient => 'Orientación automática';

  @override
  String get sliceAutoOrientHint =>
      'Gira cada objeto hacia su mejor cara de impresión.';

  @override
  String get sliceAutoArrange => 'Distribución automática';

  @override
  String get sliceAutoArrangeHint =>
      'Vuelve a distribuir los objetos sobre la placa.';

  @override
  String sliceDesignedFor(String printer) {
    return 'Este archivo es para $printer';
  }

  @override
  String get sliceUseDesignedPrinter => 'Cambiar';

  @override
  String get sliceAsDesigned => 'Usar los ajustes propios del archivo';

  @override
  String get sliceAsDesignedHint =>
      'Los ajustes del diseñador en lugar de los preajustes anteriores.';

  @override
  String get sliceAsDesignedInactive => 'No se usa — el archivo decide';

  @override
  String get sliceFilamentUnused => 'No se usa en esta placa';

  @override
  String get processSettingsTitle => 'Ajustes de proceso';

  @override
  String get sliceProcessSettingsNeedsProcess =>
      'Elige primero un preajuste de proceso';

  @override
  String get sliceProcessSettingsUnchanged => 'Usando el preajuste tal cual';

  @override
  String sliceProcessSettingsChanged(int count) {
    return '$count modificados';
  }

  @override
  String get processSettingsModeSimple => 'Simple';

  @override
  String get processSettingsModeAdvanced => 'Avanzado';

  @override
  String get processSettingsModeExpert => 'Experto';

  @override
  String get processSettingsSearchHint => 'Buscar ajustes';

  @override
  String get processSettingsNoMatches =>
      'Ningún ajuste coincide con esta búsqueda.';

  @override
  String get processSettingsRevert => 'Restablecer al valor del preajuste';

  @override
  String processSettingsRevertAll(int count) {
    return 'Restablecer $count';
  }

  @override
  String processSettingsOutOfRange(String range) {
    return 'El laminador acepta $range';
  }

  @override
  String get processSettingsDisabledHint =>
      'El laminador ignora esto con tus ajustes actuales.';

  @override
  String get processSettingsUnavailable =>
      'Este servidor no puede informar los ajustes de proceso para el preajuste seleccionado.';

  @override
  String get processSettingsDefaultsOutdatedSidecar =>
      'Mostrando valores predeterminados del laminador: el sidecar del laminador es anterior a esta función y no puede consultar los valores del preajuste. Actualiza la imagen del sidecar para verlos. Todo lo que no modifiques seguirá usando el preajuste.';

  @override
  String get processSettingsDefaultsNotConfigured =>
      'Mostrando valores predeterminados del laminador: no hay ningún sidecar del laminador configurado, por lo que no se pueden leer los valores del preajuste. Todo lo que no modifiques seguirá usando el preajuste.';

  @override
  String get processSettingsDefaultsSidecarUnavailable =>
      'Mostrando valores predeterminados del laminador: el sidecar del laminador no respondió, por lo que no se pueden leer los valores del preajuste. Todo lo que no modifiques seguirá usando el preajuste.';

  @override
  String get processSettingsDefaultsUnavailable =>
      'Mostrando valores predeterminados del laminador: no se pudieron leer los valores propios del preajuste seleccionado. Todo lo que no modifiques seguirá usando el preajuste.';

  @override
  String get processSettingsFilamentDefault =>
      'Predeterminado (el filamento propio de la región)';

  @override
  String processSettingsFilamentSlot(String slot, String name) {
    return '$slot: $name';
  }

  @override
  String processSettingsFilamentSlotMissing(String slot) {
    return 'Ranura $slot — este archivo no tiene esa ranura';
  }

  @override
  String get sliceSelect => 'Toca para seleccionar';

  @override
  String get sliceStart => 'Laminar';

  @override
  String get sliceShowAll => 'Todos';

  @override
  String get sliceSearchHint => 'Buscar preajustes';

  @override
  String get sliceOnlyOnline => 'Solo impresoras en línea';

  @override
  String get sliceOnlyOnlineHint =>
      'Perfiles de impresora de los modelos conectados ahora, en todos los tamaños de boquilla.';

  @override
  String get sliceOnlyLoaded => 'Solo bobinas cargadas';

  @override
  String get sliceOnlyLoadedHint =>
      'Perfiles de filamento de las bobinas en las impresoras conectadas del modelo seleccionado. Un perfil que elijas tú se mantiene.';

  @override
  String get sliceNoneOnline =>
      'Ninguna impresora está en línea, así que se muestran todos los perfiles.';

  @override
  String get sliceNoneLoaded =>
      'Ninguna bobina cargada tiene un perfil para esta impresora, así que se muestran todos los perfiles de filamento.';

  @override
  String get sliceLoadedNoneOfModel =>
      'Ninguna impresora de este modelo está en línea.';

  @override
  String get sliceLoadedNothing => 'Sin AMS ni bobina externa.';

  @override
  String get sliceSpoolUnidentified => 'Bobina no identificada';

  @override
  String get sliceSpoolEmpty => 'Vacío';

  @override
  String sliceAllPlates(int count) {
    return 'Laminar las $count placas';
  }

  @override
  String get sliceAllPlatesHint =>
      'Todas las placas en un solo archivo. Los filamentos cubren cada ranura del proyecto.';

  @override
  String get sliceTabSpools => 'Bobinas';

  @override
  String get sliceTabProfiles => 'Perfiles';

  @override
  String sliceNeedsMaterial(String material) {
    return 'La placa necesita: $material';
  }

  @override
  String get sliceFilterPrinter => 'Impresora';

  @override
  String get sliceFilterMaterial => 'Material';

  @override
  String get sliceFilterBrand => 'Fabricante';

  @override
  String sliceProfilesShown(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total perfiles',
      one: '1 perfil',
    );
    return '$shown de $_temp0';
  }

  @override
  String get sliceSpoolsUnavailable => 'No disponibles:';

  @override
  String sliceSpoolFrom(String source) {
    return 'De una bobina · $source';
  }

  @override
  String get sliceSpoolNoProfileShort => 'sin perfil';

  @override
  String get sliceOwnedEmpty =>
      'No hay preajustes coincidentes para tu impresora y filamentos. Activa “Todos” para explorar el catálogo completo.';

  @override
  String get sliceNoPresets => 'No hay preajustes disponibles';

  @override
  String get sliceInProgress => 'Laminando…';

  @override
  String get sliceDone => 'Laminación completada';

  @override
  String get sliceFailed => 'Error al laminar';

  @override
  String get sliceExternalFallback =>
      'Guardado en la biblioteca del servidor — la carpeta propia del archivo no pudo alojarlo.';

  @override
  String get sliceExternalReadonly =>
      'Esa carpeta está configurada como de solo lectura.';

  @override
  String get sliceExternalNoPath =>
      'Esa carpeta no tiene ninguna ruta configurada.';

  @override
  String get sliceExternalUnreachable =>
      'La ruta de esa carpeta no es accesible ahora mismo.';

  @override
  String get sliceExternalNotWritable =>
      'El servidor no puede escribir en esa carpeta.';

  @override
  String get sliceExternalInvalidName =>
      'Esa carpeta no aceptó el nombre del archivo.';

  @override
  String get sliceClose => 'Cerrar';

  @override
  String sliceResultTime(String time) {
    return 'Tiempo estimado: $time';
  }

  @override
  String get sliceRefusedStep =>
      'Los archivos STEP no se pueden laminar. Exporta primero el modelo como STL o 3MF desde tu CAD.';

  @override
  String get sliceRefusedFormat => 'El archivo de origen debe ser STL o 3MF.';

  @override
  String get sliceRefusedNoSource =>
      'Este archivo solo conservó el G-code que imprimió, no el modelo — no hay nada que volver a laminar.';

  @override
  String sliceResultFilament(String grams) {
    return 'Filamento: $grams g';
  }

  @override
  String get sliceTierLocal => 'Preajuste local';

  @override
  String get sliceTierCloud => 'Bambu Cloud';

  @override
  String get sliceTierOrcaCloud => 'Orca Cloud';

  @override
  String get sliceTierStandard => 'Integrado';

  @override
  String get pipelineSection => 'Pipeline';

  @override
  String get pipelineApply => 'Aplicar pipeline…';

  @override
  String get pipelineApplyEmpty => 'Sin pipelines guardados';

  @override
  String pipelineApplied(String name) {
    return 'Se aplicó “$name”';
  }

  @override
  String get pipelineSaveAs => 'Guardar como pipeline';

  @override
  String get pipelineNameHint => 'Nombre del pipeline';

  @override
  String get pipelineSaveConfirm => 'Guardar';

  @override
  String get pipelineSaved => 'Pipeline guardado';

  @override
  String get pipelineSaveHint =>
      'La impresora, el proceso, los filamentos y la placa anteriores, bajo un nombre que puedes reutilizar en el siguiente archivo.';

  @override
  String get pipelinesMenu => 'Pipelines';

  @override
  String get pipelinesTitle => 'Pipelines';

  @override
  String get pipelinesEmpty => 'Aún no hay pipelines';

  @override
  String get pipelinesEmptyHint =>
      'Guarda uno desde el formulario de laminado: impresora, proceso, filamentos y placa en un paquete que puedes aplicar con un solo toque.';

  @override
  String pipelineFilamentsCount(int count) {
    return 'Filamentos ($count)';
  }

  @override
  String get pipelineHistory => 'Historial de ejecuciones';

  @override
  String get pipelineCardActions => 'Acciones del pipeline';

  @override
  String pipelineSlotNumbered(int n) {
    return 'Filamento $n';
  }

  @override
  String get pipelineBed => 'Placa';

  @override
  String get pipelinePresetGone => 'Ya no está en el catálogo';

  @override
  String get pipelineNeedsTarget =>
      'Define un destino antes de ejecutar este pipeline.';

  @override
  String get pipelineNoTargetChip => 'Sin destino';

  @override
  String get pipelineEditTitle => 'Editar pipeline';

  @override
  String get pipelineDescriptionHint => 'Descripción (opcional)';

  @override
  String get pipelineTargetType => 'Destino';

  @override
  String get pipelineTargetSpecific => 'Una impresora';

  @override
  String get pipelineTargetClass => 'Modelo de impresora';

  @override
  String get pipelineTargetPickPrinter => 'Elegir una impresora';

  @override
  String get pipelineTargetPickClass => 'Elegir un modelo';

  @override
  String get pipelineTargetNone => '— sin destino —';

  @override
  String pipelineTargetPrinterGone(int id) {
    return 'Impresora #$id (ya no existe)';
  }

  @override
  String get pipelineFanout => 'Distribución de copias';

  @override
  String get pipelineFanoutMaxParallel =>
      'Máximo en paralelo — en cualquier impresora compatible inactiva';

  @override
  String get pipelineFanoutRoundRobin =>
      'Round robin — rotar entre impresoras compatibles';

  @override
  String get pipelineFanoutFillOneFirst =>
      'Llenar primero una — todas las copias en una sola impresora';

  @override
  String get pipelineDelete => 'Eliminar pipeline';

  @override
  String pipelineDeleteConfirm(String name) {
    return '¿Eliminar “$name”? Las ejecuciones ya realizadas conservarán su nombre.';
  }

  @override
  String get pipelineDeleted => 'Pipeline eliminado';

  @override
  String get pipelineRun => 'Ejecutar';

  @override
  String get pipelineRunCopies => 'Copias';

  @override
  String get pipelineRunStart => 'Iniciar';

  @override
  String get pipelineRunStarted => 'Ejecución iniciada';

  @override
  String get pipelineRunAnyway => 'Ejecutar de todos modos';

  @override
  String pipelineRunMaxCopies(int max) {
    return 'Este servidor permite un máximo de $max.';
  }

  @override
  String get pipelineEligibilityOk => 'Listo para ejecutar.';

  @override
  String pipelineEligibilityClassCount(int ok, int total) {
    return '$ok de $total impresoras listas';
  }

  @override
  String get pipelineEligibilityBlocked =>
      'Ninguna impresora puede aceptar esta ejecución ahora mismo.';

  @override
  String get pipelineEligibilityAdvisory =>
      'Conviene revisar antes de empezar.';

  @override
  String get pipelineIssuePrinterNotSet =>
      'Este pipeline no tiene impresora de destino.';

  @override
  String get pipelineIssuePrinterNotFound =>
      'La impresora de destino ya no existe.';

  @override
  String get pipelineIssuePrinterDisabled =>
      'La impresora de destino está desactivada en bambuddy.';

  @override
  String get pipelineIssuePrinterOffline =>
      'La impresora de destino está desconectada.';

  @override
  String get pipelineIssueFilamentType =>
      'Tipo de filamento cargado incorrecto.';

  @override
  String get pipelineIssueFilamentColor =>
      'El filamento cargado es de un color diferente.';

  @override
  String get pipelineIssueAmsSlotMissing =>
      'El AMS tiene menos ranuras de las que necesita este pipeline.';

  @override
  String get pipelineIssueFilamentUnverified =>
      'Este preajuste de filamento no se puede comprobar desde aquí — conviene confirmarlo tú mismo.';

  @override
  String get pipelineIssueNoClassMatches =>
      'No hay instalada ninguna impresora de este modelo.';

  @override
  String get pipelineIssueClassNotSet =>
      'Este pipeline no tiene establecido un modelo de impresora.';

  @override
  String pipelineIssueSlot(int n) {
    return 'Ranura $n';
  }

  @override
  String pipelineIssueWantedGot(String expected, String actual) {
    return 'esperado: $expected, cargado: $actual';
  }

  @override
  String pipelineIssueWanted(String expected) {
    return 'esperado: $expected';
  }

  @override
  String get pipelineRunsTitle => 'Ejecuciones de pipelines';

  @override
  String get pipelineRunsEmpty => 'Aún no hay ejecuciones';

  @override
  String get pipelineRunsNoneMatch =>
      'Ninguna ejecución coincide con estos filtros';

  @override
  String get pipelineRunsFilter => 'Filtrar ejecuciones';

  @override
  String get copiesLess => 'Una copia menos';

  @override
  String get copiesMore => 'Una copia más';

  @override
  String get pipelineEligible => 'Lista';

  @override
  String get pipelineIneligible => 'No lista';

  @override
  String pipelineRunsFilterActive(int count) {
    return 'Filtrar ejecuciones ($count activas)';
  }

  @override
  String get pipelineRunsFilterAny => 'Cualquiera';

  @override
  String get pipelineRunsFilterStatus => 'Estado';

  @override
  String get pipelineRunsFilterStatusHint =>
      'Coincide con el último estado registrado, de modo que una ejecución aún puede corresponder al paso anterior al actual.';

  @override
  String get pipelineRunsFilterTarget => 'Destino';

  @override
  String get pipelineRunsFilterTargetHint =>
      'Hacia dónde apunta el pipeline ahora — reasignar el destino traslada todo su historial.';

  @override
  String get pipelineRunsFilterPipelineHint =>
      'No se pueden filtrar las ejecuciones de un pipeline eliminado.';

  @override
  String get pipelineRunsFilterClear => 'Borrar filtros';

  @override
  String get pipelineRunsLoadMore => 'Cargar más';

  @override
  String pipelineRunsShowingAll(int count) {
    return 'Mostrando las $count';
  }

  @override
  String get pipelineRunsDone => 'Terminado';

  @override
  String get pipelineRunsClear => 'Borrar finalizadas';

  @override
  String pipelineRunsCleared(int count) {
    return '$count eliminadas';
  }

  @override
  String get pipelineRunsClearConfirm =>
      '¿Eliminar todas las ejecuciones finalizadas de esta lista?';

  @override
  String pipelineRunCopiesProgress(int done, int total) {
    return '$done de $total copias';
  }

  @override
  String get pipelineRunCancel => 'Cancelar ejecución';

  @override
  String get pipelineRunCancelConfirm =>
      '¿Cancelar esta ejecución? Las copias aún no enviadas se descartarán; lo que ya se esté imprimiendo debe detenerse en la propia impresora.';

  @override
  String get pipelineRunCancelled => 'Ejecución cancelada';

  @override
  String get pipelineRunRetry => 'Reintentar fallidas';

  @override
  String pipelineRunRetryStarted(int count) {
    return 'Reintentando $count copias';
  }

  @override
  String get pipelineRunOverridden =>
      'Iniciado a pesar de una comprobación fallida';

  @override
  String get pipelineRunDeletedPipeline => 'Pipeline eliminado';

  @override
  String pipelineRunSource(String name) {
    return 'Desde $name';
  }

  @override
  String pipelineRunRetryOf(int id) {
    return 'Reintento de la ejecución #$id';
  }

  @override
  String pipelineRunOnPrinter(String printer) {
    return 'En $printer';
  }

  @override
  String pipelineRunOnClass(String model) {
    return 'En cualquier $model';
  }

  @override
  String get pipelineStatusQueued => 'En cola';

  @override
  String get pipelineStatusSlicing => 'Laminando';

  @override
  String get pipelineStatusDispatching => 'Enviando';

  @override
  String get pipelineStatusInProgress => 'Imprimiendo';

  @override
  String get pipelineStatusCompleted => 'Completada';

  @override
  String get pipelineStatusFailed => 'Fallida';

  @override
  String get pipelineStatusPartial => 'Parcialmente fallida';

  @override
  String get pipelineStatusCancelled => 'Cancelada';

  @override
  String get pipelineStatusUnknown => 'Desconocida';

  @override
  String pipelineJobCopy(int n) {
    return 'Copia $n';
  }

  @override
  String get pipelineJobPending => 'Pendiente';

  @override
  String get pipelineJobAwaitingPrinter => 'Esperando una impresora';

  @override
  String get pipelineJobQueued => 'En cola';

  @override
  String get pipelineJobPrinting => 'Imprimiendo';

  @override
  String get pipelineJobCompleted => 'Completada';

  @override
  String get pipelineJobFailed => 'Fallida';

  @override
  String get pipelineJobCancelled => 'Cancelada';

  @override
  String get pipelineJobUnknown => 'Desconocida';

  @override
  String get queueFilamentMapping => 'Mapeo de filamentos';

  @override
  String get mappingNoSlots =>
      'Sin información de filamento para este archivo.';

  @override
  String mappingNoAms(String printer) {
    return 'No hay filamentos de AMS cargados en $printer.';
  }

  @override
  String get mappingPickTray => 'Seleccionar ranura de AMS';

  @override
  String get mappingExternalSpool => 'Bobina externa';

  @override
  String get mappingSaved => 'Mapeo de filamentos guardado';

  @override
  String get mappingStatusReady => 'Listo';

  @override
  String get mappingStatusColorMismatch => 'Color distinto';

  @override
  String get mappingStatusTypeNotFound => 'Tipo no encontrado';

  @override
  String get mappingTapToChange => 'Toca un filamento para cambiar su ranura';

  @override
  String get mappingExactColor => 'Color exacto';

  @override
  String mappingSameTypeOtherColor(String required, String loaded) {
    return 'Mismo tipo, otro color: necesita $required, la ranura tiene $loaded';
  }

  @override
  String get mappingTypeNotLoaded => 'Tipo de filamento no cargado';

  @override
  String get mappingManual => 'Elegido a mano';

  @override
  String mappingRequired(String name, String color) {
    return 'Necesario: $name, $color';
  }

  @override
  String get mappingUseSlicer => 'Asignación del slicer';

  @override
  String get mappingUseSlicerHint =>
      'Elige cada ranura según la asignación de AMS que el slicer guardó con esta impresión, en lugar de emparejar por tipo y color.';

  @override
  String get mappingReRead => 'Volver a leer';

  @override
  String mappingFtsSameInlet(String inlet) {
    return 'Todos los filamentos de esta impresión están en la entrada IN-$inlet del Filament Track Switch. Cambiar entre filamentos de la misma entrada es más lento: mueve uno a un AMS de la otra entrada para acelerarlo.';
  }

  @override
  String get mappingRackPosition => 'Posición en el soporte';

  @override
  String get mappingRackPositionHint =>
      'Qué boquilla del soporte imprime este filamento. Las posiciones están numeradas como en la impresora.';

  @override
  String mappingRackNeeds(String nozzle) {
    return 'Este filamento necesita una boquilla $nozzle.';
  }

  @override
  String get mappingRackEmptyPosition => 'Esta posición del soporte está vacía';

  @override
  String mappingRackWrongNozzle(String has, String needs) {
    return 'Tiene una boquilla $has; este filamento necesita $needs';
  }

  @override
  String mappingRackSlot(int position) {
    return 'R$position';
  }

  @override
  String get colorFamilyRed => 'Rojo';

  @override
  String get colorFamilyOrange => 'Naranja';

  @override
  String get colorFamilyYellow => 'Amarillo';

  @override
  String get colorFamilyGreen => 'Verde';

  @override
  String get colorFamilyCyan => 'Cian';

  @override
  String get colorFamilyBlue => 'Azul';

  @override
  String get colorFamilyPurple => 'Morado';

  @override
  String get colorFamilyPink => 'Rosa';

  @override
  String get colorFamilyBrown => 'Marrón';

  @override
  String get colorFamilyWhite => 'Blanco';

  @override
  String get colorFamilyLightGray => 'Gris claro';

  @override
  String get colorFamilyGray => 'Gris';

  @override
  String get colorFamilyDarkGray => 'Gris oscuro';

  @override
  String get colorFamilyBlack => 'Negro';

  @override
  String get colorFamilyClear => 'Transparente';

  @override
  String get colorFamilyUnknown => 'Desconocido';

  @override
  String get plateClearTitle => '¿Está despejada la placa?';

  @override
  String get plateClearBody =>
      'Asegúrate de que la placa de impresión esté vacía antes de iniciar esta impresión.';

  @override
  String get plateClearConfirm => 'La placa está despejada';

  @override
  String get plateClearAction => 'Marcar la placa como despejada';

  @override
  String get plateClearBadge => 'Placa no despejada';

  @override
  String get plateClearedSnack => 'Placa marcada como despejada';

  @override
  String get plateClearNeedsOnline =>
      'Este servidor solo libera la placa mientras la impresora está conectada. Actualiza el servidor para hacerlo con una impresora apagada.';

  @override
  String get pfmTitle => 'Gestor de archivos';

  @override
  String get pfmTooltip => 'Archivos en la impresora';

  @override
  String pfmStorageUsed(String size) {
    return 'Usado: $size';
  }

  @override
  String get pfmTabRoot => 'Raíz';

  @override
  String get pfmTabCache => 'Caché';

  @override
  String get pfmTabModels => 'Modelos';

  @override
  String get pfmTabTimelapse => 'Timelapse';

  @override
  String get pfmSearchHint => 'Filtrar archivos…';

  @override
  String get pfmSortTooltip => 'Ordenar';

  @override
  String get pfmRefreshTooltip => 'Actualizar';

  @override
  String get pfmSortNameAsc => 'Nombre (A–Z)';

  @override
  String get pfmSortNameDesc => 'Nombre (Z–A)';

  @override
  String get pfmSortSizeLargest => 'Tamaño (más grande)';

  @override
  String get pfmSortSizeSmallest => 'Tamaño (más pequeño)';

  @override
  String get pfmSortDateNewest => 'Fecha (más reciente)';

  @override
  String get pfmSortDateOldest => 'Fecha (más antigua)';

  @override
  String get pfmUp => 'Subir una carpeta';

  @override
  String get pfmSelectAll => 'Seleccionar todo';

  @override
  String get pfmDeselectAll => 'Deseleccionar todo';

  @override
  String pfmSelected(int count) {
    return '$count seleccionados';
  }

  @override
  String get pfmEmpty => 'Esta carpeta está vacía';

  @override
  String get pfmNoMatches => 'Ningún archivo coincide con tu filtro';

  @override
  String get pfmPrinterUnavailable =>
      'La impresora no respondió, por lo que no se pudieron listar sus archivos';

  @override
  String get pfmDownloadTooLarge =>
      'La selección es demasiado grande para que el servidor la empaquete';

  @override
  String get pfmDownloadNoServerSpace =>
      'El servidor no tiene espacio para preparar esta descarga';

  @override
  String get pfmDownloadTookTooLong =>
      'Preparar la descarga tardó demasiado y el servidor la canceló';

  @override
  String get pfmPreparingOnServer => 'Preparando en el servidor…';

  @override
  String get pfmDownloading => 'Descargando…';

  @override
  String get pfmDownloadCancelled => 'Descarga cancelada';

  @override
  String get pfmDownloadPrepareFailed =>
      'El servidor no pudo preparar esta descarga';

  @override
  String pfmDownloadPartial(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Se omitieron $count archivos que no se pudieron leer de la impresora',
      one: 'Se omitió un archivo que no se pudo leer de la impresora',
    );
    return '$_temp0';
  }

  @override
  String get pfmDownloadSaved => 'Archivo guardado';

  @override
  String get pfmDownloadNotSaved =>
      'No se pudo guardar el archivo en la ubicación seleccionada';

  @override
  String get pfmDownload => 'Descargar';

  @override
  String get pfmDelete => 'Eliminar';

  @override
  String get pfmDeleteConfirmTitle => '¿Eliminar archivos?';

  @override
  String pfmDeleteConfirmBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'archivos',
      one: 'archivo',
    );
    return '¿Eliminar permanentemente $count $_temp0 de la impresora? Esta acción no se puede deshacer.';
  }

  @override
  String pfmDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se eliminaron $count archivos',
      one: 'Se eliminó $count archivo',
    );
    return '$_temp0';
  }

  @override
  String get wearConnectionFailed => 'Error de conexión';

  @override
  String get wearNoPrinters => 'Sin impresoras';

  @override
  String get wearPrinterUnavailable => 'Impresora no disponible';

  @override
  String get wearWaitingForState => 'Esperando el estado actual';

  @override
  String get wearNoActions => 'Sin acciones disponibles';

  @override
  String get wearClearPlate => 'Despejar placa';

  @override
  String get wearPlateCleared => 'Placa despejada';

  @override
  String get wearPlateNeedsOnline =>
      'El servidor requiere la impresora conectada';

  @override
  String get wearStarted => 'Iniciado';

  @override
  String get wearNothingQueuedHere =>
      'No hay nada en la cola para esta impresora';

  @override
  String get wearPhoneUnreachable => 'Teléfono no disponible';

  @override
  String get wearPhoneNoResponse => 'El teléfono no respondió';

  @override
  String get wearConfirm => 'Confirmar';

  @override
  String get wearAuthKey => 'Clave';

  @override
  String get wearAuthLogin => 'Iniciar sesión';

  @override
  String get wearSetupPhoneTitle => 'Configurar desde el teléfono';

  @override
  String get wearSetupPhoneBody =>
      'Abre Bambuddy en tu teléfono emparejado — el reloj obtendrá el servidor y la sesión desde él.';

  @override
  String get wearSetupPhoneCheck => 'Comprobar de nuevo';

  @override
  String get wearSetupPhoneEmpty => 'Aún no se ha recibido nada del teléfono.';

  @override
  String get wearPhoneAppMissing => '¿Aún no está en tu teléfono?';

  @override
  String get wearPhoneAppInstall => 'Instalar en el teléfono';

  @override
  String get wearPhoneAppOpened => 'Continúa en tu teléfono';

  @override
  String get wearPhoneAppOpenFailed => 'No se pudo conectar con el teléfono.';

  @override
  String get wearSetupDemo => 'Demo';

  @override
  String get wearSettingsTitle => 'Ajustes';

  @override
  String get wearFromPhone => 'Desde tu teléfono';

  @override
  String get wearFromPhoneUse => 'Usar este servidor';

  @override
  String get wearFromPhoneLater => 'Ahora no';

  @override
  String get wearAuthNone => 'Sin inicio de sesión';

  @override
  String get wearFromPhoneWaiting =>
      'El teléfono ofrece un servidor diferente.';

  @override
  String get wearCurrentServer => 'Servidor actual';

  @override
  String get wearOk => 'OK';

  @override
  String get commonOn => 'Activado';

  @override
  String get commonOff => 'Desactivado';

  @override
  String get commonAuto => 'Auto';

  @override
  String get queueEdit => 'Editar';

  @override
  String get queueEditTitle => 'Editar elemento de la cola';

  @override
  String get queueEditSave => 'Guardar';

  @override
  String get queueEditSaved => 'Elemento de la cola actualizado';

  @override
  String get queueCreateTitle => 'Imprimir';

  @override
  String get queueCreateSubmit => 'Imprimir';

  @override
  String get queueCreateAdded => 'Añadido a la cola';

  @override
  String get queueEditPrintJob => 'Trabajo de impresión';

  @override
  String get queueEditTarget => 'Destino';

  @override
  String get queueEditSpecificPrinter => 'Impresora específica';

  @override
  String get queueEditPrinter => 'Impresora';

  @override
  String queueEditAnyModel(String model) {
    return 'Cualquier $model';
  }

  @override
  String get queueEditAnyModelGeneric => 'Cualquier modelo';

  @override
  String get queueEditTargetModel => 'Modelo';

  @override
  String get queueEditTargetLocation => 'Ubicación';

  @override
  String get queueEditAnyLocation => 'Cualquier ubicación';

  @override
  String get queueEditMappingNeedsPrinter =>
      'Selecciona una impresora para asignar filamentos';

  @override
  String queueEditMappingSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ranuras asignadas',
      one: 'ranura asignada',
    );
    return '$count $_temp0';
  }

  @override
  String get queueEditMappingAuto => 'Automático (sin asignación manual)';

  @override
  String get queueEditPlate => 'Placa';

  @override
  String queueEditPlateSelected(int plate) {
    return 'Placa $plate';
  }

  @override
  String queueEditPlateNamed(int plate, String name) {
    return 'Placa $plate · $name';
  }

  @override
  String queueEditPlateFixed(int plate) {
    return 'Este trabajo imprime la placa $plate';
  }

  @override
  String get queuePlatePickTitle => '¿Qué placa?';

  @override
  String queuePlateObjects(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count objetos',
      one: '1 objeto',
      zero: 'Sin objetos',
    );
    return '$_temp0';
  }

  @override
  String get queueEditPrintOptions => 'Opciones de impresión';

  @override
  String get queueOptBedLevelling => 'Nivelación de la cama';

  @override
  String get queueOptBedLevellingDesc =>
      'Nivelar la cama automáticamente antes de imprimir';

  @override
  String get queueOptFlowCali => 'Calibración de flujo';

  @override
  String get queueOptFlowCaliDesc => 'Calibrar el flujo de extrusión';

  @override
  String get queueOptVibrationCali => 'Calibración de vibraciones';

  @override
  String get queueOptVibrationCaliDesc =>
      'Reducir los artefactos de resonancia';

  @override
  String get queueOptLayerInspect => 'Inspección de la primera capa';

  @override
  String get queueOptLayerInspectDesc => 'Inspección por IA de la primera capa';

  @override
  String get queueOptTimelapse => 'Timelapse';

  @override
  String get queueOptTimelapseDesc => 'Grabar vídeo timelapse';

  @override
  String get queueOptNozzleOffset => 'Calibración del desfase de boquillas';

  @override
  String get queueOptNozzleOffsetDesc =>
      'Calibrar los desfases de boquilla entre extrusores';

  @override
  String get queueEditPreheat => 'Precalentamiento y estabilización térmica';

  @override
  String get queueEditPreheatDesc =>
      'Calienta la cama y la cámara antes de iniciar esta impresión. Por defecto usa el interruptor global Ajustes → Flujo de trabajo.';

  @override
  String get queuePreheatInherit => 'Heredar';

  @override
  String get queueEditChamberTarget =>
      'Sobrescribir temperatura de cámara (°C, vacío = por defecto del filamento)';

  @override
  String queueEditChamberTargetRange(int max) {
    return '0–$max °C';
  }

  @override
  String get queueEditWhenToPrint => 'Cuándo imprimir';

  @override
  String get queueScheduleAsap => 'Inmediato';

  @override
  String get queueScheduleQueue => 'Cola';

  @override
  String get queueScheduleSchedule => 'Programar';

  @override
  String get queueEditPickTime => 'Elegir fecha y hora';

  @override
  String get queueEditRequireManualStart => 'Requerir inicio manual';

  @override
  String get queueBadgeStaged => 'Preparado';

  @override
  String get queueBadgeAwaitingReview => 'Esperando revisión';

  @override
  String get queueAwaitingReviewRefused =>
      'Este trabajo espera revisión: tiene que iniciarlo alguien que gestiona la cola.';

  @override
  String get queueEditAwaitingReviewNote =>
      'Tu impresión espera revisión: empieza cuando alguien que gestiona la cola la inicie.';

  @override
  String get queueEditRequirePrevious =>
      'Iniciar solo si la impresión anterior tuvo éxito';

  @override
  String get queueEditPowerOff => 'Apagar la impresora al terminar';

  @override
  String get queueEditGcodeInjection =>
      'Inyectar G-code de impresión automática';

  @override
  String queueEditGcodeInjectionNoSnippet(String model) {
    return 'No hay ningún fragmento de G-code para $model — no se inyectará nada.';
  }

  @override
  String get queueEditNoModel => 'Selecciona un modelo de destino';

  @override
  String get queueEditNoPrinter => 'Selecciona una impresora';

  @override
  String get queueEditFilamentOverride => 'Sustitución de filamento';

  @override
  String get queueEditFilamentOverrideDesc =>
      'Sustituye opcionalmente filamentos para la asignación basada en modelo. El programador buscará coincidencias con los filamentos seleccionados en lugar de los valores originales del 3MF.';

  @override
  String get queueEditNoFilamentReqs =>
      'Este trabajo no tiene requisitos de filamento.';

  @override
  String get queueEditOriginal => 'Original';

  @override
  String queueEditSlotLabel(String slot, String type) {
    return 'Ranura $slot · $type';
  }

  @override
  String get queueEditForceColorMatch => 'Forzar coincidencia de color';

  @override
  String get queueEditRackPickStale =>
      'La posición elegida ya no es compatible con este filamento — selecciona otra o la impresión se rechazará al iniciar.';

  @override
  String queueEditRackNoFit(String nozzle) {
    return 'Ninguna posición del soporte tiene una boquilla $nozzle — instala una o la impresora decidirá por sí misma.';
  }

  @override
  String get nozzleFlowStandard => 'Estándar';

  @override
  String get nozzleFlowHigh => 'Alto flujo';

  @override
  String get bugReportMenu => 'Informar de un error o una idea';

  @override
  String get bugReportTitle => 'Informar de un error o una idea';

  @override
  String get bugReportLogScreens => 'Pantallas que abres y botones que pulsas';

  @override
  String get bugReportLogRequests => 'Peticiones al servidor y sus respuestas';

  @override
  String get bugReportLogService =>
      'La vista en directo y qué notificaciones envió u omitió el servicio en segundo plano';

  @override
  String get bugReportLogErrors =>
      'Errores y fallos inesperados, incluidos los que nunca ves';

  @override
  String get bugReportLogSetup =>
      'Versión de la app y del servidor, tu teléfono, tu idioma';

  @override
  String get bugReportLogNoKey => 'Tu clave API o contraseña';

  @override
  String get bugReportLogNoTyping => 'El texto que escribes';

  @override
  String get bugReportLogNoAddress =>
      'La dirección de tu servidor — solo http o https, nombre o IP, y el puerto';

  @override
  String get bugReportLogNoData =>
      'Números de serie de las impresoras o nombres de tus archivos, modelos y bobinas';

  @override
  String get bugReportRequestNoData =>
      'Nada sobre tus impresoras ni tu teléfono';

  @override
  String get usersTitle => 'Usuarios';

  @override
  String get usersEmpty => 'No hay cuentas en este servidor.';

  @override
  String get usersYou => 'tú';

  @override
  String get usersRoleAdmin => 'Administrador';

  @override
  String get usersRoleUser => 'Usuario';

  @override
  String get usersInactive => 'Inactivo';

  @override
  String get usersEmailLabel => 'Correo electrónico';

  @override
  String get usersEmailNone => 'ninguno';

  @override
  String get usersGroupsLabel => 'Grupos';

  @override
  String get usersNoGroups => 'ninguno';

  @override
  String get usersPermissionsLabel => 'Permisos';

  @override
  String usersPermissionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count permisos',
      one: '1 permiso',
      zero: 'ninguno',
    );
    return '$_temp0';
  }

  @override
  String get usersPermissionsUnknown => 'no informado por el servidor';

  @override
  String get usersAuthSourceLabel => 'Inicio de sesión';

  @override
  String get usersAuthSourceLocal => 'Cuenta local';

  @override
  String get usersCreatedLabel => 'Creado';

  @override
  String get usersOwnedTitle => 'CREADO POR ESTA CUENTA';

  @override
  String get usersOwnedArchives => 'Impresiones';

  @override
  String get usersOwnedQueue => 'Cola';

  @override
  String get usersOwnedLibrary => 'Archivos';

  @override
  String get usersOwnedFailed => 'No se pudo leer el contenido de esta cuenta.';

  @override
  String get usersCreate => 'Añadir cuenta';

  @override
  String get usersCreateTitle => 'Nueva cuenta';

  @override
  String get usersEdit => 'Editar';

  @override
  String get usersEditTitle => 'Editar cuenta';

  @override
  String get usersDelete => 'Eliminar';

  @override
  String get usersSave => 'Guardar';

  @override
  String get usersSaved => 'Cuenta guardada';

  @override
  String get usersSaveFailed => 'No se ha podido guardar la cuenta.';

  @override
  String get usersDeleted => 'Cuenta eliminada';

  @override
  String get usersFieldUsername => 'Nombre de usuario';

  @override
  String get usersFieldEmail => 'Correo electrónico (opcional)';

  @override
  String get usersFieldEmailRequired => 'Correo electrónico';

  @override
  String get usersFieldPassword => 'Contraseña';

  @override
  String get usersFieldNewPassword => 'Nueva contraseña';

  @override
  String get usersFieldConfirmPassword => 'Repite la contraseña';

  @override
  String get usersFieldActive => 'Activo';

  @override
  String get usersFieldGroups => 'Grupos';

  @override
  String get usersGroupSystem => '(integrado)';

  @override
  String get usersFieldRequired => 'Completa este campo';

  @override
  String get usersPasswordsDoNotMatch => 'Las dos contraseñas son diferentes.';

  @override
  String get usersGroupsAdminHint =>
      'Pertenecer a Administrators es lo que convierte a una cuenta en administradora.';

  @override
  String get usersActiveHint => 'Una cuenta inactiva no puede iniciar sesión.';

  @override
  String get usersEmailAdvancedHint =>
      'Este servidor envía la contraseña por correo, por lo que necesita una dirección.';

  @override
  String get usersPasswordMailed =>
      'El servidor genera la contraseña automáticamente y la envía a esta dirección. Nadie, incluyéndote a ti, podrá verla.';

  @override
  String get usersNoSmtpWarning =>
      'No hay ningún servidor de correo configurado, por lo que el mensaje no llegará — la cuenta se crearía con una contraseña que nadie conoce.';

  @override
  String get usersLdapPasswordNote =>
      'Esta cuenta inicia sesión mediante el directorio (LDAP). Su contraseña reside allí y no se puede configurar desde aquí.';

  @override
  String get usersPasswordKeepHint =>
      'Deja este campo vacío para mantener la contraseña actual.';

  @override
  String get usersPasswordRulesHint =>
      'Al menos 8 caracteres, con mayúscula, minúscula, un dígito y un símbolo.';

  @override
  String get usersPasswordTooShort => 'Al menos 8 caracteres.';

  @override
  String get usersPasswordNoUppercase => 'Añade una letra mayúscula.';

  @override
  String get usersPasswordNoLowercase => 'Añade una letra minúscula.';

  @override
  String get usersPasswordNoDigit => 'Añade un dígito.';

  @override
  String get usersPasswordNoSpecial => 'Añade un símbolo.';

  @override
  String usersDeleteTitle(String username) {
    return '¿Eliminar $username?';
  }

  @override
  String get usersDeleteBody =>
      'Se eliminarán la cuenta, sus claves API y su estado de inicio de sesión. Esta acción no se puede deshacer.';

  @override
  String usersDeleteOwnsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Esta cuenta creó $count elementos',
      one: 'Esta cuenta creó 1 elemento',
    );
    return '$_temp0';
  }

  @override
  String get usersDeleteItemsToo => 'Eliminarlos también';

  @override
  String get usersDeleteItemsTooHint =>
      'Sus impresiones, elementos en cola y archivos se eliminarán con la cuenta.';

  @override
  String get usersDeleteItemsKeepHint =>
      'Sus impresiones, elementos en cola y archivos se conservarán sin propietario.';

  @override
  String get usersDeleteConfirm => 'Eliminar';

  @override
  String get usersErrLastAdmin =>
      'Este es el último administrador — el servidor debe conservar uno.';

  @override
  String get usersErrLastAdminDelete =>
      'No se puede eliminar al último administrador — el servidor se quedaría sin nadie que pueda gestionarlo.';

  @override
  String get usersErrLastAdminDeactivate =>
      'No se puede desactivar al último administrador — el servidor se quedaría sin nadie que pueda gestionarlo.';

  @override
  String get usersErrLastAdminRole =>
      'No se puede degradar al último administrador — el servidor se quedaría sin nadie que pueda gestionarlo.';

  @override
  String get usersErrSelfDelete =>
      'No puedes eliminar la cuenta con la que has iniciado sesión.';

  @override
  String get usersErrUsernameTaken => 'Ese nombre de usuario ya está en uso.';

  @override
  String get usersErrEmailTaken =>
      'Ese correo electrónico ya pertenece a otra cuenta.';

  @override
  String get usersErrLdapPassword =>
      'La contraseña de una cuenta de directorio (LDAP) no se puede configurar aquí.';

  @override
  String get usersErrEmailRequired =>
      'Este servidor requiere una dirección de correo electrónico para las cuentas nuevas.';

  @override
  String get usersErrPasswordRequired =>
      'Este servidor requiere una contraseña para las cuentas nuevas.';

  @override
  String get usersErrGroupsInvalid =>
      'Uno de los grupos ya no existe — vuelve a abrir el formulario.';

  @override
  String get groupsTitle => 'Grupos';

  @override
  String get groupsEmpty => 'No hay grupos en este servidor.';

  @override
  String get groupsNoDescription => 'Sin descripción';

  @override
  String get groupsSystemPill => 'Integrado';

  @override
  String get groupsSystemNote =>
      'Un grupo integrado no se puede renombrar y sus permisos son fijos — solo pueden cambiar sus miembros.';

  @override
  String groupsMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cuentas',
      one: '1 cuenta',
      zero: 'ninguna cuenta',
    );
    return '$_temp0';
  }

  @override
  String groupsPermissionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count permisos',
      one: '1 permiso',
      zero: 'ningún permiso',
    );
    return '$_temp0';
  }

  @override
  String get groupsMembersHeader => 'MIEMBROS';

  @override
  String get groupsNoMembers => 'No hay nadie en este grupo.';

  @override
  String get groupsAddMember => 'Añadir miembro';

  @override
  String groupsAddMemberTitle(String group) {
    return 'Añadir a $group';
  }

  @override
  String get groupsEveryoneIsIn =>
      'Todas las cuentas ya pertenecen a este grupo.';

  @override
  String get groupsRemoveMember => 'Quitar';

  @override
  String groupsRemoveMemberQuestion(String username, String group) {
    return '¿Quitar a $username de $group?';
  }

  @override
  String get groupsRemoveMemberBody =>
      'La cuenta se conserva y pierde lo que este grupo le otorgaba.';

  @override
  String get groupsCreate => 'Nuevo grupo';

  @override
  String get groupsCreateTitle => 'Nuevo grupo';

  @override
  String get groupsEditTitle => 'Editar grupo';

  @override
  String get groupsDelete => 'Eliminar grupo';

  @override
  String get groupsSaved => 'Grupo guardado';

  @override
  String get groupsDeleted => 'Grupo eliminado';

  @override
  String groupsDeleteQuestion(String group) {
    return '¿Eliminar $group?';
  }

  @override
  String get groupsDeleteBody =>
      'Los permisos que otorga desaparecerán con él.';

  @override
  String groupsDeleteBodyWithMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count cuentas pertenecen a él y se conservarán — solo perderán lo que este grupo les otorgaba.',
      one:
          '1 cuenta pertenece a él y se conservará — solo perderá lo que este grupo le otorgaba.',
    );
    return '$_temp0';
  }

  @override
  String get groupsFieldName => 'Nombre';

  @override
  String get groupsFieldDescription => 'Para qué sirve';

  @override
  String get groupsSystemFormNote =>
      'Grupo integrado: su nombre y permisos están fijados por el servidor. Aquí solo se puede modificar la descripción.';

  @override
  String get groupsPermissionsHeader => 'PERMISOS';

  @override
  String groupsPermissionsSelected(int count) {
    return '$count seleccionados';
  }

  @override
  String get groupsAdvancedPermissions => 'Administración del servidor';

  @override
  String get groupsAdvancedHint =>
      'Usuarios, claves API, ajustes, copias de seguridad — todo para lo que la propia aplicación no tiene pantalla.';

  @override
  String get serverSettingsMenu => 'Ajustes del servidor';

  @override
  String get serverSettingsTitle => 'Ajustes del servidor';

  @override
  String get serverSettingsQueueSubtitle =>
      'Programación, precalentamiento, mantenimiento de la cama caliente entre impresiones y la pregunta por el resultado';

  @override
  String get serverSettingsMaintenanceSubtitle =>
      'Tipos de tareas e intervalos por impresora';

  @override
  String get serverSettingsAdminSubtitle => 'Cuentas, grupos y claves API';

  @override
  String get serverSettingsCloudSubtitle =>
      'La cuenta de Bambu que utiliza el servidor para descargar';

  @override
  String get queueSettingsTitle => 'Cola y precalentamiento';

  @override
  String get queueSettingsReadOnlyApiKey =>
      'Una clave API nunca puede modificar los ajustes del servidor. Inicia sesión con una cuenta para cambiarlos.';

  @override
  String get queueSettingsReadOnlyPermission =>
      'Tu cuenta puede leer estos ajustes, pero no modificarlos.';

  @override
  String get queueSettingsUnavailable =>
      'Este servidor no proporciona ninguno de estos ajustes. O bien es más antiguo que ellos, o no se pudieron leer — desliza hacia abajo para reintentarlo.';

  @override
  String get queueSettingsQueueHeader => 'Cola';

  @override
  String get queueSettingsPlateClearTitle =>
      'Confirmar que la placa está vacía';

  @override
  String get queueSettingsPlateClearDesc =>
      'Tras una impresión, la impresora espera a que alguien confirme que la placa está vacía.';

  @override
  String get queueSettingsShortestFirstTitle => 'Trabajo más corto primero';

  @override
  String get queueSettingsShortestFirstDesc =>
      'Tomar el trabajo en espera más corto en lugar del que lleva más tiempo esperando.';

  @override
  String queueSettingsMaxUploads(int count) {
    return 'Archivos subidos al mismo tiempo: $count';
  }

  @override
  String get queueSettingsPreheatHeader => 'Precalentamiento';

  @override
  String get queueSettingsPreheatTitle => 'Precalentar antes de un trabajo';

  @override
  String get queueSettingsPreheatDesc =>
      'Calienta la cámara antes de enviar el archivo. Un trabajo en cola individual puede anularlo.';

  @override
  String queueSettingsPreheatMaxWait(String duration) {
    return 'Límite de espera de la cámara: $duration';
  }

  @override
  String queueSettingsPreheatSoak(String duration) {
    return 'Estabilización tras alcanzar la temperatura: $duration';
  }

  @override
  String get queueSettingsNoSoak => 'sin estabilización';

  @override
  String get queueSettingsPreheatOffNote =>
      'El precalentamiento está desactivado, por lo que los ajustes siguientes no tendrán efecto.';

  @override
  String get queueSettingsKeepWarmHeader => 'Mantenimiento del calor';

  @override
  String get queueSettingsKeepWarmTitle =>
      'Mantener la cama caliente entre impresiones';

  @override
  String get queueSettingsKeepWarmDesc =>
      'Hasta que alguien retire la impresión terminada, la cama permanece caliente para que el siguiente trabajo con cámara calefactada no empiece en frío. Se omite para PLA y PETG.';

  @override
  String queueSettingsKeepWarmTemp(int temp) {
    return 'Temperatura de la cama para calentar la cámara: $temp °C';
  }

  @override
  String queueSettingsKeepWarmMax(String duration) {
    return 'Tiempo máximo de mantenimiento de la cama: $duration';
  }

  @override
  String get queueSettingsMaxUploadsDesc =>
      'Antes de que comience un trabajo en cola, su archivo se envía a la impresora por FTP, lo que puede tardar minutos. Esto indica cuántas transferencias de este tipo se realizan a la vez; solo tiene efecto con varias impresoras.';

  @override
  String get queueSettingsPreheatMaxWaitDesc =>
      'Una X1C o P2S no tiene calentador de cámara — la cámara se calienta con la cama, lo que puede tardar 15–30 minutos. Tras este tiempo, la cola deja de esperar y pasa a la estabilización.';

  @override
  String get queueSettingsPreheatSoakDesc =>
      'Tiempo adicional a temperatura después de que la cámara la alcance, o tras agotarse la espera anterior. Cero lo omite.';

  @override
  String get queueSettingsKeepWarmTempDesc =>
      '90 mantiene el calor de la cámara en una impresora cerrada y activa los calentadores de cámara adicionales, que suelen encenderse con la cama a 80. Una temperatura de cama más alta definida en el archivo siempre tiene prioridad.';

  @override
  String get queueSettingsKeepWarmMaxDesc =>
      'Establécelo según el tiempo que tardas de forma realista en llegar a la impresora. Un tiempo demasiado corto solo provocará que la siguiente impresión deba estabilizarse desde frío; sin un límite, una placa sin retirar mantendría la cama caliente indefinidamente.';

  @override
  String get queueSettingsKeepWarmOffNote =>
      'El mantenimiento del calor está desactivado. La temperatura de la cama indicada arriba se sigue aplicando al precalentamiento.';

  @override
  String get adminTitle => 'Administración';

  @override
  String adminSignedInAs(String username) {
    return 'Sesión iniciada como $username';
  }

  @override
  String get adminUsersSubtitle =>
      'Quién tiene una cuenta y qué puede hacer cada uno';

  @override
  String get adminGroupsSubtitle =>
      'Conjuntos de permisos y quiénes los tienen';

  @override
  String get adminApiKeysSubtitle =>
      'Credenciales para todo lo que no sea esta aplicación';

  @override
  String get apiKeysTitle => 'Claves API';

  @override
  String get apiKeysEmpty => 'No se han emitido claves.';

  @override
  String get apiKeysCreate => 'Nueva clave';

  @override
  String get apiKeysCreateTitle => 'Nueva clave API';

  @override
  String get apiKeysEditTitle => 'Editar clave';

  @override
  String get apiKeysSaved => 'Clave guardada';

  @override
  String get apiKeysRevoke => 'Revocar';

  @override
  String get apiKeysRevoked => 'Clave revocada';

  @override
  String apiKeysRevokeQuestion(String name) {
    return '¿Revocar $name?';
  }

  @override
  String get apiKeysRevokeBody =>
      'Cualquier cosa que use esta clave dejará de funcionar de inmediato. Esta acción no se puede deshacer — habría que emitir una nueva clave.';

  @override
  String apiKeysLastUsed(String date) {
    return 'último uso el $date';
  }

  @override
  String get apiKeysNeverUsed => 'nunca usada';

  @override
  String get apiKeysDisabled => 'Desactivada';

  @override
  String get apiKeysExpired => 'Caducada';

  @override
  String apiKeysExpiresOn(String date) {
    return 'hasta el $date';
  }

  @override
  String apiKeysPrinterLimited(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impresoras',
      one: '1 impresora',
    );
    return '$_temp0';
  }

  @override
  String get apiKeysLegacy => 'Sin propietario';

  @override
  String get apiKeysFieldName => 'Nombre';

  @override
  String get apiKeysFieldNameHint =>
      'Qué servicio utiliza esta clave — “Home Assistant”, “SpoolBuddy”.';

  @override
  String get apiKeysFieldEnabled => 'Activa';

  @override
  String get apiKeysFieldEnabledHint =>
      'Desactivarla impide que la clave funcione sin eliminarla.';

  @override
  String get apiKeysScopesHeader => 'QUÉ PUEDE HACER';

  @override
  String get apiKeysScopesHint =>
      'Una clave nunca puede administrar cuentas, grupos, claves ni ajustes — el servidor deniega esto a todas las claves.';

  @override
  String get apiKeysPrintersHeader => 'IMPRESORAS';

  @override
  String get apiKeysAllPrinters => 'Todas las impresoras';

  @override
  String get apiKeysAllPrintersHint =>
      'Desactivado: elige con qué impresoras puede interactuar esta clave.';

  @override
  String get apiKeysExpiryHeader => 'CADUCIDAD';

  @override
  String get apiKeysNoExpiry => 'No caduca';

  @override
  String get apiKeysExpiryHint =>
      'Toca para elegir una fecha a partir de la cual la clave dejará de funcionar.';

  @override
  String get apiKeysExpiryClear => 'Sin caducidad';

  @override
  String get apiKeysCreatedTitle => 'Clave creada';

  @override
  String get apiKeysCreatedWarning =>
      'Cópiala ahora. El servidor solo guarda un hash — esta es la última vez que podrá mostrarse.';

  @override
  String get apiKeysCopy => 'Copiar';

  @override
  String get apiKeysCopied => 'Clave copiada';

  @override
  String get apiKeysCreatedDone => 'Listo';

  @override
  String get apiKeyScopeRead => 'Lectura de estado';

  @override
  String get apiKeyScopeReadHint =>
      'Impresoras, cola, archivo, biblioteca, estadísticas — solo lectura.';

  @override
  String get apiKeyScopeQueue => 'Cola';

  @override
  String get apiKeyScopeControl => 'Controlar impresoras';

  @override
  String get apiKeyScopeControlHint =>
      'Pausa, detención, temperaturas, AMS, enchufes inteligentes.';

  @override
  String get apiKeyScopeLibrary => 'Archivos';

  @override
  String get apiKeyScopeInventory => 'Filamentos';

  @override
  String get apiKeyScopeMaintenance => 'Mantenimiento';

  @override
  String get apiKeyScopeArchives => 'Archivo';

  @override
  String get apiKeyScopeProjects => 'Proyectos';

  @override
  String get apiKeyScopeCloud => 'Bambu Cloud';

  @override
  String get apiKeyScopeCloudHint =>
      'Consulta la nube en nombre de la cuenta que crea la clave. Requiere autenticación activada en el servidor.';

  @override
  String get apiKeyScopeEnergy => 'Precio de la energía';

  @override
  String get apiKeyScopeEnergyHint =>
      'El único valor de configuración que puede escribir una clave — para tarifas dinámicas.';

  @override
  String get apiKeyScopeNotifications => 'Enviar notificaciones';

  @override
  String get apiKeyScopeNotificationsHint =>
      'Permite que otra aplicación envíe un mensaje a los canales de notificación que aceptan mensajes de aplicaciones conectadas. El propietario de la clave también necesita permiso para gestionar las notificaciones.';

  @override
  String get printLogTitle => 'Registro de impresiones';

  @override
  String get printLogSearchHint => 'Buscar impresiones';

  @override
  String get printLogEmpty => 'Aún no hay impresiones registradas';

  @override
  String get printLogNoMatches => 'Ninguna impresión coincide con tus filtros';

  @override
  String get printLogLoadFailed =>
      'No se ha podido cargar el registro de impresiones';

  @override
  String get printLogFilters => 'Filtros';

  @override
  String get printLogFilterPrinter => 'Impresora';

  @override
  String get printLogFilterUser => 'Usuario';

  @override
  String get printLogFilterStatus => 'Estado';

  @override
  String get printLogFilterDates => 'Rango de fechas';

  @override
  String get printLogAnyPrinter => 'Cualquier impresora';

  @override
  String get printLogAnyUser => 'Cualquier usuario';

  @override
  String get printLogAnyStatus => 'Cualquier estado';

  @override
  String get printLogNoUser => 'Sin usuario';

  @override
  String get printLogOrphan => 'Archivo eliminado';

  @override
  String printLogShowing(int loaded, int total) {
    return '$loaded de $total';
  }

  @override
  String get printLogLoadMore => 'Cargar más';

  @override
  String get printLogSort => 'Ordenar por';

  @override
  String get printLogSortDate => 'Fecha';

  @override
  String get printLogSortName => 'Nombre';

  @override
  String get printLogSortPrinter => 'Impresora';

  @override
  String get printLogSortUser => 'Usuario';

  @override
  String get printLogSortStatus => 'Estado';

  @override
  String get printLogSortDuration => 'Duración';

  @override
  String get printLogSortFilament => 'Filamento usado';

  @override
  String get printLogSortCost => 'Coste';

  @override
  String get printLogSortEnergy => 'Energía';

  @override
  String get printLogSortDirection => 'Dirección';

  @override
  String get printLogSortDescending => 'Descendente';

  @override
  String get printLogSortAscending => 'Ascendente';

  @override
  String get printLogStatusCompleted => 'Completada';

  @override
  String get printLogStatusFailed => 'Fallida';

  @override
  String get printLogStatusStopped => 'Detenida';

  @override
  String get printLogStatusCancelled => 'Cancelada';

  @override
  String get printLogStatusSkipped => 'Omitida';

  @override
  String get printLogStatusAborted => 'Abortada';

  @override
  String printLogEnergy(String value) {
    return '$value kWh';
  }

  @override
  String get printLogClassifyTitle => 'Clasificar esta impresión';

  @override
  String get printLogDetailStarted => 'Inicio';

  @override
  String get printLogDetailFinished => 'Fin';

  @override
  String get printLogDetailDuration => 'Duración';

  @override
  String get printLogDetailFilament => 'Filamento';

  @override
  String get printLogDetailCost => 'Coste';

  @override
  String get printLogDetailEnergy => 'Energía';

  @override
  String get printLogFailureCause => 'Causa del fallo';

  @override
  String get printLogNoClassification => 'Sin clasificar';

  @override
  String get printLogStatusLabel => 'Estado';

  @override
  String get printLogCountsAsFailure =>
      'Contabilizado como fallo — esta impresión y su causa aparecerán en el análisis de fallos.';

  @override
  String get printLogNotCountedAsFailure =>
      'No contabilizado como fallo, por lo que la causa queda fuera del análisis de fallos.';

  @override
  String printLogStatusOneWay(String status) {
    return 'Este servidor no puede restablecer el estado “$status”. Si lo cambias, se perderá definitivamente.';
  }

  @override
  String get printLogSave => 'Guardar';

  @override
  String get printLogSaveFailed => 'No se ha podido guardar la clasificación';

  @override
  String get printLogDelete => 'Eliminar impresión';

  @override
  String get printLogDeleteTitle => '¿Eliminar esta impresión?';

  @override
  String get printLogDeleteBody =>
      'Se eliminará del registro, y su filamento, coste y tiempo desaparecerán de las estadísticas. El archivo al que apunta se conservará.';

  @override
  String get printLogDeleteFailed => 'No se ha podido eliminar la impresión';

  @override
  String get printLogClear => 'Vaciar registro de impresiones';

  @override
  String get printLogClearTitle => '¿Vaciar todo el registro de impresiones?';

  @override
  String printLogClearBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se eliminarán las $count impresiones',
      one: 'Se eliminará la única impresión del registro',
    );
    return '$_temp0 — las de todos, no solo las tuyas — y su filamento, coste y tiempo desaparecerán de las estadísticas. Los archivos y la cola quedarán intactos. Esta acción no se puede deshacer.';
  }

  @override
  String get printLogClearBodyFiltered =>
      'Se eliminarán todas las impresiones del registro — las de todos, no solo las tuyas, y el filtro aplicado no las limita — y su filamento, coste y tiempo desaparecerán de las estadísticas. Los archivos y la cola quedarán intactos. Esta acción no se puede deshacer.';

  @override
  String printLogCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impresiones eliminadas',
      one: '$count impresión eliminada',
    );
    return '$_temp0';
  }

  @override
  String get printLogClearFailed =>
      'No se ha podido vaciar el registro de impresiones';

  @override
  String get failureReasonAdhesion => 'Fallo de adherencia';

  @override
  String get failureReasonSpaghetti => 'Espagueti / impresión desprendida';

  @override
  String get failureReasonLayerShift => 'Desplazamiento de capas';

  @override
  String get failureReasonCloggedNozzle => 'Boquilla atascada';

  @override
  String get failureReasonFilamentRunout => 'Fin de filamento';

  @override
  String get failureReasonWarping => 'Deformación (warping)';

  @override
  String get failureReasonStringing => 'Hilos (stringing)';

  @override
  String get failureReasonUnderExtrusion => 'Subextrusión';

  @override
  String get failureReasonPowerFailure => 'Corte de corriente';

  @override
  String get failureReasonUserCancelled => 'Cancelada por el usuario';

  @override
  String get failureReasonOther => 'Otro';

  @override
  String get failureReasonUnknown => 'Desconocido';

  @override
  String get appSettingsMenu => 'Ajustes de la app';

  @override
  String get appSettingsTitle => 'Ajustes de la app';

  @override
  String get appearanceTitle => 'Apariencia';

  @override
  String get appearanceAccent => 'Color de acento';

  @override
  String get appearanceAccentBambuddy => 'Verde Bambuddy';

  @override
  String get appearanceAccentSystem => 'Sistema (Material You)';

  @override
  String get appearanceAccentBlue => 'Azul';

  @override
  String get appearanceAccentPurple => 'Morado';

  @override
  String get appearanceAccentOrange => 'Naranja';

  @override
  String get appearanceAccentPink => 'Rosa';

  @override
  String get appearanceAccentGraphite => 'Grafito';

  @override
  String get appearanceMode => 'Tema';

  @override
  String get appearanceModeSystem => 'Sistema';

  @override
  String get appearanceModeLight => 'Claro';

  @override
  String get appearanceModeDark => 'Oscuro';

  @override
  String get appSettingsPhone => 'Teléfono';

  @override
  String get appSettingsLabelPrinter => 'Impresora';

  @override
  String get watchSettingsTitle => 'Reloj';

  @override
  String get watchThemeFromFace => 'Tema de la esfera';

  @override
  String get watchThemeFromFaceDesc =>
      'Wear OS 6 o posterior. Si la esfera no da colores, el reloj usa el tema del teléfono.';

  @override
  String get watchThemeFromPhone => 'Tema del teléfono';

  @override
  String get watchThemeFromPhoneDesc =>
      'El mismo color de acento que en esta app.';

  @override
  String get appSettingsNotificationsSubtitle =>
      'Qué eventos envían una notificación y con qué umbrales';

  @override
  String get collapsePrinterCardsTitle => 'Tarjetas de impresora contraídas';

  @override
  String get collapsePrinterCardsDesc =>
      'Las tarjetas se abren mostrando solo el nombre, el estado y el progreso de impresión. Cualquier tarjeta se puede seguir expandiendo.';

  @override
  String get printerCardExpand => 'Expandir tarjeta';

  @override
  String get printerCardCollapse => 'Contraer tarjeta';

  @override
  String get ordersTitle => 'Pedidos por lotes';

  @override
  String get ordersEmpty => 'No hay pedidos con este estado.';

  @override
  String get ordersFilterActive => 'Activos';

  @override
  String get ordersFilterCompleted => 'Completados';

  @override
  String get ordersFilterCancelled => 'Cancelados';

  @override
  String get ordersFilterAll => 'Todos';

  @override
  String get ordersStatusActive => 'Activo';

  @override
  String get ordersStatusCompleted => 'Completado';

  @override
  String get ordersStatusCancelled => 'Cancelado';

  @override
  String get ordersStatusUnknown => 'Estado desconocido';

  @override
  String get ordersGroupingOnly => 'Solo agrupación';

  @override
  String ordersBy(String name) {
    return 'Añadido por $name';
  }

  @override
  String ordersDue(String date) {
    return 'Vence el $date';
  }

  @override
  String ordersProgress(int completed, int total) {
    return '$completed de $total hechos';
  }

  @override
  String ordersPrinting(int count) {
    return '$count imprimiendo';
  }

  @override
  String ordersPending(int count) {
    return '$count en espera';
  }

  @override
  String ordersFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fallidos',
      one: '1 fallido',
    );
    return '$_temp0';
  }

  @override
  String ordersOwed(int count) {
    return '$count pendientes';
  }

  @override
  String ordersCostSoFar(String amount) {
    return '$amount hasta ahora';
  }

  @override
  String ordersStrandedNotice(int runs, int owed) {
    return 'No se pueden encolar $runs de $owed impresiones pendientes: encola su placa una vez desde el archivo.';
  }

  @override
  String get ordersStrandedPlate =>
      'Encola esta placa una vez desde el archivo';

  @override
  String ordersPlateProgress(int completed, int target) {
    return '$completed de $target';
  }

  @override
  String get ordersWholeFile => 'Archivo completo';

  @override
  String ordersDispatchRemaining(int count) {
    return 'Encolar pendientes ($count)';
  }

  @override
  String get ordersDispatchPlate => 'Encolar pendientes';

  @override
  String ordersDispatched(String name) {
    return 'Se encolaron las impresiones pendientes de $name';
  }

  @override
  String get ordersCancel => 'Cancelar pedido';

  @override
  String get ordersCancelTitle => '¿Cancelar este pedido?';

  @override
  String get ordersCancelBody =>
      'Las impresiones que esperan en la cola se cancelan y el pedido deja de pedir lo que no se ha producido. Una impresión en curso continúa.';

  @override
  String get ordersCancelled => 'Pedido cancelado';

  @override
  String get ordersUngroup => 'Desagrupar';

  @override
  String get ordersUngroupTitle => '¿Desagrupar este lote?';

  @override
  String get ordersUngroupBody =>
      'Sus elementos siguen en la cola como trabajos sueltos.';

  @override
  String get ordersUngroupOrderBody =>
      'Sus elementos siguen en la cola como trabajos sueltos. Cuando no quede ninguno en él, el pedido se elimina con sus objetivos y su progreso; los elementos de otros usuarios que no puedes cambiar lo mantienen.';

  @override
  String ordersUngrouped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos desagrupados',
      one: '1 elemento desagrupado',
      zero: 'Nada que desagrupar',
    );
    return '$_temp0';
  }

  @override
  String ordersErrStranded(String plates) {
    return 'De $plates no queda ninguna impresión en cola ni terminada de la que copiar los ajustes. Encola la placa una vez desde el archivo y el resto desde aquí.';
  }

  @override
  String get ordersErrCancelled => 'Este pedido está cancelado.';

  @override
  String get ordersErrGone => 'Este pedido ya no existe.';

  @override
  String queueInBatch(String name) {
    return 'Lote: $name';
  }

  @override
  String get orderEditTitle => 'Editar pedido';

  @override
  String get orderEditSave => 'Guardar';

  @override
  String get orderEditName => 'Nombre';

  @override
  String get orderEditErrName => 'El pedido necesita un nombre.';

  @override
  String get orderEditDue => 'Fecha límite';

  @override
  String get orderEditDueNone => 'Sin fecha límite';

  @override
  String get orderEditDueHint =>
      'El servidor puede cambiar la fecha límite, pero no quitarla.';

  @override
  String get orderEditProject => 'Proyecto';

  @override
  String get orderEditProjectNone => 'Sin proyecto';

  @override
  String get orderEditProjectHint =>
      'El servidor puede mover un pedido a otro proyecto, pero no sacarlo de uno.';

  @override
  String get orderEditNotes => 'Notas';

  @override
  String get orderEditTargets => 'Impresiones por placa';

  @override
  String get orderEditTargetsHint =>
      'Bajar un objetivo no cancela las impresiones ya en cola; un objetivo de 0 deja la placa como no necesaria.';

  @override
  String orderEditPlateDone(int count) {
    return 'Hechas hasta ahora: $count';
  }

  @override
  String get orderEditSaved => 'Pedido guardado';

  @override
  String get orderEditErrNothingAsked =>
      'Al menos una placa necesita un objetivo mayor que 0.';

  @override
  String get orderEditErrProject => 'Ese proyecto ya no existe.';

  @override
  String get ordersEdit => 'Editar';

  @override
  String get ordersReopen => 'Reabrir pedido';

  @override
  String get ordersReopened => 'Pedido reabierto';

  @override
  String get ordersGroup => 'Agrupar elementos de la cola';

  @override
  String get ordersGroupName => 'Nombre del lote';

  @override
  String get ordersGroupHint =>
      'Elige al menos dos trabajos en espera que aún no estén en un lote.';

  @override
  String get ordersGroupEmpty =>
      'Nada que agrupar: hay menos de dos trabajos en espera fuera de un lote.';

  @override
  String get ordersGroupConfirm => 'Agrupar';

  @override
  String ordersGrouped(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trabajos agrupados como $name',
      one: '1 trabajo agrupado como $name',
    );
    return '$_temp0';
  }

  @override
  String ordersPlateDispatched(String plate, String name) {
    return 'Se encolaron las impresiones pendientes de $plate ($name)';
  }

  @override
  String get queueEditCopies => 'Copias';

  @override
  String get queueEditCopiesHint => 'Las copias se encolan como un solo lote.';

  @override
  String get queueEditCopiesOrder =>
      'Se crea un pedido: una copia fallida puede volver a encolarse desde Pedidos por lotes.';

  @override
  String get ordersGroupedNone => 'No se pudo agrupar ningún trabajo.';

  @override
  String get orderEditTargetLess => 'Una impresión menos';

  @override
  String get orderEditTargetMore => 'Una impresión más';

  @override
  String get queueEditOrderRefused =>
      'No se pudo crear el pedido, así que las copias se encolaron como un lote simple.';

  @override
  String get inventoryQuantityLess => 'Una bobina menos por añadir';

  @override
  String get inventoryQuantityMore => 'Una bobina más por añadir';

  @override
  String get outcomeGoodPart => 'Pieza buena';

  @override
  String get outcomeRejected => 'Rechazada';

  @override
  String get outcomeAwaiting => 'Veredicto pendiente';

  @override
  String get outcomeNotRecorded => 'Sin veredicto registrado';

  @override
  String get outcomeSourceDialog => 'Registrado en la aplicación.';

  @override
  String get outcomeSourceLink => 'Registrado con un enlace de un toque.';

  @override
  String get outcomeSourcePlateClear => 'Registrado al despejar la cama.';

  @override
  String get outcomeSourcePrinterCard =>
      'Registrado desde la tarjeta de la impresora.';

  @override
  String get outcomeSourceApi => 'Registrado a través de la API.';

  @override
  String get outcomeSourceReaction => 'Registrado con una reacción en el chat.';

  @override
  String get outcomeTitle => '¿Cómo ha salido su impresión?';

  @override
  String get outcomeGood => 'Buena';

  @override
  String get outcomeReject => 'Rechazar';

  @override
  String get outcomeLater => 'Preguntar más tarde';

  @override
  String get outcomeClear => 'Quitar el veredicto';

  @override
  String get outcomeRejectReason => 'Motivo del rechazo (opcional)';

  @override
  String get outcomeNoReason => 'Sin motivo';

  @override
  String get outcomeSaveReject => 'Guardar';

  @override
  String get outcomeRejectAndReprint => 'Imprimir de nuevo';

  @override
  String get outcomeSavedGood => 'Marcada como pieza buena';

  @override
  String get outcomeSavedReject => 'Marcada como rechazada';

  @override
  String get outcomeCleared => 'Veredicto eliminado';

  @override
  String get outcomeUnsupported =>
      'El servidor no guardó el veredicto. Actualice el servidor para registrar el resultado de las impresiones.';

  @override
  String get queueOptConfirmOutcome => 'Preguntar el resultado';

  @override
  String get queueOptConfirmOutcomeDesc =>
      'Preguntar si la impresión ha salido bien después de completarse';

  @override
  String get queueSettingsOutcomeHeader => 'Resultado de la impresión';

  @override
  String get queueSettingsOutcomeDefaultTitle =>
      'Preguntar el resultado de las impresiones nuevas';

  @override
  String get queueSettingsOutcomeDefaultDesc =>
      'Los trabajos nuevos preguntan por su resultado de forma predeterminada: en el formulario de impresión, donde cada trabajo aún puede cambiarlo, y donde no hay formulario, como al añadir varios archivos a la cola o en una ejecución de pipeline.';

  @override
  String get queueSettingsOutcomeExternalTitle =>
      'Preguntar también por impresiones iniciadas fuera de Bambuddy';

  @override
  String get queueSettingsOutcomeExternalDesc =>
      'Una impresión iniciada en la impresora, en Bambu Studio o en Bambu Handy que Bambuddy archiva también recibe la pregunta por el resultado.';

  @override
  String get queueSettingsOutcomePlateClearTitle =>
      'Contar impresiones sin responder como buenas al confirmar la placa vacía';

  @override
  String get queueSettingsOutcomePlateClearDesc =>
      'Cuando alguien confirma que la placa está vacía —o, si esa confirmación está desactivada, cuando el siguiente trabajo de la cola se envía a esta impresora—, una impresión terminada que sigue esperando su veredicto se registra como pieza buena. Un enlace de notificación abierto después solo muestra el resultado registrado.';

  @override
  String get notifEvtOutcome => 'Pregunta por el resultado';

  @override
  String get notifEvtOutcomeDesc =>
      'Cuando termina una impresión que pregunta por su resultado: responda «Buena» o «Rechazar» desde la notificación';

  @override
  String get notifEvtBilling => 'Problemas de facturación';

  @override
  String get notifEvtBillingDesc =>
      'Cuando el servidor detiene una impresión no autorizada o no puede cobrar una terminada';

  @override
  String get notifBillingKillTitle => 'Impresión no autorizada detenida';

  @override
  String notifBillingKillBody(String printer, String filename) {
    return 'El interruptor de seguridad de facturación detuvo una impresión no autorizada en $printer: $filename';
  }

  @override
  String get notifBillingChargeTitle => 'Falló la facturación';

  @override
  String notifBillingChargeBody(String printer, String filename) {
    return 'Falló la facturación de $filename en $printer. Se conservó la reserva de presupuesto; revisa los registros del servidor.';
  }

  @override
  String get notifBillingUnknownFile => 'archivo desconocido';

  @override
  String outcomeNotifTitle(String name) {
    return '¿Cómo ha salido $name?';
  }

  @override
  String get outcomeNotifBody =>
      'Responda aquí o toque para ver primero la foto del acabado.';

  @override
  String get queueOptConfirmOutcomeSticky =>
      'Esta impresión ya pregunta por su resultado, y también cada reimpresión';

  @override
  String get wallModeTitle => 'Modo pared';

  @override
  String get wallModeExit => 'Salir del modo pared';

  @override
  String get wallKeepAwakeTitle => 'Mantener la pantalla encendida';

  @override
  String get wallKeepAwakeDesc =>
      'La pantalla se mantiene encendida mientras el modo pared está abierto. Si se desactiva, se aplica el tiempo de espera de pantalla del dispositivo.';

  @override
  String get wallPanelFarm => 'Granja';

  @override
  String get wallPanelSettings => 'Ajustes';

  @override
  String get wallPanelExpand => 'Desplegar panel';

  @override
  String get wallPanelCollapse => 'Plegar panel';

  @override
  String get wallErrorsTitle => 'Errores';

  @override
  String get wallNoFaults => 'Sin errores activos';

  @override
  String wallQueueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count en la cola',
      one: '1 en la cola',
    );
    return '$_temp0';
  }

  @override
  String get wallLivePaused => 'Directo en pausa';

  @override
  String get wallLiveCameraTitle => 'Cámara en directo';

  @override
  String get wallLiveCameraDesc =>
      'Si se desactiva, cada mosaico muestra solo el estado de la impresora y no abre la cámara.';

  @override
  String get wallPrintersTitle => 'Impresoras en la pared';

  @override
  String get wallAllHidden =>
      'Todas las impresoras están ocultas en esta pared — muéstralas en los ajustes.';

  @override
  String get controllerTitle => 'Controlador';

  @override
  String get controllerExit => 'Salir del controlador';

  @override
  String get controllerSwitchPrinter => 'Cambiar de impresora';

  @override
  String get controllerTabOverview => 'Resumen';

  @override
  String get controllerPrinterGone =>
      'Esta impresora ya no está en el servidor.';

  @override
  String get controllerLiveBadge => 'EN VIVO';

  @override
  String get controllerPreviewBadge => 'VISTA PREVIA DEL ARCHIVO';

  @override
  String get controllerNoPreview => 'Sin vista previa';

  @override
  String get controllerPower => 'Alimentación';

  @override
  String get controllerTabHeat => 'Calor';

  @override
  String get controllerNoChamberHeater => 'Sin calefactor de cámara';

  @override
  String get controllerMoveLocked =>
      'Los ejes están bloqueados durante la impresión';

  @override
  String get controllerTabFilament => 'Filamento';

  @override
  String get controllerTabFiles => 'Archivos';

  @override
  String get controllerTabPrints => 'Impresiones';

  @override
  String controllerQueueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trabajos',
      one: '1 trabajo',
      zero: 'Sin trabajos',
    );
    return '$_temp0';
  }

  @override
  String get controllerQueueEmpty => 'Ningún trabajo espera a esta impresora';

  @override
  String get controllerQueueCrossModel =>
      'Este trabajo tiene impresoras alternativas y empieza en la primera libre.';

  @override
  String get controllerQueueNoStart =>
      'Su cuenta no puede iniciar este trabajo.';

  @override
  String get controllerArchiveEmpty => 'Esta impresora aún no ha impreso nada';

  @override
  String get controllerArchiveLoadingMore => 'Cargando impresiones anteriores…';

  @override
  String get controllerFileNotSliced => 'Sin laminar';

  @override
  String get controllerFileReasonNotSliced =>
      'Solo se pueden imprimir archivos laminados.';

  @override
  String controllerFileReasonModel(String model) {
    return 'Laminado para $model, que esta impresora no admite.';
  }

  @override
  String get controllerFilesReadOnly => 'Esta carpeta es de solo lectura.';

  @override
  String get controllerPrintTitle => 'Preparar impresión';

  @override
  String get controllerPrintNow => 'Ahora';

  @override
  String get controllerPrintNowAction => 'Imprimir ahora';

  @override
  String controllerPrintAutoMatched(String printer) {
    return 'Asignado automáticamente a $printer';
  }

  @override
  String get controllerPrintManualMapping => 'Asignación manual';

  @override
  String get controllerPrintResetMapping => 'Volver a automático';

  @override
  String get controllerPrintNotLoaded => 'No cargado';

  @override
  String controllerPrintUnmapped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filamentos no tienen ranura compatible',
      one: '1 filamento no tiene ranura compatible',
    );
    return '$_temp0';
  }

  @override
  String get controllerPrintBusy =>
      'La impresora está ocupada. El trabajo empieza cuando quede libre.';

  @override
  String get controllerPrintOffline =>
      'La impresora está sin conexión. El trabajo espera a que vuelva.';

  @override
  String get controllerPrintJob => 'Trabajo';

  @override
  String get controllerPrintOptions => 'Opciones';

  @override
  String get controllerPrintMore => 'Más';

  @override
  String get controllerPrintMoreTitle => 'Más opciones';

  @override
  String controllerPrintCostCenter(String name) {
    return 'Centro de costes: $name';
  }

  @override
  String get controllerPrintNoCostCenter =>
      'Sin centro de costes para imprimir';

  @override
  String get controllerPrintCostCentersRefused =>
      'Este acceso no ve los centros de costes';

  @override
  String get controllerPrintChamber => 'Cámara objetivo';

  @override
  String controllerPrintWrongModel(String model, String printer) {
    return 'Laminado para $model; esta impresora es una $printer.';
  }

  @override
  String get controllerExtruder => 'Extrusor';

  @override
  String get controllerEditSlot => 'Editar ranura';

  @override
  String get controllerTouchToWake => 'Toca para activar';

  @override
  String get controllerPrintPaused => 'Impresión en pausa';

  @override
  String get controllerTabSettings => 'Ajustes';

  @override
  String get controllerSaverTitle => 'Salvapantallas';

  @override
  String get controllerSaverAfter => 'Se activa tras';

  @override
  String get controllerSaverNever => 'Nunca';

  @override
  String get controllerSaverNeverTitle => '¿No atenuar nunca la pantalla?';

  @override
  String get controllerSaverNeverBody =>
      'Una imagen que nunca se mueve puede quedar marcada en la pantalla, sobre todo en OLED. Desactiva el salvapantallas solo si aceptas ese riesgo.';

  @override
  String get controllerSaverNeverConfirm => 'Desactivar';

  @override
  String get controllerSaverBrightness => 'Brillo';

  @override
  String get controllerSaverBrightnessHint =>
      'Brillo de la pantalla mientras el salvapantallas está activo';

  @override
  String get controllerWakeOnWarnings => 'Activar con avisos';

  @override
  String get controllerWakeOnWarningsHint =>
      'Los errores que pausan la impresión siempre lo activan.';

  @override
  String get controllerSaverPreview => 'Vista previa';

  @override
  String get controllerDisplayTitle => 'Pantalla';

  @override
  String get controllerKeepAwakeHint =>
      'El teléfono no apagará la pantalla. El salvapantallas sigue funcionando.';

  @override
  String get controllerLiveCameraHint =>
      'Desactivada, muestra la vista previa del archivo.';

  @override
  String get controllerKeepAwake => 'Pantalla siempre encendida';

  @override
  String get controllerSaverNeedsAwake =>
      'Sin esta opción, el salvapantallas no funciona.';

  @override
  String get inventorySuppliersTitle => 'Proveedores';

  @override
  String get inventorySuppliersHint =>
      'Los proveedores son las tiendas donde compras el filamento, no la marca que lo fabricó. Asígnalos a una bobina en su formulario; un proveedor que siga asignado a una bobina no se puede eliminar.';

  @override
  String get inventorySuppliersEmpty => 'Aún no hay proveedores';

  @override
  String get inventorySuppliersLoadFailed =>
      'No se pudieron cargar los proveedores';

  @override
  String get inventorySupplierAdd => 'Añadir';

  @override
  String get inventorySupplierNew => 'Nuevo proveedor';

  @override
  String get inventorySupplierEdit => 'Editar proveedor';

  @override
  String get inventorySupplierFieldName => 'Nombre';

  @override
  String get inventorySupplierFieldWebsite => 'Sitio web';

  @override
  String get inventorySupplierFieldCustomerNumber => 'Tu número de cliente';

  @override
  String inventorySupplierCustomerNumberValue(String number) {
    return 'N.º de cliente $number';
  }

  @override
  String get inventorySupplierNameSeparator =>
      'El nombre no puede contener punto y coma';

  @override
  String get inventorySupplierNameTaken =>
      'Ya existe un proveedor con este nombre';

  @override
  String get inventorySupplierSaved => 'Proveedor guardado';

  @override
  String get inventorySupplierDeleted => 'Proveedor eliminado';

  @override
  String inventorySupplierDeleteTitle(String name) {
    return '¿Eliminar $name?';
  }

  @override
  String get inventorySupplierDeleteBody =>
      'Se quita de la lista de proveedores.';

  @override
  String inventorySupplierInUse(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Asignado a $count bobinas: quítalo primero de ellas',
      one: 'Asignado a 1 bobina: quítalo primero de ella',
    );
    return '$_temp0';
  }

  @override
  String get inventorySupplierInUseUnknown =>
      'Sigue asignado a una bobina: quítalo primero de ella';

  @override
  String get inventorySupplierBoughtHere => 'Comprada aquí';

  @override
  String inventorySupplierArticleValue(String number) {
    return 'Ref. $number';
  }

  @override
  String inventorySupplierQuotedPrice(String price) {
    return 'ofertado a $price/kg';
  }

  @override
  String get inventorySupplierLinksHint =>
      'Dónde se puede comprar este producto. Marca la tienda donde compraste esta bobina.';

  @override
  String get inventoryBulkSupplierLinksHint =>
      'Se añaden a cada bobina seleccionada y se mantienen los proveedores que ya tiene. “Comprada aquí” sustituye a la tienda donde se compró.';

  @override
  String get inventorySupplierAssign => 'Añadir proveedor';

  @override
  String get inventorySupplierUnassign => 'Quitar de esta bobina';

  @override
  String get inventorySupplierFieldArticle => 'N.º de artículo';

  @override
  String get inventorySupplierFieldQuotedPrice => 'Precio ofertado/kg';

  @override
  String get inventorySupplierNoneLeft =>
      'Todos los proveedores ya están en esta bobina';

  @override
  String get statsBySupplier => 'Por proveedor';

  @override
  String get statsBySupplierHint =>
      'Filamento consumido de las bobinas compradas a cada proveedor y su coste. Las existencias cuentan las bobinas activas y no dependen del rango de fechas.';

  @override
  String get statsBySupplierFailed =>
      'No se pudieron cargar los datos de proveedores';

  @override
  String get statsByMaterialNumber => 'Por número de material';

  @override
  String get statsByMaterialNumberHint =>
      'Filamento consumido de las bobinas con el mismo número de material y su coste. Las existencias cuentan las bobinas activas y no dependen del rango de fechas.';

  @override
  String get statsByMaterialNumberFailed =>
      'No se pudieron cargar los datos por número de material';

  @override
  String statsSupplierDetail(String spools, String remaining, String cost) {
    return '$spools · $remaining en existencias · coste $cost';
  }

  @override
  String get inventoryDetailSlot => 'Ranura';

  @override
  String get inventoryDetailNotLoaded => 'No cargada';

  @override
  String get inventoryDetailConsumedSinceReset => 'Consumido desde el reinicio';

  @override
  String get inventoryLastDried => 'Último secado';

  @override
  String get inventoryLastDriedNow => 'Ahora';

  @override
  String get inventoryLastDriedHelp =>
      'Se rellena tras un secado en el AMS. Indícalo a mano para una bobina secada en otro sitio.';

  @override
  String inventorySupplierArchivedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivadas',
      one: '$count archivada',
    );
    return '$_temp0';
  }

  @override
  String get timeJustNow => 'Ahora mismo';

  @override
  String get timeNow => 'Ahora';

  @override
  String timeMinutesAgo(int count) {
    return 'hace $count min';
  }

  @override
  String timeInMinutes(int count) {
    return 'en $count min';
  }

  @override
  String timeHoursAgo(int count) {
    return 'hace $count h';
  }

  @override
  String timeInHours(int count) {
    return 'en $count h';
  }

  @override
  String timeDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'hace $count días',
      one: 'hace 1 día',
    );
    return '$_temp0';
  }

  @override
  String timeInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'en $count días',
      one: 'en 1 día',
    );
    return '$_temp0';
  }

  @override
  String get queueHistory => 'Historial';

  @override
  String queueItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos',
      one: '1 elemento',
    );
    return '$_temp0';
  }

  @override
  String get queueHistoryEmpty =>
      'Aún no hay historial. Aquí aparecerán las impresiones completadas, canceladas y fallidas.';

  @override
  String get queueHistoryShowMore => 'Mostrar más';

  @override
  String queueHistoryShowing(int shown, int total) {
    return 'Mostrando $shown de $total';
  }

  @override
  String get queueHistorySort => 'Orden';

  @override
  String get queueHistorySortDate => 'Por fecha';

  @override
  String get queueHistorySortName => 'Por nombre';

  @override
  String get queueHistorySortPrinter => 'Por impresora';

  @override
  String get queueHistoryNewestFirst => 'Más recientes primero';

  @override
  String get queueHistoryOldestFirst => 'Más antiguos primero';

  @override
  String get queueHistoryClear => 'Borrar el historial';

  @override
  String get queueHistoryClearTitle => '¿Borrar el historial?';

  @override
  String queueHistoryClearMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Quitar los $count elementos del historial?',
      one: '¿Quitar 1 elemento del historial?',
    );
    return '$_temp0';
  }

  @override
  String queueHistoryCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se borraron $count elementos del historial.',
      one: 'Se borró 1 elemento del historial.',
    );
    return '$_temp0';
  }

  @override
  String queueHistoryKeptForOrders(int kept) {
    return 'Se conservan $kept que los pedidos todavía necesitan.';
  }

  @override
  String get queueHistoryClearFailed => 'No se pudo borrar el historial.';

  @override
  String get queueHistoryNoClear =>
      'No tienes permiso para borrar todo el historial';

  @override
  String get queueHistoryRequeue => 'Volver a encolar';

  @override
  String get queueHistoryNoRequeue =>
      'No tienes permiso para volver a encolar elementos';

  @override
  String get queueHistoryRemove => 'Quitar';

  @override
  String get queueHistoryNoRemove =>
      'No tienes permiso para quitar este elemento';

  @override
  String get queueHistoryRemoveTitle => '¿Quitar del historial?';

  @override
  String queueHistoryRemoveMessage(String name) {
    return '¿Quitar «$name» del historial de la cola?';
  }

  @override
  String queueHistoryAddedBy(String name) {
    return 'Añadido por $name';
  }

  @override
  String get queueHistoryBatch => 'Lote';

  @override
  String get queueHistoryRemoved => 'Elemento de la cola eliminado';

  @override
  String get queueHistoryKeptForOrder =>
      'Cancelado en lugar de eliminado: es la única impresión desde la que el pedido puede volver a encolar esta placa';

  @override
  String get queueBillingUseWeb =>
      'Este servidor tiene la facturación activada, así que cada trabajo necesita un centro de costes que esta acción no puede asignar. Abre el trabajo en la app para elegir uno, o usa Bambuddy en el navegador.';

  @override
  String get financeMenu => 'Finanzas';

  @override
  String get financeTitle => 'Finanzas';

  @override
  String get financeBalance => 'Saldo de la cuenta personal';

  @override
  String get financeMyCostCenters => 'Mis centros de costes';

  @override
  String get financeNoCostCenters => 'No se encontraron centros de costes.';

  @override
  String financeAccountBalance(String amount) {
    return 'Saldo de la cuenta: $amount';
  }

  @override
  String get financeUnlimited => 'Ilimitado';

  @override
  String get financeBudgetMonthly => 'Presupuesto mensual';

  @override
  String get financeBudgetTotal => 'Presupuesto total';

  @override
  String get financeBudgetNone => 'Sin presupuesto';

  @override
  String get financeRecentTransactions => 'Transacciones recientes';

  @override
  String get financeType => 'Tipo';

  @override
  String get financeAllTypes => 'Todos los tipos';

  @override
  String get financeCostCenter => 'Centro de costes';

  @override
  String get financeAllCostCenters => 'Todos los centros de costes';

  @override
  String get financeTypePrintCharge => 'Cargo de impresión';

  @override
  String get financeTypeDeposit => 'Ingreso';

  @override
  String get financeTypeWithdraw => 'Retirada';

  @override
  String get financeTypeAdjustment => 'Ajuste';

  @override
  String get financeNoTransactions => 'No hay transacciones.';

  @override
  String get financeNoTransactionsForFilter =>
      'Ninguna transacción coincide con los filtros elegidos.';

  @override
  String financeBalanceAfter(String amount) {
    return 'Saldo después: $amount';
  }

  @override
  String get financePartialAborted => 'Abortada';

  @override
  String get financePartialFailed => 'Fallida';

  @override
  String get financePartialCancelled => 'Cancelada';

  @override
  String get financeLoadMore => 'Cargar más';

  @override
  String financeShowing(int shown, int total) {
    return '$shown de $total';
  }

  @override
  String get financeLoadFailed => 'No se pudieron cargar tus finanzas.';

  @override
  String get financeAddCharge => 'Añadir cargo';

  @override
  String get financeButtonNewCenter => 'Nuevo centro';

  @override
  String get financeButtonWallet => 'Monedero';

  @override
  String get financeButtonManualPrint => 'Impresión manual';

  @override
  String get financeAddManualPrint => 'Añadir impresión manual';

  @override
  String get financeAddMember => 'Añadir miembro';

  @override
  String get financeAdjustWallet => 'Ajustar monedero';

  @override
  String get financeAdminView => 'Vista de administrador';

  @override
  String get financeAmount => 'Importe';

  @override
  String get financeAmountInvalid => 'El importe debe ser un número válido';

  @override
  String get financeAmountPositive => 'El importe debe ser mayor que cero';

  @override
  String get financeApplyAdjustment => 'Aplicar ajuste';

  @override
  String get financeBudgetType => 'Tipo de presupuesto';

  @override
  String get financeCanPrint => 'Puede imprimir';

  @override
  String financeConfirmDeleteCostCenter(String name) {
    return '¿Eliminar el centro de costes «$name»?';
  }

  @override
  String get financeCostCenterCreated => 'Centro de costes creado';

  @override
  String get financeCostCenterDeleted => 'Centro de costes eliminado';

  @override
  String get financeCostCenterName => 'Nombre';

  @override
  String get financeCostCenterNameRequired =>
      'El nombre del centro de costes es obligatorio';

  @override
  String get financeCostCenterRequired => 'Selecciona un centro de costes';

  @override
  String get financeCostCenters => 'Centros de costes';

  @override
  String get financeCostCenterUpdated => 'Centro de costes actualizado';

  @override
  String get financeCreate => 'Crear';

  @override
  String get financeCreateCostCenter => 'Crear centro de costes';

  @override
  String get financeDelete => 'Eliminar';

  @override
  String get financeDeleteBlockedReservations =>
      'Este centro de costes no se puede eliminar mientras trabajos en cola reserven parte de su presupuesto.';

  @override
  String get financeDeleteBlockedTransactions =>
      'Este centro de costes no se puede eliminar mientras haya transacciones que lo referencien.';

  @override
  String get financeDeleteCostCenter => 'Eliminar centro de costes';

  @override
  String get financeDeleteTransaction => 'Eliminar transacción';

  @override
  String get financeDeleteTransactionConfirm =>
      '¿Eliminar esta transacción? Los saldos se recalcularán automáticamente.';

  @override
  String get financeRebuildLedger => 'Reconstruir el libro de saldos';

  @override
  String get financeRebuildLedgerConfirm =>
      'Esto reconstruye los saldos acumulados del libro del monedero para reparar valores históricos. Ejecútalo solo si sabes lo que haces.';

  @override
  String get financeRebuildLedgerRun => 'Ejecutar';

  @override
  String get financeLedgerRebuilt => 'Libro de saldos reconstruido';

  @override
  String get financeDepositDone => 'Ingreso realizado';

  @override
  String get financeDescription => 'Descripción (opcional)';

  @override
  String get financeEdit => 'Editar';

  @override
  String get financeEditCostCenter => 'Editar centro de costes';

  @override
  String get financeEditTransaction => 'Editar transacción';

  @override
  String get financeManageMembers => 'Gestionar miembros del centro de costes';

  @override
  String get financeManualPrintDone =>
      'Cargo de impresión manual añadido y libro recalculado';

  @override
  String get financeMemberCanPrint => 'El miembro puede imprimir';

  @override
  String get financeMemberCanPrintHint =>
      'Sin esto el miembro ve el centro de costes, pero no puede cargarle impresiones.';

  @override
  String get financeMemberRemoved => 'Miembro eliminado';

  @override
  String get financeMembers => 'Miembros';

  @override
  String get financeMemberSaved => 'Miembro guardado';

  @override
  String get financeNoCostCenter => 'Sin centro de costes';

  @override
  String get financeNoEligibleUsers => 'No hay usuarios disponibles';

  @override
  String get financeNoMembers => 'No hay miembros asignados.';

  @override
  String get financePersonalView => 'Vista personal';

  @override
  String get financePrivateBudgetOnly =>
      'Un centro de costes personal conserva su nombre; solo se puede cambiar su presupuesto. Pon 0 para impedir que imprima.';

  @override
  String get financeRemoveMember => 'Quitar miembro';

  @override
  String get financeSave => 'Guardar';

  @override
  String get financeNoUser => 'Sin usuario';

  @override
  String get financeDeletedUser => 'Usuario eliminado';

  @override
  String get financeShared => 'Compartido';

  @override
  String get financeTransactionDeleted => 'Transacción eliminada';

  @override
  String get financeTransactionEdited =>
      'Transacción actualizada y libro recalculado';

  @override
  String get financeTransactions => 'Transacciones';

  @override
  String get financeUser => 'Usuario';

  @override
  String get financeUserRequired => 'Selecciona un usuario';

  @override
  String financeUserWithId(int id) {
    return 'Usuario n.º $id';
  }

  @override
  String get financeWithdrawDone => 'Retirada realizada';

  @override
  String get queueBillingCostCentersRefused =>
      'Este servidor tiene la facturación activada, así que cada trabajo necesita un centro de costes, pero esta cuenta no puede listar los suyos en la app. Encola, edita e inicia este trabajo en Bambuddy desde el navegador.';

  @override
  String get queueBillingNoCostCenter =>
      'No hay ningún centro de costes activo disponible para imprimir. Pide a un administrador que te dé acceso para imprimir.';

  @override
  String get queueCostCenterTitle => 'Centro de costes';

  @override
  String queueCostCenterPersonal(String name) {
    return '$name (personal)';
  }

  @override
  String get queueCostCenterUnlimited =>
      'Sin límite: no hay presupuesto establecido.';

  @override
  String get queueCostCenterLoadFailed =>
      'No se pudieron cargar tus centros de costes.';

  @override
  String queueEstimatedCost(String amount) {
    return 'Coste estimado: $amount';
  }

  @override
  String get queueCostNotAvailable => 'N/D';

  @override
  String queueEstimatedCostForCopies(String amount) {
    return 'total: $amount';
  }

  @override
  String get queueInsufficientBudget =>
      'Presupuesto superado en este centro de costes.';

  @override
  String get queueBillingEstimateRequired =>
      'El servidor no pudo calcular el coste de este trabajo porque el archivo no indica el consumo de filamento, y un centro de costes lo necesita.';

  @override
  String get queueBillingCostCenterInactive =>
      'Ese centro de costes ya no está activo. Elige otro.';

  @override
  String get queueBillingCostCenterNoAccess =>
      'No puedes imprimir con ese centro de costes. Elige otro.';

  @override
  String get queueBillingBudgetExceeded =>
      'Este trabajo cuesta más que el presupuesto que queda en ese centro de costes.';

  @override
  String get labelPrinterTitle => 'Impresora de etiquetas';

  @override
  String get labelPrinterIntro =>
      'Un servidor de impresión aparte para impresoras de etiquetas Brother QL. Las etiquetas de bobinas van directas a él, sin pasar por el diálogo de impresión del sistema.';

  @override
  String get labelPrinterNotSet => 'No hay impresora de etiquetas elegida';

  @override
  String labelPrinterReady(String model, String label) {
    return '$model · etiquetas $label';
  }

  @override
  String get labelPrinterPrinterOff =>
      'El servidor responde, pero la impresora no está conectada';

  @override
  String get labelPrinterOffline => 'Sin respuesta';

  @override
  String labelPrinterWrongStock(String label) {
    return 'Tiene cargadas etiquetas $label, y las de bobinas necesitan 62 × 29 mm';
  }

  @override
  String get labelPrinterSearch => 'Buscar en la red';

  @override
  String get labelPrinterSearching => 'Buscando…';

  @override
  String get labelPrinterNoneFound =>
      'No se encontró nada. Comprueba que el teléfono esté en la misma red Wi-Fi o escribe la dirección abajo.';

  @override
  String get labelPrinterDiscoveryFailed =>
      'La búsqueda en la red no está disponible en este dispositivo';

  @override
  String get labelPrinterAddress => 'Dirección del servidor';

  @override
  String get labelPrinterSave => 'Guardar';

  @override
  String get labelPrinterRemove => 'Quitar';

  @override
  String get labelPrinterNotAServer =>
      'En esa dirección no responde ningún servidor de impresión de etiquetas';

  @override
  String get labelPrinterVlanNote =>
      'La búsqueda no atraviesa VLAN ni redes de invitados; en ese caso escribe la dirección a mano.';

  @override
  String get labelPrinterPrintOn => 'Imprimir en la impresora de etiquetas';

  @override
  String get labelPrinterSent => 'Enviado a la impresora de etiquetas';

  @override
  String get labelPrinterFailed =>
      'La impresora de etiquetas no aceptó el trabajo';

  @override
  String get labelPrinterUnreachable => 'La impresora de etiquetas no responde';

  @override
  String labelPrinterRefused(String detail) {
    return 'La impresora de etiquetas rechazó el trabajo: $detail';
  }

  @override
  String get labelPrinterSetUp => 'Configurar una impresora de etiquetas';

  @override
  String get labelPrinterSetUpHint =>
      'Imprime estas etiquetas en un servidor de impresión Brother QL de tu red';

  @override
  String get labelOptionsTitle => 'Opciones de impresión';

  @override
  String get labelFieldsTitle => 'Imprimir en la etiqueta';

  @override
  String get labelFieldsReset => 'Restablecer valores';

  @override
  String get labelFieldBrand => 'Marca';

  @override
  String get labelFieldMaterial => 'Material y subtipo';

  @override
  String get labelFieldHex => 'Código de color';

  @override
  String get labelFieldName => 'Color o nombre del filamento';

  @override
  String get labelFieldLocation => 'Ubicación de almacenamiento';

  @override
  String get labelFieldMaterialNumber => 'Número de material';

  @override
  String get labelFieldTemps => 'Temperatura de la boquilla';

  @override
  String get labelFieldWeight => 'Peso neto';

  @override
  String get labelFieldNote => 'Nota';

  @override
  String get labelFieldAdded => 'Fecha de alta';

  @override
  String get labelFieldQr => 'Código QR';

  @override
  String get labelFieldSpoolId => 'ID de bobina';

  @override
  String get labelFormatTitle => 'Salida';

  @override
  String get labelFormatPngHint =>
      'Ajusta la resolución a la de tu impresora. Varias etiquetas llegan en un ZIP.';

  @override
  String get labelDpiTitle => 'Resolución';

  @override
  String get labelSendToTitle => 'Enviar a';

  @override
  String get labelSendSystem => 'Diálogo de impresión';

  @override
  String get labelSendShare => 'Compartir';

  @override
  String get labelSendSave => 'Guardar en archivo';

  @override
  String get labelSendPrinter => 'Impresora de etiquetas';

  @override
  String get labelPrinterCopies => 'Copias';

  @override
  String get labelPrinterCutAtEnd => 'Cortar tras la última etiqueta';

  @override
  String get labelPrinterCutEvery => 'Etiquetas entre cortes';

  @override
  String get labelPrinterCutEveryHint =>
      '0 significa sin corte entre etiquetas.';

  @override
  String get labelCutEveryLess => 'Una etiqueta menos entre cortes';

  @override
  String get labelCutEveryMore => 'Una etiqueta más entre cortes';

  @override
  String get labelSaved => 'Etiquetas guardadas';

  @override
  String get printerLocationsMenu => 'Ubicaciones de impresoras';

  @override
  String printerLocationsSubtitle(int grouped, int ungrouped) {
    return 'En una ubicación: $grouped, sin ubicación: $ungrouped';
  }

  @override
  String get printerLocationsSearch => 'Buscar ubicaciones';

  @override
  String get printerLocationsHideEmpty => 'Ocultar vacías';

  @override
  String get printerLocationsSortNameAsc => 'Nombre A→Z';

  @override
  String get printerLocationsSortNameDesc => 'Nombre Z→A';

  @override
  String get printerLocationsSortCountAsc => 'Menos impresoras';

  @override
  String get printerLocationsSortCountDesc => 'Más impresoras';

  @override
  String get printerLocationsSort => 'Ordenar';

  @override
  String get printerLocationsSelect => 'Seleccionar';

  @override
  String get printerLocationsDone => 'Hecho';

  @override
  String get printerLocationsNew => 'Nueva ubicación';

  @override
  String get printerLocationsCreateTitle => 'Crear ubicación';

  @override
  String get printerLocationsEditTitle => 'Editar ubicación';

  @override
  String get printerLocationsCreate => 'Crear';

  @override
  String get printerLocationsSave => 'Guardar';

  @override
  String get printerLocationsFieldName => 'Nombre de la ubicación';

  @override
  String get printerLocationsFieldIcon => 'Icono';

  @override
  String get printerLocationsFieldColor => 'Color';

  @override
  String get printerLocationsNoColor => 'Sin color';

  @override
  String get printerLocationsEmpty => 'Aún no hay ubicaciones de impresoras';

  @override
  String get printerLocationsNoResults =>
      'Ninguna ubicación coincide con la búsqueda';

  @override
  String printerLocationsPrinterCount(int count) {
    return 'Impresoras: $count';
  }

  @override
  String get printerLocationsNoPrinters =>
      'No hay impresoras en esta ubicación';

  @override
  String get printerLocationsSelectPrinter => 'Seleccionar impresora';

  @override
  String get printerLocationsMove => 'Mover a otra ubicación';

  @override
  String get printerLocationsMoveButton => 'Mover';

  @override
  String get printerLocationsRemoveFromLocation => 'Quitar de la ubicación';

  @override
  String printerLocationsUngrouped(int count) {
    return 'Impresoras sin ubicación: $count';
  }

  @override
  String get printerLocationsSelectAll => 'Seleccionar todas';

  @override
  String get printerLocationsDeselectAll => 'Deseleccionar todas';

  @override
  String printerLocationsSelected(int count) {
    return 'Seleccionadas: $count';
  }

  @override
  String get printerLocationsDeleteSelected => 'Eliminar seleccionadas';

  @override
  String get printerLocationsMoveTitle => 'Mover impresora';

  @override
  String printerLocationsMoveTitleMany(int count) {
    return 'Mover impresoras ($count)';
  }

  @override
  String get printerLocationsTargetHint => 'Elige una ubicación';

  @override
  String get printerLocationsNoLocation => 'Sin ubicación';

  @override
  String get printerLocationsDeleteTitle => 'Eliminar ubicación';

  @override
  String printerLocationsDeleteTitleMany(int count) {
    return 'Eliminar ubicaciones ($count)';
  }

  @override
  String printerLocationsDeleteMessage(String names, int count) {
    return '¿Eliminar $names? Impresoras que se quedarán sin ubicación: $count.';
  }

  @override
  String get printerLocationsCreated => 'Ubicación creada';

  @override
  String get printerLocationsSaved => 'Ubicación guardada';

  @override
  String printerLocationsDeleted(int count) {
    return 'Ubicaciones eliminadas: $count';
  }

  @override
  String printerLocationsMoved(int count) {
    return 'Impresoras movidas: $count';
  }

  @override
  String get printerLocationsNameTaken =>
      'Ya existe una ubicación con este nombre';

  @override
  String get printerLocationsReadOnly =>
      'Solo una cuenta de usuario puede cambiar las ubicaciones; una clave de API solo puede leerlas.';

  @override
  String get dashboardSortTitle => 'Ordenar por';

  @override
  String get dashboardSortName => 'Nombre';

  @override
  String get dashboardSortModel => 'Modelo';

  @override
  String get dashboardSortLocation => 'Ubicación';

  @override
  String get dashboardSortEta => 'Tiempo restante';

  @override
  String get dashboardSortAscending => 'Ascendente';

  @override
  String get dashboardSortDescending => 'Descendente';

  @override
  String get dashboardLocationAll => 'Todas las ubicaciones';

  @override
  String get dashboardGroupUngrouped => 'Sin ubicación';

  @override
  String get dashboardGroupUnknownModel => 'Modelo desconocido';

  @override
  String get announcementsTitle => 'Anuncios';

  @override
  String announcementsUnread(int count) {
    return 'Anuncios sin leer: $count';
  }

  @override
  String get announcementsEmpty => 'No hay anuncios por ahora.';

  @override
  String get linkedAppsTitle => 'Apps vinculadas';

  @override
  String get linkedAppsEmpty => 'No hay apps vinculadas.';

  @override
  String announcementsEarlier(int count) {
    return 'Anteriores ($count)';
  }

  @override
  String get announcementsNew => 'Nuevo';

  @override
  String get announcementsReadMore => 'Leer más';

  @override
  String get announcementsSource =>
      'Las entradas de Bambuddy son de sus desarrolladores y se obtienen de GitHub.';

  @override
  String get announcementLevelInfo => 'Aviso';

  @override
  String get announcementLevelImportant => 'Importante';

  @override
  String get announcementLevelCritical => 'Crítico';

  @override
  String get announcementsMarkAllRead => 'Marcar todo como leído';

  @override
  String archiveRunCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ejecuciones',
      one: '1 ejecución',
    );
    return '$_temp0';
  }

  @override
  String archiveLayerCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count capas',
      one: '1 capa',
    );
    return '$_temp0';
  }

  @override
  String archiveObjectCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count objetos',
      one: '1 objeto',
    );
    return '$_temp0';
  }

  @override
  String get archivePrintCost => 'Coste de impresión';

  @override
  String archiveSlicedFor(String model) {
    return 'Laminado para $model';
  }

  @override
  String archiveTimeDetail(String estimated, String actual) {
    return 'Estimado $estimated, real $actual';
  }

  @override
  String get archiveOpenLink => 'Enlace';

  @override
  String archiveSlot(int slot) {
    return 'ranura $slot';
  }

  @override
  String get tourDemoNote =>
      'Datos de demostración: nada de lo que hagas aquí llega a tus impresoras.';

  @override
  String get tourSkip => 'Saltar la guía';

  @override
  String get tourNext => 'Siguiente';

  @override
  String get tourFinish => 'Terminar';

  @override
  String tourStepCounter(int current, int total) {
    return 'Paso $current de $total';
  }

  @override
  String get tourStepTabs =>
      'La barra inferior reúne las secciones principales: Cola, Archivo, Mantenimiento y Filamentos. Abre cada una.';

  @override
  String get tourStepDrawer =>
      'Abre el menú. Ahí están las demás secciones: Gestor de archivos, Estadísticas, Proyectos, Fuentes de modelos y los ajustes.';

  @override
  String get tourStepEditPrinter =>
      'Mantén pulsado el nombre de una impresora para editarla.';

  @override
  String get tourStepReorder =>
      'Agarra el asa y arrastra el trabajo para cambiar el orden de impresión.';

  @override
  String get tourStepSwipe =>
      'Desliza un trabajo hacia la izquierda para quitarlo de la cola.';

  @override
  String get tourStepSelect =>
      'Mantén pulsada una impresión para seleccionar varias a la vez. En el Gestor de archivos y en Filamentos funciona igual.';

  @override
  String get tourStepWall =>
      'El modo pared muestra toda la granja en una pantalla, por ejemplo en una tableta junto a las impresoras. Se abre desde este menú.';

  @override
  String get tourStepStats =>
      'Las estadísticas muestran el consumo de filamento, los costes y cuántas impresiones salen bien. Toca Estadísticas para abrirlas.';

  @override
  String get tourStepDone =>
      'Eso es todo. Todos los gestos están en Ajustes de la app → Consejos, y desde ahí puedes repetir esta guía.';

  @override
  String get tipsTitle => 'Consejos';

  @override
  String get tipsSubtitle => 'Gestos ocultos y la guía';

  @override
  String get tipsRunTour => 'Iniciar la guía';

  @override
  String get tipsEditPrinterTitle => 'Editar una impresora';

  @override
  String get tipsEditPrinterBody =>
      'Mantén pulsado el nombre de la impresora en su tarjeta.';

  @override
  String get tipsReorderTitle => 'Orden de impresión';

  @override
  String get tipsReorderBody =>
      'En la Cola, arrastra un trabajo por el asa de su izquierda.';

  @override
  String get tipsSwipeTitle => 'Eliminar';

  @override
  String get tipsSwipeBody =>
      'Desliza hacia la izquierda un trabajo de la Cola o una impresión del Archivo.';

  @override
  String get tipsSelectTitle => 'Seleccionar varios';

  @override
  String get tipsSelectBody =>
      'Mantén pulsado un elemento en el Archivo, el Gestor de archivos o Filamentos.';

  @override
  String get tipsZoomTitle => 'Omitir objetos';

  @override
  String get tipsZoomBody =>
      'Separa dos dedos para ampliar la placa; toca dos veces para volver a verla entera.';

  @override
  String get tipsTrimTitle => 'Recortar un timelapse';

  @override
  String get tipsTrimBody =>
      'Arrastra los tiradores de la tira de fotogramas; toca o arrastra en cualquier otro punto para mover el cabezal.';

  @override
  String get tipsWallTitle => 'Modo pared';

  @override
  String get tipsWallBody =>
      'En la pantalla Impresoras, abre el menú ⋮ y elige Modo pared.';

  @override
  String get archiveRunsTitle => 'Impresiones';

  @override
  String get archiveRunsEmpty => 'Este archivo aún no se ha impreso.';

  @override
  String archiveRunsBeforeLog(String status) {
    return 'Impreso antes de que Bambuddy registrara cada impresión: $status.';
  }

  @override
  String get archiveRunsPlateEmpty => 'Esta placa aún no se ha impreso.';

  @override
  String get archiveRunsAllPlates => 'Todas las placas';

  @override
  String archiveRunPlate(int plate) {
    return 'Placa $plate';
  }

  @override
  String get archiveRunNoPrinter => 'Impresora eliminada';

  @override
  String archiveRunWithEstimate(String value, String estimate) {
    return '$value (estimado $estimate)';
  }

  @override
  String archiveRunTimeVsEstimate(String value, String estimate, String delta) {
    return '$value / $estimate ($delta)';
  }

  @override
  String archiveRunTimeOf(String value, String estimate) {
    return '$value de $estimate';
  }

  @override
  String get archiveRunStartedEnded => 'Inicio / fin';

  @override
  String get archiveRunEnergy => 'Energía';

  @override
  String get archiveRunFailureReason => 'Motivo del fallo';

  @override
  String get archiveRunStartedBy => 'Iniciada por';

  @override
  String get archiveRunNote => 'Nota sobre esta impresión';

  @override
  String get archiveRunVideo => 'Vídeo timelapse';

  @override
  String archiveRunPhotos(int count) {
    return 'Fotos ($count)';
  }

  @override
  String archiveGoodCount(int count) {
    return 'Buenas: $count';
  }

  @override
  String archiveFailedCount(int count) {
    return 'Fallidas: $count';
  }

  @override
  String get archiveRunSetOutcome => 'Indicar resultado';

  @override
  String get archiveRunChangeOutcome => 'Cambiar resultado';

  @override
  String get archiveRunAddNote => 'Añadir nota';

  @override
  String get archiveRunEditNote => 'Editar nota';

  @override
  String get archiveRunNoteSaved => 'Nota guardada';

  @override
  String get archivePlatesTitle => 'Placas';

  @override
  String archivePlateEstimate(String value) {
    return 'Estimado $value';
  }

  @override
  String archivePlateLastVsEstimate(String value) {
    return 'Última impresión frente al estimado: $value';
  }

  @override
  String get archivePrintThisPlate => 'Imprimir esta placa';

  @override
  String get archiveShowPlatePrints => 'Ver sus impresiones';

  @override
  String get archiveRunReprint => 'Reimprimir esta impresión';

  @override
  String archiveMergeBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count grupos de archivos duplicados',
      one: '1 grupo de archivos duplicados',
    );
    return '$_temp0';
  }

  @override
  String get archiveMergeButton => 'Fusionar';

  @override
  String get archiveMergeDismiss => 'Descartar';

  @override
  String get archiveMergeMenu => 'Fusionar duplicados';

  @override
  String get archiveMergeTitle => 'Fusionar archivos duplicados';

  @override
  String get archiveMergeEffectKeep =>
      'El archivo más antiguo de cada grupo se mantiene y recibe todas las impresiones de los demás, con sus fotos, vídeos y ficheros.';

  @override
  String get archiveMergeEffectLinks =>
      'Los demás desaparecen del archivo; sus enlaces antiguos abren el archivo en el que se fusionaron.';

  @override
  String get archiveMergeEffectMoney =>
      'Los cargos del monedero y las reservas de presupuesto se quedan donde se registraron.';

  @override
  String get archiveMergeNone => 'No hay duplicados que fusionar.';

  @override
  String archiveMergeMember(String name, String date, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impresiones',
      one: '1 impresión',
    );
    return '$name · creado $date · $_temp0';
  }

  @override
  String get archiveMergeStays => 'Se mantiene';

  @override
  String get archiveMergeWaiting => 'Omitidos por ahora';

  @override
  String get archiveMergeLeftOut => 'Omitidos al fusionar';

  @override
  String get archiveMergeSkipBusy =>
      'En uso: imprimiendo, en cola o recién impreso. Inténtalo más tarde.';

  @override
  String get archiveMergeSkipConflicting =>
      'Los archivos tienen ficheros fuente o de diseño distintos, o vídeos. Conserva uno a mano primero.';

  @override
  String get archiveMergeSkipFailed => 'La fusión falló.';

  @override
  String get archiveMergeSkipNotAGroup => 'Ya no es un grupo de duplicados.';

  @override
  String archiveMergeAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fusionar $count grupos',
      one: 'Fusionar 1 grupo',
    );
    return '$_temp0';
  }

  @override
  String get archiveMergeConfirmBody =>
      'Esto no se puede deshacer en la aplicación.';

  @override
  String archiveMergeDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count grupos fusionados.',
      one: '1 grupo fusionado.',
    );
    return '$_temp0';
  }

  @override
  String archiveMergeDoneSome(int count, int left) {
    return 'Fusionados: $count. Omitidos: $left.';
  }

  @override
  String get archiveCalendarView => 'Vista de calendario';

  @override
  String get archiveListView => 'Vista de lista';

  @override
  String get archiveCalendarToday => 'Hoy';

  @override
  String get archiveCalendarPrevious => 'Mes anterior';

  @override
  String get archiveCalendarNext => 'Mes siguiente';

  @override
  String get archiveCalendarPrints => 'Impresiones este mes';

  @override
  String get archiveCalendarSuccessful => 'Correctas';

  @override
  String get archiveCalendarFailed => 'Fallidas';

  @override
  String get archiveCalendarNoPrints => 'No hay impresiones este día';

  @override
  String get archiveCalendarSelectDay =>
      'Selecciona un día para ver sus impresiones';

  @override
  String archiveCalendarDay(String date, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impresiones',
      one: '1 impresión',
      zero: 'sin impresiones',
    );
    return '$date: $_temp0';
  }

  @override
  String get serverSettingsWledSubtitle =>
      'Preajustes de luz según el estado de la impresora';

  @override
  String get wledTitle => 'WLED';

  @override
  String get wledDescription =>
      'Los colores y efectos se configuran en WLED. El servidor solo cambia al preajuste asignado al estado de la impresora.';

  @override
  String get wledPrinter => 'Impresora';

  @override
  String get wledEnabled => 'Integración con WLED';

  @override
  String get wledEnabledDesc =>
      'Cambia de preajuste cuando cambia el estado de la impresora';

  @override
  String get wledUrl => 'Dirección de WLED';

  @override
  String get wledUrlRequired => 'Necesaria mientras la integración esté activa';

  @override
  String get wledLoadPresets => 'Cargar preajustes';

  @override
  String get wledTestConnection => 'Probar conexión';

  @override
  String wledConnected(String name) {
    return 'Conectado a $name';
  }

  @override
  String wledConnectedVersion(String name, String version) {
    return 'Conectado a $name, versión $version';
  }

  @override
  String get wledUnreachable => 'WLED no responde';

  @override
  String wledPresetsLoaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count preajustes cargados',
      one: '1 preajuste cargado',
      zero: 'WLED no tiene preajustes',
    );
    return '$_temp0';
  }

  @override
  String get wledPresetsOffline =>
      'WLED no está accesible. Los preajustes guardados se conservan.';

  @override
  String get wledMappingHeader => 'Preajuste por estado';

  @override
  String get wledSegmentHint =>
      'Al crear un preajuste en WLED, selecciona su segmento y activa «Checked segments only».';

  @override
  String get wledNoPreset => 'Sin preajuste';

  @override
  String wledPresetSaved(int id) {
    return 'Preajuste guardado $id';
  }

  @override
  String wledPresetOption(String name, int id) {
    return '$name ($id)';
  }

  @override
  String wledTestPreset(String state) {
    return 'Probar el preajuste de $state';
  }

  @override
  String get wledPresetTested => 'Preajuste activado';

  @override
  String get wledPresetTestFailed => 'WLED no cambió el preajuste';

  @override
  String get wledFinishedTimeout => 'Volver a «Inactiva» tras (segundos)';

  @override
  String get wledFinishedTimeoutHint =>
      'Segundos tras terminar una impresión antes de pasar al preajuste de «Inactiva». 0 lo desactiva.';

  @override
  String get wledFinishedTimeoutInvalid => 'Un número entero de 0 a 86400';

  @override
  String get wledSave => 'Guardar';

  @override
  String get wledSaved => 'Ajustes de WLED guardados';

  @override
  String wledRefused(String reason) {
    return 'No aceptado: $reason';
  }

  @override
  String get wledNoPrinters => 'No hay impresoras que configurar';

  @override
  String get wledStateIdle => 'Inactiva';

  @override
  String get wledStatePrepare => 'Preparando';

  @override
  String get wledStatePrinting => 'Imprimiendo';

  @override
  String get wledStatePaused => 'En pausa';

  @override
  String get wledStateFinished => 'Finalizada';

  @override
  String get wledStateError => 'Error';

  @override
  String get wledStateQueueWaiting => 'Esperando a que se despeje la placa';

  @override
  String get wledStateFilamentProblem => 'Problema de filamento';

  @override
  String get wledStateHmsError => 'Error HMS';

  @override
  String get wledStateOffline => 'Desconectada';

  @override
  String get fmMoveBlockedCurrent => 'Ya está aquí';

  @override
  String get fmMoveBlockedSelf => 'La carpeta que se mueve';

  @override
  String get fmMoveBlockedInside => 'Dentro de la carpeta que se mueve';

  @override
  String get fmMoveBlockedExternal => 'Carpeta externa';

  @override
  String get fmMoveBlockedNotWritable => 'No es tuyo ni está compartido';

  @override
  String get fmMoveBlockedReadOnly => 'Carpeta de solo lectura';

  @override
  String get fmNotMoved => 'No se movió el archivo';

  @override
  String fmNotMovedReason(String reason) {
    return 'No se movió el archivo: $reason';
  }

  @override
  String get aiDetectionSafe => 'Seguro';

  @override
  String get aiDetectionWarning => 'Advertencia';

  @override
  String get aiDetectionFailure => 'Fallo';

  @override
  String get aiDetectionNotChecking => 'Sin comprobar';

  @override
  String get aiDetectionStarting => 'Iniciando';

  @override
  String aiDetectionTipStatus(String status) {
    return 'Detección de fallos por IA: $status';
  }

  @override
  String aiDetectionTipScore(String status, String score) {
    return 'Detección de fallos por IA: $status (puntuación $score)';
  }

  @override
  String aiDetectionTipQuality(String status, int quality) {
    return 'Detección de fallos por IA: $status (calidad de impresión $quality/10)';
  }

  @override
  String aiDetectionTipError(String reason) {
    return 'La detección de fallos por IA no está comprobando esta impresión: $reason';
  }

  @override
  String get aiDetectionTipErrorNoReason =>
      'La detección de fallos por IA no está comprobando esta impresión';

  @override
  String get aiDetectionTipStarting =>
      'Detección de fallos por IA: esperando el primer resultado';

  @override
  String get aiDetectionLimitReached => 'se ha alcanzado el límite de uso';

  @override
  String notifLowStockTitle(String percent) {
    return 'Poco filamento por debajo del $percent%';
  }

  @override
  String get notifLowStockDesc =>
      'Se define en el servidor para todos. El umbral propio de una bobina tiene prioridad.';

  @override
  String get notifLowStockEdit => 'Cambiar el umbral de poco filamento';

  @override
  String get notifLowStockInputLabel => 'Porcentaje del peso de la etiqueta';

  @override
  String get notifLowStockInvalid => 'Introduce un número de 0,1 a 99,9.';

  @override
  String get pandaBreath => 'Panda Breath';

  @override
  String get pandaBreathSent => 'Enviado a Panda Breath';

  @override
  String get pandaBreathOffline => 'Calefactor sin conexión';

  @override
  String get pandaBreathTurnOn => 'Encender';

  @override
  String get pandaBreathTurnOff => 'Apagar';

  @override
  String get pandaBreathMode => 'Modo';

  @override
  String get pandaBreathModeOn => 'Siempre encendido';

  @override
  String get pandaBreathModeDrying => 'Secado';

  @override
  String pandaBreathDryingLeft(int minutes) {
    return 'Secando, quedan $minutes min';
  }

  @override
  String pandaBreathTarget(int max) {
    return 'Temperatura deseada 0–$max °C';
  }

  @override
  String get queueSettingsDispatchLabel =>
      'Impresora para trabajos de cualquier modelo';

  @override
  String get queueSettingsDispatchDesc =>
      'Qué impresora recibe un trabajo puesto en cola para todo un modelo. Las ocupadas o sin conexión se saltan.';

  @override
  String get queueSettingsDispatchFewestHours => 'Menos horas de impresión';

  @override
  String get queueSettingsDispatchMostHours => 'Más horas de impresión';

  @override
  String get queueSettingsDispatchLeastRecentlyUsed =>
      'Inactiva desde hace más tiempo';

  @override
  String get queueSettingsDispatchPriority => 'Prioridad de la impresora';

  @override
  String get editPrinterDispatchPriority =>
      'Prioridad para trabajos de cualquier modelo';

  @override
  String get editPrinterDispatchPriorityHelp =>
      'El número más bajo va primero, vacío va al final. Se aplica cuando los trabajos de cualquier modelo van por prioridad de impresora.';

  @override
  String get editPrinterDispatchPriorityInvalid =>
      'Introduce un número entero de 0 a 100000';

  @override
  String nozzleSheetTitle(int position) {
    return 'Posición $position';
  }

  @override
  String get nozzleSectionTitle => 'Boquilla';

  @override
  String get nozzleLabelDiameter => 'Diámetro';

  @override
  String get nozzleLabelType => 'Tipo';

  @override
  String get nozzleLabelFlow => 'Flujo';

  @override
  String get nozzleLabelStatus => 'Estado';

  @override
  String get nozzleLabelWear => 'Desgaste';

  @override
  String get nozzleLabelPrintTime => 'Tiempo de impresión';

  @override
  String get nozzleLabelMaxTemp => 'Temp. máx.';

  @override
  String get nozzleLabelSerial => 'N.º de serie';

  @override
  String get nozzleLabelFilament => 'Filamento';

  @override
  String get nozzleMaterialStainless => 'Acero inoxidable';

  @override
  String get nozzleMaterialHardened => 'Acero endurecido';

  @override
  String get nozzleMaterialTungsten => 'Carburo de tungsteno';

  @override
  String get nozzleStatusDocked => 'En el soporte';

  @override
  String get nozzleStatusMounted => 'En el cabezal';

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
      'El servidor está detrás de Cloudflare Access';

  @override
  String get errEdgeAccessRejected =>
      'Cloudflare Access no aceptó la credencial guardada';

  @override
  String get edgeAccessTitle => 'Cloudflare Access';

  @override
  String get edgeAccessSetUp => 'Configurar';

  @override
  String get edgeAccessServiceToken => 'Token de servicio';

  @override
  String get edgeAccessServiceTokenHint =>
      'Funciona en segundo plano, así que las alertas y el reloj siguen funcionando.';

  @override
  String get edgeAccessClientId => 'ID de cliente';

  @override
  String get edgeAccessClientSecret => 'Secreto de cliente';

  @override
  String edgeAccessFor(String host) {
    return 'Para $host';
  }

  @override
  String edgeAccessConfigured(String host) {
    return 'Token de servicio para $host';
  }

  @override
  String get edgeAccessSave => 'Guardar';

  @override
  String get edgeAccessRemove => 'Quitar';

  @override
  String get edgeAccessRemoveTitle => '¿Quitar Cloudflare Access?';

  @override
  String get edgeAccessRemoveMessage =>
      'La app no podrá llegar a este servidor hasta que lo configures de nuevo.';

  @override
  String get edgeAccessRecommended => 'Recomendado';

  @override
  String get edgeAccessBrowser => 'Inicio de sesión en el navegador';

  @override
  String get edgeAccessBrowserHint =>
      'Caduca. Vuelves a iniciar sesión a mano.';

  @override
  String get edgeAccessSignIn => 'Iniciar sesión';

  @override
  String get edgeAccessWarnTitle => 'El inicio de sesión del navegador caduca';

  @override
  String get edgeAccessWarnMessage =>
      'Cuando termina la sesión de Cloudflare, las alertas, la notificación en curso, los widgets y el reloj dejan de funcionar hasta que vuelvas a iniciar sesión. Un token de servicio no necesita inicio de sesión. Algunos proveedores, Google entre ellos, rechazan el inicio de sesión en un navegador integrado; usa entonces un token de servicio.';

  @override
  String get edgeAccessWarnConfirm => 'Continuar igualmente';

  @override
  String get edgeAccessWarnUseToken => 'Usar token de servicio';

  @override
  String get edgeAccessSignInFailed => 'La página no se cargó.';

  @override
  String edgeAccessConfiguredBrowser(String host) {
    return 'Inicio de sesión del navegador para $host';
  }

  @override
  String get notifEdgeSessionTitle => 'La sesión de Cloudflare caducó';

  @override
  String get notifEdgeSessionBody =>
      'Las alertas están desactivadas. Inicia sesión de nuevo para reactivarlas.';

  @override
  String get notifEvtEdgeSession => 'Cloudflare Access';

  @override
  String get notifEvtEdgeSessionDesc =>
      'Cuando Cloudflare deja de aceptar el inicio de sesión o el token de servicio de la app y las alertas se detienen';

  @override
  String get edgeSessionBanner => 'La sesión de Cloudflare caducó';

  @override
  String get notifEdgeTokenTitle => 'Cloudflare rechazó el token de servicio';

  @override
  String get notifEdgeTokenBody =>
      'Las alertas están desactivadas. Cambia el token de servicio para reactivarlas.';

  @override
  String get edgeTokenBanner => 'Cloudflare rechazó el token de servicio';

  @override
  String get amsUnloadAll => 'Descargar todo';

  @override
  String get amsUnloadAllTitle => '¿Descargar todas las ranuras?';

  @override
  String amsUnloadAllMessage(String unit) {
    return 'La impresora descarga una a una todas las ranuras cargadas del $unit. Cuando lo pida, retira a mano el filamento del $unit, así que quédate junto a la impresora.';
  }

  @override
  String amsUnloadAllStarted(String unit) {
    return 'Descargando todas las ranuras cargadas. Cuando la impresora lo pida, retira a mano el filamento del $unit.';
  }

  @override
  String get amsUnloadAllNoneLoaded =>
      'Ninguna ranura tiene su filamento en un hotend';

  @override
  String queueDuplicateAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se añadieron $count copias al final de la cola',
      one: 'Se añadió 1 copia al final de la cola',
    );
    return '$_temp0';
  }

  @override
  String queueDuplicateSkipped(int count, int skipped) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se añadieron $count copias',
      one: 'Se añadió 1 copia',
    );
    String _temp1 = intl.Intl.pluralLogic(
      skipped,
      locale: localeName,
      other: '$skipped elementos no se pueden duplicar',
      one: '1 elemento no se puede duplicar',
    );
    return '$_temp0; $_temp1';
  }

  @override
  String get queueDuplicateNone => 'Ninguno se puede duplicar';

  @override
  String get queueDuplicate => 'Duplicar';

  @override
  String get maintenanceLog => 'Registro de mantenimiento';

  @override
  String maintenanceLogTitle(String printer) {
    return 'Registro · $printer';
  }

  @override
  String get maintenanceLogEmpty =>
      'Aún no se ha registrado mantenimiento de esta impresora';

  @override
  String maintenanceLogLoadMore(int shown, int total) {
    return 'Cargar más · $shown de $total';
  }

  @override
  String maintenanceLogHours(int hours) {
    return '$hours h';
  }

  @override
  String get maintenanceLogExportPrinter => 'Exportar CSV, esta impresora';

  @override
  String get maintenanceLogExportAll => 'Exportar CSV, todas las impresoras';

  @override
  String get maintenanceLogCleanUpPrinter => 'Limpiar, esta impresora…';

  @override
  String get maintenanceLogCleanUpAll => 'Limpiar, todas las impresoras…';

  @override
  String maintenanceLogSaved(String name) {
    return 'Registro guardado: $name';
  }

  @override
  String get maintenanceLogCleanUpTitle => '¿Eliminar entradas antiguas?';

  @override
  String maintenanceLogCleanUpMessage(String printer) {
    return 'Elimina de forma permanente las entradas de $printer más antiguas que la edad elegida. El último día siempre se conserva y los contadores de las tareas no cambian. Exporta antes el registro si quieres conservar una copia.';
  }

  @override
  String get maintenanceLogCleanUpMessageAll =>
      'Elimina de forma permanente las entradas de todas las impresoras que puedes ver y que son más antiguas que la edad elegida. El último día siempre se conserva y los contadores de las tareas no cambian. Exporta antes el registro si quieres conservar una copia.';

  @override
  String maintenanceLogAge(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days días',
      one: '$days día',
    );
    return '$_temp0';
  }

  @override
  String maintenanceLogCleanedUp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se eliminaron $count entradas',
      one: 'Se eliminó 1 entrada',
      zero: 'No se eliminó ninguna entrada',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceLogDeleteEntryTitle =>
      '¿Eliminar esta entrada del registro?';

  @override
  String maintenanceLogDeleteEntryMessage(String task, String date) {
    return '«$task» del $date se elimina de forma permanente del registro. El último reinicio de la tarea se mantiene: eliminar la entrada no lo deshace.';
  }

  @override
  String get maintenanceLogEntryDeleted => 'Entrada eliminada';

  @override
  String get maintenanceLogDelete => 'Eliminar';

  @override
  String get maintenanceLogYear => '1 año';

  @override
  String get spoolScanTitle => 'Escanear una bobina';

  @override
  String get spoolScanModeCamera => 'Cámara';

  @override
  String get spoolScanModeNfc => 'NFC';

  @override
  String get spoolScanNfcHint =>
      'Acerca la bobina a la parte trasera del teléfono';

  @override
  String get spoolScanNfcHelp =>
      'La etiqueta se lee donde está la antena NFC, normalmente cerca de la cámara.';

  @override
  String get spoolScanNfcOff => 'NFC está desactivado';

  @override
  String get spoolScanNfcOffHelp =>
      'Actívalo en los ajustes del sistema para escanear etiquetas.';

  @override
  String get spoolScanNfcOpenSettings => 'Abrir ajustes';

  @override
  String get spoolScanTagUnknown => 'Ninguna bobina tiene esta etiqueta';

  @override
  String spoolScanTagUnknownHelp(String tag) {
    return 'La etiqueta $tag no está vinculada a ninguna bobina en Filamentos. Vincúlala en SpoolBuddy y vuelve a intentarlo.';
  }

  @override
  String spoolScanOpening(String name) {
    return 'Abriendo $name';
  }

  @override
  String get maintenanceLogPrinter => 'Impresora';

  @override
  String get externalSpoolShort => 'E';

  @override
  String get announcementsSourceMobile => 'App móvil';

  @override
  String get appUpdateTitle => 'Nueva versión de la app disponible';

  @override
  String get appUpdateBody => 'Disponible en Google Play.';

  @override
  String get appUpdateDownloading => 'Descargando…';

  @override
  String get appUpdateButton => 'Actualizar';

  @override
  String get appUpdateReady => 'Actualización descargada';

  @override
  String get appUpdateRestart => 'Reiniciar';

  @override
  String get mwBrowse => 'Explorar MakerWorld';

  @override
  String get mwOrPaste => 'O pega el enlace de un modelo';

  @override
  String get mwImportToBambuddy => 'Importar a Bambuddy';

  @override
  String get mwSelectedOnMakerworld => 'Seleccionado en MakerWorld';

  @override
  String get mwNotAModel => 'Abre primero la página de un modelo';

  @override
  String get mappingAuto => 'Automático';

  @override
  String get mappingNeedsShort => 'Requiere:';

  @override
  String amsLoadAms3pEmpty(int slot) {
    return 'La ranura $slot no tiene filamento. Pon una bobina en la ranura, configura su filamento y vuelve a cargar.';
  }

  @override
  String get maintenanceIntervalPrints => 'Número de impresiones';

  @override
  String get maintenanceIntervalGrams => 'Filamento (g)';

  @override
  String maintenanceEveryPrints(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cada $count impresiones',
      one: 'Cada impresión',
    );
    return '$_temp0';
  }

  @override
  String maintenanceEveryWeight(String weight) {
    return 'Cada $weight';
  }

  @override
  String maintenanceDurationPrints(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impresiones',
      one: '$count impresión',
    );
    return '$_temp0';
  }

  @override
  String maintenanceDurationDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      one: '$count día',
    );
    return '$_temp0';
  }

  @override
  String maintenanceDurationWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count semanas',
      one: '$count semana',
    );
    return '$_temp0';
  }

  @override
  String maintenanceDurationMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count meses',
      one: '$count mes',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceDueToday => 'Vence hoy';

  @override
  String get maintenanceOverdueNow => 'Vencida';

  @override
  String maintenanceTimeLeft(String duration) {
    return '$duration restante';
  }

  @override
  String get maintenanceDisabled => 'Desactivado';

  @override
  String archivePurgeFavoritesKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count favoritos se conservan',
      one: '1 favorito se conserva',
    );
    return '$_temp0';
  }

  @override
  String get inventorySpoolAssignedWaitsPrinter =>
      'Asignada. La ranura se configurará cuando la impresora vuelva a estar en línea.';

  @override
  String get inventorySpoolAssignedWaitsSpool =>
      'Asignada. La ranura se configurará cuando inserte la bobina.';

  @override
  String get queueSettingsRereadSpoolsTitle =>
      'Leer bobinas nuevas antes de un trabajo';

  @override
  String get queueSettingsRereadSpoolsDesc =>
      'Lee las bobinas del AMS cargadas durante una impresión. Retiene la impresora 2 minutos como máximo.';

  @override
  String get printerCardLayoutTitle => 'Diseño de la tarjeta de impresora';

  @override
  String get printerCardLayoutPreview =>
      'Pantalla de impresoras con una impresora y un AMS';

  @override
  String get printerCardLayoutStandard => 'Estándar';

  @override
  String get printerCardLayoutStandardDesc =>
      'Controles con texto. Filamento en «Detalles».';

  @override
  String get printerCardLayoutDense => 'Compacto';

  @override
  String get printerCardLayoutDenseDesc =>
      'Estado en el icono, herramientas en una fila, filamento siempre visible.';

  @override
  String get ctrlFans => 'Ventiladores';

  @override
  String get amsViewTitle => 'Vista del filamento AMS';

  @override
  String get amsViewHint =>
      'Cómo se muestran las ranuras de filamento en cada tarjeta de impresora.';

  @override
  String get amsViewList => 'Lista detallada';

  @override
  String get amsViewListDesc =>
      'Una línea por ranura con el nombre del filamento.';

  @override
  String get amsViewTiles => 'Mosaicos';

  @override
  String get amsViewTilesDesc => 'Color, material, nombre y cantidad.';

  @override
  String get amsViewShort => 'Mosaicos cortos';

  @override
  String get amsViewShortDesc => 'Color, material y cantidad, sin nombre.';

  @override
  String get amsQuickLook => 'Lista detallada del filamento';

  @override
  String get editPrinterPlateClear => 'Confirmar que la placa está vacía';

  @override
  String get editPrinterPlateClearFollowOn => 'Seguir el ajuste (activado)';

  @override
  String get editPrinterPlateClearFollowOff => 'Seguir el ajuste (desactivado)';

  @override
  String get editPrinterPlateClearOn => 'Activado';

  @override
  String get editPrinterPlateClearOff => 'Desactivado';

  @override
  String get editPrinterPlateClearHelp =>
      'Sustituye el ajuste del servidor para esta impresora. Desactivado va bien con una impresora con cambiador de placas automático.';

  @override
  String get editPrinterPlateCapacity => 'Capacidad del cambiador de placas';

  @override
  String get editPrinterPlateCapacityHelp =>
      'Cuántas placas caben en el cambiador. Déjalo vacío si no hay.';

  @override
  String get editPrinterPlateCapacityInvalid =>
      'Introduce un número entero de 1 a 999';

  @override
  String get editPrinterPlateShowCount => 'Mostrar el contador en la tarjeta';

  @override
  String get editPrinterPlateShowCountHelp =>
      'Un cambiador vacío se muestra siempre.';

  @override
  String get plateRefillAction => 'Rellenar';

  @override
  String get plateRefillTitle => '¿Rellenar el cambiador de placas?';

  @override
  String plateRefillBody(String printer, int capacity) {
    return 'Vuelve a poner el contador de $printer en $capacity. Los trabajos en cola de esta impresora se reanudan.';
  }

  @override
  String get plateRefilledSnack => 'Cambiador de placas rellenado';

  @override
  String plateChangerLast(int remaining, int capacity) {
    return 'Última placa · $remaining/$capacity';
  }

  @override
  String plateChangerEmpty(int remaining, int capacity) {
    return 'Cambiador vacío · $remaining/$capacity';
  }

  @override
  String plateChangerLabel(int remaining, int capacity) {
    return 'Cambiador de placas: quedan $remaining de $capacity. Toca para rellenar.';
  }

  @override
  String get queueOptClearsPlate => 'Despeja su placa';

  @override
  String get queueClearsPlateSome => 'Despeja su placa en algunas impresoras';

  @override
  String get queueTodoTab => 'Por hacer';

  @override
  String queueTodoTabLabel(int count) {
    return 'Por hacer: $count';
  }

  @override
  String get queueTodoEmpty => 'Nada que hacer. La cola no espera a nadie.';

  @override
  String get queueTodoPlateClear => 'Confirma que la placa está despejada';

  @override
  String get queueTodoPlateChangerEmpty => 'Cambiador de placas vacío';

  @override
  String get queueTodoLoadFilament => 'Cargar filamento';

  @override
  String queueTodoLoadFilamentOn(String printers) {
    return 'Cargar filamento en $printers';
  }

  @override
  String get queueTodoReplaceSpool => 'Cambiar bobina';

  @override
  String queueTodoReplaceSpoolOn(String printers) {
    return 'Cambiar bobina en $printers';
  }

  @override
  String get queueTodoOr => 'o';

  @override
  String get queueTodoStartStaged => 'Iniciar el trabajo preparado';

  @override
  String get queueTodoSensor => 'Bloqueado por un sensor';

  @override
  String get queueTodoPowerOnFailed => 'La impresora no se encendió';

  @override
  String get queueTodoUnknown => 'Requiere atención';

  @override
  String queueTodoJobs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trabajos',
      one: '1 trabajo',
    );
    return '$_temp0';
  }

  @override
  String get queueTodoNoStock => 'sin existencias en el inventario';

  @override
  String queueTodoShortPlain(String filament) {
    return 'No hay suficiente $filament';
  }

  @override
  String queueTodoShortIn(String filament, String slots) {
    return 'No hay suficiente $filament en $slots';
  }

  @override
  String queueTodoShortHas(String filament, String slots, int remaining) {
    return 'No hay suficiente $filament: $slots tiene $remaining g';
  }

  @override
  String queueTodoShortNeeds(
    String filament,
    String slots,
    int remaining,
    int required,
  ) {
    return 'No hay suficiente $filament: $slots tiene $remaining g, el trabajo necesita $required g';
  }

  @override
  String queuePrinterWrongGcode(String model) {
    return 'incompatible con el G-code de $model';
  }

  @override
  String queuePrinterWrongGcodeNote(String sliced, String model) {
    return 'Laminado para $sliced, no se puede imprimir en $model';
  }

  @override
  String get wearPrinterOtherModel => 'Otro modelo';

  @override
  String get inventoryFieldNozzleMin => 'Boquilla mín.';

  @override
  String get inventoryFieldNozzleMax => 'Máx.';

  @override
  String get inventoryNozzleFromPreset => 'Del preajuste';

  @override
  String get inventoryNozzleIncomplete =>
      'Indica las dos temperaturas o ninguna';

  @override
  String get inventoryNozzleInvalid =>
      'Grados enteros 1–500, mín. no mayor que máx.';

  @override
  String get sliceNozzle => 'Boquilla';

  @override
  String get sliceNozzles => 'Boquillas';

  @override
  String sliceNozzleAsFitted(String name) {
    return 'Como en $name';
  }

  @override
  String get sliceNozzleFlowUnknown => 'Ninguna impresora indica el flujo';

  @override
  String get sliceNozzleFlowSection => 'Flujo';

  @override
  String get sliceNozzleSideSection => 'Lado por filamento';

  @override
  String get sliceSideLeft => 'Izquierda';

  @override
  String get sliceSideRight => 'Derecha';

  @override
  String get sliceSideAuto => 'Auto';

  @override
  String sliceSideAutoTo(String side) {
    return 'Auto: $side';
  }

  @override
  String sliceNozzleMisfit(String printer, String size, String profile) {
    return '$printer tiene ahí una boquilla de $size mm y el perfil es para $profile mm';
  }

  @override
  String sliceNozzleMisfitRow(
    String n,
    String side,
    String size,
    String profile,
  ) {
    return 'Filamento $n, $side: boquilla $size mm, perfil $profile mm';
  }

  @override
  String get queueLabelField => 'Etiqueta';

  @override
  String get queueLabelPlaceholder => 'p. ej. #7652';

  @override
  String get queueLabelFilterHint => 'Filtrar por etiqueta';

  @override
  String get queueLabelSet => 'Establecer en';

  @override
  String get queueLabelRemove => 'Quitar';

  @override
  String queueLabelSemantic(String label) {
    return 'Etiqueta: $label';
  }

  @override
  String queueHistoryClearLabelledMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '¿Quitar del historial los $count trabajos que coinciden con el filtro?',
      one: '¿Quitar del historial el trabajo que coincide con el filtro?',
    );
    return '$_temp0';
  }

  @override
  String projectFileDoneOfTarget(int done, int target) {
    return 'Hecho $done / $target';
  }

  @override
  String projectFileDoneCount(int count) {
    return 'Hecho: $count';
  }

  @override
  String projectFilePrinting(int count) {
    return '$count imprimiendo';
  }

  @override
  String projectFileQueued(int count) {
    return '$count en cola';
  }

  @override
  String projectFileFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fallidas',
      one: '1 fallida',
    );
    return '$_temp0';
  }

  @override
  String projectFileRejected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rechazadas',
      one: '1 rechazada',
    );
    return '$_temp0';
  }

  @override
  String projectPlannedSets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count planificados',
      one: '1 planificado',
    );
    return '$_temp0';
  }

  @override
  String get projectFileFilterLabel => 'Estado de impresión';

  @override
  String get projectFileFilterAll => 'Todos';

  @override
  String get projectFileFilterNotStarted => 'Sin empezar';

  @override
  String get projectFileFilterQueued => 'En cola';

  @override
  String get projectFileFilterPrinting => 'Imprimiendo';

  @override
  String get projectFileFilterFailed => 'Fallidos';

  @override
  String get projectFileFilterDone => 'Hecho';

  @override
  String get projectFileFilterRemaining => 'Pendientes';

  @override
  String projectFileFilterOption(String name, int count) {
    return '$name ($count)';
  }

  @override
  String get projectFileFilterNoMatch =>
      'Ningún archivo coincide con el filtro.';

  @override
  String get queueVersions => 'Versiones';

  @override
  String get queueVersionsNote =>
      'Estas versiones se fijaron al poner el trabajo en cola. Para cambiarlas, cancélalo y vuelve a ponerlo en cola.';

  @override
  String get fmVersionsDeleteAll => 'Eliminar todas las versiones';

  @override
  String fmVersionsDeleteConfirm(int count, String name) {
    return 'Esto elimina las $count versiones de «$name».';
  }

  @override
  String fmVersionsDeleteElsewhere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de ellas están en otras carpetas.',
      one: '$count de ellas está en otra carpeta.',
    );
    return '$_temp0';
  }

  @override
  String fmVersionsUngroupConfirm(int count, String name) {
    return 'Las $count versiones de «$name» vuelven a ser archivos independientes. No se elimina ningún archivo.';
  }

  @override
  String get fmVersionsRemove => 'Quitar del grupo';

  @override
  String get fmVersionsRemoved => 'Quitado del grupo';

  @override
  String get fmVersionsLocked => 'No tiene permiso para cambiar este grupo';

  @override
  String get fmVersionsDeleteDenied =>
      'No tiene permiso para eliminar todas las versiones';

  @override
  String fmVersionsInFolder(String folder) {
    return 'en $folder';
  }

  @override
  String get fmVersionsInRoot => 'en la raíz de la biblioteca';

  @override
  String get fmVersionsElsewhere => 'en otra carpeta';

  @override
  String get fmVersionsMixed => 'Mixto';

  @override
  String get fmVersionsPartialTitle => '¿Añadir como un solo trabajo?';

  @override
  String fmVersionsPartialMessage(int selected, int total, String name) {
    return '$selected de $total versiones de «$name» están seleccionadas. ¿Añadir las $total como un solo trabajo con impresoras alternativas?';
  }

  @override
  String get fmVersionsAsOneJob => 'Como un solo trabajo';

  @override
  String get fmVersionsSelectedOnly => 'Solo la selección';

  @override
  String get preheatHeating => 'Precalentando';

  @override
  String get preheatSoaking => 'Estabilización térmica';

  @override
  String preheatSoakLeft(String time) {
    return 'quedan $time';
  }

  @override
  String preheatBed(String now, int target) {
    return 'Cama $now / $target °C';
  }

  @override
  String preheatChamber(String now, int target) {
    return 'Cámara $now / $target °C';
  }

  @override
  String get preheatStartNow => 'Iniciar ahora';

  @override
  String get preheatGone => 'El trabajo ya no se está precalentando';

  @override
  String preheatShortChamber(int reached, int target) {
    return 'La cámara llegó a $reached de $target °C, se inicia igualmente';
  }

  @override
  String preheatShortBed(int reached, int target) {
    return 'La cama llegó a $reached de $target °C, se inicia igualmente';
  }

  @override
  String preheatNoteChamber(int minutes, int reached, int target) {
    return 'Tras $minutes min de precalentamiento la cámara estaba a $reached de $target °C. Se envió igualmente.';
  }

  @override
  String preheatNoteBed(int minutes, int reached, int target) {
    return 'Tras $minutes min de precalentamiento la cama estaba a $reached de $target °C. Se envió igualmente.';
  }

  @override
  String get threedfpDescription =>
      'Busca filamentos por código de barras y consulta precios de tiendas con un enlace para volver a pedir en el formulario de bobina. Cada usuario conecta su propia cuenta; una cuenta gratuita permite 100 búsquedas al mes.';

  @override
  String get threedfpConnected => 'Conectado';

  @override
  String threedfpConnectedAs(String email) {
    return 'Conectado como $email';
  }

  @override
  String get threedfpConnectedToast => 'Conectado a 3D Filament Profiles';

  @override
  String threedfpPlan(String plan) {
    return 'Plan: $plan';
  }

  @override
  String get threedfpPlanFree => 'Gratuito';

  @override
  String get threedfpPlanApi => 'Acceso API';

  @override
  String threedfpQuota(int remaining, int limit) {
    return 'Quedan $remaining de $limit solicitudes este mes';
  }

  @override
  String get threedfpSyncNeedsApi =>
      'La sincronización de bobinas requiere acceso API en 3D Filament Profiles.';

  @override
  String get threedfpUpgrade => 'Obtener acceso API';

  @override
  String get threedfpDisconnect => 'Desconectar';

  @override
  String get threedfpDisconnected => 'Desconectado de 3D Filament Profiles';

  @override
  String get threedfpDeviceInstruction =>
      'Abre 3D Filament Profiles, comprueba que muestra este código y apruébalo. Bambuddy se conecta en cuanto lo hagas.';

  @override
  String get threedfpDeviceOpen => 'Abrir 3D Filament Profiles';

  @override
  String threedfpDeviceWaiting(String time) {
    return 'Esperando la aprobación… (el código caduca en $time)';
  }

  @override
  String get threedfpStartFailed =>
      'No se pudo iniciar la conexión con 3D Filament Profiles.';

  @override
  String get threedfpDenied =>
      'La conexión fue rechazada en 3D Filament Profiles.';

  @override
  String get threedfpExpired =>
      'El código ha caducado. Toca Conectar para intentarlo de nuevo.';

  @override
  String get threedfpPollFailed =>
      'Se perdió el contacto mientras se esperaba la aprobación. Inténtalo de nuevo.';

  @override
  String get threedfpAccountFailed =>
      'No se pudieron cargar los datos de la cuenta de 3D Filament Profiles.';

  @override
  String get threedfpDisconnectFailed =>
      'No se pudo desconectar de 3D Filament Profiles.';

  @override
  String get threedfpPlaceholder =>
      'Código de barras, ID de filamento o enlace';

  @override
  String get threedfpLookup => 'Buscar';

  @override
  String get threedfpPick => 'Coinciden varios filamentos. Elige uno:';

  @override
  String get threedfpNoResults =>
      'No se encontró nada en 3D Filament Profiles.';

  @override
  String get threedfpApplied => 'Completado desde 3D Filament Profiles';

  @override
  String threedfpLinkedTo(int id) {
    return 'Vinculado al filamento #$id de 3D Filament Profiles';
  }

  @override
  String get threedfpViewOn => 'Ver en 3D Filament Profiles';

  @override
  String get threedfpUnlink => 'Desvincular';

  @override
  String get threedfpReorder => 'Volver a pedir';

  @override
  String get threedfpNoStores => 'No se conoce ningún precio de tienda.';

  @override
  String get threedfpDiscontinued => 'Descatalogado';

  @override
  String get threedfpInStock => 'en stock';

  @override
  String get threedfpOutOfStock => 'agotado';

  @override
  String get threedfpLinkSaveFailed =>
      'La bobina se guardó, pero su vínculo con 3D Filament Profiles no.';

  @override
  String get threedfpErrorDisconnected =>
      '3D Filament Profiles ya no acepta la conexión. Vuelve a conectar en Ajustes.';

  @override
  String get threedfpErrorNoAccess =>
      'Tu plan de 3D Filament Profiles no incluye esto.';

  @override
  String get threedfpErrorRateLimited =>
      'Se alcanzó el límite de solicitudes de 3D Filament Profiles. Inténtalo más tarde.';

  @override
  String get threedfpErrorBadQuery =>
      'Introduce un código de barras, un ID de filamento o un enlace a un filamento.';

  @override
  String get threedfpErrorFailed =>
      'No se pudo contactar con 3D Filament Profiles.';

  @override
  String get serverSettingsThreedfpSubtitle =>
      'Búsqueda de filamentos por código de barras y precios';

  @override
  String get threedfpConnect => 'Conectar';

  @override
  String get threedfpConnectHint =>
      'Conéctelo en los ajustes del servidor para buscar bobinas';

  @override
  String get threedfpFill => 'Rellenar desde código, ID o enlace';

  @override
  String get threedfpScan => 'Escanear código de barras';

  @override
  String get threedfpScanHint =>
      'Apunte la cámara al código de barras de la caja o la bobina';

  @override
  String threedfpShops(int count) {
    return 'Tiendas: $count';
  }

  @override
  String get threedfpSearchAnother => 'Buscar otro';

  @override
  String get threedfpTitle => '3D Filament Profiles';

  @override
  String get threedfpLinkReadFailed =>
      'No se pudo leer el vínculo de esta bobina. Toca para reintentar.';

  @override
  String get cameraNoPermission => 'No tienes permiso para ver las cámaras';

  @override
  String get cameraOwnPrintOnly =>
      'Solo puedes ver la cámara mientras aquí se imprime un trabajo que pusiste en cola';

  @override
  String get groupCameraViewOwnHint =>
      'Solo mientras la impresora ejecuta una impresión que el propio usuario puso en cola.';

  @override
  String get queueSettingsInventoryColoursTitle =>
      'Mostrar colores del inventario';

  @override
  String get queueSettingsInventoryColoursDesc =>
      'Al imprimir en cualquier impresora de un modelo, ofrece colores del inventario no cargados, con sus existencias.';

  @override
  String get queueOverrideGroupLoaded => 'Cargados ahora';

  @override
  String get queueOverrideGroupInventory => 'En inventario, sin cargar';

  @override
  String get queueOverrideGroupSaved => 'Guardado con este trabajo';

  @override
  String queueStockSpools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bobinas',
      one: '1 bobina',
    );
    return '$_temp0';
  }

  @override
  String get queueStockNone => 'agotado en inventario';

  @override
  String get queueStockNoneWarning =>
      'No queda nada de este filamento en el inventario.';

  @override
  String get queueStockNoneWaits => 'El trabajo esperará hasta que se cargue.';

  @override
  String queueStockShortWarning(int required, int remaining) {
    return 'Este trabajo necesita $required g de este filamento; en el inventario hay $remaining g.';
  }

  @override
  String get notifEvtFilamentWait => 'Trabajo esperando filamento';

  @override
  String get notifEvtFilamentWaitDesc =>
      'Un trabajo en cola necesita filamento: cargarlo o comprarlo';

  @override
  String get notifFilamentWaitWhen => 'Aviso de filamento';

  @override
  String get notifFilamentWaitAlways => 'Siempre';

  @override
  String get notifFilamentWaitNoStock => 'Agotado';

  @override
  String get notifFilamentWaitNeedsSetting =>
      'Solo se envía mientras «Mostrar colores del inventario» está activado.';

  @override
  String get notifFilamentOutOfStockTitle => 'Filamento agotado';

  @override
  String notifFilamentWaitLoadBody(
    String jobs,
    String printer,
    String filament,
  ) {
    return '$jobs ($printer): carga $filament';
  }

  @override
  String notifFilamentWaitNoStockBody(
    String jobs,
    String printer,
    String filament,
  ) {
    return '$jobs ($printer) espera $filament';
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
    return 'Tu grupo no puede usar $filament';
  }

  @override
  String filamentBlockedFile(String filaments) {
    return 'Este archivo usa un filamento con el que tu grupo no puede imprimir: $filaments';
  }

  @override
  String get mappingStatusBlocked => 'Bloqueado';

  @override
  String get groupFilamentsTitle => 'Acceso a filamentos';

  @override
  String get groupFilamentsAdmins =>
      'Los administradores siempre pueden usar todos los filamentos.';

  @override
  String get groupFilamentsLimit => 'Limitar filamentos';

  @override
  String get groupFilamentsOpen =>
      'Sin límite: los miembros pueden imprimir con cualquier filamento.';

  @override
  String get groupFilamentsBlockMode => 'Bloquear estos filamentos';

  @override
  String get groupFilamentsAllowMode => 'Permitir solo estos filamentos';

  @override
  String get groupFilamentsMaterial => 'Tipo de material';

  @override
  String get groupFilamentsId => 'ID de filamento';

  @override
  String get groupFilamentsValue => 'Valor de la regla';

  @override
  String get groupFilamentsMaterialExample => 'p. ej. PETG';

  @override
  String get groupFilamentsIdExample => 'p. ej. GFG03';

  @override
  String get groupFilamentsAddRule => 'Añadir regla';

  @override
  String groupFilamentsRemoveRule(String value) {
    return 'Quitar $value';
  }

  @override
  String get groupFilamentsNoRules => 'Aún no hay reglas.';

  @override
  String get groupFilamentsEmptyAllow =>
      'Sin reglas, una lista de permitidos bloquea todos los filamentos.';

  @override
  String get groupFilamentsHint =>
      'Un tipo de material coincide por su nombre (PETG no coincide con PETG-CF); PA-CF, PA12-CF y PAHT-CF cuentan como un solo material, como los trata la impresora. Un ID de filamento es el ID del preajuste del laminador, p. ej. GFG03 para Bambu PETG Matte. Un miembro puede usar un filamento si alguno de sus grupos limitados lo permite.';

  @override
  String get groupFilamentsSummaryOpen => 'Sin límite';

  @override
  String groupFilamentsSummaryBlock(String values) {
    return 'Bloquea: $values';
  }

  @override
  String groupFilamentsSummaryAllow(String values) {
    return 'Solo: $values';
  }

  @override
  String get groupFilamentsDone => 'Listo';

  @override
  String get nozzleFlowTpuHigh => 'TPU flujo alto';

  @override
  String get nozzleFlowTpu285 => 'TPU 2,85 mm';

  @override
  String get nozzleFlowE3dHigh => 'E3D flujo alto';

  @override
  String get serverLabelPrinterSubtitle =>
      'Brother QL en la red del servidor, para todos';

  @override
  String get serverLabelPrinterType => 'Tipo de impresora';

  @override
  String get serverLabelPrinterOff => 'Desactivada';

  @override
  String get serverLabelPrinterBrotherQl => 'Brother QL (red)';

  @override
  String get serverLabelPrinterAddress => 'Dirección';

  @override
  String get serverLabelPrinterModel => 'Modelo de impresora';

  @override
  String get serverLabelPrinterTape => 'Cinta cargada';

  @override
  String get serverLabelPrinterTest => 'Impresión de prueba';

  @override
  String get serverLabelPrinterTestSent => 'Etiqueta de prueba enviada.';

  @override
  String serverLabelPrinterTestAnswered(int width, String media) {
    return 'Etiqueta de prueba enviada. La impresora respondió: cinta $media de $width mm';
  }

  @override
  String serverLabelPrinterTestErrors(String errors) {
    return 'La impresora informa: $errors';
  }

  @override
  String get serverLabelPrinterSaved => 'Impresora de etiquetas guardada';

  @override
  String get labelRollTemplate => 'Rollo (cinta de impresora de etiquetas)';

  @override
  String get labelRollTemplateHint =>
      'Cinta continua cortada a la longitud elegida.';

  @override
  String get labelRollMedia => 'Tamaño del soporte';

  @override
  String get labelRollLength => 'Longitud (mm)';

  @override
  String labelRollLengthInvalid(int min, int max) {
    return 'Introduce una longitud de $min a $max mm.';
  }

  @override
  String get labelSendServerPrinter => 'Impresora del servidor';

  @override
  String get labelServerPrintNote =>
      'Se imprime en blanco y negro en la impresora de etiquetas.';

  @override
  String labelServerPrintWrongTape(String media) {
    return 'La impresora de etiquetas tiene cinta de $media.';
  }

  @override
  String labelServerPrintTooMany(int max) {
    return 'Como máximo $max etiquetas a la vez. Elige menos bobinas.';
  }

  @override
  String labelServerPrintTooLong(int total, int max) {
    return '$total mm de cinta superan el límite de $max mm por impresión. Elige menos etiquetas o más cortas.';
  }

  @override
  String labelJobPrinting(int count) {
    return 'Imprimiendo etiquetas: $count…';
  }

  @override
  String labelJobPrinted(int count) {
    return 'Etiquetas impresas: $count';
  }

  @override
  String labelJobError(String reason) {
    return 'No se pudo imprimir: $reason';
  }

  @override
  String get labelJobFailed => 'Las etiquetas no se han impreso.';

  @override
  String get labelJobUnknown =>
      'El servidor ya no conoce esta impresión. Comprueba si salieron las etiquetas.';

  @override
  String get labelJobTimedOut =>
      'Sigue imprimiendo tras 30 minutos. Revisa la impresora de etiquetas.';

  @override
  String get labelJobUnreachable =>
      'El servidor dejó de responder. Comprueba si salieron las etiquetas.';

  @override
  String get spoolPrintLabelAfterSave => 'Imprimir etiqueta al guardar';

  @override
  String get spoolPrintLabelAfterSaveHint =>
      'En la impresora de etiquetas del servidor';

  @override
  String spoolLabelPrintFailed(String reason) {
    return 'Bobina guardada, pero la etiqueta no se imprimió: $reason';
  }

  @override
  String spoolLabelPrintPartial(int printed, int total, String reason) {
    return 'Bobinas guardadas, pero la impresión se detuvo tras $printed de $total etiquetas: $reason';
  }

  @override
  String get projectLabelAction => 'Imprimir etiqueta';

  @override
  String get projectLabelTitle => 'Etiqueta del proyecto';

  @override
  String get projectLabelQuantity => 'Cantidad en la bolsa';

  @override
  String get projectLabelQuantityHint => 'Déjalo vacío para no imprimirla';

  @override
  String projectLabelQuantityInvalid(int max) {
    return 'Introduce un número entero de 1 a $max.';
  }

  @override
  String get projectLabelNote => 'Nota';

  @override
  String get projectLabelCopies => 'Número de etiquetas';

  @override
  String get projectLabelPrint => 'Imprimir en la impresora del servidor';

  @override
  String get labelServerPrintRollOnly =>
      'La impresora del servidor solo admite el formato Rollo.';

  @override
  String labelServerPrintTooLongFixed(int total, int max) {
    return '$total mm de etiquetas superan el límite de $max mm por impresión. Elige menos.';
  }

  @override
  String spoolLabelsPrintFailed(String reason) {
    return 'Bobinas guardadas, pero las etiquetas no se imprimieron: $reason';
  }

  @override
  String get newsTitle => 'DoYouHost news';

  @override
  String get newsDesc =>
      'Anuncios sobre la app, descargados de news.doyouhost.dev. Desactivado: la app no contacta con ese servidor.';

  @override
  String get newsTurnOff => 'Desactivar DoYouHost news';

  @override
  String get newsOffNote => 'DoYouHost news está desactivado.';

  @override
  String get newsTurnOn => 'Activar';

  @override
  String get newsLoadFailed => 'No se pudo cargar esta publicación';

  @override
  String get newsVideoFailed => 'No se pudo descargar el vídeo';

  @override
  String newsDownloading(String received, String total) {
    return '$received de $total';
  }

  @override
  String get newsPostGone => 'Esta publicación ya no está disponible.';

  @override
  String get usageSectionTitle => 'Estadísticas de uso';

  @override
  String get usageSwitchTitle => 'Estadísticas de uso anónimas';

  @override
  String get usageSwitchDesc =>
      'Una vez al día: qué pantallas y botones se usan. Sin nombres de impresoras, archivos ni contraseñas. Desactivado: no se envía nada.';

  @override
  String get usageDetailsTitle => 'Qué se envía';

  @override
  String get usageDetailsSubtitle => 'La lista y un ejemplo';

  @override
  String get usagePromptTitle => '¿Ayudar a mejorar la app?';

  @override
  String get usagePromptBody =>
      'Una vez al día enviaremos un registro anónimo de las pantallas y botones que se usan. Sin nombres de impresoras, archivos ni contraseñas.';

  @override
  String get usagePromptDetails => 'Qué se envía exactamente';

  @override
  String get usagePromptAllow => 'Acepto';

  @override
  String get usagePromptDecline => 'No, gracias';

  @override
  String get usageSentHeader => 'Se envía';

  @override
  String get usageSentScreens => 'Pantallas abiertas';

  @override
  String get usageSentScreensEx => 'p. ej. Cola';

  @override
  String get usageSentTaps => 'Botones pulsados';

  @override
  String get usageSentTapsEx => 'p. ej. Añadir a la cola';

  @override
  String get usageSentWrites => 'Cambios aceptados por el servidor';

  @override
  String get usageSentWritesEx => 'p. ej. Iniciar impresión';

  @override
  String get usageSentSystem => 'Versión de la app y de Android, idioma';

  @override
  String get usageSentNote =>
      'Como máximo una vez al día, sin recuento ni hora de uso.';

  @override
  String get usageExampleHeader => 'Ejemplo: un día';

  @override
  String get usageNotSentHeader => 'No se envía';

  @override
  String get usageNotSentNames =>
      'Nombres de impresoras, archivos y filamentos';

  @override
  String get usageNotSentSecrets =>
      'Dirección del servidor, contraseñas y claves';

  @override
  String get usageNotSentDevice => 'Modelo del teléfono';

  @override
  String get usageSentServer => 'Versión del servidor bambuddy, solo números';

  @override
  String get usageServerNote =>
      'Se cuenta con Aptabase, software de código abierto, en el servidor propio del desarrollador.';

  @override
  String get addPrinterType => 'Tipo de impresora';

  @override
  String get addPrinterHost => 'Nombre de host o dirección IP';

  @override
  String get addPrinterPrinterUuid => 'UUID de la impresora';

  @override
  String get addPrinterOctoprintUrl => 'URL de OctoPrint';

  @override
  String get addPrinterApiUrl => 'URL de la API (opcional)';

  @override
  String get addPrinterApiUrlHelp =>
      'Solo para otro puerto o un proxy inverso.';

  @override
  String get addPrinterTokenOptional => 'Token de la API (opcional)';

  @override
  String get addPrinterApiKey => 'Clave de la API';

  @override
  String get addPrinterPassword => 'Contraseña o clave de la API';

  @override
  String get addPrinterAccessToken => 'Token de acceso';

  @override
  String get addPrinterUsername => 'Nombre de usuario';

  @override
  String get addPrinterUsernameHelp => 'Déjalo vacío para usar maker.';

  @override
  String get addPrinterRevealSecret => 'Mostrar clave o token';

  @override
  String get addPrinterHideSecret => 'Ocultar clave o token';

  @override
  String get addPrinterConnectionNoteHttp =>
      'El servidor comprueba la conexión antes de guardar, así que una dirección o clave incorrecta se notifica y no se crea nada.';

  @override
  String get addPrinterErrConnectionHttp =>
      'No se pudo conectar con la impresora. Revisa la dirección y la clave o el token.';

  @override
  String get addPrinterErrOctoprintKey =>
      'OctoPrint no aceptó la clave de la API. Copia una clave de usuario o de aplicación desde sus ajustes.';

  @override
  String addPrinterErrOctoprintPermissions(String permissions) {
    return 'A la clave de OctoPrint le faltan permisos: $permissions.';
  }

  @override
  String get editPrinterPowerWatts => 'Potencia al imprimir (W)';

  @override
  String get editPrinterPowerWattsHelp =>
      'Consumo medio, para la estimación de energía. Déjalo vacío si no hay.';

  @override
  String get editPrinterPowerWattsInvalid => 'Introduce un número de 0 a 10000';

  @override
  String get controllerMoveUnsupported =>
      'El firmware de esta impresora no acepta comandos de movimiento.';

  @override
  String get controllerNoTargetControl =>
      'El firmware de esta impresora no permite fijar aquí una temperatura.';

  @override
  String get cameraNotSetUp => 'Esta impresora no tiene una cámara configurada';

  @override
  String get pfmUpload => 'Subir archivo';

  @override
  String get pfmUploading => 'Subiendo…';

  @override
  String get pfmUploadUnsupported =>
      'Solo se pueden enviar a la impresora archivos G-code, BGCode y 3MF';

  @override
  String pfmUploaded(String name) {
    return 'Subido: $name';
  }

  @override
  String get pfmUploadExistsTitle => 'Ya está en la impresora';

  @override
  String pfmUploadExistsBody(String name) {
    return '$name ya está en esta carpeta.';
  }

  @override
  String get pfmKeepBoth => 'Conservar ambos';

  @override
  String get pfmReplace => 'Reemplazar';

  @override
  String get pfmKeepBothDesc => 'Guarda el nuevo archivo como copia numerada.';

  @override
  String get pfmReplaceDesc => 'Sobrescribe el archivo de la impresora.';

  @override
  String get pfmPrint => 'Imprimir';

  @override
  String get pfmPrintConfirmTitle => '¿Iniciar la impresión?';

  @override
  String pfmPrintConfirmBody(String file, String printer) {
    return '¿Imprimir $file en $printer ahora? Empieza en cuanto confirmes.';
  }

  @override
  String pfmPrintStarted(String file) {
    return 'Imprimiendo $file';
  }

  @override
  String get demoServerBody => '¿Qué servidor usas?';

  @override
  String get demoBambuddyDesc => 'Impresoras Bambu Lab';

  @override
  String get demoPrintbuddyDesc => 'También Klipper y OctoPrint';

  @override
  String editPrinterAbrasiveWearCost(String currency) {
    return 'Coste de desgaste abrasivo por hora de impresión ($currency)';
  }

  @override
  String get editPrinterAbrasiveWearCostHelp =>
      'Para filamentos con fibra de carbono o de vidrio (CF, GF): se cobra sobre su parte de la impresión. Vacío usa la tarifa normal.';

  @override
  String queueTimeUpTo(String duration) {
    return 'hasta $duration';
  }

  @override
  String get queueSortPosition => 'Posición';

  @override
  String get queueSortSchedule => 'Programación';

  @override
  String get queueSortPrintTime => 'Tiempo de impresión';

  @override
  String get queueSortShortestFirst =>
      '«Trabajo más corto primero» está activado, así que el servidor fija el orden.';

  @override
  String get queueTimesTitle => 'Tiempo de impresión por modelo de impresora';

  @override
  String get ctrlDryDryerSlots => 'Ranuras del secador';

  @override
  String get ctrlDrySlotNotLoaded => 'no cargada';

  @override
  String get ctrlDrySlotBypass => 'bypass';

  @override
  String ctrlDryAgoDays(int count) {
    return 'hace $count d';
  }

  @override
  String ctrlDryAgoHours(int count) {
    return 'hace $count h';
  }

  @override
  String get ctrlDryPlanLoading => 'Cargando los ajustes recomendados…';

  @override
  String get ctrlDryPlanFailed =>
      'No se pudieron cargar los ajustes recomendados, se muestra el ajuste del material';

  @override
  String get ctrlDryPlanNoSettings =>
      'Ninguna bobina del secador tiene ajustes de secado, se muestra el ajuste del material';

  @override
  String ctrlDryOverLimit(int count, int temp, String slots) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$temp °C supera lo que admiten las ranuras $slots',
      one: '$temp °C supera lo que admite la ranura $slots',
    );
    return '$_temp0';
  }

  @override
  String ctrlDryWantsTemp(String spool, int temp) {
    return '$spool necesita $temp °C y solo se secará en parte';
  }

  @override
  String ctrlDryWantsTempSlots(String slots, int temp) {
    return 'Las ranuras $slots necesitan $temp °C y solo se secarán en parte';
  }

  @override
  String ctrlDryTimeBy(int count, int hours, String slots) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$hours h fijadas por las ranuras $slots',
      one: '$hours h fijadas por la ranura $slots',
    );
    return '$_temp0';
  }

  @override
  String ctrlDryPullOut(int temp, String spools, int safeTemp) {
    return '$temp °C exige sacar del acceso del AMS el extremo del filamento de $spools; mientras siga cargado, el secador se limita a $safeTemp °C.';
  }

  @override
  String ctrlDryPullOutFirst(int temp) {
    return 'Usar $temp °C, lo sacaré';
  }

  @override
  String ctrlDryKeepLoaded(int temp) {
    return 'Usar $temp °C, dejarlo cargado';
  }

  @override
  String ctrlDryNotFullyDryable(String spool) {
    return 'Este AMS no puede secar $spool por completo.';
  }

  @override
  String ctrlDryNoSettingsFor(String spool) {
    return 'No hay ajustes de secado para $spool, no cuenta para la temperatura.';
  }

  @override
  String ctrlDrySpoolSlot(String spool, int slot) {
    return '$spool (ranura $slot)';
  }

  @override
  String ctrlDrySlotN(int slot) {
    return 'Ranura $slot';
  }

  @override
  String get ctrlDryStatNow => 'Ahora';

  @override
  String ctrlDryLeft(String time) {
    return 'quedan $time';
  }

  @override
  String ctrlDryOfTotal(String time) {
    return 'de $time';
  }

  @override
  String get ctrlDryRestart => 'Reiniciar';

  @override
  String get ctrlDryRestartNotIdle =>
      'El AMS no ha terminado de detener el ciclo anterior, así que el nuevo no se inició. Inténtalo de nuevo en un momento.';

  @override
  String ctrlDrySpools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bobinas',
      one: '$count bobina',
    );
    return '$_temp0';
  }

  @override
  String get ctrlDryStopTitle => '¿Detener el secado?';

  @override
  String ctrlDryStopBody(String ams) {
    return '$ams deja de calentar ahora y el ciclo termina.';
  }

  @override
  String get ctrlDrySlotAssign => 'Abre la ranura para asignar una bobina';

  @override
  String get ctrlDryDryerSlotsUnknown =>
      'El AMS aún no ha informado de qué ranuras calienta su secador';

  @override
  String get ctrlDryRotate => 'Girar las bobinas durante el secado';

  @override
  String get ctrlDryRotateUnavailable =>
      'Una ranura de este AMS está cargada hasta el cabezal, así que las bobinas no pueden girar. Retrae antes el filamento.';

  @override
  String get externalSlotsTitle => 'Ranuras externas';

  @override
  String get externalSlotsEdit => 'Nombre y enlace de las ranuras externas';

  @override
  String get externalSlotsIntro =>
      'Dale a cada entrada externa un nombre y, si quieres, un enlace a la página del dispositivo que la alimenta (un alimentador, un secador). El enlace se abre desde la hoja de la ranura.';

  @override
  String get externalSlotNameLink => 'Nombre y enlace';

  @override
  String get externalSlotName => 'Nombre';

  @override
  String get externalSlotLink => 'Enlace (opcional)';

  @override
  String get externalSlotLinkInvalid =>
      'Usa una dirección que empiece por http:// o https://.';

  @override
  String get externalSlotSave => 'Guardar';

  @override
  String get externalSlotSaveFailed =>
      'No se pudo guardar. Revisa los enlaces e inténtalo de nuevo.';

  @override
  String get externalSlotSaveError => 'No se pudo guardar. Inténtalo de nuevo.';

  @override
  String get externalSlotLoadFailed =>
      'No se pudieron cargar los nombres. Inténtalo de nuevo.';

  @override
  String externalSlotOpen(String name) {
    return 'Abrir $name';
  }

  @override
  String get externalSlotHasLink => 'Tiene un enlace';

  @override
  String sliceMixedHeading(int count) {
    return 'Filamento mezclado · $count';
  }

  @override
  String get sliceMixedHint =>
      'Se imprime alternando capas finas de los filamentos de arriba. No está cargado en una ranura.';

  @override
  String sliceMixedSlot(String n) {
    return 'Ranura $n';
  }

  @override
  String get sliceMixedTuned => 'Ajustado';

  @override
  String get sliceMixedUnused => 'No está en esta placa';

  @override
  String sliceMixedTuneTitle(String n) {
    return 'Ajustar la ranura $n';
  }

  @override
  String sliceMixedShareOf(String name) {
    return 'Proporción de $name';
  }

  @override
  String sliceMixedRemainder(String name, int percent) {
    return '$name: $percent% (el resto)';
  }

  @override
  String sliceMixedGradientStart(String name) {
    return 'Inicio · $name';
  }

  @override
  String sliceMixedGradientEnd(String name) {
    return 'Fin · $name';
  }

  @override
  String get sliceMixedMinShare => 'Cada filamento conserva al menos un 1 %.';

  @override
  String get sliceMixedBefore => 'Antes';

  @override
  String get sliceMixedAfter => 'Nuevo';

  @override
  String get sliceMixedReset => 'Restablecer';

  @override
  String get sliceMixedSave => 'Guardar';

  @override
  String get sliceMixedTune => 'Ajustar';

  @override
  String get sliceMixedSublayerOff =>
      'Las mezclas en degradado se imprimen como capas alternas 50/50 con las subcapas de color mezclado desactivadas.';

  @override
  String get sliceMixedTurnOn => 'Activar';

  @override
  String get sliceMixedVariableLayer =>
      'La subcapa de color mezclado está activada. Usarla con altura de capa variable puede afectar a la calidad de impresión.';

  @override
  String get sliceMixedOrca =>
      'OrcaSlicer no puede laminar filamentos mezclados. Cambia el slicer a Bambu Studio en Ajustes para laminar este proyecto.';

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
    return 'Ajustes del filamento: $slot';
  }

  @override
  String sliceFilamentSettingsTitle(String slot) {
    return '$slot: ajustes';
  }

  @override
  String get sliceFilamentSettingsHint =>
      'Solo para este laminado. Los campos vacíos conservan el valor del perfil.';

  @override
  String sliceFilamentSettingsUseFile(int count) {
    return 'Usar los ajustes de filamento del archivo ($count)';
  }

  @override
  String get sliceFilamentSettingsUseFileHint =>
      'Lo que el autor del archivo cambió para este filamento, ajustado a la impresora para la que se hizo. Un valor que escribas tiene prioridad.';

  @override
  String sliceFilamentSettingsFileValue(String value) {
    return 'Archivo: $value';
  }

  @override
  String sliceFilamentSettingsUseFileValue(
    String setting,
    String value,
    String slot,
  ) {
    return 'Usar $setting del archivo ($value) para $slot';
  }

  @override
  String get sliceFilamentSettingsFromPreset => 'Del perfil';

  @override
  String get sliceFilamentSettingsNotNumber => 'Introduce un número';

  @override
  String get sliceFilamentSettingsNotWhole => 'Introduce un número entero';

  @override
  String sliceFilamentSettingsRange(String min, String max) {
    return 'De $min a $max';
  }

  @override
  String sliceFilamentSettingsRangeAbove(String min, String max) {
    return 'Más de $min, hasta $max';
  }

  @override
  String get sliceFilamentSettingsReset => 'Restablecer';

  @override
  String sliceFilamentSettingsResetField(String setting) {
    return 'Restablecer $setting';
  }

  @override
  String get sliceFilamentSettingsSave => 'Guardar';

  @override
  String get sliceFilamentSettingNozzleTemperature =>
      'Temperatura de la boquilla';

  @override
  String get sliceFilamentSettingNozzleTemperatureFirstLayer =>
      'Temperatura de la boquilla, primera capa';

  @override
  String get sliceFilamentSettingFlowRatio => 'Ratio de flujo';

  @override
  String get sliceFilamentSettingRetractionLength => 'Longitud de retracción';

  @override
  String get sliceFilamentSettingMaxVolumetricSpeed =>
      'Velocidad volumétrica máxima';

  @override
  String get certProblemTitle => 'Problema con el certificado';

  @override
  String get certCauseWrongAddress => 'El certificado es de otra dirección';

  @override
  String get certCauseExpired => 'El certificado ha caducado';

  @override
  String get certCauseNotYetValid => 'El certificado aún no es válido';

  @override
  String get certCauseIncompleteChain =>
      'El servidor no envía la cadena de certificados completa';

  @override
  String get certCauseUnknownIssuer => 'Este teléfono no confía en el emisor';

  @override
  String certHintWrongAddress(String name, String host) {
    return 'El servidor envió un certificado emitido para $name. Te conectaste a $host. Usa ese nombre en su lugar.';
  }

  @override
  String get certHintWrongAddressNoName =>
      'El certificado se emitió para un nombre distinto del que usaste al conectarte. Usa el nombre del certificado.';

  @override
  String get certHintIncompleteChain =>
      'El servidor solo envía su propio certificado. Debería enviar también la cadena completa: usa fullchain.pem en lugar de cert.pem.';

  @override
  String get certHintUnknownIssuer =>
      'Si es tu propia autoridad de certificación, importa su certificado. Una autoridad pública también puede fallar si el servidor omite su certificado intermedio.';

  @override
  String certHintExpired(String date) {
    return 'Caducó el $date. Revisa el servidor y el reloj de este teléfono.';
  }

  @override
  String certHintNotYetValid(String date) {
    return 'Será válido el $date. Revisa el reloj de este teléfono.';
  }

  @override
  String get certHintOther =>
      'Este teléfono no pudo verificar el certificado. Compáralo con el que esperas.';

  @override
  String get certSheetSent => 'Lo que envió el servidor';

  @override
  String get certIssuedTo => 'Emitido para';

  @override
  String get certIssuedBy => 'Emitido por';

  @override
  String get certValid => 'Validez';

  @override
  String get certFingerprint => 'Huella (SHA-256)';

  @override
  String get certCopyFingerprint => 'Copiar huella';

  @override
  String get certFingerprintCopied => 'Huella copiada';

  @override
  String get certViewNote => 'Ver un certificado no significa confiar en él.';

  @override
  String get certUnavailable => 'No se pudo leer el certificado del servidor.';

  @override
  String get certHintClock => 'Revisa el servidor y el reloj de este teléfono.';

  @override
  String get queueSettingsWakeTitle =>
      'Encender una impresora que espera la placa';

  @override
  String get queueSettingsWakeDesc =>
      'Para un trabajo en cola de una impresora. Desactivado: una impresora apagada sigue apagada hasta que se confirme la placa. Activado: se enciende igualmente, por ejemplo para revisar la placa con su cámara.';

  @override
  String get archiveSettingsTitle => 'Archivo';

  @override
  String get serverSettingsArchiveSubtitle => 'Timelapses en la impresora';

  @override
  String get archiveDeleteTimelapseTitle =>
      'Borrar los timelapses de la impresora';

  @override
  String get archiveDeleteTimelapseDesc =>
      'Un timelapse se borra del almacenamiento de la impresora cuando ya está en el archivo y se ha comprobado su tamaño. Desactivado deja los vídeos en la impresora.';

  @override
  String get sliceOnePerPlate => 'Un archivo por placa';

  @override
  String get sliceOnePerPlateHint =>
      'Cada placa en su propio archivo numerado.';

  @override
  String get sliceAllPlatesSeparateHint =>
      'Los filamentos cubren cada ranura del proyecto.';

  @override
  String sliceAllPlatesSeparate(int count) {
    return 'Laminar $count placas en archivos separados';
  }

  @override
  String sliceDoneFiles(int count) {
    return 'Guardado en $count archivos';
  }

  @override
  String get queueEditAlsoPrintOn => 'Imprimir también en';

  @override
  String sliceObjectCount(int count) {
    return 'Cambios: $count';
  }

  @override
  String get sliceObjectNoSource =>
      'Este archivo no tiene guardado un modelo original sin laminar. Los controles de geometría no están disponibles.';

  @override
  String sliceObjectFallback(int index) {
    return 'Objeto $index';
  }

  @override
  String get sliceObjectsEmpty =>
      'No se han encontrado objetos que se puedan girar en este archivo.';

  @override
  String sliceObjectRotationAxis(String axis) {
    return 'Rotación del eje $axis en grados';
  }

  @override
  String sliceObjectRotateMinus(String axis, int degrees) {
    return 'Girar $axis en −$degrees grados';
  }

  @override
  String sliceObjectRotatePlus(String axis, int degrees) {
    return 'Girar $axis en +$degrees grados';
  }

  @override
  String sliceObjectPositionAxis(String axis) {
    return 'Posición $axis (mm)';
  }

  @override
  String get sliceObjectReset => 'Restablecer objeto';

  @override
  String get sliceObjectResetAll => 'Restablecer todos los cambios';

  @override
  String get sliceObjectRotate => 'Girar';

  @override
  String get sliceObjectMove => 'Mover';

  @override
  String get sliceObjectDegreesHint =>
      'Las rotaciones usan las coordenadas de la impresora en el orden X, Y y Z. Los desplazamientos de posición se expresan en milímetros respecto al origen.';

  @override
  String get sliceObjectOrientLocked =>
      'La orientación automática controla las rotaciones durante la vista previa y el laminado. Las rotaciones manuales se ignoran temporalmente.';

  @override
  String get sliceObjectArrangeLocked =>
      'La organización automática controla la colocación durante la vista previa y el laminado. Los desplazamientos manuales se ignoran temporalmente.';

  @override
  String get sliceObjects => 'Girar y mover objetos';

  @override
  String get sliceObjectsDone => 'Listo';

  @override
  String get sliceModelError => 'No se pudo cargar el modelo';

  @override
  String sliceModelHttpError(int status) {
    return 'El servidor no entregó el archivo del modelo ($status).';
  }

  @override
  String get labelGroupPrinter => 'Impresora de etiquetas';

  @override
  String get labelGroupSheet => 'Hoja de adhesivos, impresora normal';

  @override
  String get labelGroupAms => 'Soporte AMS';

  @override
  String get labelMoreOptions => 'Más opciones';

  @override
  String get labelServerPrinterSetUp => 'Configurar la impresora del servidor';

  @override
  String get inventoryLabelsDymo99012 => 'DYMO 99012 / 99013 (89 × 36 mm)';

  @override
  String get inventoryLabelsDymo11352 => 'DYMO 11352 (54 × 25 mm)';

  @override
  String get inventoryLabelsDymoHint =>
      'Una por página; imprímela con el controlador de DYMO.';

  @override
  String get labelSheetPage4x6 => '4 × 6 pulgadas';

  @override
  String stepLower(String step) {
    return 'Bajar $step';
  }

  @override
  String stepRaise(String step) {
    return 'Subir $step';
  }

  @override
  String stepDecrease(String step) {
    return 'Reducir $step';
  }

  @override
  String stepIncrease(String step) {
    return 'Aumentar $step';
  }

  @override
  String get dryTempLess => 'Temperatura: bajar 1°C';

  @override
  String get dryTempMore => 'Temperatura: subir 1°C';

  @override
  String get dryTimeLess => 'Tiempo: acortar una hora';

  @override
  String get dryTimeMore => 'Tiempo: alargar una hora';

  @override
  String get colorNameTeal => 'Verde azulado';

  @override
  String get colorWheelHint =>
      'Rueda de colores. También puedes escribir el color como código HEX';

  @override
  String pickerIconName(String icon) {
    String _temp0 = intl.Intl.selectLogic(icon, {
      'droplet': 'Gota',
      'flame': 'Llama',
      'ruler': 'Regla',
      'sparkles': 'Destellos',
      'square': 'Cuadrado',
      'cable': 'Cable',
      'wrench': 'Llave inglesa',
      'calendar': 'Calendario',
      'timer': 'Temporizador',
      'cog': 'Engranaje',
      'fan': 'Ventilador',
      'zap': 'Rayo',
      'wind': 'Viento',
      'thermometer': 'Termómetro',
      'layers': 'Capas',
      'box': 'Caja',
      'target': 'Diana',
      'refreshcw': 'Actualizar',
      'settings': 'Ajustes',
      'filter': 'Filtro',
      'circledot': 'Punto en un círculo',
      'globe': 'Globo',
      'link': 'Enlace',
      'externallink': 'Enlace externo',
      'book': 'Libro',
      'filetext': 'Documento',
      'home': 'Casa',
      'star': 'Estrella',
      'heart': 'Corazón',
      'bookmark': 'Marcador',
      'shoppingcart': 'Carrito',
      'music': 'Nota musical',
      'video': 'Vídeo',
      'image': 'Imagen',
      'camera': 'Cámara',
      'map': 'Mapa',
      'compass': 'Brújula',
      'coffee': 'Café',
      'gift': 'Regalo',
      'cloud': 'Nube',
      'database': 'Base de datos',
      'folder': 'Carpeta',
      'mail': 'Sobre',
      'phone': 'Teléfono',
      'user': 'Persona',
      'users': 'Personas',
      'server': 'Servidor',
      'terminal': 'Terminal',
      'code': 'Código',
      'other': 'Icono',
    });
    return '$_temp0';
  }

  @override
  String get sliceCopies => 'Copias de la bandeja';

  @override
  String get sliceCopiesHint =>
      'El laminador las coloca en una base. Falla si no caben.';

  @override
  String get sliceObjectCopiesLocked =>
      'El laminador coloca las copias: el movimiento manual se ignora.';

  @override
  String get airPurifier => 'Purificador de aire';

  @override
  String get airPurifierFan => 'Ventilador';

  @override
  String airPurifierFanRpm(String rpm) {
    return '$rpm rpm';
  }

  @override
  String get airPurifierFilterUsed => 'Filtro gastado';

  @override
  String get airPurifierModeMax => 'Máx.';

  @override
  String get airPurifierModeStandard => 'Estándar';

  @override
  String get airPurifierModeSilent => 'Silencioso';

  @override
  String get airPurifierModeOff => 'Apagado';

  @override
  String get spoolbuddyTitle => 'SpoolBuddy';

  @override
  String get serverSettingsSpoolbuddySubtitle =>
      'Peso a partir del que escanea';

  @override
  String get scanStartWeight => 'Escanear desde';

  @override
  String get scanStartWeightDesc =>
      'Lo más ligero se ignora, p. ej. una tapa antipolvo.';

  @override
  String get scanStartWeightFailed => 'No se pudo guardar el peso';

  @override
  String get scanStartWeightLess => 'Menos peso';

  @override
  String get scanStartWeightMore => 'Más peso';

  @override
  String get spoolbuddyNone => 'Ningún SpoolBuddy con este ajuste';

  @override
  String get liveviewChamber => 'Cámara de impresión';

  @override
  String liveviewNow(String camera) {
    return 'Vista en vivo: $camera';
  }

  @override
  String liveviewSwitching(String camera) {
    return 'Cambiando a: $camera…';
  }

  @override
  String liveviewSwitched(String camera) {
    return 'Vista en vivo: $camera. Bambu Studio y Handy también han cambiado.';
  }

  @override
  String get liveviewNotConfirmed =>
      'La impresora no confirmó el cambio. Puede que esté ocupada.';

  @override
  String liveviewChangedElsewhere(String camera) {
    return 'La vista en vivo se cambió desde otro sitio: $camera';
  }

  @override
  String get editPrinterDetectionCamera => 'Cámara de detección de fallos';

  @override
  String get editPrinterDetectionCameraHelp =>
      'La detección funciona mientras esta cámara está en la vista en vivo.';

  @override
  String get editPrinterDetectionAtStart => 'Activarla durante las impresiones';

  @override
  String get editPrinterDetectionAtStartHelp =>
      'Bambu Studio y Handy también cambian.';

  @override
  String get aiDetectionPaused => 'Detección en pausa';

  @override
  String aiDetectionPausedWhy(String wanted, String live) {
    return 'La detección de fallos usa la cámara «$wanted», pero en vivo está «$live».';
  }

  @override
  String aiDetectionSwitchBack(String camera) {
    return 'Cambiar a: $camera';
  }

  @override
  String aiDetectionReadLive(String camera) {
    return 'Detectar con: $camera';
  }

  @override
  String get aiDetectionReadLiveHelp => 'La vista en vivo no cambia.';

  @override
  String get plateCheckTitle => 'Comprobación de la placa';

  @override
  String get plateCheckSwitch => 'Comprobar antes de imprimir';

  @override
  String get plateCheckSwitchHint =>
      'Si hay algo en la placa, el servidor pausa la impresión.';

  @override
  String get plateCheckEmpty => 'La placa parece vacía';

  @override
  String get plateCheckNotEmpty => 'Hay algo en la placa';

  @override
  String plateCheckDifference(String difference) {
    return 'Diferencia: $difference';
  }

  @override
  String plateCheckConfidence(String confidence) {
    return 'Certeza: $confidence';
  }

  @override
  String get plateCheckNow => 'Comprobar ahora';

  @override
  String get plateCheckRunning => 'Comprobando la placa';

  @override
  String get plateCheckEditArea => 'Cambiar área';

  @override
  String plateCheckPhotos(int count, int max) {
    return 'Fotos de la placa vacía ($count de $max)';
  }

  @override
  String get plateCheckUnnamed => 'Sin nombre';

  @override
  String get plateCheckAddPhoto => 'Añadir foto';

  @override
  String get plateCheckFirstTitle => 'Haz una foto de la placa vacía';

  @override
  String get plateCheckFirstBody =>
      'Quita todo lo que haya encima. El servidor compara la placa con esta foto antes de cada impresión.';

  @override
  String plateCheckNoPhotoFrom(String camera) {
    return 'Aún no hay ninguna foto de esta cámara: $camera';
  }

  @override
  String get plateCheckTakePhoto => 'Hacer foto';

  @override
  String get plateCheckPhotoSaved => 'Foto guardada';

  @override
  String get plateCheckPhotoFailed => 'No se pudo guardar la foto';

  @override
  String get plateCheckDeleteTitle => '¿Eliminar esta foto?';

  @override
  String get plateCheckDeleteBody =>
      'El servidor dejará de comparar la placa con ella.';

  @override
  String get plateCheckArea => 'Área de la placa';

  @override
  String get plateCheckAreaHint =>
      'Arrastra el marco o sus esquinas para que abarque solo la placa.';

  @override
  String plateCheckAreaLeft(int percent) {
    return 'Desde la izquierda: $percent %';
  }

  @override
  String plateCheckAreaTop(int percent) {
    return 'Desde arriba: $percent %';
  }

  @override
  String plateCheckAreaWidth(int percent) {
    return 'Ancho: $percent %';
  }

  @override
  String plateCheckAreaHeight(int percent) {
    return 'Alto: $percent %';
  }

  @override
  String get plateCheckNotRun => 'No se pudo comprobar la placa';

  @override
  String plateCheckFailedBody(String printer, String reason) {
    return '$printer sigue imprimiendo. Motivo: $reason';
  }

  @override
  String get plateCheckNoFrame => 'la cámara no envió ninguna imagen';

  @override
  String get plateCheckBadFrame => 'no se pudo leer la imagen de la cámara';

  @override
  String get plateCheckAnalysisFailed => 'no se pudo analizar la imagen';

  @override
  String get plateCheckNoAnalysis =>
      'el servidor no tiene instalado el análisis de imágenes';

  @override
  String get plateCheckNoPhoto => 'no hay ninguna foto de la placa vacía';

  @override
  String get plateCheckNoCameraPhoto =>
      'aún no hay ninguna foto de la cámara en directo';

  @override
  String get plateCheckError => 'un error inesperado';

  @override
  String get plateCheckListChanged =>
      'La lista de fotos se acaba de actualizar. Inténtalo de nuevo.';

  @override
  String widgetUntil(String time) {
    return 'hasta las $time';
  }

  @override
  String widgetStale(String hours) {
    return 'Datos de hace $hours h';
  }

  @override
  String widgetLastState(String state) {
    return 'Último estado: $state. Toca para actualizar.';
  }

  @override
  String get widgetSettingsTitle => 'Widget';

  @override
  String get widgetSettingsAuto => 'La que esté imprimiendo';

  @override
  String get widgetSettingsPrinter => 'Impresora';

  @override
  String get widgetSettingsSave => 'Guardar';

  @override
  String get inventoryGroupSpools => 'Agrupar bobinas idénticas';

  @override
  String get inventoryStockByColour => 'Stock por color';
}
