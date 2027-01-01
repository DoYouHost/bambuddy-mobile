// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get printersTitle => 'Impressoras';

  @override
  String get changeServer => 'Alterar servidor';

  @override
  String get sessionExpired => 'Sessão expirada — inicie sessão novamente';

  @override
  String get signInRequiredTitle => 'Inicie sessão novamente';

  @override
  String get signInRequiredBody =>
      'O servidor rejeitou a palavra-passe guardada, por isso a aplicação deixou de a tentar — tentativas repetidas bloqueiam a conta. Inicie sessão novamente e use uma palavra-passe nova se tiver sido alterada.';

  @override
  String get signInRequiredAction => 'Iniciar sessão';

  @override
  String get signInRequiredTwoFactorBody =>
      'A sua conta passou a exigir um segundo fator, e a aplicação não o consegue fornecer em segundo plano — por isso deixou de iniciar sessão sozinha. Inicie sessão novamente e introduza o código.';

  @override
  String get signInRequiredMissingBody =>
      'Uma atualização de segurança ou um backup restaurado invalidou a chave que cifrava o início de sessão guardado. Mais nada foi perdido.';

  @override
  String get serverUnreachableStale =>
      'Servidor inacessível — os dados podem estar desatualizados';

  @override
  String get wsReconnecting =>
      'Sem ligação em tempo real — a atualizar a cada 5 s';

  @override
  String get connLive => 'Em direto';

  @override
  String get connLiveTooltip => 'Atualizações em tempo real via WebSocket';

  @override
  String get connPolling => 'Polling';

  @override
  String get connPollingTooltip =>
      'Sem ligação em direto — a atualizar a cada 5 s (REST)';

  @override
  String get connectFailed => 'Não foi possível ligar ao servidor';

  @override
  String get filePickerFailed => 'Não foi possível abrir a janela de ficheiros';

  @override
  String get retry => 'Tentar novamente';

  @override
  String get back => 'Voltar';

  @override
  String get searchPrinters => 'Pesquisar impressoras…';

  @override
  String get noPrinters => 'Nenhuma impressora — adicione-as no servidor';

  @override
  String noSearchResults(String query) {
    return 'Nenhum resultado para “$query”';
  }

  @override
  String get noPrintersMatchFilters =>
      'Nenhuma impressora corresponde aos filtros atuais';

  @override
  String get dashboardFilters => 'Filtros e ordenação';

  @override
  String get filterStatus => 'Estado';

  @override
  String get filtersClear => 'Limpar';

  @override
  String get hideOffline => 'Ocultar offline';

  @override
  String get statusAll => 'Todos';

  @override
  String get statusPrinting => 'A imprimir';

  @override
  String get statusIdle => 'Inativa';

  @override
  String get statusPaused => 'Pausada';

  @override
  String get statusFinished => 'Concluída';

  @override
  String get statusErrorFilter => 'Erro';

  @override
  String get statusOfflineFilter => 'Offline';

  @override
  String get addPrinterTitle => 'Adicionar impressora';

  @override
  String get addPrinterName => 'Nome';

  @override
  String get addPrinterIp => 'Endereço IP';

  @override
  String get addPrinterSerial => 'Número de série';

  @override
  String get addPrinterAccessCode => 'Código de acesso';

  @override
  String get addPrinterRevealAccessCode => 'Mostrar código de acesso';

  @override
  String get addPrinterHideAccessCode => 'Ocultar código de acesso';

  @override
  String get addPrinterModel => 'Modelo';

  @override
  String get addPrinterModelOptional => 'Opcional';

  @override
  String get addPrinterModelNone => 'Não definido';

  @override
  String get addPrinterLocation => 'Local';

  @override
  String get addPrinterLocationOptional => 'Opcional';

  @override
  String get printerLocationsManage => 'Gerir locais';

  @override
  String get addPrinterSubmit => 'Adicionar impressora';

  @override
  String get addPrinterConnectionNote =>
      'O servidor verifica a ligação antes de guardar, por isso um IP ou código de acesso errado é comunicado e nada é criado.';

  @override
  String get addPrinterRequiredField => 'Obrigatório';

  @override
  String get addPrinterSuccess => 'Impressora adicionada';

  @override
  String get addPrinterErrConnection =>
      'Não foi possível ligar à impressora. Verifique o endereço IP, o número de série e o código de acesso, e confirme que o modo apenas LAN está ativado.';

  @override
  String get addPrinterErrDuplicate =>
      'Já existe uma impressora com este número de série';

  @override
  String get addPrinterErrForbidden =>
      'Sem permissão para adicionar impressoras';

  @override
  String get addPrinterErrGeneric =>
      'Não foi possível adicionar a impressora. Tente novamente.';

  @override
  String get addPrinterAutoArchive =>
      'Arquivar impressões concluídas automaticamente';

  @override
  String get editPrinterTitle => 'Editar impressora';

  @override
  String get editPrinterSubmit => 'Guardar alterações';

  @override
  String get editPrinterSaved => 'Impressora guardada';

  @override
  String get editPrinterSerialLocked =>
      'O número de série não pode ser alterado';

  @override
  String get editPrinterAccessCodeKeep => 'Deixe vazio para manter o atual';

  @override
  String get editPrinterMaintenance => 'Modo manutenção';

  @override
  String get editPrinterMaintenanceHelp =>
      'Pausa a ligação, os trabalhos em fila e as notificações desta impressora.';

  @override
  String editPrinterWearCost(String currency) {
    return 'Custo de desgaste por hora de impressão ($currency)';
  }

  @override
  String get editPrinterWearCostHelp =>
      'Acrescentado apenas às novas impressões. Deixe vazio para desativar.';

  @override
  String get editPrinterWearCostInvalid => 'Introduza um número de 0 a 100000';

  @override
  String get editPrinterPreflightWarning =>
      'Algumas verificações de ligação falharam. Esta impressora pode aparecer como offline. Reveja as verificações abaixo, corrija o que puder ou guarde mesmo assim.';

  @override
  String get editPrinterSaveAnyway => 'Guardar mesmo assim';

  @override
  String get addPrinterScanTitle => 'Encontrar impressoras na rede';

  @override
  String get addPrinterSubnet => 'Sub-rede a analisar';

  @override
  String get addPrinterScanButton => 'Procurar impressoras na sub-rede';

  @override
  String get addPrinterDiscoverNetwork => 'Descobrir impressoras na rede';

  @override
  String addPrinterScanning(int scanned, int total) {
    return 'A analisar… $scanned/$total';
  }

  @override
  String get addPrinterScanningPlain => 'A analisar…';

  @override
  String get addPrinterScanNoResults => 'Nenhuma impressora encontrada';

  @override
  String get addPrinterScanError => 'A pesquisa falhou. Tente novamente.';

  @override
  String get addPrinterSubnetCustomOption => 'Sub-rede personalizada…';

  @override
  String get addPrinterSubnetCustomLabel => 'Sub-rede personalizada (CIDR)';

  @override
  String get addPrinterSubnetDockerNote =>
      'Docker detetado. Introduza a sub-rede da impressora em notação CIDR. Requer network_mode: host no docker-compose.yml.';

  @override
  String get addPrinterSubnetCustomNote =>
      'Use uma sub-rede personalizada se a impressora estiver numa rede diferente da do servidor. As portas FTP (990) e MQTT (8883) têm de estar acessíveis através do limite de encaminhamento.';

  @override
  String get addPrinterDiagnostic => 'Executar diagnóstico';

  @override
  String get addPrinterDiagnosticRunning => 'A executar diagnóstico…';

  @override
  String get addPrinterDiagnosticError =>
      'O diagnóstico falhou. Tente novamente.';

  @override
  String get diagOverallOk => 'Todas as verificações passaram';

  @override
  String get diagOverallWarnings => 'Concluído com avisos';

  @override
  String get diagOverallProblems => 'Problemas encontrados';

  @override
  String get diagCheckPortMqtt => 'Porta MQTT (8883)';

  @override
  String get diagCheckPortFtps => 'Porta FTPS (990)';

  @override
  String get diagCheckPortRtsps => 'Porta da câmara (322)';

  @override
  String get diagCheckNetworkMode => 'Modo de rede';

  @override
  String get diagCheckSubnet => 'Alcance da sub-rede';

  @override
  String get diagCheckMqttAuth => 'Credenciais MQTT';

  @override
  String get diagCheckDeveloperMode => 'Modo de programador / LAN';

  @override
  String get changeServerQuestion => 'Alterar servidor?';

  @override
  String get changeServerWarning =>
      'O perfil e as credenciais guardados serão removidos.';

  @override
  String get cancel => 'Cancelar';

  @override
  String get clear => 'Limpar';

  @override
  String get change => 'Alterar';

  @override
  String get noActivePrints => 'Nenhuma impressão ativa';

  @override
  String printingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count a imprimir',
      one: '$count a imprimir',
    );
    return '$_temp0';
  }

  @override
  String get nextAvailableLabel => 'Próxima disponível: ';

  @override
  String get tempNozzle => 'Bico';

  @override
  String get tempBed => 'Mesa';

  @override
  String get tempChamber => 'Câmara';

  @override
  String tempNozzleNumbered(String n) {
    return 'Bico $n';
  }

  @override
  String get ctrlFanPart => 'Ventoinha de arrefecimento da peça';

  @override
  String get ctrlFanAux => 'Ventoinha auxiliar';

  @override
  String get ctrlFanAux2 => 'Ventoinha auxiliar esquerda';

  @override
  String get ctrlFanChamber => 'Ventoinha da câmara';

  @override
  String get ctrlFanExhaust => 'Ventoinha de exaustão';

  @override
  String get ctrlFanPartShort => 'Peça';

  @override
  String get ctrlFanAuxShort => 'Aux.';

  @override
  String get ctrlFanAux2Short => 'Aux. esq.';

  @override
  String get ctrlFanChamberShort => 'Câmara';

  @override
  String get ctrlFanExhaustShort => 'Exaustão';

  @override
  String get ctrlFanPartLabel => 'Arrefecimento da peça';

  @override
  String get ctrlFanAuxLabel => 'Aux.';

  @override
  String get ctrlFanAux2Label => 'Aux. esq.';

  @override
  String get ctrlFanChamberLabel => 'Câmara';

  @override
  String get ctrlFanExhaustLabel => 'Exaustão';

  @override
  String get ctrlSpeed => 'Velocidade';

  @override
  String get ctrlLight => 'Luz da câmara';

  @override
  String get ctrlAirduct => 'Conduta de ar';

  @override
  String get ctrlAirductCooling => 'Arrefecimento';

  @override
  String get ctrlAirductHeating => 'Aquecimento';

  @override
  String get ctrlAirductPrintTitle =>
      'Alternar o modo da câmara durante uma impressão?';

  @override
  String get ctrlAirductPrintBody =>
      'Alternar entre aquecimento e arrefecimento a meio da impressão muda a temperatura a que a peça é feita e pode estragá-la.';

  @override
  String get ctrlOff => 'Desl.';

  @override
  String get ctrlSet => 'Definir';

  @override
  String get ctrlActivate => 'Ativar';

  @override
  String get ctrlNozzleActive => 'Ativo';

  @override
  String get amsDryer => 'Secador';

  @override
  String get ctrlDry => 'Secar';

  @override
  String get ctrlDrying => 'A secar';

  @override
  String get ctrlDryNotRunning => 'Parado';

  @override
  String get ctrlDryNotRunningHint =>
      'A impressora tem um temporizador de secagem, mas este não está a contar, e o AMS não indica secagem. O ciclo nunca começou ou foi pausado, por exemplo pelo limite de potência ou pela impressão atual.';

  @override
  String get ctrlDryStart => 'Iniciar';

  @override
  String get ctrlDryFilament => 'Filamento';

  @override
  String get ctrlDryTemp => 'Temperatura';

  @override
  String get ctrlDryDuration => 'Duração';

  @override
  String ctrlDryHours(int h) {
    return '$h h';
  }

  @override
  String get ctrlDryAutoIdle =>
      'Secagem automática quando a humidade está alta.';

  @override
  String get ctrlDryAutoQueue =>
      'Secagem automática entre as impressões da fila.';

  @override
  String get ctrlDryAutoWhilePrinting => 'Também durante impressões.';

  @override
  String get ctrlDryStartWhen => 'Hora de início';

  @override
  String get ctrlDryStartNow => 'Agora';

  @override
  String get ctrlDryStartAfter => 'Mais tarde';

  @override
  String get ctrlDryStartAt => 'Hora definida';

  @override
  String get ctrlDryPickTime => 'Escolha uma hora';

  @override
  String get ctrlDrySchedule => 'Agendar';

  @override
  String get ctrlDryScheduled => 'Secagem agendada';

  @override
  String get ctrlDryScheduleTimePast => 'Escolha uma hora no futuro';

  @override
  String ctrlDryScheduledFor(String time) {
    return 'Secagem às $time';
  }

  @override
  String get ctrlDryScheduledAsap =>
      'Secagem agendada, a aguardar a impressora';

  @override
  String get ctrlDryScheduleCancel => 'Cancelar secagem agendada';

  @override
  String get ctrlDryScheduleDismiss => 'Dispensar';

  @override
  String ctrlDryScheduleFailed(String reason) {
    return 'Falha na secagem agendada: $reason';
  }

  @override
  String get ctrlDryScheduleFailedUnknown => 'erro desconhecido';

  @override
  String get ctrlDryWaitPower => 'Ligue o adaptador de alimentação do AMS';

  @override
  String get ctrlDryWaitRetract => 'Recolha o filamento na saída do AMS';

  @override
  String get ctrlDryWaitBlocked => 'O AMS não pode iniciar a secagem agora';

  @override
  String get ctrlDryWaitAmsNotFound => 'A aguardar a deteção do AMS';

  @override
  String get ctrlDryWaitOffline => 'A aguardar que a impressora fique online';

  @override
  String get ctrlDryWaitBusy => 'A aguardar que a impressora fique livre';

  @override
  String get ctrlDryWaitAlreadyDrying => 'A aguardar que o ciclo atual termine';

  @override
  String get ctrlDryWaitInterrupted =>
      'Interrompida, recomeça quando a impressora estiver livre';

  @override
  String get ctrlMove => 'Mover';

  @override
  String get ctrlMoveHome => 'Levar tudo à origem';

  @override
  String get ctrlMoveHomeStarted => 'Retorno à origem iniciado';

  @override
  String get ctrlMoveStep => 'Passo';

  @override
  String get ctrlMoveZ => 'Z';

  @override
  String get ctrlMoveZUp => 'Subir';

  @override
  String get ctrlMoveZDown => 'Descer';

  @override
  String get ctrlMoveZUnknownDirection =>
      'O sentido do eixo Z desta impressora depende da versão do servidor, que não foi possível confirmar, por isso os movimentos em Z estão desativados aqui. Atualize o servidor ou volte a abrir este painel quando estiver acessível.';

  @override
  String get ctrlMoveZNoModel =>
      'Esta impressora não tem modelo definido no Bambuddy, por isso a aplicação não sabe se o Z move a placa ou a cabeça de impressão, e os movimentos em Z estão desativados aqui. Defina o modelo da impressora no Bambuddy para os usar.';

  @override
  String get ctrlMoveExtrude => 'Extrudir';

  @override
  String get ctrlMoveRetract => 'Retrair';

  @override
  String get ctrlMoveLength => 'Comprimento';

  @override
  String ctrlMoveMm(int d) {
    return '$d mm';
  }

  @override
  String ctrlMoveAxisPlus(String axis) {
    return 'Mover $axis, direção positiva';
  }

  @override
  String ctrlMoveAxisMinus(String axis) {
    return 'Mover $axis, direção negativa';
  }

  @override
  String get ctrlPause => 'Pausar';

  @override
  String get ctrlResume => 'Retomar';

  @override
  String get ctrlStop => 'Parar';

  @override
  String get ctrlStopConfirmTitle => 'Parar a impressão?';

  @override
  String get ctrlStopConfirmBody =>
      'Isto cancela a impressão atual. Não pode ser retomada.';

  @override
  String get ctrlForbidden => 'Sem permissão para controlar esta impressora';

  @override
  String get ctrlFailed => 'Não foi possível enviar o comando';

  @override
  String get skipObjectsTitle => 'Ignorar objetos';

  @override
  String get skipObjectsSkip => 'Ignorar';

  @override
  String get skipObjectsSkippedTag => 'Ignorado';

  @override
  String skipObjectsSkippedToast(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count objetos ignorados',
      one: '\"$names\" ignorado',
    );
    return '$_temp0';
  }

  @override
  String skipObjectsConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ignorar $count objetos?',
      one: 'Ignorar este objeto?',
    );
    return '$_temp0';
  }

  @override
  String skipObjectsConfirmBody(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '\"$names\" serão ignorados pelo resto desta impressão. Isto não pode ser anulado.',
      one:
          '\"$names\" será ignorado pelo resto desta impressão. Isto não pode ser anulado.',
    );
    return '$_temp0';
  }

  @override
  String skipObjectsSelectedCount(int count) {
    return '$count selecionados';
  }

  @override
  String get skipObjectsSelectHint =>
      'Toque num objeto acima ou abaixo para o selecionar e ignorar';

  @override
  String get skipObjectsMatchInfo => 'Compare os IDs com o ecrã da impressora';

  @override
  String get skipObjectsMatchHint =>
      'O ecrã da impressora mostra os IDs dos objetos na placa';

  @override
  String skipObjectsCounter(int skipped, int total) {
    return '$skipped/$total ignorados';
  }

  @override
  String skipObjectsActiveCount(int count) {
    return '$count ativos';
  }

  @override
  String skipObjectsWaitForLayer(int layer) {
    return 'Só é possível ignorar a partir da camada 2 (agora na camada $layer)';
  }

  @override
  String get skipObjectsEmpty => 'Nenhum objeto imprimível';

  @override
  String get skipObjectsEmptyHint =>
      'Os objetos são carregados quando uma impressão começa. Recarregue se estiver a decorrer uma impressão.';

  @override
  String get skipObjectsReload => 'Recarregar';

  @override
  String get skipObjectsLoadFailed =>
      'Não foi possível carregar os objetos imprimíveis.';

  @override
  String get speedSilent => 'Silencioso';

  @override
  String get speedStandard => 'Padrão';

  @override
  String get speedSport => 'Sport';

  @override
  String get speedLudicrous => 'Ludicrous';

  @override
  String get smartPlugOn => 'Ligada';

  @override
  String get smartPlugOff => 'Desligada';

  @override
  String get smartPlugUnreachable => 'Inacessível';

  @override
  String get smartPlugMonitorOnly => 'Apenas monitorização';

  @override
  String get smartPlugCantPowerOff =>
      'Não é possível cortar a alimentação durante a impressão';

  @override
  String get smartPlugOffConfirmTitle => 'Cortar a alimentação?';

  @override
  String get smartPlugOffConfirmBody =>
      'A impressora fica sem alimentação de imediato.';

  @override
  String get smartPlugTurnOff => 'Desligar';

  @override
  String get smartPlugOnConfirmTitle => 'Ligar a alimentação?';

  @override
  String get smartPlugOnConfirmBody => 'A impressora será ligada.';

  @override
  String get smartPlugTurnOn => 'Ligar';

  @override
  String powerWatts(int watts) {
    return '$watts W';
  }

  @override
  String get totalPowerTooltip => 'Consumo total de todas as tomadas';

  @override
  String get powerBreakdownTitle => 'Consumo de energia';

  @override
  String get powerUnassignedPlugs => 'Sem impressora atribuída';

  @override
  String get plugStateOn => 'Ligada';

  @override
  String get plugStateOff => 'Desligada';

  @override
  String get queueEmpty => 'A fila está vazia';

  @override
  String get queueAmsFromSlicer => 'AMS do slicer';

  @override
  String queueColorSubstitution(int slot, String got, String wanted) {
    return 'Slot $slot impresso em $got, o ficheiro pede $wanted';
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
  String get queueColorSubstitutionTitle => 'Impresso em outra cor';

  @override
  String get queueColorSubstitutionWhy =>
      'Nenhuma bobina na cor do ficheiro estava carregada, ou o slot foi escolhido manualmente.';

  @override
  String queueColorSubstitutionSlot(int slot) {
    return 'Slot $slot';
  }

  @override
  String get queueColorSubstitutionPrinted => 'Impresso em';

  @override
  String get queueColorSubstitutionWanted => 'O ficheiro pede';

  @override
  String queueAnyOfModels(String models) {
    return 'Qualquer um de: $models';
  }

  @override
  String get queueDeleteTitle => 'Remover da fila?';

  @override
  String get queueDeleteBody => 'Isto remove o item da fila de impressão.';

  @override
  String get queueDeleteConfirm => 'Remover';

  @override
  String get queueStart => 'Iniciar agora';

  @override
  String get queueStartNext => 'Iniciar em seguida';

  @override
  String get queueCancel => 'Cancelar';

  @override
  String get queueStop => 'Parar impressão';

  @override
  String get queueStopTitle => 'Parar esta impressão?';

  @override
  String get queueStopBody =>
      'A impressora deixa de imprimir e o item sai da fila. O que já foi impresso não pode ser retomado.';

  @override
  String get queueStopConfirm => 'Parar impressão';

  @override
  String get queueRemove => 'Remover da fila';

  @override
  String get queueRemoveStoppedTitle => 'Remover da fila?';

  @override
  String get queueRemoveStoppedBody =>
      'A impressora não mostra esta impressão como a decorrer. Remover tira o item da fila.';

  @override
  String get queueStopped => 'Impressão parada';

  @override
  String get queueRemoved => 'Removido da fila';

  @override
  String get queueRemovalStatusChanged =>
      'Este item já não está no estado mostrado. Atualize a fila e tente novamente.';

  @override
  String queueResumeBanner(String printer, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trabalhos ignorados',
      one: '1 trabalho ignorado',
    );
    return '$printer: $_temp0 após uma impressão falhada';
  }

  @override
  String queueResumeModelBanner(String model, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trabalhos aguardam',
      one: '1 trabalho aguarda',
    );
    return 'Qualquer $model: $_temp0 após uma impressão falhada';
  }

  @override
  String queueResumeModelConfirmBody(String model) {
    return 'Os trabalhos em espera começam na próxima impressora $model livre. As impressoras estão prontas?';
  }

  @override
  String get queueResumeButton => 'Retomar';

  @override
  String get queueResumeConfirmTitle => 'Retomar a fila após uma falha?';

  @override
  String queueResumeConfirmBody(int count, String printer) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trabalhos ignorados voltam',
      one: '1 trabalho ignorado volta',
    );
    return '$_temp0 à fila de $printer. A impressora está pronta?';
  }

  @override
  String queueResumed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trabalhos de volta na fila',
      one: '1 trabalho de volta na fila',
      zero: 'Fila retomada',
    );
    return '$_temp0';
  }

  @override
  String queueSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selecionados',
      one: '1 selecionado',
    );
    return '$_temp0';
  }

  @override
  String get queueSelectAll => 'Selecionar todos em espera';

  @override
  String get queueBulkEdit => 'Editar selecionados';

  @override
  String queueBulkTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Editar $count itens',
      one: 'Editar 1 item',
    );
    return '$_temp0';
  }

  @override
  String get queueBulkIntro =>
      'Só o que for escolhido muda. Toque numa opção novamente para a desfazer.';

  @override
  String get queueBulkNoChange => 'Sem alteração';

  @override
  String get queueBulkUnassigned => 'Sem impressora (não atribuído)';

  @override
  String get queueBulkQueueOptions => 'Opções da fila';

  @override
  String get queueBulkApply => 'Aplicar alterações';

  @override
  String get queueOptUseAms => 'Usar AMS';

  @override
  String queueBulkUpdated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens atualizados',
      one: '1 item atualizado',
    );
    return '$_temp0';
  }

  @override
  String get queueBulkNothingUpdated => 'Nada mudou';

  @override
  String queueBulkSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ignorados',
      one: '1 ignorado',
    );
    return '$_temp0';
  }

  @override
  String get queueNoFreePrinters => 'Nenhuma impressora livre de momento';

  @override
  String get queuePrintStarted => 'Impressão iniciada';

  @override
  String get queueStatusPending => 'A aguardar';

  @override
  String get queueStatusScheduled => 'Agendado';

  @override
  String get queueStatusPrinting => 'A imprimir';

  @override
  String get queueStatusPaused => 'Pausado';

  @override
  String get archiveSearchHint => 'Pesquisar no arquivo';

  @override
  String get archiveEmpty => 'Nenhuma impressão arquivada';

  @override
  String get archiveNoMatches => 'Nenhuma impressão corresponde aos filtros';

  @override
  String get archiveFilters => 'Filtros';

  @override
  String get archiveFiltersClear => 'Limpar filtros';

  @override
  String get archiveSortLabel => 'Ordenar por';

  @override
  String get archiveSortDateDesc => 'Mais recentes primeiro';

  @override
  String get archiveSortDateAsc => 'Mais antigas primeiro';

  @override
  String get archiveSortNameAsc => 'Nome (A–Z)';

  @override
  String get archiveSortNameDesc => 'Nome (Z–A)';

  @override
  String get archiveSortSizeDesc => 'Maiores primeiro';

  @override
  String get archiveSortSizeAsc => 'Menores primeiro';

  @override
  String get archiveFilterFileType => 'Ficheiros';

  @override
  String get archiveFileTypeAll => 'Todos os ficheiros';

  @override
  String get archiveFileTypeGcode => 'Fatiados';

  @override
  String get archiveFileTypeSource => 'Origem';

  @override
  String get archiveFilterFlags => 'Mostrar';

  @override
  String get archiveFilterFavorites => 'Favoritos';

  @override
  String get archiveFilterHideFailed => 'Ocultar falhadas';

  @override
  String get archiveFilterHideDuplicates => 'Ocultar duplicadas';

  @override
  String get archiveFilterPrinter => 'Impressora';

  @override
  String get archiveFilterMaterial => 'Material';

  @override
  String get archiveFilterColors => 'Cores';

  @override
  String get archiveColorModeAny => 'Qualquer';

  @override
  String get archiveColorModeAll => 'Todas';

  @override
  String get archiveFavorite => 'Adicionar aos favoritos';

  @override
  String get archiveUnfavorite => 'Remover dos favoritos';

  @override
  String get archiveFavoriteFailed => 'Não foi possível atualizar o favorito';

  @override
  String get archiveReprint => 'Reimprimir';

  @override
  String get archiveAddToQueue => 'Adicionar à fila';

  @override
  String get archiveReprintNoQueue => 'Sem permissão para adicionar à fila';

  @override
  String get archiveReprintNotAllowed => 'Sem permissão para reimprimir isto';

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
  String get archiveMediaAction => 'Gravações e fotos';

  @override
  String get archiveMediaOnServer => 'No servidor';

  @override
  String archiveMediaOnPrinter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Na impressora ($count)',
      zero: 'Na impressora',
    );
    return '$_temp0';
  }

  @override
  String get archiveMediaSearching => 'A procurar na impressora…';

  @override
  String get archiveMediaNothingOnPrinter => 'Nada na impressora';

  @override
  String archiveMediaPhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fotos',
      one: 'uma foto',
    );
    return '$_temp0';
  }

  @override
  String get archiveMediaKindTimelapse => 'Timelapse';

  @override
  String get archiveMediaKindIpcam => 'Câmara';

  @override
  String archiveMediaDownloadSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ficheiros',
      one: 'um ficheiro',
      zero: 'selecionados',
    );
    return 'Transferir $_temp0';
  }

  @override
  String get archiveMediaSaved => 'Vídeo guardado';

  @override
  String get archiveMediaNoFilePermission =>
      'Sem permissão para os ficheiros da impressora';

  @override
  String get archiveMediaPrinterMissing => 'A impressora já não existe';

  @override
  String get archiveMediaTimelapseUnavailable =>
      'Timelapses: sem resposta da impressora';

  @override
  String get archiveMediaIpcamUnavailable =>
      'Câmara: sem resposta da impressora';

  @override
  String archivePlate(int plate) {
    return 'Placa $plate';
  }

  @override
  String archivePlateDetail(int plate) {
    return 'Placa $plate de um ficheiro com várias placas';
  }

  @override
  String get archivePhotosTitle => 'Fotos';

  @override
  String get archivePhotosEmpty => 'Nenhuma foto desta impressão';

  @override
  String get archivePhotoFailed => 'Não foi possível carregar esta foto.';

  @override
  String get archiveFilamentUsed => 'Filamento usado';

  @override
  String archiveFilamentGrams(String grams) {
    return '$grams g';
  }

  @override
  String archiveFilamentActual(String grams, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Usado $grams em $count execuções',
      one: 'Usado $grams',
    );
    return '$_temp0';
  }

  @override
  String get archiveFilamentNoActual => 'Nenhum consumo registado';

  @override
  String get archiveFilamentSaving => 'A guardar';

  @override
  String get archiveFilamentNone => 'Não registado';

  @override
  String get archiveFilamentLabel => 'Peso (g)';

  @override
  String get archiveFilamentNotANumber =>
      'Introduza um número ou deixe vazio para limpar o peso.';

  @override
  String archiveFilamentOutOfRange(String max) {
    return 'Um peso entre 0 e $max g.';
  }

  @override
  String get archiveFilamentSaved => 'Peso do filamento guardado';

  @override
  String get archiveFilamentUnsupported =>
      'Este servidor ainda não guarda um peso de filamento introduzido. Atualize o servidor.';

  @override
  String get archiveHasTimelapse => 'Tem timelapse';

  @override
  String archiveHasPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tem $count fotos',
      one: 'Tem uma foto',
    );
    return '$_temp0';
  }

  @override
  String get timelapseTitle => 'Timelapse';

  @override
  String get timelapseError => 'Não foi possível reproduzir este timelapse.';

  @override
  String timelapseHttpError(int status) {
    return 'O servidor não entregou este timelapse ($status).';
  }

  @override
  String get timelapseStalled =>
      'O servidor está a enviar o vídeo, mas o leitor nunca o iniciou.';

  @override
  String get timelapsePlay => 'Reproduzir';

  @override
  String get timelapsePause => 'Pausar';

  @override
  String get timelapseSave => 'Guardar na galeria';

  @override
  String get timelapseShare => 'Partilhar';

  @override
  String get timelapseSaved => 'Guardado na galeria';

  @override
  String get timelapseSaveFailed => 'Não foi possível guardar o vídeo';

  @override
  String get timelapseSaveDenied =>
      'O Bambuddy precisa de permissão para gravar na galeria nesta versão do Android.';

  @override
  String get timelapseEdit => 'Editar';

  @override
  String get timelapseEditSave => 'Guardar';

  @override
  String get timelapseEditTitle => 'Editar timelapse';

  @override
  String get timelapseEditTrim => 'Cortar';

  @override
  String get timelapseEditSpeed => 'Velocidade';

  @override
  String timelapseEditOutput(String length) {
    return 'Resultado: $length';
  }

  @override
  String timelapseEditSource(String length, int width, int height) {
    return 'Original: $length em $width×$height';
  }

  @override
  String get timelapseEditSaveTitle => 'Substituir a gravação?';

  @override
  String get timelapseEditSaveMessage =>
      'O servidor recodifica o timelapse e substitui o original. Não há cópia para voltar atrás.';

  @override
  String get timelapseEditProcessing =>
      'O servidor está a recodificar o vídeo. Num anfitrião pequeno isto demora minutos — sair deste ecrã não o interrompe.';

  @override
  String get timelapseEdited => 'Timelapse atualizado';

  @override
  String get gcodeViewerTitle => 'Pré-visualização do G-code';

  @override
  String get gcodeViewerOpen => 'Pré-visualizar G-code';

  @override
  String get gcodeViewerError =>
      'Não foi possível carregar a pré-visualização do G-code.';

  @override
  String get gcodeViewerLoading => 'A transferir G-code…';

  @override
  String get gcodeViewerParsing => 'A ler o trajeto da ferramenta…';

  @override
  String get gcodeViewerTravels => 'Movimentos de deslocação';

  @override
  String get gcodeViewerColorByFilament => 'Filamento';

  @override
  String get gcodeViewerColorByFeature => 'Tipo';

  @override
  String get gcodeViewerColorByHeight => 'Altura';

  @override
  String get gcodeViewerColorByWidth => 'Largura';

  @override
  String get gcodeSingleLayer => 'camada única';

  @override
  String gcodeViewerFilamentSlot(int n) {
    return 'Filamento $n';
  }

  @override
  String get gcodeViewerEmpty =>
      'Não há trajeto neste ficheiro — ainda não foi fatiado.';

  @override
  String gcodeViewerHttpError(int status) {
    return 'O servidor não entregou o G-code deste ficheiro ($status).';
  }

  @override
  String get gcodeFeatureWall => 'Paredes';

  @override
  String get gcodeFeatureSparseInfill => 'Preenchimento esparso';

  @override
  String get gcodeFeatureSolidInfill => 'Preenchimento sólido';

  @override
  String get gcodeFeatureSkirt => 'Skirt / borda';

  @override
  String get gcodeFeatureSupport => 'Suporte';

  @override
  String get gcodeFeatureGapFill => 'Preenchimento de lacunas';

  @override
  String get gcodeFeatureBridge => 'Ponte / saliência';

  @override
  String get gcodeFeatureIroning => 'Passar a ferro';

  @override
  String get gcodeFeaturePrimeTower => 'Torre de limpeza';

  @override
  String get archiveNo3mfTitle =>
      'Algumas impressões recentes foram arquivadas sem miniaturas';

  @override
  String get archiveNo3mfBody =>
      'O slicer não deixou o .gcode.3mf no cartão da impressora, por isso o Bambuddy não conseguiu obter a miniatura nem os metadados do slicer. Normalmente \"Store sent files on external storage\" está desativado no separador Device do slicer.';

  @override
  String get archiveNo3mfTitleInternal =>
      'Algumas impressões recentes ficaram no armazenamento interno da impressora';

  @override
  String get archiveNo3mfBodyInternal =>
      'O Bambu Studio colocou o ficheiro fatiado no armazenamento interno da impressora em vez do cartão, por isso não havia nada para ler por FTP. Nas séries H2 e na P2S o botão Imprimir faz sempre isso — ativar a definição do slicer não muda nada. Estas impressões continuam arquivadas com nome e tempos, só sem miniatura nem metadados do slicer. Para um arquivo completo, inicie a impressão pelo Bambuddy ou fatie no OrcaSlicer — nos dois casos com um cartão ou pen na impressora.';

  @override
  String get archiveNo3mfTitleNoStorage =>
      'Algumas impressões recentes não puderam ser arquivadas — sem armazenamento na impressora';

  @override
  String get archiveNo3mfBodyNoStorage =>
      'A impressora indica que não há cartão nem pen no leitor, por isso o ficheiro fatiado não tinha onde ficar e o Bambuddy não tinha o que ler. Insira um e a próxima impressão será arquivada por completo.';

  @override
  String get archiveNo3mfDocs => 'Ver o passo 4 da instalação';

  @override
  String get archiveNo3mfDocsWhy => 'Porque é que isto acontece';

  @override
  String get archiveNo3mfDismiss => 'Dispensar este aviso';

  @override
  String get archiveNotSliceable =>
      'Esta impressão não tem ficheiro de origem nem modelo, por isso não pode voltar a ser fatiada.';

  @override
  String get archiveDelete => 'Eliminar';

  @override
  String get archiveDeleteTitle => 'Eliminar impressão?';

  @override
  String archiveDeleteBody(String name) {
    return 'Remover \"$name\" do arquivo.';
  }

  @override
  String get archiveDeletePurgeStats => 'Remover também das estatísticas';

  @override
  String get archiveDeletePurgeStatsHint =>
      'Caso contrário, a impressão continua nos totais das estatísticas.';

  @override
  String get archiveDeleted => 'Impressão eliminada';

  @override
  String get archiveDeleteFailed => 'Não foi possível eliminar a impressão';

  @override
  String get archiveSelectAll => 'Selecionar tudo';

  @override
  String archiveSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selecionados',
      one: '1 selecionado',
    );
    return '$_temp0';
  }

  @override
  String archiveDeleteSelectedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Eliminar $count impressões?',
      one: 'Eliminar 1 impressão?',
    );
    return '$_temp0';
  }

  @override
  String get archiveDeleteSelectedBody =>
      'Remover do arquivo as impressões selecionadas.';

  @override
  String archiveDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impressões eliminadas',
      one: '1 impressão eliminada',
    );
    return '$_temp0';
  }

  @override
  String archiveDeleteSomeFailed(int ok, int failed) {
    return '$ok eliminadas, $failed falharam';
  }

  @override
  String get archivePurgeOlder => 'Limpar impressões antigas…';

  @override
  String get archivePurgeTitle => 'Limpar impressões antigas';

  @override
  String get archivePurgeOlderThan => 'Mais antigas que';

  @override
  String archivePurgeDaysOption(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days dias',
      one: '1 dia',
    );
    return '$_temp0';
  }

  @override
  String archivePurgePreview(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impressões · $size',
      one: '1 impressão · $size',
    );
    return '$_temp0';
  }

  @override
  String get archivePurgeNothing => 'Nenhuma impressão mais antiga que isso.';

  @override
  String get archivePurgePreviewError =>
      'Não foi possível carregar a pré-visualização.';

  @override
  String archivePurgeResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impressões limpas',
      one: '1 impressão limpa',
      zero: 'Nenhuma impressão limpa',
    );
    return '$_temp0';
  }

  @override
  String get pickPrinterTitle => 'Escolha uma impressora';

  @override
  String get detailsShow => 'Detalhes';

  @override
  String get detailsHide => 'Ocultar detalhes';

  @override
  String get cameraTooltip => 'Câmara';

  @override
  String get cameraConnecting => 'A ligar à câmara…';

  @override
  String get cameraError => 'Não foi possível carregar a transmissão da câmara';

  @override
  String get cameraDemoUnavailable =>
      'Esta impressora de demonstração está offline, por isso não há imagem da câmara.';

  @override
  String get nozzleRack => 'Suporte de bicos';

  @override
  String get nozzleRackMounted => 'na cabeça de impressão';

  @override
  String nozzleRackPosition(int position, String diameter) {
    return 'Posição $position: $diameter mm';
  }

  @override
  String nozzleRackPositionEmpty(int position) {
    return 'Posição $position: vazia';
  }

  @override
  String get externalInputs => 'Entradas externas';

  @override
  String externalInputsEmpty(int count) {
    return 'Todas as $count entradas externas estão vazias';
  }

  @override
  String get externalSpool => 'Bobina externa';

  @override
  String get traySlotEmpty => 'Vazio';

  @override
  String get traySlotUnconfigured => 'Não configurado';

  @override
  String get amsSlotFilament => 'Filamento';

  @override
  String get amsLoad => 'Carregar';

  @override
  String get amsUnload => 'Descarregar';

  @override
  String get amsRfidReread => 'Reler etiqueta';

  @override
  String get amsLoadStarted => 'A carregar filamento…';

  @override
  String get amsUnloadStarted => 'A descarregar filamento…';

  @override
  String get amsRfidRereadStarted => 'A reler a etiqueta…';

  @override
  String amsFeedTitle(String slot) {
    return 'Alimentar $slot em qual bico?';
  }

  @override
  String get amsFeedPrompt =>
      'O Filament Track Switch pode encaminhar este slot para qualquer um dos bicos, por isso a impressora não consegue saber para onde o filamento deve ir.';

  @override
  String get amsFeedAlreadyLoaded => 'já carregado';

  @override
  String get amsSwitchNotReady =>
      'O Filament Track Switch ainda não está configurado. Atribua cada AMS a uma entrada na impressora e tente novamente.';

  @override
  String get amsUnloadSlotNotLoaded => 'Nenhum bico é alimentado por este slot';

  @override
  String amsUnloadAms3h(int slot) {
    return 'A descarregar o slot $slot. Quando a impressora pedir, puxe o filamento de volta para fora do AMS 3H à mão.';
  }

  @override
  String amsLoadAms3hEmpty(int slot) {
    return 'O slot $slot está sem filamento. Empurre-o na entrada até o AMS 3H o puxar, depois carregue de novo.';
  }

  @override
  String dryAms3hSlots(int a, int b) {
    return 'O AMS 3H seca apenas os slots $a e $b';
  }

  @override
  String get amsActionsWhilePrinting =>
      'Indisponível enquanto a impressora imprime';

  @override
  String get amsSlotConfigure => 'Configurar slot';

  @override
  String get amsSlotConfigTitle => 'Configuração do slot';

  @override
  String get amsSlotConfigSearch => 'Pesquisar predefinições';

  @override
  String get amsSlotConfigColour => 'Cor';

  @override
  String get amsSlotConfigApply => 'Gravar na impressora';

  @override
  String get amsSlotConfigStarted => 'A configurar o slot…';

  @override
  String get amsSlotConfigNameNotSaved =>
      'Slot configurado, mas não foi possível guardar o nome da predefinição';

  @override
  String get amsSlotConfigEmpty =>
      'Nenhuma predefinição de filamento disponível';

  @override
  String get amsSlotConfigNoMatch =>
      'Nenhuma predefinição corresponde à pesquisa';

  @override
  String get amsSlotConfigCloudHint =>
      'Inicie sessão no Bambu Cloud para escolher entre as suas predefinições.';

  @override
  String get amsSlotConfigCloudAction => 'Iniciar sessão';

  @override
  String get amsSlotConfigTierLocal => 'Importadas';

  @override
  String get amsSlotConfigTierCloud => 'Bambu Cloud';

  @override
  String get amsSlotConfigTierBuiltin => 'Integradas';

  @override
  String amsSlotConfigOnlyPrinter(String model) {
    return 'Só para $model';
  }

  @override
  String amsSlotConfigOnlyPrinterHiding(String model, int hidden) {
    return 'Só para $model ($hidden ocultas)';
  }

  @override
  String get amsSlotConfigModelUnknown =>
      'Modelo da impressora desconhecido — a mostrar todas as predefinições';

  @override
  String get amsSlotConfigCurrent => 'Atual';

  @override
  String get amsSlotConfigKProfile => 'Perfil K';

  @override
  String amsSlotConfigKProfileDefault(String value) {
    return 'Padrão (K $value)';
  }

  @override
  String get amsSlotConfigKProfileOther => 'Outros perfis';

  @override
  String get amsSlotConfigKProfileNone =>
      'Esta impressora não tem perfis K guardados para este bico';

  @override
  String get amsSlotConfigKProfileUnavailable =>
      'Não foi possível ler os perfis K da impressora';

  @override
  String amsSlotConfigNozzleGuess(String diameter) {
    return 'A impressora não indicou o tamanho do bico — a assumir $diameter mm';
  }

  @override
  String amsSlotConfigKProfileValue(String value) {
    return 'K $value';
  }

  @override
  String get amsSlotConfigColourCatalogue => 'Cores do catálogo';

  @override
  String get amsSlotReset => 'Limpar slot';

  @override
  String get amsSlotResetConfirmTitle => 'Limpar este slot?';

  @override
  String get amsSlotResetConfirmMessage =>
      'A impressora esquece o filamento configurado aqui, e o bambuddy esquece qual era a predefinição.';

  @override
  String get amsSlotResetStarted => 'A limpar o slot…';

  @override
  String get extruderLeft => 'Extrusora esquerda';

  @override
  String get extruderRight => 'Extrusora direita';

  @override
  String get extruderLeftShort => 'Esq.';

  @override
  String get extruderRightShort => 'Dir.';

  @override
  String amsHistoryTitle(String ams) {
    return 'Histórico de $ams';
  }

  @override
  String get amsHistoryHumidity => 'Humidade';

  @override
  String get amsHistoryTemperature => 'Temperatura';

  @override
  String get sensorHistoryCurrent => 'Atual';

  @override
  String get sensorHistoryAverage => 'Média';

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
  String get amsHistoryGood => 'Boa';

  @override
  String get amsHistoryFair => 'Razoável';

  @override
  String get sensorHistoryEmpty => 'Sem dados neste intervalo';

  @override
  String get sensorHistoryError => 'Não foi possível carregar o histórico';

  @override
  String get amsHistoryRecordingInfo =>
      'Registado a cada 5 minutos enquanto a impressora está ligada';

  @override
  String get heaterHistoryTitle => 'Histórico de temperatura';

  @override
  String get heaterHistoryReading => 'Leitura';

  @override
  String get heaterHistoryTarget => 'Alvo';

  @override
  String get heaterHistoryRecordingInfo =>
      'Registado a cada minuto enquanto a impressora está ligada';

  @override
  String get doorOpen => 'Porta aberta';

  @override
  String get doorClosed => 'Porta fechada';

  @override
  String get firmwareUpToDate => 'Firmware atualizado';

  @override
  String firmwareUpdateAvailable(String version) {
    return 'Atualização de firmware disponível: $version';
  }

  @override
  String get statusUnavailable => 'estado indisponível';

  @override
  String get statusOffline => 'OFFLINE';

  @override
  String get online => 'online';

  @override
  String get offline => 'offline';

  @override
  String get widgetNoPrinter => 'Nenhuma impressora';

  @override
  String get widgetStatusPrinting => 'A imprimir';

  @override
  String get widgetStatusPaused => 'Em pausa';

  @override
  String get widgetStatusFinished => 'Concluída';

  @override
  String get widgetStatusIdle => 'Inativa';

  @override
  String get widgetStatusOffline => 'Offline';

  @override
  String get widgetStatusError => 'Erro';

  @override
  String get widgetMultiTitle => 'Impressoras';

  @override
  String widgetMultiActive(int active, int total) {
    return '$active/$total ativas';
  }

  @override
  String widgetMultiIdleCount(int count) {
    return '$count inativas';
  }

  @override
  String widgetMultiOfflineCount(int count) {
    return '$count offline';
  }

  @override
  String remaining(String time) {
    return 'faltam $time';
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
  String get connectToServer => 'Ligar ao servidor';

  @override
  String get serverAddressLabel => 'Endereço do servidor bambuddy';

  @override
  String get serverAddressHint => 'ex.: 192.168.1.10:8000';

  @override
  String get serverAddressHelper =>
      'Acesso remoto: utilize HTTPS através de um proxy reverso';

  @override
  String get testConnection => 'Testar ligação';

  @override
  String get serverRequiresAuth => 'O servidor exige autenticação';

  @override
  String get authModeApiKey => 'Chave de API (recomendado)';

  @override
  String get authModeLogin => 'Utilizador e palavra-passe';

  @override
  String get apiKeyExplain =>
      'Uma chave de API não expira e tem permissões limitadas — crie uma no servidor: Definições → Chaves de API.';

  @override
  String get apiKeyLabel => 'Chave de API';

  @override
  String get saveAndConnect => 'Guardar e ligar';

  @override
  String get loginExplain =>
      'Uma sessão expira ao fim de 24 h. Assinale “Lembrar-me” para a aplicação iniciar sessão novamente de forma automática.';

  @override
  String get usernameLabel => 'Utilizador ou e-mail';

  @override
  String get passwordLabel => 'Palavra-passe';

  @override
  String get rememberMe => 'Lembrar-me';

  @override
  String get rememberMeSubtitle =>
      'A palavra-passe é guardada em armazenamento cifrado (Android Keystore)';

  @override
  String get signInAndConnect => 'Iniciar sessão e ligar';

  @override
  String get twoFactorTitle => 'Autenticação de dois fatores';

  @override
  String get twoFactorMethodTotp => 'Autenticador';

  @override
  String get twoFactorMethodEmail => 'E-mail';

  @override
  String get twoFactorMethodBackup => 'Código de backup';

  @override
  String get twoFactorExplainTotp =>
      'Introduza o código de 6 dígitos da sua aplicação de autenticação.';

  @override
  String get twoFactorExplainEmail =>
      'Peça ao servidor que lhe envie um código de 6 dígitos por e-mail e introduza-o aqui.';

  @override
  String get twoFactorExplainEmailSent =>
      'Foi enviado um código de 6 dígitos para o endereço da sua conta. Expira em 10 minutos.';

  @override
  String get twoFactorExplainBackup =>
      'Introduza um dos códigos de backup de 8 caracteres que guardou ao configurar a 2FA. Cada um só funciona uma vez.';

  @override
  String get twoFactorCodeLabel => 'Código';

  @override
  String get twoFactorSendEmail => 'Enviar código por e-mail';

  @override
  String get twoFactorResendEmail => 'Enviar outro código';

  @override
  String get twoFactorVerify => 'Confirmar e ligar';

  @override
  String get twoFactorBack => 'Utilizar outra conta';

  @override
  String get twoFactorSessionNote =>
      'A aplicação não consegue renovar sozinha uma sessão com 2FA, por isso voltará a pedir o código quando esta expirar. Uma chave de API não expira e dispensa este passo.';

  @override
  String get tryDemo => 'Experimentar a demo';

  @override
  String customCaTrusted(String name) {
    return 'CA de confiança: $name';
  }

  @override
  String get customCaRemove => 'Remover certificado de CA';

  @override
  String get certificateImport => 'Importar certificado';

  @override
  String get certificateInvalid =>
      'Este ficheiro não contém nenhum certificado';

  @override
  String get clientCertInvalid =>
      'Este ficheiro não contém nenhum certificado com a respetiva chave';

  @override
  String get customCaPickFailed => 'Não foi possível abrir o ficheiro';

  @override
  String clientCertInUse(String name) {
    return 'Certificado de cliente: $name';
  }

  @override
  String get clientCertRemove => 'Remover certificado de cliente';

  @override
  String get clientCertWrongPassword =>
      'Palavra-passe do certificado incorreta';

  @override
  String get clientCertPasswordTitle => 'Palavra-passe do certificado';

  @override
  String get certificatesTitle => 'Certificados';

  @override
  String get customCaRemoveTitle => 'Remover o certificado de CA?';

  @override
  String get customCaRemoveMessage =>
      'A aplicação deixará de confiar nos servidores por ele assinados.';

  @override
  String get clientCertRemoveTitle => 'Remover o certificado de cliente?';

  @override
  String get clientCertRemoveMessage =>
      'Um servidor que o exija recusará a aplicação.';

  @override
  String get certificatesRemoveAll => 'Remover todos os certificados';

  @override
  String get certificatesRemoveAllTitle => 'Remover todos os certificados?';

  @override
  String get certificatesRemoveAllMessage =>
      'A aplicação deixará de aceder aos servidores que precisam deles.';

  @override
  String get certificateRemoveConfirm => 'Remover';

  @override
  String get scanApiKeyTitle => 'Ler chave de API';

  @override
  String get scanApiKeyHint =>
      'Aponte a câmara para o código QR da chave de API';

  @override
  String get cameraPermissionTitle => 'Acesso à câmara necessário';

  @override
  String get cameraPermissionBody =>
      'Permita o acesso à câmara para ler códigos QR.';

  @override
  String get scannerTorch => 'Lanterna';

  @override
  String get errMissingUrl => 'Introduza o endereço do servidor';

  @override
  String get errMissingApiKey => 'Introduza a chave de API';

  @override
  String get errMissingCredentials =>
      'Introduza o utilizador e a palavra-passe';

  @override
  String get errRequiresServerSetup =>
      'O servidor precisa de configuração inicial — conclua-a num navegador e volte aqui.';

  @override
  String get errServerUnreachable => 'Servidor inacessível';

  @override
  String get errUnauthorized => 'Não autorizado';

  @override
  String get errForbidden => 'Não permitido — o servidor recusou esta ação';

  @override
  String errForbiddenDetail(String reason) {
    return 'Não permitido: $reason';
  }

  @override
  String get errApiKeyOwnerDisabled =>
      'A conta a que pertence esta chave de API foi desativada ou eliminada — a chave continua recusada até a conta ser restaurada.';

  @override
  String errBadResponse(int code) {
    return 'O servidor devolveu o erro $code';
  }

  @override
  String get errBadCertificate =>
      'O certificado do servidor não é de confiança';

  @override
  String get errClientCertRefused =>
      'O servidor exige um certificado de cliente válido';

  @override
  String get errConnection => 'Erro de ligação';

  @override
  String get errMalformedResponse => 'Resposta do servidor inválida';

  @override
  String get errNotBambuddy =>
      'Este endereço não é de um servidor compatível com o Bambuddy — verifique a porta e remova qualquer caminho depois dela.';

  @override
  String get errInvalidCredentials => 'Utilizador ou palavra-passe inválidos';

  @override
  String get errTwoFactorUnsupported =>
      'A conta exige 2FA — não suportado nesta versão. Utilize uma chave de API (Definições → Chaves de API no servidor).';

  @override
  String get errTwoFactorCodeRejected =>
      'Código incorreto — verifique-o e tente novamente.';

  @override
  String get errTwoFactorChallengeExpired =>
      'A tentativa de início de sessão expirou — introduza novamente a palavra-passe para receber um novo código.';

  @override
  String get errTwoFactorMethodUnavailable =>
      'Esse método não está disponível nesta conta — escolha outro.';

  @override
  String get errTwoFactorEmailUnavailable =>
      'O servidor não conseguiu enviar o código — não tem e-mail configurado ou a conta não tem endereço. Utilize outro método.';

  @override
  String get errMissingTwoFactorCode => 'Introduza o código';

  @override
  String get errApiKeyRejected =>
      'Chave de API rejeitada — verifique a chave e o respetivo âmbito (can_read_status obrigatório)';

  @override
  String get errTooManyAttempts =>
      'Demasiadas tentativas — o servidor está a bloquear o início de sessão durante alguns minutos. Aguarde e tente novamente, ou utilize uma chave de API.';

  @override
  String notifOngoingBody(int percent, String eta) {
    return '$percent% · ETA $eta';
  }

  @override
  String get demoSettingsSection => 'Demo';

  @override
  String get demoPrintingCountTitle => 'Impressoras a imprimir';

  @override
  String get demoPrintingCountDesc =>
      'Quantas impressoras da demo estão a imprimir ao mesmo tempo — para ver o que várias fazem ao painel e à notificação contínua.';

  @override
  String notifOngoingMultiBody(String printer, int percent, String eta) {
    return '$printer ($percent% · ETA $eta)';
  }

  @override
  String notifOngoingMultiBodyNoEta(String printer, int percent) {
    return '$printer ($percent%)';
  }

  @override
  String get printFinishedTitle => 'Impressão concluída';

  @override
  String printFinishedBody(String name) {
    return '$name terminou';
  }

  @override
  String get printFailedTitle => 'Falha na impressão';

  @override
  String printFailedBody(String name) {
    return '$name falhou';
  }

  @override
  String get notifStartedTitle => 'Impressão iniciada';

  @override
  String notifStartedBody(String name) {
    return '$name começou a imprimir';
  }

  @override
  String get notifFirstLayerTitle => 'Primeira camada concluída';

  @override
  String notifFirstLayerBody(String name) {
    return '$name terminou a primeira camada';
  }

  @override
  String notifMilestoneTitle(int percent) {
    return '$percent% impresso';
  }

  @override
  String notifMilestoneBody(String name, int percent) {
    return '$name chegou aos $percent%';
  }

  @override
  String get notifPlateTitle => 'Placa não vazia';

  @override
  String notifPlateBody(String printer) {
    return '$printer precisa que a placa seja esvaziada antes do próximo trabalho';
  }

  @override
  String get notifOfflineTitle => 'Impressora offline';

  @override
  String notifOfflineBody(String printer) {
    return '$printer perdeu a ligação';
  }

  @override
  String get notifErrorTitle => 'Erro da impressora';

  @override
  String notifErrorBody(String printer, String detail) {
    return '$printer: $detail';
  }

  @override
  String get notifLowFilamentTitle => 'Pouco filamento';

  @override
  String notifLowFilamentBody(String printer, int percent) {
    return '$printer tem $percent% de filamento restante';
  }

  @override
  String get notifHumidityTitle => 'Humidade do AMS elevada';

  @override
  String get notifHumidityHtTitle => 'Humidade do AMS-HT elevada';

  @override
  String notifHumidityBody(String printer, int value) {
    return 'A humidade do AMS de $printer é de $value%';
  }

  @override
  String get notifBedCooledTitle => 'Mesa arrefecida';

  @override
  String notifBedCooledBody(String printer, int temp) {
    return 'A mesa de $printer arrefeceu para $temp°C';
  }

  @override
  String get notifSettingsTitle => 'Notificações';

  @override
  String get notifSettingsHint =>
      'Escolha os eventos que geram uma notificação. As alterações aplicam-se da próxima vez que a monitorização em segundo plano arrancar.';

  @override
  String get notifMasterTitle => 'Notificações de eventos';

  @override
  String get notifMasterDesc =>
      'Desative para silenciar todos os alertas. A notificação contínua do progresso da impressão mantém-se.';

  @override
  String get notifEventsHeader => 'Eventos';

  @override
  String get notifExtrasHeader => 'Detalhes';

  @override
  String get notifFinishPhotoTitle => 'Foto da impressão concluída';

  @override
  String get notifFinishPhotoDesc =>
      'Adiciona à notificação de impressão concluída ou falhada a foto que o servidor tira quando a impressão termina, assim que chegar';

  @override
  String get alarmHeader => 'Alarme';

  @override
  String get alarmTitle => 'Acordar-me com um alarme';

  @override
  String get alarmDesc => 'Toca sobre o ecrã de bloqueio até ser interrompido';

  @override
  String get alarmEvtFinished => 'Impressão concluída';

  @override
  String get alarmEvtFinishedDesc => 'Uma impressão terminou com sucesso';

  @override
  String get alarmEvtBlocked => 'Impressão interrompida por uma falha';

  @override
  String get alarmEvtBlockedDesc =>
      'Uma falha pausou ou interrompeu a impressão, ou a impressão falhou';

  @override
  String get alarmEvtDrying => 'Secagem concluída';

  @override
  String get alarmEvtDryingDesc => 'Um ciclo de secagem do AMS chegou ao fim';

  @override
  String get alarmWindowTitle => 'Só entre horas definidas';

  @override
  String get alarmWindowDesc => 'Fora destas horas o alarme fica em silêncio';

  @override
  String get alarmWindowFrom => 'De';

  @override
  String get alarmWindowTo => 'Até';

  @override
  String alarmRingFor(int minutes) {
    return 'Toca durante $minutes min';
  }

  @override
  String get alarmRingForDesc => 'Depois para sozinho';

  @override
  String alarmMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get alarmStop => 'Parar';

  @override
  String get alarmTest => 'Testar alarme';

  @override
  String get alarmTestBody => 'É assim que o alarme soa';

  @override
  String get alarmTestFailed =>
      'Não foi possível tocar o alarme. Verifique se as notificações estão ativadas.';

  @override
  String get alarmFullScreenNeeded =>
      'Sem permissão, o alarme não cobrirá o ecrã de bloqueio';

  @override
  String get alarmFullScreenAllow => 'Permitir';

  @override
  String get alarmHoursHeader => 'Horas';

  @override
  String get alarmLengthHeader => 'Duração';

  @override
  String get alarmSettingsSubtitle =>
      'O que o faz tocar, a que horas e durante quanto tempo';

  @override
  String get alarmExcludedLocationsHeader => 'Locais excluídos';

  @override
  String get alarmExcludedPrintersHeader => 'Impressoras excluídas';

  @override
  String get alarmExcludeLocationDesc =>
      'Nenhuma impressora daqui faz tocar o alarme';

  @override
  String get alarmExcludePrinterDesc =>
      'Esta impressora nunca faz tocar o alarme';

  @override
  String alarmExcludedWithLocation(String location) {
    return 'Excluída com $location';
  }

  @override
  String get notifThresholdsHeader => 'Limites';

  @override
  String get notifEvtStarted => 'Impressão iniciada';

  @override
  String get notifEvtStartedDesc => 'Quando uma impressão começa';

  @override
  String get notifEvtFinished => 'Impressão concluída';

  @override
  String get notifEvtFinishedDesc => 'Quando uma impressão termina com sucesso';

  @override
  String get notifEvtFailed => 'Falha na impressão';

  @override
  String get notifEvtFailedDesc => 'Quando uma impressão falha';

  @override
  String get notifEvtFirstLayer => 'Primeira camada concluída';

  @override
  String get notifEvtFirstLayerDesc => 'Quando a primeira camada termina';

  @override
  String get notifEvtMilestones => 'Marcos de progresso';

  @override
  String get notifEvtMilestonesDesc => 'Aos 25%, 50% e 75%';

  @override
  String get notifEvtPlate => 'Placa não vazia';

  @override
  String get notifEvtPlateDesc =>
      'Quando a placa tem de ser esvaziada antes do próximo trabalho';

  @override
  String get notifEvtOffline => 'Impressora offline';

  @override
  String get notifEvtOfflineDesc => 'Quando uma impressora perde a ligação';

  @override
  String get notifEvtError => 'Erro da impressora (HMS)';

  @override
  String get notifEvtErrorDesc => 'Quando a impressora comunica um erro HMS';

  @override
  String get notifEvtLowFilament => 'Pouco filamento';

  @override
  String get notifEvtLowFilamentDesc =>
      'Quando o filamento restante desce abaixo do limite';

  @override
  String get notifEvtHumidity => 'Humidade do AMS elevada';

  @override
  String get notifEvtHumidityDesc =>
      'Quando a humidade do AMS sobe acima do limite';

  @override
  String get notifEvtBedCooled => 'Mesa arrefecida';

  @override
  String get notifEvtBedCooledDesc =>
      'Quando a mesa arrefece depois de uma impressão';

  @override
  String notifBedCooledThreshold(int temp) {
    return 'Mesa arrefecida abaixo de $temp°C';
  }

  @override
  String printPauseAtLayer(int layer) {
    return 'camada $layer';
  }

  @override
  String printPauseA11yIn(String duration, int layer) {
    return 'Próxima pausa daqui a $duration, na camada $layer';
  }

  @override
  String printPauseA11yLayer(int layer) {
    return 'Próxima pausa na camada $layer';
  }

  @override
  String get serverSettingsPauseWarningSubtitle =>
      'Com que antecedência avisar antes de uma pausa';

  @override
  String get pauseWarningTitle => 'Aviso de pausa';

  @override
  String pauseWarningLabel(String duration) {
    return 'Avisar $duration antes de uma pausa';
  }

  @override
  String get pauseWarningDesc =>
      'Uma definição do servidor: define também quando o próprio servidor avisa e aplica-se a todos os dispositivos.';

  @override
  String get notifEvtPauseUpcoming => 'Pausa próxima';

  @override
  String get notifEvtPauseUpcomingDesc =>
      'Avisa antes de uma pausa que o slicer inseriu na impressão';

  @override
  String get notifPauseUpcomingTitle => 'Pausa próxima';

  @override
  String notifPauseUpcomingBody(String name, int minutes, int layer) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutos',
      one: '$minutes minuto',
      zero: 'menos de um minuto',
    );
    return '$name: pausa daqui a $_temp0, na camada $layer';
  }

  @override
  String notifHumidityThreshold(int value) {
    return 'Humidade do AMS acima de $value%';
  }

  @override
  String notifLowFilamentThreshold(int percent) {
    return 'Pouco filamento abaixo de $percent%';
  }

  @override
  String get notifEventsMenu => 'Eventos de notificação';

  @override
  String get hmsViewInWiki => 'Abrir na wiki da Bambu';

  @override
  String hmsErrorsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count erros',
      one: '1 erro',
    );
    return '$_temp0';
  }

  @override
  String get hmsDismissAll => 'Dispensar todos';

  @override
  String get hmsDismissed => 'Erros limpos na impressora';

  @override
  String hmsStillReported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'A impressora ainda comunica $count erros',
      one: 'A impressora ainda comunica 1 erro',
    );
    return '$_temp0';
  }

  @override
  String get hmsActionSent => 'Enviado para a impressora';

  @override
  String get hmsActionNotAcknowledged =>
      'A impressora não confirmou a ação — verifique o ecrã dela';

  @override
  String get hmsStopConfirmTitle => 'Parar a impressão?';

  @override
  String hmsStopConfirmBody(String printer) {
    return '$printer vai abandonar o trabalho de impressão. Isto não pode ser anulado.';
  }

  @override
  String get hmsStopConfirmAction => 'Parar impressão';

  @override
  String get hmsActionResume => 'Retomar';

  @override
  String get hmsActionResumeDefects => 'Retomar mesmo assim';

  @override
  String get hmsActionResumeSolved => 'Corrigido, retomar';

  @override
  String get hmsActionProblemSolvedResume => 'Corrigido, retomar';

  @override
  String get hmsActionFilamentLoadedResume => 'Carregado, retomar';

  @override
  String get hmsActionProceed => 'Prosseguir';

  @override
  String get hmsActionStopPrinting => 'Parar';

  @override
  String get hmsActionIgnoreResume => 'Ignorar, retomar';

  @override
  String get hmsActionIgnoreNoReminder => 'Ignorar sempre';

  @override
  String get hmsActionDontRemind => 'Não lembrar';

  @override
  String get hmsActionNoReminder => 'Dispensar';

  @override
  String get hmsActionFilamentExtruded => 'Extrudido';

  @override
  String get hmsActionRetryFilamentExtruded => 'Ainda não, tentar de novo';

  @override
  String get hmsActionContinue => 'Pronto, continuar';

  @override
  String get hmsActionRetrySolved => 'Corrigido, tentar de novo';

  @override
  String get hmsActionDone => 'Pronto';

  @override
  String get hmsActionRetry => 'Tentar novamente';

  @override
  String get hmsActionResumePlain => 'Retomar';

  @override
  String get hmsActionConfirm => 'Confirmar';

  @override
  String get hmsActionAbort => 'Abortar';

  @override
  String get hmsActionOk => 'OK';

  @override
  String get hmsActionRecheck => 'Verificar de novo';

  @override
  String get hmsActionTurnOffFireAlarm => 'Desligar alarme';

  @override
  String get hmsActionStopDrying => 'Parar secagem';

  @override
  String get hmsActionDisablePurification => 'Desativar purificação';

  @override
  String get batteryOptTitle => 'Notificações fiáveis em segundo plano';

  @override
  String get batteryOptBody =>
      'Para manter as notificações de impressão a funcionar com a aplicação em segundo plano, permita que o Bambuddy corra sem restrições de bateria. Em telemóveis Samsung isto é essencial.';

  @override
  String get batteryOptAllow => 'Abrir definições';

  @override
  String get batteryOptLater => 'Mais tarde';

  @override
  String get batteryOptMenu => 'Notificações em segundo plano';

  @override
  String get notificationsReady => 'Notificações configuradas';

  @override
  String get notificationsBlocked =>
      'Notificações desativadas — ative-as nas definições do sistema';

  @override
  String get bgServiceTitle => 'Bambuddy';

  @override
  String get bgServiceText => 'A monitorizar impressoras';

  @override
  String get wearOngoingChannel => 'Progresso da impressão';

  @override
  String get bgMonitoringToggle => 'Monitorização em segundo plano';

  @override
  String get bgMonitoringSubtitle =>
      'Continua a acompanhar as impressões com a aplicação fechada. Mostra uma notificação permanente.';

  @override
  String get bgMonitoringOn => 'Monitorização em segundo plano ativada';

  @override
  String get bgMonitoringOff => 'Monitorização em segundo plano desativada';

  @override
  String get navDashboard => 'Impressoras';

  @override
  String get navQueue => 'Fila';

  @override
  String get navArchive => 'Arquivo';

  @override
  String get navMaintenance => 'Manutenção';

  @override
  String get navFilaments => 'Filamentos';

  @override
  String get inventoryEmpty => 'Nenhuma bobina no inventário';

  @override
  String get inventoryNoMatches => 'Nenhum filamento corresponde à pesquisa';

  @override
  String get inventorySearchHint => 'Pesquisar ID, material, marca, cor…';

  @override
  String get inventoryLowStock => 'Baixo';

  @override
  String get inventoryFilters => 'Filtros';

  @override
  String get inventoryFilterStatus => 'Estado';

  @override
  String get inventoryStatusActive => 'Ativas';

  @override
  String get inventoryStatusArchived => 'Arquivadas';

  @override
  String get inventoryFilterStock => 'Existências';

  @override
  String get inventoryStockAll => 'Todas';

  @override
  String get inventoryStockLow => 'Existências baixas';

  @override
  String get inventoryFilterMaterial => 'Material';

  @override
  String get inventoryFilterBrand => 'Marca';

  @override
  String get inventoryFiltersClear => 'Limpar tudo';

  @override
  String get inventorySortLabel => 'Ordenar por';

  @override
  String get inventorySortStandard => 'Predefinido';

  @override
  String get inventorySortUsage => 'Utilização';

  @override
  String get inventorySortAdded => 'Data de adição';

  @override
  String get inventorySortPrice => 'Preço/kg';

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
  String get inventoryLocation => 'Local';

  @override
  String get inventoryNozzleTemp => 'Temp. do bico';

  @override
  String get inventoryNote => 'Nota';

  @override
  String get inventoryTag => 'Etiqueta';

  @override
  String get inventoryUsageHistory => 'Histórico de utilização';

  @override
  String get inventoryUsageEmpty => 'Nenhuma utilização registada ainda';

  @override
  String inventoryUsageWeight(String grams) {
    return '$grams g';
  }

  @override
  String get inventoryKProfiles => 'Calibração (K)';

  @override
  String inventoryKProfileLine(String nozzle, String k) {
    return '$nozzle mm · K $k';
  }

  @override
  String get inventoryAddSpool => 'Adicionar bobina';

  @override
  String inventoryAddSpools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobinas',
      one: 'bobina',
    );
    return 'Adicionar $count $_temp0';
  }

  @override
  String get inventoryNewSpool => 'Nova bobina';

  @override
  String get inventoryEditSpool => 'Editar bobina';

  @override
  String get inventorySave => 'Guardar';

  @override
  String get inventoryQuantityHint =>
      'Crie várias bobinas idênticas de uma só vez';

  @override
  String get inventoryEdit => 'Editar';

  @override
  String get inventoryDuplicate => 'Duplicar';

  @override
  String get inventoryDelete => 'Eliminar';

  @override
  String get inventoryArchive => 'Arquivar';

  @override
  String get inventoryRestore => 'Restaurar';

  @override
  String get inventoryResetUsage => 'Repor utilização';

  @override
  String get inventoryFieldSlicerPreset => 'Predefinição do slicer';

  @override
  String get inventorySlicerPresetHint =>
      'Perfil de impressão com que esta bobina é adicionada';

  @override
  String get inventorySlicerPresetNone => 'Sem predefinição';

  @override
  String get inventorySlicerPresetSearch => 'Pesquisar predefinições…';

  @override
  String get inventorySlicerPresetUnavailable =>
      'Nenhuma predefinição do slicer disponível. Ative o slicing no servidor (e ligue a Bambu Cloud para predefinições na nuvem).';

  @override
  String get inventorySectionPrinterPresets =>
      'Predefinições por modelo de impressora';

  @override
  String get inventoryPrinterPresetsHint =>
      'Uma escolha aqui prevalece sobre a predefinição da própria bobina.';

  @override
  String get inventoryPrinterPresetDefault => 'Como na bobina';

  @override
  String inventoryPrinterPresetNozzle(String model, String diameter) {
    return '$model · bico de $diameter';
  }

  @override
  String get inventoryPrinterPresetsLoadFailed =>
      'Não lidas — guardar não as altera.';

  @override
  String inventoryProfileDefaultPrefilled(String product) {
    return 'Preenchido com o valor predefinido de $product';
  }

  @override
  String get inventoryProfileDefaultUse => 'Usar como predefinição';

  @override
  String inventoryProfileDefaultFor(String product) {
    return 'para $product';
  }

  @override
  String get inventoryProfileDefaultNeedsMaterial =>
      'Introduza primeiro o material';

  @override
  String get inventoryProfileDefaultScope => 'Âmbito';

  @override
  String get inventoryProfileDefaultAllColors => 'Todas as cores';

  @override
  String inventoryProfileDefaultColorOnly(String color) {
    return 'Só $color';
  }

  @override
  String get inventoryProfileDefaultSaveFailed =>
      'Bobina guardada, a predefinição não.';

  @override
  String get serverSettingsProfileDefaultsSubtitle =>
      'Com o que as novas bobinas começam';

  @override
  String get profileDefaultsTitle => 'Predefinições de perfil';

  @override
  String get profileDefaultsDescription =>
      'Guarde uma com “Usar como predefinição” no formulário de uma bobina. Aplicar preenche apenas o que falta às bobinas.';

  @override
  String get profileDefaultsEmpty => 'Nenhuma predefinição guardada ainda';

  @override
  String get profileDefaultsApply => 'Aplicar às bobinas';

  @override
  String profileDefaultsApplied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bobinas preenchidas',
      one: '$count bobina preenchida',
      zero: 'Nenhuma bobina precisou',
    );
    return '$_temp0';
  }

  @override
  String get profileDefaultsDeleteTitle => 'Eliminar esta predefinição?';

  @override
  String profileDefaultsDeleteBody(String product) {
    return '$product: as novas bobinas deixam de começar com ela. As bobinas que já a receberam mantêm-na.';
  }

  @override
  String profileDefaultsModelPresets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count predefinições de modelo',
      one: '$count predefinição de modelo',
    );
    return '$_temp0';
  }

  @override
  String profileDefaultsKProfiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count perfis K',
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
  String get inventoryFieldColorName => 'Nome da cor';

  @override
  String get inventoryFieldColorHex => 'Cor (hex)';

  @override
  String get inventoryFieldLabelWeight => 'Peso da bobina (g)';

  @override
  String get inventoryFieldCostPerKg => 'Custo por kg';

  @override
  String get inventoryFieldLowStock => 'Limite de existências baixas (%)';

  @override
  String get inventoryFieldLocation => 'Local de armazenamento';

  @override
  String get inventoryFieldNote => 'Nota';

  @override
  String get inventoryFieldRequired => 'Obrigatório';

  @override
  String get inventoryFieldInvalidNumber => 'Introduza um número';

  @override
  String inventoryFieldRange(int min, int max) {
    return 'Introduza um valor de $min a $max';
  }

  @override
  String get inventoryFieldNegative =>
      'Introduza um valor igual ou superior a 0';

  @override
  String get inventorySectionFilament => 'Filamento';

  @override
  String get inventorySectionColor => 'Cor';

  @override
  String get inventorySectionAdditional => 'Adicional';

  @override
  String get inventoryFieldEmptySpoolWeight => 'Peso da bobina vazia (g)';

  @override
  String get inventoryCoreWeightSelect => 'Selecionar…';

  @override
  String get inventoryCoreWeightSearch => 'Pesquisar bobinas…';

  @override
  String get inventoryFieldRemainingWeight => 'Peso restante (g)';

  @override
  String get inventoryFieldMeasuredWeight => 'Peso medido (g)';

  @override
  String get inventoryFieldCategory => 'Categoria';

  @override
  String get inventoryFieldMaterialNumber => 'Número do material';

  @override
  String get inventoryMaterialNumberHint =>
      'Partilhado por todas as bobinas de um produto.';

  @override
  String get inventorySpoolmanCannotClear =>
      'O Spoolman não consegue remover este valor. Altere-o para outra coisa.';

  @override
  String get inventoryFieldExtraColors => 'Cores extra';

  @override
  String get inventoryExtraColorsHint =>
      '2–8 cores hex, separadas por vírgulas';

  @override
  String get inventoryFieldEffect => 'Efeito';

  @override
  String get inventoryEffectNone => 'Nenhum';

  @override
  String get inventoryColorCatalog => 'Catálogo de cores';

  @override
  String get inventoryColorSearchHint => 'Pesquisar cores…';

  @override
  String get inventoryColorPickTitle => 'Escolher uma cor';

  @override
  String get inventoryColorSelect => 'Selecionar';

  @override
  String get inventoryColorNone => 'Sem cor';

  @override
  String get inventoryLowStockHint =>
      'Deixe em branco para usar o limite global';

  @override
  String inventoryRemainingOfLabel(int total) {
    return 'de $total g';
  }

  @override
  String get inventoryDeleteTitle => 'Eliminar bobina?';

  @override
  String inventoryDeleteConfirm(String name) {
    return 'Eliminar $name permanentemente? Isto não pode ser anulado.';
  }

  @override
  String get inventoryResetUsageConfirm =>
      'Repor a zero o contador de filamento consumido? As próximas impressões voltam a contar do zero — o peso restante não é alterado.';

  @override
  String get inventorySpoolCreated => 'Bobina adicionada';

  @override
  String inventorySpoolsCreated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobinas adicionadas',
      one: 'bobina adicionada',
    );
    return '$count $_temp0';
  }

  @override
  String get inventorySpoolUpdated => 'Bobina atualizada';

  @override
  String get inventorySpoolDeleted => 'Bobina eliminada';

  @override
  String get inventorySpoolArchived => 'Bobina arquivada';

  @override
  String get inventorySpoolRestored => 'Bobina restaurada';

  @override
  String get inventoryUsageReset => 'Contador reposto';

  @override
  String get inventoryUnassign => 'Desvincular';

  @override
  String get inventoryAssign => 'Atribuir ao slot';

  @override
  String get inventoryAssignPrinter => 'Impressora';

  @override
  String get inventoryAssignNoPrinters => 'Nenhuma impressora disponível';

  @override
  String get inventorySlotAms => 'Slot do AMS';

  @override
  String get inventoryAssignUnit => 'Unidade AMS';

  @override
  String get inventoryAssignSlot => 'Slot';

  @override
  String get inventoryAssignInput => 'Entrada';

  @override
  String get inventoryAssignExtruder => 'Extrusor';

  @override
  String get inventoryAssignExternalHint =>
      'Atribui ao suporte de bobina externo';

  @override
  String get inventoryAssignConfirm => 'Atribuir';

  @override
  String get inventoryAssignTitle => 'Atribuir bobina';

  @override
  String get inventoryAssignCurrent => 'Atualmente neste slot';

  @override
  String get inventoryAssignPick => 'Escolher uma bobina';

  @override
  String get inventoryTagBound =>
      'A bobina neste slot tem uma etiqueta, por isso está associada pela etiqueta em vez de atribuída aqui.';

  @override
  String get inventoryReassignTitle => 'Mover bobina?';

  @override
  String inventoryReassignMessage(String slot) {
    return 'Esta bobina está atualmente em $slot. Será removida de lá e atribuída a este slot.';
  }

  @override
  String get inventoryReassignAction => 'Mover';

  @override
  String get inventorySpoolAssigned => 'Bobina atribuída';

  @override
  String get inventorySpoolUnassigned => 'Bobina desvinculada';

  @override
  String get inventoryFromSlot => 'Adicionar ao inventário';

  @override
  String get inventoryFromSlotHint =>
      'Registe a bobina com etiqueta que a impressora comunica neste slot';

  @override
  String get inventoryFromSlotDone => 'Bobina adicionada e atribuída ao slot';

  @override
  String get inventoryFromSlotNoTag =>
      'A impressora já não comunica uma bobina com etiqueta neste slot';

  @override
  String get inventoryFromSlotOffline =>
      'A impressora não está ligada, por isso não pode dizer o que há no slot';

  @override
  String get inventoryFromSlotUnsupported =>
      'Esta versão do servidor não consegue adicionar uma bobina diretamente a partir de um slot';

  @override
  String get inventoryScanSpool => 'Ler QR';

  @override
  String get inventoryScanTitle => 'Ler QR da bobina';

  @override
  String get inventoryScanHint => 'Aponte a câmara para o código QR da bobina';

  @override
  String inventoryScanNotFound(int id) {
    return 'Bobina #$id não encontrada';
  }

  @override
  String inventorySelectedCount(int count) {
    return '$count selecionadas';
  }

  @override
  String get inventorySelectAll => 'Selecionar tudo';

  @override
  String inventoryBulkArchiveTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobinas',
      one: 'bobina',
    );
    return 'Arquivar $count $_temp0?';
  }

  @override
  String get inventoryBulkArchiveBody =>
      'Ficarão ocultas da lista ativa. Pode restaurá-las mais tarde.';

  @override
  String inventoryBulkRestoreTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobinas',
      one: 'bobina',
    );
    return 'Restaurar $count $_temp0?';
  }

  @override
  String get inventoryBulkRestoreBody => 'Voltarão à lista ativa.';

  @override
  String inventoryBulkDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobinas',
      one: 'bobina',
    );
    return 'Eliminar $count $_temp0?';
  }

  @override
  String get inventoryBulkDeleteBody =>
      'Isto remove-as permanentemente e não pode ser anulado.';

  @override
  String inventoryBulkResetTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobinas',
      one: 'bobina',
    );
    return 'Repor utilização de $count $_temp0?';
  }

  @override
  String get inventoryBulkResetBody =>
      'Os contadores de filamento consumido voltam a zero. Os pesos restantes não são alterados.';

  @override
  String inventoryBulkDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobinas atualizadas',
      one: 'bobina atualizada',
    );
    return '$count $_temp0';
  }

  @override
  String inventoryBulkPartial(int ok, int failed) {
    return '$ok concluídas, $failed falharam';
  }

  @override
  String inventoryBulkSkipped(int ok, int skipped) {
    return '$ok concluídas, $skipped já lá estavam';
  }

  @override
  String inventoryBulkPartialSkipped(int ok, int skipped, int failed) {
    return '$ok concluídas, $skipped já lá estavam, $failed falharam';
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
      'Só mudam os campos que preencher. Deixe os restantes em branco.';

  @override
  String get inventoryBulkEditUnchanged => 'Inalterado';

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
    return 'Alterar $count $_temp0?';
  }

  @override
  String inventoryBulkEditConfirmBody(int fields) {
    String _temp0 = intl.Intl.pluralLogic(
      fields,
      locale: localeName,
      other: 'campos serão substituídos',
      one: 'campo será substituído',
    );
    return '$fields $_temp0 em todas as bobinas selecionadas.';
  }

  @override
  String get inventoryBulkEditUnsupported =>
      'Este servidor é demasiado antigo para edição em massa. Atualize o servidor ou edite as bobinas uma a uma.';

  @override
  String get inventoryBulkEditConfirmSuppliers =>
      'Os fornecedores são adicionados a todas as bobinas selecionadas.';

  @override
  String get inventoryApply => 'Aplicar';

  @override
  String get inventoryLabelsTitle => 'Imprimir etiquetas de bobina';

  @override
  String get inventoryLabelsPrint => 'Imprimir etiquetas';

  @override
  String get inventoryLabelsPrintAll => 'Imprimir etiquetas de todas';

  @override
  String get inventoryClimateTitle => 'Condições de armazenamento';

  @override
  String get inventoryClimateTitleAlerting =>
      'Condições de armazenamento: fora do intervalo de alerta';

  @override
  String get inventoryClimateSource =>
      'O servidor obtém estes valores do Home Assistant. Os sensores são associados a um local na interface web do Bambuddy.';

  @override
  String get inventoryClimateNoReading => 'sem leitura';

  @override
  String inventoryClimateReading(String name, String value) {
    return '$name: $value';
  }

  @override
  String inventoryClimateReadingAlerting(String name, String value) {
    return '$name: $value, fora do intervalo de alerta';
  }

  @override
  String inventoryClimateReadingStale(String name, String value) {
    return '$name: $value, sensor inacessível';
  }

  @override
  String get inventoryLabelsSearchHint => 'Pesquisar nome, marca ou #ID';

  @override
  String get inventoryLabelsPickSpools =>
      'Escolha as bobinas para as quais imprimir etiquetas:';

  @override
  String get inventoryLabelsMaterial => 'Material:';

  @override
  String get inventoryLabelsAllMaterials => 'Todos';

  @override
  String get inventoryLabelsSort => 'Ordenar:';

  @override
  String get inventoryLabelsSortById => 'Por ID';

  @override
  String get inventoryLabelsSortByColor => 'Por cor';

  @override
  String get inventoryLabelsSelectVisible => 'Selecionar visíveis';

  @override
  String get inventoryLabelsDeselectVisible => 'Desmarcar visíveis';

  @override
  String get inventoryLabelsClearAll => 'Limpar tudo';

  @override
  String get inventoryLabelsNoMatches =>
      'Nenhuma bobina corresponde à pesquisa ou ao filtro atual.';

  @override
  String get inventoryLabelsMonochrome =>
      'Monocromático (impressora a preto e branco)';

  @override
  String get inventoryLabelsMonochromeHint =>
      'Retira a amostra de cor e alarga o texto';

  @override
  String get inventoryLabelsShare => 'Partilhar PDF em vez de imprimir';

  @override
  String get inventoryLabelsPickTemplate => 'Em que vai imprimir?';

  @override
  String inventoryLabelsTooMany(int max) {
    return 'Escolha no máximo $max bobinas por impressão';
  }

  @override
  String get inventoryLabelsFailed => 'Não foi possível gerar as etiquetas';

  @override
  String get inventoryLabelsAmsSmall => 'Suporte do AMS — pequeno (74 × 33 mm)';

  @override
  String get inventoryLabelsAmsSmallHint =>
      'Uma por página; corresponde à etiqueta imprimível do modelo 752566 do MakerWorld.';

  @override
  String get inventoryLabelsAmsLarge => 'Suporte do AMS — grande (75 × 55 mm)';

  @override
  String get inventoryLabelsAmsLargeHint =>
      'Uma por página; serve a variante com inserção de cartolina do mesmo suporte.';

  @override
  String get inventoryLabelsBox40 => 'Etiqueta de caixa (40 × 30 mm)';

  @override
  String get inventoryLabelsBox40Hint =>
      'Uma por página; tamanho comum de rolo DK/Brother, bom para sacos e caixas.';

  @override
  String get inventoryLabelsBox62 => 'Etiqueta de caixa (62 × 29 mm)';

  @override
  String get inventoryLabelsBox62Hint =>
      'Uma por página; dimensionada para etiquetas pequenas Brother PT/QL e Dymo.';

  @override
  String get inventoryLabelsAveryL7160 =>
      'Avery L7160 — folha A4 (38,1 × 63,5 mm × 21)';

  @override
  String get inventoryLabelsAveryL7160Hint =>
      'Folha padrão da UE; 21 etiquetas por página A4.';

  @override
  String get inventoryLabelsAvery5160 =>
      'Avery 5160 — folha US Letter (25,4 × 66,7 mm × 30)';

  @override
  String get inventoryLabelsAvery5160Hint =>
      'Folha padrão dos EUA; 30 etiquetas por página Letter.';

  @override
  String get inventoryLabelsStartTitle => 'Primeira etiqueta livre';

  @override
  String get inventoryLabelsStartHint =>
      'Toque no slot em que a primeira etiqueta deve ser impressa — as anteriores ficam em branco, para que uma folha já usada seja terminada em vez de recomeçada.';

  @override
  String inventoryLabelsStartSlot(int position) {
    return 'Posição $position';
  }

  @override
  String get labelSheetCustom => 'Folha personalizada';

  @override
  String get labelSheetCustomHint =>
      'Página, tamanho de etiqueta e grelha próprios';

  @override
  String get labelSheetSavedTitle => 'Modelos guardados';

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
  String get labelSheetLabelWidth => 'Largura da etiqueta, mm';

  @override
  String get labelSheetLabelHeight => 'Altura da etiqueta, mm';

  @override
  String get labelSheetColumns => 'Colunas';

  @override
  String get labelSheetRows => 'Linhas';

  @override
  String get labelSheetTopMargin => 'Margem superior, mm';

  @override
  String get labelSheetLeftMargin => 'Margem esquerda, mm';

  @override
  String get labelSheetColumnGap => 'Espaçamento entre colunas, mm';

  @override
  String get labelSheetRowGap => 'Espaçamento entre linhas, mm';

  @override
  String get labelSheetIncomplete => 'Preencha todos os campos com um número.';

  @override
  String labelSheetTooSmall(int minWidth, int minHeight) {
    return 'As etiquetas devem ter pelo menos $minWidth mm de largura e $minHeight mm de altura.';
  }

  @override
  String labelSheetTooLong(int max) {
    return 'Tamanhos, margens e espaçamentos podem ter no máximo $max mm.';
  }

  @override
  String labelSheetColumnsRange(int max) {
    return 'As colunas devem ser um número inteiro de 1 a $max.';
  }

  @override
  String labelSheetRowsRange(int max) {
    return 'As linhas devem ser um número inteiro de 1 a $max.';
  }

  @override
  String get labelSheetNegative =>
      'As margens e os espaçamentos não podem ser negativos.';

  @override
  String labelSheetTooWide(String size, String page) {
    return 'As etiquetas têm $size mm de largura com a margem esquerda, mas a página tem $page mm.';
  }

  @override
  String labelSheetTooTall(String size, String page) {
    return 'As etiquetas têm $size mm de altura com a margem superior, mas a página tem $page mm.';
  }

  @override
  String get labelSheetUse => 'Usar esta folha';

  @override
  String get labelSheetName => 'Nome do modelo';

  @override
  String get labelSheetNameTaken => 'Já existe um modelo com este nome.';

  @override
  String get labelSheetSaveAs => 'Guardar como modelo';

  @override
  String get labelSheetSaveChanges => 'Guardar alterações';

  @override
  String get labelSheetDelete => 'Eliminar modelo';

  @override
  String labelSheetSaved(String name) {
    return 'Modelo “$name” guardado';
  }

  @override
  String labelSheetDeleted(String name) {
    return 'Modelo “$name” eliminado';
  }

  @override
  String labelSheetDeleteTitle(String name) {
    return 'Eliminar “$name”?';
  }

  @override
  String get labelSheetDeleteBody =>
      'As etiquetas já impressas com ele não são afetadas.';

  @override
  String get labelSheetEdit => 'Editar modelo';

  @override
  String get labelSheetSaveAsNew => 'Guardar como novo';

  @override
  String labelPngTooLarge(int maxPages, int dpi, int pages) {
    return 'O PNG está limitado a $maxPages páginas de etiquetas a $dpi dpi, e este precisa de $pages. Utilize PDF, uma resolução inferior ou menos bobinas.';
  }

  @override
  String get maintenanceEmpty => 'Sem dados de manutenção';

  @override
  String maintenanceTotalHours(int hours) {
    return '$hours h no total';
  }

  @override
  String maintenanceDueBadge(int count) {
    return '$count pendentes';
  }

  @override
  String maintenanceDueIn(String duration) {
    return 'Vence em $duration';
  }

  @override
  String maintenanceOverdueBy(String duration) {
    return 'Atraso de $duration';
  }

  @override
  String get maintenancePerform => 'Marcar como concluída';

  @override
  String get maintenancePerformConfirm =>
      'Repor o contador desta tarefa de manutenção?';

  @override
  String get maintenanceNotesHint => 'Notas (opcional)';

  @override
  String get maintenanceHistory => 'Histórico';

  @override
  String get maintenanceHistoryEmpty => 'Ainda sem histórico';

  @override
  String get maintenanceDone => 'Manutenção marcada como concluída';

  @override
  String get maintenanceSaved => 'Guardado';

  @override
  String get maintenanceSettingsTitle => 'Definições de manutenção';

  @override
  String get maintenanceOverridesTitle => 'Intervalos personalizados';

  @override
  String get maintenanceOverridesSubtitle =>
      'Silencie tarefas ou personalize os intervalos por impressora';

  @override
  String get maintenanceMute => 'Silenciar';

  @override
  String get maintenanceUnmute => 'Reativar';

  @override
  String get maintenanceMuted => 'Tarefa silenciada';

  @override
  String get maintenanceUnmuted => 'Tarefa reativada';

  @override
  String get maintenanceEditInterval => 'Editar intervalo';

  @override
  String get maintenanceResetInterval => 'Repor predefinição';

  @override
  String get maintenanceTypesTitle => 'Tipos de manutenção';

  @override
  String get maintenanceTypesSubtitle =>
      'Tipos do sistema e as suas tarefas personalizadas';

  @override
  String get maintenanceRestoreDefaults => 'Repor predefinições';

  @override
  String get maintenanceRestoreConfirm =>
      'Repor todos os tipos de manutenção predefinidos ocultos?';

  @override
  String get maintenanceAddType => 'Adicionar tipo personalizado';

  @override
  String get maintenanceEditType => 'Editar tipo';

  @override
  String get maintenanceSystemType => 'Sistema';

  @override
  String maintenanceEveryHours(int count) {
    return 'A cada $count h';
  }

  @override
  String maintenanceEveryDays(int count) {
    return 'A cada $count dias';
  }

  @override
  String get maintenanceDeleteTypeTitle => 'Eliminar tipo de manutenção?';

  @override
  String maintenanceDeleteTypeConfirm(String name) {
    return 'Eliminar \"$name\"? Esta ação não pode ser anulada.';
  }

  @override
  String maintenanceHideTypeConfirm(String name) {
    return 'Ocultar o tipo predefinido \"$name\"? Pode repô-lo mais tarde.';
  }

  @override
  String get maintenanceFieldName => 'Nome';

  @override
  String get maintenanceFieldNameHint => 'p. ex.: Substituir o filtro HEPA';

  @override
  String get maintenanceFieldIntervalType => 'Tipo de intervalo';

  @override
  String get maintenanceFieldInterval => 'Intervalo';

  @override
  String get maintenanceIntervalHours => 'Horas de impressão';

  @override
  String get maintenanceIntervalDays => 'Dias';

  @override
  String get maintenanceIntervalInvalid => 'Introduza um valor ≥ 1';

  @override
  String get maintenanceFieldIcon => 'Ícone';

  @override
  String get maintenanceFieldDocLink =>
      'Ligação para a documentação (opcional)';

  @override
  String get maintenanceAssignPrinters => 'Atribuir a impressoras';

  @override
  String get maintenanceSelectPrinter => 'Selecione pelo menos uma impressora';

  @override
  String get notifEvtMaintenance => 'Manutenção pendente';

  @override
  String get notifEvtMaintenanceDesc =>
      'Quando uma tarefa de manutenção fica atrasada';

  @override
  String get maintenanceNotifTitle => 'Manutenção pendente';

  @override
  String maintenanceNotifBody(String printer, String task) {
    return '$printer: $task';
  }

  @override
  String get maintenanceReminderTitle => 'Lembrete de manutenção';

  @override
  String maintenanceReminderBody(String printer, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'tarefas de manutenção atrasadas',
      one: 'tarefa de manutenção atrasada',
    );
    return '$printer tem $count $_temp0';
  }

  @override
  String get maintenanceNotifAction => 'Marcar como concluída';

  @override
  String get menuStatistics => 'Estatísticas';

  @override
  String get statsTitle => 'Estatísticas';

  @override
  String get statsRangeAllTime => 'Todo o período';

  @override
  String get statsRangeLast7Days => 'Últimos 7 dias';

  @override
  String get statsRangeLast30Days => 'Últimos 30 dias';

  @override
  String get statsRangeLast90Days => 'Últimos 90 dias';

  @override
  String get statsRangeThisYear => 'Este ano';

  @override
  String get statsRangeCustom => 'Período personalizado';

  @override
  String get statsEmpty => 'Sem impressões neste período';

  @override
  String get statsLoadFailed => 'Não foi possível carregar as estatísticas';

  @override
  String get statsOverview => 'Visão geral';

  @override
  String get statsTotalPrints => 'Total de impressões';

  @override
  String get statsPrintTime => 'Tempo de impressão';

  @override
  String get statsFilamentUsed => 'Filamento utilizado';

  @override
  String get statsFilamentCost => 'Custo do filamento';

  @override
  String get statsEnergyUsed => 'Energia consumida';

  @override
  String get statsEnergyCost => 'Custo de energia';

  @override
  String get statsWearCost => 'Custo de desgaste';

  @override
  String get statsTotalCost => 'Custo total';

  @override
  String get statsEnergyWarmingUp =>
      'Os dados de energia ainda estão a ser reunidos';

  @override
  String get statsSuccessRate => 'Taxa de sucesso';

  @override
  String statsSuccessful(int count) {
    return 'Com sucesso: $count';
  }

  @override
  String statsFailed(int count) {
    return 'Com falha: $count';
  }

  @override
  String statsCancelled(int count) {
    return 'Canceladas: $count';
  }

  @override
  String get statsAllUsers => 'Todos os utilizadores';

  @override
  String get statsNoUser => 'Sem utilizador (sistema)';

  @override
  String get statsTimeAccuracy => 'Precisão do tempo';

  @override
  String get statsTimeAccuracyHint => '100% = estimativa perfeita';

  @override
  String get statsByPrinter => 'Impressões por impressora';

  @override
  String statsPrintsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impressões',
      one: '$count impressão',
    );
    return '$_temp0';
  }

  @override
  String statsHours(String hours) {
    return '$hours h';
  }

  @override
  String statsPrinterFallback(String id) {
    return 'Impressora #$id';
  }

  @override
  String get statsMetricWeight => 'Peso';

  @override
  String get statsMetricPrints => 'Impressões';

  @override
  String get statsMetricTime => 'Tempo';

  @override
  String get statsFailureAnalysis => 'Análise de falhas';

  @override
  String statsFailedOfTotal(int failed, int total) {
    return '$failed / $total impressões com falha';
  }

  @override
  String get statsTopFailureReasons => 'Principais motivos de falha';

  @override
  String get statsNoFailures => 'Sem falhas neste período';

  @override
  String get statsPrintActivity => 'Atividade de impressão';

  @override
  String get statsHeatmapLess => 'Menos';

  @override
  String get statsHeatmapMore => 'Mais';

  @override
  String get statsRecords => 'Recordes';

  @override
  String get statsLongestPrint => 'Impressão mais longa';

  @override
  String get statsHeaviestPrint => 'Impressão mais pesada';

  @override
  String get statsMostExpensive => 'Mais cara';

  @override
  String get statsBusiestDay => 'Dia com mais movimento';

  @override
  String get statsSuccessStreak => 'Sequência de sucessos';

  @override
  String statsConsecutive(int count) {
    return '$count consecutivas';
  }

  @override
  String get statsFilamentTrends => 'Tendências de filamento';

  @override
  String get statsPeriodFilament => 'Filamento no período';

  @override
  String get statsPeriodCost => 'Custo no período';

  @override
  String get statsAvgPerPrint => 'Média por impressão';

  @override
  String get statsUsageOverTime => 'Utilização ao longo do tempo';

  @override
  String get statsEnergyOverTime => 'Energia ao longo do tempo';

  @override
  String get statsMostEnergy => 'Maior consumo de energia';

  @override
  String statsKwh(String value) {
    return '$value kWh';
  }

  @override
  String get statsByMaterialTitle => 'Por material';

  @override
  String get statsSuccessByMaterial => 'Sucesso por material';

  @override
  String get statsColorDistribution => 'Distribuição de cores';

  @override
  String get statsColorShareHint =>
      'Proporção do filamento utilizado, por peso';

  @override
  String statsColorsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'cores',
      one: 'cor',
    );
    return '$count $_temp0';
  }

  @override
  String statsMoreCount(int count) {
    return '+$count mais';
  }

  @override
  String get statsPrintDuration => 'Duração da impressão';

  @override
  String get statsPrintHabits => 'Hábitos de impressão';

  @override
  String get statsPrintTimeOfDay => 'Horário das impressões';

  @override
  String get aboutMenu => 'Acerca de';

  @override
  String get aboutTitle => 'Acerca de';

  @override
  String get aboutTagline =>
      'Cliente Android nativo do bambuddy — um gestor de impressoras Bambu Lab alojado por si.';

  @override
  String appVersionLabel(String version) {
    return 'Aplicação $version';
  }

  @override
  String serverVersionLabel(String version) {
    return 'Servidor $version';
  }

  @override
  String get serverVersionUnknown => 'Versão do servidor desconhecida';

  @override
  String get aboutLicenseHeader => 'Licença';

  @override
  String get aboutLicenseBody =>
      'O Bambuddy é software livre, distribuído sob a GNU Affero General Public License v3.0 (AGPL-3.0). É permitido utilizá-lo, estudá-lo, partilhá-lo e modificá-lo; quem executa uma versão modificada como serviço de rede tem de oferecer o código-fonte aos utilizadores dela.';

  @override
  String get aboutViewLicense => 'Ler a licença AGPL-3.0';

  @override
  String get aboutSourceHeader => 'Código-fonte';

  @override
  String get aboutSourceBody =>
      'O código-fonte completo está disponível no GitHub.';

  @override
  String get aboutSourceLink => 'Abrir repositório do código-fonte';

  @override
  String get aboutThirdParty => 'Licenças de código aberto';

  @override
  String get aboutThirdPartySubtitle => 'Licenças das bibliotecas incluídas';

  @override
  String get fileManagerMenu => 'Gestor de ficheiros';

  @override
  String get fileManagerTitle => 'Gestor de ficheiros';

  @override
  String get fmRoot => 'Todos os ficheiros';

  @override
  String get fmSearchHint => 'Pesquisar ficheiros…';

  @override
  String get fmEmpty => 'Esta pasta está vazia';

  @override
  String get fmNoMatches => 'Nenhum ficheiro corresponde aos filtros';

  @override
  String get fmSortBy => 'Ordenar por';

  @override
  String get fmSortDateNewest => 'Mais recentes primeiro';

  @override
  String get fmSortDateOldest => 'Mais antigos primeiro';

  @override
  String get fmSortNameAZ => 'Nome A–Z';

  @override
  String get fmSortNameZA => 'Nome Z–A';

  @override
  String get fmSortSizeLargest => 'Maiores primeiro';

  @override
  String get fmSortSizeSmallest => 'Menores primeiro';

  @override
  String get fmFilterType => 'Tipo de ficheiro';

  @override
  String get fmAllTypes => 'Todos os tipos';

  @override
  String get fmNewFolder => 'Nova pasta';

  @override
  String get fmFolderName => 'Nome da pasta';

  @override
  String get fmFileName => 'Nome do ficheiro';

  @override
  String get fmSave => 'Guardar';

  @override
  String get fmRename => 'Mudar o nome';

  @override
  String get fmRenameFolder => 'Mudar o nome da pasta';

  @override
  String get fmRenameFile => 'Mudar o nome do ficheiro';

  @override
  String get fmRenamed => 'Nome alterado';

  @override
  String get fmFolderCreated => 'Pasta criada';

  @override
  String get fmDelete => 'Eliminar';

  @override
  String get fmDeleted => 'Movido para o lixo';

  @override
  String get fmDeleteFile => 'Eliminar ficheiro';

  @override
  String fmDeleteFileConfirm(String name) {
    return 'Mover \"$name\" para o lixo?';
  }

  @override
  String get fmDeleteFolder => 'Eliminar pasta';

  @override
  String fmDeleteFolderConfirm(String name) {
    return 'Eliminar a pasta \"$name\" e todo o seu conteúdo?';
  }

  @override
  String fmDeleteSelectedConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ficheiros',
      one: 'ficheiro',
    );
    return 'Mover $count $_temp0 para o lixo?';
  }

  @override
  String get fmMoveTo => 'Mover para…';

  @override
  String get fmMoved => 'Movido';

  @override
  String fmFolderItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'itens',
      one: 'item',
    );
    return '$count $_temp0';
  }

  @override
  String get fmPrint => 'Imprimir';

  @override
  String get fmAddToQueue => 'Adicionar à fila';

  @override
  String get fmAddedToQueue => 'Adicionado à fila';

  @override
  String fmQueueTargetTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Em que impressora imprimir $count ficheiros?',
      one: 'Em que impressora imprimir este ficheiro?',
    );
    return '$_temp0';
  }

  @override
  String fmQueueCostCenterTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'A que centro de custo devem ser cobrados estes $count trabalhos?',
      one: 'A que centro de custo deve ser cobrado este trabalho?',
    );
    return '$_temp0';
  }

  @override
  String get fmQueueTargetAuto => 'Modelo do ficheiro';

  @override
  String get fmQueueTargetAutoHint =>
      'Cada ficheiro aguarda uma impressora do modelo para o qual foi preparado no slicer';

  @override
  String fmAddedToQueuePartial(int added, int total, String reason) {
    return '$added de $total ficheiros adicionados à fila. $reason';
  }

  @override
  String get fmQueueErrWrongModel =>
      'Preparado no slicer para outro modelo de impressora.';

  @override
  String get fmQueueErrNotSliced =>
      'Não preparado no slicer — só ficheiros G-code podem entrar na fila.';

  @override
  String get fmFileDetails => 'Fotos, ligação e notas';

  @override
  String get fmPhotosEmpty => 'Ainda sem fotos da impressão';

  @override
  String get fmPhotoAdd => 'Adicionar foto';

  @override
  String get fmPhotoFromCamera => 'Tirar uma foto';

  @override
  String get fmPhotoFromGallery => 'Escolher da galeria';

  @override
  String get fmPhotoFromFiles => 'Escolher dos ficheiros';

  @override
  String get fmPhotoAdded => 'Foto adicionada';

  @override
  String get fmPhotoDelete => 'Eliminar foto';

  @override
  String get fmPhotoDeleteConfirm => 'Eliminar esta foto do ficheiro?';

  @override
  String get fmPhotoDeleted => 'Foto eliminada';

  @override
  String get fmPhotoErrType =>
      'Só é possível adicionar fotos JPG, PNG ou WebP.';

  @override
  String get fmPhotoErrTooLarge => 'A foto tem mais de 10 MB.';

  @override
  String get fmPhotoPickFailed =>
      'Não foi possível abrir a câmara ou o seletor.';

  @override
  String get fmLink => 'Ligação';

  @override
  String get fmLinkNone => 'Sem ligação';

  @override
  String get fmLinkEdit => 'Editar ligação';

  @override
  String get fmLinkField => 'Endereço';

  @override
  String get fmLinkSaved => 'Ligação guardada';

  @override
  String get fmLinkErrScheme =>
      'A ligação tem de começar por http:// ou https://.';

  @override
  String get linkOpenFailed => 'Não foi possível abrir a ligação.';

  @override
  String get fmSource => 'Importado de';

  @override
  String get fmNotes => 'Notas';

  @override
  String get fmNotesNone => 'Sem notas';

  @override
  String get fmNotesEdit => 'Editar notas';

  @override
  String get fmNotesSaved => 'Notas guardadas';

  @override
  String get fmGroupAsVariants => 'Agrupar como versões';

  @override
  String get fmQueueAsVariants => 'Colocar na fila como um só trabalho';

  @override
  String get fmUngroupVariants => 'Desagrupar';

  @override
  String fmVariantsGrouped(int count) {
    return '$count ficheiros agrupados como versões';
  }

  @override
  String get fmVariantsUngrouped => 'Versões desagrupadas';

  @override
  String fmVariantsMemberCount(int count) {
    return '$count versões';
  }

  @override
  String get fmVariantsGone => 'Este grupo já não existe';

  @override
  String get fmUpload => 'Carregar ficheiro';

  @override
  String get fmAddFiles => 'Adicionar ficheiros';

  @override
  String get fmUploading => 'A carregar…';

  @override
  String fmUploaded(String name) {
    return 'Carregado $name';
  }

  @override
  String get fmUploadFailed => 'Falha ao carregar';

  @override
  String fmSelectedCount(int count) {
    return 'Selecionados: $count';
  }

  @override
  String fmStatsFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ficheiros',
      one: 'ficheiro',
    );
    return '$count $_temp0';
  }

  @override
  String fmStatsFolders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'pastas',
      one: 'pasta',
    );
    return '$count $_temp0';
  }

  @override
  String fmStatsFree(String size) {
    return '$size livres';
  }

  @override
  String get fmTrash => 'Lixo';

  @override
  String get fmTrashTitle => 'Lixo';

  @override
  String get fmTrashEmpty => 'O lixo está vazio';

  @override
  String get fmRestore => 'Restaurar';

  @override
  String get fmRestored => 'Restaurado';

  @override
  String get fmEmptyTrash => 'Esvaziar o lixo';

  @override
  String get fmEmptyTrashConfirm =>
      'Eliminar permanentemente todos os ficheiros do lixo? Esta ação não pode ser anulada.';

  @override
  String get fmHardDelete => 'Eliminar permanentemente';

  @override
  String fmHardDeleteConfirm(String name) {
    return 'Eliminar permanentemente \"$name\"? Esta ação não pode ser anulada.';
  }

  @override
  String get fmDeletedForever => 'Eliminado permanentemente';

  @override
  String get fmTags => 'Marcadores';

  @override
  String get fmTagsFilterTitle => 'Filtrar por marcadores';

  @override
  String get fmTagsFilterHint =>
      'Os marcadores pesquisam em toda a biblioteca — a pasta atual é ignorada.';

  @override
  String get fmTagsManage => 'Gerir marcadores';

  @override
  String get fmTagsEmpty => 'Ainda sem marcadores';

  @override
  String get fmTagsNone => 'Sem marcadores';

  @override
  String get fmTagsApply => 'Aplicar';

  @override
  String get fmTagNew => 'Novo marcador';

  @override
  String get fmTagName => 'Nome do marcador';

  @override
  String get fmTagRename => 'Mudar o nome do marcador';

  @override
  String get fmTagDelete => 'Eliminar marcador';

  @override
  String fmTagDeleteConfirm(String name) {
    return 'Eliminar o marcador \"$name\"? Os ficheiros mantêm tudo o resto — só perdem este marcador.';
  }

  @override
  String get fmTagCreated => 'Marcador criado';

  @override
  String get fmTagDeleted => 'Marcador eliminado';

  @override
  String get fmTagExists => 'Já existe um marcador com este nome';

  @override
  String get fmTagsSaved => 'Marcadores atualizados';

  @override
  String fmTagsPartial(int count, int total) {
    return '$count de $total ficheiros atualizados — os restantes não são seus para editar';
  }

  @override
  String fmTagsBulkTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ficheiros',
      one: 'ficheiro',
    );
    return 'Marcadores em $count $_temp0';
  }

  @override
  String get fmTagsAdd => 'Adicionar';

  @override
  String get fmTagsRemove => 'Remover';

  @override
  String get fmTagsReplace => 'Substituir';

  @override
  String fmTagsReplaceConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ficheiros',
      one: 'ficheiro',
    );
    return 'Substituir todos os marcadores de $count $_temp0 pelos selecionados?';
  }

  @override
  String get fmTagsPickSome => 'Escolha pelo menos um marcador';

  @override
  String get makerworldTitle => 'MakerWorld';

  @override
  String get modelSourcesTitle => 'Fontes de modelos';

  @override
  String get manyfoldTitle => 'Manyfold';

  @override
  String get mfDescription =>
      'Navegue e pesquise na sua biblioteca do Manyfold e importe os ficheiros para preparar no slicer e imprimir.';

  @override
  String get mfNotConnectedTitle => 'O Manyfold não está ligado';

  @override
  String get mfNotConnectedBody =>
      'Peça a um administrador que ligue a sua biblioteca do Manyfold.';

  @override
  String get mfConnectionTitle => 'Ligação ao Manyfold';

  @override
  String get mfConnectionHelp =>
      'No Manyfold, abra Definições → API e crie uma aplicação com os âmbitos “public” e “read”. Introduza aqui o ID de cliente e o segredo. O Bambuddy vê os modelos que o proprietário da aplicação pode ver.';

  @override
  String get mfUrl => 'URL do Manyfold';

  @override
  String get mfUrlPlaceholder => 'http://192.168.1.10:3214';

  @override
  String get mfClientId => 'ID de cliente';

  @override
  String get mfClientSecret => 'Segredo do cliente';

  @override
  String get mfClientSecretStored => 'Guardado. Deixe vazio para o manter.';

  @override
  String get mfTest => 'Testar ligação';

  @override
  String get mfSave => 'Guardar';

  @override
  String get mfSaved => 'Definições guardadas';

  @override
  String mfTestOk(int count) {
    return 'Ligado. Modelos que o Bambuddy vê: $count';
  }

  @override
  String get mfDisconnect => 'Desligar';

  @override
  String get mfDisconnectTitle => 'Desligar o Manyfold?';

  @override
  String get mfDisconnectBody =>
      'O Bambuddy esquece o URL, o ID de cliente e o segredo do Manyfold. Os ficheiros importados permanecem na sua biblioteca.';

  @override
  String get mfDisconnected => 'Manyfold desligado';

  @override
  String get mfEditConnection => 'Ligação';

  @override
  String get mfSearchPlaceholder => 'Pesquisar modelos';

  @override
  String mfModelCount(int count) {
    return 'Modelos: $count';
  }

  @override
  String get mfNoModels => 'Nenhum modelo encontrado.';

  @override
  String get mfPrevious => 'Anterior';

  @override
  String get mfNext => 'Seguinte';

  @override
  String mfPage(int page) {
    return 'Página $page';
  }

  @override
  String get mfOpenInManyfold => 'Abrir no Manyfold';

  @override
  String get mfLicense => 'Licença';

  @override
  String get mfFiles => 'Ficheiros';

  @override
  String get mfNoFiles => 'Este modelo não tem ficheiros.';

  @override
  String get mfImportTo => 'Importar para';

  @override
  String get mfFolderAuto => 'Pasta do Manyfold';

  @override
  String get mfImport => 'Importar';

  @override
  String get mfImporting => 'A importar…';

  @override
  String mfImported(String filename) {
    return 'Importado $filename';
  }

  @override
  String get mfAlreadyInLibrary => 'Já está na sua biblioteca';

  @override
  String get mfInLibrary => 'Na biblioteca';

  @override
  String get mfShowInLibrary => 'Mostrar na biblioteca';

  @override
  String get mfNotImportable =>
      'O Bambuddy não consegue preparar no slicer nem imprimir este tipo';

  @override
  String get mfSelectAll => 'Selecionar tudo';

  @override
  String mfSelectFile(String name) {
    return 'Selecionar $name';
  }

  @override
  String mfImportSelected(int count) {
    return 'Importar selecionados ($count)';
  }

  @override
  String get mfImportAll => 'Importar tudo';

  @override
  String mfImportProgress(int current, int total) {
    return 'A importar $current/$total';
  }

  @override
  String mfBulkDone(int imported, int existing, int failed) {
    return 'Importados: $imported · já na biblioteca: $existing · com falha: $failed';
  }

  @override
  String mfBulkFailed(String names, String reason) {
    return 'Não importados: $names. $reason';
  }

  @override
  String get mfBulkNothing =>
      'Nada para importar: todos os ficheiros imprimíveis já estão na sua biblioteca.';

  @override
  String mfSelectModel(String name) {
    return 'Selecionar $name';
  }

  @override
  String get mfSelectPage => 'Selecionar página';

  @override
  String mfModelsSelected(int count) {
    return 'Modelos selecionados: $count';
  }

  @override
  String get mfImportModels => 'Importar os ficheiros deles';

  @override
  String get mfClearSelection => 'Limpar seleção';

  @override
  String mfCollectProgress(int current, int total) {
    return 'A ler modelos $current/$total';
  }

  @override
  String mfModelsUnreadable(String names) {
    return 'Não foi possível ler: $names';
  }

  @override
  String get mfErrNotConfigured => 'O Manyfold não está ligado.';

  @override
  String get mfErrCredentials =>
      'O Manyfold não aceitou o ID de cliente ou o segredo.';

  @override
  String get mfErrScope =>
      'A aplicação do Manyfold precisa do âmbito “read”. Edite-a no Manyfold em Definições → API.';

  @override
  String get mfErrRateLimited =>
      'O Manyfold está a limitar inícios de sessão. Tente novamente dentro de alguns minutos.';

  @override
  String get mfErrUnreachable =>
      'O Bambuddy não consegue aceder ao Manyfold. Verifique o URL e se o Manyfold está em execução.';

  @override
  String get mfErrForbidden =>
      'O Manyfold recusou o acesso. Verifique se o proprietário da aplicação pode ver este modelo.';

  @override
  String get mfErrNotFound =>
      'O Manyfold não encontra este modelo ou ficheiro.';

  @override
  String get mfErrTooLarge => 'O ficheiro tem mais de 200 MB.';

  @override
  String get mfErrNotImportable =>
      'Só é possível importar ficheiros 3MF, STL e STEP.';

  @override
  String get mfErrBadUrl =>
      'Introduza o URL do Manyfold começado por http:// ou https://.';

  @override
  String get mfErrSecretRequired => 'Introduza o segredo do cliente.';

  @override
  String get mfErrFailed => 'O Manyfold respondeu com um erro.';

  @override
  String get mwUrlHint =>
      'https://makerworld.com/en/models/… ou qualquer ligação do MakerWorld';

  @override
  String get mwResolve => 'Resolver';

  @override
  String get mwEnterUrl => 'Introduza um URL do MakerWorld';

  @override
  String get mwUntitledModel => 'Modelo sem título';

  @override
  String mwPlatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count placas',
      one: '1 placa',
      zero: 'Nenhuma placa',
    );
    return '$_temp0';
  }

  @override
  String get mwNoPlates => 'Nenhuma placa encontrada para este modelo.';

  @override
  String get mwImport => 'Importar';

  @override
  String mwShowAllPlates(int count) {
    return 'Mostrar todas as $count placas';
  }

  @override
  String get mwShowLess => 'Mostrar menos';

  @override
  String get mwInLibrary => 'Na biblioteca';

  @override
  String get mwImported => 'Importado para a sua biblioteca';

  @override
  String get mwAlreadyInLibrary => 'Já está na sua biblioteca';

  @override
  String get mwViewInFiles => 'Abrir Ficheiros';

  @override
  String get mwRecentImports => 'Importações recentes';

  @override
  String get mwNoRecent => 'Ainda sem importações recentes';

  @override
  String get mwOpenOnMakerworld => 'Abrir no MakerWorld';

  @override
  String get mwLoginRequired =>
      'Inicie sessão na sua conta Bambu Cloud para transferir modelos do MakerWorld.';

  @override
  String get cloudAccountMenu => 'Conta Bambu Cloud';

  @override
  String get cloudAccountTitle => 'Bambu Cloud';

  @override
  String get cloudCredsNote =>
      'Inicie sessão com a sua conta Bambu Lab. Estas credenciais são utilizadas apenas para transferir modelos do MakerWorld.';

  @override
  String get cloudEmail => 'E-mail';

  @override
  String get cloudPassword => 'Palavra-passe';

  @override
  String get cloudShowPassword => 'Mostrar palavra-passe';

  @override
  String get cloudHidePassword => 'Ocultar palavra-passe';

  @override
  String get cloudRegionGlobal => 'Global';

  @override
  String get cloudRegionChina => 'China';

  @override
  String get cloudSignIn => 'Iniciar sessão';

  @override
  String get cloudSignOut => 'Terminar sessão';

  @override
  String get cloudSignedIn => 'Sessão iniciada';

  @override
  String get cloudSignedInOk => 'Sessão iniciada na Bambu Cloud';

  @override
  String get cloudSignInFailed => 'Falha ao iniciar sessão';

  @override
  String get cloudFillCredentials => 'Introduza o e-mail e a palavra-passe';

  @override
  String get cloudVerify => 'Verificar';

  @override
  String get cloudVerificationCode => 'Código de verificação';

  @override
  String get cloudVerificationPrompt =>
      'Introduza o código de verificação para concluir o início de sessão.';

  @override
  String get cloudEnterCode => 'Introduza o código de verificação';

  @override
  String get swatchCodesMenu => 'Códigos de amostra';

  @override
  String get swatchCodesTitle => 'Códigos de amostra';

  @override
  String get swatchSearchHint => 'Pesquisar por código ou nome';

  @override
  String get swatchSectionCodes => 'Códigos';

  @override
  String get swatchSectionUncoded => 'Filamentos do inventário sem código';

  @override
  String get swatchNoCodes => 'Ainda sem códigos de amostra';

  @override
  String get swatchNoCodesHint =>
      'Crie um código para etiquetar uma amostra de filamento.';

  @override
  String swatchNoMatch(String query) {
    return 'Nenhum código corresponde a \"$query\"';
  }

  @override
  String get swatchAllCoded => 'Todos os filamentos do inventário têm código';

  @override
  String get swatchNewCode => 'Novo código';

  @override
  String get swatchGenerate => 'Gerar';

  @override
  String get swatchGenerateCode => 'Gerar código';

  @override
  String get swatchExists => 'Esse filamento já tem um código';

  @override
  String swatchCreatedSnack(String code) {
    return 'Código $code criado';
  }

  @override
  String swatchUpdatedSnack(String code) {
    return 'Código $code atualizado';
  }

  @override
  String swatchCopied(String code) {
    return '$code copiado';
  }

  @override
  String get swatchDelete => 'Eliminar';

  @override
  String get swatchDeleteTitle => 'Eliminar código?';

  @override
  String swatchDeleteBody(String code, String name) {
    return 'O código $code de $name será removido.';
  }

  @override
  String get swatchExport => 'Exportar';

  @override
  String get swatchImport => 'Importar';

  @override
  String get swatchExportEmpty => 'Nenhum código para exportar';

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
  String get swatchExportFailed => 'Falha na exportação';

  @override
  String get swatchImportTitle => 'Importar códigos?';

  @override
  String swatchImportWarning(int existing, int incoming) {
    return 'Isto substitui todos os $existing códigos existentes por $incoming códigos do ficheiro. Esta ação não pode ser anulada.';
  }

  @override
  String get swatchImportConfirm => 'Substituir tudo';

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
  String get swatchImportFailed => 'Não foi possível ler esse ficheiro';

  @override
  String get swatchImportEmpty => 'Nenhum código encontrado no ficheiro';

  @override
  String get swatchFormTitle => 'Novo código de amostra';

  @override
  String get swatchEditTitle => 'Editar código';

  @override
  String get swatchSave => 'Guardar';

  @override
  String get swatchRegenerate => 'Gerar de novo';

  @override
  String get swatchFieldCode => 'Código';

  @override
  String get swatchCodeInvalid =>
      'Sem 0, 1, I, L ou O: utilize 6 caracteres, dígitos e letras';

  @override
  String get swatchCodeTaken => 'Esse código já está em uso';

  @override
  String get swatchFieldBrand => 'Fabricante';

  @override
  String get swatchFieldMaterial => 'Material';

  @override
  String get swatchFieldVariant => 'Variante';

  @override
  String get swatchFieldColor => 'Cor';

  @override
  String get swatchFieldHex => 'Hex da cor';

  @override
  String get swatchMaterialRequired => 'O material é obrigatório';

  @override
  String get swatchNoCatalogColors =>
      'Nenhuma cor de catálogo disponível. Introduza o nome e o hex da cor manualmente.';

  @override
  String get projectsMenu => 'Projetos';

  @override
  String get projectsTitle => 'Projetos';

  @override
  String get projectsEmpty => 'Ainda sem projetos';

  @override
  String get projectsFilterAll => 'Todos';

  @override
  String get projectCreate => 'Novo projeto';

  @override
  String get projectEdit => 'Editar projeto';

  @override
  String get projectDelete => 'Eliminar';

  @override
  String get projectDeleteTitle => 'Eliminar projeto?';

  @override
  String projectDeleteBody(String name) {
    return '“$name” será removido. As impressões ligadas permanecem no Arquivo.';
  }

  @override
  String get projectDeleted => 'Projeto eliminado';

  @override
  String get projectSaved => 'Projeto guardado';

  @override
  String get projectName => 'Nome';

  @override
  String get projectNameRequired => 'O nome é obrigatório';

  @override
  String get projectDescription => 'Descrição';

  @override
  String get projectNotes => 'Notas';

  @override
  String get projectStatus => 'Estado';

  @override
  String get projectPriority => 'Prioridade';

  @override
  String get projectColor => 'Cor';

  @override
  String get projectDueDate => 'Data limite';

  @override
  String get projectDueDateClear => 'Limpar';

  @override
  String get projectBudget => 'Orçamento';

  @override
  String get projectTargetCount => 'Meta de placas';

  @override
  String get projectTargetPartsCount => 'Meta de peças';

  @override
  String get projectTargetSets => 'Meta de conjuntos';

  @override
  String get projectTargetSetsHint =>
      'Quantas vezes cada ficheiro do projeto deve ser impresso';

  @override
  String get projectTags => 'Marcadores (separados por vírgula)';

  @override
  String get projectUrl => 'Ligação';

  @override
  String get projectParent => 'Projeto principal';

  @override
  String get projectParentNone => 'Nenhum';

  @override
  String get projectSave => 'Guardar';

  @override
  String get projectStatusPlanning => 'Planeamento';

  @override
  String get projectStatusActive => 'Ativo';

  @override
  String get projectStatusOnHold => 'Em espera';

  @override
  String get projectStatusCompleted => 'Concluído';

  @override
  String get projectStatusArchived => 'Arquivado';

  @override
  String get projectPriorityLow => 'Baixa';

  @override
  String get projectPriorityNormal => 'Normal';

  @override
  String get projectPriorityHigh => 'Alta';

  @override
  String get projectPriorityUrgent => 'Urgente';

  @override
  String get projectTabBom => 'BOM';

  @override
  String get projectTabTimeline => 'Cronologia';

  @override
  String get projectTabFiles => 'Ficheiros';

  @override
  String get projectTabAttachments => 'Anexos';

  @override
  String get projectStatProgress => 'Progresso';

  @override
  String get projectStatPartsProgress => 'Peças';

  @override
  String get projectStatSets => 'Conjuntos completos';

  @override
  String projectSetsOfTarget(int done, int target) {
    return '$done de $target';
  }

  @override
  String get projectStatPrints => 'Placas';

  @override
  String get projectStatCompleted => 'Concluídas';

  @override
  String get projectStatFailed => 'Com falha';

  @override
  String get projectStatQueued => 'Na fila';

  @override
  String get projectStatPrintTime => 'Tempo de impressão';

  @override
  String get projectStatFilament => 'Filamento';

  @override
  String get projectStatCost => 'Custo est.';

  @override
  String get projectStatEnergy => 'Energia';

  @override
  String get projectStatBom => 'BOM';

  @override
  String get projectChildren => 'Subprojetos';

  @override
  String projectDueOn(String date) {
    return 'Prazo: $date';
  }

  @override
  String get projectAddArchives => 'Adicionar do Arquivo';

  @override
  String get archiveAddToProject => 'Adicionar ao projeto';

  @override
  String get projectArchivesAdded => 'Adicionado ao projeto';

  @override
  String get projectPickTitle => 'Escolha um projeto';

  @override
  String get projectBomEmpty => 'Nenhum item de BOM';

  @override
  String get bomAdd => 'Adicionar item';

  @override
  String get bomEditTitle => 'Editar item';

  @override
  String get bomAddTitle => 'Novo item';

  @override
  String get bomName => 'Nome';

  @override
  String get bomQtyNeeded => 'Quantidade';

  @override
  String get bomUnitPrice => 'Preço unitário';

  @override
  String get bomSourcingUrl => 'URL de origem';

  @override
  String get bomRemarks => 'Observações';

  @override
  String get bomDelete => 'Eliminar item';

  @override
  String get projectTimelineEmpty => 'Ainda sem eventos';

  @override
  String get projectAttachmentsEmpty => 'Sem anexos';

  @override
  String get projectFilesEmpty => 'Nenhum ficheiro imprimível';

  @override
  String get projectAttachmentUpload => 'Carregar ficheiro';

  @override
  String get projectAttachmentDownload => 'Transferir';

  @override
  String get projectAttachmentDelete => 'Eliminar';

  @override
  String get projectAttachmentDeleted => 'Anexo eliminado';

  @override
  String get projectAttachmentUploaded => 'Anexo carregado';

  @override
  String projectFileSaved(String path) {
    return 'Guardado em $path';
  }

  @override
  String get projectDownloadFailed => 'Falha ao transferir';

  @override
  String get projectCoverUpload => 'Definir imagem de capa';

  @override
  String get projectCoverDelete => 'Remover imagem de capa';

  @override
  String get projectCoverUpdated => 'Capa atualizada';

  @override
  String get projectCoverRemoved => 'Capa removida';

  @override
  String get projectMenuExport => 'Exportar';

  @override
  String get projectMenuCreateTemplate => 'Guardar como modelo';

  @override
  String get projectMenuImport => 'Importar projeto';

  @override
  String get projectFromTemplate => 'Criar a partir de modelo';

  @override
  String projectExported(String path) {
    return 'Exportado para $path';
  }

  @override
  String get projectTemplateCreated => 'Modelo criado';

  @override
  String get projectImported => 'Projeto importado';

  @override
  String get projectImportFailed => 'Falha na importação';

  @override
  String get projectUploading => 'A carregar…';

  @override
  String get projectLinkFolder => 'Ligar pasta';

  @override
  String get projectNoFoldersToLink => 'Nenhuma pasta disponível para ligar';

  @override
  String get projectUnlinkFolder => 'Desligar pasta';

  @override
  String get projectFolderLinked => 'Pasta ligada';

  @override
  String get projectFolderUnlinked => 'Pasta desligada';

  @override
  String get projectNotesEmpty => 'Ainda sem notas';

  @override
  String projectFolderFileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ficheiros',
      one: '$count ficheiro',
    );
    return '$_temp0';
  }

  @override
  String projectRemainingShort(int count) {
    return '$count restantes';
  }

  @override
  String get sliceAction => 'Fatiar';

  @override
  String get sliceTitle => 'Fatiar ficheiro';

  @override
  String get slicePrinter => 'Impressora';

  @override
  String get sliceProcess => 'Processo / Qualidade';

  @override
  String get sliceBedType => 'Placa';

  @override
  String get sliceBedDefault => 'Por omissão (da predefinição)';

  @override
  String get sliceFilament => 'Filamento';

  @override
  String sliceFilamentNumbered(String n) {
    return 'Filamento $n';
  }

  @override
  String get sliceAutoOrient => 'Orientar automaticamente';

  @override
  String get sliceAutoOrientHint =>
      'Vira cada objeto para o melhor lado de impressão.';

  @override
  String get sliceAutoArrange => 'Organizar automaticamente';

  @override
  String get sliceAutoArrangeHint => 'Volta a dispor os objetos na placa.';

  @override
  String sliceDesignedFor(String printer) {
    return 'Este ficheiro é para $printer';
  }

  @override
  String get sliceUseDesignedPrinter => 'Mudar';

  @override
  String get sliceAsDesigned => 'Usar as definições do ficheiro';

  @override
  String get sliceAsDesignedHint =>
      'As definições do autor em vez dos perfis acima.';

  @override
  String get sliceAsDesignedInactive => 'Não usado — o ficheiro decide';

  @override
  String get sliceFilamentUnused => 'Não usado nesta placa';

  @override
  String get processSettingsTitle => 'Definições do processo';

  @override
  String get sliceProcessSettingsNeedsProcess =>
      'Escolha primeiro uma predefinição de processo';

  @override
  String get sliceProcessSettingsUnchanged =>
      'A usar a predefinição tal como está';

  @override
  String sliceProcessSettingsChanged(int count) {
    return '$count alterados';
  }

  @override
  String get processSettingsModeSimple => 'Simples';

  @override
  String get processSettingsModeAdvanced => 'Avançado';

  @override
  String get processSettingsModeExpert => 'Especialista';

  @override
  String get processSettingsSearchHint => 'Pesquisar definições';

  @override
  String get processSettingsNoMatches =>
      'Nenhuma definição corresponde à pesquisa.';

  @override
  String get processSettingsRevert => 'Repor o valor da predefinição';

  @override
  String processSettingsRevertAll(int count) {
    return 'Repor $count';
  }

  @override
  String processSettingsOutOfRange(String range) {
    return 'O slicer aceita $range';
  }

  @override
  String get processSettingsDisabledHint =>
      'O slicer ignora isto com as definições atuais.';

  @override
  String get processSettingsUnavailable =>
      'Este servidor não consegue indicar as definições de processo da predefinição selecionada.';

  @override
  String get processSettingsDefaultsOutdatedSidecar =>
      'A mostrar os valores predefinidos do slicer: o sidecar do slicer é anterior a esta funcionalidade e não consegue indicar os valores de uma predefinição. Atualize a imagem do sidecar para os ver. Tudo o que não for alterado continua a usar a predefinição.';

  @override
  String get processSettingsDefaultsNotConfigured =>
      'A mostrar os valores predefinidos do slicer: não há nenhum sidecar do slicer configurado, por isso os valores de uma predefinição não podem ser lidos. Tudo o que não for alterado continua a usar a predefinição.';

  @override
  String get processSettingsDefaultsSidecarUnavailable =>
      'A mostrar os valores predefinidos do slicer: o sidecar do slicer não respondeu, por isso os valores de uma predefinição não podem ser lidos. Tudo o que não for alterado continua a usar a predefinição.';

  @override
  String get processSettingsDefaultsUnavailable =>
      'A mostrar os valores predefinidos do slicer: não foi possível ler os valores da predefinição selecionada. Tudo o que não for alterado continua a usar a predefinição.';

  @override
  String get processSettingsFilamentDefault =>
      'Predefinido (o filamento da própria região)';

  @override
  String processSettingsFilamentSlot(String slot, String name) {
    return '$slot: $name';
  }

  @override
  String processSettingsFilamentSlotMissing(String slot) {
    return 'Slot $slot — este ficheiro não tem esse slot';
  }

  @override
  String get sliceSelect => 'Toque para selecionar';

  @override
  String get sliceStart => 'Fatiar';

  @override
  String get sliceShowAll => 'Todos';

  @override
  String get sliceSearchHint => 'Pesquisar predefinições';

  @override
  String get sliceOnlyOnline => 'Apenas impressoras online';

  @override
  String get sliceOnlyOnlineHint =>
      'Perfis de impressora dos modelos online neste momento, em todos os tamanhos de bico.';

  @override
  String get sliceOnlyLoaded => 'Apenas bobinas carregadas';

  @override
  String get sliceOnlyLoadedHint =>
      'Perfis de filamento das bobinas nas impressoras online do modelo selecionado. Um perfil escolhido manualmente mantém-se.';

  @override
  String get sliceNoneOnline =>
      'Nenhuma impressora está online, por isso são apresentados todos os perfis.';

  @override
  String get sliceNoneLoaded =>
      'Nenhuma bobina carregada tem perfil para esta impressora, por isso são apresentados todos os perfis de filamento.';

  @override
  String get sliceLoadedNoneOfModel =>
      'Nenhuma impressora deste modelo está online.';

  @override
  String get sliceLoadedNothing => 'Sem AMS nem bobina externa.';

  @override
  String get sliceSpoolUnidentified => 'Bobina não identificada';

  @override
  String get sliceSpoolEmpty => 'Vazio';

  @override
  String sliceAllPlates(int count) {
    return 'Fatiar as $count placas';
  }

  @override
  String get sliceAllPlatesHint =>
      'Todas as placas num só ficheiro. Os filamentos cobrem todos os slots do projeto.';

  @override
  String get sliceTabSpools => 'Bobinas';

  @override
  String get sliceTabProfiles => 'Perfis';

  @override
  String sliceNeedsMaterial(String material) {
    return 'A placa precisa de: $material';
  }

  @override
  String get sliceFilterPrinter => 'Impressora';

  @override
  String get sliceFilterMaterial => 'Material';

  @override
  String get sliceFilterBrand => 'Marca';

  @override
  String sliceProfilesShown(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total perfis',
      one: '1 perfil',
    );
    return '$shown de $_temp0';
  }

  @override
  String get sliceSpoolsUnavailable => 'Indisponíveis:';

  @override
  String sliceSpoolFrom(String source) {
    return 'De uma bobina · $source';
  }

  @override
  String get sliceSpoolNoProfileShort => 'sem perfil';

  @override
  String get sliceOwnedEmpty =>
      'Nenhuma predefinição corresponde à sua impressora e aos seus filamentos. Ative \"Todos\" para ver o catálogo completo.';

  @override
  String get sliceNoPresets => 'Nenhuma predefinição disponível';

  @override
  String get sliceInProgress => 'A fatiar…';

  @override
  String get sliceDone => 'Fatiamento concluído';

  @override
  String get sliceFailed => 'Falha ao fatiar';

  @override
  String get sliceExternalFallback =>
      'Guardado na biblioteca do servidor — a pasta do próprio ficheiro não o aceitou.';

  @override
  String get sliceExternalReadonly =>
      'Essa pasta está definida como só de leitura.';

  @override
  String get sliceExternalNoPath => 'Essa pasta não tem caminho configurado.';

  @override
  String get sliceExternalUnreachable =>
      'O caminho dessa pasta não está acessível neste momento.';

  @override
  String get sliceExternalNotWritable =>
      'O servidor não consegue escrever nessa pasta.';

  @override
  String get sliceExternalInvalidName =>
      'Essa pasta não aceitaria o nome do ficheiro.';

  @override
  String get sliceClose => 'Fechar';

  @override
  String sliceResultTime(String time) {
    return 'Tempo estimado: $time';
  }

  @override
  String get sliceRefusedStep =>
      'Os ficheiros STEP não podem ser fatiados. Exporte primeiro o modelo como STL ou 3MF a partir do seu CAD.';

  @override
  String get sliceRefusedFormat => 'A origem tem de ser um STL ou um 3MF.';

  @override
  String get sliceRefusedNoSource =>
      'Este item do Arquivo guardou apenas o G-code que imprimiu, não o modelo — não há nada para voltar a fatiar.';

  @override
  String sliceResultFilament(String grams) {
    return 'Filamento: $grams g';
  }

  @override
  String get sliceTierLocal => 'Predefinição local';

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
  String get pipelineApplyEmpty => 'Nenhum pipeline guardado';

  @override
  String pipelineApplied(String name) {
    return '\"$name\" aplicada';
  }

  @override
  String get pipelineSaveAs => 'Guardar como pipeline';

  @override
  String get pipelineNameHint => 'Nome do pipeline';

  @override
  String get pipelineSaveConfirm => 'Guardar';

  @override
  String get pipelineSaved => 'Pipeline guardado';

  @override
  String get pipelineSaveHint =>
      'A impressora, o processo, os filamentos e a placa acima, sob um nome que pode voltar a ser aplicado ao ficheiro seguinte.';

  @override
  String get pipelinesMenu => 'Pipelines';

  @override
  String get pipelinesTitle => 'Pipelines';

  @override
  String get pipelinesEmpty => 'Ainda sem pipelines';

  @override
  String get pipelinesEmptyHint =>
      'Guarde um a partir do formulário de fatiamento — impressora, processo, filamentos e placa num pacote que pode ser aplicado de novo com um toque.';

  @override
  String pipelineFilamentsCount(int count) {
    return 'Filamentos ($count)';
  }

  @override
  String get pipelineHistory => 'Histórico de execuções';

  @override
  String get pipelineCardActions => 'Ações do pipeline';

  @override
  String pipelineSlotNumbered(int n) {
    return 'Filamento $n';
  }

  @override
  String get pipelineBed => 'Placa';

  @override
  String get pipelinePresetGone => 'Já não está no catálogo';

  @override
  String get pipelineNeedsTarget =>
      'Defina um destino antes de executar este pipeline.';

  @override
  String get pipelineNoTargetChip => 'Sem destino';

  @override
  String get pipelineEditTitle => 'Editar pipeline';

  @override
  String get pipelineDescriptionHint => 'Descrição (opcional)';

  @override
  String get pipelineTargetType => 'Destino';

  @override
  String get pipelineTargetSpecific => 'Uma impressora';

  @override
  String get pipelineTargetClass => 'Modelo de impressora';

  @override
  String get pipelineTargetPickPrinter => 'Escolha uma impressora';

  @override
  String get pipelineTargetPickClass => 'Escolha um modelo';

  @override
  String get pipelineTargetNone => '— sem destino —';

  @override
  String pipelineTargetPrinterGone(int id) {
    return 'Impressora #$id (removida)';
  }

  @override
  String get pipelineFanout => 'Distribuição das cópias';

  @override
  String get pipelineFanoutMaxParallel =>
      'Máximo em paralelo — em qualquer impressora livre compatível';

  @override
  String get pipelineFanoutRoundRobin =>
      'Round robin — alternar entre as impressoras elegíveis';

  @override
  String get pipelineFanoutFillOneFirst =>
      'Encher uma primeiro — todas as cópias numa só impressora';

  @override
  String get pipelineDelete => 'Eliminar pipeline';

  @override
  String pipelineDeleteConfirm(String name) {
    return 'Eliminar \"$name\"? As execuções já feitas mantêm o nome.';
  }

  @override
  String get pipelineDeleted => 'Pipeline eliminado';

  @override
  String get pipelineRun => 'Executar';

  @override
  String get pipelineRunCopies => 'Cópias';

  @override
  String get pipelineRunStart => 'Iniciar';

  @override
  String get pipelineRunStarted => 'Execução iniciada';

  @override
  String get pipelineRunAnyway => 'Executar mesmo assim';

  @override
  String pipelineRunMaxCopies(int max) {
    return 'Este servidor permite no máximo $max.';
  }

  @override
  String get pipelineEligibilityOk => 'Pronta para executar.';

  @override
  String pipelineEligibilityClassCount(int ok, int total) {
    return '$ok de $total impressoras prontas';
  }

  @override
  String get pipelineEligibilityBlocked =>
      'Nada pode assumir esta execução neste momento.';

  @override
  String get pipelineEligibilityAdvisory =>
      'Convém verificar antes de iniciar.';

  @override
  String get pipelineIssuePrinterNotSet =>
      'Este pipeline não tem impressora de destino.';

  @override
  String get pipelineIssuePrinterNotFound =>
      'A impressora de destino já não existe.';

  @override
  String get pipelineIssuePrinterDisabled =>
      'A impressora de destino está desativada no bambuddy.';

  @override
  String get pipelineIssuePrinterOffline =>
      'A impressora de destino está offline.';

  @override
  String get pipelineIssueFilamentType => 'Tipo de filamento errado carregado.';

  @override
  String get pipelineIssueFilamentColor =>
      'O filamento carregado é de outra cor.';

  @override
  String get pipelineIssueAmsSlotMissing =>
      'O AMS tem menos slots do que este pipeline precisa.';

  @override
  String get pipelineIssueFilamentUnverified =>
      'Esta predefinição de filamento não pode ser verificada daqui — convém confirmar manualmente.';

  @override
  String get pipelineIssueNoClassMatches =>
      'Nenhuma impressora deste modelo está registada.';

  @override
  String get pipelineIssueClassNotSet =>
      'Este pipeline não tem modelo de impressora definido.';

  @override
  String pipelineIssueSlot(int n) {
    return 'Slot $n';
  }

  @override
  String pipelineIssueWantedGot(String expected, String actual) {
    return 'esperado $expected, carregado $actual';
  }

  @override
  String pipelineIssueWanted(String expected) {
    return 'esperado $expected';
  }

  @override
  String get pipelineRunsTitle => 'Execuções do pipeline';

  @override
  String get pipelineRunsEmpty => 'Ainda sem execuções';

  @override
  String get pipelineRunsNoneMatch =>
      'Nenhuma execução corresponde a estes filtros';

  @override
  String get pipelineRunsFilter => 'Filtrar execuções';

  @override
  String get copiesLess => 'Menos uma cópia';

  @override
  String get copiesMore => 'Mais uma cópia';

  @override
  String get pipelineEligible => 'Pronta';

  @override
  String get pipelineIneligible => 'Não pronta';

  @override
  String pipelineRunsFilterActive(int count) {
    return 'Filtrar execuções ($count ativos)';
  }

  @override
  String get pipelineRunsFilterAny => 'Qualquer';

  @override
  String get pipelineRunsFilterStatus => 'Estado';

  @override
  String get pipelineRunsFilterStatusHint =>
      'Corresponde ao último estado registado, por isso uma execução ainda pode responder pelo passo anterior ao atual.';

  @override
  String get pipelineRunsFilterTarget => 'Destino';

  @override
  String get pipelineRunsFilterTargetHint =>
      'Para onde o pipeline aponta neste momento — alterar o destino de um move todo o seu histórico.';

  @override
  String get pipelineRunsFilterPipelineHint =>
      'As execuções de um pipeline eliminado não podem ser filtradas.';

  @override
  String get pipelineRunsFilterClear => 'Limpar filtros';

  @override
  String get pipelineRunsLoadMore => 'Carregar mais';

  @override
  String pipelineRunsShowingAll(int count) {
    return 'Todas as $count apresentadas';
  }

  @override
  String get pipelineRunsDone => 'Concluídas';

  @override
  String get pipelineRunsClear => 'Limpar concluídas';

  @override
  String pipelineRunsCleared(int count) {
    return '$count removidas';
  }

  @override
  String get pipelineRunsClearConfirm =>
      'Remover todas as execuções concluídas desta lista?';

  @override
  String pipelineRunCopiesProgress(int done, int total) {
    return '$done de $total cópias';
  }

  @override
  String get pipelineRunCancel => 'Cancelar execução';

  @override
  String get pipelineRunCancelConfirm =>
      'Cancelar esta execução? As cópias ainda não enviadas são descartadas; o que já estiver a imprimir tem de ser parado na própria impressora.';

  @override
  String get pipelineRunCancelled => 'Execução cancelada';

  @override
  String get pipelineRunRetry => 'Repetir falhadas';

  @override
  String pipelineRunRetryStarted(int count) {
    return 'A repetir $count cópias';
  }

  @override
  String get pipelineRunOverridden =>
      'Iniciada ignorando uma verificação falhada';

  @override
  String get pipelineRunDeletedPipeline => 'Pipeline eliminado';

  @override
  String pipelineRunSource(String name) {
    return 'De $name';
  }

  @override
  String pipelineRunRetryOf(int id) {
    return 'Nova tentativa da execução #$id';
  }

  @override
  String pipelineRunOnPrinter(String printer) {
    return 'Em $printer';
  }

  @override
  String pipelineRunOnClass(String model) {
    return 'Em qualquer $model';
  }

  @override
  String get pipelineStatusQueued => 'Na fila';

  @override
  String get pipelineStatusSlicing => 'A fatiar';

  @override
  String get pipelineStatusDispatching => 'A enviar';

  @override
  String get pipelineStatusInProgress => 'A imprimir';

  @override
  String get pipelineStatusCompleted => 'Concluída';

  @override
  String get pipelineStatusFailed => 'Falhou';

  @override
  String get pipelineStatusPartial => 'Falha parcial';

  @override
  String get pipelineStatusCancelled => 'Cancelada';

  @override
  String get pipelineStatusUnknown => 'Desconhecido';

  @override
  String pipelineJobCopy(int n) {
    return 'Cópia $n';
  }

  @override
  String get pipelineJobPending => 'Pendente';

  @override
  String get pipelineJobAwaitingPrinter => 'À espera de impressora';

  @override
  String get pipelineJobQueued => 'Na fila';

  @override
  String get pipelineJobPrinting => 'A imprimir';

  @override
  String get pipelineJobCompleted => 'Concluída';

  @override
  String get pipelineJobFailed => 'Falhou';

  @override
  String get pipelineJobCancelled => 'Cancelada';

  @override
  String get pipelineJobUnknown => 'Desconhecida';

  @override
  String get queueFilamentMapping => 'Mapeamento de filamentos';

  @override
  String get mappingNoSlots =>
      'Sem informação de filamentos para este ficheiro.';

  @override
  String mappingNoAms(String printer) {
    return 'Nenhum filamento do AMS carregado em $printer.';
  }

  @override
  String get mappingPickTray => 'Selecionar slot do AMS';

  @override
  String get mappingExternalSpool => 'Bobina externa';

  @override
  String get mappingSaved => 'Mapeamento de filamentos guardado';

  @override
  String get mappingStatusReady => 'Pronto';

  @override
  String get mappingStatusColorMismatch => 'Cor diferente';

  @override
  String get mappingStatusTypeNotFound => 'Tipo não encontrado';

  @override
  String get mappingTapToChange => 'Toque num filamento para mudar o slot';

  @override
  String get mappingExactColor => 'Cor exata';

  @override
  String mappingSameTypeOtherColor(String required, String loaded) {
    return 'Mesmo tipo, cor diferente: precisa de $required, o slot tem $loaded';
  }

  @override
  String get mappingTypeNotLoaded => 'Tipo de filamento não carregado';

  @override
  String get mappingManual => 'Escolhido manualmente';

  @override
  String mappingRequired(String name, String color) {
    return 'Necessário: $name, $color';
  }

  @override
  String get mappingUseSlicer => 'Mapeamento do slicer';

  @override
  String get mappingUseSlicerHint =>
      'Escolher cada slot pelo mapeamento do AMS que o slicer guardou com esta impressão, em vez de combinar por tipo e cor.';

  @override
  String get mappingReRead => 'Reler';

  @override
  String mappingFtsSameInlet(String inlet) {
    return 'Todos os filamentos desta impressão estão no Filament Track Switch IN-$inlet. Mudar entre filamentos da mesma entrada é mais lento — passe um para um AMS na outra entrada para acelerar.';
  }

  @override
  String get mappingRackPosition => 'Posição no rack';

  @override
  String get mappingRackPositionHint =>
      'Qual o bico do rack que imprime este filamento. As posições são numeradas como na impressora.';

  @override
  String mappingRackNeeds(String nozzle) {
    return 'Este filamento precisa de um bico $nozzle.';
  }

  @override
  String get mappingRackEmptyPosition => 'Esta posição do rack está vazia';

  @override
  String mappingRackWrongNozzle(String has, String needs) {
    return 'Contém um bico $has; este filamento precisa de $needs';
  }

  @override
  String mappingRackSlot(int position) {
    return 'R$position';
  }

  @override
  String get colorFamilyRed => 'Vermelho';

  @override
  String get colorFamilyOrange => 'Laranja';

  @override
  String get colorFamilyYellow => 'Amarelo';

  @override
  String get colorFamilyGreen => 'Verde';

  @override
  String get colorFamilyCyan => 'Ciano';

  @override
  String get colorFamilyBlue => 'Azul';

  @override
  String get colorFamilyPurple => 'Roxo';

  @override
  String get colorFamilyPink => 'Rosa';

  @override
  String get colorFamilyBrown => 'Castanho';

  @override
  String get colorFamilyWhite => 'Branco';

  @override
  String get colorFamilyLightGray => 'Cinza-claro';

  @override
  String get colorFamilyGray => 'Cinza';

  @override
  String get colorFamilyDarkGray => 'Cinza-escuro';

  @override
  String get colorFamilyBlack => 'Preto';

  @override
  String get colorFamilyClear => 'Transparente';

  @override
  String get colorFamilyUnknown => 'Desconhecida';

  @override
  String get plateClearTitle => 'A placa está livre?';

  @override
  String get plateClearBody =>
      'Confirme que a placa está vazia antes de iniciar esta impressão.';

  @override
  String get plateClearConfirm => 'Placa livre';

  @override
  String get plateClearAction => 'Marcar placa como livre';

  @override
  String get plateClearBadge => 'Placa não livre';

  @override
  String get plateClearedSnack => 'Placa marcada como livre';

  @override
  String get plateClearNeedsOnline =>
      'Este servidor só liberta a placa com a impressora online. Atualize o servidor para o fazer numa impressora desligada.';

  @override
  String get pfmTitle => 'Gestor de ficheiros';

  @override
  String get pfmTooltip => 'Ficheiros na impressora';

  @override
  String pfmStorageUsed(String size) {
    return 'Usado: $size';
  }

  @override
  String get pfmTabRoot => 'Raiz';

  @override
  String get pfmTabCache => 'Cache';

  @override
  String get pfmTabModels => 'Modelos';

  @override
  String get pfmTabTimelapse => 'Timelapse';

  @override
  String get pfmSearchHint => 'Filtrar ficheiros…';

  @override
  String get pfmSortTooltip => 'Ordenar';

  @override
  String get pfmRefreshTooltip => 'Atualizar';

  @override
  String get pfmSortNameAsc => 'Nome (A–Z)';

  @override
  String get pfmSortNameDesc => 'Nome (Z–A)';

  @override
  String get pfmSortSizeLargest => 'Tamanho (maior)';

  @override
  String get pfmSortSizeSmallest => 'Tamanho (menor)';

  @override
  String get pfmSortDateNewest => 'Data (mais recente)';

  @override
  String get pfmSortDateOldest => 'Data (mais antiga)';

  @override
  String get pfmUp => 'Subir uma pasta';

  @override
  String get pfmSelectAll => 'Selecionar tudo';

  @override
  String get pfmDeselectAll => 'Desmarcar tudo';

  @override
  String pfmSelected(int count) {
    return '$count selecionados';
  }

  @override
  String get pfmEmpty => 'Esta pasta está vazia';

  @override
  String get pfmNoMatches => 'Nenhum ficheiro corresponde ao filtro';

  @override
  String get pfmPrinterUnavailable =>
      'A impressora não respondeu, por isso não foi possível listar os ficheiros';

  @override
  String get pfmDownloadTooLarge =>
      'A seleção é demasiado grande para o servidor a conseguir compactar';

  @override
  String get pfmDownloadNoServerSpace =>
      'O servidor não tem espaço para preparar esta transferência';

  @override
  String get pfmDownloadTookTooLong =>
      'A preparação da transferência demorou demasiado e o servidor desistiu';

  @override
  String get pfmPreparingOnServer => 'A preparar no servidor…';

  @override
  String get pfmDownloading => 'A transferir…';

  @override
  String get pfmDownloadCancelled => 'Transferência cancelada';

  @override
  String get pfmDownloadPrepareFailed =>
      'O servidor não conseguiu preparar esta transferência';

  @override
  String pfmDownloadPartial(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ficheiros',
      one: 'um ficheiro',
    );
    return 'Omitidos: $_temp0 sem leitura possível na impressora';
  }

  @override
  String get pfmDownloadSaved => 'Ficheiro guardado';

  @override
  String get pfmDownloadNotSaved =>
      'Não foi possível guardar o ficheiro no local escolhido';

  @override
  String get pfmDownload => 'Transferir';

  @override
  String get pfmDelete => 'Eliminar';

  @override
  String get pfmDeleteConfirmTitle => 'Eliminar ficheiros?';

  @override
  String pfmDeleteConfirmBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ficheiros',
      one: 'ficheiro',
    );
    return 'Eliminar $count $_temp0 da impressora de forma permanente? Esta ação não pode ser anulada.';
  }

  @override
  String pfmDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ficheiros eliminados',
      one: 'ficheiro eliminado',
    );
    return '$count $_temp0';
  }

  @override
  String get wearConnectionFailed => 'Falha na ligação';

  @override
  String get wearNoPrinters => 'Sem impressoras';

  @override
  String get wearPrinterUnavailable => 'Impressora indisponível';

  @override
  String get wearWaitingForState => 'À espera do estado atual';

  @override
  String get wearNoActions => 'Nenhuma ação disponível';

  @override
  String get wearClearPlate => 'Libertar placa';

  @override
  String get wearPlateCleared => 'Placa libertada';

  @override
  String get wearPlateNeedsOnline => 'Este servidor exige a impressora online';

  @override
  String get wearStarted => 'Iniciado';

  @override
  String get wearNothingQueuedHere => 'Nada na fila para esta impressora';

  @override
  String get wearPhoneUnreachable => 'Telemóvel inacessível';

  @override
  String get wearPhoneNoResponse => 'O telemóvel não respondeu';

  @override
  String get wearConfirm => 'Confirmar';

  @override
  String get wearAuthKey => 'Chave';

  @override
  String get wearAuthLogin => 'Login';

  @override
  String get wearSetupPhoneTitle => 'Configurar pelo telemóvel';

  @override
  String get wearSetupPhoneBody =>
      'Abra o Bambuddy no telemóvel emparelhado — o relógio obtém dele o servidor e o início de sessão.';

  @override
  String get wearSetupPhoneCheck => 'Verificar novamente';

  @override
  String get wearSetupPhoneEmpty => 'Ainda nada do telemóvel.';

  @override
  String get wearPhoneAppMissing => 'Ainda sem a aplicação no telemóvel?';

  @override
  String get wearPhoneAppInstall => 'Instalar no telemóvel';

  @override
  String get wearPhoneAppOpened => 'Continue no telemóvel';

  @override
  String get wearPhoneAppOpenFailed =>
      'Não foi possível contactar o telemóvel.';

  @override
  String get wearSetupDemo => 'Demo';

  @override
  String get wearSettingsTitle => 'Definições';

  @override
  String get wearFromPhone => 'Do seu telemóvel';

  @override
  String get wearFromPhoneUse => 'Usar este servidor';

  @override
  String get wearFromPhoneLater => 'Agora não';

  @override
  String get wearAuthNone => 'Sem login';

  @override
  String get wearFromPhoneWaiting => 'O telemóvel oferece outro servidor.';

  @override
  String get wearCurrentServer => 'Servidor atual';

  @override
  String get wearOk => 'OK';

  @override
  String get commonOn => 'Ligado';

  @override
  String get commonOff => 'Desligado';

  @override
  String get commonAuto => 'Auto';

  @override
  String get queueEdit => 'Editar';

  @override
  String get queueEditTitle => 'Editar item da fila';

  @override
  String get queueEditSave => 'Guardar';

  @override
  String get queueEditSaved => 'Item da fila atualizado';

  @override
  String get queueCreateTitle => 'Imprimir';

  @override
  String get queueCreateSubmit => 'Imprimir';

  @override
  String get queueCreateAdded => 'Adicionado à fila';

  @override
  String get queueEditPrintJob => 'Trabalho de impressão';

  @override
  String get queueEditTarget => 'Destino';

  @override
  String get queueEditSpecificPrinter => 'Impressora específica';

  @override
  String get queueEditPrinter => 'Impressora';

  @override
  String queueEditAnyModel(String model) {
    return 'Qualquer $model';
  }

  @override
  String get queueEditAnyModelGeneric => 'Qualquer modelo';

  @override
  String get queueEditTargetModel => 'Modelo';

  @override
  String get queueEditTargetLocation => 'Local';

  @override
  String get queueEditAnyLocation => 'Qualquer local';

  @override
  String get queueEditMappingNeedsPrinter =>
      'Selecione uma impressora para mapear filamentos';

  @override
  String queueEditMappingSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'slots mapeados',
      one: 'slot mapeado',
    );
    return '$count $_temp0';
  }

  @override
  String get queueEditMappingAuto => 'Automático (sem mapeamento manual)';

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
    return 'Este trabalho imprime a placa $plate';
  }

  @override
  String get queuePlatePickTitle => 'Que placa?';

  @override
  String queuePlateObjects(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count objetos',
      one: '1 objeto',
      zero: 'Nenhum objeto',
    );
    return '$_temp0';
  }

  @override
  String get queueEditPrintOptions => 'Opções de impressão';

  @override
  String get queueOptBedLevelling => 'Nivelamento da mesa';

  @override
  String get queueOptBedLevellingDesc =>
      'Nivelar a mesa automaticamente antes da impressão';

  @override
  String get queueOptFlowCali => 'Calibração de fluxo';

  @override
  String get queueOptFlowCaliDesc => 'Calibrar o fluxo de extrusão';

  @override
  String get queueOptVibrationCali => 'Calibração de vibração';

  @override
  String get queueOptVibrationCaliDesc => 'Reduzir artefactos de ringing';

  @override
  String get queueOptLayerInspect => 'Inspeção da primeira camada';

  @override
  String get queueOptLayerInspectDesc => 'Inspeção da primeira camada por IA';

  @override
  String get queueOptTimelapse => 'Timelapse';

  @override
  String get queueOptTimelapseDesc => 'Gravar vídeo timelapse';

  @override
  String get queueOptNozzleOffset => 'Calibração de offset dos bicos';

  @override
  String get queueOptNozzleOffsetDesc =>
      'Calibrar os offsets dos bicos entre extrusores';

  @override
  String get queueEditPreheat => 'Pré-aquecimento e heat soak';

  @override
  String get queueEditPreheatDesc =>
      'Aquecer a mesa e a câmara antes de esta impressão começar. Por predefinição segue a opção global em Definições → Fluxo de trabalho.';

  @override
  String get queuePreheatInherit => 'Herdar';

  @override
  String get queueEditChamberTarget =>
      'Temperatura-alvo da câmara (°C, vazio = predefinição do filamento)';

  @override
  String queueEditChamberTargetRange(int max) {
    return '0–$max °C';
  }

  @override
  String get queueEditWhenToPrint => 'Quando imprimir';

  @override
  String get queueScheduleAsap => 'ASAP';

  @override
  String get queueScheduleQueue => 'Fila';

  @override
  String get queueScheduleSchedule => 'Agendar';

  @override
  String get queueEditPickTime => 'Escolher data e hora';

  @override
  String get queueEditRequireManualStart => 'Exigir início manual';

  @override
  String get queueBadgeStaged => 'Preparado';

  @override
  String get queueBadgeAwaitingReview => 'À espera de revisão';

  @override
  String get queueAwaitingReviewRefused =>
      'Este trabalho aguarda revisão: alguém que gere a fila tem de o iniciar.';

  @override
  String get queueEditAwaitingReviewNote =>
      'A sua impressão aguarda revisão: começa quando alguém que gere a fila a iniciar.';

  @override
  String get queueEditRequirePrevious =>
      'Iniciar apenas se a impressão anterior tiver tido sucesso';

  @override
  String get queueEditPowerOff => 'Desligar a impressora ao terminar';

  @override
  String get queueEditGcodeInjection =>
      'Injetar G-code de impressão automática';

  @override
  String queueEditGcodeInjectionNoSnippet(String model) {
    return 'Sem excerto de G-code para $model — nada será injetado.';
  }

  @override
  String get queueEditNoModel => 'Selecione um modelo de destino';

  @override
  String get queueEditNoPrinter => 'Selecione uma impressora';

  @override
  String get queueEditFilamentOverride => 'Substituição de filamento';

  @override
  String get queueEditFilamentOverrideDesc =>
      'Substitua opcionalmente os filamentos na atribuição por modelo. O agendador compara com os filamentos selecionados em vez dos valores originais do 3MF.';

  @override
  String get queueEditNoFilamentReqs =>
      'Nenhum requisito de filamento para este trabalho.';

  @override
  String get queueEditOriginal => 'Original';

  @override
  String queueEditSlotLabel(String slot, String type) {
    return 'Slot $slot · $type';
  }

  @override
  String get queueEditForceColorMatch => 'Forçar correspondência de cor';

  @override
  String get queueEditRackPickStale =>
      'A posição escolhida já não serve para este filamento — escolha outra, ou a impressão é recusada ao iniciar.';

  @override
  String queueEditRackNoFit(String nozzle) {
    return 'Nenhuma posição do rack tem um bico $nozzle — instale um, ou a impressora decide sozinha.';
  }

  @override
  String get nozzleFlowStandard => 'Padrão';

  @override
  String get nozzleFlowHigh => 'Alto fluxo';

  @override
  String get bugReportMenu => 'Comunicar um erro ou uma ideia';

  @override
  String get bugReportTitle => 'Comunicar um erro ou uma ideia';

  @override
  String get bugReportLogScreens => 'Ecrãs abertos e botões premidos';

  @override
  String get bugReportLogRequests =>
      'Pedidos ao servidor e as respetivas respostas';

  @override
  String get bugReportLogService =>
      'A vista em direto, e quais as notificações que o serviço em segundo plano publicou ou ignorou';

  @override
  String get bugReportLogErrors =>
      'Erros e falhas, incluindo os que nunca aparecem';

  @override
  String get bugReportLogSetup =>
      'Versão da aplicação e do servidor, o seu telemóvel, o seu idioma';

  @override
  String get bugReportLogNoKey => 'A sua chave de API ou palavra-passe';

  @override
  String get bugReportLogNoTyping => 'O texto introduzido';

  @override
  String get bugReportLogNoAddress =>
      'O endereço do seu servidor — apenas http ou https, nome ou IP, e a porta';

  @override
  String get bugReportLogNoData =>
      'Números de série das impressoras, ou os nomes dos seus ficheiros, modelos e bobinas';

  @override
  String get bugReportRequestNoData =>
      'Nada sobre as suas impressoras ou o seu telemóvel';

  @override
  String get usersTitle => 'Utilizadores';

  @override
  String get usersEmpty => 'Nenhuma conta neste servidor.';

  @override
  String get usersYou => 'eu';

  @override
  String get usersRoleAdmin => 'Admin';

  @override
  String get usersRoleUser => 'Utilizador';

  @override
  String get usersInactive => 'Inativa';

  @override
  String get usersEmailLabel => 'E-mail';

  @override
  String get usersEmailNone => 'nenhum';

  @override
  String get usersGroupsLabel => 'Grupos';

  @override
  String get usersNoGroups => 'nenhum';

  @override
  String get usersPermissionsLabel => 'Permissões';

  @override
  String usersPermissionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count permissões',
      one: '1 permissão',
      zero: 'nenhuma',
    );
    return '$_temp0';
  }

  @override
  String get usersPermissionsUnknown => 'não indicado pelo servidor';

  @override
  String get usersAuthSourceLabel => 'Início de sessão';

  @override
  String get usersAuthSourceLocal => 'Conta local';

  @override
  String get usersCreatedLabel => 'Criada';

  @override
  String get usersOwnedTitle => 'CRIADO POR ESTA CONTA';

  @override
  String get usersOwnedArchives => 'Impressões';

  @override
  String get usersOwnedQueue => 'Fila';

  @override
  String get usersOwnedLibrary => 'Ficheiros';

  @override
  String get usersOwnedFailed =>
      'Não foi possível ler o que esta conta possui.';

  @override
  String get usersCreate => 'Adicionar conta';

  @override
  String get usersCreateTitle => 'Nova conta';

  @override
  String get usersEdit => 'Editar';

  @override
  String get usersEditTitle => 'Editar conta';

  @override
  String get usersDelete => 'Eliminar';

  @override
  String get usersSave => 'Guardar';

  @override
  String get usersSaved => 'Conta guardada';

  @override
  String get usersSaveFailed => 'Não foi possível guardar a conta.';

  @override
  String get usersDeleted => 'Conta eliminada';

  @override
  String get usersFieldUsername => 'Nome de utilizador';

  @override
  String get usersFieldEmail => 'E-mail (opcional)';

  @override
  String get usersFieldEmailRequired => 'E-mail';

  @override
  String get usersFieldPassword => 'Palavra-passe';

  @override
  String get usersFieldNewPassword => 'Nova palavra-passe';

  @override
  String get usersFieldConfirmPassword => 'Repita a palavra-passe';

  @override
  String get usersFieldActive => 'Ativa';

  @override
  String get usersFieldGroups => 'Grupos';

  @override
  String get usersGroupSystem => '(integrado)';

  @override
  String get usersFieldRequired => 'Preencha este campo';

  @override
  String get usersPasswordsDoNotMatch =>
      'As duas palavras-passe são diferentes.';

  @override
  String get usersGroupsAdminHint =>
      'Pertencer a Administradores é o que torna uma conta admin.';

  @override
  String get usersActiveHint => 'Uma conta inativa não pode iniciar sessão.';

  @override
  String get usersEmailAdvancedHint =>
      'Este servidor envia a palavra-passe por e-mail, por isso precisa de um endereço.';

  @override
  String get usersPasswordMailed =>
      'O servidor escolhe a palavra-passe e envia-a para este endereço. Ninguém a vê, nem mesmo quem cria a conta.';

  @override
  String get usersNoSmtpWarning =>
      'Não há nenhum servidor de e-mail configurado, por isso essa mensagem não vai chegar — a conta seria criada com uma palavra-passe que ninguém conhece.';

  @override
  String get usersLdapPasswordNote =>
      'Esta conta inicia sessão através do diretório (LDAP). A palavra-passe fica lá e não pode ser definida aqui.';

  @override
  String get usersPasswordKeepHint =>
      'Deixe vazio para manter a palavra-passe atual.';

  @override
  String get usersPasswordRulesHint =>
      'Pelo menos 8 caracteres, com letra maiúscula e minúscula, um dígito e um símbolo.';

  @override
  String get usersPasswordTooShort => 'Pelo menos 8 caracteres.';

  @override
  String get usersPasswordNoUppercase => 'Adicione uma letra maiúscula.';

  @override
  String get usersPasswordNoLowercase => 'Adicione uma letra minúscula.';

  @override
  String get usersPasswordNoDigit => 'Adicione um dígito.';

  @override
  String get usersPasswordNoSpecial => 'Adicione um símbolo.';

  @override
  String usersDeleteTitle(String username) {
    return 'Eliminar $username?';
  }

  @override
  String get usersDeleteBody =>
      'A conta, as chaves de API e o estado de sessão são removidos. Esta ação não pode ser anulada.';

  @override
  String usersDeleteOwnsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Esta conta criou $count itens',
      one: 'Esta conta criou 1 item',
    );
    return '$_temp0';
  }

  @override
  String get usersDeleteItemsToo => 'Eliminar também';

  @override
  String get usersDeleteItemsTooHint =>
      'As impressões, os itens da fila e os ficheiros são eliminados juntamente com a conta.';

  @override
  String get usersDeleteItemsKeepHint =>
      'As impressões, os itens da fila e os ficheiros ficam, sem dono.';

  @override
  String get usersDeleteConfirm => 'Eliminar';

  @override
  String get usersErrLastAdmin =>
      'Este é o último admin — o servidor mantém pelo menos um.';

  @override
  String get usersErrLastAdminDelete =>
      'O último admin não pode ser eliminado — o servidor ficaria sem ninguém que o possa gerir.';

  @override
  String get usersErrLastAdminDeactivate =>
      'O último admin não pode ser desativado — o servidor ficaria sem ninguém que o possa gerir.';

  @override
  String get usersErrLastAdminRole =>
      'O último admin não pode ser despromovido — o servidor ficaria sem ninguém que o possa gerir.';

  @override
  String get usersErrSelfDelete =>
      'Não é possível eliminar a conta com que a sessão foi iniciada.';

  @override
  String get usersErrUsernameTaken => 'Esse nome de utilizador já existe.';

  @override
  String get usersErrEmailTaken => 'Esse e-mail já está noutra conta.';

  @override
  String get usersErrLdapPassword =>
      'A palavra-passe de uma conta de diretório (LDAP) não pode ser definida aqui.';

  @override
  String get usersErrEmailRequired =>
      'Este servidor exige um e-mail para uma conta nova.';

  @override
  String get usersErrPasswordRequired =>
      'Este servidor exige uma palavra-passe para uma conta nova.';

  @override
  String get usersErrGroupsInvalid =>
      'Um dos grupos já não existe — reabra o formulário.';

  @override
  String get groupsTitle => 'Grupos';

  @override
  String get groupsEmpty => 'Nenhum grupo neste servidor.';

  @override
  String get groupsNoDescription => 'Sem descrição';

  @override
  String get groupsSystemPill => 'Integrado';

  @override
  String get groupsSystemNote =>
      'Um grupo integrado não pode ser renomeado e o que concede é fixo — só os membros podem mudar.';

  @override
  String groupsMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count contas',
      one: '1 conta',
      zero: 'nenhuma conta',
    );
    return '$_temp0';
  }

  @override
  String groupsPermissionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count permissões',
      one: '1 permissão',
      zero: 'nenhuma permissão',
    );
    return '$_temp0';
  }

  @override
  String get groupsMembersHeader => 'MEMBROS';

  @override
  String get groupsNoMembers => 'Ninguém está neste grupo.';

  @override
  String get groupsAddMember => 'Adicionar membro';

  @override
  String groupsAddMemberTitle(String group) {
    return 'Adicionar a $group';
  }

  @override
  String get groupsEveryoneIsIn => 'Todas as contas já estão neste grupo.';

  @override
  String get groupsRemoveMember => 'Remover';

  @override
  String groupsRemoveMemberQuestion(String username, String group) {
    return 'Remover $username de $group?';
  }

  @override
  String get groupsRemoveMemberBody =>
      'A conta permanece e perde o que este grupo lhe concedia.';

  @override
  String get groupsCreate => 'Novo grupo';

  @override
  String get groupsCreateTitle => 'Novo grupo';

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
    return 'Eliminar $group?';
  }

  @override
  String get groupsDeleteBody =>
      'As permissões que concede desaparecem com ele.';

  @override
  String groupsDeleteBodyWithMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count contas pertencem-lhe e permanecem — só perdem o que este grupo concedia.',
      one:
          '1 conta pertence-lhe e permanece — só perde o que este grupo concedia.',
    );
    return '$_temp0';
  }

  @override
  String get groupsFieldName => 'Nome';

  @override
  String get groupsFieldDescription => 'Para que serve';

  @override
  String get groupsSystemFormNote =>
      'Um grupo integrado: o nome e as permissões são fixos no servidor. Só a descrição pode ser alterada aqui.';

  @override
  String get groupsPermissionsHeader => 'PERMISSÕES';

  @override
  String groupsPermissionsSelected(int count) {
    return '$count selecionadas';
  }

  @override
  String get groupsAdvancedPermissions => 'Administração do servidor';

  @override
  String get groupsAdvancedHint =>
      'Utilizadores, chaves de API, definições, backups — tudo para o que a aplicação não tem ecrã próprio.';

  @override
  String get serverSettingsMenu => 'Definições do servidor';

  @override
  String get serverSettingsTitle => 'Definições do servidor';

  @override
  String get serverSettingsQueueSubtitle =>
      'Agendamento, pré-aquecimento, manter a mesa quente entre impressões e perguntar como correram as impressões';

  @override
  String get serverSettingsMaintenanceSubtitle =>
      'Tipos de tarefa e intervalos por impressora';

  @override
  String get serverSettingsAdminSubtitle => 'Contas, grupos e chaves de API';

  @override
  String get serverSettingsCloudSubtitle =>
      'A conta Bambu usada pelo servidor nas transferências';

  @override
  String get queueSettingsTitle => 'Fila e pré-aquecimento';

  @override
  String get queueSettingsReadOnlyApiKey =>
      'Uma chave de API nunca pode escrever definições do servidor. Inicie sessão com uma conta para as alterar.';

  @override
  String get queueSettingsReadOnlyPermission =>
      'Esta conta pode ler estas definições, mas não as alterar.';

  @override
  String get queueSettingsUnavailable =>
      'Este servidor não comunica nenhuma destas definições. Ou é mais antigo do que elas, ou não foi possível lê-las — puxe para baixo para tentar novamente.';

  @override
  String get queueSettingsQueueHeader => 'Fila';

  @override
  String get queueSettingsPlateClearTitle => 'Confirmar que a placa está vazia';

  @override
  String get queueSettingsPlateClearDesc =>
      'Depois de uma impressão, a impressora aguarda que alguém confirme que a placa está vazia.';

  @override
  String get queueSettingsShortestFirstTitle => 'Trabalho mais curto primeiro';

  @override
  String get queueSettingsShortestFirstDesc =>
      'Escolhe o trabalho mais curto em espera, em vez do que aguarda há mais tempo.';

  @override
  String queueSettingsMaxUploads(int count) {
    return 'Ficheiros carregados em simultâneo: $count';
  }

  @override
  String get queueSettingsPreheatHeader => 'Pré-aquecimento';

  @override
  String get queueSettingsPreheatTitle => 'Pré-aquecer antes de um trabalho';

  @override
  String get queueSettingsPreheatDesc =>
      'Aquece a câmara antes de o ficheiro ser enviado. Um único trabalho da fila pode anulá-lo.';

  @override
  String queueSettingsPreheatMaxWait(String duration) {
    return 'Limite de espera da câmara: $duration';
  }

  @override
  String queueSettingsPreheatSoak(String duration) {
    return 'Heat soak depois de atingir a temperatura: $duration';
  }

  @override
  String get queueSettingsNoSoak => 'sem heat soak';

  @override
  String get queueSettingsPreheatOffNote =>
      'O pré-aquecimento está desativado, por isso as definições abaixo não alteram nada.';

  @override
  String get queueSettingsKeepWarmHeader => 'Manter quente';

  @override
  String get queueSettingsKeepWarmTitle =>
      'Manter a mesa quente entre impressões';

  @override
  String get queueSettingsKeepWarmDesc =>
      'Até alguém retirar a impressão concluída, a mesa continua quente — para que o trabalho seguinte com câmara aquecida não comece a frio. Ignorado para PLA e PETG.';

  @override
  String queueSettingsKeepWarmTemp(int temp) {
    return 'Temperatura da mesa usada para aquecer a câmara: $temp °C';
  }

  @override
  String queueSettingsKeepWarmMax(String duration) {
    return 'Tempo máximo com a mesa quente: $duration';
  }

  @override
  String get queueSettingsMaxUploadsDesc =>
      'Antes de um trabalho da fila começar, o ficheiro é enviado para a impressora por FTP, o que pode demorar minutos. Este é o número dessas transferências que decorrem em simultâneo — só tem efeito com várias impressoras.';

  @override
  String get queueSettingsPreheatMaxWaitDesc =>
      'Uma X1C ou P2S não tem aquecedor de câmara — a câmara aquece a partir da mesa, o que pode demorar 15–30 minutos. Passado este limite, a fila deixa de esperar e avança para o heat soak.';

  @override
  String get queueSettingsPreheatSoakDesc =>
      'Tempo extra à temperatura depois de a câmara a atingir, ou depois de a espera acima se esgotar. Zero ignora esta etapa.';

  @override
  String get queueSettingsKeepWarmTempDesc =>
      '90 mantém a câmara quente numa impressora fechada e aciona aquecedores de câmara adicionais, que normalmente ligam com a mesa a 80. Uma temperatura de mesa mais alta vinda do ficheiro prevalece sempre.';

  @override
  String get queueSettingsKeepWarmMaxDesc =>
      'Defina o tempo que, de forma realista, demora a chegar à impressora. Demasiado curto só custa à impressão seguinte um heat soak a frio; sem limite, uma placa por esvaziar manteria a mesa quente indefinidamente.';

  @override
  String get queueSettingsKeepWarmOffNote =>
      'Manter quente está desativado. A temperatura da mesa acima continua a aplicar-se ao pré-aquecimento.';

  @override
  String get adminTitle => 'Administração';

  @override
  String adminSignedInAs(String username) {
    return 'Sessão iniciada como $username';
  }

  @override
  String get adminUsersSubtitle => 'Quem tem conta e o que cada um pode fazer';

  @override
  String get adminGroupsSubtitle => 'Conjuntos de permissões e quem os tem';

  @override
  String get adminApiKeysSubtitle =>
      'Credenciais para tudo o que não é esta aplicação';

  @override
  String get apiKeysTitle => 'Chaves de API';

  @override
  String get apiKeysEmpty => 'Nenhuma chave foi emitida.';

  @override
  String get apiKeysCreate => 'Nova chave';

  @override
  String get apiKeysCreateTitle => 'Nova chave de API';

  @override
  String get apiKeysEditTitle => 'Editar chave';

  @override
  String get apiKeysSaved => 'Chave guardada';

  @override
  String get apiKeysRevoke => 'Revogar';

  @override
  String get apiKeysRevoked => 'Chave revogada';

  @override
  String apiKeysRevokeQuestion(String name) {
    return 'Revogar $name?';
  }

  @override
  String get apiKeysRevokeBody =>
      'Tudo o que usa esta chave deixa de funcionar de imediato. Não é possível anular — seria preciso emitir uma nova chave.';

  @override
  String apiKeysLastUsed(String date) {
    return 'última utilização $date';
  }

  @override
  String get apiKeysNeverUsed => 'nunca utilizada';

  @override
  String get apiKeysDisabled => 'Desligada';

  @override
  String get apiKeysExpired => 'Expirada';

  @override
  String apiKeysExpiresOn(String date) {
    return 'até $date';
  }

  @override
  String apiKeysPrinterLimited(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impressoras',
      one: '1 impressora',
    );
    return '$_temp0';
  }

  @override
  String get apiKeysLegacy => 'Sem proprietário';

  @override
  String get apiKeysFieldName => 'Nome';

  @override
  String get apiKeysFieldNameHint =>
      'O que usa esta chave — \"Home Assistant\", \"SpoolBuddy\".';

  @override
  String get apiKeysFieldEnabled => 'Ativa';

  @override
  String get apiKeysFieldEnabledHint =>
      'Ao desativá-la, a chave deixa de funcionar sem ser eliminada.';

  @override
  String get apiKeysScopesHeader => 'O QUE PODE FAZER';

  @override
  String get apiKeysScopesHint =>
      'Uma chave nunca pode gerir contas, grupos, chaves ou definições — o servidor recusa-o a qualquer chave.';

  @override
  String get apiKeysPrintersHeader => 'IMPRESSORAS';

  @override
  String get apiKeysAllPrinters => 'Todas as impressoras';

  @override
  String get apiKeysAllPrintersHint =>
      'Desligado: escolha em que impressoras esta chave pode mexer.';

  @override
  String get apiKeysExpiryHeader => 'EXPIRAÇÃO';

  @override
  String get apiKeysNoExpiry => 'Não expira';

  @override
  String get apiKeysExpiryHint =>
      'Toque para escolher uma data a partir da qual a chave deixa de funcionar.';

  @override
  String get apiKeysExpiryClear => 'Sem expiração';

  @override
  String get apiKeysCreatedTitle => 'Chave criada';

  @override
  String get apiKeysCreatedWarning =>
      'Copie-a agora. O servidor guarda apenas um hash — esta é a última vez que pode ser mostrada.';

  @override
  String get apiKeysCopy => 'Copiar';

  @override
  String get apiKeysCopied => 'Chave copiada';

  @override
  String get apiKeysCreatedDone => 'Concluído';

  @override
  String get apiKeyScopeRead => 'Ler estado';

  @override
  String get apiKeyScopeReadHint =>
      'Impressoras, fila, Arquivo, biblioteca, estatísticas — apenas leitura.';

  @override
  String get apiKeyScopeQueue => 'Fila';

  @override
  String get apiKeyScopeControl => 'Controlar impressoras';

  @override
  String get apiKeyScopeControlHint =>
      'Pausar, parar, temperaturas, AMS, tomadas inteligentes.';

  @override
  String get apiKeyScopeLibrary => 'Ficheiros';

  @override
  String get apiKeyScopeInventory => 'Filamentos';

  @override
  String get apiKeyScopeMaintenance => 'Manutenção';

  @override
  String get apiKeyScopeArchives => 'Arquivo';

  @override
  String get apiKeyScopeProjects => 'Projetos';

  @override
  String get apiKeyScopeCloud => 'Bambu Cloud';

  @override
  String get apiKeyScopeCloudHint =>
      'Lê a nuvem em nome da conta que cria a chave. Requer autenticação ativada no servidor.';

  @override
  String get apiKeyScopeEnergy => 'Preço da energia';

  @override
  String get apiKeyScopeEnergyHint =>
      'O único valor das definições que uma chave pode escrever — para uma tarifa dinâmica.';

  @override
  String get apiKeyScopeNotifications => 'Enviar notificações';

  @override
  String get apiKeyScopeNotificationsHint =>
      'Permite que outra aplicação publique uma mensagem nos canais de notificação que aceitam mensagens de aplicações ligadas. O proprietário da chave também precisa de permissão para gerir notificações.';

  @override
  String get printLogTitle => 'Registo de impressões';

  @override
  String get printLogSearchHint => 'Pesquisar execuções';

  @override
  String get printLogEmpty => 'Ainda sem execuções registadas';

  @override
  String get printLogNoMatches => 'Nenhuma execução corresponde aos filtros';

  @override
  String get printLogLoadFailed =>
      'Não foi possível carregar o registo de impressões';

  @override
  String get printLogFilters => 'Filtros';

  @override
  String get printLogFilterPrinter => 'Impressora';

  @override
  String get printLogFilterUser => 'Utilizador';

  @override
  String get printLogFilterStatus => 'Estado';

  @override
  String get printLogFilterDates => 'Intervalo de datas';

  @override
  String get printLogAnyPrinter => 'Qualquer impressora';

  @override
  String get printLogAnyUser => 'Qualquer pessoa';

  @override
  String get printLogAnyStatus => 'Qualquer estado';

  @override
  String get printLogNoUser => 'Sem utilizador';

  @override
  String get printLogOrphan => 'Arquivo eliminado';

  @override
  String printLogShowing(int loaded, int total) {
    return '$loaded de $total';
  }

  @override
  String get printLogLoadMore => 'Carregar mais';

  @override
  String get printLogSort => 'Ordenar por';

  @override
  String get printLogSortDate => 'Data';

  @override
  String get printLogSortName => 'Nome';

  @override
  String get printLogSortPrinter => 'Impressora';

  @override
  String get printLogSortUser => 'Utilizador';

  @override
  String get printLogSortStatus => 'Estado';

  @override
  String get printLogSortDuration => 'Duração';

  @override
  String get printLogSortFilament => 'Filamento usado';

  @override
  String get printLogSortCost => 'Custo';

  @override
  String get printLogSortEnergy => 'Energia';

  @override
  String get printLogSortDirection => 'Direção';

  @override
  String get printLogSortDescending => 'Decrescente';

  @override
  String get printLogSortAscending => 'Crescente';

  @override
  String get printLogStatusCompleted => 'Concluído';

  @override
  String get printLogStatusFailed => 'Falhou';

  @override
  String get printLogStatusStopped => 'Parado';

  @override
  String get printLogStatusCancelled => 'Cancelado';

  @override
  String get printLogStatusSkipped => 'Ignorado';

  @override
  String get printLogStatusAborted => 'Abortado';

  @override
  String printLogEnergy(String value) {
    return '$value kWh';
  }

  @override
  String get printLogClassifyTitle => 'Classificar esta execução';

  @override
  String get printLogDetailStarted => 'Início';

  @override
  String get printLogDetailFinished => 'Fim';

  @override
  String get printLogDetailDuration => 'Duração';

  @override
  String get printLogDetailFilament => 'Filamento';

  @override
  String get printLogDetailCost => 'Custo';

  @override
  String get printLogDetailEnergy => 'Energia';

  @override
  String get printLogFailureCause => 'Causa da falha';

  @override
  String get printLogNoClassification => 'Sem classificação';

  @override
  String get printLogStatusLabel => 'Estado';

  @override
  String get printLogCountsAsFailure =>
      'Contabilizada como falha — esta execução e a sua causa aparecem na análise de falhas.';

  @override
  String get printLogNotCountedAsFailure =>
      'Não contabilizada como falha, por isso a causa fica fora da análise de falhas.';

  @override
  String printLogStatusOneWay(String status) {
    return 'Este servidor não consegue escrever “$status” de volta. Se o alterar, perde-se de vez.';
  }

  @override
  String get printLogSave => 'Guardar';

  @override
  String get printLogSaveFailed => 'Não foi possível guardar a classificação';

  @override
  String get printLogDelete => 'Eliminar execução';

  @override
  String get printLogDeleteTitle => 'Eliminar esta execução?';

  @override
  String get printLogDeleteBody =>
      'Sai do registo, e o filamento, o custo e o tempo dela saem das estatísticas. O Arquivo para o qual aponta permanece.';

  @override
  String get printLogDeleteFailed => 'Não foi possível eliminar a execução';

  @override
  String get printLogClear => 'Limpar registo de impressões';

  @override
  String get printLogClearTitle => 'Limpar todo o registo de impressões?';

  @override
  String printLogClearBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Todas as $count execuções saem',
      one: 'A única execução do registo sai',
    );
    return '$_temp0 — de todos, não só as suas — e o filamento, o custo e o tempo delas saem das estatísticas. O Arquivo e a fila ficam intactos. Isto não pode ser anulado.';
  }

  @override
  String get printLogClearBodyFiltered =>
      'Todas as execuções do registo saem — de todos, não só as suas, e o filtro ativo não o restringe — e o filamento, o custo e o tempo delas saem das estatísticas. O Arquivo e a fila ficam intactos. Isto não pode ser anulado.';

  @override
  String printLogCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count execuções eliminadas',
      one: '$count execução eliminada',
    );
    return '$_temp0';
  }

  @override
  String get printLogClearFailed =>
      'Não foi possível limpar o registo de impressões';

  @override
  String get failureReasonAdhesion => 'Falha de aderência';

  @override
  String get failureReasonSpaghetti => 'Esparguete / impressão solta';

  @override
  String get failureReasonLayerShift => 'Deslocamento de camada';

  @override
  String get failureReasonCloggedNozzle => 'Bico entupido';

  @override
  String get failureReasonFilamentRunout => 'Fim do filamento';

  @override
  String get failureReasonWarping => 'Empenamento';

  @override
  String get failureReasonStringing => 'Fios';

  @override
  String get failureReasonUnderExtrusion => 'Subextrusão';

  @override
  String get failureReasonPowerFailure => 'Falha de energia';

  @override
  String get failureReasonUserCancelled => 'Cancelado pelo utilizador';

  @override
  String get failureReasonOther => 'Outro';

  @override
  String get failureReasonUnknown => 'Desconhecido';

  @override
  String get appSettingsMenu => 'Definições da aplicação';

  @override
  String get appSettingsTitle => 'Definições da aplicação';

  @override
  String get appearanceTitle => 'Aspeto';

  @override
  String get appearanceAccent => 'Cor de destaque';

  @override
  String get appearanceAccentBambuddy => 'Verde Bambuddy';

  @override
  String get appearanceAccentSystem => 'Sistema (Material You)';

  @override
  String get appearanceAccentBlue => 'Azul';

  @override
  String get appearanceAccentPurple => 'Roxo';

  @override
  String get appearanceAccentOrange => 'Laranja';

  @override
  String get appearanceAccentPink => 'Rosa';

  @override
  String get appearanceAccentGraphite => 'Grafite';

  @override
  String get appearanceMode => 'Tema';

  @override
  String get appearanceModeSystem => 'Sistema';

  @override
  String get appearanceModeLight => 'Claro';

  @override
  String get appearanceModeDark => 'Escuro';

  @override
  String get appSettingsPhone => 'Telemóvel';

  @override
  String get appSettingsLabelPrinter => 'Impressora';

  @override
  String get watchSettingsTitle => 'Relógio';

  @override
  String get watchThemeFromFace => 'Tema do mostrador do relógio';

  @override
  String get watchThemeFromFaceDesc =>
      'Wear OS 6 ou posterior. Quando o mostrador não fornece cores, o relógio adota o tema do telemóvel.';

  @override
  String get watchThemeFromPhone => 'Tema do telemóvel';

  @override
  String get watchThemeFromPhoneDesc =>
      'A mesma cor de destaque desta aplicação.';

  @override
  String get appSettingsNotificationsSubtitle =>
      'Que eventos enviam uma notificação e com que limites';

  @override
  String get collapsePrinterCardsTitle => 'Cartões de impressora recolhidos';

  @override
  String get collapsePrinterCardsDesc =>
      'Os cartões abrem a mostrar apenas o nome, o estado e o progresso da impressão. Qualquer cartão pode ser expandido na mesma.';

  @override
  String get printerCardExpand => 'Expandir cartão';

  @override
  String get printerCardCollapse => 'Recolher cartão';

  @override
  String get ordersTitle => 'Pedidos em lote';

  @override
  String get ordersEmpty => 'Nenhum pedido em lote com este estado.';

  @override
  String get ordersFilterActive => 'Ativos';

  @override
  String get ordersFilterCompleted => 'Concluídos';

  @override
  String get ordersFilterCancelled => 'Cancelados';

  @override
  String get ordersFilterAll => 'Todos';

  @override
  String get ordersStatusActive => 'Ativo';

  @override
  String get ordersStatusCompleted => 'Concluído';

  @override
  String get ordersStatusCancelled => 'Cancelado';

  @override
  String get ordersStatusUnknown => 'Estado desconhecido';

  @override
  String get ordersGroupingOnly => 'Apenas agrupamento';

  @override
  String ordersBy(String name) {
    return 'Adicionado por $name';
  }

  @override
  String ordersDue(String date) {
    return 'Prazo: $date';
  }

  @override
  String ordersProgress(int completed, int total) {
    return '$completed de $total concluídas';
  }

  @override
  String ordersPrinting(int count) {
    return '$count a imprimir';
  }

  @override
  String ordersPending(int count) {
    return '$count em espera';
  }

  @override
  String ordersFailed(int count) {
    return '$count falhadas';
  }

  @override
  String ordersOwed(int count) {
    return 'faltam $count';
  }

  @override
  String ordersCostSoFar(String amount) {
    return '$amount até agora';
  }

  @override
  String ordersStrandedNotice(int runs, int owed) {
    return '$runs das $owed execuções em falta não podem ser colocadas na fila: ponha a placa na fila uma vez a partir do ficheiro.';
  }

  @override
  String get ordersStrandedPlate =>
      'Ponha esta placa na fila uma vez a partir do ficheiro';

  @override
  String ordersPlateProgress(int completed, int target) {
    return '$completed de $target';
  }

  @override
  String get ordersWholeFile => 'Ficheiro inteiro';

  @override
  String ordersDispatchRemaining(int count) {
    return 'Pôr restantes na fila ($count)';
  }

  @override
  String get ordersDispatchPlate => 'Pôr restantes na fila';

  @override
  String ordersDispatched(String name) {
    return 'Execuções restantes de $name colocadas na fila';
  }

  @override
  String get ordersCancel => 'Cancelar pedido';

  @override
  String get ordersCancelTitle => 'Cancelar este pedido?';

  @override
  String get ordersCancelBody =>
      'As execuções que ainda aguardam na fila são canceladas, e o pedido deixa de exigir o que ainda não produziu. Uma impressão que já esteja em curso continua.';

  @override
  String get ordersCancelled => 'Pedido cancelado';

  @override
  String get ordersUngroup => 'Desagrupar';

  @override
  String get ordersUngroupTitle => 'Desagrupar este lote?';

  @override
  String get ordersUngroupBody =>
      'Os itens dele permanecem na fila como trabalhos separados.';

  @override
  String get ordersUngroupOrderBody =>
      'Os itens dele permanecem na fila como trabalhos separados. Quando nenhum deles restar, o pedido é eliminado com as metas e o progresso; itens de outros utilizadores que esta conta não pode alterar mantêm-no vivo.';

  @override
  String ordersUngrouped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens desagrupados',
      one: '1 item desagrupado',
      zero: 'Nada para desagrupar',
    );
    return '$_temp0';
  }

  @override
  String ordersErrStranded(String plates) {
    return 'Não resta nenhuma execução em fila ou concluída de $plates de onde copiar as definições. Ponha a placa na fila uma vez a partir do ficheiro e depois coloque o resto na fila a partir daqui.';
  }

  @override
  String get ordersErrCancelled => 'Este pedido está cancelado.';

  @override
  String get ordersErrGone => 'Este pedido já não existe.';

  @override
  String queueInBatch(String name) {
    return 'Lote: $name';
  }

  @override
  String get orderEditTitle => 'Editar pedido';

  @override
  String get orderEditSave => 'Guardar';

  @override
  String get orderEditName => 'Nome';

  @override
  String get orderEditErrName => 'O pedido precisa de um nome.';

  @override
  String get orderEditDue => 'Prazo';

  @override
  String get orderEditDueNone => 'Sem prazo';

  @override
  String get orderEditDueHint =>
      'O servidor pode alterar um prazo, mas não o remover.';

  @override
  String get orderEditProject => 'Projeto';

  @override
  String get orderEditProjectNone => 'Sem projeto';

  @override
  String get orderEditProjectHint =>
      'O servidor pode mover um pedido para outro projeto, mas não o tirar de um.';

  @override
  String get orderEditNotes => 'Notas';

  @override
  String get orderEditTargets => 'Execuções por placa';

  @override
  String get orderEditTargetsHint =>
      'Reduzir uma meta não cancela execuções já colocadas na fila; 0 marca uma placa como desnecessária.';

  @override
  String orderEditPlateDone(int count) {
    return 'Concluídas até agora: $count';
  }

  @override
  String get orderEditSaved => 'Pedido guardado';

  @override
  String get orderEditErrNothingAsked =>
      'Pelo menos uma placa precisa de uma meta acima de 0.';

  @override
  String get orderEditErrProject => 'Esse projeto já não existe.';

  @override
  String get ordersEdit => 'Editar';

  @override
  String get ordersReopen => 'Reabrir pedido';

  @override
  String get ordersReopened => 'Pedido reaberto';

  @override
  String get ordersGroup => 'Agrupar itens da fila';

  @override
  String get ordersGroupName => 'Nome do lote';

  @override
  String get ordersGroupHint =>
      'Escolha pelo menos dois trabalhos em espera que ainda não estejam num lote.';

  @override
  String get ordersGroupEmpty =>
      'Nada para agrupar: menos de dois trabalhos em espera estão fora de um lote.';

  @override
  String get ordersGroupConfirm => 'Agrupar';

  @override
  String ordersGrouped(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trabalhos agrupados como $name',
      one: '1 trabalho agrupado como $name',
    );
    return '$_temp0';
  }

  @override
  String ordersPlateDispatched(String plate, String name) {
    return 'Execuções restantes de $plate ($name) colocadas na fila';
  }

  @override
  String get queueEditCopies => 'Cópias';

  @override
  String get queueEditCopiesHint =>
      'As cópias são colocadas na fila como um lote.';

  @override
  String get queueEditCopiesOrder =>
      'Isto passa a ser um pedido: uma cópia que falhou pode ser colocada de novo na fila a partir de Pedidos em lote.';

  @override
  String get ordersGroupedNone => 'Nenhum trabalho pôde ser agrupado.';

  @override
  String get orderEditTargetLess => 'Menos uma execução';

  @override
  String get orderEditTargetMore => 'Mais uma execução';

  @override
  String get queueEditOrderRefused =>
      'Não foi possível criar o pedido, por isso as cópias foram colocadas na fila como um lote simples.';

  @override
  String get inventoryQuantityLess => 'Menos uma bobina a adicionar';

  @override
  String get inventoryQuantityMore => 'Mais uma bobina a adicionar';

  @override
  String get outcomeGoodPart => 'Peça boa';

  @override
  String get outcomeRejected => 'Rejeitada';

  @override
  String get outcomeAwaiting => 'A aguardar veredicto';

  @override
  String get outcomeNotRecorded => 'Nenhum veredicto registado';

  @override
  String get outcomeSourceDialog => 'Registado na aplicação.';

  @override
  String get outcomeSourceLink => 'Registado com uma ligação de um toque.';

  @override
  String get outcomeSourcePlateClear =>
      'Registado quando a placa foi esvaziada.';

  @override
  String get outcomeSourcePrinterCard =>
      'Registado a partir do cartão da impressora.';

  @override
  String get outcomeSourceApi => 'Registado através da API.';

  @override
  String get outcomeSourceReaction => 'Registado com uma reação no chat.';

  @override
  String get outcomeTitle => 'Como correu a impressão?';

  @override
  String get outcomeGood => 'Boa';

  @override
  String get outcomeReject => 'Rejeitar';

  @override
  String get outcomeLater => 'Perguntar mais tarde';

  @override
  String get outcomeClear => 'Limpar veredicto';

  @override
  String get outcomeRejectReason => 'Motivo da rejeição (opcional)';

  @override
  String get outcomeNoReason => 'Sem motivo';

  @override
  String get outcomeSaveReject => 'Guardar';

  @override
  String get outcomeRejectAndReprint => 'Imprimir de novo';

  @override
  String get outcomeSavedGood => 'Marcada como peça boa';

  @override
  String get outcomeSavedReject => 'Marcada como rejeitada';

  @override
  String get outcomeCleared => 'Veredicto removido';

  @override
  String get outcomeUnsupported =>
      'O servidor não guardou o veredicto. Atualize o servidor para registar os resultados das impressões.';

  @override
  String get queueOptConfirmOutcome => 'Perguntar o resultado';

  @override
  String get queueOptConfirmOutcomeDesc =>
      'Perguntar se a impressão correu bem depois de concluída';

  @override
  String get queueSettingsOutcomeHeader => 'Resultado da impressão';

  @override
  String get queueSettingsOutcomeDefaultTitle =>
      'Perguntar o resultado nas novas impressões';

  @override
  String get queueSettingsOutcomeDefaultDesc =>
      'Os novos trabalhos perguntam pelo resultado por predefinição — no formulário de impressão, onde cada trabalho ainda pode alterá-lo, e onde não há formulário, como ao adicionar vários ficheiros à fila de uma só vez ou numa execução de pipeline.';

  @override
  String get queueSettingsOutcomeExternalTitle =>
      'Perguntar também sobre impressões iniciadas noutro local';

  @override
  String get queueSettingsOutcomeExternalDesc =>
      'Uma impressão iniciada na impressora, no Bambu Studio ou no Bambu Handy que o Bambuddy arquiva também recebe a pergunta de resultado.';

  @override
  String get queueSettingsOutcomePlateClearTitle =>
      'Contar uma impressão sem resposta como boa quando a placa for confirmada como vazia';

  @override
  String get queueSettingsOutcomePlateClearDesc =>
      'Quando alguém confirma que a placa está vazia — ou, com essa confirmação desativada, quando o trabalho seguinte da fila é enviado para esta impressora — uma impressão concluída ainda sem veredicto é registada como peça boa. Uma ligação de notificação aberta depois disso só mostra o que foi registado.';

  @override
  String get notifEvtOutcome => 'Pergunta de resultado';

  @override
  String get notifEvtOutcomeDesc =>
      'Quando uma impressão que pede o resultado é concluída — responda Boa ou Rejeitar na notificação';

  @override
  String get notifEvtBilling => 'Problemas de faturação';

  @override
  String get notifEvtBillingDesc =>
      'Quando o servidor interrompe uma impressão não autorizada ou não consegue cobrar uma concluída';

  @override
  String get notifBillingKillTitle => 'Impressão não autorizada interrompida';

  @override
  String notifBillingKillBody(String printer, String filename) {
    return 'O bloqueio de segurança da faturação interrompeu uma impressão não autorizada em $printer: $filename';
  }

  @override
  String get notifBillingChargeTitle => 'Falha na faturação';

  @override
  String notifBillingChargeBody(String printer, String filename) {
    return 'Falha na faturação de $filename em $printer. A reserva do orçamento foi mantida; verifique os registos do servidor.';
  }

  @override
  String get notifBillingUnknownFile => 'ficheiro desconhecido';

  @override
  String outcomeNotifTitle(String name) {
    return 'Como correu $name?';
  }

  @override
  String get outcomeNotifBody =>
      'Responda aqui, ou toque para ver primeiro a foto do final.';

  @override
  String get queueOptConfirmOutcomeSticky =>
      'Esta impressão já pede o resultado, e todas as reimpressões dela também';

  @override
  String get wallModeTitle => 'Modo parede';

  @override
  String get wallModeExit => 'Sair do modo parede';

  @override
  String get wallKeepAwakeTitle => 'Manter ecrã ligado';

  @override
  String get wallKeepAwakeDesc =>
      'O ecrã fica ligado enquanto o modo parede estiver aberto. Desativado, aplica-se o tempo limite de ecrã do próprio dispositivo.';

  @override
  String get wallPanelFarm => 'Farm';

  @override
  String get wallPanelSettings => 'Definições';

  @override
  String get wallPanelExpand => 'Expandir painel';

  @override
  String get wallPanelCollapse => 'Recolher painel';

  @override
  String get wallErrorsTitle => 'Erros';

  @override
  String get wallNoFaults => 'Nenhum erro ativo';

  @override
  String wallQueueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count na fila',
      one: '1 na fila',
    );
    return '$_temp0';
  }

  @override
  String get wallLivePaused => 'Transmissão em pausa';

  @override
  String get wallLiveCameraTitle => 'Câmara em direto';

  @override
  String get wallLiveCameraDesc =>
      'Desativado, mostra só o estado de cada impressora e não abre nenhuma transmissão da câmara.';

  @override
  String get wallPrintersTitle => 'Impressoras na parede';

  @override
  String get wallAllHidden =>
      'Todas as impressoras estão ocultas desta parede — mostre-as nas definições.';

  @override
  String get controllerTitle => 'Controlador';

  @override
  String get controllerExit => 'Sair do controlador';

  @override
  String get controllerSwitchPrinter => 'Mudar de impressora';

  @override
  String get controllerTabOverview => 'Resumo';

  @override
  String get controllerPrinterGone =>
      'Esta impressora já não está no servidor.';

  @override
  String get controllerLiveBadge => 'EM DIRETO';

  @override
  String get controllerPreviewBadge => 'PRÉ-VISUALIZAÇÃO DO FICHEIRO';

  @override
  String get controllerNoPreview => 'Sem pré-visualização';

  @override
  String get controllerPower => 'Alimentação';

  @override
  String get controllerTabHeat => 'Aquecimento';

  @override
  String get controllerNoChamberHeater => 'Sem aquecedor de câmara';

  @override
  String get controllerMoveLocked =>
      'Os eixos ficam bloqueados enquanto decorre uma impressão';

  @override
  String get controllerTabFilament => 'Filamento';

  @override
  String get controllerTabFiles => 'Ficheiros';

  @override
  String get controllerTabPrints => 'Impressões';

  @override
  String controllerQueueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trabalhos',
      one: '1 trabalho',
      zero: 'Nenhum trabalho',
    );
    return '$_temp0';
  }

  @override
  String get controllerQueueEmpty => 'Nenhum trabalho aguarda esta impressora';

  @override
  String get controllerQueueCrossModel =>
      'Este trabalho tem impressoras alternativas e começa na primeira que estiver livre.';

  @override
  String get controllerQueueNoStart =>
      'A sua conta não pode iniciar este trabalho.';

  @override
  String get controllerArchiveEmpty => 'Ainda nada impresso nesta impressora';

  @override
  String get controllerArchiveLoadingMore =>
      'A carregar impressões mais antigas…';

  @override
  String get controllerFileNotSliced => 'Sem slice';

  @override
  String get controllerFileReasonNotSliced =>
      'Só se podem imprimir ficheiros com slice.';

  @override
  String controllerFileReasonModel(String model) {
    return 'Slice feito para $model. Esta impressora não o aceita.';
  }

  @override
  String get controllerFilesReadOnly => 'Esta pasta é só de leitura.';

  @override
  String get controllerPrintTitle => 'Configurar impressão';

  @override
  String get controllerPrintNow => 'Agora';

  @override
  String get controllerPrintNowAction => 'Imprimir agora';

  @override
  String controllerPrintAutoMatched(String printer) {
    return 'Correspondência automática com $printer';
  }

  @override
  String get controllerPrintManualMapping => 'Mapeamento manual';

  @override
  String get controllerPrintResetMapping => 'Voltar ao automático';

  @override
  String get controllerPrintNotLoaded => 'Não carregado';

  @override
  String controllerPrintUnmapped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filamentos sem slot correspondente',
      one: '1 filamento sem slot correspondente',
    );
    return '$_temp0';
  }

  @override
  String get controllerPrintBusy =>
      'A impressora está ocupada. O trabalho começa quando estiver livre.';

  @override
  String get controllerPrintOffline =>
      'A impressora está offline. O trabalho aguarda até que volte.';

  @override
  String get controllerPrintJob => 'Trabalho';

  @override
  String get controllerPrintOptions => 'Opções';

  @override
  String get controllerPrintMore => 'Mais';

  @override
  String get controllerPrintMoreTitle => 'Mais opções';

  @override
  String controllerPrintCostCenter(String name) {
    return 'Centro de custo: $name';
  }

  @override
  String get controllerPrintNoCostCenter =>
      'Nenhum centro de custo para imprimir';

  @override
  String get controllerPrintCostCentersRefused =>
      'Não é possível ler os centros de custo com este início de sessão';

  @override
  String get controllerPrintChamber => 'Alvo da câmara';

  @override
  String controllerPrintWrongModel(String model, String printer) {
    return 'Slice feito para $model; esta impressora é uma $printer.';
  }

  @override
  String get controllerExtruder => 'Extrusor';

  @override
  String get controllerEditSlot => 'Editar slot';

  @override
  String get controllerTouchToWake => 'Toque para despertar';

  @override
  String get controllerPrintPaused => 'Impressão em pausa';

  @override
  String get controllerTabSettings => 'Definições';

  @override
  String get controllerSaverTitle => 'Proteção de ecrã';

  @override
  String get controllerSaverAfter => 'Começa após';

  @override
  String get controllerSaverNever => 'Nunca';

  @override
  String get controllerSaverNeverTitle => 'Nunca escurecer o ecrã?';

  @override
  String get controllerSaverNeverBody =>
      'Uma imagem que nunca se mexe pode ficar marcada no ecrã, sobretudo em painéis OLED. Desative a proteção só se aceitar esse risco.';

  @override
  String get controllerSaverNeverConfirm => 'Desativar';

  @override
  String get controllerSaverBrightness => 'Brilho';

  @override
  String get controllerSaverBrightnessHint =>
      'Brilho do ecrã enquanto a proteção está ativa';

  @override
  String get controllerWakeOnWarnings => 'Despertar com avisos';

  @override
  String get controllerWakeOnWarningsHint =>
      'As falhas que põem a impressão em pausa despertam sempre o ecrã.';

  @override
  String get controllerSaverPreview => 'Pré-visualizar';

  @override
  String get controllerDisplayTitle => 'Ecrã';

  @override
  String get controllerKeepAwakeHint =>
      'O telemóvel não desliga o ecrã. A proteção continua a funcionar.';

  @override
  String get controllerLiveCameraHint =>
      'Desativado, mostra a pré-visualização do ficheiro.';

  @override
  String get controllerKeepAwake => 'Ecrã sempre ligado';

  @override
  String get controllerSaverNeedsAwake =>
      'Sem isto, a proteção fica desativada.';

  @override
  String get inventorySuppliersTitle => 'Fornecedores';

  @override
  String get inventorySuppliersHint =>
      'Fornecedores são onde o filamento é comprado, não a marca que o fabricou. Atribua-os a uma bobina no formulário dela; um fornecedor ainda atribuído a uma bobina não pode ser eliminado.';

  @override
  String get inventorySuppliersEmpty => 'Ainda sem fornecedores';

  @override
  String get inventorySuppliersLoadFailed =>
      'Não foi possível carregar os fornecedores';

  @override
  String get inventorySupplierAdd => 'Adicionar';

  @override
  String get inventorySupplierNew => 'Novo fornecedor';

  @override
  String get inventorySupplierEdit => 'Editar fornecedor';

  @override
  String get inventorySupplierFieldName => 'Nome';

  @override
  String get inventorySupplierFieldWebsite => 'Site';

  @override
  String get inventorySupplierFieldCustomerNumber => 'O seu número de cliente';

  @override
  String inventorySupplierCustomerNumberValue(String number) {
    return 'Cliente n.º $number';
  }

  @override
  String get inventorySupplierNameSeparator =>
      'O nome não pode conter ponto e vírgula';

  @override
  String get inventorySupplierNameTaken =>
      'Já existe um fornecedor com este nome';

  @override
  String get inventorySupplierSaved => 'Fornecedor guardado';

  @override
  String get inventorySupplierDeleted => 'Fornecedor eliminado';

  @override
  String inventorySupplierDeleteTitle(String name) {
    return 'Eliminar $name?';
  }

  @override
  String get inventorySupplierDeleteBody =>
      'É removido da lista de fornecedores.';

  @override
  String inventorySupplierInUse(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Atribuído a $count bobinas — retire-o dessas bobinas primeiro',
      one: 'Atribuído a 1 bobina — retire-o dessa bobina primeiro',
    );
    return '$_temp0';
  }

  @override
  String get inventorySupplierInUseUnknown =>
      'Ainda atribuído a uma bobina — retire-o de lá primeiro';

  @override
  String get inventorySupplierBoughtHere => 'Comprada aqui';

  @override
  String inventorySupplierArticleValue(String number) {
    return 'Art. n.º $number';
  }

  @override
  String inventorySupplierQuotedPrice(String price) {
    return 'cotado a $price/kg';
  }

  @override
  String get inventorySupplierLinksHint =>
      'Onde este produto pode ser comprado. Marque aquele onde comprou esta bobina.';

  @override
  String get inventoryBulkSupplierLinksHint =>
      'Adicionados a todas as bobinas selecionadas; os fornecedores que uma bobina já tem permanecem. “Comprada aqui” substitui a origem de compra atual.';

  @override
  String get inventorySupplierAssign => 'Adicionar fornecedor';

  @override
  String get inventorySupplierUnassign => 'Retirar desta bobina';

  @override
  String get inventorySupplierFieldArticle => 'N.º do artigo';

  @override
  String get inventorySupplierFieldQuotedPrice => 'Preço cotado/kg';

  @override
  String get inventorySupplierNoneLeft =>
      'Todos os fornecedores já estão nesta bobina';

  @override
  String get statsBySupplier => 'Por fornecedor';

  @override
  String get statsBySupplierHint =>
      'Filamento usado de bobinas compradas a cada fornecedor, e quanto custou. O stock conta as bobinas ativas e ignora o intervalo de datas.';

  @override
  String get statsBySupplierFailed =>
      'Não foi possível carregar os dados por fornecedor';

  @override
  String get statsByMaterialNumber => 'Por número de material';

  @override
  String get statsByMaterialNumberHint =>
      'Filamento usado de bobinas com o mesmo número de material, e quanto custou. O stock conta as bobinas ativas e ignora o intervalo de datas.';

  @override
  String get statsByMaterialNumberFailed =>
      'Não foi possível carregar os dados por número de material';

  @override
  String statsSupplierDetail(String spools, String remaining, String cost) {
    return '$spools · $remaining em stock · custo $cost';
  }

  @override
  String get inventoryDetailSlot => 'Slot';

  @override
  String get inventoryDetailNotLoaded => 'Não carregada';

  @override
  String get inventoryDetailConsumedSinceReset => 'Consumido desde a reposição';

  @override
  String get inventoryLastDried => 'Última secagem';

  @override
  String get inventoryLastDriedNow => 'Agora';

  @override
  String get inventoryLastDriedHelp =>
      'Preenchido após uma secagem no AMS. Defina-o manualmente para uma bobina seca noutro local.';

  @override
  String inventorySupplierArchivedCount(int count) {
    return '$count arquivadas';
  }

  @override
  String get timeJustNow => 'Agora mesmo';

  @override
  String get timeNow => 'Agora';

  @override
  String timeMinutesAgo(int count) {
    return 'há $count min';
  }

  @override
  String timeInMinutes(int count) {
    return 'dentro de $count min';
  }

  @override
  String timeHoursAgo(int count) {
    return 'há $count h';
  }

  @override
  String timeInHours(int count) {
    return 'dentro de $count h';
  }

  @override
  String timeDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'há $count dias',
      one: 'há 1 dia',
    );
    return '$_temp0';
  }

  @override
  String timeInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'dentro de $count dias',
      one: 'dentro de 1 dia',
    );
    return '$_temp0';
  }

  @override
  String get queueHistory => 'Histórico';

  @override
  String queueItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get queueHistoryEmpty =>
      'Ainda sem histórico. As impressões concluídas, canceladas e falhadas aparecerão aqui.';

  @override
  String get queueHistoryShowMore => 'Mostrar mais';

  @override
  String queueHistoryShowing(int shown, int total) {
    return 'A mostrar $shown de $total';
  }

  @override
  String get queueHistorySort => 'Ordenar';

  @override
  String get queueHistorySortDate => 'Por data';

  @override
  String get queueHistorySortName => 'Por nome';

  @override
  String get queueHistorySortPrinter => 'Por impressora';

  @override
  String get queueHistoryNewestFirst => 'Mais recentes primeiro';

  @override
  String get queueHistoryOldestFirst => 'Mais antigos primeiro';

  @override
  String get queueHistoryClear => 'Limpar histórico';

  @override
  String get queueHistoryClearTitle => 'Limpar histórico';

  @override
  String queueHistoryClearMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Remover todos os $count itens do histórico?',
      one: 'Remover 1 item do histórico?',
    );
    return '$_temp0';
  }

  @override
  String queueHistoryCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens do histórico removidos.',
      one: '1 item do histórico removido.',
    );
    return '$_temp0';
  }

  @override
  String queueHistoryKeptForOrders(int kept) {
    return 'Mantidos $kept de que os pedidos em lote ainda precisam.';
  }

  @override
  String get queueHistoryClearFailed => 'Não foi possível limpar o histórico.';

  @override
  String get queueHistoryNoClear =>
      'Não tem permissão para limpar todo o histórico';

  @override
  String get queueHistoryRequeue => 'Voltar a pôr na fila';

  @override
  String get queueHistoryNoRequeue =>
      'Não tem permissão para voltar a pôr itens na fila';

  @override
  String get queueHistoryRemove => 'Remover';

  @override
  String get queueHistoryNoRemove =>
      'Não tem permissão para remover este item da fila';

  @override
  String get queueHistoryRemoveTitle => 'Remover do histórico';

  @override
  String queueHistoryRemoveMessage(String name) {
    return 'Remover “$name” do histórico da fila?';
  }

  @override
  String queueHistoryAddedBy(String name) {
    return 'Adicionado por $name';
  }

  @override
  String get queueHistoryBatch => 'Lote';

  @override
  String get queueHistoryRemoved => 'Item da fila removido';

  @override
  String get queueHistoryKeptForOrder =>
      'Cancelado em vez de removido: é a única execução a partir da qual o pedido em lote pode voltar a pôr esta placa na fila';

  @override
  String get queueBillingUseWeb =>
      'A faturação está ativada neste servidor, por isso todos os trabalhos de impressão precisam de um centro de custo, que esta ação não consegue definir. Abra o trabalho na aplicação para escolher um, ou use o Bambuddy num navegador.';

  @override
  String get financeMenu => 'Finanças';

  @override
  String get financeTitle => 'Finanças';

  @override
  String get financeBalance => 'Saldo da conta pessoal';

  @override
  String get financeMyCostCenters => 'Os meus centros de custo';

  @override
  String get financeNoCostCenters => 'Nenhum centro de custo encontrado.';

  @override
  String financeAccountBalance(String amount) {
    return 'Saldo da conta: $amount';
  }

  @override
  String get financeUnlimited => 'Ilimitado';

  @override
  String get financeBudgetMonthly => 'Orçamento mensal';

  @override
  String get financeBudgetTotal => 'Orçamento total';

  @override
  String get financeBudgetNone => 'Sem orçamento';

  @override
  String get financeRecentTransactions => 'Transações recentes';

  @override
  String get financeType => 'Tipo';

  @override
  String get financeAllTypes => 'Todos os tipos';

  @override
  String get financeCostCenter => 'Centro de custo';

  @override
  String get financeAllCostCenters => 'Todos os centros de custo';

  @override
  String get financeTypePrintCharge => 'Cobrança de impressão';

  @override
  String get financeTypeDeposit => 'Depósito';

  @override
  String get financeTypeWithdraw => 'Levantamento';

  @override
  String get financeTypeAdjustment => 'Ajuste';

  @override
  String get financeNoTransactions => 'Nenhuma transação disponível.';

  @override
  String get financeNoTransactionsForFilter =>
      'Nenhuma transação corresponde aos filtros selecionados.';

  @override
  String financeBalanceAfter(String amount) {
    return 'Saldo depois: $amount';
  }

  @override
  String get financePartialAborted => 'Abortado';

  @override
  String get financePartialFailed => 'Falhou';

  @override
  String get financePartialCancelled => 'Cancelado';

  @override
  String get financeLoadMore => 'Carregar mais';

  @override
  String financeShowing(int shown, int total) {
    return '$shown de $total';
  }

  @override
  String get financeLoadFailed => 'Não foi possível carregar as finanças.';

  @override
  String get financeAddCharge => 'Adicionar cobrança';

  @override
  String get financeButtonNewCenter => 'Novo centro';

  @override
  String get financeButtonWallet => 'Carteira';

  @override
  String get financeButtonManualPrint => 'Impressão manual';

  @override
  String get financeAddManualPrint => 'Adicionar impressão manual';

  @override
  String get financeAddMember => 'Adicionar membro';

  @override
  String get financeAdjustWallet => 'Ajustar carteira';

  @override
  String get financeAdminView => 'Vista do administrador';

  @override
  String get financeAmount => 'Montante';

  @override
  String get financeAmountInvalid => 'O valor tem de ser um número válido';

  @override
  String get financeAmountPositive => 'O valor tem de ser superior a zero';

  @override
  String get financeApplyAdjustment => 'Aplicar ajuste';

  @override
  String get financeBudgetType => 'Tipo de orçamento';

  @override
  String get financeCanPrint => 'Pode imprimir';

  @override
  String financeConfirmDeleteCostCenter(String name) {
    return 'Eliminar o centro de custo “$name”?';
  }

  @override
  String get financeCostCenterCreated => 'Centro de custo criado';

  @override
  String get financeCostCenterDeleted => 'Centro de custo eliminado';

  @override
  String get financeCostCenterName => 'Nome';

  @override
  String get financeCostCenterNameRequired =>
      'O nome do centro de custo é obrigatório';

  @override
  String get financeCostCenterRequired => 'Selecione um centro de custo';

  @override
  String get financeCostCenters => 'Centros de custo';

  @override
  String get financeCostCenterUpdated => 'Centro de custo atualizado';

  @override
  String get financeCreate => 'Criar';

  @override
  String get financeCreateCostCenter => 'Criar centro de custo';

  @override
  String get financeDelete => 'Eliminar';

  @override
  String get financeDeleteBlockedReservations =>
      'Este centro de custo não pode ser eliminado enquanto houver trabalhos na fila a reservar parte do orçamento.';

  @override
  String get financeDeleteBlockedTransactions =>
      'Este centro de custo não pode ser eliminado enquanto houver transações que lhe fazem referência.';

  @override
  String get financeDeleteCostCenter => 'Eliminar centro de custo';

  @override
  String get financeDeleteTransaction => 'Eliminar transação';

  @override
  String get financeDeleteTransactionConfirm =>
      'Eliminar esta transação? Os saldos serão recalculados automaticamente.';

  @override
  String get financeRebuildLedger => 'Reconstruir razão da carteira';

  @override
  String get financeRebuildLedgerConfirm =>
      'Isto reconstrói os saldos correntes da razão da carteira para reparar valores históricos. Execute apenas se souber o que está a fazer.';

  @override
  String get financeRebuildLedgerRun => 'Executar';

  @override
  String get financeLedgerRebuilt => 'Razão da carteira reconstruída';

  @override
  String get financeDepositDone => 'Depósito concluído';

  @override
  String get financeDescription => 'Descrição (opcional)';

  @override
  String get financeEdit => 'Editar';

  @override
  String get financeEditCostCenter => 'Editar centro de custo';

  @override
  String get financeEditTransaction => 'Editar transação';

  @override
  String get financeManageMembers => 'Gerir membros do centro de custo';

  @override
  String get financeManualPrintDone =>
      'Cobrança de impressão manual adicionada e razão recalculada';

  @override
  String get financeMemberCanPrint => 'Membro pode imprimir';

  @override
  String get financeMemberCanPrintHint =>
      'Sem isto, o membro vê o centro de custo, mas não pode lançar impressões nele.';

  @override
  String get financeMemberRemoved => 'Membro removido';

  @override
  String get financeMembers => 'Membros';

  @override
  String get financeMemberSaved => 'Membro guardado';

  @override
  String get financeNoCostCenter => 'Sem centro de custo';

  @override
  String get financeNoEligibleUsers => 'Nenhum utilizador elegível disponível';

  @override
  String get financeNoMembers => 'Nenhum membro atribuído.';

  @override
  String get financePersonalView => 'Vista pessoal';

  @override
  String get financePrivateBudgetOnly =>
      'Um centro de custo pessoal mantém o nome; só o orçamento pode mudar. Defina 0 para o impedir de imprimir.';

  @override
  String get financeRemoveMember => 'Remover membro';

  @override
  String get financeSave => 'Guardar';

  @override
  String get financeNoUser => 'Sem utilizador';

  @override
  String get financeDeletedUser => 'Utilizador eliminado';

  @override
  String get financeShared => 'Partilhado';

  @override
  String get financeTransactionDeleted => 'Transação eliminada';

  @override
  String get financeTransactionEdited =>
      'Transação atualizada e razão recalculada';

  @override
  String get financeTransactions => 'Transações';

  @override
  String get financeUser => 'Utilizador';

  @override
  String get financeUserRequired => 'Selecione um utilizador';

  @override
  String financeUserWithId(int id) {
    return 'Utilizador #$id';
  }

  @override
  String get financeWithdrawDone => 'Levantamento concluído';

  @override
  String get queueBillingCostCentersRefused =>
      'A faturação está ativada neste servidor, por isso todos os trabalhos de impressão precisam de um centro de custo, mas esta conta não consegue listar os centros de custo na aplicação. Coloque na fila, edite e inicie este trabalho no Bambuddy num navegador.';

  @override
  String get queueBillingNoCostCenter =>
      'Nenhum centro de custo ativo está disponível para impressão. Peça a um administrador que conceda acesso à impressão.';

  @override
  String get queueCostCenterTitle => 'Centro de custo';

  @override
  String queueCostCenterPersonal(String name) {
    return '$name (pessoal)';
  }

  @override
  String get queueCostCenterUnlimited =>
      'Ilimitado — nenhum limite de orçamento definido.';

  @override
  String get queueCostCenterLoadFailed =>
      'Não foi possível carregar os centros de custo.';

  @override
  String queueEstimatedCost(String amount) {
    return 'Custo estimado: $amount';
  }

  @override
  String get queueCostNotAvailable => 'N/D';

  @override
  String queueEstimatedCostForCopies(String amount) {
    return 'total: $amount';
  }

  @override
  String get queueInsufficientBudget =>
      'Orçamento excedido neste centro de custo.';

  @override
  String get queueBillingEstimateRequired =>
      'O servidor não conseguiu calcular o custo deste trabalho porque o ficheiro não indica o consumo de filamento, e um centro de custo exige-o.';

  @override
  String get queueBillingCostCenterInactive =>
      'Esse centro de custo já não está ativo. Escolha outro.';

  @override
  String get queueBillingCostCenterNoAccess =>
      'Não é permitido imprimir com esse centro de custo. Escolha outro.';

  @override
  String get queueBillingBudgetExceeded =>
      'Este trabalho custa mais do que o orçamento restante nesse centro de custo.';

  @override
  String get labelPrinterTitle => 'Impressora de etiquetas';

  @override
  String get labelPrinterIntro =>
      'Um servidor de impressão separado para impressoras de etiquetas Brother QL. As etiquetas das bobinas seguem diretamente para ele, em vez de passarem pela janela de impressão do sistema.';

  @override
  String get labelPrinterNotSet => 'Nenhuma impressora de etiquetas escolhida';

  @override
  String labelPrinterReady(String model, String label) {
    return '$model · etiquetas $label';
  }

  @override
  String get labelPrinterPrinterOff =>
      'O servidor responde, mas a impressora não está ligada';

  @override
  String get labelPrinterOffline => 'Sem resposta';

  @override
  String labelPrinterWrongStock(String label) {
    return 'Carregada com etiquetas $label; as etiquetas de bobina precisam de 62 × 29 mm';
  }

  @override
  String get labelPrinterSearch => 'Pesquisar na rede';

  @override
  String get labelPrinterSearching => 'A pesquisar…';

  @override
  String get labelPrinterNoneFound =>
      'Nada encontrado. Verifique se o telemóvel está na mesma rede Wi-Fi ou introduza o endereço abaixo.';

  @override
  String get labelPrinterDiscoveryFailed =>
      'A pesquisa na rede não está disponível neste dispositivo';

  @override
  String get labelPrinterAddress => 'Endereço do servidor';

  @override
  String get labelPrinterSave => 'Guardar';

  @override
  String get labelPrinterRemove => 'Remover';

  @override
  String get labelPrinterNotAServer =>
      'Nada neste endereço responde como servidor de impressão de etiquetas';

  @override
  String get labelPrinterVlanNote =>
      'A descoberta não atravessa VLANs nem uma rede Wi-Fi de convidados; introduza o endereço manualmente nesses casos.';

  @override
  String get labelPrinterPrintOn => 'Imprimir na impressora de etiquetas';

  @override
  String get labelPrinterSent => 'Enviado para a impressora de etiquetas';

  @override
  String get labelPrinterFailed =>
      'A impressora de etiquetas não aceitou o trabalho';

  @override
  String get labelPrinterUnreachable =>
      'A impressora de etiquetas não responde';

  @override
  String labelPrinterRefused(String detail) {
    return 'A impressora de etiquetas recusou o trabalho: $detail';
  }

  @override
  String get labelPrinterSetUp => 'Configurar uma impressora de etiquetas';

  @override
  String get labelPrinterSetUpHint =>
      'Imprima estas etiquetas num servidor de impressão Brother QL na sua rede';

  @override
  String get labelOptionsTitle => 'Opções de impressão';

  @override
  String get labelFieldsTitle => 'Imprimir na etiqueta';

  @override
  String get labelFieldsReset => 'Repor predefinição';

  @override
  String get labelFieldBrand => 'Marca';

  @override
  String get labelFieldMaterial => 'Material e subtipo';

  @override
  String get labelFieldHex => 'Código da cor';

  @override
  String get labelFieldName => 'Nome da cor ou do filamento';

  @override
  String get labelFieldLocation => 'Localização de armazenamento';

  @override
  String get labelFieldMaterialNumber => 'Número do material';

  @override
  String get labelFieldTemps => 'Temperatura do bico';

  @override
  String get labelFieldWeight => 'Peso líquido';

  @override
  String get labelFieldNote => 'Nota';

  @override
  String get labelFieldAdded => 'Data de adição';

  @override
  String get labelFieldQr => 'Código QR';

  @override
  String get labelFieldSpoolId => 'ID da bobina';

  @override
  String get labelFormatTitle => 'Saída';

  @override
  String get labelFormatPngHint =>
      'Corresponda à resolução da sua impressora. Várias etiquetas vêm num ZIP.';

  @override
  String get labelDpiTitle => 'Resolução';

  @override
  String get labelSendToTitle => 'Enviar para';

  @override
  String get labelSendSystem => 'Janela de impressão';

  @override
  String get labelSendShare => 'Partilhar';

  @override
  String get labelSendSave => 'Guardar em ficheiro';

  @override
  String get labelSendPrinter => 'Impressora de etiquetas';

  @override
  String get labelPrinterCopies => 'Cópias';

  @override
  String get labelPrinterCutAtEnd => 'Cortar após a última etiqueta';

  @override
  String get labelPrinterCutEvery => 'Etiquetas entre cortes';

  @override
  String get labelPrinterCutEveryHint =>
      '0 significa sem corte entre as etiquetas.';

  @override
  String get labelCutEveryLess => 'Uma etiqueta a menos entre cortes';

  @override
  String get labelCutEveryMore => 'Uma etiqueta a mais entre cortes';

  @override
  String get labelSaved => 'Etiquetas guardadas';

  @override
  String get printerLocationsMenu => 'Localizações das impressoras';

  @override
  String printerLocationsSubtitle(int grouped, int ungrouped) {
    return 'Numa localização: $grouped, sem localização: $ungrouped';
  }

  @override
  String get printerLocationsSearch => 'Pesquisar localizações';

  @override
  String get printerLocationsHideEmpty => 'Ocultar vazias';

  @override
  String get printerLocationsSortNameAsc => 'Nome A→Z';

  @override
  String get printerLocationsSortNameDesc => 'Nome Z→A';

  @override
  String get printerLocationsSortCountAsc => 'Menos impressoras';

  @override
  String get printerLocationsSortCountDesc => 'Mais impressoras';

  @override
  String get printerLocationsSort => 'Ordenar';

  @override
  String get printerLocationsSelect => 'Selecionar';

  @override
  String get printerLocationsDone => 'Concluir';

  @override
  String get printerLocationsNew => 'Nova localização';

  @override
  String get printerLocationsCreateTitle => 'Criar localização';

  @override
  String get printerLocationsEditTitle => 'Editar localização';

  @override
  String get printerLocationsCreate => 'Criar';

  @override
  String get printerLocationsSave => 'Guardar';

  @override
  String get printerLocationsFieldName => 'Nome da localização';

  @override
  String get printerLocationsFieldIcon => 'Ícone';

  @override
  String get printerLocationsFieldColor => 'Cor';

  @override
  String get printerLocationsNoColor => 'Sem cor';

  @override
  String get printerLocationsEmpty =>
      'Ainda não há localizações de impressoras';

  @override
  String get printerLocationsNoResults =>
      'Nenhuma localização corresponde à pesquisa';

  @override
  String printerLocationsPrinterCount(int count) {
    return 'Impressoras: $count';
  }

  @override
  String get printerLocationsNoPrinters =>
      'Nenhuma impressora nesta localização';

  @override
  String get printerLocationsSelectPrinter => 'Selecionar impressora';

  @override
  String get printerLocationsMove => 'Mover para outra localização';

  @override
  String get printerLocationsMoveButton => 'Mover';

  @override
  String get printerLocationsRemoveFromLocation => 'Remover da localização';

  @override
  String printerLocationsUngrouped(int count) {
    return 'Impressoras sem localização: $count';
  }

  @override
  String get printerLocationsSelectAll => 'Selecionar tudo';

  @override
  String get printerLocationsDeselectAll => 'Desmarcar tudo';

  @override
  String printerLocationsSelected(int count) {
    return 'Selecionados: $count';
  }

  @override
  String get printerLocationsDeleteSelected => 'Eliminar selecionados';

  @override
  String get printerLocationsMoveTitle => 'Mover impressora';

  @override
  String printerLocationsMoveTitleMany(int count) {
    return 'Mover impressoras ($count)';
  }

  @override
  String get printerLocationsTargetHint => 'Selecione uma localização';

  @override
  String get printerLocationsNoLocation => 'Sem localização';

  @override
  String get printerLocationsDeleteTitle => 'Eliminar localização';

  @override
  String printerLocationsDeleteTitleMany(int count) {
    return 'Eliminar localizações ($count)';
  }

  @override
  String printerLocationsDeleteMessage(String names, int count) {
    return 'Eliminar $names? Impressoras que ficarão sem localização: $count.';
  }

  @override
  String get printerLocationsCreated => 'Localização criada';

  @override
  String get printerLocationsSaved => 'Localização guardada';

  @override
  String printerLocationsDeleted(int count) {
    return 'Localizações eliminadas: $count';
  }

  @override
  String printerLocationsMoved(int count) {
    return 'Impressoras movidas: $count';
  }

  @override
  String get printerLocationsNameTaken =>
      'Já existe uma localização com este nome';

  @override
  String get printerLocationsReadOnly =>
      'Só uma conta de utilizador pode alterar as localizações; uma chave de API só as pode ler.';

  @override
  String get dashboardSortTitle => 'Ordenar por';

  @override
  String get dashboardSortName => 'Nome';

  @override
  String get dashboardSortModel => 'Modelo';

  @override
  String get dashboardSortLocation => 'Localização';

  @override
  String get dashboardSortEta => 'Tempo restante';

  @override
  String get dashboardSortAscending => 'Crescente';

  @override
  String get dashboardSortDescending => 'Decrescente';

  @override
  String get dashboardLocationAll => 'Todas as localizações';

  @override
  String get dashboardGroupUngrouped => 'Sem localização';

  @override
  String get dashboardGroupUnknownModel => 'Modelo desconhecido';

  @override
  String get announcementsTitle => 'Anúncios';

  @override
  String announcementsUnread(int count) {
    return 'Anúncios não lidos: $count';
  }

  @override
  String get announcementsEmpty => 'Nenhum anúncio de momento.';

  @override
  String get linkedAppsTitle => 'Aplicações ligadas';

  @override
  String get linkedAppsEmpty => 'Nenhuma aplicação ligada.';

  @override
  String announcementsEarlier(int count) {
    return 'Anteriores ($count)';
  }

  @override
  String get announcementsNew => 'Novos';

  @override
  String get announcementsReadMore => 'Ler mais';

  @override
  String get announcementsSource =>
      'As entradas do Bambuddy vêm dos seus responsáveis e são obtidas do GitHub.';

  @override
  String get announcementLevelInfo => 'Info';

  @override
  String get announcementLevelImportant => 'Importante';

  @override
  String get announcementLevelCritical => 'Crítico';

  @override
  String get announcementsMarkAllRead => 'Marcar tudo como lido';

  @override
  String archiveRunCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impressões',
      one: '1 impressão',
    );
    return '$_temp0';
  }

  @override
  String archiveLayerCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count camadas',
      one: '1 camada',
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
  String get archivePrintCost => 'Custo da impressão';

  @override
  String archiveSlicedFor(String model) {
    return 'Slice para $model';
  }

  @override
  String archiveTimeDetail(String estimated, String actual) {
    return 'Estimado $estimated, real $actual';
  }

  @override
  String get archiveOpenLink => 'Ligação';

  @override
  String archiveSlot(int slot) {
    return 'slot $slot';
  }

  @override
  String get tourDemoNote =>
      'Dados de demonstração: nada feito aqui chega às suas impressoras.';

  @override
  String get tourSkip => 'Saltar visita';

  @override
  String get tourNext => 'Seguinte';

  @override
  String get tourFinish => 'Concluir';

  @override
  String tourStepCounter(int current, int total) {
    return 'Passo $current de $total';
  }

  @override
  String get tourStepTabs =>
      'A barra na parte inferior reúne as secções principais: Fila, Arquivo, Manutenção e Filamentos. Abra cada uma delas.';

  @override
  String get tourStepDrawer =>
      'Abra o menu. As outras secções estão lá: Gestor de ficheiros, Estatísticas, Projetos, Fontes de modelos e as definições.';

  @override
  String get tourStepEditPrinter =>
      'Toque sem soltar no nome de uma impressora para a editar.';

  @override
  String get tourStepReorder =>
      'Agarre a pega e arraste o trabalho para mudar a ordem de impressão.';

  @override
  String get tourStepSwipe =>
      'Deslize um trabalho para a esquerda para o remover da fila.';

  @override
  String get tourStepSelect =>
      'Toque sem soltar numa impressão para selecionar várias de uma só vez. O Gestor de ficheiros e os Filamentos funcionam da mesma forma.';

  @override
  String get tourStepWall =>
      'O modo mural mostra todas as impressoras num só ecrã, por exemplo num tablet junto a elas. Abre-se a partir deste menu.';

  @override
  String get tourStepStats =>
      'As estatísticas mostram o consumo de filamento, os custos e quantas impressões têm sucesso. Toque em Estatísticas para as abrir.';

  @override
  String get tourStepDone =>
      'É tudo. Todos os gestos estão listados em Definições da aplicação → Dicas, e pode executar esta visita de novo a partir daí.';

  @override
  String get tipsTitle => 'Dicas';

  @override
  String get tipsSubtitle => 'Gestos ocultos e a visita guiada';

  @override
  String get tipsRunTour => 'Iniciar a visita guiada';

  @override
  String get tipsEditPrinterTitle => 'Editar uma impressora';

  @override
  String get tipsEditPrinterBody =>
      'Toque sem soltar no nome da impressora no respetivo cartão.';

  @override
  String get tipsReorderTitle => 'Ordem de impressão';

  @override
  String get tipsReorderBody =>
      'Na Fila, arraste um trabalho pela pega à esquerda.';

  @override
  String get tipsSwipeTitle => 'Remover';

  @override
  String get tipsSwipeBody =>
      'Deslize para a esquerda um trabalho na Fila ou uma impressão no Arquivo.';

  @override
  String get tipsSelectTitle => 'Selecionar vários';

  @override
  String get tipsSelectBody =>
      'Toque sem soltar num item no Arquivo, no Gestor de ficheiros ou nos Filamentos.';

  @override
  String get tipsZoomTitle => 'Ignorar objetos';

  @override
  String get tipsZoomBody =>
      'Aproxime os dedos para ampliar a placa; toque duas vezes para voltar a reduzir.';

  @override
  String get tipsTrimTitle => 'Cortar um timelapse';

  @override
  String get tipsTrimBody =>
      'Arraste as pegas na faixa de fotogramas; toque ou arraste em qualquer outro lugar para mover a posição de reprodução.';

  @override
  String get tipsWallTitle => 'Modo mural';

  @override
  String get tipsWallBody =>
      'No ecrã Impressoras, abra o menu ⋮ e escolha Modo mural.';

  @override
  String get archiveRunsTitle => 'Histórico de impressões';

  @override
  String get archiveRunsEmpty => 'Este ficheiro ainda não foi impresso.';

  @override
  String archiveRunsBeforeLog(String status) {
    return 'Impresso antes de o Bambuddy registar cada impressão: $status.';
  }

  @override
  String get archiveRunsPlateEmpty => 'Ainda não há impressões desta placa.';

  @override
  String get archiveRunsAllPlates => 'Todas as placas';

  @override
  String archiveRunPlate(int plate) {
    return 'Placa $plate';
  }

  @override
  String get archiveRunNoPrinter => 'Impressora removida';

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
    return '$value de $estimate';
  }

  @override
  String get archiveRunStartedEnded => 'Início / fim';

  @override
  String get archiveRunEnergy => 'Energia';

  @override
  String get archiveRunFailureReason => 'Motivo da falha';

  @override
  String get archiveRunStartedBy => 'Iniciada por';

  @override
  String get archiveRunNote => 'Nota sobre esta impressão';

  @override
  String get archiveRunVideo => 'Vídeo timelapse';

  @override
  String archiveRunPhotos(int count) {
    return 'Fotos ($count)';
  }

  @override
  String archiveGoodCount(int count) {
    return 'Boas: $count';
  }

  @override
  String archiveFailedCount(int count) {
    return 'Com falha: $count';
  }

  @override
  String get archiveRunSetOutcome => 'Definir resultado';

  @override
  String get archiveRunChangeOutcome => 'Alterar resultado';

  @override
  String get archiveRunAddNote => 'Adicionar nota';

  @override
  String get archiveRunEditNote => 'Editar nota';

  @override
  String get archiveRunNoteSaved => 'Nota guardada';

  @override
  String get archivePlatesTitle => 'Placas';

  @override
  String archivePlateEstimate(String value) {
    return 'Estimativa $value';
  }

  @override
  String archivePlateLastVsEstimate(String value) {
    return 'Última impressão vs. estimativa: $value';
  }

  @override
  String get archivePrintThisPlate => 'Imprimir esta placa';

  @override
  String get archiveShowPlatePrints => 'Mostrar as impressões dela';

  @override
  String get archiveRunReprint => 'Reimprimir esta impressão';

  @override
  String archiveMergeBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count grupos de duplicados',
      one: '1 grupo de duplicados',
    );
    return '$_temp0';
  }

  @override
  String get archiveMergeButton => 'Fundir';

  @override
  String get archiveMergeDismiss => 'Dispensar';

  @override
  String get archiveMergeMenu => 'Fundir duplicados';

  @override
  String get archiveMergeTitle => 'Fundir duplicados do Arquivo';

  @override
  String get archiveMergeEffectKeep =>
      'O registo mais antigo de cada grupo fica e absorve todas as impressões dos outros, com as respetivas fotografias, vídeos e ficheiros.';

  @override
  String get archiveMergeEffectLinks =>
      'Os outros desaparecem do Arquivo; as ligações antigas abrem aquele em que foram incorporados.';

  @override
  String get archiveMergeEffectMoney =>
      'As cobranças da carteira e as reservas de orçamento ficam onde foram lançadas.';

  @override
  String get archiveMergeNone => 'Nenhum duplicado para fundir.';

  @override
  String archiveMergeMember(String name, String date, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impressões',
      one: '1 impressão',
    );
    return '$name · criado em $date · $_temp0';
  }

  @override
  String get archiveMergeStays => 'Fica';

  @override
  String get archiveMergeWaiting => 'Deixados de fora por agora';

  @override
  String get archiveMergeLeftOut => 'Deixados de fora pela fusão';

  @override
  String get archiveMergeSkipBusy =>
      'Em uso: a imprimir, na fila ou acabado de imprimir. Tente novamente mais tarde.';

  @override
  String get archiveMergeSkipConflicting =>
      'Os registos têm ficheiros de origem ou de design diferentes, ou vídeos. Primeiro deixe só um, manualmente.';

  @override
  String get archiveMergeSkipFailed => 'A fusão falhou.';

  @override
  String get archiveMergeSkipNotAGroup => 'Já não é um grupo de duplicados.';

  @override
  String archiveMergeAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fundir $count grupos',
      one: 'Fundir 1 grupo',
    );
    return '$_temp0';
  }

  @override
  String get archiveMergeConfirmBody =>
      'Isto não pode ser desfeito na aplicação.';

  @override
  String archiveMergeDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count grupos fundidos.',
      one: '1 grupo fundido.',
    );
    return '$_temp0';
  }

  @override
  String archiveMergeDoneSome(int count, int left) {
    return 'Fundidos: $count. Deixados de fora: $left.';
  }

  @override
  String get archiveCalendarView => 'Vista de calendário';

  @override
  String get archiveListView => 'Vista de lista';

  @override
  String get archiveCalendarToday => 'Hoje';

  @override
  String get archiveCalendarPrevious => 'Mês anterior';

  @override
  String get archiveCalendarNext => 'Mês seguinte';

  @override
  String get archiveCalendarPrints => 'Impressões no mês';

  @override
  String get archiveCalendarSuccessful => 'Bem-sucedidas';

  @override
  String get archiveCalendarFailed => 'Com falha';

  @override
  String get archiveCalendarNoPrints => 'Nenhuma impressão neste dia';

  @override
  String get archiveCalendarSelectDay =>
      'Selecione um dia para ver as impressões';

  @override
  String archiveCalendarDay(String date, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impressões',
      one: '1 impressão',
      zero: 'nenhuma impressão',
    );
    return '$date: $_temp0';
  }

  @override
  String get serverSettingsWledSubtitle =>
      'Presets de luz para os estados da impressora';

  @override
  String get wledTitle => 'WLED';

  @override
  String get wledDescription =>
      'As cores e os efeitos são definidos no WLED. O servidor apenas troca para o preset associado ao estado da impressora.';

  @override
  String get wledPrinter => 'Impressora';

  @override
  String get wledEnabled => 'Integração com o WLED';

  @override
  String get wledEnabledDesc =>
      'Alternar presets conforme o estado desta impressora muda';

  @override
  String get wledUrl => 'Endereço do WLED';

  @override
  String get wledUrlRequired =>
      'Necessário enquanto a integração estiver ativada';

  @override
  String get wledLoadPresets => 'Carregar presets';

  @override
  String get wledTestConnection => 'Testar ligação';

  @override
  String wledConnected(String name) {
    return 'Ligado a $name';
  }

  @override
  String wledConnectedVersion(String name, String version) {
    return 'Ligado a $name, versão $version';
  }

  @override
  String get wledUnreachable => 'O WLED não respondeu';

  @override
  String wledPresetsLoaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count presets carregados',
      one: '1 preset carregado',
      zero: 'O WLED não tem presets',
    );
    return '$_temp0';
  }

  @override
  String get wledPresetsOffline =>
      'O WLED está inacessível. Os presets guardados são mantidos.';

  @override
  String get wledMappingHeader => 'Preset por estado';

  @override
  String get wledSegmentHint =>
      'Ao criar um preset no WLED, selecione o segmento dele e ative “Checked segments only”.';

  @override
  String get wledNoPreset => 'Sem preset';

  @override
  String wledPresetSaved(int id) {
    return 'Preset $id guardado';
  }

  @override
  String wledPresetOption(String name, int id) {
    return '$name ($id)';
  }

  @override
  String wledTestPreset(String state) {
    return 'Testar preset para $state';
  }

  @override
  String get wledPresetTested => 'Preset ativado';

  @override
  String get wledPresetTestFailed => 'O WLED não trocou o preset';

  @override
  String get wledFinishedTimeout => 'Voltar a Inativa após (segundos)';

  @override
  String get wledFinishedTimeoutHint =>
      'Segundos após o fim de uma impressão até o preset Inativa assumir. 0 desativa esta opção.';

  @override
  String get wledFinishedTimeoutInvalid => 'Um número inteiro de 0 a 86400';

  @override
  String get wledSave => 'Guardar';

  @override
  String get wledSaved => 'Definições do WLED guardadas';

  @override
  String wledRefused(String reason) {
    return 'Não aceito: $reason';
  }

  @override
  String get wledNoPrinters => 'Nenhuma impressora para configurar';

  @override
  String get wledStateIdle => 'Inativa';

  @override
  String get wledStatePrepare => 'A preparar';

  @override
  String get wledStatePrinting => 'A imprimir';

  @override
  String get wledStatePaused => 'Pausada';

  @override
  String get wledStateFinished => 'Concluída';

  @override
  String get wledStateError => 'Falhou';

  @override
  String get wledStateQueueWaiting => 'A aguardar a limpeza da placa';

  @override
  String get wledStateFilamentProblem => 'Problema de filamento';

  @override
  String get wledStateHmsError => 'Erro HMS';

  @override
  String get wledStateOffline => 'Offline';

  @override
  String get fmMoveBlockedCurrent => 'Já está aqui';

  @override
  String get fmMoveBlockedSelf => 'A pasta que está a ser movida';

  @override
  String get fmMoveBlockedInside => 'Dentro da pasta que está a ser movida';

  @override
  String get fmMoveBlockedExternal => 'Pasta externa';

  @override
  String get fmMoveBlockedNotWritable => 'Não é sua nem partilhada';

  @override
  String get fmMoveBlockedReadOnly => 'Pasta só de leitura';

  @override
  String get fmNotMoved => 'Ficheiro não movido';

  @override
  String fmNotMovedReason(String reason) {
    return 'Ficheiro não movido: $reason';
  }

  @override
  String get aiDetectionSafe => 'Seguro';

  @override
  String get aiDetectionWarning => 'Aviso';

  @override
  String get aiDetectionFailure => 'Falha';

  @override
  String get aiDetectionNotChecking => 'Sem verificação';

  @override
  String get aiDetectionStarting => 'A iniciar';

  @override
  String aiDetectionTipStatus(String status) {
    return 'Deteção de falhas por IA: $status';
  }

  @override
  String aiDetectionTipScore(String status, String score) {
    return 'Deteção de falhas por IA: $status (pontuação $score)';
  }

  @override
  String aiDetectionTipQuality(String status, int quality) {
    return 'Deteção de falhas por IA: $status (qualidade da impressão $quality/10)';
  }

  @override
  String aiDetectionTipError(String reason) {
    return 'A deteção de falhas por IA não está a verificar esta impressão: $reason';
  }

  @override
  String get aiDetectionTipErrorNoReason =>
      'A deteção de falhas por IA não está a verificar esta impressão';

  @override
  String get aiDetectionTipStarting =>
      'Deteção de falhas por IA: a aguardar o primeiro resultado';

  @override
  String get aiDetectionLimitReached => 'limite de uso atingido';

  @override
  String notifLowStockTitle(String percent) {
    return 'Pouco filamento abaixo de $percent%';
  }

  @override
  String get notifLowStockDesc =>
      'Definido no servidor para todos. O limite próprio de uma bobina tem prioridade.';

  @override
  String get notifLowStockEdit => 'Alterar o limite de pouco filamento';

  @override
  String get notifLowStockInputLabel => 'Percentagem do peso da etiqueta';

  @override
  String get notifLowStockInvalid => 'Introduza um número de 0,1 a 99,9.';

  @override
  String get pandaBreath => 'Panda Breath';

  @override
  String get pandaBreathSent => 'Enviado ao Panda Breath';

  @override
  String get pandaBreathOffline => 'Aquecedor offline';

  @override
  String get pandaBreathTurnOn => 'Ligar';

  @override
  String get pandaBreathTurnOff => 'Desligar';

  @override
  String get pandaBreathMode => 'Modo';

  @override
  String get pandaBreathModeOn => 'Sempre ligado';

  @override
  String get pandaBreathModeDrying => 'Secagem';

  @override
  String pandaBreathDryingLeft(int minutes) {
    return 'Secagem, faltam $minutes min';
  }

  @override
  String pandaBreathTarget(int max) {
    return 'Temperatura alvo 0–$max °C';
  }

  @override
  String get queueSettingsDispatchLabel =>
      'Impressora para trabalhos de qualquer modelo';

  @override
  String get queueSettingsDispatchDesc =>
      'Qual a impressora que recebe um trabalho colocado na fila para um modelo inteiro. As ocupadas ou offline são ignoradas.';

  @override
  String get queueSettingsDispatchFewestHours => 'Menos horas de impressão';

  @override
  String get queueSettingsDispatchMostHours => 'Mais horas de impressão';

  @override
  String get queueSettingsDispatchLeastRecentlyUsed => 'Inativa há mais tempo';

  @override
  String get queueSettingsDispatchPriority => 'Prioridade da impressora';

  @override
  String get editPrinterDispatchPriority =>
      'Prioridade para trabalhos de qualquer modelo';

  @override
  String get editPrinterDispatchPriorityHelp =>
      'O menor número vai primeiro, vazio vai por último. Aplica-se quando os trabalhos de qualquer modelo seguem a prioridade da impressora.';

  @override
  String get editPrinterDispatchPriorityInvalid =>
      'Introduza um número inteiro de 0 a 100000';

  @override
  String nozzleSheetTitle(int position) {
    return 'Posição $position';
  }

  @override
  String get nozzleSectionTitle => 'Bico';

  @override
  String get nozzleLabelDiameter => 'Diâmetro';

  @override
  String get nozzleLabelType => 'Tipo';

  @override
  String get nozzleLabelFlow => 'Fluxo';

  @override
  String get nozzleLabelStatus => 'Estado';

  @override
  String get nozzleLabelWear => 'Desgaste';

  @override
  String get nozzleLabelPrintTime => 'Tempo de impressão';

  @override
  String get nozzleLabelMaxTemp => 'Temp. máx.';

  @override
  String get nozzleLabelSerial => 'Número de série';

  @override
  String get nozzleLabelFilament => 'Filamento';

  @override
  String get nozzleMaterialStainless => 'Aço inoxidável';

  @override
  String get nozzleMaterialHardened => 'Aço endurecido';

  @override
  String get nozzleMaterialTungsten => 'Carboneto de tungsténio';

  @override
  String get nozzleStatusDocked => 'No suporte';

  @override
  String get nozzleStatusMounted => 'Na cabeça de impressão';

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
  String get errEdgeAccessRequired =>
      'O servidor está atrás do Cloudflare Access';

  @override
  String get errEdgeAccessRejected =>
      'O Cloudflare Access não aceitou a credencial guardada';

  @override
  String get edgeAccessTitle => 'Cloudflare Access';

  @override
  String get edgeAccessSetUp => 'Configurar';

  @override
  String get edgeAccessServiceToken => 'Token de serviço';

  @override
  String get edgeAccessServiceTokenHint =>
      'Funciona em segundo plano, por isso os alertas e o relógio continuam a funcionar.';

  @override
  String get edgeAccessClientId => 'ID do cliente';

  @override
  String get edgeAccessClientSecret => 'Segredo do cliente';

  @override
  String edgeAccessFor(String host) {
    return 'Para $host';
  }

  @override
  String edgeAccessConfigured(String host) {
    return 'Token de serviço para $host';
  }

  @override
  String get edgeAccessSave => 'Guardar';

  @override
  String get edgeAccessRemove => 'Remover';

  @override
  String get edgeAccessRemoveTitle => 'Remover o Cloudflare Access?';

  @override
  String get edgeAccessRemoveMessage =>
      'A aplicação não consegue aceder a este servidor até que seja configurado de novo.';

  @override
  String get edgeAccessRecommended => 'Recomendado';

  @override
  String get edgeAccessBrowser => 'Início de sessão no navegador';

  @override
  String get edgeAccessBrowserHint =>
      'Expira. É preciso iniciar sessão de novo, manualmente.';

  @override
  String get edgeAccessSignIn => 'Entrar';

  @override
  String get edgeAccessWarnTitle => 'O início de sessão no navegador expira';

  @override
  String get edgeAccessWarnMessage =>
      'Quando a sessão do Cloudflare termina, os alertas, a notificação permanente, os widgets e o relógio deixam de funcionar até um novo início de sessão. Um token de serviço dispensa o início de sessão. Alguns fornecedores, como a Google, recusam o início de sessão num navegador integrado; nesse caso, utilize um token de serviço.';

  @override
  String get edgeAccessWarnConfirm => 'Continuar mesmo assim';

  @override
  String get edgeAccessWarnUseToken => 'Utilizar token de serviço';

  @override
  String get edgeAccessSignInFailed => 'A página não carregou.';

  @override
  String edgeAccessConfiguredBrowser(String host) {
    return 'Início de sessão no navegador para $host';
  }

  @override
  String get notifEdgeSessionTitle => 'Sessão do Cloudflare expirada';

  @override
  String get notifEdgeSessionBody =>
      'Os alertas estão desativados. Inicie sessão de novo para os reativar.';

  @override
  String get notifEvtEdgeSession => 'Cloudflare Access';

  @override
  String get notifEvtEdgeSessionDesc =>
      'Quando o Cloudflare deixa de aceitar o início de sessão ou o token de serviço da aplicação e os alertas param';

  @override
  String get edgeSessionBanner => 'Sessão do Cloudflare expirada';

  @override
  String get notifEdgeTokenTitle => 'O Cloudflare recusou o token de serviço';

  @override
  String get notifEdgeTokenBody =>
      'Os alertas estão desativados. Substitua o token de serviço para os reativar.';

  @override
  String get edgeTokenBanner => 'O Cloudflare recusou o token de serviço';

  @override
  String get amsUnloadAll => 'Descarregar tudo';

  @override
  String get amsUnloadAllTitle => 'Descarregar todos os slots?';

  @override
  String amsUnloadAllMessage(String unit) {
    return 'A impressora descarrega todos os slots carregados do $unit, um após o outro. Quando o pedir, puxe o filamento de volta para fora do $unit manualmente; por isso, fique junto à impressora.';
  }

  @override
  String amsUnloadAllStarted(String unit) {
    return 'A descarregar todos os slots carregados. Quando a impressora pedir, puxe o filamento para fora do $unit manualmente.';
  }

  @override
  String get amsUnloadAllNoneLoaded => 'Nenhum slot tem filamento num hotend';

  @override
  String queueDuplicateAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cópias adicionadas ao fim da fila',
      one: '1 cópia adicionada ao fim da fila',
    );
    return '$_temp0';
  }

  @override
  String queueDuplicateSkipped(int count, int skipped) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cópias adicionadas',
      one: '1 cópia adicionada',
    );
    String _temp1 = intl.Intl.pluralLogic(
      skipped,
      locale: localeName,
      other: '$skipped trabalhos não podem ser duplicados',
      one: '1 trabalho não pode ser duplicado',
    );
    return '$_temp0; $_temp1';
  }

  @override
  String get queueDuplicateNone => 'Nenhum destes pode ser duplicado';

  @override
  String get queueDuplicate => 'Duplicar';

  @override
  String get maintenanceLog => 'Registo de manutenção';

  @override
  String maintenanceLogTitle(String printer) {
    return 'Registo · $printer';
  }

  @override
  String get maintenanceLogEmpty =>
      'Ainda não foi registada nenhuma manutenção para esta impressora';

  @override
  String maintenanceLogLoadMore(int shown, int total) {
    return 'Carregar mais · $shown de $total';
  }

  @override
  String maintenanceLogHours(int hours) {
    return '$hours h';
  }

  @override
  String get maintenanceLogExportPrinter => 'Exportar CSV, esta impressora';

  @override
  String get maintenanceLogExportAll => 'Exportar CSV, todas as impressoras';

  @override
  String get maintenanceLogCleanUpPrinter => 'Limpar, esta impressora…';

  @override
  String get maintenanceLogCleanUpAll => 'Limpar, todas as impressoras…';

  @override
  String maintenanceLogSaved(String name) {
    return 'Registo guardado: $name';
  }

  @override
  String get maintenanceLogCleanUpTitle =>
      'Eliminar entradas antigas do registo?';

  @override
  String maintenanceLogCleanUpMessage(String printer) {
    return 'Elimina permanentemente as entradas de $printer mais antigas do que a idade escolhida. O último dia fica sempre e os contadores das tarefas não são alterados. Exporte o registo antes para guardar uma cópia.';
  }

  @override
  String get maintenanceLogCleanUpMessageAll =>
      'Elimina permanentemente as entradas de todas as impressoras visíveis que sejam mais antigas do que a idade escolhida. O último dia fica sempre e os contadores das tarefas não são alterados. Exporte o registo antes para guardar uma cópia.';

  @override
  String maintenanceLogAge(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days dias',
      one: '$days dia',
    );
    return '$_temp0';
  }

  @override
  String maintenanceLogCleanedUp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entradas eliminadas',
      one: '1 entrada eliminada',
      zero: 'Nenhuma entrada eliminada',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceLogDeleteEntryTitle =>
      'Eliminar esta entrada do registo?';

  @override
  String maintenanceLogDeleteEntryMessage(String task, String date) {
    return '“$task” de $date é removida permanentemente do registo. A última reposição da tarefa mantém-se: eliminar a entrada não a desfaz.';
  }

  @override
  String get maintenanceLogEntryDeleted => 'Entrada do registo eliminada';

  @override
  String get maintenanceLogDelete => 'Eliminar';

  @override
  String get maintenanceLogYear => '1 ano';

  @override
  String get spoolScanTitle => 'Ler uma bobina';

  @override
  String get spoolScanModeCamera => 'Câmara';

  @override
  String get spoolScanModeNfc => 'NFC';

  @override
  String get spoolScanNfcHint =>
      'Encoste a bobina à parte de trás do telemóvel';

  @override
  String get spoolScanNfcHelp =>
      'A etiqueta é lida onde fica a antena NFC, em geral perto da câmara.';

  @override
  String get spoolScanNfcOff => 'O NFC está desligado';

  @override
  String get spoolScanNfcOffHelp =>
      'Ative-o nas definições do sistema para ler etiquetas.';

  @override
  String get spoolScanNfcOpenSettings => 'Abrir definições';

  @override
  String get spoolScanTagUnknown => 'Nenhuma bobina tem esta etiqueta';

  @override
  String spoolScanTagUnknownHelp(String tag) {
    return 'A etiqueta $tag não está ligada a nenhuma bobina em Filamentos. Ligue-a com o SpoolBuddy e tente novamente.';
  }

  @override
  String spoolScanOpening(String name) {
    return 'A abrir $name';
  }

  @override
  String get maintenanceLogPrinter => 'Impressora';

  @override
  String get externalSpoolShort => 'E';

  @override
  String get announcementsSourceMobile => 'Aplicação móvel';

  @override
  String get appUpdateTitle => 'Nova versão da aplicação disponível';

  @override
  String get appUpdateBody => 'Disponível no Google Play.';

  @override
  String get appUpdateDownloading => 'A transferir…';

  @override
  String get appUpdateButton => 'Atualizar';

  @override
  String get appUpdateReady => 'Atualização transferida';

  @override
  String get appUpdateRestart => 'Reiniciar';

  @override
  String get mwBrowse => 'Explorar o MakerWorld';

  @override
  String get mwOrPaste => 'Ou cole uma ligação de modelo';

  @override
  String get mwImportToBambuddy => 'Importar para o Bambuddy';

  @override
  String get mwSelectedOnMakerworld => 'Selecionado no MakerWorld';

  @override
  String get mwNotAModel => 'Abra primeiro a página de um modelo';

  @override
  String get mappingAuto => 'Auto';

  @override
  String get mappingNeedsShort => 'Requer:';

  @override
  String amsLoadAms3pEmpty(int slot) {
    return 'O slot $slot não tem filamento. Coloque uma bobina no slot, defina o filamento e carregue novamente.';
  }

  @override
  String get maintenanceIntervalPrints => 'Número de impressões';

  @override
  String get maintenanceIntervalGrams => 'Filamento (g)';

  @override
  String maintenanceEveryPrints(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'A cada $count impressões',
      one: 'Cada impressão',
    );
    return '$_temp0';
  }

  @override
  String maintenanceEveryWeight(String weight) {
    return 'A cada $weight';
  }

  @override
  String maintenanceDurationPrints(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impressões',
      one: '$count impressão',
    );
    return '$_temp0';
  }

  @override
  String maintenanceDurationDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dias',
      one: '$count dia',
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
      one: '$count mês',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceDueToday => 'Vence hoje';

  @override
  String get maintenanceOverdueNow => 'Atrasada';

  @override
  String maintenanceTimeLeft(String duration) {
    return 'Faltam $duration';
  }

  @override
  String get maintenanceDisabled => 'Desativada';

  @override
  String archivePurgeFavoritesKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count favoritos mantidos',
      one: '1 favorito mantido',
    );
    return '$_temp0';
  }

  @override
  String get inventorySpoolAssignedWaitsPrinter =>
      'Atribuído. O slot será configurado quando a impressora voltar a ficar online.';

  @override
  String get inventorySpoolAssignedWaitsSpool =>
      'Atribuído. O slot será configurado quando a bobina for inserida.';

  @override
  String get queueSettingsRereadSpoolsTitle =>
      'Ler novas bobinas antes de um trabalho';

  @override
  String get queueSettingsRereadSpoolsDesc =>
      'Lê as bobinas do AMS carregadas durante uma impressão. Mantém a impressora parada até 2 minutos.';

  @override
  String get printerCardLayoutTitle => 'Disposição do cartão da impressora';

  @override
  String get printerCardLayoutPreview =>
      'Ecrã das impressoras com uma impressora e um AMS';

  @override
  String get printerCardLayoutStandard => 'Padrão';

  @override
  String get printerCardLayoutStandardDesc =>
      'Controlos com texto. Filamento em Detalhes.';

  @override
  String get printerCardLayoutDense => 'Compacto';

  @override
  String get printerCardLayoutDenseDesc =>
      'Estado no ícone, ferramentas numa linha, filamento sempre visível.';

  @override
  String get ctrlFans => 'Ventoinhas';

  @override
  String get amsViewTitle => 'Vista do filamento AMS';

  @override
  String get amsViewHint =>
      'Como os slots de filamento aparecem em cada cartão de impressora.';

  @override
  String get amsViewList => 'Lista detalhada';

  @override
  String get amsViewListDesc => 'Uma linha por slot com o nome do filamento.';

  @override
  String get amsViewTiles => 'Blocos';

  @override
  String get amsViewTilesDesc => 'Cor, material, nome e quantidade.';

  @override
  String get amsViewShort => 'Blocos curtos';

  @override
  String get amsViewShortDesc => 'Cor, material e quantidade, sem nome.';

  @override
  String get amsQuickLook => 'Lista detalhada do filamento';

  @override
  String get editPrinterPlateClear => 'Confirmar que a placa está vazia';

  @override
  String get editPrinterPlateClearFollowOn => 'Seguir a definição (ativado)';

  @override
  String get editPrinterPlateClearFollowOff =>
      'Seguir a definição (desativado)';

  @override
  String get editPrinterPlateClearOn => 'Ativado';

  @override
  String get editPrinterPlateClearOff => 'Desativado';

  @override
  String get editPrinterPlateClearHelp =>
      'Substitui a definição do servidor para esta impressora. Desativado serve para uma impressora com carregador de placas automático.';

  @override
  String get editPrinterPlateCapacity => 'Capacidade do carregador de placas';

  @override
  String get editPrinterPlateCapacityHelp =>
      'Quantas placas cabem no carregador. Deixe vazio se não houver.';

  @override
  String get editPrinterPlateCapacityInvalid =>
      'Introduza um número inteiro de 1 a 999';

  @override
  String get editPrinterPlateShowCount => 'Mostrar a contagem no cartão';

  @override
  String get editPrinterPlateShowCountHelp =>
      'Um carregador vazio é sempre mostrado.';

  @override
  String get plateRefillAction => 'Reabastecer';

  @override
  String get plateRefillTitle => 'Reabastecer o carregador de placas?';

  @override
  String plateRefillBody(String printer, int capacity) {
    return 'Repõe o contador de $printer em $capacity. Os trabalhos em fila desta impressora são retomados.';
  }

  @override
  String get plateRefilledSnack => 'Carregador de placas reabastecido';

  @override
  String plateChangerLast(int remaining, int capacity) {
    return 'Última placa · $remaining/$capacity';
  }

  @override
  String plateChangerEmpty(int remaining, int capacity) {
    return 'Carregador vazio · $remaining/$capacity';
  }

  @override
  String plateChangerLabel(int remaining, int capacity) {
    return 'Carregador de placas: restam $remaining de $capacity. Toque para reabastecer.';
  }

  @override
  String get queueOptClearsPlate => 'Liberta a própria placa';

  @override
  String get queueClearsPlateSome =>
      'Liberta a própria placa em algumas impressoras';

  @override
  String get queueTodoTab => 'Por fazer';

  @override
  String queueTodoTabLabel(int count) {
    return 'Por fazer: $count';
  }

  @override
  String get queueTodoEmpty => 'Nada a fazer. A fila não espera por ninguém.';

  @override
  String get queueTodoPlateClear => 'Confirme que a placa está livre';

  @override
  String get queueTodoPlateChangerEmpty => 'Carregador de placas vazio';

  @override
  String get queueTodoLoadFilament => 'Carregar filamento';

  @override
  String queueTodoLoadFilamentOn(String printers) {
    return 'Carregar filamento em $printers';
  }

  @override
  String get queueTodoReplaceSpool => 'Substituir bobina';

  @override
  String queueTodoReplaceSpoolOn(String printers) {
    return 'Substituir bobina em $printers';
  }

  @override
  String get queueTodoOr => 'ou';

  @override
  String get queueTodoStartStaged => 'Iniciar o trabalho preparado';

  @override
  String get queueTodoSensor => 'Bloqueado por um sensor';

  @override
  String get queueTodoPowerOnFailed => 'A impressora não ligou';

  @override
  String get queueTodoUnknown => 'Precisa de atenção';

  @override
  String queueTodoJobs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trabalhos',
      one: '1 trabalho',
    );
    return '$_temp0';
  }

  @override
  String get queueTodoNoStock => 'sem stock no inventário';

  @override
  String queueTodoShortPlain(String filament) {
    return 'Não há $filament suficiente';
  }

  @override
  String queueTodoShortIn(String filament, String slots) {
    return 'Não há $filament suficiente em $slots';
  }

  @override
  String queueTodoShortHas(String filament, String slots, int remaining) {
    return 'Não há $filament suficiente: $slots tem $remaining g';
  }

  @override
  String queueTodoShortNeeds(
    String filament,
    String slots,
    int remaining,
    int required,
  ) {
    return 'Não há $filament suficiente: $slots tem $remaining g, o trabalho precisa de $required g';
  }

  @override
  String queuePrinterWrongGcode(String model) {
    return 'incompatível com o G-code de $model';
  }

  @override
  String queuePrinterWrongGcodeNote(String sliced, String model) {
    return 'Slice feito para $sliced, não imprime na $model';
  }

  @override
  String get wearPrinterOtherModel => 'Outro modelo';

  @override
  String get inventoryFieldNozzleMin => 'Bico mín.';

  @override
  String get inventoryFieldNozzleMax => 'Máx.';

  @override
  String get inventoryNozzleFromPreset => 'Da predefinição';

  @override
  String get inventoryNozzleIncomplete =>
      'Indique ambas as temperaturas ou nenhuma';

  @override
  String get inventoryNozzleInvalid =>
      'Graus inteiros 1–500, mín. não acima do máx.';

  @override
  String get sliceNozzle => 'Bico';

  @override
  String get sliceNozzles => 'Bicos';

  @override
  String sliceNozzleAsFitted(String name) {
    return 'Como em $name';
  }

  @override
  String get sliceNozzleFlowUnknown => 'Nenhuma impressora indica o fluxo';

  @override
  String get sliceNozzleFlowSection => 'Fluxo';

  @override
  String get sliceNozzleSideSection => 'Lado por filamento';

  @override
  String get sliceSideLeft => 'Esquerdo';

  @override
  String get sliceSideRight => 'Direito';

  @override
  String get sliceSideAuto => 'Auto';

  @override
  String sliceSideAutoTo(String side) {
    return 'Auto: $side';
  }

  @override
  String sliceNozzleMisfit(String printer, String size, String profile) {
    return '$printer tem aí um bico de $size mm e o perfil é para $profile mm';
  }

  @override
  String sliceNozzleMisfitRow(
    String n,
    String side,
    String size,
    String profile,
  ) {
    return 'Filamento $n, $side: bico $size mm, perfil $profile mm';
  }

  @override
  String get queueLabelField => 'Etiqueta';

  @override
  String get queueLabelPlaceholder => 'p. ex. #7652';

  @override
  String get queueLabelFilterHint => 'Filtrar por etiqueta';

  @override
  String get queueLabelSet => 'Definir como';

  @override
  String get queueLabelRemove => 'Remover';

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
          'Remover do histórico os $count trabalhos que correspondem ao filtro?',
      one: 'Remover do histórico o trabalho que corresponde ao filtro?',
    );
    return '$_temp0';
  }

  @override
  String projectFileDoneOfTarget(int done, int target) {
    return 'Feito $done / $target';
  }

  @override
  String projectFileDoneCount(int count) {
    return 'Feito: $count';
  }

  @override
  String projectFilePrinting(int count) {
    return '$count a imprimir';
  }

  @override
  String projectFileQueued(int count) {
    return '$count na fila';
  }

  @override
  String projectFileFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count falhadas',
      one: '1 falhada',
    );
    return '$_temp0';
  }

  @override
  String projectFileRejected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rejeitadas',
      one: '1 rejeitada',
    );
    return '$_temp0';
  }

  @override
  String projectPlannedSets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count planeados',
      one: '1 planeado',
    );
    return '$_temp0';
  }

  @override
  String get projectFileFilterLabel => 'Estado de impressão';

  @override
  String get projectFileFilterAll => 'Todos';

  @override
  String get projectFileFilterNotStarted => 'Não iniciados';

  @override
  String get projectFileFilterQueued => 'Na fila';

  @override
  String get projectFileFilterPrinting => 'A imprimir';

  @override
  String get projectFileFilterFailed => 'Falhados';

  @override
  String get projectFileFilterDone => 'Concluídos';

  @override
  String get projectFileFilterRemaining => 'Restantes';

  @override
  String projectFileFilterOption(String name, int count) {
    return '$name ($count)';
  }

  @override
  String get projectFileFilterNoMatch =>
      'Nenhum ficheiro corresponde ao filtro.';

  @override
  String get queueVersions => 'Versões';

  @override
  String get queueVersionsNote =>
      'Estas versões foram definidas ao colocar o trabalho na fila. Para as alterar, cancele-o e volte a colocá-lo na fila.';

  @override
  String get fmVersionsDeleteAll => 'Eliminar todas as versões';

  @override
  String fmVersionsDeleteConfirm(int count, String name) {
    return 'Isto elimina todas as $count versões de «$name».';
  }

  @override
  String fmVersionsDeleteElsewhere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count delas estão noutras pastas.',
      one: '$count delas está noutra pasta.',
    );
    return '$_temp0';
  }

  @override
  String fmVersionsUngroupConfirm(int count, String name) {
    return 'As $count versões de «$name» voltam a ser ficheiros separados. Nenhum ficheiro é eliminado.';
  }

  @override
  String get fmVersionsRemove => 'Remover do grupo';

  @override
  String get fmVersionsRemoved => 'Removido do grupo';

  @override
  String get fmVersionsLocked => 'Não tem permissão para alterar este grupo';

  @override
  String get fmVersionsDeleteDenied => 'Não pode eliminar todas as versões';

  @override
  String fmVersionsInFolder(String folder) {
    return 'em $folder';
  }

  @override
  String get fmVersionsInRoot => 'na raiz da biblioteca';

  @override
  String get fmVersionsElsewhere => 'noutra pasta';

  @override
  String get fmVersionsMixed => 'Misto';

  @override
  String get fmVersionsPartialTitle => 'Adicionar como um só trabalho?';

  @override
  String fmVersionsPartialMessage(int selected, int total, String name) {
    return '$selected de $total versões de «$name» estão selecionadas. Adicionar as $total como um só trabalho com impressoras alternativas?';
  }

  @override
  String get fmVersionsAsOneJob => 'Como um só trabalho';

  @override
  String get fmVersionsSelectedOnly => 'Só os selecionados';

  @override
  String get preheatHeating => 'A pré-aquecer';

  @override
  String get preheatSoaking => 'Estabilização térmica';

  @override
  String preheatSoakLeft(String time) {
    return 'faltam $time';
  }

  @override
  String preheatBed(String now, int target) {
    return 'Base $now / $target °C';
  }

  @override
  String preheatChamber(String now, int target) {
    return 'Câmara $now / $target °C';
  }

  @override
  String get preheatStartNow => 'Iniciar agora';

  @override
  String get preheatGone => 'O trabalho já não está a pré-aquecer';

  @override
  String preheatShortChamber(int reached, int target) {
    return 'A câmara chegou a $reached de $target °C, a iniciar mesmo assim';
  }

  @override
  String preheatShortBed(int reached, int target) {
    return 'A base chegou a $reached de $target °C, a iniciar mesmo assim';
  }

  @override
  String preheatNoteChamber(int minutes, int reached, int target) {
    return 'Após $minutes min de pré-aquecimento, a câmara estava a $reached de $target °C. Enviado mesmo assim.';
  }

  @override
  String preheatNoteBed(int minutes, int reached, int target) {
    return 'Após $minutes min de pré-aquecimento, a base estava a $reached de $target °C. Enviado mesmo assim.';
  }

  @override
  String get threedfpDescription =>
      'Procure filamentos pelo código de barras e veja preços de lojas com uma ligação para voltar a encomendar no formulário da bobina. Cada utilizador liga a sua própria conta; uma conta gratuita permite 100 pesquisas por mês.';

  @override
  String get threedfpConnected => 'Ligado';

  @override
  String threedfpConnectedAs(String email) {
    return 'Ligado como $email';
  }

  @override
  String get threedfpConnectedToast => 'Ligado ao 3D Filament Profiles';

  @override
  String threedfpPlan(String plan) {
    return 'Plano: $plan';
  }

  @override
  String get threedfpPlanFree => 'Gratuito';

  @override
  String get threedfpPlanApi => 'Acesso à API';

  @override
  String threedfpQuota(int remaining, int limit) {
    return 'Restam $remaining de $limit pedidos este mês';
  }

  @override
  String get threedfpSyncNeedsApi =>
      'A sincronização de bobinas requer acesso à API no 3D Filament Profiles.';

  @override
  String get threedfpUpgrade => 'Obter acesso à API';

  @override
  String get threedfpDisconnect => 'Desligar';

  @override
  String get threedfpDisconnected => 'Desligado do 3D Filament Profiles';

  @override
  String get threedfpDeviceInstruction =>
      'Abra o 3D Filament Profiles, confirme que mostra este código e aprove. O Bambuddy liga-se logo a seguir.';

  @override
  String get threedfpDeviceOpen => 'Abrir 3D Filament Profiles';

  @override
  String threedfpDeviceWaiting(String time) {
    return 'A aguardar aprovação… (o código expira em $time)';
  }

  @override
  String get threedfpStartFailed =>
      'Não foi possível iniciar a ligação ao 3D Filament Profiles.';

  @override
  String get threedfpDenied =>
      'A ligação foi recusada no 3D Filament Profiles.';

  @override
  String get threedfpExpired =>
      'O código expirou. Toque em Ligar para tentar novamente.';

  @override
  String get threedfpPollFailed =>
      'Perdeu-se o contacto enquanto aguardava a aprovação. Tente novamente.';

  @override
  String get threedfpAccountFailed =>
      'Não foi possível carregar os dados da conta do 3D Filament Profiles.';

  @override
  String get threedfpDisconnectFailed =>
      'Não foi possível desligar do 3D Filament Profiles.';

  @override
  String get threedfpPlaceholder =>
      'Código de barras, ID do filamento ou ligação';

  @override
  String get threedfpLookup => 'Procurar';

  @override
  String get threedfpPick => 'Vários filamentos correspondem. Escolha um:';

  @override
  String get threedfpNoResults => 'Nada encontrado no 3D Filament Profiles.';

  @override
  String get threedfpApplied => 'Preenchido a partir do 3D Filament Profiles';

  @override
  String threedfpLinkedTo(int id) {
    return 'Associado ao filamento #$id do 3D Filament Profiles';
  }

  @override
  String get threedfpViewOn => 'Ver no 3D Filament Profiles';

  @override
  String get threedfpUnlink => 'Remover associação';

  @override
  String get threedfpReorder => 'Encomendar novamente';

  @override
  String get threedfpNoStores => 'Nenhum preço de loja conhecido.';

  @override
  String get threedfpDiscontinued => 'Descontinuado';

  @override
  String get threedfpInStock => 'disponível';

  @override
  String get threedfpOutOfStock => 'esgotado';

  @override
  String get threedfpLinkSaveFailed =>
      'A bobina foi guardada, mas a associação ao 3D Filament Profiles não.';

  @override
  String get threedfpErrorDisconnected =>
      'O 3D Filament Profiles já não aceita a ligação. Ligue novamente nas definições.';

  @override
  String get threedfpErrorNoAccess =>
      'O seu plano do 3D Filament Profiles não inclui isto.';

  @override
  String get threedfpErrorRateLimited =>
      'Atingiu o limite de pedidos do 3D Filament Profiles. Tente mais tarde.';

  @override
  String get threedfpErrorBadQuery =>
      'Introduza um código de barras, um ID de filamento ou uma ligação para um filamento.';

  @override
  String get threedfpErrorFailed =>
      'Não foi possível contactar o 3D Filament Profiles.';

  @override
  String get serverSettingsThreedfpSubtitle =>
      'Pesquisa de filamentos por código de barras e preços';

  @override
  String get threedfpConnect => 'Ligar';

  @override
  String get threedfpConnectHint =>
      'Ligue-o nas definições do servidor para procurar bobinas';

  @override
  String get threedfpFill => 'Preencher a partir de código, ID ou ligação';

  @override
  String get threedfpScan => 'Ler código de barras';

  @override
  String get threedfpScanHint =>
      'Aponte a câmara ao código de barras na caixa ou na bobina';

  @override
  String threedfpShops(int count) {
    return 'Lojas: $count';
  }

  @override
  String get threedfpSearchAnother => 'Procurar outro';

  @override
  String get threedfpTitle => '3D Filament Profiles';

  @override
  String get threedfpLinkReadFailed =>
      'Não foi possível ler a associação desta bobina. Toque para repetir.';

  @override
  String get cameraNoPermission => 'Não tem permissão para ver as câmaras';

  @override
  String get cameraOwnPrintOnly =>
      'Só pode ver a câmara enquanto aqui decorre uma impressão que colocou na fila';

  @override
  String get groupCameraViewOwnHint =>
      'Apenas enquanto a impressora executa uma impressão que o próprio utilizador colocou na fila.';

  @override
  String get queueSettingsInventoryColoursTitle =>
      'Mostrar cores do inventário';

  @override
  String get queueSettingsInventoryColoursDesc =>
      'Ao imprimir em qualquer impressora de um modelo, propõe cores do inventário que nenhuma tem carregadas, com o respetivo stock.';

  @override
  String get queueOverrideGroupLoaded => 'Carregados agora';

  @override
  String get queueOverrideGroupInventory => 'No inventário, não carregados';

  @override
  String get queueOverrideGroupSaved => 'Guardado com este trabalho';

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
  String get queueStockNone => 'esgotado no inventário';

  @override
  String get queueStockNoneWarning =>
      'Já não há deste filamento no inventário.';

  @override
  String get queueStockNoneWaits => 'O trabalho esperará até ser carregado.';

  @override
  String queueStockShortWarning(int required, int remaining) {
    return 'Este trabalho precisa de $required g deste filamento; o inventário tem $remaining g.';
  }

  @override
  String get notifEvtFilamentWait => 'Trabalho à espera de filamento';

  @override
  String get notifEvtFilamentWaitDesc =>
      'Um trabalho na fila precisa de filamento: carregar ou comprar';

  @override
  String get notifFilamentWaitWhen => 'Alerta de filamento';

  @override
  String get notifFilamentWaitAlways => 'Sempre';

  @override
  String get notifFilamentWaitNoStock => 'Esgotado';

  @override
  String get notifFilamentWaitNeedsSetting =>
      'Enviado apenas enquanto «Mostrar cores do inventário» estiver ativado.';

  @override
  String get notifFilamentOutOfStockTitle => 'Filamento esgotado';

  @override
  String notifFilamentWaitLoadBody(
    String jobs,
    String printer,
    String filament,
  ) {
    return '$jobs ($printer): carregue $filament';
  }

  @override
  String notifFilamentWaitNoStockBody(
    String jobs,
    String printer,
    String filament,
  ) {
    return '$jobs ($printer) está à espera de $filament';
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
    return 'O seu grupo não pode usar $filament';
  }

  @override
  String filamentBlockedFile(String filaments) {
    return 'Este ficheiro usa um filamento com o qual o seu grupo não pode imprimir: $filaments';
  }

  @override
  String get mappingStatusBlocked => 'Bloqueado';

  @override
  String get groupFilamentsTitle => 'Acesso aos filamentos';

  @override
  String get groupFilamentsAdmins =>
      'Os administradores podem sempre usar todos os filamentos.';

  @override
  String get groupFilamentsLimit => 'Limitar filamentos';

  @override
  String get groupFilamentsOpen =>
      'Sem limite: os membros podem imprimir com qualquer filamento.';

  @override
  String get groupFilamentsBlockMode => 'Bloquear estes filamentos';

  @override
  String get groupFilamentsAllowMode => 'Permitir apenas estes filamentos';

  @override
  String get groupFilamentsMaterial => 'Tipo de material';

  @override
  String get groupFilamentsId => 'ID do filamento';

  @override
  String get groupFilamentsValue => 'Valor da regra';

  @override
  String get groupFilamentsMaterialExample => 'ex.: PETG';

  @override
  String get groupFilamentsIdExample => 'ex.: GFG03';

  @override
  String get groupFilamentsAddRule => 'Adicionar regra';

  @override
  String groupFilamentsRemoveRule(String value) {
    return 'Remover $value';
  }

  @override
  String get groupFilamentsNoRules => 'Ainda sem regras.';

  @override
  String get groupFilamentsEmptyAllow =>
      'Sem regras, uma lista de permitidos bloqueia todos os filamentos.';

  @override
  String get groupFilamentsHint =>
      'Um tipo de material corresponde pelo nome (PETG não corresponde a PETG-CF); PA-CF, PA12-CF e PAHT-CF contam como um só material, como a impressora os trata. Um ID de filamento é o ID da predefinição do slicer, ex.: GFG03 para Bambu PETG Matte. Um membro pode usar um filamento se algum dos seus grupos limitados o permitir.';

  @override
  String get groupFilamentsSummaryOpen => 'Sem limite';

  @override
  String groupFilamentsSummaryBlock(String values) {
    return 'Bloqueia: $values';
  }

  @override
  String groupFilamentsSummaryAllow(String values) {
    return 'Apenas: $values';
  }

  @override
  String get groupFilamentsDone => 'Concluído';

  @override
  String get nozzleFlowTpuHigh => 'TPU alto fluxo';

  @override
  String get nozzleFlowTpu285 => 'TPU 2,85 mm';

  @override
  String get nozzleFlowE3dHigh => 'E3D alto fluxo';

  @override
  String get serverLabelPrinterSubtitle =>
      'Brother QL na rede do servidor, para todos';

  @override
  String get serverLabelPrinterType => 'Tipo de impressora';

  @override
  String get serverLabelPrinterOff => 'Desativada';

  @override
  String get serverLabelPrinterBrotherQl => 'Brother QL (rede)';

  @override
  String get serverLabelPrinterAddress => 'Endereço';

  @override
  String get serverLabelPrinterModel => 'Modelo da impressora';

  @override
  String get serverLabelPrinterTape => 'Fita carregada';

  @override
  String get serverLabelPrinterTest => 'Impressão de teste';

  @override
  String get serverLabelPrinterTestSent => 'Etiqueta de teste enviada.';

  @override
  String serverLabelPrinterTestAnswered(int width, String media) {
    return 'Etiqueta de teste enviada. A impressora respondeu: fita $media de $width mm';
  }

  @override
  String serverLabelPrinterTestErrors(String errors) {
    return 'A impressora comunica: $errors';
  }

  @override
  String get serverLabelPrinterSaved => 'Impressora de etiquetas guardada';

  @override
  String get labelRollTemplate => 'Rolo (fita da impressora de etiquetas)';

  @override
  String get labelRollTemplateHint =>
      'Fita contínua cortada no comprimento escolhido.';

  @override
  String get labelRollMedia => 'Tamanho do suporte';

  @override
  String get labelRollLength => 'Comprimento (mm)';

  @override
  String labelRollLengthInvalid(int min, int max) {
    return 'Introduza um comprimento de $min a $max mm.';
  }

  @override
  String get labelSendServerPrinter => 'Impressora do servidor';

  @override
  String get labelServerPrintNote =>
      'Impresso a preto e branco na impressora de etiquetas.';

  @override
  String labelServerPrintWrongTape(String media) {
    return 'A impressora de etiquetas tem fita de $media.';
  }

  @override
  String labelServerPrintTooMany(int max) {
    return 'No máximo $max etiquetas de cada vez. Escolha menos bobinas.';
  }

  @override
  String labelServerPrintTooLong(int total, int max) {
    return '$total mm de fita excedem o limite de $max mm por impressão. Escolha menos etiquetas ou mais curtas.';
  }

  @override
  String labelJobPrinting(int count) {
    return 'A imprimir etiquetas: $count…';
  }

  @override
  String labelJobPrinted(int count) {
    return 'Etiquetas impressas: $count';
  }

  @override
  String labelJobError(String reason) {
    return 'Não foi possível imprimir: $reason';
  }

  @override
  String get labelJobFailed => 'As etiquetas não foram impressas.';

  @override
  String get labelJobUnknown =>
      'O servidor já não conhece esta impressão. Verifique se as etiquetas saíram.';

  @override
  String get labelJobTimedOut =>
      'Ainda a imprimir passados 30 minutos. Verifique a impressora de etiquetas.';

  @override
  String get labelJobUnreachable =>
      'O servidor deixou de responder. Verifique se as etiquetas saíram.';

  @override
  String get spoolPrintLabelAfterSave => 'Imprimir etiqueta depois de guardar';

  @override
  String get spoolPrintLabelAfterSaveHint =>
      'Na impressora de etiquetas do servidor';

  @override
  String spoolLabelPrintFailed(String reason) {
    return 'Bobina guardada, mas a etiqueta não foi impressa: $reason';
  }

  @override
  String spoolLabelPrintPartial(int printed, int total, String reason) {
    return 'Bobinas guardadas, mas a impressão parou após $printed de $total etiquetas: $reason';
  }

  @override
  String get projectLabelAction => 'Imprimir etiqueta';

  @override
  String get projectLabelTitle => 'Etiqueta do projeto';

  @override
  String get projectLabelQuantity => 'Quantidade no saco';

  @override
  String get projectLabelQuantityHint => 'Deixe vazio para não imprimir';

  @override
  String projectLabelQuantityInvalid(int max) {
    return 'Introduza um número inteiro de 1 a $max.';
  }

  @override
  String get projectLabelNote => 'Nota';

  @override
  String get projectLabelCopies => 'Número de etiquetas';

  @override
  String get projectLabelPrint => 'Imprimir na impressora do servidor';

  @override
  String get labelServerPrintRollOnly =>
      'A impressora do servidor só aceita o formato Rolo.';

  @override
  String labelServerPrintTooLongFixed(int total, int max) {
    return '$total mm de etiquetas excedem o limite de $max mm por impressão. Escolha menos.';
  }

  @override
  String spoolLabelsPrintFailed(String reason) {
    return 'Bobinas guardadas, mas as etiquetas não foram impressas: $reason';
  }

  @override
  String get newsTitle => 'DoYouHost news';

  @override
  String get newsDesc =>
      'Anúncios sobre a aplicação, obtidos de news.doyouhost.dev. Desativado: a aplicação não contacta esse servidor.';

  @override
  String get newsTurnOff => 'Desativar DoYouHost news';

  @override
  String get newsOffNote => 'DoYouHost news está desativado.';

  @override
  String get newsTurnOn => 'Ativar';

  @override
  String get newsLoadFailed => 'Não foi possível carregar esta publicação';

  @override
  String get newsVideoFailed => 'Não foi possível transferir o vídeo';

  @override
  String newsDownloading(String received, String total) {
    return '$received de $total';
  }

  @override
  String get newsPostGone => 'Esta publicação já não está disponível.';

  @override
  String get usageSectionTitle => 'Estatísticas de utilização';

  @override
  String get usageSwitchTitle => 'Estatísticas de utilização anónimas';

  @override
  String get usageSwitchDesc =>
      'Uma vez por dia: que ecrãs e botões são utilizados. Sem nomes de impressoras, ficheiros ou palavras-passe. Desativado: nada é enviado.';

  @override
  String get usageDetailsTitle => 'O que é enviado';

  @override
  String get usageDetailsSubtitle => 'A lista e um exemplo';

  @override
  String get usagePromptTitle => 'Ajudar a melhorar a aplicação?';

  @override
  String get usagePromptBody =>
      'Uma vez por dia enviamos um registo anónimo dos ecrãs e botões utilizados. Sem nomes de impressoras, ficheiros ou palavras-passe.';

  @override
  String get usagePromptDetails => 'O que é enviado exatamente';

  @override
  String get usagePromptAllow => 'Aceito';

  @override
  String get usagePromptDecline => 'Não, obrigado';

  @override
  String get usageSentHeader => 'Enviado';

  @override
  String get usageSentScreens => 'Ecrãs abertos';

  @override
  String get usageSentScreensEx => 'p. ex. Fila';

  @override
  String get usageSentTaps => 'Botões premidos';

  @override
  String get usageSentTapsEx => 'p. ex. Adicionar à fila';

  @override
  String get usageSentWrites => 'Gravações aceites pelo servidor';

  @override
  String get usageSentWritesEx => 'p. ex. Iniciar impressão';

  @override
  String get usageSentSystem => 'Versão da aplicação e do Android, idioma';

  @override
  String get usageSentNote =>
      'No máximo uma vez por dia, sem contagem nem hora de uso.';

  @override
  String get usageExampleHeader => 'Exemplo: um dia';

  @override
  String get usageNotSentHeader => 'Não enviado';

  @override
  String get usageNotSentNames =>
      'Nomes de impressoras, ficheiros e filamentos';

  @override
  String get usageNotSentSecrets =>
      'Endereço do servidor, palavras-passe e chaves';

  @override
  String get usageNotSentDevice => 'Modelo do telemóvel';

  @override
  String get usageSentServer => 'Versão do servidor bambuddy, só números';

  @override
  String get usageServerNote =>
      'Contado com o Aptabase, software de código aberto, no servidor do próprio programador.';

  @override
  String get addPrinterType => 'Tipo de impressora';

  @override
  String get addPrinterHost => 'Nome do anfitrião ou endereço IP';

  @override
  String get addPrinterPrinterUuid => 'UUID da impressora';

  @override
  String get addPrinterOctoprintUrl => 'URL do OctoPrint';

  @override
  String get addPrinterApiUrl => 'URL da API (opcional)';

  @override
  String get addPrinterApiUrlHelp => 'Só para outra porta ou um proxy inverso.';

  @override
  String get addPrinterTokenOptional => 'Token da API (opcional)';

  @override
  String get addPrinterApiKey => 'Chave da API';

  @override
  String get addPrinterPassword => 'Palavra-passe ou chave da API';

  @override
  String get addPrinterAccessToken => 'Token de acesso';

  @override
  String get addPrinterUsername => 'Nome de utilizador';

  @override
  String get addPrinterUsernameHelp => 'Deixe vazio para usar maker.';

  @override
  String get addPrinterRevealSecret => 'Mostrar chave ou token';

  @override
  String get addPrinterHideSecret => 'Ocultar chave ou token';

  @override
  String get addPrinterConnectionNoteHttp =>
      'O servidor verifica a ligação antes de guardar, por isso um endereço ou uma chave errados são comunicados e nada é criado.';

  @override
  String get addPrinterErrConnectionHttp =>
      'Não foi possível ligar à impressora. Verifique o endereço e a chave ou o token.';

  @override
  String get addPrinterErrOctoprintKey =>
      'O OctoPrint não aceitou a chave da API. Copie uma chave de utilizador ou de aplicação das suas definições.';

  @override
  String addPrinterErrOctoprintPermissions(String permissions) {
    return 'À chave do OctoPrint faltam permissões: $permissions.';
  }

  @override
  String get editPrinterPowerWatts => 'Potência ao imprimir (W)';

  @override
  String get editPrinterPowerWattsHelp =>
      'Consumo médio, para a estimativa de energia. Deixe vazio para nenhum.';

  @override
  String get editPrinterPowerWattsInvalid => 'Introduza um número de 0 a 10000';

  @override
  String get controllerMoveUnsupported =>
      'O firmware desta impressora não aceita comandos de movimento.';

  @override
  String get controllerNoTargetControl =>
      'O firmware desta impressora não aceita aqui uma temperatura alvo.';

  @override
  String get cameraNotSetUp => 'Esta impressora não tem câmara configurada';

  @override
  String get pfmUpload => 'Enviar ficheiro';

  @override
  String get pfmUploading => 'A enviar…';

  @override
  String get pfmUploadUnsupported =>
      'Só é possível enviar ficheiros G-code, BGCode e 3MF para a impressora';

  @override
  String pfmUploaded(String name) {
    return '$name enviado';
  }

  @override
  String get pfmUploadExistsTitle => 'Já está na impressora';

  @override
  String pfmUploadExistsBody(String name) {
    return '$name já está nesta pasta.';
  }

  @override
  String get pfmKeepBoth => 'Manter ambos';

  @override
  String get pfmReplace => 'Substituir';

  @override
  String get pfmKeepBothDesc => 'Guarda o novo ficheiro como cópia numerada.';

  @override
  String get pfmReplaceDesc => 'Substitui o ficheiro na impressora.';

  @override
  String get pfmPrint => 'Imprimir';

  @override
  String get pfmPrintConfirmTitle => 'Iniciar a impressão?';

  @override
  String pfmPrintConfirmBody(String file, String printer) {
    return 'Imprimir $file em $printer agora? Começa assim que confirmar.';
  }

  @override
  String pfmPrintStarted(String file) {
    return 'A imprimir $file';
  }

  @override
  String get demoServerBody => 'Que servidor utiliza?';

  @override
  String get demoBambuddyDesc => 'Impressoras Bambu Lab';

  @override
  String get demoPrintbuddyDesc => 'Também Klipper e OctoPrint';

  @override
  String editPrinterAbrasiveWearCost(String currency) {
    return 'Custo de desgaste abrasivo por hora de impressão ($currency)';
  }

  @override
  String get editPrinterAbrasiveWearCostHelp =>
      'Para filamentos com fibra de carbono ou de vidro (CF, GF): cobrado sobre a sua parte da impressão. Vazio usa a taxa normal.';

  @override
  String queueTimeUpTo(String duration) {
    return 'até $duration';
  }

  @override
  String get queueSortPosition => 'Posição';

  @override
  String get queueSortSchedule => 'Agendamento';

  @override
  String get queueSortPrintTime => 'Tempo de impressão';

  @override
  String get queueSortShortestFirst =>
      '«Trabalho mais curto primeiro» está ativado, por isso o servidor define a ordem.';

  @override
  String get queueTimesTitle => 'Tempo de impressão por modelo de impressora';

  @override
  String get ctrlDryDryerSlots => 'Slots do secador';

  @override
  String get ctrlDrySlotNotLoaded => 'não carregada';

  @override
  String get ctrlDrySlotBypass => 'bypass';

  @override
  String ctrlDryAgoDays(int count) {
    return 'há $count d';
  }

  @override
  String ctrlDryAgoHours(int count) {
    return 'há $count h';
  }

  @override
  String get ctrlDryPlanLoading => 'A carregar as definições recomendadas…';

  @override
  String get ctrlDryPlanFailed =>
      'Não foi possível carregar as definições recomendadas, a mostrar a predefinição do material';

  @override
  String get ctrlDryPlanNoSettings =>
      'Nenhuma bobina no secador tem definições de secagem, a mostrar a predefinição do material';

  @override
  String ctrlDryOverLimit(int count, int temp, String slots) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$temp °C está acima do que os slots $slots suportam',
      one: '$temp °C está acima do que o slot $slots suporta',
    );
    return '$_temp0';
  }

  @override
  String ctrlDryWantsTemp(String spool, int temp) {
    return '$spool precisa de $temp °C e só secará em parte';
  }

  @override
  String ctrlDryWantsTempSlots(String slots, int temp) {
    return 'Os slots $slots precisam de $temp °C e só secarão em parte';
  }

  @override
  String ctrlDryTimeBy(int count, int hours, String slots) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$hours h definidas pelos slots $slots',
      one: '$hours h definidas pelo slot $slots',
    );
    return '$_temp0';
  }

  @override
  String ctrlDryPullOut(int temp, String spools, int safeTemp) {
    return '$temp °C exige puxar para fora da entrada do AMS a ponta do filamento de $spools; enquanto estiver carregado, o secador fica limitado a $safeTemp °C.';
  }

  @override
  String ctrlDryPullOutFirst(int temp) {
    return 'Usar $temp °C, vou retirá-lo';
  }

  @override
  String ctrlDryKeepLoaded(int temp) {
    return 'Usar $temp °C, mantê-lo carregado';
  }

  @override
  String ctrlDryNotFullyDryable(String spool) {
    return 'Este AMS não consegue secar $spool por completo.';
  }

  @override
  String ctrlDryNoSettingsFor(String spool) {
    return 'Sem definições de secagem para $spool, não conta para a temperatura.';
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
  String get ctrlDryStatNow => 'Atual';

  @override
  String ctrlDryLeft(String time) {
    return 'faltam $time';
  }

  @override
  String ctrlDryOfTotal(String time) {
    return 'de $time';
  }

  @override
  String get ctrlDryRestart => 'Reiniciar';

  @override
  String get ctrlDryRestartNotIdle =>
      'O AMS ainda não terminou de parar o último ciclo, por isso o novo não foi iniciado. Tente novamente daqui a pouco.';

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
  String get ctrlDryStopTitle => 'Parar a secagem?';

  @override
  String ctrlDryStopBody(String ams) {
    return 'O $ams para de aquecer agora e o ciclo termina.';
  }

  @override
  String get ctrlDrySlotAssign => 'Abre o slot para atribuir uma bobina';

  @override
  String get ctrlDryDryerSlotsUnknown =>
      'O AMS ainda não indicou quais slots o seu secador aquece';

  @override
  String get ctrlDryRotate => 'Rodar as bobinas durante a secagem';

  @override
  String get ctrlDryRotateUnavailable =>
      'Um slot deste AMS está carregado até ao cabeçote, por isso as bobinas não podem rodar. Recolha primeiro o filamento.';

  @override
  String get externalSlotsTitle => 'Slots externos';

  @override
  String get externalSlotsEdit => 'Nome e ligação dos slots externos';

  @override
  String get externalSlotsIntro =>
      'Dê a cada entrada externa um nome e, se quiser, uma ligação à página do dispositivo que a alimenta (um alimentador, um secador). A ligação abre-se na folha do slot.';

  @override
  String get externalSlotNameLink => 'Nome e ligação';

  @override
  String get externalSlotName => 'Nome';

  @override
  String get externalSlotLink => 'Ligação (opcional)';

  @override
  String get externalSlotLinkInvalid =>
      'Use um endereço que comece por http:// ou https://.';

  @override
  String get externalSlotSave => 'Guardar';

  @override
  String get externalSlotSaveFailed =>
      'Não foi possível guardar. Verifique as ligações e tente novamente.';

  @override
  String get externalSlotSaveError =>
      'Não foi possível guardar. Tente novamente.';

  @override
  String get externalSlotLoadFailed =>
      'Não foi possível carregar os nomes. Tente novamente.';

  @override
  String externalSlotOpen(String name) {
    return 'Abrir $name';
  }

  @override
  String get externalSlotHasLink => 'Tem uma ligação';

  @override
  String sliceMixedHeading(int count) {
    return 'Filamento misturado · $count';
  }

  @override
  String get sliceMixedHint =>
      'Impresso alternando camadas finas dos filamentos acima. Não está carregado num slot.';

  @override
  String sliceMixedSlot(String n) {
    return 'Slot $n';
  }

  @override
  String get sliceMixedTuned => 'Ajustado';

  @override
  String get sliceMixedUnused => 'Não está nesta placa';

  @override
  String sliceMixedTuneTitle(String n) {
    return 'Ajustar o slot $n';
  }

  @override
  String sliceMixedShareOf(String name) {
    return 'Parte de $name';
  }

  @override
  String sliceMixedRemainder(String name, int percent) {
    return '$name: $percent% (o resto)';
  }

  @override
  String sliceMixedGradientStart(String name) {
    return 'Início · $name';
  }

  @override
  String sliceMixedGradientEnd(String name) {
    return 'Fim · $name';
  }

  @override
  String get sliceMixedMinShare => 'Cada filamento mantém pelo menos 1%.';

  @override
  String get sliceMixedBefore => 'Antes';

  @override
  String get sliceMixedAfter => 'Novo';

  @override
  String get sliceMixedReset => 'Repor';

  @override
  String get sliceMixedSave => 'Guardar';

  @override
  String get sliceMixedTune => 'Ajustar';

  @override
  String get sliceMixedSublayerOff =>
      'As misturas em gradiente são impressas como camadas alternadas 50/50 com as subcamadas de cor mista desligadas.';

  @override
  String get sliceMixedTurnOn => 'Ligar';

  @override
  String get sliceMixedVariableLayer =>
      'A subcamada de cor mista está ativa. Usá-la com altura de camada variável pode afetar a qualidade de impressão.';

  @override
  String get sliceMixedOrca =>
      'O OrcaSlicer não consegue fatiar filamentos misturados. Mude o slicer para o Bambu Studio nas definições para fatiar este projeto.';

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
    return 'Definições do filamento: $slot';
  }

  @override
  String sliceFilamentSettingsTitle(String slot) {
    return '$slot: definições';
  }

  @override
  String get sliceFilamentSettingsHint =>
      'Apenas para este fatiamento. Os campos vazios mantêm o valor da predefinição.';

  @override
  String sliceFilamentSettingsUseFile(int count) {
    return 'Usar as definições de filamento do ficheiro ($count)';
  }

  @override
  String get sliceFilamentSettingsUseFileHint =>
      'O que o autor do ficheiro alterou para este filamento, ajustado à impressora para que foi feito. Um valor que escreva tem prioridade.';

  @override
  String sliceFilamentSettingsFileValue(String value) {
    return 'Ficheiro: $value';
  }

  @override
  String sliceFilamentSettingsUseFileValue(
    String setting,
    String value,
    String slot,
  ) {
    return 'Usar $setting do ficheiro ($value) para $slot';
  }

  @override
  String get sliceFilamentSettingsFromPreset => 'Da predefinição';

  @override
  String get sliceFilamentSettingsNotNumber => 'Introduza um número';

  @override
  String get sliceFilamentSettingsNotWhole => 'Introduza um número inteiro';

  @override
  String sliceFilamentSettingsRange(String min, String max) {
    return 'De $min a $max';
  }

  @override
  String sliceFilamentSettingsRangeAbove(String min, String max) {
    return 'Mais de $min, até $max';
  }

  @override
  String get sliceFilamentSettingsReset => 'Repor';

  @override
  String sliceFilamentSettingsResetField(String setting) {
    return 'Repor $setting';
  }

  @override
  String get sliceFilamentSettingsSave => 'Guardar';

  @override
  String get sliceFilamentSettingNozzleTemperature => 'Temperatura do bico';

  @override
  String get sliceFilamentSettingNozzleTemperatureFirstLayer =>
      'Temperatura do bico, primeira camada';

  @override
  String get sliceFilamentSettingFlowRatio => 'Rácio de fluxo';

  @override
  String get sliceFilamentSettingRetractionLength => 'Comprimento de retração';

  @override
  String get sliceFilamentSettingMaxVolumetricSpeed =>
      'Velocidade volumétrica máxima';

  @override
  String get certProblemTitle => 'Problema com o certificado';

  @override
  String get certCauseWrongAddress => 'O certificado é para outro endereço';

  @override
  String get certCauseExpired => 'O certificado expirou';

  @override
  String get certCauseNotYetValid => 'O certificado ainda não está em vigor';

  @override
  String get certCauseIncompleteChain =>
      'O servidor não envia a cadeia de certificados completa';

  @override
  String get certCauseUnknownIssuer => 'Este telemóvel não confia no emissor';

  @override
  String certHintWrongAddress(String name, String host) {
    return 'O servidor enviou um certificado emitido para $name. Ligou-se a $host. Use antes esse nome.';
  }

  @override
  String get certHintWrongAddressNoName =>
      'O certificado foi emitido para um nome diferente daquele a que se ligou. Use o nome do certificado.';

  @override
  String get certHintIncompleteChain =>
      'O servidor só envia o seu próprio certificado. Devia enviar também a cadeia completa: use fullchain.pem em vez de cert.pem.';

  @override
  String get certHintUnknownIssuer =>
      'Se for a sua própria autoridade de certificação, importe o respetivo certificado. Uma autoridade pública também pode falhar quando o servidor omite o certificado intermédio.';

  @override
  String certHintExpired(String date) {
    return 'Expirou em $date. Verifique o servidor e o relógio deste telemóvel.';
  }

  @override
  String certHintNotYetValid(String date) {
    return 'Passa a ser válido em $date. Verifique o relógio deste telemóvel.';
  }

  @override
  String get certHintOther =>
      'Este telemóvel não conseguiu verificar o certificado. Compare-o com o que espera.';

  @override
  String get certSheetSent => 'O que o servidor enviou';

  @override
  String get certIssuedTo => 'Emitido para';

  @override
  String get certIssuedBy => 'Emitido por';

  @override
  String get certValid => 'Validade';

  @override
  String get certFingerprint => 'Impressão digital (SHA-256)';

  @override
  String get certCopyFingerprint => 'Copiar impressão digital';

  @override
  String get certFingerprintCopied => 'Impressão digital copiada';

  @override
  String get certViewNote => 'Ver um certificado não é confiar nele.';

  @override
  String get certUnavailable =>
      'Não foi possível ler o certificado do servidor.';

  @override
  String get certHintClock =>
      'Verifique o servidor e o relógio deste telemóvel.';

  @override
  String get queueSettingsWakeTitle => 'Ligar uma impressora à espera da placa';

  @override
  String get queueSettingsWakeDesc =>
      'Para um trabalho em fila numa só impressora. Desativado: uma impressora desligada continua desligada até a placa ser confirmada. Ativado: liga-se na mesma, por exemplo para verificar a placa na câmara.';

  @override
  String get archiveSettingsTitle => 'Arquivo';

  @override
  String get serverSettingsArchiveSubtitle => 'Timelapses na impressora';

  @override
  String get archiveDeleteTimelapseTitle =>
      'Apagar os timelapses da impressora';

  @override
  String get archiveDeleteTimelapseDesc =>
      'Um timelapse é apagado do armazenamento da impressora quando já está no arquivo e o seu tamanho foi verificado. Desativado mantém os vídeos na impressora.';

  @override
  String get sliceOnePerPlate => 'Um ficheiro por placa';

  @override
  String get sliceOnePerPlateHint =>
      'Cada placa guardada num ficheiro próprio numerado.';

  @override
  String get sliceAllPlatesSeparateHint =>
      'Os filamentos cobrem todos os slots do projeto.';

  @override
  String sliceAllPlatesSeparate(int count) {
    return 'Fatiar $count placas em ficheiros separados';
  }

  @override
  String sliceDoneFiles(int count) {
    return 'Guardado em $count ficheiros';
  }

  @override
  String get queueEditAlsoPrintOn => 'Imprimir também em';

  @override
  String sliceObjectCount(int count) {
    return 'Alterações: $count';
  }

  @override
  String get sliceObjectNoSource =>
      'Nenhuma fonte não fatiada está guardada neste ficheiro. Os controlos de geometria estão indisponíveis.';

  @override
  String sliceObjectFallback(int index) {
    return 'Objeto $index';
  }

  @override
  String get sliceObjectsEmpty =>
      'Nenhum objeto que possa ser girado foi encontrado neste ficheiro.';

  @override
  String sliceObjectRotationAxis(String axis) {
    return 'Rotação em torno do eixo $axis em graus';
  }

  @override
  String sliceObjectRotateMinus(String axis, int degrees) {
    return 'Girar −$degrees graus em torno do eixo $axis';
  }

  @override
  String sliceObjectRotatePlus(String axis, int degrees) {
    return 'Girar +$degrees graus em torno do eixo $axis';
  }

  @override
  String sliceObjectPositionAxis(String axis) {
    return 'Posição $axis (mm)';
  }

  @override
  String get sliceObjectReset => 'Repor objeto';

  @override
  String get sliceObjectResetAll => 'Repor todas as alterações';

  @override
  String get sliceObjectRotate => 'Girar';

  @override
  String get sliceObjectMove => 'Mover';

  @override
  String get sliceObjectDegreesHint =>
      'Os ângulos são somados à orientação guardada no ficheiro e aplicados na ordem X, Y e, por fim, Z.';

  @override
  String get sliceObjectOrientLocked =>
      'A orientação automática controla as rotações na pré-visualização e no fatiamento. As rotações manuais são temporariamente ignoradas.';

  @override
  String get sliceObjectArrangeLocked =>
      'A organização automática controla o posicionamento na pré-visualização e no fatiamento. As movimentações manuais são temporariamente ignoradas.';

  @override
  String get sliceObjects => 'Rodar e mover objetos';

  @override
  String get sliceObjectsDone => 'Concluído';

  @override
  String get sliceModelError => 'Não foi possível carregar o modelo';

  @override
  String sliceModelHttpError(int status) {
    return 'O servidor não entregou o ficheiro do modelo ($status).';
  }

  @override
  String get labelGroupPrinter => 'Impressora de etiquetas';

  @override
  String get labelGroupSheet => 'Folha de autocolantes, impressora comum';

  @override
  String get labelGroupAms => 'Suporte AMS';

  @override
  String get labelMoreOptions => 'Mais opções';

  @override
  String get labelServerPrinterSetUp => 'Configurar a impressora do servidor';

  @override
  String get inventoryLabelsDymo99012 => 'DYMO 99012 / 99013 (89 × 36 mm)';

  @override
  String get inventoryLabelsDymo11352 => 'DYMO 11352 (54 × 25 mm)';

  @override
  String get inventoryLabelsDymoHint =>
      'Uma por página; imprima com o controlador da DYMO.';

  @override
  String get labelSheetPage4x6 => '4 × 6 pol.';

  @override
  String stepLower(String step) {
    return 'Baixar $step';
  }

  @override
  String stepRaise(String step) {
    return 'Subir $step';
  }

  @override
  String stepDecrease(String step) {
    return 'Reduzir $step';
  }

  @override
  String stepIncrease(String step) {
    return 'Aumentar $step';
  }

  @override
  String get dryTempLess => 'Temperatura: baixar 1°C';

  @override
  String get dryTempMore => 'Temperatura: subir 1°C';

  @override
  String get dryTimeLess => 'Tempo: encurtar uma hora';

  @override
  String get dryTimeMore => 'Tempo: prolongar uma hora';

  @override
  String get colorNameTeal => 'Verde-azulado';

  @override
  String get colorWheelHint =>
      'Roda de cores. Também pode escrever a cor como código HEX';

  @override
  String pickerIconName(String icon) {
    String _temp0 = intl.Intl.selectLogic(icon, {
      'droplet': 'Gota',
      'flame': 'Chama',
      'ruler': 'Régua',
      'sparkles': 'Brilhos',
      'square': 'Quadrado',
      'cable': 'Cabo',
      'wrench': 'Chave inglesa',
      'calendar': 'Calendário',
      'timer': 'Temporizador',
      'cog': 'Roda dentada',
      'fan': 'Ventoinha',
      'zap': 'Raio',
      'wind': 'Vento',
      'thermometer': 'Termómetro',
      'layers': 'Camadas',
      'box': 'Caixa',
      'target': 'Alvo',
      'refreshcw': 'Atualizar',
      'settings': 'Definições',
      'filter': 'Filtro',
      'circledot': 'Ponto num círculo',
      'globe': 'Globo',
      'link': 'Ligação',
      'externallink': 'Ligação externa',
      'book': 'Livro',
      'filetext': 'Documento',
      'home': 'Casa',
      'star': 'Estrela',
      'heart': 'Coração',
      'bookmark': 'Marcador',
      'shoppingcart': 'Carrinho de compras',
      'music': 'Nota musical',
      'video': 'Vídeo',
      'image': 'Imagem',
      'camera': 'Câmara',
      'map': 'Mapa',
      'compass': 'Bússola',
      'coffee': 'Café',
      'gift': 'Presente',
      'cloud': 'Nuvem',
      'database': 'Base de dados',
      'folder': 'Pasta',
      'mail': 'Envelope',
      'phone': 'Telefone',
      'user': 'Pessoa',
      'users': 'Pessoas',
      'server': 'Servidor',
      'terminal': 'Terminal',
      'code': 'Código',
      'other': 'Ícone',
    });
    return '$_temp0';
  }

  @override
  String get sliceCopies => 'Cópias da placa';

  @override
  String get sliceCopiesHint =>
      'O slicer coloca-as numa única base. Falha se não couberem.';

  @override
  String get sliceObjectCopiesLocked =>
      'O slicer posiciona as cópias, por isso o movimento manual é ignorado.';

  @override
  String get airPurifier => 'Purificador de ar';

  @override
  String get airPurifierFan => 'Ventoinha';

  @override
  String airPurifierFanRpm(String rpm) {
    return '$rpm rpm';
  }

  @override
  String get airPurifierFilterUsed => 'Filtro usado';

  @override
  String get airPurifierModeMax => 'Máx.';

  @override
  String get airPurifierModeStandard => 'Normal';

  @override
  String get airPurifierModeSilent => 'Silencioso';

  @override
  String get airPurifierModeOff => 'Desligado';

  @override
  String get spoolbuddyTitle => 'SpoolBuddy';

  @override
  String get serverSettingsSpoolbuddySubtitle =>
      'Peso a partir do qual lê as etiquetas';

  @override
  String get scanStartWeight => 'Ler a partir de';

  @override
  String get scanStartWeightDesc =>
      'O que for mais leve é ignorado, p. ex. uma tampa.';

  @override
  String get scanStartWeightFailed => 'Não foi possível guardar o peso';

  @override
  String get scanStartWeightLess => 'Menos peso';

  @override
  String get scanStartWeightMore => 'Mais peso';

  @override
  String get spoolbuddyNone => 'Nenhum SpoolBuddy com esta definição';

  @override
  String get liveviewChamber => 'Câmara';

  @override
  String liveviewNow(String camera) {
    return 'Vista em direto: $camera';
  }

  @override
  String liveviewSwitching(String camera) {
    return 'A mudar para: $camera…';
  }

  @override
  String liveviewSwitched(String camera) {
    return 'Vista em direto: $camera. O Bambu Studio e o Handy também mudaram.';
  }

  @override
  String get liveviewNotConfirmed =>
      'A impressora não confirmou a mudança. Pode estar ocupada.';

  @override
  String liveviewChangedElsewhere(String camera) {
    return 'A vista em direto foi mudada noutro lado: $camera';
  }

  @override
  String get editPrinterDetectionCamera => 'Câmara de deteção de falhas';

  @override
  String get editPrinterDetectionCameraHelp =>
      'A deteção funciona enquanto esta câmara está na vista em direto.';

  @override
  String get editPrinterDetectionAtStart => 'Ligá-la durante as impressões';

  @override
  String get editPrinterDetectionAtStartHelp =>
      'O Bambu Studio e o Handy também mudam.';

  @override
  String get aiDetectionPaused => 'Deteção em pausa';

  @override
  String aiDetectionPausedWhy(String wanted, String live) {
    return 'A deteção de falhas usa a câmara «$wanted», mas em direto está «$live».';
  }

  @override
  String aiDetectionSwitchBack(String camera) {
    return 'Mudar para: $camera';
  }

  @override
  String aiDetectionReadLive(String camera) {
    return 'Detetar com: $camera';
  }

  @override
  String get aiDetectionReadLiveHelp => 'A vista em direto não muda.';

  @override
  String get plateCheckTitle => 'Verificação da placa';

  @override
  String get plateCheckSwitch => 'Verificar antes de imprimir';

  @override
  String get plateCheckSwitchHint =>
      'Se houver algo na placa, o servidor pausa a impressão.';

  @override
  String get plateCheckEmpty => 'A placa parece vazia';

  @override
  String get plateCheckNotEmpty => 'Há algo na placa';

  @override
  String plateCheckDifference(String difference) {
    return 'Diferença: $difference';
  }

  @override
  String plateCheckConfidence(String confidence) {
    return 'Certeza: $confidence';
  }

  @override
  String get plateCheckNow => 'Verificar agora';

  @override
  String get plateCheckRunning => 'A verificar a placa';

  @override
  String get plateCheckEditArea => 'Alterar área';

  @override
  String plateCheckPhotos(int count, int max) {
    return 'Fotos da placa vazia ($count de $max)';
  }

  @override
  String get plateCheckUnnamed => 'Sem nome';

  @override
  String get plateCheckAddPhoto => 'Adicionar foto';

  @override
  String get plateCheckFirstTitle => 'Tire uma foto da placa vazia';

  @override
  String get plateCheckFirstBody =>
      'Tire tudo o que está em cima. O servidor compara a placa com esta foto antes de cada impressão.';

  @override
  String plateCheckNoPhotoFrom(String camera) {
    return 'Ainda não há nenhuma foto desta câmara: $camera';
  }

  @override
  String get plateCheckTakePhoto => 'Tirar foto';

  @override
  String get plateCheckPhotoSaved => 'Foto guardada';

  @override
  String get plateCheckPhotoFailed => 'Não foi possível guardar a foto';

  @override
  String get plateCheckDeleteTitle => 'Eliminar esta foto?';

  @override
  String get plateCheckDeleteBody =>
      'O servidor deixará de comparar a placa com ela.';

  @override
  String get plateCheckArea => 'Área da placa';

  @override
  String get plateCheckAreaHint =>
      'Arraste a moldura ou os cantos para abranger apenas a placa.';

  @override
  String plateCheckAreaLeft(int percent) {
    return 'A partir da esquerda: $percent%';
  }

  @override
  String plateCheckAreaTop(int percent) {
    return 'A partir de cima: $percent%';
  }

  @override
  String plateCheckAreaWidth(int percent) {
    return 'Largura: $percent%';
  }

  @override
  String plateCheckAreaHeight(int percent) {
    return 'Altura: $percent%';
  }

  @override
  String get plateCheckNotRun => 'Não foi possível verificar a placa';

  @override
  String plateCheckFailedBody(String printer, String reason) {
    return '$printer continua a imprimir. Motivo: $reason';
  }

  @override
  String get plateCheckNoFrame => 'a câmara não enviou imagem';

  @override
  String get plateCheckBadFrame => 'não foi possível ler a imagem da câmara';

  @override
  String get plateCheckAnalysisFailed => 'não foi possível analisar a imagem';

  @override
  String get plateCheckNoAnalysis =>
      'o servidor não tem a análise de imagem instalada';

  @override
  String get plateCheckNoPhoto => 'não há foto da placa vazia';

  @override
  String get plateCheckNoCameraPhoto => 'ainda não há foto da câmara em direto';

  @override
  String get plateCheckError => 'um erro inesperado';

  @override
  String get plateCheckListChanged =>
      'A lista de fotos acabou de ser atualizada. Tente novamente.';

  @override
  String widgetUntil(String time) {
    return 'até às $time';
  }

  @override
  String widgetStale(String hours) {
    return 'Dados de há $hours h';
  }

  @override
  String widgetLastState(String state) {
    return 'Último estado: $state. Toque para atualizar.';
  }

  @override
  String get widgetSettingsTitle => 'Widget';

  @override
  String get widgetSettingsAuto => 'A que está a imprimir';

  @override
  String get widgetSettingsPrinter => 'Impressora';

  @override
  String get widgetSettingsSave => 'Guardar';

  @override
  String get inventoryGroupSpools => 'Agrupar bobinas idênticas';

  @override
  String get inventoryStockByColour => 'Existências por cor';
}

/// The translations for Portuguese, as used in Brazil (`pt_BR`).
class AppLocalizationsPtBr extends AppLocalizationsPt {
  AppLocalizationsPtBr() : super('pt_BR');

  @override
  String get printersTitle => 'Impressoras';

  @override
  String get changeServer => 'Alterar servidor';

  @override
  String get sessionExpired => 'Sessão expirada — entre novamente';

  @override
  String get signInRequiredTitle => 'Entre novamente';

  @override
  String get signInRequiredBody =>
      'O servidor rejeitou a senha salva, então o app parou de tentar — tentativas repetidas bloqueiam a conta. Entre novamente e use uma senha nova se ela foi alterada.';

  @override
  String get signInRequiredAction => 'Entrar';

  @override
  String get signInRequiredTwoFactorBody =>
      'Sua conta agora exige um segundo fator, e o app não consegue fornecê-lo em segundo plano — por isso parou de entrar sozinho. Entre novamente e digite o código.';

  @override
  String get signInRequiredMissingBody =>
      'Uma atualização de segurança ou um backup restaurado invalidou a chave que criptografava seu login salvo. Nada mais foi perdido.';

  @override
  String get serverUnreachableStale =>
      'Servidor inacessível — os dados podem estar desatualizados';

  @override
  String get wsReconnecting =>
      'Sem conexão em tempo real — atualizando a cada 5 s';

  @override
  String get connLive => 'Ao vivo';

  @override
  String get connLiveTooltip => 'Atualizações em tempo real via WebSocket';

  @override
  String get connPolling => 'Polling';

  @override
  String get connPollingTooltip =>
      'Sem conexão ao vivo — atualizando a cada 5 s (REST)';

  @override
  String get connectFailed => 'Não foi possível conectar ao servidor';

  @override
  String get filePickerFailed => 'Não foi possível abrir a janela de arquivos';

  @override
  String get retry => 'Tentar novamente';

  @override
  String get back => 'Voltar';

  @override
  String get searchPrinters => 'Buscar impressoras…';

  @override
  String get noPrinters => 'Nenhuma impressora — adicione no servidor';

  @override
  String noSearchResults(String query) {
    return 'Nenhum resultado para “$query”';
  }

  @override
  String get noPrintersMatchFilters =>
      'Nenhuma impressora corresponde aos filtros atuais';

  @override
  String get dashboardFilters => 'Filtros e ordenação';

  @override
  String get filterStatus => 'Status';

  @override
  String get filtersClear => 'Limpar';

  @override
  String get hideOffline => 'Ocultar offline';

  @override
  String get statusAll => 'Todos';

  @override
  String get statusPrinting => 'Imprimindo';

  @override
  String get statusIdle => 'Ociosa';

  @override
  String get statusPaused => 'Pausada';

  @override
  String get statusFinished => 'Concluída';

  @override
  String get statusErrorFilter => 'Erro';

  @override
  String get statusOfflineFilter => 'Offline';

  @override
  String get addPrinterTitle => 'Adicionar impressora';

  @override
  String get addPrinterName => 'Nome';

  @override
  String get addPrinterIp => 'Endereço IP';

  @override
  String get addPrinterSerial => 'Número de série';

  @override
  String get addPrinterAccessCode => 'Código de acesso';

  @override
  String get addPrinterRevealAccessCode => 'Mostrar código de acesso';

  @override
  String get addPrinterHideAccessCode => 'Ocultar código de acesso';

  @override
  String get addPrinterModel => 'Modelo';

  @override
  String get addPrinterModelOptional => 'Opcional';

  @override
  String get addPrinterModelNone => 'Não definido';

  @override
  String get addPrinterLocation => 'Local';

  @override
  String get addPrinterLocationOptional => 'Opcional';

  @override
  String get printerLocationsManage => 'Gerenciar locais';

  @override
  String get addPrinterSubmit => 'Adicionar impressora';

  @override
  String get addPrinterConnectionNote =>
      'O servidor verifica a conexão antes de salvar, então um IP ou código de acesso errado é informado e nada é criado.';

  @override
  String get addPrinterRequiredField => 'Obrigatório';

  @override
  String get addPrinterSuccess => 'Impressora adicionada';

  @override
  String get addPrinterErrConnection =>
      'Não foi possível conectar à impressora. Verifique o endereço IP, o número de série e o código de acesso, e confirme que o modo somente LAN está ativado.';

  @override
  String get addPrinterErrDuplicate =>
      'Já existe uma impressora com este número de série';

  @override
  String get addPrinterErrForbidden =>
      'Sem permissão para adicionar impressoras';

  @override
  String get addPrinterErrGeneric =>
      'Não foi possível adicionar a impressora. Tente novamente.';

  @override
  String get addPrinterAutoArchive =>
      'Arquivar impressões concluídas automaticamente';

  @override
  String get editPrinterTitle => 'Editar impressora';

  @override
  String get editPrinterSubmit => 'Salvar alterações';

  @override
  String get editPrinterSaved => 'Impressora salva';

  @override
  String get editPrinterSerialLocked =>
      'O número de série não pode ser alterado';

  @override
  String get editPrinterAccessCodeKeep => 'Deixe vazio para manter o atual';

  @override
  String get editPrinterMaintenance => 'Modo manutenção';

  @override
  String get editPrinterMaintenanceHelp =>
      'Pausa a conexão, os trabalhos na fila e as notificações desta impressora.';

  @override
  String editPrinterWearCost(String currency) {
    return 'Custo de desgaste por hora de impressão ($currency)';
  }

  @override
  String get editPrinterWearCostHelp =>
      'Somado só às novas impressões. Deixe vazio para desativar.';

  @override
  String get editPrinterWearCostInvalid => 'Digite um número de 0 a 100000';

  @override
  String get editPrinterPreflightWarning =>
      'Algumas verificações de conexão falharam. Esta impressora pode aparecer como offline. Revise as verificações abaixo, corrija o que puder ou salve mesmo assim.';

  @override
  String get editPrinterSaveAnyway => 'Salvar mesmo assim';

  @override
  String get addPrinterScanTitle => 'Encontrar impressoras na rede';

  @override
  String get addPrinterSubnet => 'Sub-rede a escanear';

  @override
  String get addPrinterScanButton => 'Buscar impressoras na sub-rede';

  @override
  String get addPrinterDiscoverNetwork => 'Descobrir impressoras na rede';

  @override
  String addPrinterScanning(int scanned, int total) {
    return 'Escaneando… $scanned/$total';
  }

  @override
  String get addPrinterScanningPlain => 'Escaneando…';

  @override
  String get addPrinterScanNoResults => 'Nenhuma impressora encontrada';

  @override
  String get addPrinterScanError => 'A busca falhou. Tente novamente.';

  @override
  String get addPrinterSubnetCustomOption => 'Sub-rede personalizada…';

  @override
  String get addPrinterSubnetCustomLabel => 'Sub-rede personalizada (CIDR)';

  @override
  String get addPrinterSubnetDockerNote =>
      'Docker detectado. Digite a sub-rede da sua impressora em notação CIDR. Requer network_mode: host no docker-compose.yml.';

  @override
  String get addPrinterSubnetCustomNote =>
      'Use uma sub-rede personalizada se a impressora estiver em uma rede diferente da do servidor. As portas FTP (990) e MQTT (8883) precisam estar acessíveis através do limite de roteamento.';

  @override
  String get addPrinterDiagnostic => 'Executar diagnóstico';

  @override
  String get addPrinterDiagnosticRunning => 'Executando diagnóstico…';

  @override
  String get addPrinterDiagnosticError =>
      'O diagnóstico falhou. Tente novamente.';

  @override
  String get diagOverallOk => 'Todas as verificações passaram';

  @override
  String get diagOverallWarnings => 'Concluído com avisos';

  @override
  String get diagOverallProblems => 'Problemas encontrados';

  @override
  String get diagCheckPortMqtt => 'Porta MQTT (8883)';

  @override
  String get diagCheckPortFtps => 'Porta FTPS (990)';

  @override
  String get diagCheckPortRtsps => 'Porta da câmera (322)';

  @override
  String get diagCheckNetworkMode => 'Modo de rede';

  @override
  String get diagCheckSubnet => 'Alcance da sub-rede';

  @override
  String get diagCheckMqttAuth => 'Credenciais MQTT';

  @override
  String get diagCheckDeveloperMode => 'Modo desenvolvedor / LAN';

  @override
  String get changeServerQuestion => 'Alterar servidor?';

  @override
  String get changeServerWarning =>
      'O perfil e as credenciais salvos serão removidos.';

  @override
  String get cancel => 'Cancelar';

  @override
  String get clear => 'Limpar';

  @override
  String get change => 'Alterar';

  @override
  String get noActivePrints => 'Nenhuma impressão ativa';

  @override
  String printingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count imprimindo',
      one: '$count imprimindo',
      zero: '$count imprimindo',
    );
    return '$_temp0';
  }

  @override
  String get nextAvailableLabel => 'Próxima disponível: ';

  @override
  String get tempNozzle => 'Bico';

  @override
  String get tempBed => 'Cama';

  @override
  String get tempChamber => 'Câmara';

  @override
  String tempNozzleNumbered(String n) {
    return 'Bico $n';
  }

  @override
  String get ctrlFanPart => 'Ventilador de resfriamento da peça';

  @override
  String get ctrlFanAux => 'Ventilador auxiliar';

  @override
  String get ctrlFanAux2 => 'Ventilador auxiliar esquerdo';

  @override
  String get ctrlFanChamber => 'Ventilador da câmara';

  @override
  String get ctrlFanExhaust => 'Ventilador de exaustão';

  @override
  String get ctrlFanPartShort => 'Peça';

  @override
  String get ctrlFanAuxShort => 'Aux.';

  @override
  String get ctrlFanAux2Short => 'Aux. esq.';

  @override
  String get ctrlFanChamberShort => 'Câmara';

  @override
  String get ctrlFanExhaustShort => 'Exaustão';

  @override
  String get ctrlFanPartLabel => 'Resfriamento da peça';

  @override
  String get ctrlFanAuxLabel => 'Aux.';

  @override
  String get ctrlFanAux2Label => 'Aux. esq.';

  @override
  String get ctrlFanChamberLabel => 'Câmara';

  @override
  String get ctrlFanExhaustLabel => 'Exaustão';

  @override
  String get ctrlSpeed => 'Velocidade';

  @override
  String get ctrlLight => 'Luz da câmara';

  @override
  String get ctrlAirduct => 'Duto de ar';

  @override
  String get ctrlAirductCooling => 'Resfriamento';

  @override
  String get ctrlAirductHeating => 'Aquecimento';

  @override
  String get ctrlAirductPrintTitle =>
      'Trocar o modo da câmara durante uma impressão?';

  @override
  String get ctrlAirductPrintBody =>
      'Alternar entre aquecimento e resfriamento durante a impressão muda a temperatura em que a peça é feita e pode estragá-la.';

  @override
  String get ctrlOff => 'Desl.';

  @override
  String get ctrlSet => 'Definir';

  @override
  String get ctrlActivate => 'Ativar';

  @override
  String get ctrlNozzleActive => 'Ativo';

  @override
  String get amsDryer => 'Secador';

  @override
  String get ctrlDry => 'Secar';

  @override
  String get ctrlDrying => 'Secando';

  @override
  String get ctrlDryNotRunning => 'Parado';

  @override
  String get ctrlDryNotRunningHint =>
      'A impressora tem um temporizador de secagem, mas ele não está contando, e o AMS não indica secagem. O ciclo nunca começou ou foi pausado, por exemplo pelo limite de potência ou pela impressão atual.';

  @override
  String get ctrlDryStart => 'Iniciar';

  @override
  String get ctrlDryFilament => 'Filamento';

  @override
  String get ctrlDryTemp => 'Temperatura';

  @override
  String get ctrlDryDuration => 'Duração';

  @override
  String ctrlDryHours(int h) {
    return '$h h';
  }

  @override
  String get ctrlDryAutoIdle =>
      'Secagem automática quando a umidade está alta.';

  @override
  String get ctrlDryAutoQueue =>
      'Secagem automática entre as impressões da fila.';

  @override
  String get ctrlDryAutoWhilePrinting => 'Também durante impressões.';

  @override
  String get ctrlDryStartWhen => 'Hora de início';

  @override
  String get ctrlDryStartNow => 'Agora';

  @override
  String get ctrlDryStartAfter => 'Mais tarde';

  @override
  String get ctrlDryStartAt => 'Horário definido';

  @override
  String get ctrlDryPickTime => 'Escolha um horário';

  @override
  String get ctrlDrySchedule => 'Agendar';

  @override
  String get ctrlDryScheduled => 'Secagem agendada';

  @override
  String get ctrlDryScheduleTimePast => 'Escolha um horário no futuro';

  @override
  String ctrlDryScheduledFor(String time) {
    return 'Secagem às $time';
  }

  @override
  String get ctrlDryScheduledAsap =>
      'Secagem agendada, aguardando a impressora';

  @override
  String get ctrlDryScheduleCancel => 'Cancelar secagem agendada';

  @override
  String get ctrlDryScheduleDismiss => 'Dispensar';

  @override
  String ctrlDryScheduleFailed(String reason) {
    return 'Falha na secagem agendada: $reason';
  }

  @override
  String get ctrlDryScheduleFailedUnknown => 'erro desconhecido';

  @override
  String get ctrlDryWaitPower => 'Conecte o adaptador de energia do AMS';

  @override
  String get ctrlDryWaitRetract => 'Retraia o filamento na saída do AMS';

  @override
  String get ctrlDryWaitBlocked => 'O AMS não pode iniciar a secagem agora';

  @override
  String get ctrlDryWaitAmsNotFound => 'Aguardando a detecção do AMS';

  @override
  String get ctrlDryWaitOffline => 'Aguardando a impressora ficar online';

  @override
  String get ctrlDryWaitBusy => 'Aguardando a impressora ficar livre';

  @override
  String get ctrlDryWaitAlreadyDrying => 'Aguardando o ciclo atual terminar';

  @override
  String get ctrlDryWaitInterrupted =>
      'Interrompida, será reiniciada quando a impressora estiver livre';

  @override
  String get ctrlMove => 'Mover';

  @override
  String get ctrlMoveHome => 'Levar tudo à origem';

  @override
  String get ctrlMoveHomeStarted => 'Retorno à origem iniciado';

  @override
  String get ctrlMoveStep => 'Passo';

  @override
  String get ctrlMoveZ => 'Z';

  @override
  String get ctrlMoveZUp => 'Subir';

  @override
  String get ctrlMoveZDown => 'Descer';

  @override
  String get ctrlMoveZUnknownDirection =>
      'O sentido do eixo Z desta impressora depende da versão do servidor, que não pôde ser confirmada, então os movimentos em Z estão desativados aqui. Atualize o servidor ou reabra este painel quando ele estiver acessível.';

  @override
  String get ctrlMoveZNoModel =>
      'Esta impressora não tem modelo definido no Bambuddy, então o app não sabe se o Z move a placa ou o cabeçote, e os movimentos em Z estão desativados aqui. Defina o modelo da impressora no Bambuddy para usá-los.';

  @override
  String get ctrlMoveExtrude => 'Extrudar';

  @override
  String get ctrlMoveRetract => 'Retrair';

  @override
  String get ctrlMoveLength => 'Comprimento';

  @override
  String ctrlMoveMm(int d) {
    return '$d mm';
  }

  @override
  String ctrlMoveAxisPlus(String axis) {
    return 'Mover $axis, direção positiva';
  }

  @override
  String ctrlMoveAxisMinus(String axis) {
    return 'Mover $axis, direção negativa';
  }

  @override
  String get ctrlPause => 'Pausar';

  @override
  String get ctrlResume => 'Retomar';

  @override
  String get ctrlStop => 'Parar';

  @override
  String get ctrlStopConfirmTitle => 'Parar a impressão?';

  @override
  String get ctrlStopConfirmBody =>
      'Isso cancela a impressão atual. Ela não pode ser retomada.';

  @override
  String get ctrlForbidden => 'Sem permissão para controlar esta impressora';

  @override
  String get ctrlFailed => 'Não foi possível enviar o comando';

  @override
  String get skipObjectsTitle => 'Ignorar objetos';

  @override
  String get skipObjectsSkip => 'Ignorar';

  @override
  String get skipObjectsSkippedTag => 'Ignorado';

  @override
  String skipObjectsSkippedToast(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count objetos ignorados',
      one: '\"$names\" ignorado',
    );
    return '$_temp0';
  }

  @override
  String skipObjectsConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ignorar $count objetos?',
      one: 'Ignorar este objeto?',
    );
    return '$_temp0';
  }

  @override
  String skipObjectsConfirmBody(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '\"$names\" serão ignorados pelo resto desta impressão. Isso não pode ser desfeito.',
      one:
          '\"$names\" será ignorado pelo resto desta impressão. Isso não pode ser desfeito.',
    );
    return '$_temp0';
  }

  @override
  String skipObjectsSelectedCount(int count) {
    return '$count selecionados';
  }

  @override
  String get skipObjectsSelectHint =>
      'Toque em um objeto acima ou abaixo para selecioná-lo e ignorá-lo';

  @override
  String get skipObjectsMatchInfo => 'Compare os IDs com a tela da impressora';

  @override
  String get skipObjectsMatchHint =>
      'A tela da impressora mostra os IDs dos objetos na placa';

  @override
  String skipObjectsCounter(int skipped, int total) {
    return '$skipped/$total ignorados';
  }

  @override
  String skipObjectsActiveCount(int count) {
    return '$count ativos';
  }

  @override
  String skipObjectsWaitForLayer(int layer) {
    return 'Só é possível ignorar a partir da camada 2 (agora na camada $layer)';
  }

  @override
  String get skipObjectsEmpty => 'Nenhum objeto imprimível';

  @override
  String get skipObjectsEmptyHint =>
      'Os objetos são carregados quando uma impressão começa. Recarregue se uma impressão estiver em andamento.';

  @override
  String get skipObjectsReload => 'Recarregar';

  @override
  String get skipObjectsLoadFailed =>
      'Não foi possível carregar os objetos imprimíveis.';

  @override
  String get speedSilent => 'Silencioso';

  @override
  String get speedStandard => 'Padrão';

  @override
  String get speedSport => 'Sport';

  @override
  String get speedLudicrous => 'Ludicrous';

  @override
  String get smartPlugOn => 'Ligada';

  @override
  String get smartPlugOff => 'Desligada';

  @override
  String get smartPlugUnreachable => 'Inacessível';

  @override
  String get smartPlugMonitorOnly => 'Somente monitoramento';

  @override
  String get smartPlugCantPowerOff =>
      'Não é possível cortar a energia durante a impressão';

  @override
  String get smartPlugOffConfirmTitle => 'Cortar a energia?';

  @override
  String get smartPlugOffConfirmBody =>
      'A impressora perde a energia imediatamente.';

  @override
  String get smartPlugTurnOff => 'Desligar';

  @override
  String get smartPlugOnConfirmTitle => 'Ligar a energia?';

  @override
  String get smartPlugOnConfirmBody => 'A impressora será ligada.';

  @override
  String get smartPlugTurnOn => 'Ligar';

  @override
  String powerWatts(int watts) {
    return '$watts W';
  }

  @override
  String get totalPowerTooltip => 'Consumo total de todas as tomadas';

  @override
  String get powerBreakdownTitle => 'Consumo de energia';

  @override
  String get powerUnassignedPlugs => 'Sem impressora atribuída';

  @override
  String get plugStateOn => 'Ligada';

  @override
  String get plugStateOff => 'Desligada';

  @override
  String get queueEmpty => 'A fila está vazia';

  @override
  String get queueAmsFromSlicer => 'AMS do fatiador';

  @override
  String queueColorSubstitution(int slot, String got, String wanted) {
    return 'Slot $slot impresso em $got, o arquivo pede $wanted';
  }

  @override
  String queueColorSubstitutionSlots(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count slots',
      one: '$count slot',
      zero: '$count slots',
    );
    return '$_temp0';
  }

  @override
  String get queueColorSubstitutionTitle => 'Impresso em outra cor';

  @override
  String get queueColorSubstitutionWhy =>
      'Nenhuma bobina na cor do arquivo estava carregada, ou o slot foi escolhido manualmente.';

  @override
  String queueColorSubstitutionSlot(int slot) {
    return 'Slot $slot';
  }

  @override
  String get queueColorSubstitutionPrinted => 'Impresso em';

  @override
  String get queueColorSubstitutionWanted => 'O arquivo pede';

  @override
  String queueAnyOfModels(String models) {
    return 'Qualquer um de: $models';
  }

  @override
  String get queueDeleteTitle => 'Remover da fila?';

  @override
  String get queueDeleteBody => 'Isso remove o item da fila de impressão.';

  @override
  String get queueDeleteConfirm => 'Remover';

  @override
  String get queueStart => 'Iniciar agora';

  @override
  String get queueStartNext => 'Iniciar em seguida';

  @override
  String get queueCancel => 'Cancelar';

  @override
  String get queueStop => 'Parar impressão';

  @override
  String get queueStopTitle => 'Parar esta impressão?';

  @override
  String get queueStopBody =>
      'A impressora para de imprimir e o item sai da fila. O que já foi impresso não pode ser retomado.';

  @override
  String get queueStopConfirm => 'Parar impressão';

  @override
  String get queueRemove => 'Remover da fila';

  @override
  String get queueRemoveStoppedTitle => 'Remover da fila?';

  @override
  String get queueRemoveStoppedBody =>
      'A impressora não mostra esta impressão como em andamento. Remover limpa o item da fila.';

  @override
  String get queueStopped => 'Impressão parada';

  @override
  String get queueRemoved => 'Removido da fila';

  @override
  String get queueRemovalStatusChanged =>
      'Este item não está mais no estado mostrado. Atualize a fila e tente novamente.';

  @override
  String queueResumeBanner(String printer, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trabalhos ignorados',
      one: '1 trabalho ignorado',
    );
    return '$printer: $_temp0 após uma impressão com falha';
  }

  @override
  String queueResumeModelBanner(String model, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trabalhos aguardam',
      one: '1 trabalho aguarda',
    );
    return 'Qualquer $model: $_temp0 após uma impressão com falha';
  }

  @override
  String queueResumeModelConfirmBody(String model) {
    return 'Os trabalhos em espera começam na próxima impressora $model livre. As impressoras estão prontas?';
  }

  @override
  String get queueResumeButton => 'Retomar';

  @override
  String get queueResumeConfirmTitle => 'Retomar a fila após uma falha?';

  @override
  String queueResumeConfirmBody(int count, String printer) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trabalhos ignorados voltam',
      one: '1 trabalho ignorado volta',
    );
    return '$_temp0 para a fila de $printer. A impressora está pronta?';
  }

  @override
  String queueResumed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trabalhos de volta na fila',
      one: '1 trabalho de volta na fila',
      zero: 'Fila retomada',
    );
    return '$_temp0';
  }

  @override
  String queueSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selecionados',
      one: '1 selecionado',
    );
    return '$_temp0';
  }

  @override
  String get queueSelectAll => 'Selecionar todos em espera';

  @override
  String get queueBulkEdit => 'Editar selecionados';

  @override
  String queueBulkTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Editar $count itens',
      one: 'Editar 1 item',
    );
    return '$_temp0';
  }

  @override
  String get queueBulkIntro =>
      'Só o que for escolhido muda. Toque em uma opção novamente para desfazê-la.';

  @override
  String get queueBulkNoChange => 'Sem alteração';

  @override
  String get queueBulkUnassigned => 'Sem impressora (não atribuído)';

  @override
  String get queueBulkQueueOptions => 'Opções da fila';

  @override
  String get queueBulkApply => 'Aplicar alterações';

  @override
  String get queueOptUseAms => 'Usar AMS';

  @override
  String queueBulkUpdated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens atualizados',
      one: '1 item atualizado',
    );
    return '$_temp0';
  }

  @override
  String get queueBulkNothingUpdated => 'Nada mudou';

  @override
  String queueBulkSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ignorados',
      one: '1 ignorado',
    );
    return '$_temp0';
  }

  @override
  String get queueNoFreePrinters => 'Nenhuma impressora livre no momento';

  @override
  String get queuePrintStarted => 'Impressão iniciada';

  @override
  String get queueStatusPending => 'Aguardando';

  @override
  String get queueStatusScheduled => 'Agendado';

  @override
  String get queueStatusPrinting => 'Imprimindo';

  @override
  String get queueStatusPaused => 'Pausado';

  @override
  String get archiveSearchHint => 'Buscar no arquivo';

  @override
  String get archiveEmpty => 'Nenhuma impressão arquivada';

  @override
  String get archiveNoMatches => 'Nenhuma impressão corresponde aos filtros';

  @override
  String get archiveFilters => 'Filtros';

  @override
  String get archiveFiltersClear => 'Limpar filtros';

  @override
  String get archiveSortLabel => 'Ordenar por';

  @override
  String get archiveSortDateDesc => 'Mais recentes primeiro';

  @override
  String get archiveSortDateAsc => 'Mais antigas primeiro';

  @override
  String get archiveSortNameAsc => 'Nome (A–Z)';

  @override
  String get archiveSortNameDesc => 'Nome (Z–A)';

  @override
  String get archiveSortSizeDesc => 'Maiores primeiro';

  @override
  String get archiveSortSizeAsc => 'Menores primeiro';

  @override
  String get archiveFilterFileType => 'Arquivos';

  @override
  String get archiveFileTypeAll => 'Todos os arquivos';

  @override
  String get archiveFileTypeGcode => 'Fatiados';

  @override
  String get archiveFileTypeSource => 'Origem';

  @override
  String get archiveFilterFlags => 'Mostrar';

  @override
  String get archiveFilterFavorites => 'Favoritos';

  @override
  String get archiveFilterHideFailed => 'Ocultar com falha';

  @override
  String get archiveFilterHideDuplicates => 'Ocultar duplicadas';

  @override
  String get archiveFilterPrinter => 'Impressora';

  @override
  String get archiveFilterMaterial => 'Material';

  @override
  String get archiveFilterColors => 'Cores';

  @override
  String get archiveColorModeAny => 'Qualquer';

  @override
  String get archiveColorModeAll => 'Todas';

  @override
  String get archiveFavorite => 'Adicionar aos favoritos';

  @override
  String get archiveUnfavorite => 'Remover dos favoritos';

  @override
  String get archiveFavoriteFailed => 'Não foi possível atualizar o favorito';

  @override
  String get archiveReprint => 'Reimprimir';

  @override
  String get archiveAddToQueue => 'Adicionar à fila';

  @override
  String get archiveReprintNoQueue => 'Sem permissão para adicionar à fila';

  @override
  String get archiveReprintNotAllowed => 'Sem permissão para reimprimir isto';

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
  String get archiveMediaAction => 'Gravações e fotos';

  @override
  String get archiveMediaOnServer => 'No servidor';

  @override
  String archiveMediaOnPrinter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Na impressora ($count)',
      zero: 'Na impressora',
    );
    return '$_temp0';
  }

  @override
  String get archiveMediaSearching => 'Procurando na impressora…';

  @override
  String get archiveMediaNothingOnPrinter => 'Nada na impressora';

  @override
  String archiveMediaPhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fotos',
      one: 'uma foto',
      zero: '$count fotos',
    );
    return '$_temp0';
  }

  @override
  String get archiveMediaKindTimelapse => 'Timelapse';

  @override
  String get archiveMediaKindIpcam => 'Câmera';

  @override
  String archiveMediaDownloadSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count arquivos',
      one: 'um arquivo',
      zero: 'selecionados',
    );
    return 'Baixar $_temp0';
  }

  @override
  String get archiveMediaSaved => 'Vídeo salvo';

  @override
  String get archiveMediaNoFilePermission =>
      'Sem permissão para os arquivos da impressora';

  @override
  String get archiveMediaPrinterMissing => 'A impressora não existe mais';

  @override
  String get archiveMediaTimelapseUnavailable =>
      'Timelapses: sem resposta da impressora';

  @override
  String get archiveMediaIpcamUnavailable =>
      'Câmera: sem resposta da impressora';

  @override
  String archivePlate(int plate) {
    return 'Placa $plate';
  }

  @override
  String archivePlateDetail(int plate) {
    return 'Placa $plate de um arquivo com várias placas';
  }

  @override
  String get archivePhotosTitle => 'Fotos';

  @override
  String get archivePhotosEmpty => 'Nenhuma foto desta impressão';

  @override
  String get archivePhotoFailed => 'Não foi possível carregar esta foto.';

  @override
  String get archiveFilamentUsed => 'Filamento usado';

  @override
  String archiveFilamentGrams(String grams) {
    return '$grams g';
  }

  @override
  String archiveFilamentActual(String grams, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Usado $grams em $count execuções',
      one: 'Usado $grams',
    );
    return '$_temp0';
  }

  @override
  String get archiveFilamentNoActual => 'Nenhum consumo registrado';

  @override
  String get archiveFilamentSaving => 'Salvando';

  @override
  String get archiveFilamentNone => 'Não registrado';

  @override
  String get archiveFilamentLabel => 'Peso (g)';

  @override
  String get archiveFilamentNotANumber =>
      'Digite um número ou deixe vazio para limpar o peso.';

  @override
  String archiveFilamentOutOfRange(String max) {
    return 'Um peso entre 0 e $max g.';
  }

  @override
  String get archiveFilamentSaved => 'Peso do filamento salvo';

  @override
  String get archiveFilamentUnsupported =>
      'Este servidor ainda não salva um peso de filamento digitado. Atualize o servidor.';

  @override
  String get archiveHasTimelapse => 'Tem timelapse';

  @override
  String archiveHasPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tem $count fotos',
      one: 'Tem uma foto',
    );
    return '$_temp0';
  }

  @override
  String get timelapseTitle => 'Timelapse';

  @override
  String get timelapseError => 'Não foi possível reproduzir este timelapse.';

  @override
  String timelapseHttpError(int status) {
    return 'O servidor não entregou este timelapse ($status).';
  }

  @override
  String get timelapseStalled =>
      'O servidor está enviando o vídeo, mas o player nunca o iniciou.';

  @override
  String get timelapsePlay => 'Reproduzir';

  @override
  String get timelapsePause => 'Pausar';

  @override
  String get timelapseSave => 'Salvar na galeria';

  @override
  String get timelapseShare => 'Compartilhar';

  @override
  String get timelapseSaved => 'Salvo na galeria';

  @override
  String get timelapseSaveFailed => 'Não foi possível salvar o vídeo';

  @override
  String get timelapseSaveDenied =>
      'O Bambuddy precisa de permissão para gravar na galeria nesta versão do Android.';

  @override
  String get timelapseEdit => 'Editar';

  @override
  String get timelapseEditSave => 'Salvar';

  @override
  String get timelapseEditTitle => 'Editar timelapse';

  @override
  String get timelapseEditTrim => 'Cortar';

  @override
  String get timelapseEditSpeed => 'Velocidade';

  @override
  String timelapseEditOutput(String length) {
    return 'Resultado: $length';
  }

  @override
  String timelapseEditSource(String length, int width, int height) {
    return 'Original: $length em $width×$height';
  }

  @override
  String get timelapseEditSaveTitle => 'Sobrescrever a gravação?';

  @override
  String get timelapseEditSaveMessage =>
      'O servidor recodifica o timelapse e substitui o original. Não há cópia para voltar atrás.';

  @override
  String get timelapseEditProcessing =>
      'O servidor está recodificando o vídeo. Em um host pequeno isso leva minutos — sair desta tela não o interrompe.';

  @override
  String get timelapseEdited => 'Timelapse atualizado';

  @override
  String get gcodeViewerTitle => 'Pré-visualização do G-code';

  @override
  String get gcodeViewerOpen => 'Pré-visualizar G-code';

  @override
  String get gcodeViewerError =>
      'Não foi possível carregar a pré-visualização do G-code.';

  @override
  String get gcodeViewerLoading => 'Baixando G-code…';

  @override
  String get gcodeViewerParsing => 'Lendo o trajeto da ferramenta…';

  @override
  String get gcodeViewerTravels => 'Movimentos de deslocamento';

  @override
  String get gcodeViewerColorByFilament => 'Filamento';

  @override
  String get gcodeViewerColorByFeature => 'Tipo';

  @override
  String get gcodeViewerColorByHeight => 'Altura';

  @override
  String get gcodeViewerColorByWidth => 'Largura';

  @override
  String get gcodeSingleLayer => 'camada única';

  @override
  String gcodeViewerFilamentSlot(int n) {
    return 'Filamento $n';
  }

  @override
  String get gcodeViewerEmpty =>
      'Não há trajeto neste arquivo — ele ainda não foi fatiado.';

  @override
  String gcodeViewerHttpError(int status) {
    return 'O servidor não entregou o G-code deste arquivo ($status).';
  }

  @override
  String get gcodeFeatureWall => 'Paredes';

  @override
  String get gcodeFeatureSparseInfill => 'Preenchimento esparso';

  @override
  String get gcodeFeatureSolidInfill => 'Preenchimento sólido';

  @override
  String get gcodeFeatureSkirt => 'Skirt / borda';

  @override
  String get gcodeFeatureSupport => 'Suporte';

  @override
  String get gcodeFeatureGapFill => 'Preenchimento de lacunas';

  @override
  String get gcodeFeatureBridge => 'Ponte / saliência';

  @override
  String get gcodeFeatureIroning => 'Passar a ferro';

  @override
  String get gcodeFeaturePrimeTower => 'Torre de limpeza';

  @override
  String get archiveNo3mfTitle =>
      'Algumas impressões recentes foram arquivadas sem miniaturas';

  @override
  String get archiveNo3mfBody =>
      'O fatiador não deixou o .gcode.3mf no cartão da impressora, então o Bambuddy não conseguiu obter a miniatura nem os metadados do fatiador. Normalmente \"Store sent files on external storage\" está desativado na aba Device do fatiador.';

  @override
  String get archiveNo3mfTitleInternal =>
      'Algumas impressões recentes ficaram no armazenamento interno da impressora';

  @override
  String get archiveNo3mfBodyInternal =>
      'O Bambu Studio colocou o arquivo fatiado no armazenamento interno da impressora em vez do cartão, então não havia nada para ler por FTP. Nas séries H2 e na P2S o botão Imprimir sempre faz isso — ativar a configuração do fatiador não muda nada. Essas impressões continuam arquivadas com nome e tempos, só sem miniatura nem metadados do fatiador. Para um arquivo completo, inicie a impressão pelo Bambuddy ou fatie no OrcaSlicer — nos dois casos com um cartão ou pendrive na impressora.';

  @override
  String get archiveNo3mfTitleNoStorage =>
      'Algumas impressões recentes não puderam ser arquivadas — sem armazenamento na impressora';

  @override
  String get archiveNo3mfBodyNoStorage =>
      'A impressora informa que não há cartão nem pendrive no leitor, então o arquivo fatiado não tinha onde ficar e o Bambuddy não tinha o que ler. Insira um e a próxima impressão será arquivada por completo.';

  @override
  String get archiveNo3mfDocs => 'Ver o passo 4 da instalação';

  @override
  String get archiveNo3mfDocsWhy => 'Por que isso acontece';

  @override
  String get archiveNo3mfDismiss => 'Dispensar este aviso';

  @override
  String get archiveNotSliceable =>
      'Esta impressão não tem arquivo de origem nem modelo, então não pode ser fatiada de novo.';

  @override
  String get archiveDelete => 'Excluir';

  @override
  String get archiveDeleteTitle => 'Excluir impressão?';

  @override
  String archiveDeleteBody(String name) {
    return 'Remover \"$name\" do arquivo.';
  }

  @override
  String get archiveDeletePurgeStats => 'Remover também das estatísticas';

  @override
  String get archiveDeletePurgeStatsHint =>
      'Caso contrário, a impressão continua nos totais das estatísticas.';

  @override
  String get archiveDeleted => 'Impressão excluída';

  @override
  String get archiveDeleteFailed => 'Não foi possível excluir a impressão';

  @override
  String get archiveSelectAll => 'Selecionar tudo';

  @override
  String archiveSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selecionados',
      one: '1 selecionado',
    );
    return '$_temp0';
  }

  @override
  String archiveDeleteSelectedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Excluir $count impressões?',
      one: 'Excluir 1 impressão?',
    );
    return '$_temp0';
  }

  @override
  String get archiveDeleteSelectedBody =>
      'Remover do arquivo as impressões selecionadas.';

  @override
  String archiveDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impressões excluídas',
      one: '1 impressão excluída',
    );
    return '$_temp0';
  }

  @override
  String archiveDeleteSomeFailed(int ok, int failed) {
    return '$ok excluídas, $failed com falha';
  }

  @override
  String get archivePurgeOlder => 'Limpar impressões antigas…';

  @override
  String get archivePurgeTitle => 'Limpar impressões antigas';

  @override
  String get archivePurgeOlderThan => 'Mais antigas que';

  @override
  String archivePurgeDaysOption(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days dias',
      one: '1 dia',
    );
    return '$_temp0';
  }

  @override
  String archivePurgePreview(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impressões · $size',
      one: '1 impressão · $size',
    );
    return '$_temp0';
  }

  @override
  String get archivePurgeNothing => 'Nenhuma impressão mais antiga que isso.';

  @override
  String get archivePurgePreviewError => 'Não foi possível carregar a prévia.';

  @override
  String archivePurgeResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impressões limpas',
      one: '1 impressão limpa',
      zero: 'Nenhuma impressão limpa',
    );
    return '$_temp0';
  }

  @override
  String get pickPrinterTitle => 'Escolha uma impressora';

  @override
  String get detailsShow => 'Detalhes';

  @override
  String get detailsHide => 'Ocultar detalhes';

  @override
  String get cameraTooltip => 'Câmera';

  @override
  String get cameraConnecting => 'Conectando à câmera…';

  @override
  String get cameraError => 'Não foi possível carregar a transmissão da câmera';

  @override
  String get cameraDemoUnavailable =>
      'Esta impressora de demonstração está offline, então não há imagem da câmera.';

  @override
  String get nozzleRack => 'Suporte de bicos';

  @override
  String get nozzleRackMounted => 'no cabeçote';

  @override
  String nozzleRackPosition(int position, String diameter) {
    return 'Posição $position: $diameter mm';
  }

  @override
  String nozzleRackPositionEmpty(int position) {
    return 'Posição $position: vazia';
  }

  @override
  String get externalInputs => 'Entradas externas';

  @override
  String externalInputsEmpty(int count) {
    return 'Todas as $count entradas externas estão vazias';
  }

  @override
  String get externalSpool => 'Bobina externa';

  @override
  String get traySlotEmpty => 'Vazio';

  @override
  String get traySlotUnconfigured => 'Não configurado';

  @override
  String get amsSlotFilament => 'Filamento';

  @override
  String get amsLoad => 'Carregar';

  @override
  String get amsUnload => 'Descarregar';

  @override
  String get amsRfidReread => 'Reler etiqueta';

  @override
  String get amsLoadStarted => 'Carregando filamento…';

  @override
  String get amsUnloadStarted => 'Descarregando filamento…';

  @override
  String get amsRfidRereadStarted => 'Relendo a etiqueta…';

  @override
  String amsFeedTitle(String slot) {
    return 'Alimentar $slot em qual bico?';
  }

  @override
  String get amsFeedPrompt =>
      'O Filament Track Switch pode direcionar este slot para qualquer um dos bicos, então a impressora não consegue saber para onde o filamento deve ir.';

  @override
  String get amsFeedAlreadyLoaded => 'já carregado';

  @override
  String get amsSwitchNotReady =>
      'O Filament Track Switch ainda não está configurado. Atribua cada AMS a uma entrada na impressora e tente novamente.';

  @override
  String get amsUnloadSlotNotLoaded => 'Nenhum bico é alimentado por este slot';

  @override
  String amsUnloadAms3h(int slot) {
    return 'Descarregando o slot $slot. Quando a impressora pedir, puxe o filamento de volta para fora do AMS 3H à mão.';
  }

  @override
  String amsLoadAms3hEmpty(int slot) {
    return 'O slot $slot está sem filamento. Empurre-o na entrada até o AMS 3H puxá-lo, depois carregue de novo.';
  }

  @override
  String dryAms3hSlots(int a, int b) {
    return 'O AMS 3H seca apenas os slots $a e $b';
  }

  @override
  String get amsActionsWhilePrinting =>
      'Indisponível enquanto a impressora imprime';

  @override
  String get amsSlotConfigure => 'Configurar slot';

  @override
  String get amsSlotConfigTitle => 'Configuração do slot';

  @override
  String get amsSlotConfigSearch => 'Buscar presets';

  @override
  String get amsSlotConfigColour => 'Cor';

  @override
  String get amsSlotConfigApply => 'Gravar na impressora';

  @override
  String get amsSlotConfigStarted => 'Configurando o slot…';

  @override
  String get amsSlotConfigNameNotSaved =>
      'Slot configurado, mas não foi possível salvar o nome do preset';

  @override
  String get amsSlotConfigEmpty => 'Nenhum preset de filamento disponível';

  @override
  String get amsSlotConfigNoMatch => 'Nenhum preset corresponde à busca';

  @override
  String get amsSlotConfigCloudHint =>
      'Entre no Bambu Cloud para escolher entre os seus presets.';

  @override
  String get amsSlotConfigCloudAction => 'Entrar';

  @override
  String get amsSlotConfigTierLocal => 'Importadas';

  @override
  String get amsSlotConfigTierCloud => 'Bambu Cloud';

  @override
  String get amsSlotConfigTierBuiltin => 'Integradas';

  @override
  String amsSlotConfigOnlyPrinter(String model) {
    return 'Só para $model';
  }

  @override
  String amsSlotConfigOnlyPrinterHiding(String model, int hidden) {
    return 'Só para $model ($hidden ocultas)';
  }

  @override
  String get amsSlotConfigModelUnknown =>
      'Modelo da impressora desconhecido — mostrando todos os presets';

  @override
  String get amsSlotConfigCurrent => 'Atual';

  @override
  String get amsSlotConfigKProfile => 'Perfil K';

  @override
  String amsSlotConfigKProfileDefault(String value) {
    return 'Padrão (K $value)';
  }

  @override
  String get amsSlotConfigKProfileOther => 'Outros perfis';

  @override
  String get amsSlotConfigKProfileNone =>
      'Esta impressora não tem perfis K salvos para este bico';

  @override
  String get amsSlotConfigKProfileUnavailable =>
      'Não foi possível ler os perfis K da impressora';

  @override
  String amsSlotConfigNozzleGuess(String diameter) {
    return 'A impressora não informou o tamanho do bico — presumindo $diameter mm';
  }

  @override
  String amsSlotConfigKProfileValue(String value) {
    return 'K $value';
  }

  @override
  String get amsSlotConfigColourCatalogue => 'Cores do catálogo';

  @override
  String get amsSlotReset => 'Limpar slot';

  @override
  String get amsSlotResetConfirmTitle => 'Limpar este slot?';

  @override
  String get amsSlotResetConfirmMessage =>
      'A impressora esquece o filamento configurado aqui, e o bambuddy esquece qual era o preset.';

  @override
  String get amsSlotResetStarted => 'Limpando o slot…';

  @override
  String get extruderLeft => 'Extrusora esquerda';

  @override
  String get extruderRight => 'Extrusora direita';

  @override
  String get extruderLeftShort => 'Esq.';

  @override
  String get extruderRightShort => 'Dir.';

  @override
  String amsHistoryTitle(String ams) {
    return 'Histórico de $ams';
  }

  @override
  String get amsHistoryHumidity => 'Umidade';

  @override
  String get amsHistoryTemperature => 'Temperatura';

  @override
  String get sensorHistoryCurrent => 'Atual';

  @override
  String get sensorHistoryAverage => 'Média';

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
  String get amsHistoryGood => 'Boa';

  @override
  String get amsHistoryFair => 'Razoável';

  @override
  String get sensorHistoryEmpty => 'Sem dados neste intervalo';

  @override
  String get sensorHistoryError => 'Não foi possível carregar o histórico';

  @override
  String get amsHistoryRecordingInfo =>
      'Registrado a cada 5 minutos enquanto a impressora está conectada';

  @override
  String get heaterHistoryTitle => 'Histórico de temperatura';

  @override
  String get heaterHistoryReading => 'Leitura';

  @override
  String get heaterHistoryTarget => 'Alvo';

  @override
  String get heaterHistoryRecordingInfo =>
      'Registrado a cada minuto enquanto a impressora está conectada';

  @override
  String get doorOpen => 'Porta aberta';

  @override
  String get doorClosed => 'Porta fechada';

  @override
  String get firmwareUpToDate => 'Firmware atualizado';

  @override
  String firmwareUpdateAvailable(String version) {
    return 'Atualização de firmware disponível: $version';
  }

  @override
  String get statusUnavailable => 'status indisponível';

  @override
  String get statusOffline => 'OFFLINE';

  @override
  String get online => 'online';

  @override
  String get offline => 'offline';

  @override
  String get widgetNoPrinter => 'Nenhuma impressora';

  @override
  String get widgetStatusPrinting => 'Imprimindo';

  @override
  String get widgetStatusPaused => 'Pausada';

  @override
  String get widgetStatusFinished => 'Concluída';

  @override
  String get widgetStatusIdle => 'Inativa';

  @override
  String get widgetStatusOffline => 'Offline';

  @override
  String get widgetStatusError => 'Erro';

  @override
  String get widgetMultiTitle => 'Impressoras';

  @override
  String widgetMultiActive(int active, int total) {
    return '$active/$total ativas';
  }

  @override
  String widgetMultiIdleCount(int count) {
    return '$count inativas';
  }

  @override
  String widgetMultiOfflineCount(int count) {
    return '$count offline';
  }

  @override
  String remaining(String time) {
    return 'faltam $time';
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
  String get connectToServer => 'Conectar ao servidor';

  @override
  String get serverAddressLabel => 'Endereço do servidor bambuddy';

  @override
  String get serverAddressHint => 'ex.: 192.168.1.10:8000';

  @override
  String get serverAddressHelper =>
      'Acesso remoto: use HTTPS via proxy reverso';

  @override
  String get testConnection => 'Testar conexão';

  @override
  String get serverRequiresAuth => 'O servidor exige autenticação';

  @override
  String get authModeApiKey => 'Chave de API (recomendado)';

  @override
  String get authModeLogin => 'Usuário e senha';

  @override
  String get apiKeyExplain =>
      'Uma chave de API não expira e tem permissões limitadas — crie uma no servidor: Configurações → Chaves de API.';

  @override
  String get apiKeyLabel => 'Chave de API';

  @override
  String get saveAndConnect => 'Salvar e conectar';

  @override
  String get loginExplain =>
      'Uma sessão de login expira após 24 h. Marque “Lembrar de mim” para o app entrar de novo automaticamente.';

  @override
  String get usernameLabel => 'Usuário ou e-mail';

  @override
  String get passwordLabel => 'Senha';

  @override
  String get rememberMe => 'Lembrar de mim';

  @override
  String get rememberMeSubtitle =>
      'A senha é salva em armazenamento criptografado (Android Keystore)';

  @override
  String get signInAndConnect => 'Entrar e conectar';

  @override
  String get twoFactorTitle => 'Autenticação de dois fatores';

  @override
  String get twoFactorMethodTotp => 'Autenticador';

  @override
  String get twoFactorMethodEmail => 'E-mail';

  @override
  String get twoFactorMethodBackup => 'Código de backup';

  @override
  String get twoFactorExplainTotp =>
      'Digite o código de 6 dígitos do seu app autenticador.';

  @override
  String get twoFactorExplainEmail =>
      'Peça ao servidor que envie um código de 6 dígitos por e-mail e digite-o aqui.';

  @override
  String get twoFactorExplainEmailSent =>
      'Um código de 6 dígitos foi enviado ao endereço da sua conta. Ele expira em 10 minutos.';

  @override
  String get twoFactorExplainBackup =>
      'Digite um dos códigos de backup de 8 caracteres salvos ao configurar a 2FA. Cada um funciona uma única vez.';

  @override
  String get twoFactorCodeLabel => 'Código';

  @override
  String get twoFactorSendEmail => 'Enviar código por e-mail';

  @override
  String get twoFactorResendEmail => 'Enviar outro código';

  @override
  String get twoFactorVerify => 'Confirmar e conectar';

  @override
  String get twoFactorBack => 'Usar outra conta';

  @override
  String get twoFactorSessionNote =>
      'O app não consegue renovar sozinho uma sessão com 2FA, então pedirá o código de novo quando esta expirar. Uma chave de API não expira e dispensa esta etapa.';

  @override
  String get tryDemo => 'Experimentar a demo';

  @override
  String customCaTrusted(String name) {
    return 'CA confiável: $name';
  }

  @override
  String get customCaRemove => 'Remover certificado de CA';

  @override
  String get certificateImport => 'Importar certificado';

  @override
  String get certificateInvalid => 'Este arquivo não contém certificado';

  @override
  String get clientCertInvalid =>
      'Este arquivo não contém certificado com a chave';

  @override
  String get customCaPickFailed => 'Não foi possível abrir o arquivo';

  @override
  String clientCertInUse(String name) {
    return 'Certificado de cliente: $name';
  }

  @override
  String get clientCertRemove => 'Remover certificado de cliente';

  @override
  String get clientCertWrongPassword => 'Senha do certificado incorreta';

  @override
  String get clientCertPasswordTitle => 'Senha do certificado';

  @override
  String get certificatesTitle => 'Certificados';

  @override
  String get customCaRemoveTitle => 'Remover o certificado de CA?';

  @override
  String get customCaRemoveMessage =>
      'O app deixará de confiar nos servidores assinados por ele.';

  @override
  String get clientCertRemoveTitle => 'Remover o certificado de cliente?';

  @override
  String get clientCertRemoveMessage =>
      'Um servidor que o exija recusará o app.';

  @override
  String get certificatesRemoveAll => 'Remover todos os certificados';

  @override
  String get certificatesRemoveAllTitle => 'Remover todos os certificados?';

  @override
  String get certificatesRemoveAllMessage =>
      'O app deixará de alcançar os servidores que precisam deles.';

  @override
  String get certificateRemoveConfirm => 'Remover';

  @override
  String get scanApiKeyTitle => 'Escanear chave de API';

  @override
  String get scanApiKeyHint => 'Aponte a câmera para o QR code da chave de API';

  @override
  String get cameraPermissionTitle => 'Acesso à câmera necessário';

  @override
  String get cameraPermissionBody =>
      'Permita o acesso à câmera para escanear QR codes.';

  @override
  String get scannerTorch => 'Lanterna';

  @override
  String get errMissingUrl => 'Digite o endereço do servidor';

  @override
  String get errMissingApiKey => 'Digite a chave de API';

  @override
  String get errMissingCredentials => 'Digite usuário e senha';

  @override
  String get errRequiresServerSetup =>
      'O servidor precisa de configuração inicial — conclua-a em um navegador e volte aqui.';

  @override
  String get errServerUnreachable => 'Servidor inacessível';

  @override
  String get errUnauthorized => 'Não autorizado';

  @override
  String get errForbidden => 'Não permitido — o servidor recusou esta ação';

  @override
  String errForbiddenDetail(String reason) {
    return 'Não permitido: $reason';
  }

  @override
  String get errApiKeyOwnerDisabled =>
      'A conta dona desta chave de API foi desativada ou excluída — a chave continua recusada até que a conta seja restaurada.';

  @override
  String errBadResponse(int code) {
    return 'O servidor retornou o erro $code';
  }

  @override
  String get errBadCertificate => 'O certificado do servidor não é confiável';

  @override
  String get errClientCertRefused =>
      'O servidor exige um certificado de cliente válido';

  @override
  String get errConnection => 'Erro de conexão';

  @override
  String get errMalformedResponse => 'Resposta do servidor malformada';

  @override
  String get errNotBambuddy =>
      'Este endereço não é de um servidor compatível com o Bambuddy — verifique a porta e remova qualquer caminho depois dela.';

  @override
  String get errInvalidCredentials => 'Usuário ou senha inválidos';

  @override
  String get errTwoFactorUnsupported =>
      'A conta exige 2FA — não suportado nesta versão. Use uma chave de API (Configurações → Chaves de API no servidor).';

  @override
  String get errTwoFactorCodeRejected =>
      'Código incorreto — verifique e tente novamente.';

  @override
  String get errTwoFactorChallengeExpired =>
      'A tentativa de login expirou — digite a senha de novo para receber um novo código.';

  @override
  String get errTwoFactorMethodUnavailable =>
      'Esse método não está disponível nesta conta — escolha outro.';

  @override
  String get errTwoFactorEmailUnavailable =>
      'O servidor não conseguiu enviar o código — ele não tem e-mail configurado ou a conta não tem endereço. Use outro método.';

  @override
  String get errMissingTwoFactorCode => 'Digite o código';

  @override
  String get errApiKeyRejected =>
      'Chave de API rejeitada — verifique a chave e seu escopo (can_read_status obrigatório)';

  @override
  String get errTooManyAttempts =>
      'Tentativas demais — o servidor está bloqueando o login por alguns minutos. Aguarde e tente novamente, ou use uma chave de API.';

  @override
  String notifOngoingBody(int percent, String eta) {
    return '$percent% · ETA $eta';
  }

  @override
  String get demoSettingsSection => 'Demo';

  @override
  String get demoPrintingCountTitle => 'Impressoras imprimindo';

  @override
  String get demoPrintingCountDesc =>
      'Quantas impressoras da demo executam uma impressão ao mesmo tempo — para ver o efeito de várias no painel e na notificação contínua.';

  @override
  String notifOngoingMultiBody(String printer, int percent, String eta) {
    return '$printer ($percent% · ETA $eta)';
  }

  @override
  String notifOngoingMultiBodyNoEta(String printer, int percent) {
    return '$printer ($percent%)';
  }

  @override
  String get printFinishedTitle => 'Impressão concluída';

  @override
  String printFinishedBody(String name) {
    return '$name terminou';
  }

  @override
  String get printFailedTitle => 'Falha na impressão';

  @override
  String printFailedBody(String name) {
    return '$name falhou';
  }

  @override
  String get notifStartedTitle => 'Impressão iniciada';

  @override
  String notifStartedBody(String name) {
    return '$name começou a imprimir';
  }

  @override
  String get notifFirstLayerTitle => 'Primeira camada concluída';

  @override
  String notifFirstLayerBody(String name) {
    return '$name terminou a primeira camada';
  }

  @override
  String notifMilestoneTitle(int percent) {
    return '$percent% impresso';
  }

  @override
  String notifMilestoneBody(String name, int percent) {
    return '$name chegou a $percent%';
  }

  @override
  String get notifPlateTitle => 'Placa não vazia';

  @override
  String notifPlateBody(String printer) {
    return '$printer precisa que a placa seja esvaziada antes do próximo trabalho';
  }

  @override
  String get notifOfflineTitle => 'Impressora offline';

  @override
  String notifOfflineBody(String printer) {
    return '$printer perdeu a conexão';
  }

  @override
  String get notifErrorTitle => 'Erro da impressora';

  @override
  String notifErrorBody(String printer, String detail) {
    return '$printer: $detail';
  }

  @override
  String get notifLowFilamentTitle => 'Pouco filamento';

  @override
  String notifLowFilamentBody(String printer, int percent) {
    return '$printer tem $percent% de filamento restante';
  }

  @override
  String get notifHumidityTitle => 'Umidade do AMS alta';

  @override
  String get notifHumidityHtTitle => 'Umidade do AMS-HT alta';

  @override
  String notifHumidityBody(String printer, int value) {
    return 'A umidade do AMS de $printer é de $value%';
  }

  @override
  String get notifBedCooledTitle => 'Cama resfriada';

  @override
  String notifBedCooledBody(String printer, int temp) {
    return 'A cama de $printer resfriou para $temp°C';
  }

  @override
  String get notifSettingsTitle => 'Notificações';

  @override
  String get notifSettingsHint =>
      'Escolha quais eventos disparam uma notificação. As alterações valem na próxima vez que o monitoramento em segundo plano iniciar.';

  @override
  String get notifMasterTitle => 'Notificações de eventos';

  @override
  String get notifMasterDesc =>
      'Desative para silenciar todos os alertas. A notificação contínua de progresso da impressão permanece.';

  @override
  String get notifEventsHeader => 'Eventos';

  @override
  String get notifExtrasHeader => 'Detalhes';

  @override
  String get notifFinishPhotoTitle => 'Foto da impressão concluída';

  @override
  String get notifFinishPhotoDesc =>
      'Adiciona à notificação de impressão concluída ou com falha a foto que o servidor tira ao fim da impressão, quando ela chega';

  @override
  String get alarmHeader => 'Alarme';

  @override
  String get alarmTitle => 'Acordar com um alarme';

  @override
  String get alarmDesc => 'Toca sobre a tela de bloqueio até ser interrompido';

  @override
  String get alarmEvtFinished => 'Impressão concluída';

  @override
  String get alarmEvtFinishedDesc => 'Uma impressão terminou com sucesso';

  @override
  String get alarmEvtBlocked => 'Impressão interrompida por uma falha';

  @override
  String get alarmEvtBlockedDesc =>
      'Uma falha pausou ou interrompeu a impressão, ou a impressão falhou';

  @override
  String get alarmEvtDrying => 'Secagem concluída';

  @override
  String get alarmEvtDryingDesc => 'Um ciclo de secagem do AMS chegou ao fim';

  @override
  String get alarmWindowTitle => 'Só entre horários definidos';

  @override
  String get alarmWindowDesc =>
      'Fora desses horários o alarme fica em silêncio';

  @override
  String get alarmWindowFrom => 'De';

  @override
  String get alarmWindowTo => 'Até';

  @override
  String alarmRingFor(int minutes) {
    return 'Toca por $minutes min';
  }

  @override
  String get alarmRingForDesc => 'Depois para sozinho';

  @override
  String alarmMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get alarmStop => 'Parar';

  @override
  String get alarmTest => 'Testar alarme';

  @override
  String get alarmTestBody => 'É assim que o alarme soa';

  @override
  String get alarmTestFailed =>
      'O alarme não pôde tocar. Verifique se as notificações estão ativadas.';

  @override
  String get alarmFullScreenNeeded =>
      'Sem permissão, o alarme não cobrirá a tela de bloqueio';

  @override
  String get alarmFullScreenAllow => 'Permitir';

  @override
  String get alarmHoursHeader => 'Horários';

  @override
  String get alarmLengthHeader => 'Duração';

  @override
  String get alarmSettingsSubtitle =>
      'O que o faz tocar, em quais horários e por quanto tempo';

  @override
  String get alarmExcludedLocationsHeader => 'Locais excluídos';

  @override
  String get alarmExcludedPrintersHeader => 'Impressoras excluídas';

  @override
  String get alarmExcludeLocationDesc =>
      'Nenhuma impressora daqui aciona o alarme';

  @override
  String get alarmExcludePrinterDesc => 'Esta impressora nunca aciona o alarme';

  @override
  String alarmExcludedWithLocation(String location) {
    return 'Excluída com $location';
  }

  @override
  String get notifThresholdsHeader => 'Limites';

  @override
  String get notifEvtStarted => 'Impressão iniciada';

  @override
  String get notifEvtStartedDesc => 'Quando uma impressão começa';

  @override
  String get notifEvtFinished => 'Impressão concluída';

  @override
  String get notifEvtFinishedDesc => 'Quando uma impressão termina com sucesso';

  @override
  String get notifEvtFailed => 'Falha na impressão';

  @override
  String get notifEvtFailedDesc => 'Quando uma impressão falha';

  @override
  String get notifEvtFirstLayer => 'Primeira camada concluída';

  @override
  String get notifEvtFirstLayerDesc => 'Quando a primeira camada termina';

  @override
  String get notifEvtMilestones => 'Marcos de progresso';

  @override
  String get notifEvtMilestonesDesc => 'Em 25%, 50% e 75%';

  @override
  String get notifEvtPlate => 'Placa não vazia';

  @override
  String get notifEvtPlateDesc =>
      'Quando a placa precisa ser esvaziada antes do próximo trabalho';

  @override
  String get notifEvtOffline => 'Impressora offline';

  @override
  String get notifEvtOfflineDesc => 'Quando uma impressora perde a conexão';

  @override
  String get notifEvtError => 'Erro da impressora (HMS)';

  @override
  String get notifEvtErrorDesc => 'Quando a impressora relata um erro HMS';

  @override
  String get notifEvtLowFilament => 'Pouco filamento';

  @override
  String get notifEvtLowFilamentDesc =>
      'Quando o filamento restante cai abaixo do limite';

  @override
  String get notifEvtHumidity => 'Umidade do AMS alta';

  @override
  String get notifEvtHumidityDesc =>
      'Quando a umidade do AMS sobe acima do limite';

  @override
  String get notifEvtBedCooled => 'Cama resfriada';

  @override
  String get notifEvtBedCooledDesc => 'Quando a cama esfria após uma impressão';

  @override
  String notifBedCooledThreshold(int temp) {
    return 'Cama resfriada abaixo de $temp°C';
  }

  @override
  String printPauseAtLayer(int layer) {
    return 'camada $layer';
  }

  @override
  String printPauseA11yIn(String duration, int layer) {
    return 'Próxima pausa em $duration, na camada $layer';
  }

  @override
  String printPauseA11yLayer(int layer) {
    return 'Próxima pausa na camada $layer';
  }

  @override
  String get serverSettingsPauseWarningSubtitle =>
      'Com quanta antecedência avisar sobre uma pausa';

  @override
  String get pauseWarningTitle => 'Aviso de pausa';

  @override
  String pauseWarningLabel(String duration) {
    return 'Avisar $duration antes de uma pausa';
  }

  @override
  String get pauseWarningDesc =>
      'Uma configuração do servidor: define também quando o próprio servidor avisa e vale para todos os dispositivos.';

  @override
  String get notifEvtPauseUpcoming => 'Pausa próxima';

  @override
  String get notifEvtPauseUpcomingDesc =>
      'Avisa antes de uma pausa que o fatiador inseriu na impressão';

  @override
  String get notifPauseUpcomingTitle => 'Pausa próxima';

  @override
  String notifPauseUpcomingBody(String name, int minutes, int layer) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutos',
      one: '$minutes minuto',
      zero: 'menos de um minuto',
    );
    return '$name: pausa em $_temp0, na camada $layer';
  }

  @override
  String notifHumidityThreshold(int value) {
    return 'Umidade do AMS acima de $value%';
  }

  @override
  String notifLowFilamentThreshold(int percent) {
    return 'Pouco filamento abaixo de $percent%';
  }

  @override
  String get notifEventsMenu => 'Eventos de notificação';

  @override
  String get hmsViewInWiki => 'Abrir na wiki da Bambu';

  @override
  String hmsErrorsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count erros',
      one: '1 erro',
    );
    return '$_temp0';
  }

  @override
  String get hmsDismissAll => 'Dispensar todos';

  @override
  String get hmsDismissed => 'Erros limpos na impressora';

  @override
  String hmsStillReported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'A impressora ainda relata $count erros',
      one: 'A impressora ainda relata 1 erro',
    );
    return '$_temp0';
  }

  @override
  String get hmsActionSent => 'Enviado à impressora';

  @override
  String get hmsActionNotAcknowledged =>
      'A impressora não confirmou a ação — verifique a tela dela';

  @override
  String get hmsStopConfirmTitle => 'Parar a impressão?';

  @override
  String hmsStopConfirmBody(String printer) {
    return '$printer abandonará o trabalho de impressão. Isso não pode ser desfeito.';
  }

  @override
  String get hmsStopConfirmAction => 'Parar impressão';

  @override
  String get hmsActionResume => 'Retomar';

  @override
  String get hmsActionResumeDefects => 'Retomar mesmo assim';

  @override
  String get hmsActionResumeSolved => 'Corrigido, retomar';

  @override
  String get hmsActionProblemSolvedResume => 'Corrigido, retomar';

  @override
  String get hmsActionFilamentLoadedResume => 'Carregado, retomar';

  @override
  String get hmsActionProceed => 'Prosseguir';

  @override
  String get hmsActionStopPrinting => 'Parar';

  @override
  String get hmsActionIgnoreResume => 'Ignorar, retomar';

  @override
  String get hmsActionIgnoreNoReminder => 'Ignorar sempre';

  @override
  String get hmsActionDontRemind => 'Não lembrar';

  @override
  String get hmsActionNoReminder => 'Dispensar';

  @override
  String get hmsActionFilamentExtruded => 'Extrudido';

  @override
  String get hmsActionRetryFilamentExtruded => 'Ainda não, tentar de novo';

  @override
  String get hmsActionContinue => 'Pronto, continuar';

  @override
  String get hmsActionRetrySolved => 'Corrigido, tentar de novo';

  @override
  String get hmsActionDone => 'Pronto';

  @override
  String get hmsActionRetry => 'Tentar novamente';

  @override
  String get hmsActionResumePlain => 'Retomar';

  @override
  String get hmsActionConfirm => 'Confirmar';

  @override
  String get hmsActionAbort => 'Abortar';

  @override
  String get hmsActionOk => 'OK';

  @override
  String get hmsActionRecheck => 'Verificar de novo';

  @override
  String get hmsActionTurnOffFireAlarm => 'Desligar alarme';

  @override
  String get hmsActionStopDrying => 'Parar secagem';

  @override
  String get hmsActionDisablePurification => 'Desativar purificação';

  @override
  String get batteryOptTitle => 'Notificações confiáveis em segundo plano';

  @override
  String get batteryOptBody =>
      'Para manter as notificações de impressão funcionando com o app em segundo plano, permita que o Bambuddy rode sem restrições de bateria. Em celulares Samsung isso é essencial.';

  @override
  String get batteryOptAllow => 'Abrir configurações';

  @override
  String get batteryOptLater => 'Depois';

  @override
  String get batteryOptMenu => 'Notificações em segundo plano';

  @override
  String get notificationsReady => 'Notificações configuradas';

  @override
  String get notificationsBlocked =>
      'Notificações desativadas — ative-as nas configurações do sistema';

  @override
  String get bgServiceTitle => 'Bambuddy';

  @override
  String get bgServiceText => 'Monitorando impressoras';

  @override
  String get wearOngoingChannel => 'Progresso da impressão';

  @override
  String get bgMonitoringToggle => 'Monitoramento em segundo plano';

  @override
  String get bgMonitoringSubtitle =>
      'Continua acompanhando as impressões com o app fechado. Mostra uma notificação permanente.';

  @override
  String get bgMonitoringOn => 'Monitoramento em segundo plano ativado';

  @override
  String get bgMonitoringOff => 'Monitoramento em segundo plano desativado';

  @override
  String get navDashboard => 'Impressoras';

  @override
  String get navQueue => 'Fila';

  @override
  String get navArchive => 'Arquivo';

  @override
  String get navMaintenance => 'Manutenção';

  @override
  String get navFilaments => 'Filamentos';

  @override
  String get inventoryEmpty => 'Nenhuma bobina no estoque';

  @override
  String get inventoryNoMatches => 'Nenhum filamento corresponde à busca';

  @override
  String get inventorySearchHint => 'Buscar ID, material, marca, cor…';

  @override
  String get inventoryLowStock => 'Baixo';

  @override
  String get inventoryFilters => 'Filtros';

  @override
  String get inventoryFilterStatus => 'Status';

  @override
  String get inventoryStatusActive => 'Ativas';

  @override
  String get inventoryStatusArchived => 'Arquivadas';

  @override
  String get inventoryFilterStock => 'Estoque';

  @override
  String get inventoryStockAll => 'Todas';

  @override
  String get inventoryStockLow => 'Estoque baixo';

  @override
  String get inventoryFilterMaterial => 'Material';

  @override
  String get inventoryFilterBrand => 'Marca';

  @override
  String get inventoryFiltersClear => 'Limpar tudo';

  @override
  String get inventorySortLabel => 'Ordenar por';

  @override
  String get inventorySortStandard => 'Padrão';

  @override
  String get inventorySortUsage => 'Uso';

  @override
  String get inventorySortAdded => 'Data de adição';

  @override
  String get inventorySortPrice => 'Preço/kg';

  @override
  String get inventorySortId => 'ID';

  @override
  String inventorySpoolCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobinas',
      one: 'bobina',
      zero: 'bobinas',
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
  String get inventoryLocation => 'Local';

  @override
  String get inventoryNozzleTemp => 'Temp. do bico';

  @override
  String get inventoryNote => 'Observação';

  @override
  String get inventoryTag => 'Etiqueta';

  @override
  String get inventoryUsageHistory => 'Histórico de uso';

  @override
  String get inventoryUsageEmpty => 'Nenhum uso registrado ainda';

  @override
  String inventoryUsageWeight(String grams) {
    return '$grams g';
  }

  @override
  String get inventoryKProfiles => 'Calibração (K)';

  @override
  String inventoryKProfileLine(String nozzle, String k) {
    return '$nozzle mm · K $k';
  }

  @override
  String get inventoryAddSpool => 'Adicionar bobina';

  @override
  String inventoryAddSpools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobinas',
      one: 'bobina',
      zero: 'bobinas',
    );
    return 'Adicionar $count $_temp0';
  }

  @override
  String get inventoryNewSpool => 'Nova bobina';

  @override
  String get inventoryEditSpool => 'Editar bobina';

  @override
  String get inventorySave => 'Salvar';

  @override
  String get inventoryQuantityHint =>
      'Crie várias bobinas idênticas de uma vez';

  @override
  String get inventoryEdit => 'Editar';

  @override
  String get inventoryDuplicate => 'Duplicar';

  @override
  String get inventoryDelete => 'Excluir';

  @override
  String get inventoryArchive => 'Arquivar';

  @override
  String get inventoryRestore => 'Restaurar';

  @override
  String get inventoryResetUsage => 'Zerar uso';

  @override
  String get inventoryFieldSlicerPreset => 'Preset do fatiador';

  @override
  String get inventorySlicerPresetHint =>
      'Perfil de impressão com que esta bobina é adicionada';

  @override
  String get inventorySlicerPresetNone => 'Sem preset';

  @override
  String get inventorySlicerPresetSearch => 'Buscar presets…';

  @override
  String get inventorySlicerPresetUnavailable =>
      'Nenhum preset do fatiador disponível. Ative o fatiamento no servidor (e conecte a Bambu Cloud para presets na nuvem).';

  @override
  String get inventorySectionPrinterPresets =>
      'Presets por modelo de impressora';

  @override
  String get inventoryPrinterPresetsHint =>
      'Uma escolha aqui prevalece sobre o preset da própria bobina.';

  @override
  String get inventoryPrinterPresetDefault => 'Como na bobina';

  @override
  String inventoryPrinterPresetNozzle(String model, String diameter) {
    return '$model · bico de $diameter';
  }

  @override
  String get inventoryPrinterPresetsLoadFailed =>
      'Não lidas — salvar não as altera.';

  @override
  String inventoryProfileDefaultPrefilled(String product) {
    return 'Preenchido com o padrão de $product';
  }

  @override
  String get inventoryProfileDefaultUse => 'Usar como padrão';

  @override
  String inventoryProfileDefaultFor(String product) {
    return 'para $product';
  }

  @override
  String get inventoryProfileDefaultNeedsMaterial =>
      'Digite o material primeiro';

  @override
  String get inventoryProfileDefaultScope => 'Âmbito';

  @override
  String get inventoryProfileDefaultAllColors => 'Todas as cores';

  @override
  String inventoryProfileDefaultColorOnly(String color) {
    return 'Somente $color';
  }

  @override
  String get inventoryProfileDefaultSaveFailed =>
      'Bobina salva, o padrão dela não.';

  @override
  String get serverSettingsProfileDefaultsSubtitle =>
      'Com o que as novas bobinas começam';

  @override
  String get profileDefaultsTitle => 'Padrões de perfil';

  @override
  String get profileDefaultsDescription =>
      'Salve um com “Usar como padrão” no formulário de uma bobina. Aplicar preenche apenas o que falta às bobinas.';

  @override
  String get profileDefaultsEmpty => 'Nenhum padrão salvo ainda';

  @override
  String get profileDefaultsApply => 'Aplicar às bobinas';

  @override
  String profileDefaultsApplied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bobinas preenchidas',
      one: '$count bobina preenchida',
      zero: 'Nenhuma bobina precisou',
    );
    return '$_temp0';
  }

  @override
  String get profileDefaultsDeleteTitle => 'Excluir este padrão?';

  @override
  String profileDefaultsDeleteBody(String product) {
    return '$product: as novas bobinas deixam de começar com ele. As bobinas que já o receberam o mantêm.';
  }

  @override
  String profileDefaultsModelPresets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count presets de modelo',
      one: '$count preset de modelo',
      zero: '$count presets de modelo',
    );
    return '$_temp0';
  }

  @override
  String profileDefaultsKProfiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count perfis K',
      one: '$count perfil K',
      zero: '$count perfis K',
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
  String get inventoryFieldColorName => 'Nome da cor';

  @override
  String get inventoryFieldColorHex => 'Cor (hex)';

  @override
  String get inventoryFieldLabelWeight => 'Peso da bobina (g)';

  @override
  String get inventoryFieldCostPerKg => 'Custo por kg';

  @override
  String get inventoryFieldLowStock => 'Limite de estoque baixo (%)';

  @override
  String get inventoryFieldLocation => 'Local de armazenamento';

  @override
  String get inventoryFieldNote => 'Observação';

  @override
  String get inventoryFieldRequired => 'Obrigatório';

  @override
  String get inventoryFieldInvalidNumber => 'Digite um número';

  @override
  String inventoryFieldRange(int min, int max) {
    return 'Digite um valor de $min a $max';
  }

  @override
  String get inventoryFieldNegative => 'Digite um valor igual ou maior que 0';

  @override
  String get inventorySectionFilament => 'Filamento';

  @override
  String get inventorySectionColor => 'Cor';

  @override
  String get inventorySectionAdditional => 'Adicional';

  @override
  String get inventoryFieldEmptySpoolWeight => 'Peso da bobina vazia (g)';

  @override
  String get inventoryCoreWeightSelect => 'Selecionar…';

  @override
  String get inventoryCoreWeightSearch => 'Buscar bobinas…';

  @override
  String get inventoryFieldRemainingWeight => 'Peso restante (g)';

  @override
  String get inventoryFieldMeasuredWeight => 'Peso medido (g)';

  @override
  String get inventoryFieldCategory => 'Categoria';

  @override
  String get inventoryFieldMaterialNumber => 'Número do material';

  @override
  String get inventoryMaterialNumberHint =>
      'Compartilhado por todas as bobinas de um produto.';

  @override
  String get inventorySpoolmanCannotClear =>
      'O Spoolman não consegue remover este valor. Altere-o para outra coisa.';

  @override
  String get inventoryFieldExtraColors => 'Cores extras';

  @override
  String get inventoryExtraColorsHint => '2–8 cores hex, separadas por vírgula';

  @override
  String get inventoryFieldEffect => 'Efeito';

  @override
  String get inventoryEffectNone => 'Nenhum';

  @override
  String get inventoryColorCatalog => 'Catálogo de cores';

  @override
  String get inventoryColorSearchHint => 'Buscar cores…';

  @override
  String get inventoryColorPickTitle => 'Escolher uma cor';

  @override
  String get inventoryColorSelect => 'Selecionar';

  @override
  String get inventoryColorNone => 'Sem cor';

  @override
  String get inventoryLowStockHint =>
      'Deixe em branco para usar o limite global';

  @override
  String inventoryRemainingOfLabel(int total) {
    return 'de $total g';
  }

  @override
  String get inventoryDeleteTitle => 'Excluir bobina?';

  @override
  String inventoryDeleteConfirm(String name) {
    return 'Excluir $name permanentemente? Isso não pode ser desfeito.';
  }

  @override
  String get inventoryResetUsageConfirm =>
      'Zerar o contador de filamento consumido? As próximas impressões contam do zero de novo — o peso restante não muda.';

  @override
  String get inventorySpoolCreated => 'Bobina adicionada';

  @override
  String inventorySpoolsCreated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobinas adicionadas',
      one: 'bobina adicionada',
      zero: 'bobinas adicionadas',
    );
    return '$count $_temp0';
  }

  @override
  String get inventorySpoolUpdated => 'Bobina atualizada';

  @override
  String get inventorySpoolDeleted => 'Bobina excluída';

  @override
  String get inventorySpoolArchived => 'Bobina arquivada';

  @override
  String get inventorySpoolRestored => 'Bobina restaurada';

  @override
  String get inventoryUsageReset => 'Contador zerado';

  @override
  String get inventoryUnassign => 'Desvincular';

  @override
  String get inventoryAssign => 'Atribuir ao slot';

  @override
  String get inventoryAssignPrinter => 'Impressora';

  @override
  String get inventoryAssignNoPrinters => 'Nenhuma impressora disponível';

  @override
  String get inventorySlotAms => 'Slot do AMS';

  @override
  String get inventoryAssignUnit => 'Unidade AMS';

  @override
  String get inventoryAssignSlot => 'Slot';

  @override
  String get inventoryAssignInput => 'Entrada';

  @override
  String get inventoryAssignExtruder => 'Extrusor';

  @override
  String get inventoryAssignExternalHint =>
      'Atribui ao suporte de bobina externo';

  @override
  String get inventoryAssignConfirm => 'Atribuir';

  @override
  String get inventoryAssignTitle => 'Atribuir bobina';

  @override
  String get inventoryAssignCurrent => 'Atualmente neste slot';

  @override
  String get inventoryAssignPick => 'Escolher uma bobina';

  @override
  String get inventoryTagBound =>
      'A bobina neste slot tem uma etiqueta, então está vinculada pela etiqueta em vez de atribuída aqui.';

  @override
  String get inventoryReassignTitle => 'Mover bobina?';

  @override
  String inventoryReassignMessage(String slot) {
    return 'Esta bobina está atualmente em $slot. Ela será removida de lá e atribuída a este slot.';
  }

  @override
  String get inventoryReassignAction => 'Mover';

  @override
  String get inventorySpoolAssigned => 'Bobina atribuída';

  @override
  String get inventorySpoolUnassigned => 'Bobina desvinculada';

  @override
  String get inventoryFromSlot => 'Adicionar ao estoque';

  @override
  String get inventoryFromSlotHint =>
      'Registre a bobina com etiqueta que a impressora informa neste slot';

  @override
  String get inventoryFromSlotDone => 'Bobina adicionada e atribuída ao slot';

  @override
  String get inventoryFromSlotNoTag =>
      'A impressora não informa mais uma bobina com etiqueta neste slot';

  @override
  String get inventoryFromSlotOffline =>
      'A impressora não está conectada, então não pode dizer o que há no slot';

  @override
  String get inventoryFromSlotUnsupported =>
      'Esta versão do servidor não consegue adicionar uma bobina direto de um slot';

  @override
  String get inventoryScanSpool => 'Escanear QR';

  @override
  String get inventoryScanTitle => 'Escanear QR da bobina';

  @override
  String get inventoryScanHint => 'Aponte a câmera para o QR code da bobina';

  @override
  String inventoryScanNotFound(int id) {
    return 'Bobina #$id não encontrada';
  }

  @override
  String inventorySelectedCount(int count) {
    return '$count selecionadas';
  }

  @override
  String get inventorySelectAll => 'Selecionar tudo';

  @override
  String inventoryBulkArchiveTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobinas',
      one: 'bobina',
      zero: 'bobinas',
    );
    return 'Arquivar $count $_temp0?';
  }

  @override
  String get inventoryBulkArchiveBody =>
      'Elas ficarão ocultas da lista ativa. Dá para restaurá-las depois.';

  @override
  String inventoryBulkRestoreTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobinas',
      one: 'bobina',
      zero: 'bobinas',
    );
    return 'Restaurar $count $_temp0?';
  }

  @override
  String get inventoryBulkRestoreBody => 'Elas voltarão à lista ativa.';

  @override
  String inventoryBulkDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobinas',
      one: 'bobina',
      zero: 'bobinas',
    );
    return 'Excluir $count $_temp0?';
  }

  @override
  String get inventoryBulkDeleteBody =>
      'Isso as remove permanentemente e não pode ser desfeito.';

  @override
  String inventoryBulkResetTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobinas',
      one: 'bobina',
      zero: 'bobinas',
    );
    return 'Zerar uso de $count $_temp0?';
  }

  @override
  String get inventoryBulkResetBody =>
      'Os contadores de filamento consumido voltam a zero. Os pesos restantes não mudam.';

  @override
  String inventoryBulkDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobinas atualizadas',
      one: 'bobina atualizada',
      zero: 'bobinas atualizadas',
    );
    return '$count $_temp0';
  }

  @override
  String inventoryBulkPartial(int ok, int failed) {
    return '$ok concluídas, $failed com falha';
  }

  @override
  String inventoryBulkSkipped(int ok, int skipped) {
    return '$ok concluídas, $skipped já estavam lá';
  }

  @override
  String inventoryBulkPartialSkipped(int ok, int skipped, int failed) {
    return '$ok concluídas, $skipped já estavam lá, $failed com falha';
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
      zero: 'bobinas',
    );
    return 'Editar $count $_temp0';
  }

  @override
  String get inventoryBulkEditHint =>
      'Só os campos preenchidos mudam. Deixe o resto em branco.';

  @override
  String get inventoryBulkEditUnchanged => 'Inalterado';

  @override
  String inventoryBulkEditApply(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobinas',
      one: 'bobina',
      zero: 'bobinas',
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
      zero: 'bobinas',
    );
    return 'Alterar $count $_temp0?';
  }

  @override
  String inventoryBulkEditConfirmBody(int fields) {
    String _temp0 = intl.Intl.pluralLogic(
      fields,
      locale: localeName,
      other: 'campos serão sobrescritos',
      one: 'campo será sobrescrito',
      zero: 'campos serão sobrescritos',
    );
    return '$fields $_temp0 em cada bobina selecionada.';
  }

  @override
  String get inventoryBulkEditUnsupported =>
      'Este servidor é antigo demais para edição em massa. Atualize o servidor ou edite as bobinas uma a uma.';

  @override
  String get inventoryBulkEditConfirmSuppliers =>
      'Os fornecedores são adicionados a todas as bobinas selecionadas.';

  @override
  String get inventoryApply => 'Aplicar';

  @override
  String get inventoryLabelsTitle => 'Imprimir etiquetas de bobina';

  @override
  String get inventoryLabelsPrint => 'Imprimir etiquetas';

  @override
  String get inventoryLabelsPrintAll => 'Imprimir etiquetas de todas';

  @override
  String get inventoryClimateTitle => 'Condições de armazenamento';

  @override
  String get inventoryClimateTitleAlerting =>
      'Condições de armazenamento: fora da faixa de alerta';

  @override
  String get inventoryClimateSource =>
      'O servidor lê isso do Home Assistant. Os sensores são vinculados a um local na interface web do Bambuddy.';

  @override
  String get inventoryClimateNoReading => 'sem leitura';

  @override
  String inventoryClimateReading(String name, String value) {
    return '$name: $value';
  }

  @override
  String inventoryClimateReadingAlerting(String name, String value) {
    return '$name: $value, fora da faixa de alerta';
  }

  @override
  String inventoryClimateReadingStale(String name, String value) {
    return '$name: $value, sensor inacessível';
  }

  @override
  String get inventoryLabelsSearchHint => 'Buscar nome, marca ou #ID';

  @override
  String get inventoryLabelsPickSpools =>
      'Escolha de quais bobinas imprimir etiquetas:';

  @override
  String get inventoryLabelsMaterial => 'Material:';

  @override
  String get inventoryLabelsAllMaterials => 'Todos';

  @override
  String get inventoryLabelsSort => 'Ordenar:';

  @override
  String get inventoryLabelsSortById => 'Por ID';

  @override
  String get inventoryLabelsSortByColor => 'Por cor';

  @override
  String get inventoryLabelsSelectVisible => 'Selecionar visíveis';

  @override
  String get inventoryLabelsDeselectVisible => 'Desmarcar visíveis';

  @override
  String get inventoryLabelsClearAll => 'Limpar tudo';

  @override
  String get inventoryLabelsNoMatches =>
      'Nenhuma bobina corresponde à busca ou ao filtro atual.';

  @override
  String get inventoryLabelsMonochrome =>
      'Monocromático (impressora preto e branco)';

  @override
  String get inventoryLabelsMonochromeHint =>
      'Remove a amostra de cor e alarga o texto';

  @override
  String get inventoryLabelsShare => 'Compartilhar PDF em vez de imprimir';

  @override
  String get inventoryLabelsPickTemplate => 'Em que você vai imprimir?';

  @override
  String inventoryLabelsTooMany(int max) {
    return 'Escolha no máximo $max bobinas por impressão';
  }

  @override
  String get inventoryLabelsFailed => 'Não foi possível gerar as etiquetas';

  @override
  String get inventoryLabelsAmsSmall => 'Suporte do AMS — pequeno (74 × 33 mm)';

  @override
  String get inventoryLabelsAmsSmallHint =>
      'Uma por página; corresponde à etiqueta imprimível do modelo 752566 do MakerWorld.';

  @override
  String get inventoryLabelsAmsLarge => 'Suporte do AMS — grande (75 × 55 mm)';

  @override
  String get inventoryLabelsAmsLargeHint =>
      'Uma por página; serve à variante com inserto de papel-cartão do mesmo suporte.';

  @override
  String get inventoryLabelsBox40 => 'Etiqueta de caixa (40 × 30 mm)';

  @override
  String get inventoryLabelsBox40Hint =>
      'Uma por página; tamanho comum de rolo DK/Brother, bom para sacos e caixas.';

  @override
  String get inventoryLabelsBox62 => 'Etiqueta de caixa (62 × 29 mm)';

  @override
  String get inventoryLabelsBox62Hint =>
      'Uma por página; dimensionada para etiquetas pequenas Brother PT/QL e Dymo.';

  @override
  String get inventoryLabelsAveryL7160 =>
      'Avery L7160 — folha A4 (38,1 × 63,5 mm × 21)';

  @override
  String get inventoryLabelsAveryL7160Hint =>
      'Folha padrão da UE; 21 etiquetas por página A4.';

  @override
  String get inventoryLabelsAvery5160 =>
      'Avery 5160 — folha US Letter (25,4 × 66,7 mm × 30)';

  @override
  String get inventoryLabelsAvery5160Hint =>
      'Folha padrão dos EUA; 30 etiquetas por página Letter.';

  @override
  String get inventoryLabelsStartTitle => 'Primeira etiqueta livre';

  @override
  String get inventoryLabelsStartHint =>
      'Toque no slot em que a primeira etiqueta deve ser impressa — as anteriores ficam em branco, assim uma folha já usada é terminada em vez de recomeçada.';

  @override
  String inventoryLabelsStartSlot(int position) {
    return 'Posição $position';
  }

  @override
  String get labelSheetCustom => 'Folha personalizada';

  @override
  String get labelSheetCustomHint =>
      'Página, tamanho de etiqueta e grade próprios';

  @override
  String get labelSheetSavedTitle => 'Modelos salvos';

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
      zero: '$count etiquetas',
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
  String get labelSheetLabelWidth => 'Largura da etiqueta, mm';

  @override
  String get labelSheetLabelHeight => 'Altura da etiqueta, mm';

  @override
  String get labelSheetColumns => 'Colunas';

  @override
  String get labelSheetRows => 'Linhas';

  @override
  String get labelSheetTopMargin => 'Margem superior, mm';

  @override
  String get labelSheetLeftMargin => 'Margem esquerda, mm';

  @override
  String get labelSheetColumnGap => 'Espaço entre colunas, mm';

  @override
  String get labelSheetRowGap => 'Espaço entre linhas, mm';

  @override
  String get labelSheetIncomplete => 'Preencha todos os campos com um número.';

  @override
  String labelSheetTooSmall(int minWidth, int minHeight) {
    return 'As etiquetas devem ter pelo menos $minWidth mm de largura e $minHeight mm de altura.';
  }

  @override
  String labelSheetTooLong(int max) {
    return 'Tamanhos, margens e espaços podem ter no máximo $max mm.';
  }

  @override
  String labelSheetColumnsRange(int max) {
    return 'As colunas devem ser um número inteiro de 1 a $max.';
  }

  @override
  String labelSheetRowsRange(int max) {
    return 'As linhas devem ser um número inteiro de 1 a $max.';
  }

  @override
  String get labelSheetNegative => 'Margens e espaços não podem ser negativos.';

  @override
  String labelSheetTooWide(String size, String page) {
    return 'As etiquetas têm $size mm de largura com a margem esquerda, mas a página tem $page mm.';
  }

  @override
  String labelSheetTooTall(String size, String page) {
    return 'As etiquetas têm $size mm de altura com a margem superior, mas a página tem $page mm.';
  }

  @override
  String get labelSheetUse => 'Usar esta folha';

  @override
  String get labelSheetName => 'Nome do modelo';

  @override
  String get labelSheetNameTaken => 'Já existe um modelo com este nome.';

  @override
  String get labelSheetSaveAs => 'Salvar como modelo';

  @override
  String get labelSheetSaveChanges => 'Salvar alterações';

  @override
  String get labelSheetDelete => 'Excluir modelo';

  @override
  String labelSheetSaved(String name) {
    return 'Modelo “$name” salvo';
  }

  @override
  String labelSheetDeleted(String name) {
    return 'Modelo “$name” excluído';
  }

  @override
  String labelSheetDeleteTitle(String name) {
    return 'Excluir “$name”?';
  }

  @override
  String get labelSheetDeleteBody =>
      'As etiquetas já impressas com ele não são afetadas.';

  @override
  String get labelSheetEdit => 'Editar modelo';

  @override
  String get labelSheetSaveAsNew => 'Salvar como novo';

  @override
  String labelPngTooLarge(int maxPages, int dpi, int pages) {
    return 'O PNG é limitado a $maxPages páginas de etiquetas a $dpi dpi, e este precisa de $pages. Use PDF, uma resolução menor ou menos bobinas.';
  }

  @override
  String get maintenanceEmpty => 'Sem dados de manutenção';

  @override
  String maintenanceTotalHours(int hours) {
    return '$hours h no total';
  }

  @override
  String maintenanceDueBadge(int count) {
    return '$count pendentes';
  }

  @override
  String maintenanceDueIn(String duration) {
    return 'Vence em $duration';
  }

  @override
  String maintenanceOverdueBy(String duration) {
    return 'Atraso de $duration';
  }

  @override
  String get maintenancePerform => 'Marcar como concluída';

  @override
  String get maintenancePerformConfirm =>
      'Redefinir o contador desta tarefa de manutenção?';

  @override
  String get maintenanceNotesHint => 'Notas (opcional)';

  @override
  String get maintenanceHistory => 'Histórico';

  @override
  String get maintenanceHistoryEmpty => 'Ainda sem histórico';

  @override
  String get maintenanceDone => 'Manutenção marcada como concluída';

  @override
  String get maintenanceSaved => 'Salvo';

  @override
  String get maintenanceSettingsTitle => 'Configurações de manutenção';

  @override
  String get maintenanceOverridesTitle => 'Intervalos personalizados';

  @override
  String get maintenanceOverridesSubtitle =>
      'Silencie tarefas ou personalize os intervalos por impressora';

  @override
  String get maintenanceMute => 'Silenciar';

  @override
  String get maintenanceUnmute => 'Reativar';

  @override
  String get maintenanceMuted => 'Tarefa silenciada';

  @override
  String get maintenanceUnmuted => 'Tarefa reativada';

  @override
  String get maintenanceEditInterval => 'Editar intervalo';

  @override
  String get maintenanceResetInterval => 'Restaurar padrão';

  @override
  String get maintenanceTypesTitle => 'Tipos de manutenção';

  @override
  String get maintenanceTypesSubtitle =>
      'Tipos do sistema e suas tarefas personalizadas';

  @override
  String get maintenanceRestoreDefaults => 'Restaurar padrões';

  @override
  String get maintenanceRestoreConfirm =>
      'Restaurar todos os tipos de manutenção padrão ocultos?';

  @override
  String get maintenanceAddType => 'Adicionar tipo personalizado';

  @override
  String get maintenanceEditType => 'Editar tipo';

  @override
  String get maintenanceSystemType => 'Sistema';

  @override
  String maintenanceEveryHours(int count) {
    return 'A cada $count h';
  }

  @override
  String maintenanceEveryDays(int count) {
    return 'A cada $count dias';
  }

  @override
  String get maintenanceDeleteTypeTitle => 'Excluir tipo de manutenção?';

  @override
  String maintenanceDeleteTypeConfirm(String name) {
    return 'Excluir \"$name\"? Isso não pode ser desfeito.';
  }

  @override
  String maintenanceHideTypeConfirm(String name) {
    return 'Ocultar o tipo padrão \"$name\"? Ele pode ser restaurado depois.';
  }

  @override
  String get maintenanceFieldName => 'Nome';

  @override
  String get maintenanceFieldNameHint => 'ex.: Trocar o filtro HEPA';

  @override
  String get maintenanceFieldIntervalType => 'Tipo de intervalo';

  @override
  String get maintenanceFieldInterval => 'Intervalo';

  @override
  String get maintenanceIntervalHours => 'Horas de impressão';

  @override
  String get maintenanceIntervalDays => 'Dias';

  @override
  String get maintenanceIntervalInvalid => 'Digite um valor ≥ 1';

  @override
  String get maintenanceFieldIcon => 'Ícone';

  @override
  String get maintenanceFieldDocLink => 'Link da documentação (opcional)';

  @override
  String get maintenanceAssignPrinters => 'Atribuir a impressoras';

  @override
  String get maintenanceSelectPrinter => 'Selecione pelo menos uma impressora';

  @override
  String get notifEvtMaintenance => 'Manutenção pendente';

  @override
  String get notifEvtMaintenanceDesc =>
      'Quando uma tarefa de manutenção fica atrasada';

  @override
  String get maintenanceNotifTitle => 'Manutenção pendente';

  @override
  String maintenanceNotifBody(String printer, String task) {
    return '$printer: $task';
  }

  @override
  String get maintenanceReminderTitle => 'Lembrete de manutenção';

  @override
  String maintenanceReminderBody(String printer, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'tarefas de manutenção atrasadas',
      one: 'tarefa de manutenção atrasada',
      zero: 'tarefas de manutenção atrasadas',
    );
    return '$printer tem $count $_temp0';
  }

  @override
  String get maintenanceNotifAction => 'Marcar como concluída';

  @override
  String get menuStatistics => 'Estatísticas';

  @override
  String get statsTitle => 'Estatísticas';

  @override
  String get statsRangeAllTime => 'Todo o período';

  @override
  String get statsRangeLast7Days => 'Últimos 7 dias';

  @override
  String get statsRangeLast30Days => 'Últimos 30 dias';

  @override
  String get statsRangeLast90Days => 'Últimos 90 dias';

  @override
  String get statsRangeThisYear => 'Este ano';

  @override
  String get statsRangeCustom => 'Período personalizado';

  @override
  String get statsEmpty => 'Nenhuma impressão neste período';

  @override
  String get statsLoadFailed => 'Não foi possível carregar as estatísticas';

  @override
  String get statsOverview => 'Visão geral';

  @override
  String get statsTotalPrints => 'Total de impressões';

  @override
  String get statsPrintTime => 'Tempo de impressão';

  @override
  String get statsFilamentUsed => 'Filamento usado';

  @override
  String get statsFilamentCost => 'Custo do filamento';

  @override
  String get statsEnergyUsed => 'Energia usada';

  @override
  String get statsEnergyCost => 'Custo de energia';

  @override
  String get statsWearCost => 'Custo de desgaste';

  @override
  String get statsTotalCost => 'Custo total';

  @override
  String get statsEnergyWarmingUp =>
      'Os dados de energia ainda estão se acumulando';

  @override
  String get statsSuccessRate => 'Taxa de sucesso';

  @override
  String statsSuccessful(int count) {
    return 'Bem-sucedidas: $count';
  }

  @override
  String statsFailed(int count) {
    return 'Com falha: $count';
  }

  @override
  String statsCancelled(int count) {
    return 'Canceladas: $count';
  }

  @override
  String get statsAllUsers => 'Todos os usuários';

  @override
  String get statsNoUser => 'Sem usuário (sistema)';

  @override
  String get statsTimeAccuracy => 'Precisão do tempo';

  @override
  String get statsTimeAccuracyHint => '100% = estimativa perfeita';

  @override
  String get statsByPrinter => 'Impressões por impressora';

  @override
  String statsPrintsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impressões',
      one: '$count impressão',
      zero: '$count impressões',
    );
    return '$_temp0';
  }

  @override
  String statsHours(String hours) {
    return '$hours h';
  }

  @override
  String statsPrinterFallback(String id) {
    return 'Impressora #$id';
  }

  @override
  String get statsMetricWeight => 'Peso';

  @override
  String get statsMetricPrints => 'Impressões';

  @override
  String get statsMetricTime => 'Tempo';

  @override
  String get statsFailureAnalysis => 'Análise de falhas';

  @override
  String statsFailedOfTotal(int failed, int total) {
    return '$failed / $total impressões com falha';
  }

  @override
  String get statsTopFailureReasons => 'Principais motivos de falha';

  @override
  String get statsNoFailures => 'Nenhuma falha neste período';

  @override
  String get statsPrintActivity => 'Atividade de impressão';

  @override
  String get statsHeatmapLess => 'Menos';

  @override
  String get statsHeatmapMore => 'Mais';

  @override
  String get statsRecords => 'Recordes';

  @override
  String get statsLongestPrint => 'Impressão mais longa';

  @override
  String get statsHeaviestPrint => 'Impressão mais pesada';

  @override
  String get statsMostExpensive => 'Mais cara';

  @override
  String get statsBusiestDay => 'Dia mais movimentado';

  @override
  String get statsSuccessStreak => 'Sequência de sucessos';

  @override
  String statsConsecutive(int count) {
    return '$count seguidas';
  }

  @override
  String get statsFilamentTrends => 'Tendências de filamento';

  @override
  String get statsPeriodFilament => 'Filamento no período';

  @override
  String get statsPeriodCost => 'Custo no período';

  @override
  String get statsAvgPerPrint => 'Média por impressão';

  @override
  String get statsUsageOverTime => 'Uso ao longo do tempo';

  @override
  String get statsEnergyOverTime => 'Energia ao longo do tempo';

  @override
  String get statsMostEnergy => 'Maior consumo de energia';

  @override
  String statsKwh(String value) {
    return '$value kWh';
  }

  @override
  String get statsByMaterialTitle => 'Por material';

  @override
  String get statsSuccessByMaterial => 'Sucesso por material';

  @override
  String get statsColorDistribution => 'Distribuição de cores';

  @override
  String get statsColorShareHint => 'Proporção do filamento usado, por peso';

  @override
  String statsColorsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'cores',
      one: 'cor',
      zero: 'cores',
    );
    return '$count $_temp0';
  }

  @override
  String statsMoreCount(int count) {
    return '+$count mais';
  }

  @override
  String get statsPrintDuration => 'Duração da impressão';

  @override
  String get statsPrintHabits => 'Hábitos de impressão';

  @override
  String get statsPrintTimeOfDay => 'Horário das impressões';

  @override
  String get aboutMenu => 'Sobre';

  @override
  String get aboutTitle => 'Sobre';

  @override
  String get aboutTagline =>
      'Cliente Android nativo do bambuddy — um gerenciador de impressoras Bambu Lab auto-hospedado.';

  @override
  String appVersionLabel(String version) {
    return 'App $version';
  }

  @override
  String serverVersionLabel(String version) {
    return 'Servidor $version';
  }

  @override
  String get serverVersionUnknown => 'Versão do servidor desconhecida';

  @override
  String get aboutLicenseHeader => 'Licença';

  @override
  String get aboutLicenseBody =>
      'O Bambuddy é software livre, distribuído sob a GNU Affero General Public License v3.0 (AGPL-3.0). É permitido usá-lo, estudá-lo, compartilhá-lo e modificá-lo; quem executa uma versão modificada como serviço de rede deve oferecer o código-fonte aos usuários dele.';

  @override
  String get aboutViewLicense => 'Ler a licença AGPL-3.0';

  @override
  String get aboutSourceHeader => 'Código-fonte';

  @override
  String get aboutSourceBody =>
      'O código-fonte completo está disponível no GitHub.';

  @override
  String get aboutSourceLink => 'Abrir repositório do código-fonte';

  @override
  String get aboutThirdParty => 'Licenças de código aberto';

  @override
  String get aboutThirdPartySubtitle => 'Licenças das bibliotecas incluídas';

  @override
  String get fileManagerMenu => 'Gerenciador de arquivos';

  @override
  String get fileManagerTitle => 'Gerenciador de arquivos';

  @override
  String get fmRoot => 'Todos os arquivos';

  @override
  String get fmSearchHint => 'Pesquisar arquivos…';

  @override
  String get fmEmpty => 'Esta pasta está vazia';

  @override
  String get fmNoMatches => 'Nenhum arquivo corresponde aos filtros';

  @override
  String get fmSortBy => 'Ordenar por';

  @override
  String get fmSortDateNewest => 'Mais recentes primeiro';

  @override
  String get fmSortDateOldest => 'Mais antigos primeiro';

  @override
  String get fmSortNameAZ => 'Nome A–Z';

  @override
  String get fmSortNameZA => 'Nome Z–A';

  @override
  String get fmSortSizeLargest => 'Maiores primeiro';

  @override
  String get fmSortSizeSmallest => 'Menores primeiro';

  @override
  String get fmFilterType => 'Tipo de arquivo';

  @override
  String get fmAllTypes => 'Todos os tipos';

  @override
  String get fmNewFolder => 'Nova pasta';

  @override
  String get fmFolderName => 'Nome da pasta';

  @override
  String get fmFileName => 'Nome do arquivo';

  @override
  String get fmSave => 'Salvar';

  @override
  String get fmRename => 'Renomear';

  @override
  String get fmRenameFolder => 'Renomear pasta';

  @override
  String get fmRenameFile => 'Renomear arquivo';

  @override
  String get fmRenamed => 'Renomeado';

  @override
  String get fmFolderCreated => 'Pasta criada';

  @override
  String get fmDelete => 'Excluir';

  @override
  String get fmDeleted => 'Movido para a lixeira';

  @override
  String get fmDeleteFile => 'Excluir arquivo';

  @override
  String fmDeleteFileConfirm(String name) {
    return 'Mover \"$name\" para a lixeira?';
  }

  @override
  String get fmDeleteFolder => 'Excluir pasta';

  @override
  String fmDeleteFolderConfirm(String name) {
    return 'Excluir a pasta \"$name\" e todo o seu conteúdo?';
  }

  @override
  String fmDeleteSelectedConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'arquivos',
      one: 'arquivo',
      zero: 'arquivos',
    );
    return 'Mover $count $_temp0 para a lixeira?';
  }

  @override
  String get fmMoveTo => 'Mover para…';

  @override
  String get fmMoved => 'Movido';

  @override
  String fmFolderItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'itens',
      one: 'item',
      zero: 'itens',
    );
    return '$count $_temp0';
  }

  @override
  String get fmPrint => 'Imprimir';

  @override
  String get fmAddToQueue => 'Adicionar à fila';

  @override
  String get fmAddedToQueue => 'Adicionado à fila';

  @override
  String fmQueueTargetTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Em qual impressora imprimir $count arquivos?',
      one: 'Em qual impressora imprimir este arquivo?',
    );
    return '$_temp0';
  }

  @override
  String fmQueueCostCenterTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Para qual centro de custo estes $count trabalhos devem ser cobrados?',
      one: 'Para qual centro de custo este trabalho deve ser cobrado?',
    );
    return '$_temp0';
  }

  @override
  String get fmQueueTargetAuto => 'Modelo do arquivo';

  @override
  String get fmQueueTargetAutoHint =>
      'Cada arquivo espera por uma impressora do modelo para o qual foi fatiado';

  @override
  String fmAddedToQueuePartial(int added, int total, String reason) {
    return '$added de $total arquivos adicionados à fila. $reason';
  }

  @override
  String get fmQueueErrWrongModel => 'Fatiado para outro modelo de impressora.';

  @override
  String get fmQueueErrNotSliced =>
      'Não fatiado — só arquivos G-code podem entrar na fila.';

  @override
  String get fmFileDetails => 'Fotos, link e notas';

  @override
  String get fmPhotosEmpty => 'Ainda não há fotos da impressão';

  @override
  String get fmPhotoAdd => 'Adicionar foto';

  @override
  String get fmPhotoFromCamera => 'Tirar uma foto';

  @override
  String get fmPhotoFromGallery => 'Escolher da galeria';

  @override
  String get fmPhotoFromFiles => 'Escolher dos arquivos';

  @override
  String get fmPhotoAdded => 'Foto adicionada';

  @override
  String get fmPhotoDelete => 'Excluir foto';

  @override
  String get fmPhotoDeleteConfirm => 'Excluir esta foto do arquivo?';

  @override
  String get fmPhotoDeleted => 'Foto excluída';

  @override
  String get fmPhotoErrType =>
      'Só é possível adicionar fotos JPG, PNG ou WebP.';

  @override
  String get fmPhotoErrTooLarge => 'A foto é maior que 10 MB.';

  @override
  String get fmPhotoPickFailed =>
      'Não foi possível abrir a câmera ou o seletor.';

  @override
  String get fmLink => 'Link';

  @override
  String get fmLinkNone => 'Sem link';

  @override
  String get fmLinkEdit => 'Editar link';

  @override
  String get fmLinkField => 'Endereço';

  @override
  String get fmLinkSaved => 'Link salvo';

  @override
  String get fmLinkErrScheme => 'O link deve começar com http:// ou https://.';

  @override
  String get linkOpenFailed => 'Não foi possível abrir o link.';

  @override
  String get fmSource => 'Importado de';

  @override
  String get fmNotes => 'Notas';

  @override
  String get fmNotesNone => 'Sem notas';

  @override
  String get fmNotesEdit => 'Editar notas';

  @override
  String get fmNotesSaved => 'Notas salvas';

  @override
  String get fmGroupAsVariants => 'Agrupar como versões';

  @override
  String get fmQueueAsVariants => 'Enfileirar como um trabalho';

  @override
  String get fmUngroupVariants => 'Desagrupar';

  @override
  String fmVariantsGrouped(int count) {
    return '$count arquivos agrupados como versões';
  }

  @override
  String get fmVariantsUngrouped => 'Versões desagrupadas';

  @override
  String fmVariantsMemberCount(int count) {
    return '$count versões';
  }

  @override
  String get fmVariantsGone => 'Este grupo não existe mais';

  @override
  String get fmUpload => 'Enviar arquivo';

  @override
  String get fmAddFiles => 'Adicionar arquivos';

  @override
  String get fmUploading => 'Enviando…';

  @override
  String fmUploaded(String name) {
    return 'Enviado $name';
  }

  @override
  String get fmUploadFailed => 'Falha no envio';

  @override
  String fmSelectedCount(int count) {
    return 'Selecionados: $count';
  }

  @override
  String fmStatsFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'arquivos',
      one: 'arquivo',
      zero: 'arquivos',
    );
    return '$count $_temp0';
  }

  @override
  String fmStatsFolders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'pastas',
      one: 'pasta',
      zero: 'pastas',
    );
    return '$count $_temp0';
  }

  @override
  String fmStatsFree(String size) {
    return '$size livres';
  }

  @override
  String get fmTrash => 'Lixeira';

  @override
  String get fmTrashTitle => 'Lixeira';

  @override
  String get fmTrashEmpty => 'A lixeira está vazia';

  @override
  String get fmRestore => 'Restaurar';

  @override
  String get fmRestored => 'Restaurado';

  @override
  String get fmEmptyTrash => 'Esvaziar lixeira';

  @override
  String get fmEmptyTrashConfirm =>
      'Excluir permanentemente todos os arquivos da lixeira? Isso não pode ser desfeito.';

  @override
  String get fmHardDelete => 'Excluir permanentemente';

  @override
  String fmHardDeleteConfirm(String name) {
    return 'Excluir permanentemente \"$name\"? Isso não pode ser desfeito.';
  }

  @override
  String get fmDeletedForever => 'Excluído permanentemente';

  @override
  String get fmTags => 'Tags';

  @override
  String get fmTagsFilterTitle => 'Filtrar por tags';

  @override
  String get fmTagsFilterHint =>
      'As tags pesquisam em toda a biblioteca — a pasta atual é ignorada.';

  @override
  String get fmTagsManage => 'Gerenciar tags';

  @override
  String get fmTagsEmpty => 'Ainda sem tags';

  @override
  String get fmTagsNone => 'Sem tags';

  @override
  String get fmTagsApply => 'Aplicar';

  @override
  String get fmTagNew => 'Nova tag';

  @override
  String get fmTagName => 'Nome da tag';

  @override
  String get fmTagRename => 'Renomear tag';

  @override
  String get fmTagDelete => 'Excluir tag';

  @override
  String fmTagDeleteConfirm(String name) {
    return 'Excluir a tag \"$name\"? Os arquivos mantêm todo o resto — só perdem esta tag.';
  }

  @override
  String get fmTagCreated => 'Tag criada';

  @override
  String get fmTagDeleted => 'Tag excluída';

  @override
  String get fmTagExists => 'Já existe uma tag com este nome';

  @override
  String get fmTagsSaved => 'Tags atualizadas';

  @override
  String fmTagsPartial(int count, int total) {
    return '$count de $total arquivos atualizados — os demais não são seus para editar';
  }

  @override
  String fmTagsBulkTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'arquivos',
      one: 'arquivo',
      zero: 'arquivos',
    );
    return 'Tags em $count $_temp0';
  }

  @override
  String get fmTagsAdd => 'Adicionar';

  @override
  String get fmTagsRemove => 'Remover';

  @override
  String get fmTagsReplace => 'Substituir';

  @override
  String fmTagsReplaceConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'arquivos',
      one: 'arquivo',
      zero: 'arquivos',
    );
    return 'Substituir todas as tags de $count $_temp0 pelas selecionadas?';
  }

  @override
  String get fmTagsPickSome => 'Escolha pelo menos uma tag';

  @override
  String get makerworldTitle => 'MakerWorld';

  @override
  String get modelSourcesTitle => 'Fontes de modelos';

  @override
  String get manyfoldTitle => 'Manyfold';

  @override
  String get mfDescription =>
      'Navegue e pesquise na sua biblioteca do Manyfold e importe os arquivos para fatiar e imprimir.';

  @override
  String get mfNotConnectedTitle => 'O Manyfold não está conectado';

  @override
  String get mfNotConnectedBody =>
      'Peça a um administrador para conectar a sua biblioteca do Manyfold.';

  @override
  String get mfConnectionTitle => 'Conexão do Manyfold';

  @override
  String get mfConnectionHelp =>
      'No Manyfold, abra Configurações → API e crie um aplicativo com os escopos “public” e “read”. Informe aqui o ID do cliente e o segredo. O Bambuddy enxerga os modelos que o dono do aplicativo pode ver.';

  @override
  String get mfUrl => 'URL do Manyfold';

  @override
  String get mfUrlPlaceholder => 'http://192.168.1.10:3214';

  @override
  String get mfClientId => 'ID do cliente';

  @override
  String get mfClientSecret => 'Segredo do cliente';

  @override
  String get mfClientSecretStored => 'Armazenado. Deixe vazio para mantê-lo.';

  @override
  String get mfTest => 'Testar conexão';

  @override
  String get mfSave => 'Salvar';

  @override
  String get mfSaved => 'Configurações salvas';

  @override
  String mfTestOk(int count) {
    return 'Conectado. Modelos que o Bambuddy enxerga: $count';
  }

  @override
  String get mfDisconnect => 'Desconectar';

  @override
  String get mfDisconnectTitle => 'Desconectar o Manyfold?';

  @override
  String get mfDisconnectBody =>
      'O Bambuddy esquece a URL, o ID do cliente e o segredo do Manyfold. Os arquivos importados permanecem na sua biblioteca.';

  @override
  String get mfDisconnected => 'Manyfold desconectado';

  @override
  String get mfEditConnection => 'Conexão';

  @override
  String get mfSearchPlaceholder => 'Pesquisar modelos';

  @override
  String mfModelCount(int count) {
    return 'Modelos: $count';
  }

  @override
  String get mfNoModels => 'Nenhum modelo encontrado.';

  @override
  String get mfPrevious => 'Anterior';

  @override
  String get mfNext => 'Próxima';

  @override
  String mfPage(int page) {
    return 'Página $page';
  }

  @override
  String get mfOpenInManyfold => 'Abrir no Manyfold';

  @override
  String get mfLicense => 'Licença';

  @override
  String get mfFiles => 'Arquivos';

  @override
  String get mfNoFiles => 'Este modelo não tem arquivos.';

  @override
  String get mfImportTo => 'Importar para';

  @override
  String get mfFolderAuto => 'Pasta do Manyfold';

  @override
  String get mfImport => 'Importar';

  @override
  String get mfImporting => 'Importando…';

  @override
  String mfImported(String filename) {
    return 'Importado $filename';
  }

  @override
  String get mfAlreadyInLibrary => 'Já está na sua biblioteca';

  @override
  String get mfInLibrary => 'Na biblioteca';

  @override
  String get mfShowInLibrary => 'Mostrar na biblioteca';

  @override
  String get mfNotImportable =>
      'O Bambuddy não consegue fatiar nem imprimir este tipo';

  @override
  String get mfSelectAll => 'Selecionar tudo';

  @override
  String mfSelectFile(String name) {
    return 'Selecionar $name';
  }

  @override
  String mfImportSelected(int count) {
    return 'Importar selecionados ($count)';
  }

  @override
  String get mfImportAll => 'Importar tudo';

  @override
  String mfImportProgress(int current, int total) {
    return 'Importando $current/$total';
  }

  @override
  String mfBulkDone(int imported, int existing, int failed) {
    return 'Importados: $imported · já na biblioteca: $existing · com falha: $failed';
  }

  @override
  String mfBulkFailed(String names, String reason) {
    return 'Não importados: $names. $reason';
  }

  @override
  String get mfBulkNothing =>
      'Nada para importar: todos os arquivos imprimíveis já estão na sua biblioteca.';

  @override
  String mfSelectModel(String name) {
    return 'Selecionar $name';
  }

  @override
  String get mfSelectPage => 'Selecionar página';

  @override
  String mfModelsSelected(int count) {
    return 'Modelos selecionados: $count';
  }

  @override
  String get mfImportModels => 'Importar os arquivos deles';

  @override
  String get mfClearSelection => 'Limpar seleção';

  @override
  String mfCollectProgress(int current, int total) {
    return 'Lendo modelos $current/$total';
  }

  @override
  String mfModelsUnreadable(String names) {
    return 'Não foi possível ler: $names';
  }

  @override
  String get mfErrNotConfigured => 'O Manyfold não está conectado.';

  @override
  String get mfErrCredentials =>
      'O Manyfold não aceitou o ID do cliente ou o segredo.';

  @override
  String get mfErrScope =>
      'O aplicativo do Manyfold precisa do escopo “read”. Edite-o no Manyfold em Configurações → API.';

  @override
  String get mfErrRateLimited =>
      'O Manyfold está limitando logins. Tente novamente em alguns minutos.';

  @override
  String get mfErrUnreachable =>
      'O Bambuddy não consegue acessar o Manyfold. Verifique a URL e se o Manyfold está em execução.';

  @override
  String get mfErrForbidden =>
      'O Manyfold recusou o acesso. Verifique se o dono do aplicativo pode ver este modelo.';

  @override
  String get mfErrNotFound => 'O Manyfold não encontra este modelo ou arquivo.';

  @override
  String get mfErrTooLarge => 'O arquivo é maior que 200 MB.';

  @override
  String get mfErrNotImportable =>
      'Só arquivos 3MF, STL e STEP podem ser importados.';

  @override
  String get mfErrBadUrl =>
      'Informe a URL do Manyfold começando com http:// ou https://.';

  @override
  String get mfErrSecretRequired => 'Informe o segredo do cliente.';

  @override
  String get mfErrFailed => 'O Manyfold respondeu com um erro.';

  @override
  String get mwUrlHint =>
      'https://makerworld.com/en/models/… ou qualquer link do MakerWorld';

  @override
  String get mwResolve => 'Resolver';

  @override
  String get mwEnterUrl => 'Informe uma URL do MakerWorld';

  @override
  String get mwUntitledModel => 'Modelo sem título';

  @override
  String mwPlatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count placas',
      one: '1 placa',
      zero: 'Nenhuma placa',
    );
    return '$_temp0';
  }

  @override
  String get mwNoPlates => 'Nenhuma placa encontrada para este modelo.';

  @override
  String get mwImport => 'Importar';

  @override
  String mwShowAllPlates(int count) {
    return 'Mostrar todas as $count placas';
  }

  @override
  String get mwShowLess => 'Mostrar menos';

  @override
  String get mwInLibrary => 'Na biblioteca';

  @override
  String get mwImported => 'Importado para a sua biblioteca';

  @override
  String get mwAlreadyInLibrary => 'Já está na sua biblioteca';

  @override
  String get mwViewInFiles => 'Abrir Arquivos';

  @override
  String get mwRecentImports => 'Importações recentes';

  @override
  String get mwNoRecent => 'Ainda sem importações recentes';

  @override
  String get mwOpenOnMakerworld => 'Abrir no MakerWorld';

  @override
  String get mwLoginRequired =>
      'Entre na sua conta da Bambu Cloud para baixar modelos do MakerWorld.';

  @override
  String get cloudAccountMenu => 'Conta da Bambu Cloud';

  @override
  String get cloudAccountTitle => 'Bambu Cloud';

  @override
  String get cloudCredsNote =>
      'Entre com a sua conta Bambu Lab. Essas credenciais são usadas apenas para baixar modelos do MakerWorld.';

  @override
  String get cloudEmail => 'E-mail';

  @override
  String get cloudPassword => 'Senha';

  @override
  String get cloudShowPassword => 'Mostrar senha';

  @override
  String get cloudHidePassword => 'Ocultar senha';

  @override
  String get cloudRegionGlobal => 'Global';

  @override
  String get cloudRegionChina => 'China';

  @override
  String get cloudSignIn => 'Entrar';

  @override
  String get cloudSignOut => 'Sair';

  @override
  String get cloudSignedIn => 'Conectado';

  @override
  String get cloudSignedInOk => 'Conectado à Bambu Cloud';

  @override
  String get cloudSignInFailed => 'Falha ao entrar';

  @override
  String get cloudFillCredentials => 'Informe seu e-mail e senha';

  @override
  String get cloudVerify => 'Verificar';

  @override
  String get cloudVerificationCode => 'Código de verificação';

  @override
  String get cloudVerificationPrompt =>
      'Digite o código de verificação para concluir o login.';

  @override
  String get cloudEnterCode => 'Digite o código de verificação';

  @override
  String get swatchCodesMenu => 'Códigos de amostra';

  @override
  String get swatchCodesTitle => 'Códigos de amostra';

  @override
  String get swatchSearchHint => 'Pesquisar por código ou nome';

  @override
  String get swatchSectionCodes => 'Códigos';

  @override
  String get swatchSectionUncoded => 'Filamentos do estoque sem código';

  @override
  String get swatchNoCodes => 'Ainda sem códigos de amostra';

  @override
  String get swatchNoCodesHint =>
      'Crie um código para etiquetar uma amostra de filamento.';

  @override
  String swatchNoMatch(String query) {
    return 'Nenhum código corresponde a \"$query\"';
  }

  @override
  String get swatchAllCoded => 'Todos os filamentos do estoque têm código';

  @override
  String get swatchNewCode => 'Novo código';

  @override
  String get swatchGenerate => 'Gerar';

  @override
  String get swatchGenerateCode => 'Gerar código';

  @override
  String get swatchExists => 'Esse filamento já tem um código';

  @override
  String swatchCreatedSnack(String code) {
    return 'Código $code criado';
  }

  @override
  String swatchUpdatedSnack(String code) {
    return 'Código $code atualizado';
  }

  @override
  String swatchCopied(String code) {
    return '$code copiado';
  }

  @override
  String get swatchDelete => 'Excluir';

  @override
  String get swatchDeleteTitle => 'Excluir código?';

  @override
  String swatchDeleteBody(String code, String name) {
    return 'O código $code de $name será removido.';
  }

  @override
  String get swatchExport => 'Exportar';

  @override
  String get swatchImport => 'Importar';

  @override
  String get swatchExportEmpty => 'Nenhum código para exportar';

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
  String get swatchExportFailed => 'Falha na exportação';

  @override
  String get swatchImportTitle => 'Importar códigos?';

  @override
  String swatchImportWarning(int existing, int incoming) {
    return 'Isso substitui todos os $existing códigos existentes por $incoming códigos do arquivo. Isso não pode ser desfeito.';
  }

  @override
  String get swatchImportConfirm => 'Substituir tudo';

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
  String get swatchImportFailed => 'Não foi possível ler esse arquivo';

  @override
  String get swatchImportEmpty => 'Nenhum código encontrado no arquivo';

  @override
  String get swatchFormTitle => 'Novo código de amostra';

  @override
  String get swatchEditTitle => 'Editar código';

  @override
  String get swatchSave => 'Salvar';

  @override
  String get swatchRegenerate => 'Gerar de novo';

  @override
  String get swatchFieldCode => 'Código';

  @override
  String get swatchCodeInvalid =>
      'Sem 0, 1, I, L ou O: use 6 caracteres, dígitos e letras';

  @override
  String get swatchCodeTaken => 'Esse código já está em uso';

  @override
  String get swatchFieldBrand => 'Fabricante';

  @override
  String get swatchFieldMaterial => 'Material';

  @override
  String get swatchFieldVariant => 'Variante';

  @override
  String get swatchFieldColor => 'Cor';

  @override
  String get swatchFieldHex => 'Hex da cor';

  @override
  String get swatchMaterialRequired => 'O material é obrigatório';

  @override
  String get swatchNoCatalogColors =>
      'Nenhuma cor de catálogo disponível. Informe o nome e o hex da cor manualmente.';

  @override
  String get projectsMenu => 'Projetos';

  @override
  String get projectsTitle => 'Projetos';

  @override
  String get projectsEmpty => 'Ainda sem projetos';

  @override
  String get projectsFilterAll => 'Todos';

  @override
  String get projectCreate => 'Novo projeto';

  @override
  String get projectEdit => 'Editar projeto';

  @override
  String get projectDelete => 'Excluir';

  @override
  String get projectDeleteTitle => 'Excluir projeto?';

  @override
  String projectDeleteBody(String name) {
    return '“$name” será removido. As impressões vinculadas permanecem no Arquivo.';
  }

  @override
  String get projectDeleted => 'Projeto excluído';

  @override
  String get projectSaved => 'Projeto salvo';

  @override
  String get projectName => 'Nome';

  @override
  String get projectNameRequired => 'O nome é obrigatório';

  @override
  String get projectDescription => 'Descrição';

  @override
  String get projectNotes => 'Notas';

  @override
  String get projectStatus => 'Status';

  @override
  String get projectPriority => 'Prioridade';

  @override
  String get projectColor => 'Cor';

  @override
  String get projectDueDate => 'Data limite';

  @override
  String get projectDueDateClear => 'Limpar';

  @override
  String get projectBudget => 'Orçamento';

  @override
  String get projectTargetCount => 'Meta de placas';

  @override
  String get projectTargetPartsCount => 'Meta de peças';

  @override
  String get projectTargetSets => 'Meta de conjuntos';

  @override
  String get projectTargetSetsHint =>
      'Quantas vezes cada arquivo do projeto deve ser impresso';

  @override
  String get projectTags => 'Tags (separadas por vírgula)';

  @override
  String get projectUrl => 'Link';

  @override
  String get projectParent => 'Projeto pai';

  @override
  String get projectParentNone => 'Nenhum';

  @override
  String get projectSave => 'Salvar';

  @override
  String get projectStatusPlanning => 'Planejamento';

  @override
  String get projectStatusActive => 'Ativo';

  @override
  String get projectStatusOnHold => 'Em espera';

  @override
  String get projectStatusCompleted => 'Concluído';

  @override
  String get projectStatusArchived => 'Arquivado';

  @override
  String get projectPriorityLow => 'Baixa';

  @override
  String get projectPriorityNormal => 'Normal';

  @override
  String get projectPriorityHigh => 'Alta';

  @override
  String get projectPriorityUrgent => 'Urgente';

  @override
  String get projectTabBom => 'BOM';

  @override
  String get projectTabTimeline => 'Linha do tempo';

  @override
  String get projectTabFiles => 'Arquivos';

  @override
  String get projectTabAttachments => 'Anexos';

  @override
  String get projectStatProgress => 'Progresso';

  @override
  String get projectStatPartsProgress => 'Peças';

  @override
  String get projectStatSets => 'Conjuntos completos';

  @override
  String projectSetsOfTarget(int done, int target) {
    return '$done de $target';
  }

  @override
  String get projectStatPrints => 'Placas';

  @override
  String get projectStatCompleted => 'Concluídas';

  @override
  String get projectStatFailed => 'Com falha';

  @override
  String get projectStatQueued => 'Na fila';

  @override
  String get projectStatPrintTime => 'Tempo de impressão';

  @override
  String get projectStatFilament => 'Filamento';

  @override
  String get projectStatCost => 'Custo est.';

  @override
  String get projectStatEnergy => 'Energia';

  @override
  String get projectStatBom => 'BOM';

  @override
  String get projectChildren => 'Subprojetos';

  @override
  String projectDueOn(String date) {
    return 'Prazo: $date';
  }

  @override
  String get projectAddArchives => 'Adicionar do Arquivo';

  @override
  String get archiveAddToProject => 'Adicionar ao projeto';

  @override
  String get projectArchivesAdded => 'Adicionado ao projeto';

  @override
  String get projectPickTitle => 'Escolha um projeto';

  @override
  String get projectBomEmpty => 'Nenhum item de BOM';

  @override
  String get bomAdd => 'Adicionar item';

  @override
  String get bomEditTitle => 'Editar item';

  @override
  String get bomAddTitle => 'Novo item';

  @override
  String get bomName => 'Nome';

  @override
  String get bomQtyNeeded => 'Quantidade';

  @override
  String get bomUnitPrice => 'Preço unitário';

  @override
  String get bomSourcingUrl => 'URL de origem';

  @override
  String get bomRemarks => 'Observações';

  @override
  String get bomDelete => 'Excluir item';

  @override
  String get projectTimelineEmpty => 'Ainda sem eventos';

  @override
  String get projectAttachmentsEmpty => 'Sem anexos';

  @override
  String get projectFilesEmpty => 'Nenhum arquivo imprimível';

  @override
  String get projectAttachmentUpload => 'Enviar arquivo';

  @override
  String get projectAttachmentDownload => 'Baixar';

  @override
  String get projectAttachmentDelete => 'Excluir';

  @override
  String get projectAttachmentDeleted => 'Anexo excluído';

  @override
  String get projectAttachmentUploaded => 'Anexo enviado';

  @override
  String projectFileSaved(String path) {
    return 'Salvo em $path';
  }

  @override
  String get projectDownloadFailed => 'Falha ao baixar';

  @override
  String get projectCoverUpload => 'Definir imagem de capa';

  @override
  String get projectCoverDelete => 'Remover imagem de capa';

  @override
  String get projectCoverUpdated => 'Capa atualizada';

  @override
  String get projectCoverRemoved => 'Capa removida';

  @override
  String get projectMenuExport => 'Exportar';

  @override
  String get projectMenuCreateTemplate => 'Salvar como modelo';

  @override
  String get projectMenuImport => 'Importar projeto';

  @override
  String get projectFromTemplate => 'Criar a partir de modelo';

  @override
  String projectExported(String path) {
    return 'Exportado para $path';
  }

  @override
  String get projectTemplateCreated => 'Modelo criado';

  @override
  String get projectImported => 'Projeto importado';

  @override
  String get projectImportFailed => 'Falha na importação';

  @override
  String get projectUploading => 'Enviando…';

  @override
  String get projectLinkFolder => 'Vincular pasta';

  @override
  String get projectNoFoldersToLink => 'Nenhuma pasta disponível para vincular';

  @override
  String get projectUnlinkFolder => 'Desvincular pasta';

  @override
  String get projectFolderLinked => 'Pasta vinculada';

  @override
  String get projectFolderUnlinked => 'Pasta desvinculada';

  @override
  String get projectNotesEmpty => 'Nenhuma nota ainda';

  @override
  String projectFolderFileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count arquivos',
      one: '$count arquivo',
    );
    return '$_temp0';
  }

  @override
  String projectRemainingShort(int count) {
    return '$count restantes';
  }

  @override
  String get sliceAction => 'Fatiar';

  @override
  String get sliceTitle => 'Fatiar arquivo';

  @override
  String get slicePrinter => 'Impressora';

  @override
  String get sliceProcess => 'Processo / Qualidade';

  @override
  String get sliceBedType => 'Placa';

  @override
  String get sliceBedDefault => 'Padrão (do preset)';

  @override
  String get sliceFilament => 'Filamento';

  @override
  String sliceFilamentNumbered(String n) {
    return 'Filamento $n';
  }

  @override
  String get sliceAutoOrient => 'Orientar automaticamente';

  @override
  String get sliceAutoOrientHint =>
      'Vira cada objeto para o melhor lado de impressão.';

  @override
  String get sliceAutoArrange => 'Organizar automaticamente';

  @override
  String get sliceAutoArrangeHint => 'Dispõe os objetos na placa novamente.';

  @override
  String sliceDesignedFor(String printer) {
    return 'Este arquivo é para $printer';
  }

  @override
  String get sliceUseDesignedPrinter => 'Trocar';

  @override
  String get sliceAsDesigned => 'Usar as configurações do arquivo';

  @override
  String get sliceAsDesignedHint =>
      'As configurações do autor em vez dos perfis acima.';

  @override
  String get sliceAsDesignedInactive => 'Não usado — o arquivo decide';

  @override
  String get sliceFilamentUnused => 'Não usado nesta placa';

  @override
  String get processSettingsTitle => 'Configurações do processo';

  @override
  String get sliceProcessSettingsNeedsProcess =>
      'Escolha primeiro um preset de processo';

  @override
  String get sliceProcessSettingsUnchanged => 'Usando o preset como está';

  @override
  String sliceProcessSettingsChanged(int count) {
    return '$count alterados';
  }

  @override
  String get processSettingsModeSimple => 'Simples';

  @override
  String get processSettingsModeAdvanced => 'Avançado';

  @override
  String get processSettingsModeExpert => 'Especialista';

  @override
  String get processSettingsSearchHint => 'Buscar configurações';

  @override
  String get processSettingsNoMatches =>
      'Nenhuma configuração corresponde à busca.';

  @override
  String get processSettingsRevert => 'Restaurar o valor do preset';

  @override
  String processSettingsRevertAll(int count) {
    return 'Restaurar $count';
  }

  @override
  String processSettingsOutOfRange(String range) {
    return 'O fatiador aceita $range';
  }

  @override
  String get processSettingsDisabledHint =>
      'O fatiador ignora isto com as configurações atuais.';

  @override
  String get processSettingsUnavailable =>
      'Este servidor não consegue informar as configurações de processo do preset selecionado.';

  @override
  String get processSettingsDefaultsOutdatedSidecar =>
      'Mostrando os padrões do fatiador: o sidecar do fatiador é mais antigo que este recurso e não consegue informar os valores de um preset. Atualize a imagem do sidecar para vê-los. O que não for alterado continua usando o preset.';

  @override
  String get processSettingsDefaultsNotConfigured =>
      'Mostrando os padrões do fatiador: nenhum sidecar do fatiador está configurado, então os valores de um preset não podem ser lidos. O que não for alterado continua usando o preset.';

  @override
  String get processSettingsDefaultsSidecarUnavailable =>
      'Mostrando os padrões do fatiador: o sidecar do fatiador não respondeu, então os valores de um preset não podem ser lidos. O que não for alterado continua usando o preset.';

  @override
  String get processSettingsDefaultsUnavailable =>
      'Mostrando os padrões do fatiador: os valores do preset selecionado não puderam ser lidos. O que não for alterado continua usando o preset.';

  @override
  String get processSettingsFilamentDefault =>
      'Padrão (o filamento da própria região)';

  @override
  String processSettingsFilamentSlot(String slot, String name) {
    return '$slot: $name';
  }

  @override
  String processSettingsFilamentSlotMissing(String slot) {
    return 'Slot $slot — este arquivo não tem esse slot';
  }

  @override
  String get sliceSelect => 'Toque para selecionar';

  @override
  String get sliceStart => 'Fatiar';

  @override
  String get sliceShowAll => 'Todos';

  @override
  String get sliceSearchHint => 'Buscar presets';

  @override
  String get sliceOnlyOnline => 'Apenas impressoras online';

  @override
  String get sliceOnlyOnlineHint =>
      'Perfis de impressora dos modelos online agora, em todos os tamanhos de bico.';

  @override
  String get sliceOnlyLoaded => 'Apenas bobinas carregadas';

  @override
  String get sliceOnlyLoadedHint =>
      'Perfis de filamento das bobinas nas impressoras online do modelo selecionado. Um perfil escolhido manualmente permanece.';

  @override
  String get sliceNoneOnline =>
      'Nenhuma impressora está online, então todos os perfis são exibidos.';

  @override
  String get sliceNoneLoaded =>
      'Nenhuma bobina carregada tem perfil para esta impressora, então todos os perfis de filamento são exibidos.';

  @override
  String get sliceLoadedNoneOfModel =>
      'Nenhuma impressora deste modelo está online.';

  @override
  String get sliceLoadedNothing => 'Sem AMS e sem bobina externa.';

  @override
  String get sliceSpoolUnidentified => 'Bobina não identificada';

  @override
  String get sliceSpoolEmpty => 'Vazio';

  @override
  String sliceAllPlates(int count) {
    return 'Fatiar as $count placas';
  }

  @override
  String get sliceAllPlatesHint =>
      'Todas as placas em um arquivo. Os filamentos cobrem todos os slots do projeto.';

  @override
  String get sliceTabSpools => 'Bobinas';

  @override
  String get sliceTabProfiles => 'Perfis';

  @override
  String sliceNeedsMaterial(String material) {
    return 'A placa precisa de: $material';
  }

  @override
  String get sliceFilterPrinter => 'Impressora';

  @override
  String get sliceFilterMaterial => 'Material';

  @override
  String get sliceFilterBrand => 'Marca';

  @override
  String sliceProfilesShown(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total perfis',
      one: '1 perfil',
    );
    return '$shown de $_temp0';
  }

  @override
  String get sliceSpoolsUnavailable => 'Indisponíveis:';

  @override
  String sliceSpoolFrom(String source) {
    return 'De uma bobina · $source';
  }

  @override
  String get sliceSpoolNoProfileShort => 'sem perfil';

  @override
  String get sliceOwnedEmpty =>
      'Nenhum preset corresponde à sua impressora e aos seus filamentos. Ative \"Todos\" para ver o catálogo completo.';

  @override
  String get sliceNoPresets => 'Nenhum preset disponível';

  @override
  String get sliceInProgress => 'Fatiando…';

  @override
  String get sliceDone => 'Fatiamento concluído';

  @override
  String get sliceFailed => 'Falha ao fatiar';

  @override
  String get sliceExternalFallback =>
      'Salvo na biblioteca do servidor — a pasta do próprio arquivo não o aceitou.';

  @override
  String get sliceExternalReadonly => 'Essa pasta está como somente leitura.';

  @override
  String get sliceExternalNoPath => 'Essa pasta não tem caminho configurado.';

  @override
  String get sliceExternalUnreachable =>
      'O caminho dessa pasta não está acessível agora.';

  @override
  String get sliceExternalNotWritable =>
      'O servidor não consegue gravar nessa pasta.';

  @override
  String get sliceExternalInvalidName =>
      'Essa pasta não aceitaria o nome do arquivo.';

  @override
  String get sliceClose => 'Fechar';

  @override
  String sliceResultTime(String time) {
    return 'Tempo estimado: $time';
  }

  @override
  String get sliceRefusedStep =>
      'Arquivos STEP não podem ser fatiados. Exporte primeiro o modelo como STL ou 3MF no seu CAD.';

  @override
  String get sliceRefusedFormat => 'A origem precisa ser um STL ou um 3MF.';

  @override
  String get sliceRefusedNoSource =>
      'Este item do Arquivo manteve só o G-code que imprimiu, não o modelo — não há nada para fatiar de novo.';

  @override
  String sliceResultFilament(String grams) {
    return 'Filamento: $grams g';
  }

  @override
  String get sliceTierLocal => 'Preset local';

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
  String get pipelineApplyEmpty => 'Nenhum pipeline salvo';

  @override
  String pipelineApplied(String name) {
    return '\"$name\" aplicada';
  }

  @override
  String get pipelineSaveAs => 'Salvar como pipeline';

  @override
  String get pipelineNameHint => 'Nome do pipeline';

  @override
  String get pipelineSaveConfirm => 'Salvar';

  @override
  String get pipelineSaved => 'Pipeline salvo';

  @override
  String get pipelineSaveHint =>
      'A impressora, o processo, os filamentos e a placa acima, sob um nome que pode ser reaplicado ao próximo arquivo.';

  @override
  String get pipelinesMenu => 'Pipelines';

  @override
  String get pipelinesTitle => 'Pipelines';

  @override
  String get pipelinesEmpty => 'Nenhum pipeline ainda';

  @override
  String get pipelinesEmptyHint =>
      'Salve um no formulário de fatiamento — impressora, processo, filamentos e placa em um pacote que pode ser reaplicado com um toque.';

  @override
  String pipelineFilamentsCount(int count) {
    return 'Filamentos ($count)';
  }

  @override
  String get pipelineHistory => 'Histórico de execuções';

  @override
  String get pipelineCardActions => 'Ações do pipeline';

  @override
  String pipelineSlotNumbered(int n) {
    return 'Filamento $n';
  }

  @override
  String get pipelineBed => 'Placa';

  @override
  String get pipelinePresetGone => 'Não está mais no catálogo';

  @override
  String get pipelineNeedsTarget =>
      'Defina um destino antes de executar este pipeline.';

  @override
  String get pipelineNoTargetChip => 'Sem destino';

  @override
  String get pipelineEditTitle => 'Editar pipeline';

  @override
  String get pipelineDescriptionHint => 'Descrição (opcional)';

  @override
  String get pipelineTargetType => 'Destino';

  @override
  String get pipelineTargetSpecific => 'Uma impressora';

  @override
  String get pipelineTargetClass => 'Modelo de impressora';

  @override
  String get pipelineTargetPickPrinter => 'Escolha uma impressora';

  @override
  String get pipelineTargetPickClass => 'Escolha um modelo';

  @override
  String get pipelineTargetNone => '— sem destino —';

  @override
  String pipelineTargetPrinterGone(int id) {
    return 'Impressora #$id (removida)';
  }

  @override
  String get pipelineFanout => 'Distribuição das cópias';

  @override
  String get pipelineFanoutMaxParallel =>
      'Máximo paralelo — em qualquer impressora ociosa compatível';

  @override
  String get pipelineFanoutRoundRobin =>
      'Round robin — alternar entre as impressoras elegíveis';

  @override
  String get pipelineFanoutFillOneFirst =>
      'Encher uma primeiro — todas as cópias em uma impressora';

  @override
  String get pipelineDelete => 'Excluir pipeline';

  @override
  String pipelineDeleteConfirm(String name) {
    return 'Excluir \"$name\"? As execuções já feitas mantêm o nome.';
  }

  @override
  String get pipelineDeleted => 'Pipeline excluído';

  @override
  String get pipelineRun => 'Executar';

  @override
  String get pipelineRunCopies => 'Cópias';

  @override
  String get pipelineRunStart => 'Iniciar';

  @override
  String get pipelineRunStarted => 'Execução iniciada';

  @override
  String get pipelineRunAnyway => 'Executar mesmo assim';

  @override
  String pipelineRunMaxCopies(int max) {
    return 'Este servidor permite no máximo $max.';
  }

  @override
  String get pipelineEligibilityOk => 'Pronta para executar.';

  @override
  String pipelineEligibilityClassCount(int ok, int total) {
    return '$ok de $total impressoras prontas';
  }

  @override
  String get pipelineEligibilityBlocked =>
      'Nada pode assumir esta execução agora.';

  @override
  String get pipelineEligibilityAdvisory => 'Vale conferir antes de iniciar.';

  @override
  String get pipelineIssuePrinterNotSet =>
      'Este pipeline não tem impressora de destino.';

  @override
  String get pipelineIssuePrinterNotFound =>
      'A impressora de destino não existe mais.';

  @override
  String get pipelineIssuePrinterDisabled =>
      'A impressora de destino está desligada no bambuddy.';

  @override
  String get pipelineIssuePrinterOffline =>
      'A impressora de destino está offline.';

  @override
  String get pipelineIssueFilamentType => 'Tipo de filamento errado carregado.';

  @override
  String get pipelineIssueFilamentColor =>
      'O filamento carregado é de outra cor.';

  @override
  String get pipelineIssueAmsSlotMissing =>
      'O AMS tem menos slots do que este pipeline precisa.';

  @override
  String get pipelineIssueFilamentUnverified =>
      'Este preset de filamento não pode ser verificado daqui — vale confirmar manualmente.';

  @override
  String get pipelineIssueNoClassMatches =>
      'Nenhuma impressora deste modelo está cadastrada.';

  @override
  String get pipelineIssueClassNotSet =>
      'Este pipeline não tem modelo de impressora definido.';

  @override
  String pipelineIssueSlot(int n) {
    return 'Slot $n';
  }

  @override
  String pipelineIssueWantedGot(String expected, String actual) {
    return 'esperado $expected, carregado $actual';
  }

  @override
  String pipelineIssueWanted(String expected) {
    return 'esperado $expected';
  }

  @override
  String get pipelineRunsTitle => 'Execuções do pipeline';

  @override
  String get pipelineRunsEmpty => 'Nenhuma execução ainda';

  @override
  String get pipelineRunsNoneMatch =>
      'Nenhuma execução corresponde a estes filtros';

  @override
  String get pipelineRunsFilter => 'Filtrar execuções';

  @override
  String get copiesLess => 'Uma cópia a menos';

  @override
  String get copiesMore => 'Uma cópia a mais';

  @override
  String get pipelineEligible => 'Pronta';

  @override
  String get pipelineIneligible => 'Não pronta';

  @override
  String pipelineRunsFilterActive(int count) {
    return 'Filtrar execuções ($count ativos)';
  }

  @override
  String get pipelineRunsFilterAny => 'Qualquer';

  @override
  String get pipelineRunsFilterStatus => 'Status';

  @override
  String get pipelineRunsFilterStatusHint =>
      'Corresponde ao último status registrado, então uma execução ainda pode responder pela etapa anterior à atual.';

  @override
  String get pipelineRunsFilterTarget => 'Destino';

  @override
  String get pipelineRunsFilterTargetHint =>
      'Para onde o pipeline aponta agora — mudar o destino de um move todo o histórico dele.';

  @override
  String get pipelineRunsFilterPipelineHint =>
      'As execuções de um pipeline excluído não podem ser filtradas.';

  @override
  String get pipelineRunsFilterClear => 'Limpar filtros';

  @override
  String get pipelineRunsLoadMore => 'Carregar mais';

  @override
  String pipelineRunsShowingAll(int count) {
    return 'Todas as $count exibidas';
  }

  @override
  String get pipelineRunsDone => 'Concluídas';

  @override
  String get pipelineRunsClear => 'Limpar concluídas';

  @override
  String pipelineRunsCleared(int count) {
    return '$count removidas';
  }

  @override
  String get pipelineRunsClearConfirm =>
      'Remover todas as execuções concluídas desta lista?';

  @override
  String pipelineRunCopiesProgress(int done, int total) {
    return '$done de $total cópias';
  }

  @override
  String get pipelineRunCancel => 'Cancelar execução';

  @override
  String get pipelineRunCancelConfirm =>
      'Cancelar esta execução? As cópias ainda não enviadas são descartadas; o que já estiver imprimindo precisa ser parado na própria impressora.';

  @override
  String get pipelineRunCancelled => 'Execução cancelada';

  @override
  String get pipelineRunRetry => 'Repetir falhas';

  @override
  String pipelineRunRetryStarted(int count) {
    return 'Repetindo $count cópias';
  }

  @override
  String get pipelineRunOverridden =>
      'Iniciada ignorando uma verificação com falha';

  @override
  String get pipelineRunDeletedPipeline => 'Pipeline excluído';

  @override
  String pipelineRunSource(String name) {
    return 'De $name';
  }

  @override
  String pipelineRunRetryOf(int id) {
    return 'Nova tentativa da execução #$id';
  }

  @override
  String pipelineRunOnPrinter(String printer) {
    return 'Em $printer';
  }

  @override
  String pipelineRunOnClass(String model) {
    return 'Em qualquer $model';
  }

  @override
  String get pipelineStatusQueued => 'Na fila';

  @override
  String get pipelineStatusSlicing => 'Fatiando';

  @override
  String get pipelineStatusDispatching => 'Enviando';

  @override
  String get pipelineStatusInProgress => 'Imprimindo';

  @override
  String get pipelineStatusCompleted => 'Concluída';

  @override
  String get pipelineStatusFailed => 'Falhou';

  @override
  String get pipelineStatusPartial => 'Falha parcial';

  @override
  String get pipelineStatusCancelled => 'Cancelada';

  @override
  String get pipelineStatusUnknown => 'Desconhecido';

  @override
  String pipelineJobCopy(int n) {
    return 'Cópia $n';
  }

  @override
  String get pipelineJobPending => 'Pendente';

  @override
  String get pipelineJobAwaitingPrinter => 'Aguardando impressora';

  @override
  String get pipelineJobQueued => 'Na fila';

  @override
  String get pipelineJobPrinting => 'Imprimindo';

  @override
  String get pipelineJobCompleted => 'Concluída';

  @override
  String get pipelineJobFailed => 'Falhou';

  @override
  String get pipelineJobCancelled => 'Cancelada';

  @override
  String get pipelineJobUnknown => 'Desconhecida';

  @override
  String get queueFilamentMapping => 'Mapeamento de filamentos';

  @override
  String get mappingNoSlots =>
      'Sem informações de filamento para este arquivo.';

  @override
  String mappingNoAms(String printer) {
    return 'Nenhum filamento do AMS carregado em $printer.';
  }

  @override
  String get mappingPickTray => 'Selecionar slot do AMS';

  @override
  String get mappingExternalSpool => 'Bobina externa';

  @override
  String get mappingSaved => 'Mapeamento de filamentos salvo';

  @override
  String get mappingStatusReady => 'Pronto';

  @override
  String get mappingStatusColorMismatch => 'Cor diferente';

  @override
  String get mappingStatusTypeNotFound => 'Tipo não encontrado';

  @override
  String get mappingTapToChange => 'Toque em um filamento para trocar o slot';

  @override
  String get mappingExactColor => 'Cor exata';

  @override
  String mappingSameTypeOtherColor(String required, String loaded) {
    return 'Mesmo tipo, cor diferente: precisa de $required, o slot tem $loaded';
  }

  @override
  String get mappingTypeNotLoaded => 'Tipo de filamento não carregado';

  @override
  String get mappingManual => 'Escolhido manualmente';

  @override
  String mappingRequired(String name, String color) {
    return 'Necessário: $name, $color';
  }

  @override
  String get mappingUseSlicer => 'Mapeamento do fatiador';

  @override
  String get mappingUseSlicerHint =>
      'Escolher cada slot pelo mapeamento do AMS que o fatiador salvou com esta impressão, em vez de combinar por tipo e cor.';

  @override
  String get mappingReRead => 'Reler';

  @override
  String mappingFtsSameInlet(String inlet) {
    return 'Todos os filamentos desta impressão estão no Filament Track Switch IN-$inlet. Alternar entre filamentos da mesma entrada é mais lento — mova um para um AMS na outra entrada para acelerar.';
  }

  @override
  String get mappingRackPosition => 'Posição no rack';

  @override
  String get mappingRackPositionHint =>
      'Qual bico do rack imprime este filamento. As posições são numeradas como na impressora.';

  @override
  String mappingRackNeeds(String nozzle) {
    return 'Este filamento precisa de um bico $nozzle.';
  }

  @override
  String get mappingRackEmptyPosition => 'Esta posição do rack está vazia';

  @override
  String mappingRackWrongNozzle(String has, String needs) {
    return 'Tem um bico $has; este filamento precisa de $needs';
  }

  @override
  String mappingRackSlot(int position) {
    return 'R$position';
  }

  @override
  String get colorFamilyRed => 'Vermelho';

  @override
  String get colorFamilyOrange => 'Laranja';

  @override
  String get colorFamilyYellow => 'Amarelo';

  @override
  String get colorFamilyGreen => 'Verde';

  @override
  String get colorFamilyCyan => 'Ciano';

  @override
  String get colorFamilyBlue => 'Azul';

  @override
  String get colorFamilyPurple => 'Roxo';

  @override
  String get colorFamilyPink => 'Rosa';

  @override
  String get colorFamilyBrown => 'Marrom';

  @override
  String get colorFamilyWhite => 'Branco';

  @override
  String get colorFamilyLightGray => 'Cinza-claro';

  @override
  String get colorFamilyGray => 'Cinza';

  @override
  String get colorFamilyDarkGray => 'Cinza-escuro';

  @override
  String get colorFamilyBlack => 'Preto';

  @override
  String get colorFamilyClear => 'Transparente';

  @override
  String get colorFamilyUnknown => 'Desconhecida';

  @override
  String get plateClearTitle => 'A placa está limpa?';

  @override
  String get plateClearBody =>
      'Confirme que a placa está vazia antes de iniciar esta impressão.';

  @override
  String get plateClearConfirm => 'Placa limpa';

  @override
  String get plateClearAction => 'Marcar placa como limpa';

  @override
  String get plateClearBadge => 'Placa não limpa';

  @override
  String get plateClearedSnack => 'Placa marcada como limpa';

  @override
  String get plateClearNeedsOnline =>
      'Este servidor só libera a placa com a impressora conectada. Atualize o servidor para fazer isso em uma impressora desligada.';

  @override
  String get pfmTitle => 'Gerenciador de arquivos';

  @override
  String get pfmTooltip => 'Arquivos na impressora';

  @override
  String pfmStorageUsed(String size) {
    return 'Usado: $size';
  }

  @override
  String get pfmTabRoot => 'Raiz';

  @override
  String get pfmTabCache => 'Cache';

  @override
  String get pfmTabModels => 'Modelos';

  @override
  String get pfmTabTimelapse => 'Timelapse';

  @override
  String get pfmSearchHint => 'Filtrar arquivos…';

  @override
  String get pfmSortTooltip => 'Ordenar';

  @override
  String get pfmRefreshTooltip => 'Atualizar';

  @override
  String get pfmSortNameAsc => 'Nome (A–Z)';

  @override
  String get pfmSortNameDesc => 'Nome (Z–A)';

  @override
  String get pfmSortSizeLargest => 'Tamanho (maior)';

  @override
  String get pfmSortSizeSmallest => 'Tamanho (menor)';

  @override
  String get pfmSortDateNewest => 'Data (mais recente)';

  @override
  String get pfmSortDateOldest => 'Data (mais antiga)';

  @override
  String get pfmUp => 'Subir uma pasta';

  @override
  String get pfmSelectAll => 'Selecionar tudo';

  @override
  String get pfmDeselectAll => 'Desmarcar tudo';

  @override
  String pfmSelected(int count) {
    return '$count selecionados';
  }

  @override
  String get pfmEmpty => 'Esta pasta está vazia';

  @override
  String get pfmNoMatches => 'Nenhum arquivo corresponde ao filtro';

  @override
  String get pfmPrinterUnavailable =>
      'A impressora não respondeu, então não foi possível listar os arquivos';

  @override
  String get pfmDownloadTooLarge =>
      'A seleção é grande demais para o servidor compactar';

  @override
  String get pfmDownloadNoServerSpace =>
      'O servidor não tem espaço para preparar este download';

  @override
  String get pfmDownloadTookTooLong =>
      'Preparar o download demorou demais e o servidor desistiu';

  @override
  String get pfmPreparingOnServer => 'Preparando no servidor…';

  @override
  String get pfmDownloading => 'Baixando…';

  @override
  String get pfmDownloadCancelled => 'Download cancelado';

  @override
  String get pfmDownloadPrepareFailed =>
      'O servidor não conseguiu preparar este download';

  @override
  String pfmDownloadPartial(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count arquivos',
      one: 'um arquivo',
      zero: '$count arquivos',
    );
    return 'Omitidos: $_temp0 sem leitura possível na impressora';
  }

  @override
  String get pfmDownloadSaved => 'Arquivo salvo';

  @override
  String get pfmDownloadNotSaved =>
      'Não foi possível salvar o arquivo no local escolhido';

  @override
  String get pfmDownload => 'Baixar';

  @override
  String get pfmDelete => 'Excluir';

  @override
  String get pfmDeleteConfirmTitle => 'Excluir arquivos?';

  @override
  String pfmDeleteConfirmBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'arquivos',
      one: 'arquivo',
      zero: 'arquivos',
    );
    return 'Excluir $count $_temp0 da impressora permanentemente? Isso não pode ser desfeito.';
  }

  @override
  String pfmDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'arquivos excluídos',
      one: 'arquivo excluído',
      zero: 'arquivos excluídos',
    );
    return '$count $_temp0';
  }

  @override
  String get wearConnectionFailed => 'Falha na conexão';

  @override
  String get wearNoPrinters => 'Sem impressoras';

  @override
  String get wearPrinterUnavailable => 'Impressora indisponível';

  @override
  String get wearWaitingForState => 'Aguardando o estado atual';

  @override
  String get wearNoActions => 'Nenhuma ação disponível';

  @override
  String get wearClearPlate => 'Liberar placa';

  @override
  String get wearPlateCleared => 'Placa liberada';

  @override
  String get wearPlateNeedsOnline => 'Este servidor exige a impressora online';

  @override
  String get wearStarted => 'Iniciado';

  @override
  String get wearNothingQueuedHere => 'Nada na fila para esta impressora';

  @override
  String get wearPhoneUnreachable => 'Celular inacessível';

  @override
  String get wearPhoneNoResponse => 'O celular não respondeu';

  @override
  String get wearConfirm => 'Confirmar';

  @override
  String get wearAuthKey => 'Chave';

  @override
  String get wearAuthLogin => 'Login';

  @override
  String get wearSetupPhoneTitle => 'Configurar pelo celular';

  @override
  String get wearSetupPhoneBody =>
      'Abra o Bambuddy no celular pareado — o relógio usa o servidor e o login dele.';

  @override
  String get wearSetupPhoneCheck => 'Verificar de novo';

  @override
  String get wearSetupPhoneEmpty => 'Ainda nada do celular.';

  @override
  String get wearPhoneAppMissing => 'Ainda sem o app no celular?';

  @override
  String get wearPhoneAppInstall => 'Instalar no celular';

  @override
  String get wearPhoneAppOpened => 'Continue no celular';

  @override
  String get wearPhoneAppOpenFailed => 'Não foi possível alcançar o celular.';

  @override
  String get wearSetupDemo => 'Demo';

  @override
  String get wearSettingsTitle => 'Configurações';

  @override
  String get wearFromPhone => 'Do seu celular';

  @override
  String get wearFromPhoneUse => 'Usar este servidor';

  @override
  String get wearFromPhoneLater => 'Agora não';

  @override
  String get wearAuthNone => 'Sem login';

  @override
  String get wearFromPhoneWaiting => 'O celular oferece outro servidor.';

  @override
  String get wearCurrentServer => 'Servidor atual';

  @override
  String get wearOk => 'OK';

  @override
  String get commonOn => 'Ligado';

  @override
  String get commonOff => 'Desligado';

  @override
  String get commonAuto => 'Auto';

  @override
  String get queueEdit => 'Editar';

  @override
  String get queueEditTitle => 'Editar item da fila';

  @override
  String get queueEditSave => 'Salvar';

  @override
  String get queueEditSaved => 'Item da fila atualizado';

  @override
  String get queueCreateTitle => 'Imprimir';

  @override
  String get queueCreateSubmit => 'Imprimir';

  @override
  String get queueCreateAdded => 'Adicionado à fila';

  @override
  String get queueEditPrintJob => 'Trabalho de impressão';

  @override
  String get queueEditTarget => 'Destino';

  @override
  String get queueEditSpecificPrinter => 'Impressora específica';

  @override
  String get queueEditPrinter => 'Impressora';

  @override
  String queueEditAnyModel(String model) {
    return 'Qualquer $model';
  }

  @override
  String get queueEditAnyModelGeneric => 'Qualquer modelo';

  @override
  String get queueEditTargetModel => 'Modelo';

  @override
  String get queueEditTargetLocation => 'Local';

  @override
  String get queueEditAnyLocation => 'Qualquer local';

  @override
  String get queueEditMappingNeedsPrinter =>
      'Selecione uma impressora para mapear filamentos';

  @override
  String queueEditMappingSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'slots mapeados',
      one: 'slot mapeado',
      zero: 'slots mapeados',
    );
    return '$count $_temp0';
  }

  @override
  String get queueEditMappingAuto => 'Automático (sem mapeamento manual)';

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
    return 'Este trabalho imprime a placa $plate';
  }

  @override
  String get queuePlatePickTitle => 'Qual placa?';

  @override
  String queuePlateObjects(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count objetos',
      one: '1 objeto',
      zero: 'Nenhum objeto',
    );
    return '$_temp0';
  }

  @override
  String get queueEditPrintOptions => 'Opções de impressão';

  @override
  String get queueOptBedLevelling => 'Nivelamento da cama';

  @override
  String get queueOptBedLevellingDesc =>
      'Nivelar a cama automaticamente antes da impressão';

  @override
  String get queueOptFlowCali => 'Calibração de fluxo';

  @override
  String get queueOptFlowCaliDesc => 'Calibrar o fluxo de extrusão';

  @override
  String get queueOptVibrationCali => 'Calibração de vibração';

  @override
  String get queueOptVibrationCaliDesc => 'Reduzir artefatos de ringing';

  @override
  String get queueOptLayerInspect => 'Inspeção da primeira camada';

  @override
  String get queueOptLayerInspectDesc => 'Inspeção da primeira camada por IA';

  @override
  String get queueOptTimelapse => 'Timelapse';

  @override
  String get queueOptTimelapseDesc => 'Gravar vídeo timelapse';

  @override
  String get queueOptNozzleOffset => 'Calibração de offset dos bicos';

  @override
  String get queueOptNozzleOffsetDesc =>
      'Calibrar os offsets dos bicos entre extrusores';

  @override
  String get queueEditPreheat => 'Pré-aquecimento e heat soak';

  @override
  String get queueEditPreheatDesc =>
      'Aquecer a cama e a câmara antes de esta impressão começar. Segue por padrão a opção global em Configurações → Fluxo de trabalho.';

  @override
  String get queuePreheatInherit => 'Herdar';

  @override
  String get queueEditChamberTarget =>
      'Temperatura-alvo da câmara (°C, vazio = padrão do filamento)';

  @override
  String queueEditChamberTargetRange(int max) {
    return '0–$max °C';
  }

  @override
  String get queueEditWhenToPrint => 'Quando imprimir';

  @override
  String get queueScheduleAsap => 'ASAP';

  @override
  String get queueScheduleQueue => 'Fila';

  @override
  String get queueScheduleSchedule => 'Agendar';

  @override
  String get queueEditPickTime => 'Escolher data e hora';

  @override
  String get queueEditRequireManualStart => 'Exigir início manual';

  @override
  String get queueBadgeStaged => 'Preparado';

  @override
  String get queueBadgeAwaitingReview => 'Aguardando revisão';

  @override
  String get queueAwaitingReviewRefused =>
      'Este trabalho aguarda revisão: alguém que gerencia a fila precisa iniciá-lo.';

  @override
  String get queueEditAwaitingReviewNote =>
      'Sua impressão aguarda revisão: ela começa quando alguém que gerencia a fila a iniciar.';

  @override
  String get queueEditRequirePrevious =>
      'Iniciar só se a impressão anterior tiver sucesso';

  @override
  String get queueEditPowerOff => 'Desligar a impressora ao terminar';

  @override
  String get queueEditGcodeInjection =>
      'Injetar G-code de impressão automática';

  @override
  String queueEditGcodeInjectionNoSnippet(String model) {
    return 'Sem trecho de G-code para $model — nada será injetado.';
  }

  @override
  String get queueEditNoModel => 'Selecione um modelo de destino';

  @override
  String get queueEditNoPrinter => 'Selecione uma impressora';

  @override
  String get queueEditFilamentOverride => 'Substituição de filamento';

  @override
  String get queueEditFilamentOverrideDesc =>
      'Substitua filamentos opcionalmente para a atribuição por modelo. O agendador compara com os filamentos selecionados em vez dos valores originais do 3MF.';

  @override
  String get queueEditNoFilamentReqs =>
      'Nenhum requisito de filamento para este trabalho.';

  @override
  String get queueEditOriginal => 'Original';

  @override
  String queueEditSlotLabel(String slot, String type) {
    return 'Slot $slot · $type';
  }

  @override
  String get queueEditForceColorMatch => 'Forçar correspondência de cor';

  @override
  String get queueEditRackPickStale =>
      'A posição escolhida não serve mais para este filamento — escolha outra, ou a impressão é recusada ao iniciar.';

  @override
  String queueEditRackNoFit(String nozzle) {
    return 'Nenhuma posição do rack tem um bico $nozzle — instale um, ou a impressora decide sozinha.';
  }

  @override
  String get nozzleFlowStandard => 'Padrão';

  @override
  String get nozzleFlowHigh => 'Alto fluxo';

  @override
  String get bugReportMenu => 'Reportar um bug ou uma ideia';

  @override
  String get bugReportTitle => 'Reportar um bug ou uma ideia';

  @override
  String get bugReportLogScreens => 'Telas abertas e botões tocados';

  @override
  String get bugReportLogRequests =>
      'Requisições ao servidor e as respostas dele';

  @override
  String get bugReportLogService =>
      'A visualização ao vivo, e quais notificações o serviço em segundo plano enviou ou ignorou';

  @override
  String get bugReportLogErrors =>
      'Erros e falhas, inclusive os que nunca aparecem';

  @override
  String get bugReportLogSetup =>
      'Versão do app e do servidor, seu celular, seu idioma';

  @override
  String get bugReportLogNoKey => 'Sua chave de API ou senha';

  @override
  String get bugReportLogNoTyping => 'O texto digitado';

  @override
  String get bugReportLogNoAddress =>
      'O endereço do seu servidor — apenas http ou https, nome ou IP, e a porta';

  @override
  String get bugReportLogNoData =>
      'Números de série das impressoras, ou os nomes dos seus arquivos, modelos e bobinas';

  @override
  String get bugReportRequestNoData =>
      'Nada sobre as suas impressoras ou o seu celular';

  @override
  String get usersTitle => 'Usuários';

  @override
  String get usersEmpty => 'Nenhuma conta neste servidor.';

  @override
  String get usersYou => 'você';

  @override
  String get usersRoleAdmin => 'Admin';

  @override
  String get usersRoleUser => 'Usuário';

  @override
  String get usersInactive => 'Inativa';

  @override
  String get usersEmailLabel => 'E-mail';

  @override
  String get usersEmailNone => 'nenhum';

  @override
  String get usersGroupsLabel => 'Grupos';

  @override
  String get usersNoGroups => 'nenhum';

  @override
  String get usersPermissionsLabel => 'Permissões';

  @override
  String usersPermissionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count permissões',
      one: '1 permissão',
      zero: 'nenhuma',
    );
    return '$_temp0';
  }

  @override
  String get usersPermissionsUnknown => 'não informado pelo servidor';

  @override
  String get usersAuthSourceLabel => 'Login';

  @override
  String get usersAuthSourceLocal => 'Conta local';

  @override
  String get usersCreatedLabel => 'Criada';

  @override
  String get usersOwnedTitle => 'CRIADO POR ESTA CONTA';

  @override
  String get usersOwnedArchives => 'Impressões';

  @override
  String get usersOwnedQueue => 'Fila';

  @override
  String get usersOwnedLibrary => 'Arquivos';

  @override
  String get usersOwnedFailed =>
      'Não foi possível ler o que esta conta possui.';

  @override
  String get usersCreate => 'Adicionar conta';

  @override
  String get usersCreateTitle => 'Nova conta';

  @override
  String get usersEdit => 'Editar';

  @override
  String get usersEditTitle => 'Editar conta';

  @override
  String get usersDelete => 'Excluir';

  @override
  String get usersSave => 'Salvar';

  @override
  String get usersSaved => 'Conta salva';

  @override
  String get usersSaveFailed => 'Não foi possível salvar a conta.';

  @override
  String get usersDeleted => 'Conta excluída';

  @override
  String get usersFieldUsername => 'Nome de usuário';

  @override
  String get usersFieldEmail => 'E-mail (opcional)';

  @override
  String get usersFieldEmailRequired => 'E-mail';

  @override
  String get usersFieldPassword => 'Senha';

  @override
  String get usersFieldNewPassword => 'Nova senha';

  @override
  String get usersFieldConfirmPassword => 'Repita a senha';

  @override
  String get usersFieldActive => 'Ativa';

  @override
  String get usersFieldGroups => 'Grupos';

  @override
  String get usersGroupSystem => '(integrado)';

  @override
  String get usersFieldRequired => 'Preencha este campo';

  @override
  String get usersPasswordsDoNotMatch => 'As duas senhas são diferentes.';

  @override
  String get usersGroupsAdminHint =>
      'Ser membro de Administradores é o que torna uma conta admin.';

  @override
  String get usersActiveHint => 'Uma conta inativa não pode entrar.';

  @override
  String get usersEmailAdvancedHint =>
      'Este servidor envia a senha por e-mail, então precisa de um endereço.';

  @override
  String get usersPasswordMailed =>
      'O servidor escolhe a senha sozinho e a envia para este endereço. Ninguém a vê, nem mesmo quem cria a conta.';

  @override
  String get usersNoSmtpWarning =>
      'Nenhum servidor de e-mail está configurado, então essa mensagem não vai chegar — a conta seria criada com uma senha que ninguém sabe.';

  @override
  String get usersLdapPasswordNote =>
      'Esta conta entra pelo diretório (LDAP). A senha dela fica lá e não pode ser definida aqui.';

  @override
  String get usersPasswordKeepHint => 'Deixe vazio para manter a senha atual.';

  @override
  String get usersPasswordRulesHint =>
      'Pelo menos 8 caracteres, com letra maiúscula e minúscula, um dígito e um símbolo.';

  @override
  String get usersPasswordTooShort => 'Pelo menos 8 caracteres.';

  @override
  String get usersPasswordNoUppercase => 'Adicione uma letra maiúscula.';

  @override
  String get usersPasswordNoLowercase => 'Adicione uma letra minúscula.';

  @override
  String get usersPasswordNoDigit => 'Adicione um dígito.';

  @override
  String get usersPasswordNoSpecial => 'Adicione um símbolo.';

  @override
  String usersDeleteTitle(String username) {
    return 'Excluir $username?';
  }

  @override
  String get usersDeleteBody =>
      'A conta, as chaves de API e o estado de login dela são removidos. Isso não pode ser desfeito.';

  @override
  String usersDeleteOwnsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Esta conta criou $count itens',
      one: 'Esta conta criou 1 item',
    );
    return '$_temp0';
  }

  @override
  String get usersDeleteItemsToo => 'Excluir também';

  @override
  String get usersDeleteItemsTooHint =>
      'As impressões, os itens da fila e os arquivos dela são excluídos junto com a conta.';

  @override
  String get usersDeleteItemsKeepHint =>
      'As impressões, os itens da fila e os arquivos ficam, sem dono.';

  @override
  String get usersDeleteConfirm => 'Excluir';

  @override
  String get usersErrLastAdmin =>
      'Este é o último admin — o servidor mantém pelo menos um.';

  @override
  String get usersErrLastAdminDelete =>
      'O último admin não pode ser excluído — o servidor ficaria sem ninguém que possa gerenciá-lo.';

  @override
  String get usersErrLastAdminDeactivate =>
      'O último admin não pode ser desativado — o servidor ficaria sem ninguém que possa gerenciá-lo.';

  @override
  String get usersErrLastAdminRole =>
      'O último admin não pode ser rebaixado — o servidor ficaria sem ninguém que possa gerenciá-lo.';

  @override
  String get usersErrSelfDelete =>
      'Não é possível excluir a conta com a qual o login foi feito.';

  @override
  String get usersErrUsernameTaken => 'Esse nome de usuário já existe.';

  @override
  String get usersErrEmailTaken => 'Esse e-mail já está em outra conta.';

  @override
  String get usersErrLdapPassword =>
      'A senha de uma conta de diretório (LDAP) não pode ser definida aqui.';

  @override
  String get usersErrEmailRequired =>
      'Este servidor exige um e-mail para uma conta nova.';

  @override
  String get usersErrPasswordRequired =>
      'Este servidor exige uma senha para uma conta nova.';

  @override
  String get usersErrGroupsInvalid =>
      'Um dos grupos não existe mais — reabra o formulário.';

  @override
  String get groupsTitle => 'Grupos';

  @override
  String get groupsEmpty => 'Nenhum grupo neste servidor.';

  @override
  String get groupsNoDescription => 'Sem descrição';

  @override
  String get groupsSystemPill => 'Integrado';

  @override
  String get groupsSystemNote =>
      'Um grupo integrado não pode ser renomeado e o que ele concede é fixo — só os membros podem mudar.';

  @override
  String groupsMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count contas',
      one: '1 conta',
      zero: 'nenhuma conta',
    );
    return '$_temp0';
  }

  @override
  String groupsPermissionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count permissões',
      one: '1 permissão',
      zero: 'nenhuma permissão',
    );
    return '$_temp0';
  }

  @override
  String get groupsMembersHeader => 'MEMBROS';

  @override
  String get groupsNoMembers => 'Ninguém está neste grupo.';

  @override
  String get groupsAddMember => 'Adicionar membro';

  @override
  String groupsAddMemberTitle(String group) {
    return 'Adicionar a $group';
  }

  @override
  String get groupsEveryoneIsIn => 'Todas as contas já estão neste grupo.';

  @override
  String get groupsRemoveMember => 'Remover';

  @override
  String groupsRemoveMemberQuestion(String username, String group) {
    return 'Remover $username de $group?';
  }

  @override
  String get groupsRemoveMemberBody =>
      'A conta permanece e perde o que este grupo concedia.';

  @override
  String get groupsCreate => 'Novo grupo';

  @override
  String get groupsCreateTitle => 'Novo grupo';

  @override
  String get groupsEditTitle => 'Editar grupo';

  @override
  String get groupsDelete => 'Excluir grupo';

  @override
  String get groupsSaved => 'Grupo salvo';

  @override
  String get groupsDeleted => 'Grupo excluído';

  @override
  String groupsDeleteQuestion(String group) {
    return 'Excluir $group?';
  }

  @override
  String get groupsDeleteBody =>
      'As permissões que ele concede desaparecem com ele.';

  @override
  String groupsDeleteBodyWithMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count contas estão nele e permanecem — só perdem o que este grupo concedia.',
      one:
          '1 conta está nele e permanece — só perde o que este grupo concedia.',
    );
    return '$_temp0';
  }

  @override
  String get groupsFieldName => 'Nome';

  @override
  String get groupsFieldDescription => 'Para que serve';

  @override
  String get groupsSystemFormNote =>
      'Um grupo integrado: o nome e as permissões são fixos no servidor. Só a descrição pode ser alterada aqui.';

  @override
  String get groupsPermissionsHeader => 'PERMISSÕES';

  @override
  String groupsPermissionsSelected(int count) {
    return '$count selecionadas';
  }

  @override
  String get groupsAdvancedPermissions => 'Administração do servidor';

  @override
  String get groupsAdvancedHint =>
      'Usuários, chaves de API, configurações, backups — tudo para o que o app não tem tela própria.';

  @override
  String get serverSettingsMenu => 'Configurações do servidor';

  @override
  String get serverSettingsTitle => 'Configurações do servidor';

  @override
  String get serverSettingsQueueSubtitle =>
      'Agendamento, pré-aquecimento, manter a cama aquecida entre impressões e perguntar como as impressões saíram';

  @override
  String get serverSettingsMaintenanceSubtitle =>
      'Tipos de tarefa e intervalos por impressora';

  @override
  String get serverSettingsAdminSubtitle => 'Contas, grupos e chaves de API';

  @override
  String get serverSettingsCloudSubtitle =>
      'A conta Bambu usada pelo servidor nos downloads';

  @override
  String get queueSettingsTitle => 'Fila e pré-aquecimento';

  @override
  String get queueSettingsReadOnlyApiKey =>
      'Uma chave de API nunca pode gravar configurações do servidor. Entre com uma conta para alterá-las.';

  @override
  String get queueSettingsReadOnlyPermission =>
      'Esta conta pode ler essas configurações, mas não alterá-las.';

  @override
  String get queueSettingsUnavailable =>
      'Este servidor não informa nenhuma dessas configurações. Ou ele é mais antigo que elas, ou não foi possível lê-las — puxe para baixo para tentar novamente.';

  @override
  String get queueSettingsQueueHeader => 'Fila';

  @override
  String get queueSettingsPlateClearTitle => 'Confirmar que a placa está vazia';

  @override
  String get queueSettingsPlateClearDesc =>
      'Após uma impressão, a impressora espera que alguém confirme que a placa está vazia.';

  @override
  String get queueSettingsShortestFirstTitle => 'Trabalho mais curto primeiro';

  @override
  String get queueSettingsShortestFirstDesc =>
      'Pega o trabalho mais curto em espera, em vez do que espera há mais tempo.';

  @override
  String queueSettingsMaxUploads(int count) {
    return 'Arquivos enviados ao mesmo tempo: $count';
  }

  @override
  String get queueSettingsPreheatHeader => 'Pré-aquecimento';

  @override
  String get queueSettingsPreheatTitle => 'Pré-aquecer antes de um trabalho';

  @override
  String get queueSettingsPreheatDesc =>
      'Aquece a câmara antes do envio do arquivo. Um único trabalho da fila pode anulá-lo.';

  @override
  String queueSettingsPreheatMaxWait(String duration) {
    return 'Limite de espera da câmara: $duration';
  }

  @override
  String queueSettingsPreheatSoak(String duration) {
    return 'Heat soak após atingir a temperatura: $duration';
  }

  @override
  String get queueSettingsNoSoak => 'sem heat soak';

  @override
  String get queueSettingsPreheatOffNote =>
      'O pré-aquecimento está desativado, então as configurações abaixo não alteram nada.';

  @override
  String get queueSettingsKeepWarmHeader => 'Manter quente';

  @override
  String get queueSettingsKeepWarmTitle =>
      'Manter a cama aquecida entre impressões';

  @override
  String get queueSettingsKeepWarmDesc =>
      'Até alguém retirar a impressão pronta, a cama continua quente — assim o próximo trabalho com câmara aquecida não começa do frio. Ignorado para PLA e PETG.';

  @override
  String queueSettingsKeepWarmTemp(int temp) {
    return 'Temperatura da cama usada para aquecer a câmara: $temp °C';
  }

  @override
  String queueSettingsKeepWarmMax(String duration) {
    return 'Tempo máximo com a cama aquecida: $duration';
  }

  @override
  String get queueSettingsMaxUploadsDesc =>
      'Antes de um trabalho da fila começar, o arquivo é enviado à impressora por FTP, o que pode levar minutos. Este é o número dessas transferências que rodam ao mesmo tempo — só faz diferença com várias impressoras.';

  @override
  String get queueSettingsPreheatMaxWaitDesc =>
      'Uma X1C ou P2S não tem aquecedor de câmara — a câmara aquece a partir da cama, o que pode levar de 15 a 30 minutos. Depois desse limite, a fila para de esperar e passa para o heat soak.';

  @override
  String get queueSettingsPreheatSoakDesc =>
      'Tempo extra na temperatura depois que a câmara a atinge, ou depois que a espera acima se esgota. Zero ignora essa etapa.';

  @override
  String get queueSettingsKeepWarmTempDesc =>
      '90 mantém a câmara quente em uma impressora fechada e aciona aquecedores de câmara adicionais, que normalmente ligam com a cama em 80. Uma temperatura de cama mais alta vinda do arquivo sempre prevalece.';

  @override
  String get queueSettingsKeepWarmMaxDesc =>
      'Defina quanto tempo, de forma realista, leva para chegar até a impressora. Curto demais só custa à próxima impressão um heat soak a frio; sem limite, uma placa não esvaziada manteria a cama quente indefinidamente.';

  @override
  String get queueSettingsKeepWarmOffNote =>
      'Manter quente está desativado. A temperatura da cama acima ainda vale para o pré-aquecimento.';

  @override
  String get adminTitle => 'Administração';

  @override
  String adminSignedInAs(String username) {
    return 'Conectado como $username';
  }

  @override
  String get adminUsersSubtitle => 'Quem tem conta e o que cada um pode fazer';

  @override
  String get adminGroupsSubtitle => 'Conjuntos de permissões e quem os possui';

  @override
  String get adminApiKeysSubtitle =>
      'Credenciais para tudo o que não é este app';

  @override
  String get apiKeysTitle => 'Chaves de API';

  @override
  String get apiKeysEmpty => 'Nenhuma chave foi emitida.';

  @override
  String get apiKeysCreate => 'Nova chave';

  @override
  String get apiKeysCreateTitle => 'Nova chave de API';

  @override
  String get apiKeysEditTitle => 'Editar chave';

  @override
  String get apiKeysSaved => 'Chave salva';

  @override
  String get apiKeysRevoke => 'Revogar';

  @override
  String get apiKeysRevoked => 'Chave revogada';

  @override
  String apiKeysRevokeQuestion(String name) {
    return 'Revogar $name?';
  }

  @override
  String get apiKeysRevokeBody =>
      'Tudo o que usa esta chave deixa de funcionar na hora. Não dá para desfazer — seria preciso emitir uma nova chave.';

  @override
  String apiKeysLastUsed(String date) {
    return 'último uso $date';
  }

  @override
  String get apiKeysNeverUsed => 'nunca usada';

  @override
  String get apiKeysDisabled => 'Desligada';

  @override
  String get apiKeysExpired => 'Expirada';

  @override
  String apiKeysExpiresOn(String date) {
    return 'até $date';
  }

  @override
  String apiKeysPrinterLimited(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impressoras',
      one: '1 impressora',
    );
    return '$_temp0';
  }

  @override
  String get apiKeysLegacy => 'Sem proprietário';

  @override
  String get apiKeysFieldName => 'Nome';

  @override
  String get apiKeysFieldNameHint =>
      'O que usa esta chave — \"Home Assistant\", \"SpoolBuddy\".';

  @override
  String get apiKeysFieldEnabled => 'Ativa';

  @override
  String get apiKeysFieldEnabledHint =>
      'Desativar faz a chave parar de funcionar sem excluí-la.';

  @override
  String get apiKeysScopesHeader => 'O QUE ELA PODE FAZER';

  @override
  String get apiKeysScopesHint =>
      'Uma chave nunca pode gerenciar contas, grupos, chaves ou configurações — o servidor recusa isso a qualquer chave.';

  @override
  String get apiKeysPrintersHeader => 'IMPRESSORAS';

  @override
  String get apiKeysAllPrinters => 'Todas as impressoras';

  @override
  String get apiKeysAllPrintersHint =>
      'Desligado: escolha quais impressoras esta chave pode controlar.';

  @override
  String get apiKeysExpiryHeader => 'EXPIRAÇÃO';

  @override
  String get apiKeysNoExpiry => 'Não expira';

  @override
  String get apiKeysExpiryHint =>
      'Toque para escolher uma data após a qual a chave deixa de funcionar.';

  @override
  String get apiKeysExpiryClear => 'Sem expiração';

  @override
  String get apiKeysCreatedTitle => 'Chave criada';

  @override
  String get apiKeysCreatedWarning =>
      'Copie agora. O servidor guarda só um hash — esta é a última vez que ela pode ser exibida.';

  @override
  String get apiKeysCopy => 'Copiar';

  @override
  String get apiKeysCopied => 'Chave copiada';

  @override
  String get apiKeysCreatedDone => 'Pronto';

  @override
  String get apiKeyScopeRead => 'Ler status';

  @override
  String get apiKeyScopeReadHint =>
      'Impressoras, fila, Arquivo, biblioteca, estatísticas — somente leitura.';

  @override
  String get apiKeyScopeQueue => 'Fila';

  @override
  String get apiKeyScopeControl => 'Controlar impressoras';

  @override
  String get apiKeyScopeControlHint =>
      'Pausar, parar, temperaturas, AMS, tomadas inteligentes.';

  @override
  String get apiKeyScopeLibrary => 'Arquivos';

  @override
  String get apiKeyScopeInventory => 'Filamentos';

  @override
  String get apiKeyScopeMaintenance => 'Manutenção';

  @override
  String get apiKeyScopeArchives => 'Arquivo';

  @override
  String get apiKeyScopeProjects => 'Projetos';

  @override
  String get apiKeyScopeCloud => 'Bambu Cloud';

  @override
  String get apiKeyScopeCloudHint =>
      'Lê a nuvem em nome da conta que cria a chave. Exige autenticação ativada no servidor.';

  @override
  String get apiKeyScopeEnergy => 'Preço da energia';

  @override
  String get apiKeyScopeEnergyHint =>
      'O único valor de configuração que uma chave pode gravar — para tarifa dinâmica.';

  @override
  String get apiKeyScopeNotifications => 'Enviar notificações';

  @override
  String get apiKeyScopeNotificationsHint =>
      'Permite que outro app publique uma mensagem nos canais de notificação que aceitam mensagens de apps conectados. O proprietário da chave também precisa de permissão para gerenciar notificações.';

  @override
  String get printLogTitle => 'Registro de impressões';

  @override
  String get printLogSearchHint => 'Pesquisar execuções';

  @override
  String get printLogEmpty => 'Nenhuma execução registrada ainda';

  @override
  String get printLogNoMatches => 'Nenhuma execução corresponde aos filtros';

  @override
  String get printLogLoadFailed =>
      'Não foi possível carregar o registro de impressões';

  @override
  String get printLogFilters => 'Filtros';

  @override
  String get printLogFilterPrinter => 'Impressora';

  @override
  String get printLogFilterUser => 'Usuário';

  @override
  String get printLogFilterStatus => 'Status';

  @override
  String get printLogFilterDates => 'Período';

  @override
  String get printLogAnyPrinter => 'Qualquer impressora';

  @override
  String get printLogAnyUser => 'Qualquer pessoa';

  @override
  String get printLogAnyStatus => 'Qualquer status';

  @override
  String get printLogNoUser => 'Sem usuário';

  @override
  String get printLogOrphan => 'Arquivo excluído';

  @override
  String printLogShowing(int loaded, int total) {
    return '$loaded de $total';
  }

  @override
  String get printLogLoadMore => 'Carregar mais';

  @override
  String get printLogSort => 'Ordenar por';

  @override
  String get printLogSortDate => 'Data';

  @override
  String get printLogSortName => 'Nome';

  @override
  String get printLogSortPrinter => 'Impressora';

  @override
  String get printLogSortUser => 'Usuário';

  @override
  String get printLogSortStatus => 'Status';

  @override
  String get printLogSortDuration => 'Duração';

  @override
  String get printLogSortFilament => 'Filamento usado';

  @override
  String get printLogSortCost => 'Custo';

  @override
  String get printLogSortEnergy => 'Energia';

  @override
  String get printLogSortDirection => 'Direção';

  @override
  String get printLogSortDescending => 'Decrescente';

  @override
  String get printLogSortAscending => 'Crescente';

  @override
  String get printLogStatusCompleted => 'Concluído';

  @override
  String get printLogStatusFailed => 'Falhou';

  @override
  String get printLogStatusStopped => 'Parado';

  @override
  String get printLogStatusCancelled => 'Cancelado';

  @override
  String get printLogStatusSkipped => 'Ignorado';

  @override
  String get printLogStatusAborted => 'Abortado';

  @override
  String printLogEnergy(String value) {
    return '$value kWh';
  }

  @override
  String get printLogClassifyTitle => 'Classificar esta execução';

  @override
  String get printLogDetailStarted => 'Início';

  @override
  String get printLogDetailFinished => 'Fim';

  @override
  String get printLogDetailDuration => 'Duração';

  @override
  String get printLogDetailFilament => 'Filamento';

  @override
  String get printLogDetailCost => 'Custo';

  @override
  String get printLogDetailEnergy => 'Energia';

  @override
  String get printLogFailureCause => 'Causa da falha';

  @override
  String get printLogNoClassification => 'Sem classificação';

  @override
  String get printLogStatusLabel => 'Status';

  @override
  String get printLogCountsAsFailure =>
      'Contada como falha — esta execução e a causa dela aparecem na análise de falhas.';

  @override
  String get printLogNotCountedAsFailure =>
      'Não contada como falha, então a causa fica fora da análise de falhas.';

  @override
  String printLogStatusOneWay(String status) {
    return 'Este servidor não consegue gravar “$status” de volta. Alterado, ele se perde de vez.';
  }

  @override
  String get printLogSave => 'Salvar';

  @override
  String get printLogSaveFailed => 'Não foi possível salvar a classificação';

  @override
  String get printLogDelete => 'Excluir execução';

  @override
  String get printLogDeleteTitle => 'Excluir esta execução?';

  @override
  String get printLogDeleteBody =>
      'Ela sai do registro, e o filamento, o custo e o tempo dela saem das estatísticas. O Arquivo para o qual ela aponta permanece.';

  @override
  String get printLogDeleteFailed => 'Não foi possível excluir a execução';

  @override
  String get printLogClear => 'Limpar registro de impressões';

  @override
  String get printLogClearTitle => 'Limpar todo o registro de impressões?';

  @override
  String printLogClearBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Todas as $count execuções saem',
      one: 'A única execução do registro sai',
      zero: 'Todas as $count execuções saem',
    );
    return '$_temp0 — de todos, não só as suas — e o filamento, o custo e o tempo delas saem das estatísticas. O Arquivo e a fila ficam intactos. Isso não pode ser desfeito.';
  }

  @override
  String get printLogClearBodyFiltered =>
      'Todas as execuções do registro saem — de todos, não só as suas, e o filtro ativo não restringe isso — e o filamento, o custo e o tempo delas saem das estatísticas. O Arquivo e a fila ficam intactos. Isso não pode ser desfeito.';

  @override
  String printLogCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count execuções excluídas',
      one: '$count execução excluída',
      zero: '$count execuções excluídas',
    );
    return '$_temp0';
  }

  @override
  String get printLogClearFailed =>
      'Não foi possível limpar o registro de impressões';

  @override
  String get failureReasonAdhesion => 'Falha de adesão';

  @override
  String get failureReasonSpaghetti => 'Espaguete / impressão solta';

  @override
  String get failureReasonLayerShift => 'Deslocamento de camada';

  @override
  String get failureReasonCloggedNozzle => 'Bico entupido';

  @override
  String get failureReasonFilamentRunout => 'Fim do filamento';

  @override
  String get failureReasonWarping => 'Empenamento';

  @override
  String get failureReasonStringing => 'Fios';

  @override
  String get failureReasonUnderExtrusion => 'Subextrusão';

  @override
  String get failureReasonPowerFailure => 'Falha de energia';

  @override
  String get failureReasonUserCancelled => 'Cancelado pelo usuário';

  @override
  String get failureReasonOther => 'Outro';

  @override
  String get failureReasonUnknown => 'Desconhecido';

  @override
  String get appSettingsMenu => 'Configurações do app';

  @override
  String get appSettingsTitle => 'Configurações do app';

  @override
  String get appearanceTitle => 'Aparência';

  @override
  String get appearanceAccent => 'Cor de destaque';

  @override
  String get appearanceAccentBambuddy => 'Verde Bambuddy';

  @override
  String get appearanceAccentSystem => 'Sistema (Material You)';

  @override
  String get appearanceAccentBlue => 'Azul';

  @override
  String get appearanceAccentPurple => 'Roxo';

  @override
  String get appearanceAccentOrange => 'Laranja';

  @override
  String get appearanceAccentPink => 'Rosa';

  @override
  String get appearanceAccentGraphite => 'Grafite';

  @override
  String get appearanceMode => 'Tema';

  @override
  String get appearanceModeSystem => 'Sistema';

  @override
  String get appearanceModeLight => 'Claro';

  @override
  String get appearanceModeDark => 'Escuro';

  @override
  String get appSettingsPhone => 'Celular';

  @override
  String get appSettingsLabelPrinter => 'Impressora';

  @override
  String get watchSettingsTitle => 'Relógio';

  @override
  String get watchThemeFromFace => 'Tema do mostrador do relógio';

  @override
  String get watchThemeFromFaceDesc =>
      'Wear OS 6 ou posterior. Quando o mostrador não fornece cores, o relógio usa o tema do celular.';

  @override
  String get watchThemeFromPhone => 'Tema do celular';

  @override
  String get watchThemeFromPhoneDesc => 'A mesma cor de destaque deste app.';

  @override
  String get appSettingsNotificationsSubtitle =>
      'Quais eventos enviam uma notificação, e com quais limites';

  @override
  String get collapsePrinterCardsTitle => 'Cartões de impressora recolhidos';

  @override
  String get collapsePrinterCardsDesc =>
      'Os cartões abrem mostrando apenas o nome, o status e o progresso da impressão. Qualquer cartão ainda pode ser expandido.';

  @override
  String get printerCardExpand => 'Expandir cartão';

  @override
  String get printerCardCollapse => 'Recolher cartão';

  @override
  String get ordersTitle => 'Pedidos em lote';

  @override
  String get ordersEmpty => 'Nenhum pedido em lote com este status.';

  @override
  String get ordersFilterActive => 'Ativos';

  @override
  String get ordersFilterCompleted => 'Concluídos';

  @override
  String get ordersFilterCancelled => 'Cancelados';

  @override
  String get ordersFilterAll => 'Todos';

  @override
  String get ordersStatusActive => 'Ativo';

  @override
  String get ordersStatusCompleted => 'Concluído';

  @override
  String get ordersStatusCancelled => 'Cancelado';

  @override
  String get ordersStatusUnknown => 'Status desconhecido';

  @override
  String get ordersGroupingOnly => 'Apenas agrupamento';

  @override
  String ordersBy(String name) {
    return 'Adicionado por $name';
  }

  @override
  String ordersDue(String date) {
    return 'Prazo: $date';
  }

  @override
  String ordersProgress(int completed, int total) {
    return '$completed de $total concluídas';
  }

  @override
  String ordersPrinting(int count) {
    return '$count imprimindo';
  }

  @override
  String ordersPending(int count) {
    return '$count em espera';
  }

  @override
  String ordersFailed(int count) {
    return '$count com falha';
  }

  @override
  String ordersOwed(int count) {
    return 'faltam $count';
  }

  @override
  String ordersCostSoFar(String amount) {
    return '$amount até agora';
  }

  @override
  String ordersStrandedNotice(int runs, int owed) {
    return '$runs das $owed execuções que faltam não podem ser enfileiradas: enfileire a placa uma vez a partir do arquivo.';
  }

  @override
  String get ordersStrandedPlate =>
      'Enfileire esta placa uma vez a partir do arquivo';

  @override
  String ordersPlateProgress(int completed, int target) {
    return '$completed de $target';
  }

  @override
  String get ordersWholeFile => 'Arquivo inteiro';

  @override
  String ordersDispatchRemaining(int count) {
    return 'Enfileirar restantes ($count)';
  }

  @override
  String get ordersDispatchPlate => 'Enfileirar restantes';

  @override
  String ordersDispatched(String name) {
    return 'Execuções restantes de $name enfileiradas';
  }

  @override
  String get ordersCancel => 'Cancelar pedido';

  @override
  String get ordersCancelTitle => 'Cancelar este pedido?';

  @override
  String get ordersCancelBody =>
      'As execuções que ainda esperam na fila são canceladas, e o pedido deixa de exigir o que ainda não produziu. Uma impressão que já está em andamento continua.';

  @override
  String get ordersCancelled => 'Pedido cancelado';

  @override
  String get ordersUngroup => 'Desagrupar';

  @override
  String get ordersUngroupTitle => 'Desagrupar este lote?';

  @override
  String get ordersUngroupBody =>
      'Os itens dele permanecem na fila como trabalhos separados.';

  @override
  String get ordersUngroupOrderBody =>
      'Os itens dele permanecem na fila como trabalhos separados. Quando nenhum deles restar, o pedido é excluído junto com as metas e o progresso; itens de outros usuários que esta conta não pode alterar o mantêm vivo.';

  @override
  String ordersUngrouped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens desagrupados',
      one: '1 item desagrupado',
      zero: 'Nada para desagrupar',
    );
    return '$_temp0';
  }

  @override
  String ordersErrStranded(String plates) {
    return 'Não resta nenhuma execução enfileirada ou concluída de $plates da qual copiar as configurações. Enfileire a placa uma vez a partir do arquivo e depois enfileire o resto por aqui.';
  }

  @override
  String get ordersErrCancelled => 'Este pedido está cancelado.';

  @override
  String get ordersErrGone => 'Este pedido não existe mais.';

  @override
  String queueInBatch(String name) {
    return 'Lote: $name';
  }

  @override
  String get orderEditTitle => 'Editar pedido';

  @override
  String get orderEditSave => 'Salvar';

  @override
  String get orderEditName => 'Nome';

  @override
  String get orderEditErrName => 'O pedido precisa de um nome.';

  @override
  String get orderEditDue => 'Prazo';

  @override
  String get orderEditDueNone => 'Sem prazo';

  @override
  String get orderEditDueHint =>
      'O servidor pode alterar um prazo, mas não removê-lo.';

  @override
  String get orderEditProject => 'Projeto';

  @override
  String get orderEditProjectNone => 'Sem projeto';

  @override
  String get orderEditProjectHint =>
      'O servidor pode mover um pedido para outro projeto, mas não tirá-lo de um.';

  @override
  String get orderEditNotes => 'Notas';

  @override
  String get orderEditTargets => 'Execuções por placa';

  @override
  String get orderEditTargetsHint =>
      'Reduzir uma meta não cancela execuções já enfileiradas; 0 marca uma placa como desnecessária.';

  @override
  String orderEditPlateDone(int count) {
    return 'Concluídas até agora: $count';
  }

  @override
  String get orderEditSaved => 'Pedido salvo';

  @override
  String get orderEditErrNothingAsked =>
      'Pelo menos uma placa precisa de uma meta acima de 0.';

  @override
  String get orderEditErrProject => 'Esse projeto não existe mais.';

  @override
  String get ordersEdit => 'Editar';

  @override
  String get ordersReopen => 'Reabrir pedido';

  @override
  String get ordersReopened => 'Pedido reaberto';

  @override
  String get ordersGroup => 'Agrupar itens da fila';

  @override
  String get ordersGroupName => 'Nome do lote';

  @override
  String get ordersGroupHint =>
      'Escolha pelo menos dois trabalhos em espera que ainda não estejam em um lote.';

  @override
  String get ordersGroupEmpty =>
      'Nada para agrupar: menos de dois trabalhos em espera estão fora de um lote.';

  @override
  String get ordersGroupConfirm => 'Agrupar';

  @override
  String ordersGrouped(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trabalhos agrupados como $name',
      one: '1 trabalho agrupado como $name',
    );
    return '$_temp0';
  }

  @override
  String ordersPlateDispatched(String plate, String name) {
    return 'Execuções restantes de $plate ($name) enfileiradas';
  }

  @override
  String get queueEditCopies => 'Cópias';

  @override
  String get queueEditCopiesHint => 'As cópias são enfileiradas como um lote.';

  @override
  String get queueEditCopiesOrder =>
      'Isto vira um pedido: uma cópia que falhou pode ser enfileirada de novo em Pedidos em lote.';

  @override
  String get ordersGroupedNone => 'Nenhum trabalho pôde ser agrupado.';

  @override
  String get orderEditTargetLess => 'Uma execução a menos';

  @override
  String get orderEditTargetMore => 'Uma execução a mais';

  @override
  String get queueEditOrderRefused =>
      'Não foi possível criar o pedido, então as cópias foram enfileiradas como um lote simples.';

  @override
  String get inventoryQuantityLess => 'Uma bobina a menos para adicionar';

  @override
  String get inventoryQuantityMore => 'Mais uma bobina para adicionar';

  @override
  String get outcomeGoodPart => 'Peça boa';

  @override
  String get outcomeRejected => 'Rejeitada';

  @override
  String get outcomeAwaiting => 'Aguardando veredito';

  @override
  String get outcomeNotRecorded => 'Nenhum veredito registrado';

  @override
  String get outcomeSourceDialog => 'Registrado no app.';

  @override
  String get outcomeSourceLink => 'Registrado com um link de um toque.';

  @override
  String get outcomeSourcePlateClear =>
      'Registrado quando a placa foi esvaziada.';

  @override
  String get outcomeSourcePrinterCard =>
      'Registrado pelo cartão da impressora.';

  @override
  String get outcomeSourceApi => 'Registrado pela API.';

  @override
  String get outcomeSourceReaction => 'Registrado com uma reação no chat.';

  @override
  String get outcomeTitle => 'Como saiu a impressão?';

  @override
  String get outcomeGood => 'Boa';

  @override
  String get outcomeReject => 'Rejeitar';

  @override
  String get outcomeLater => 'Perguntar depois';

  @override
  String get outcomeClear => 'Limpar veredito';

  @override
  String get outcomeRejectReason => 'Motivo da rejeição (opcional)';

  @override
  String get outcomeNoReason => 'Sem motivo';

  @override
  String get outcomeSaveReject => 'Salvar';

  @override
  String get outcomeRejectAndReprint => 'Imprimir de novo';

  @override
  String get outcomeSavedGood => 'Marcada como peça boa';

  @override
  String get outcomeSavedReject => 'Marcada como rejeitada';

  @override
  String get outcomeCleared => 'Veredito removido';

  @override
  String get outcomeUnsupported =>
      'O servidor não armazenou o veredito. Atualize o servidor para registrar os resultados das impressões.';

  @override
  String get queueOptConfirmOutcome => 'Perguntar o resultado';

  @override
  String get queueOptConfirmOutcomeDesc =>
      'Perguntar se a impressão saiu bem depois de concluída';

  @override
  String get queueSettingsOutcomeHeader => 'Resultado da impressão';

  @override
  String get queueSettingsOutcomeDefaultTitle =>
      'Perguntar o resultado nas novas impressões';

  @override
  String get queueSettingsOutcomeDefaultDesc =>
      'Os novos trabalhos perguntam pelo resultado por padrão — no formulário de impressão, onde cada trabalho ainda pode mudar isso, e onde não há formulário, como ao adicionar vários arquivos à fila de uma vez ou em uma execução de pipeline.';

  @override
  String get queueSettingsOutcomeExternalTitle =>
      'Perguntar também sobre impressões iniciadas em outro lugar';

  @override
  String get queueSettingsOutcomeExternalDesc =>
      'Uma impressão iniciada na impressora, no Bambu Studio ou no Bambu Handy que o Bambuddy arquiva também recebe a pergunta de resultado.';

  @override
  String get queueSettingsOutcomePlateClearTitle =>
      'Contar uma impressão sem resposta como boa quando a placa for confirmada como vazia';

  @override
  String get queueSettingsOutcomePlateClearDesc =>
      'Quando alguém confirma que a placa está vazia — ou, com essa confirmação desativada, quando o próximo trabalho da fila é enviado a esta impressora — uma impressão concluída ainda sem veredito é registrada como peça boa. Um link de notificação aberto depois disso só mostra o que foi registrado.';

  @override
  String get notifEvtOutcome => 'Pergunta de resultado';

  @override
  String get notifEvtOutcomeDesc =>
      'Quando uma impressão que pede o resultado é concluída — responda Boa ou Rejeitar pela notificação';

  @override
  String get notifEvtBilling => 'Problemas de cobrança';

  @override
  String get notifEvtBillingDesc =>
      'Quando o servidor interrompe uma impressão não autorizada ou não consegue cobrar uma concluída';

  @override
  String get notifBillingKillTitle => 'Impressão não autorizada interrompida';

  @override
  String notifBillingKillBody(String printer, String filename) {
    return 'A trava de segurança da cobrança interrompeu uma impressão não autorizada em $printer: $filename';
  }

  @override
  String get notifBillingChargeTitle => 'Falha na cobrança';

  @override
  String notifBillingChargeBody(String printer, String filename) {
    return 'Falha na cobrança de $filename em $printer. A reserva do orçamento foi mantida; verifique os logs do servidor.';
  }

  @override
  String get notifBillingUnknownFile => 'arquivo desconhecido';

  @override
  String outcomeNotifTitle(String name) {
    return 'Como saiu $name?';
  }

  @override
  String get outcomeNotifBody =>
      'Responda aqui, ou toque para ver primeiro a foto do final.';

  @override
  String get queueOptConfirmOutcomeSticky =>
      'Esta impressão já pede o resultado, e toda reimpressão dela também';

  @override
  String get wallModeTitle => 'Modo parede';

  @override
  String get wallModeExit => 'Sair do modo parede';

  @override
  String get wallKeepAwakeTitle => 'Manter tela ativa';

  @override
  String get wallKeepAwakeDesc =>
      'A tela fica ligada enquanto o modo parede estiver aberto. Desativado, vale o tempo limite de tela do próprio dispositivo.';

  @override
  String get wallPanelFarm => 'Farm';

  @override
  String get wallPanelSettings => 'Configurações';

  @override
  String get wallPanelExpand => 'Expandir painel';

  @override
  String get wallPanelCollapse => 'Recolher painel';

  @override
  String get wallErrorsTitle => 'Erros';

  @override
  String get wallNoFaults => 'Nenhum erro ativo';

  @override
  String wallQueueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count na fila',
      one: '1 na fila',
    );
    return '$_temp0';
  }

  @override
  String get wallLivePaused => 'Transmissão pausada';

  @override
  String get wallLiveCameraTitle => 'Câmera ao vivo';

  @override
  String get wallLiveCameraDesc =>
      'Desativado mostra apenas o status de cada impressora e não abre nenhuma transmissão de câmera.';

  @override
  String get wallPrintersTitle => 'Impressoras na parede';

  @override
  String get wallAllHidden =>
      'Todas as impressoras estão ocultas desta parede — mostre-as nas configurações.';

  @override
  String get controllerTitle => 'Controle';

  @override
  String get controllerExit => 'Sair do controle';

  @override
  String get controllerSwitchPrinter => 'Trocar de impressora';

  @override
  String get controllerTabOverview => 'Visão geral';

  @override
  String get controllerPrinterGone =>
      'Esta impressora não está mais no servidor.';

  @override
  String get controllerLiveBadge => 'AO VIVO';

  @override
  String get controllerPreviewBadge => 'PRÉVIA DO ARQUIVO';

  @override
  String get controllerNoPreview => 'Sem prévia';

  @override
  String get controllerPower => 'Energia';

  @override
  String get controllerTabHeat => 'Aquecimento';

  @override
  String get controllerNoChamberHeater => 'Sem aquecedor de câmara';

  @override
  String get controllerMoveLocked =>
      'Os eixos ficam travados durante uma impressão';

  @override
  String get controllerTabFilament => 'Filamento';

  @override
  String get controllerTabFiles => 'Arquivos';

  @override
  String get controllerTabPrints => 'Impressões';

  @override
  String controllerQueueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trabalhos',
      one: '1 trabalho',
      zero: 'Nenhum trabalho',
    );
    return '$_temp0';
  }

  @override
  String get controllerQueueEmpty => 'Nenhum trabalho aguarda esta impressora';

  @override
  String get controllerQueueCrossModel =>
      'Este trabalho tem impressoras alternativas e começa na primeira que estiver livre.';

  @override
  String get controllerQueueNoStart =>
      'Esta conta não pode iniciar este trabalho.';

  @override
  String get controllerArchiveEmpty => 'Nada impresso nesta impressora ainda';

  @override
  String get controllerArchiveLoadingMore =>
      'Carregando impressões mais antigas…';

  @override
  String get controllerFileNotSliced => 'Não fatiado';

  @override
  String get controllerFileReasonNotSliced =>
      'Somente arquivos fatiados podem ser impressos.';

  @override
  String controllerFileReasonModel(String model) {
    return 'Fatiado para $model. Esta impressora não pode usá-lo.';
  }

  @override
  String get controllerFilesReadOnly => 'Esta pasta é somente leitura.';

  @override
  String get controllerPrintTitle => 'Configurar impressão';

  @override
  String get controllerPrintNow => 'Agora';

  @override
  String get controllerPrintNowAction => 'Imprimir agora';

  @override
  String controllerPrintAutoMatched(String printer) {
    return 'Correspondência automática com $printer';
  }

  @override
  String get controllerPrintManualMapping => 'Mapeamento manual';

  @override
  String get controllerPrintResetMapping => 'Voltar ao automático';

  @override
  String get controllerPrintNotLoaded => 'Não carregado';

  @override
  String controllerPrintUnmapped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filamentos sem slot correspondente',
      one: '1 filamento sem slot correspondente',
      zero: '$count filamentos sem slot correspondente',
    );
    return '$_temp0';
  }

  @override
  String get controllerPrintBusy =>
      'A impressora está ocupada. O trabalho começa quando ela estiver livre.';

  @override
  String get controllerPrintOffline =>
      'A impressora está offline. O trabalho espera até ela voltar.';

  @override
  String get controllerPrintJob => 'Trabalho';

  @override
  String get controllerPrintOptions => 'Opções';

  @override
  String get controllerPrintMore => 'Mais';

  @override
  String get controllerPrintMoreTitle => 'Mais opções';

  @override
  String controllerPrintCostCenter(String name) {
    return 'Centro de custo: $name';
  }

  @override
  String get controllerPrintNoCostCenter =>
      'Nenhum centro de custo para imprimir';

  @override
  String get controllerPrintCostCentersRefused =>
      'Não é possível ler os centros de custo com este login';

  @override
  String get controllerPrintChamber => 'Alvo da câmara';

  @override
  String controllerPrintWrongModel(String model, String printer) {
    return 'Fatiado para $model; esta impressora é uma $printer.';
  }

  @override
  String get controllerExtruder => 'Extrusor';

  @override
  String get controllerEditSlot => 'Editar slot';

  @override
  String get controllerTouchToWake => 'Toque para despertar';

  @override
  String get controllerPrintPaused => 'Impressão pausada';

  @override
  String get controllerTabSettings => 'Configurações';

  @override
  String get controllerSaverTitle => 'Protetor de tela';

  @override
  String get controllerSaverAfter => 'Inicia após';

  @override
  String get controllerSaverNever => 'Nunca';

  @override
  String get controllerSaverNeverTitle => 'Nunca escurecer a tela?';

  @override
  String get controllerSaverNeverBody =>
      'Uma imagem que nunca se move pode queimar a tela, sobretudo em painéis OLED. Desative o protetor só se aceitar esse risco.';

  @override
  String get controllerSaverNeverConfirm => 'Desativar';

  @override
  String get controllerSaverBrightness => 'Brilho';

  @override
  String get controllerSaverBrightnessHint =>
      'Brilho da tela enquanto o protetor está ativo';

  @override
  String get controllerWakeOnWarnings => 'Despertar com avisos';

  @override
  String get controllerWakeOnWarningsHint =>
      'Falhas que pausam a impressão sempre acordam a tela.';

  @override
  String get controllerSaverPreview => 'Prévia';

  @override
  String get controllerDisplayTitle => 'Tela';

  @override
  String get controllerKeepAwakeHint =>
      'O celular não vai apagar a tela. O protetor continua funcionando.';

  @override
  String get controllerLiveCameraHint =>
      'Desativado mostra a prévia do arquivo.';

  @override
  String get controllerKeepAwake => 'Tela sempre ligada';

  @override
  String get controllerSaverNeedsAwake =>
      'Sem isso, o protetor fica desativado.';

  @override
  String get inventorySuppliersTitle => 'Fornecedores';

  @override
  String get inventorySuppliersHint =>
      'Fornecedores são onde o filamento é comprado, não a marca que o fabricou. Atribua-os a uma bobina no formulário dela; um fornecedor ainda atribuído a uma bobina não pode ser excluído.';

  @override
  String get inventorySuppliersEmpty => 'Nenhum fornecedor ainda';

  @override
  String get inventorySuppliersLoadFailed =>
      'Não foi possível carregar os fornecedores';

  @override
  String get inventorySupplierAdd => 'Adicionar';

  @override
  String get inventorySupplierNew => 'Novo fornecedor';

  @override
  String get inventorySupplierEdit => 'Editar fornecedor';

  @override
  String get inventorySupplierFieldName => 'Nome';

  @override
  String get inventorySupplierFieldWebsite => 'Site';

  @override
  String get inventorySupplierFieldCustomerNumber => 'Seu número de cliente';

  @override
  String inventorySupplierCustomerNumberValue(String number) {
    return 'Cliente nº $number';
  }

  @override
  String get inventorySupplierNameSeparator =>
      'O nome não pode conter ponto e vírgula';

  @override
  String get inventorySupplierNameTaken =>
      'Já existe um fornecedor com este nome';

  @override
  String get inventorySupplierSaved => 'Fornecedor salvo';

  @override
  String get inventorySupplierDeleted => 'Fornecedor excluído';

  @override
  String inventorySupplierDeleteTitle(String name) {
    return 'Excluir $name?';
  }

  @override
  String get inventorySupplierDeleteBody =>
      'Ele é removido da lista de fornecedores.';

  @override
  String inventorySupplierInUse(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Atribuído a $count bobinas — remova-o dessas bobinas primeiro',
      one: 'Atribuído a 1 bobina — remova-o dessa bobina primeiro',
      zero: 'Atribuído a $count bobinas — remova-o dessas bobinas primeiro',
    );
    return '$_temp0';
  }

  @override
  String get inventorySupplierInUseUnknown =>
      'Ainda atribuído a uma bobina — remova-o de lá primeiro';

  @override
  String get inventorySupplierBoughtHere => 'Comprada aqui';

  @override
  String inventorySupplierArticleValue(String number) {
    return 'Art. nº $number';
  }

  @override
  String inventorySupplierQuotedPrice(String price) {
    return 'cotado a $price/kg';
  }

  @override
  String get inventorySupplierLinksHint =>
      'Onde este produto pode ser comprado. Marque aquele em que esta bobina foi comprada.';

  @override
  String get inventoryBulkSupplierLinksHint =>
      'Adicionados a todas as bobinas selecionadas; os fornecedores que uma bobina já tem permanecem. “Comprada aqui” substitui a origem de compra atual.';

  @override
  String get inventorySupplierAssign => 'Adicionar fornecedor';

  @override
  String get inventorySupplierUnassign => 'Remover desta bobina';

  @override
  String get inventorySupplierFieldArticle => 'Nº do artigo';

  @override
  String get inventorySupplierFieldQuotedPrice => 'Preço cotado/kg';

  @override
  String get inventorySupplierNoneLeft =>
      'Todos os fornecedores já estão nesta bobina';

  @override
  String get statsBySupplier => 'Por fornecedor';

  @override
  String get statsBySupplierHint =>
      'Filamento usado de bobinas compradas em cada fornecedor, e quanto custou. O estoque conta as bobinas ativas e ignora o período.';

  @override
  String get statsBySupplierFailed =>
      'Não foi possível carregar os dados por fornecedor';

  @override
  String get statsByMaterialNumber => 'Por número de material';

  @override
  String get statsByMaterialNumberHint =>
      'Filamento usado de bobinas com o mesmo número de material, e quanto custou. O estoque conta as bobinas ativas e ignora o período.';

  @override
  String get statsByMaterialNumberFailed =>
      'Não foi possível carregar os dados por número de material';

  @override
  String statsSupplierDetail(String spools, String remaining, String cost) {
    return '$spools · $remaining em estoque · custo $cost';
  }

  @override
  String get inventoryDetailSlot => 'Slot';

  @override
  String get inventoryDetailNotLoaded => 'Não carregada';

  @override
  String get inventoryDetailConsumedSinceReset =>
      'Consumido desde a redefinição';

  @override
  String get inventoryLastDried => 'Última secagem';

  @override
  String get inventoryLastDriedNow => 'Agora';

  @override
  String get inventoryLastDriedHelp =>
      'Preenchido após uma secagem no AMS. Defina à mão para uma bobina seca em outro lugar.';

  @override
  String inventorySupplierArchivedCount(int count) {
    return '$count arquivadas';
  }

  @override
  String get timeJustNow => 'Agora mesmo';

  @override
  String get timeNow => 'Agora';

  @override
  String timeMinutesAgo(int count) {
    return 'há $count min';
  }

  @override
  String timeInMinutes(int count) {
    return 'em $count min';
  }

  @override
  String timeHoursAgo(int count) {
    return 'há $count h';
  }

  @override
  String timeInHours(int count) {
    return 'em $count h';
  }

  @override
  String timeDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'há $count dias',
      one: 'há 1 dia',
    );
    return '$_temp0';
  }

  @override
  String timeInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'em $count dias',
      one: 'em 1 dia',
    );
    return '$_temp0';
  }

  @override
  String get queueHistory => 'Histórico';

  @override
  String queueItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get queueHistoryEmpty =>
      'Nenhum histórico ainda. Impressões concluídas, canceladas e com falha aparecerão aqui.';

  @override
  String get queueHistoryShowMore => 'Mostrar mais';

  @override
  String queueHistoryShowing(int shown, int total) {
    return 'Mostrando $shown de $total';
  }

  @override
  String get queueHistorySort => 'Ordenar';

  @override
  String get queueHistorySortDate => 'Por data';

  @override
  String get queueHistorySortName => 'Por nome';

  @override
  String get queueHistorySortPrinter => 'Por impressora';

  @override
  String get queueHistoryNewestFirst => 'Mais recentes primeiro';

  @override
  String get queueHistoryOldestFirst => 'Mais antigos primeiro';

  @override
  String get queueHistoryClear => 'Limpar histórico';

  @override
  String get queueHistoryClearTitle => 'Limpar histórico';

  @override
  String queueHistoryClearMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Remover todos os $count itens do histórico?',
      one: 'Remover 1 item do histórico?',
    );
    return '$_temp0';
  }

  @override
  String queueHistoryCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens do histórico removidos.',
      one: '1 item do histórico removido.',
    );
    return '$_temp0';
  }

  @override
  String queueHistoryKeptForOrders(int kept) {
    return 'Mantidos $kept de que os pedidos em lote ainda precisam.';
  }

  @override
  String get queueHistoryClearFailed => 'Não foi possível limpar o histórico.';

  @override
  String get queueHistoryNoClear =>
      'Sem permissão para limpar todo o histórico';

  @override
  String get queueHistoryRequeue => 'Reenfileirar';

  @override
  String get queueHistoryNoRequeue => 'Sem permissão para reenfileirar itens';

  @override
  String get queueHistoryRemove => 'Remover';

  @override
  String get queueHistoryNoRemove =>
      'Sem permissão para remover este item da fila';

  @override
  String get queueHistoryRemoveTitle => 'Remover do histórico';

  @override
  String queueHistoryRemoveMessage(String name) {
    return 'Remover “$name” do histórico da fila?';
  }

  @override
  String queueHistoryAddedBy(String name) {
    return 'Adicionado por $name';
  }

  @override
  String get queueHistoryBatch => 'Lote';

  @override
  String get queueHistoryRemoved => 'Item da fila removido';

  @override
  String get queueHistoryKeptForOrder =>
      'Cancelado em vez de removido: é a única execução a partir da qual o pedido em lote pode reenfileirar esta placa';

  @override
  String get queueBillingUseWeb =>
      'A cobrança está ativada neste servidor, então todo trabalho de impressão precisa de um centro de custo, que esta ação não consegue definir. Abra o trabalho no app para escolher um, ou use o Bambuddy em um navegador.';

  @override
  String get financeMenu => 'Finanças';

  @override
  String get financeTitle => 'Finanças';

  @override
  String get financeBalance => 'Saldo da conta pessoal';

  @override
  String get financeMyCostCenters => 'Meus centros de custo';

  @override
  String get financeNoCostCenters => 'Nenhum centro de custo encontrado.';

  @override
  String financeAccountBalance(String amount) {
    return 'Saldo da conta: $amount';
  }

  @override
  String get financeUnlimited => 'Ilimitado';

  @override
  String get financeBudgetMonthly => 'Orçamento mensal';

  @override
  String get financeBudgetTotal => 'Orçamento total';

  @override
  String get financeBudgetNone => 'Sem orçamento';

  @override
  String get financeRecentTransactions => 'Transações recentes';

  @override
  String get financeType => 'Tipo';

  @override
  String get financeAllTypes => 'Todos os tipos';

  @override
  String get financeCostCenter => 'Centro de custo';

  @override
  String get financeAllCostCenters => 'Todos os centros de custo';

  @override
  String get financeTypePrintCharge => 'Cobrança de impressão';

  @override
  String get financeTypeDeposit => 'Depósito';

  @override
  String get financeTypeWithdraw => 'Saque';

  @override
  String get financeTypeAdjustment => 'Ajuste';

  @override
  String get financeNoTransactions => 'Nenhuma transação disponível.';

  @override
  String get financeNoTransactionsForFilter =>
      'Nenhuma transação corresponde aos filtros selecionados.';

  @override
  String financeBalanceAfter(String amount) {
    return 'Saldo depois: $amount';
  }

  @override
  String get financePartialAborted => 'Abortado';

  @override
  String get financePartialFailed => 'Falhou';

  @override
  String get financePartialCancelled => 'Cancelado';

  @override
  String get financeLoadMore => 'Carregar mais';

  @override
  String financeShowing(int shown, int total) {
    return '$shown de $total';
  }

  @override
  String get financeLoadFailed => 'Não foi possível carregar as finanças.';

  @override
  String get financeAddCharge => 'Adicionar cobrança';

  @override
  String get financeButtonNewCenter => 'Novo centro';

  @override
  String get financeButtonWallet => 'Carteira';

  @override
  String get financeButtonManualPrint => 'Impressão manual';

  @override
  String get financeAddManualPrint => 'Adicionar impressão manual';

  @override
  String get financeAddMember => 'Adicionar membro';

  @override
  String get financeAdjustWallet => 'Ajustar carteira';

  @override
  String get financeAdminView => 'Visão do administrador';

  @override
  String get financeAmount => 'Valor';

  @override
  String get financeAmountInvalid => 'O valor deve ser um número válido';

  @override
  String get financeAmountPositive => 'O valor deve ser maior que zero';

  @override
  String get financeApplyAdjustment => 'Aplicar ajuste';

  @override
  String get financeBudgetType => 'Tipo de orçamento';

  @override
  String get financeCanPrint => 'Pode imprimir';

  @override
  String financeConfirmDeleteCostCenter(String name) {
    return 'Excluir o centro de custo “$name”?';
  }

  @override
  String get financeCostCenterCreated => 'Centro de custo criado';

  @override
  String get financeCostCenterDeleted => 'Centro de custo excluído';

  @override
  String get financeCostCenterName => 'Nome';

  @override
  String get financeCostCenterNameRequired =>
      'O nome do centro de custo é obrigatório';

  @override
  String get financeCostCenterRequired => 'Selecione um centro de custo';

  @override
  String get financeCostCenters => 'Centros de custo';

  @override
  String get financeCostCenterUpdated => 'Centro de custo atualizado';

  @override
  String get financeCreate => 'Criar';

  @override
  String get financeCreateCostCenter => 'Criar centro de custo';

  @override
  String get financeDelete => 'Excluir';

  @override
  String get financeDeleteBlockedReservations =>
      'Este centro de custo não pode ser excluído enquanto trabalhos na fila ainda reservam parte do orçamento dele.';

  @override
  String get financeDeleteBlockedTransactions =>
      'Este centro de custo não pode ser excluído enquanto houver transações que se referem a ele.';

  @override
  String get financeDeleteCostCenter => 'Excluir centro de custo';

  @override
  String get financeDeleteTransaction => 'Excluir transação';

  @override
  String get financeDeleteTransactionConfirm =>
      'Excluir esta transação? Os saldos serão recalculados automaticamente.';

  @override
  String get financeRebuildLedger => 'Reconstruir razão da carteira';

  @override
  String get financeRebuildLedgerConfirm =>
      'Isso reconstrói os saldos correntes da razão da carteira para reparar valores históricos. Execute apenas se souber o que está fazendo.';

  @override
  String get financeRebuildLedgerRun => 'Executar';

  @override
  String get financeLedgerRebuilt => 'Razão da carteira reconstruída';

  @override
  String get financeDepositDone => 'Depósito concluído';

  @override
  String get financeDescription => 'Descrição (opcional)';

  @override
  String get financeEdit => 'Editar';

  @override
  String get financeEditCostCenter => 'Editar centro de custo';

  @override
  String get financeEditTransaction => 'Editar transação';

  @override
  String get financeManageMembers => 'Gerenciar membros do centro de custo';

  @override
  String get financeManualPrintDone =>
      'Cobrança de impressão manual adicionada e razão recalculada';

  @override
  String get financeMemberCanPrint => 'Membro pode imprimir';

  @override
  String get financeMemberCanPrintHint =>
      'Sem isso, o membro vê o centro de custo, mas não pode lançar impressões nele.';

  @override
  String get financeMemberRemoved => 'Membro removido';

  @override
  String get financeMembers => 'Membros';

  @override
  String get financeMemberSaved => 'Membro salvo';

  @override
  String get financeNoCostCenter => 'Sem centro de custo';

  @override
  String get financeNoEligibleUsers => 'Nenhum usuário elegível disponível';

  @override
  String get financeNoMembers => 'Nenhum membro atribuído.';

  @override
  String get financePersonalView => 'Visão pessoal';

  @override
  String get financePrivateBudgetOnly =>
      'Um centro de custo pessoal mantém o nome; só o orçamento pode mudar. Defina como 0 para impedir que ele imprima.';

  @override
  String get financeRemoveMember => 'Remover membro';

  @override
  String get financeSave => 'Salvar';

  @override
  String get financeNoUser => 'Sem usuário';

  @override
  String get financeDeletedUser => 'Usuário excluído';

  @override
  String get financeShared => 'Compartilhado';

  @override
  String get financeTransactionDeleted => 'Transação excluída';

  @override
  String get financeTransactionEdited =>
      'Transação atualizada e razão recalculada';

  @override
  String get financeTransactions => 'Transações';

  @override
  String get financeUser => 'Usuário';

  @override
  String get financeUserRequired => 'Selecione um usuário';

  @override
  String financeUserWithId(int id) {
    return 'Usuário #$id';
  }

  @override
  String get financeWithdrawDone => 'Saque concluído';

  @override
  String get queueBillingCostCentersRefused =>
      'O faturamento está ativado neste servidor, então todo trabalho de impressão precisa de um centro de custo, mas esta conta não consegue listar os centros de custo no app. Coloque na fila, edite e inicie este trabalho no Bambuddy em um navegador.';

  @override
  String get queueBillingNoCostCenter =>
      'Nenhum centro de custo ativo está disponível para impressão. Peça a um administrador para conceder acesso de impressão.';

  @override
  String get queueCostCenterTitle => 'Centro de custo';

  @override
  String queueCostCenterPersonal(String name) {
    return '$name (pessoal)';
  }

  @override
  String get queueCostCenterUnlimited =>
      'Ilimitado — nenhum limite de orçamento definido.';

  @override
  String get queueCostCenterLoadFailed =>
      'Não foi possível carregar os centros de custo.';

  @override
  String queueEstimatedCost(String amount) {
    return 'Custo estimado: $amount';
  }

  @override
  String get queueCostNotAvailable => 'N/D';

  @override
  String queueEstimatedCostForCopies(String amount) {
    return 'total: $amount';
  }

  @override
  String get queueInsufficientBudget =>
      'Orçamento excedido neste centro de custo.';

  @override
  String get queueBillingEstimateRequired =>
      'O servidor não conseguiu calcular o custo deste trabalho porque o arquivo não informa o uso de filamento, e um centro de custo exige isso.';

  @override
  String get queueBillingCostCenterInactive =>
      'Esse centro de custo não está mais ativo. Escolha outro.';

  @override
  String get queueBillingCostCenterNoAccess =>
      'Não é permitido imprimir com esse centro de custo. Escolha outro.';

  @override
  String get queueBillingBudgetExceeded =>
      'Este trabalho custa mais do que o orçamento restante nesse centro de custo.';

  @override
  String get labelPrinterTitle => 'Impressora de etiquetas';

  @override
  String get labelPrinterIntro =>
      'Um servidor de impressão separado para impressoras de etiquetas Brother QL. As etiquetas das bobinas vão direto para ele, em vez de passar pelo diálogo de impressão do sistema.';

  @override
  String get labelPrinterNotSet => 'Nenhuma impressora de etiquetas escolhida';

  @override
  String labelPrinterReady(String model, String label) {
    return '$model · etiquetas $label';
  }

  @override
  String get labelPrinterPrinterOff =>
      'O servidor responde, mas a impressora não está conectada';

  @override
  String get labelPrinterOffline => 'Sem resposta';

  @override
  String labelPrinterWrongStock(String label) {
    return 'Carregada com etiquetas $label; as etiquetas de bobina precisam de 62 × 29 mm';
  }

  @override
  String get labelPrinterSearch => 'Buscar na rede';

  @override
  String get labelPrinterSearching => 'Buscando…';

  @override
  String get labelPrinterNoneFound =>
      'Nada encontrado. Verifique se o celular está no mesmo Wi-Fi ou digite o endereço abaixo.';

  @override
  String get labelPrinterDiscoveryFailed =>
      'A busca na rede não está disponível neste dispositivo';

  @override
  String get labelPrinterAddress => 'Endereço do servidor';

  @override
  String get labelPrinterSave => 'Salvar';

  @override
  String get labelPrinterRemove => 'Remover';

  @override
  String get labelPrinterNotAServer =>
      'Nada neste endereço responde como servidor de impressão de etiquetas';

  @override
  String get labelPrinterVlanNote =>
      'A descoberta não atravessa VLANs nem um Wi-Fi de visitantes; digite o endereço manualmente nesses casos.';

  @override
  String get labelPrinterPrintOn => 'Imprimir na impressora de etiquetas';

  @override
  String get labelPrinterSent => 'Enviado para a impressora de etiquetas';

  @override
  String get labelPrinterFailed =>
      'A impressora de etiquetas não aceitou o trabalho';

  @override
  String get labelPrinterUnreachable =>
      'A impressora de etiquetas não responde';

  @override
  String labelPrinterRefused(String detail) {
    return 'A impressora de etiquetas recusou o trabalho: $detail';
  }

  @override
  String get labelPrinterSetUp => 'Configurar uma impressora de etiquetas';

  @override
  String get labelPrinterSetUpHint =>
      'Imprima estas etiquetas em um servidor de impressão Brother QL na sua rede';

  @override
  String get labelOptionsTitle => 'Opções de impressão';

  @override
  String get labelFieldsTitle => 'Imprimir na etiqueta';

  @override
  String get labelFieldsReset => 'Restaurar padrão';

  @override
  String get labelFieldBrand => 'Marca';

  @override
  String get labelFieldMaterial => 'Material e subtipo';

  @override
  String get labelFieldHex => 'Código da cor';

  @override
  String get labelFieldName => 'Nome da cor ou do filamento';

  @override
  String get labelFieldLocation => 'Local de armazenamento';

  @override
  String get labelFieldMaterialNumber => 'Número do material';

  @override
  String get labelFieldTemps => 'Temperatura do bico';

  @override
  String get labelFieldWeight => 'Peso líquido';

  @override
  String get labelFieldNote => 'Nota';

  @override
  String get labelFieldAdded => 'Data de adição';

  @override
  String get labelFieldQr => 'Código QR';

  @override
  String get labelFieldSpoolId => 'ID da bobina';

  @override
  String get labelFormatTitle => 'Saída';

  @override
  String get labelFormatPngHint =>
      'Combine com a resolução da sua impressora. Várias etiquetas vêm em um ZIP.';

  @override
  String get labelDpiTitle => 'Resolução';

  @override
  String get labelSendToTitle => 'Enviar para';

  @override
  String get labelSendSystem => 'Diálogo de impressão';

  @override
  String get labelSendShare => 'Compartilhar';

  @override
  String get labelSendSave => 'Salvar em arquivo';

  @override
  String get labelSendPrinter => 'Impressora de etiquetas';

  @override
  String get labelPrinterCopies => 'Cópias';

  @override
  String get labelPrinterCutAtEnd => 'Cortar após a última etiqueta';

  @override
  String get labelPrinterCutEvery => 'Etiquetas entre cortes';

  @override
  String get labelPrinterCutEveryHint =>
      '0 significa sem corte entre as etiquetas.';

  @override
  String get labelCutEveryLess => 'Uma etiqueta a menos entre cortes';

  @override
  String get labelCutEveryMore => 'Uma etiqueta a mais entre cortes';

  @override
  String get labelSaved => 'Etiquetas salvas';

  @override
  String get printerLocationsMenu => 'Locais das impressoras';

  @override
  String printerLocationsSubtitle(int grouped, int ungrouped) {
    return 'Em um local: $grouped, sem local: $ungrouped';
  }

  @override
  String get printerLocationsSearch => 'Buscar locais';

  @override
  String get printerLocationsHideEmpty => 'Ocultar vazios';

  @override
  String get printerLocationsSortNameAsc => 'Nome A→Z';

  @override
  String get printerLocationsSortNameDesc => 'Nome Z→A';

  @override
  String get printerLocationsSortCountAsc => 'Menos impressoras';

  @override
  String get printerLocationsSortCountDesc => 'Mais impressoras';

  @override
  String get printerLocationsSort => 'Ordenar';

  @override
  String get printerLocationsSelect => 'Selecionar';

  @override
  String get printerLocationsDone => 'Concluir';

  @override
  String get printerLocationsNew => 'Novo local';

  @override
  String get printerLocationsCreateTitle => 'Criar local';

  @override
  String get printerLocationsEditTitle => 'Editar local';

  @override
  String get printerLocationsCreate => 'Criar';

  @override
  String get printerLocationsSave => 'Salvar';

  @override
  String get printerLocationsFieldName => 'Nome do local';

  @override
  String get printerLocationsFieldIcon => 'Ícone';

  @override
  String get printerLocationsFieldColor => 'Cor';

  @override
  String get printerLocationsNoColor => 'Sem cor';

  @override
  String get printerLocationsEmpty => 'Ainda não há locais de impressoras';

  @override
  String get printerLocationsNoResults => 'Nenhum local corresponde à busca';

  @override
  String printerLocationsPrinterCount(int count) {
    return 'Impressoras: $count';
  }

  @override
  String get printerLocationsNoPrinters => 'Nenhuma impressora neste local';

  @override
  String get printerLocationsSelectPrinter => 'Selecionar impressora';

  @override
  String get printerLocationsMove => 'Mover para outro local';

  @override
  String get printerLocationsMoveButton => 'Mover';

  @override
  String get printerLocationsRemoveFromLocation => 'Remover do local';

  @override
  String printerLocationsUngrouped(int count) {
    return 'Impressoras sem local: $count';
  }

  @override
  String get printerLocationsSelectAll => 'Selecionar tudo';

  @override
  String get printerLocationsDeselectAll => 'Desmarcar tudo';

  @override
  String printerLocationsSelected(int count) {
    return 'Selecionados: $count';
  }

  @override
  String get printerLocationsDeleteSelected => 'Excluir selecionados';

  @override
  String get printerLocationsMoveTitle => 'Mover impressora';

  @override
  String printerLocationsMoveTitleMany(int count) {
    return 'Mover impressoras ($count)';
  }

  @override
  String get printerLocationsTargetHint => 'Selecione um local';

  @override
  String get printerLocationsNoLocation => 'Sem local';

  @override
  String get printerLocationsDeleteTitle => 'Excluir local';

  @override
  String printerLocationsDeleteTitleMany(int count) {
    return 'Excluir locais ($count)';
  }

  @override
  String printerLocationsDeleteMessage(String names, int count) {
    return 'Excluir $names? Impressoras que ficarão sem local: $count.';
  }

  @override
  String get printerLocationsCreated => 'Local criado';

  @override
  String get printerLocationsSaved => 'Local salvo';

  @override
  String printerLocationsDeleted(int count) {
    return 'Locais excluídos: $count';
  }

  @override
  String printerLocationsMoved(int count) {
    return 'Impressoras movidas: $count';
  }

  @override
  String get printerLocationsNameTaken => 'Já existe um local com este nome';

  @override
  String get printerLocationsReadOnly =>
      'Só uma conta de usuário pode alterar os locais; uma chave de API só pode lê-los.';

  @override
  String get dashboardSortTitle => 'Ordenar por';

  @override
  String get dashboardSortName => 'Nome';

  @override
  String get dashboardSortModel => 'Modelo';

  @override
  String get dashboardSortLocation => 'Local';

  @override
  String get dashboardSortEta => 'Tempo restante';

  @override
  String get dashboardSortAscending => 'Crescente';

  @override
  String get dashboardSortDescending => 'Decrescente';

  @override
  String get dashboardLocationAll => 'Todos os locais';

  @override
  String get dashboardGroupUngrouped => 'Sem local';

  @override
  String get dashboardGroupUnknownModel => 'Modelo desconhecido';

  @override
  String get announcementsTitle => 'Anúncios';

  @override
  String announcementsUnread(int count) {
    return 'Anúncios não lidos: $count';
  }

  @override
  String get announcementsEmpty => 'Nenhum anúncio no momento.';

  @override
  String get linkedAppsTitle => 'Aplicativos vinculados';

  @override
  String get linkedAppsEmpty => 'Nenhum aplicativo vinculado.';

  @override
  String announcementsEarlier(int count) {
    return 'Anteriores ($count)';
  }

  @override
  String get announcementsNew => 'Novos';

  @override
  String get announcementsReadMore => 'Ler mais';

  @override
  String get announcementsSource =>
      'As entradas do Bambuddy vêm dos mantenedores dele e são obtidas do GitHub.';

  @override
  String get announcementLevelInfo => 'Info';

  @override
  String get announcementLevelImportant => 'Importante';

  @override
  String get announcementLevelCritical => 'Crítico';

  @override
  String get announcementsMarkAllRead => 'Marcar tudo como lido';

  @override
  String archiveRunCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impressões',
      one: '1 impressão',
    );
    return '$_temp0';
  }

  @override
  String archiveLayerCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count camadas',
      one: '1 camada',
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
  String get archivePrintCost => 'Custo da impressão';

  @override
  String archiveSlicedFor(String model) {
    return 'Fatiado para $model';
  }

  @override
  String archiveTimeDetail(String estimated, String actual) {
    return 'Estimado $estimated, real $actual';
  }

  @override
  String get archiveOpenLink => 'Link';

  @override
  String archiveSlot(int slot) {
    return 'slot $slot';
  }

  @override
  String get tourDemoNote =>
      'Dados de demonstração: nada feito aqui chega às suas impressoras.';

  @override
  String get tourSkip => 'Pular tour';

  @override
  String get tourNext => 'Próximo';

  @override
  String get tourFinish => 'Concluir';

  @override
  String tourStepCounter(int current, int total) {
    return 'Etapa $current de $total';
  }

  @override
  String get tourStepTabs =>
      'A barra na parte inferior reúne as seções principais: Fila, Arquivo, Manutenção e Filamentos. Abra cada uma delas.';

  @override
  String get tourStepDrawer =>
      'Abra o menu. As outras seções estão lá: Gerenciador de arquivos, Estatísticas, Projetos, Fontes de modelos e as configurações.';

  @override
  String get tourStepEditPrinter =>
      'Toque e segure o nome de uma impressora para editá-la.';

  @override
  String get tourStepReorder =>
      'Segure a alça e arraste o trabalho para mudar a ordem de impressão.';

  @override
  String get tourStepSwipe =>
      'Deslize um trabalho para a esquerda para removê-lo da fila.';

  @override
  String get tourStepSelect =>
      'Toque e segure uma impressão para selecionar várias de uma vez. O Gerenciador de arquivos e os Filamentos funcionam do mesmo jeito.';

  @override
  String get tourStepWall =>
      'O modo mural mostra todas as impressoras em uma tela, por exemplo em um tablet junto a elas. Ele é aberto por este menu.';

  @override
  String get tourStepStats =>
      'As estatísticas mostram o uso de filamento, os custos e quantas impressões dão certo. Toque em Estatísticas para abri-las.';

  @override
  String get tourStepDone =>
      'É só isso. Todos os gestos estão listados em Configurações do app → Dicas, e dá para executar este tour de novo por lá.';

  @override
  String get tipsTitle => 'Dicas';

  @override
  String get tipsSubtitle => 'Gestos ocultos e o tour guiado';

  @override
  String get tipsRunTour => 'Iniciar o tour guiado';

  @override
  String get tipsEditPrinterTitle => 'Editar uma impressora';

  @override
  String get tipsEditPrinterBody =>
      'Toque e segure o nome da impressora no cartão dela.';

  @override
  String get tipsReorderTitle => 'Ordem de impressão';

  @override
  String get tipsReorderBody =>
      'Na Fila, arraste um trabalho pela alça à esquerda dele.';

  @override
  String get tipsSwipeTitle => 'Remover';

  @override
  String get tipsSwipeBody =>
      'Deslize para a esquerda um trabalho na Fila ou uma impressão no Arquivo.';

  @override
  String get tipsSelectTitle => 'Selecionar vários';

  @override
  String get tipsSelectBody =>
      'Toque e segure um item no Arquivo, no Gerenciador de arquivos ou nos Filamentos.';

  @override
  String get tipsZoomTitle => 'Ignorar objetos';

  @override
  String get tipsZoomBody =>
      'Faça o gesto de pinça para ampliar a placa; toque duas vezes para reduzir de novo.';

  @override
  String get tipsTrimTitle => 'Cortar um timelapse';

  @override
  String get tipsTrimBody =>
      'Arraste as alças na faixa de quadros; toque ou arraste em qualquer outro lugar para mover a posição de reprodução.';

  @override
  String get tipsWallTitle => 'Modo mural';

  @override
  String get tipsWallBody =>
      'Na tela Impressoras, abra o menu ⋮ e escolha Modo mural.';

  @override
  String get archiveRunsTitle => 'Histórico de impressões';

  @override
  String get archiveRunsEmpty => 'Este arquivo ainda não foi impresso.';

  @override
  String archiveRunsBeforeLog(String status) {
    return 'Impresso antes de o Bambuddy registrar cada impressão: $status.';
  }

  @override
  String get archiveRunsPlateEmpty => 'Ainda não há impressões desta placa.';

  @override
  String get archiveRunsAllPlates => 'Todas as placas';

  @override
  String archiveRunPlate(int plate) {
    return 'Placa $plate';
  }

  @override
  String get archiveRunNoPrinter => 'Impressora removida';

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
    return '$value de $estimate';
  }

  @override
  String get archiveRunStartedEnded => 'Início / fim';

  @override
  String get archiveRunEnergy => 'Energia';

  @override
  String get archiveRunFailureReason => 'Motivo da falha';

  @override
  String get archiveRunStartedBy => 'Iniciada por';

  @override
  String get archiveRunNote => 'Nota sobre esta impressão';

  @override
  String get archiveRunVideo => 'Vídeo timelapse';

  @override
  String archiveRunPhotos(int count) {
    return 'Fotos ($count)';
  }

  @override
  String archiveGoodCount(int count) {
    return 'Boas: $count';
  }

  @override
  String archiveFailedCount(int count) {
    return 'Com falha: $count';
  }

  @override
  String get archiveRunSetOutcome => 'Definir resultado';

  @override
  String get archiveRunChangeOutcome => 'Alterar resultado';

  @override
  String get archiveRunAddNote => 'Adicionar nota';

  @override
  String get archiveRunEditNote => 'Editar nota';

  @override
  String get archiveRunNoteSaved => 'Nota salva';

  @override
  String get archivePlatesTitle => 'Placas';

  @override
  String archivePlateEstimate(String value) {
    return 'Estimativa $value';
  }

  @override
  String archivePlateLastVsEstimate(String value) {
    return 'Última impressão vs. estimativa: $value';
  }

  @override
  String get archivePrintThisPlate => 'Imprimir esta placa';

  @override
  String get archiveShowPlatePrints => 'Mostrar as impressões dela';

  @override
  String get archiveRunReprint => 'Reimprimir esta impressão';

  @override
  String archiveMergeBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count grupos de duplicados',
      one: '1 grupo de duplicados',
    );
    return '$_temp0';
  }

  @override
  String get archiveMergeButton => 'Mesclar';

  @override
  String get archiveMergeDismiss => 'Dispensar';

  @override
  String get archiveMergeMenu => 'Mesclar duplicados';

  @override
  String get archiveMergeTitle => 'Mesclar duplicados do Arquivo';

  @override
  String get archiveMergeEffectKeep =>
      'O registro mais antigo de cada grupo fica e absorve todas as impressões dos outros, com suas fotos, vídeos e arquivos.';

  @override
  String get archiveMergeEffectLinks =>
      'Os outros somem do Arquivo; seus links antigos abrem aquele em que foram incorporados.';

  @override
  String get archiveMergeEffectMoney =>
      'Cobranças da carteira e reservas de orçamento permanecem onde foram lançadas.';

  @override
  String get archiveMergeNone => 'Nenhum duplicado para mesclar.';

  @override
  String archiveMergeMember(String name, String date, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impressões',
      one: '1 impressão',
    );
    return '$name · criado em $date · $_temp0';
  }

  @override
  String get archiveMergeStays => 'Permanece';

  @override
  String get archiveMergeWaiting => 'Deixados de fora por ora';

  @override
  String get archiveMergeLeftOut => 'Deixados de fora pela mesclagem';

  @override
  String get archiveMergeSkipBusy =>
      'Em uso: imprimindo, na fila ou recém-impresso. Tente novamente mais tarde.';

  @override
  String get archiveMergeSkipConflicting =>
      'Os registros têm arquivos de origem ou de design diferentes, ou vídeos. Primeiro deixe só um, manualmente.';

  @override
  String get archiveMergeSkipFailed => 'A mesclagem falhou.';

  @override
  String get archiveMergeSkipNotAGroup => 'Não é mais um grupo de duplicados.';

  @override
  String archiveMergeAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mesclar $count grupos',
      one: 'Mesclar 1 grupo',
    );
    return '$_temp0';
  }

  @override
  String get archiveMergeConfirmBody => 'Isso não pode ser desfeito no app.';

  @override
  String archiveMergeDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count grupos mesclados.',
      one: '1 grupo mesclado.',
    );
    return '$_temp0';
  }

  @override
  String archiveMergeDoneSome(int count, int left) {
    return 'Mesclados: $count. Deixados de fora: $left.';
  }

  @override
  String get archiveCalendarView => 'Visão de calendário';

  @override
  String get archiveListView => 'Visão de lista';

  @override
  String get archiveCalendarToday => 'Hoje';

  @override
  String get archiveCalendarPrevious => 'Mês anterior';

  @override
  String get archiveCalendarNext => 'Próximo mês';

  @override
  String get archiveCalendarPrints => 'Impressões no mês';

  @override
  String get archiveCalendarSuccessful => 'Com sucesso';

  @override
  String get archiveCalendarFailed => 'Com falha';

  @override
  String get archiveCalendarNoPrints => 'Nenhuma impressão neste dia';

  @override
  String get archiveCalendarSelectDay =>
      'Selecione um dia para ver as impressões';

  @override
  String archiveCalendarDay(String date, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impressões',
      one: '1 impressão',
      zero: 'nenhuma impressão',
    );
    return '$date: $_temp0';
  }

  @override
  String get serverSettingsWledSubtitle =>
      'Presets de luz para os estados da impressora';

  @override
  String get wledTitle => 'WLED';

  @override
  String get wledDescription =>
      'As cores e os efeitos são definidos no WLED. O servidor apenas troca para o preset associado ao estado da impressora.';

  @override
  String get wledPrinter => 'Impressora';

  @override
  String get wledEnabled => 'Integração com o WLED';

  @override
  String get wledEnabledDesc =>
      'Alternar presets conforme o estado desta impressora muda';

  @override
  String get wledUrl => 'Endereço do WLED';

  @override
  String get wledUrlRequired =>
      'Necessário enquanto a integração estiver ativada';

  @override
  String get wledLoadPresets => 'Carregar presets';

  @override
  String get wledTestConnection => 'Testar conexão';

  @override
  String wledConnected(String name) {
    return 'Conectado a $name';
  }

  @override
  String wledConnectedVersion(String name, String version) {
    return 'Conectado a $name, versão $version';
  }

  @override
  String get wledUnreachable => 'O WLED não respondeu';

  @override
  String wledPresetsLoaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count presets carregados',
      one: '1 preset carregado',
      zero: 'O WLED não tem presets',
    );
    return '$_temp0';
  }

  @override
  String get wledPresetsOffline =>
      'O WLED está inacessível. Os presets salvos são mantidos.';

  @override
  String get wledMappingHeader => 'Preset por estado';

  @override
  String get wledSegmentHint =>
      'Ao criar um preset no WLED, selecione o segmento dele e ative “Checked segments only”.';

  @override
  String get wledNoPreset => 'Sem preset';

  @override
  String wledPresetSaved(int id) {
    return 'Preset $id salvo';
  }

  @override
  String wledPresetOption(String name, int id) {
    return '$name ($id)';
  }

  @override
  String wledTestPreset(String state) {
    return 'Testar preset para $state';
  }

  @override
  String get wledPresetTested => 'Preset ativado';

  @override
  String get wledPresetTestFailed => 'O WLED não trocou o preset';

  @override
  String get wledFinishedTimeout => 'Voltar para Ociosa após (segundos)';

  @override
  String get wledFinishedTimeoutHint =>
      'Segundos após o fim de uma impressão até o preset Ociosa assumir. 0 desativa isso.';

  @override
  String get wledFinishedTimeoutInvalid => 'Um número inteiro de 0 a 86400';

  @override
  String get wledSave => 'Salvar';

  @override
  String get wledSaved => 'Configurações do WLED salvas';

  @override
  String wledRefused(String reason) {
    return 'Não aceito: $reason';
  }

  @override
  String get wledNoPrinters => 'Nenhuma impressora para configurar';

  @override
  String get wledStateIdle => 'Ociosa';

  @override
  String get wledStatePrepare => 'Preparando';

  @override
  String get wledStatePrinting => 'Imprimindo';

  @override
  String get wledStatePaused => 'Pausada';

  @override
  String get wledStateFinished => 'Concluída';

  @override
  String get wledStateError => 'Falhou';

  @override
  String get wledStateQueueWaiting => 'Aguardando a limpeza da placa';

  @override
  String get wledStateFilamentProblem => 'Problema de filamento';

  @override
  String get wledStateHmsError => 'Erro HMS';

  @override
  String get wledStateOffline => 'Offline';

  @override
  String get fmMoveBlockedCurrent => 'Já está aqui';

  @override
  String get fmMoveBlockedSelf => 'A pasta que está sendo movida';

  @override
  String get fmMoveBlockedInside => 'Dentro da pasta que está sendo movida';

  @override
  String get fmMoveBlockedExternal => 'Pasta externa';

  @override
  String get fmMoveBlockedNotWritable => 'Não é sua e não é compartilhada';

  @override
  String get fmMoveBlockedReadOnly => 'Pasta somente leitura';

  @override
  String get fmNotMoved => 'Arquivo não movido';

  @override
  String fmNotMovedReason(String reason) {
    return 'Arquivo não movido: $reason';
  }

  @override
  String get aiDetectionSafe => 'Seguro';

  @override
  String get aiDetectionWarning => 'Aviso';

  @override
  String get aiDetectionFailure => 'Falha';

  @override
  String get aiDetectionNotChecking => 'Sem verificação';

  @override
  String get aiDetectionStarting => 'Iniciando';

  @override
  String aiDetectionTipStatus(String status) {
    return 'Detecção de falhas por IA: $status';
  }

  @override
  String aiDetectionTipScore(String status, String score) {
    return 'Detecção de falhas por IA: $status (pontuação $score)';
  }

  @override
  String aiDetectionTipQuality(String status, int quality) {
    return 'Detecção de falhas por IA: $status (qualidade da impressão $quality/10)';
  }

  @override
  String aiDetectionTipError(String reason) {
    return 'A detecção de falhas por IA não está verificando esta impressão: $reason';
  }

  @override
  String get aiDetectionTipErrorNoReason =>
      'A detecção de falhas por IA não está verificando esta impressão';

  @override
  String get aiDetectionTipStarting =>
      'Detecção de falhas por IA: aguardando o primeiro resultado';

  @override
  String get aiDetectionLimitReached => 'limite de uso atingido';

  @override
  String notifLowStockTitle(String percent) {
    return 'Pouco filamento abaixo de $percent%';
  }

  @override
  String get notifLowStockDesc =>
      'Definido no servidor para todos. O limite próprio de uma bobina tem prioridade.';

  @override
  String get notifLowStockEdit => 'Alterar o limite de pouco filamento';

  @override
  String get notifLowStockInputLabel => 'Porcentagem do peso da etiqueta';

  @override
  String get notifLowStockInvalid => 'Digite um número de 0,1 a 99,9.';

  @override
  String get pandaBreath => 'Panda Breath';

  @override
  String get pandaBreathSent => 'Enviado ao Panda Breath';

  @override
  String get pandaBreathOffline => 'Aquecedor offline';

  @override
  String get pandaBreathTurnOn => 'Ligar';

  @override
  String get pandaBreathTurnOff => 'Desligar';

  @override
  String get pandaBreathMode => 'Modo';

  @override
  String get pandaBreathModeOn => 'Sempre ligado';

  @override
  String get pandaBreathModeDrying => 'Secagem';

  @override
  String pandaBreathDryingLeft(int minutes) {
    return 'Secagem, faltam $minutes min';
  }

  @override
  String pandaBreathTarget(int max) {
    return 'Temperatura alvo 0–$max °C';
  }

  @override
  String get queueSettingsDispatchLabel =>
      'Impressora para trabalhos de qualquer modelo';

  @override
  String get queueSettingsDispatchDesc =>
      'Qual impressora recebe um trabalho enfileirado para um modelo inteiro. As ocupadas ou offline são ignoradas.';

  @override
  String get queueSettingsDispatchFewestHours => 'Menos horas de impressão';

  @override
  String get queueSettingsDispatchMostHours => 'Mais horas de impressão';

  @override
  String get queueSettingsDispatchLeastRecentlyUsed => 'Ociosa há mais tempo';

  @override
  String get queueSettingsDispatchPriority => 'Prioridade da impressora';

  @override
  String get editPrinterDispatchPriority =>
      'Prioridade para trabalhos de qualquer modelo';

  @override
  String get editPrinterDispatchPriorityHelp =>
      'O menor número vai primeiro, vazio vai por último. Vale quando os trabalhos de qualquer modelo seguem a prioridade da impressora.';

  @override
  String get editPrinterDispatchPriorityInvalid =>
      'Digite um número inteiro de 0 a 100000';

  @override
  String nozzleSheetTitle(int position) {
    return 'Posição $position';
  }

  @override
  String get nozzleSectionTitle => 'Bico';

  @override
  String get nozzleLabelDiameter => 'Diâmetro';

  @override
  String get nozzleLabelType => 'Tipo';

  @override
  String get nozzleLabelFlow => 'Fluxo';

  @override
  String get nozzleLabelStatus => 'Status';

  @override
  String get nozzleLabelWear => 'Desgaste';

  @override
  String get nozzleLabelPrintTime => 'Tempo de impressão';

  @override
  String get nozzleLabelMaxTemp => 'Temp. máx.';

  @override
  String get nozzleLabelSerial => 'Número de série';

  @override
  String get nozzleLabelFilament => 'Filamento';

  @override
  String get nozzleMaterialStainless => 'Aço inoxidável';

  @override
  String get nozzleMaterialHardened => 'Aço endurecido';

  @override
  String get nozzleMaterialTungsten => 'Carboneto de tungstênio';

  @override
  String get nozzleStatusDocked => 'No suporte';

  @override
  String get nozzleStatusMounted => 'No cabeçote';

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
  String get errEdgeAccessRequired =>
      'O servidor está atrás do Cloudflare Access';

  @override
  String get errEdgeAccessRejected =>
      'O Cloudflare Access não aceitou a credencial salva';

  @override
  String get edgeAccessTitle => 'Cloudflare Access';

  @override
  String get edgeAccessSetUp => 'Configurar';

  @override
  String get edgeAccessServiceToken => 'Token de serviço';

  @override
  String get edgeAccessServiceTokenHint =>
      'Funciona em segundo plano, então os alertas e o relógio continuam funcionando.';

  @override
  String get edgeAccessClientId => 'ID do cliente';

  @override
  String get edgeAccessClientSecret => 'Segredo do cliente';

  @override
  String edgeAccessFor(String host) {
    return 'Para $host';
  }

  @override
  String edgeAccessConfigured(String host) {
    return 'Token de serviço para $host';
  }

  @override
  String get edgeAccessSave => 'Salvar';

  @override
  String get edgeAccessRemove => 'Remover';

  @override
  String get edgeAccessRemoveTitle => 'Remover o Cloudflare Access?';

  @override
  String get edgeAccessRemoveMessage =>
      'O app não consegue acessar este servidor até que seja configurado de novo.';

  @override
  String get edgeAccessRecommended => 'Recomendado';

  @override
  String get edgeAccessBrowser => 'Login pelo navegador';

  @override
  String get edgeAccessBrowserHint =>
      'Expira. É preciso entrar de novo manualmente.';

  @override
  String get edgeAccessSignIn => 'Entrar';

  @override
  String get edgeAccessWarnTitle => 'O login pelo navegador expira';

  @override
  String get edgeAccessWarnMessage =>
      'Quando a sessão do Cloudflare termina, alertas, a notificação contínua, widgets e o relógio param de funcionar até um novo login. Um token de serviço não exige login. Alguns provedores, como o Google, recusam o login em um navegador embutido; use um token de serviço nesse caso.';

  @override
  String get edgeAccessWarnConfirm => 'Continuar mesmo assim';

  @override
  String get edgeAccessWarnUseToken => 'Usar token de serviço';

  @override
  String get edgeAccessSignInFailed => 'A página não carregou.';

  @override
  String edgeAccessConfiguredBrowser(String host) {
    return 'Login pelo navegador para $host';
  }

  @override
  String get notifEdgeSessionTitle => 'Sessão do Cloudflare expirada';

  @override
  String get notifEdgeSessionBody =>
      'Os alertas estão desativados. Entre de novo para reativá-los.';

  @override
  String get notifEvtEdgeSession => 'Cloudflare Access';

  @override
  String get notifEvtEdgeSessionDesc =>
      'Quando o Cloudflare deixa de aceitar o login ou o token de serviço do app e os alertas param';

  @override
  String get edgeSessionBanner => 'Sessão do Cloudflare expirada';

  @override
  String get notifEdgeTokenTitle => 'O Cloudflare recusou o token de serviço';

  @override
  String get notifEdgeTokenBody =>
      'Os alertas estão desativados. Substitua o token de serviço para reativá-los.';

  @override
  String get edgeTokenBanner => 'O Cloudflare recusou o token de serviço';

  @override
  String get amsUnloadAll => 'Descarregar tudo';

  @override
  String get amsUnloadAllTitle => 'Descarregar todos os slots?';

  @override
  String amsUnloadAllMessage(String unit) {
    return 'A impressora descarrega todos os slots carregados do $unit, um após o outro. Quando ela pedir, puxe o filamento de volta para fora do $unit manualmente; por isso, fique junto à impressora.';
  }

  @override
  String amsUnloadAllStarted(String unit) {
    return 'Descarregando todos os slots carregados. Quando a impressora pedir, puxe o filamento para fora do $unit manualmente.';
  }

  @override
  String get amsUnloadAllNoneLoaded => 'Nenhum slot tem filamento em um hotend';

  @override
  String queueDuplicateAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cópias adicionadas ao final da fila',
      one: '1 cópia adicionada ao final da fila',
    );
    return '$_temp0';
  }

  @override
  String queueDuplicateSkipped(int count, int skipped) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cópias adicionadas',
      one: '1 cópia adicionada',
    );
    String _temp1 = intl.Intl.pluralLogic(
      skipped,
      locale: localeName,
      other: '$skipped trabalhos não podem ser duplicados',
      one: '1 trabalho não pode ser duplicado',
    );
    return '$_temp0; $_temp1';
  }

  @override
  String get queueDuplicateNone => 'Nenhum destes pode ser duplicado';

  @override
  String get queueDuplicate => 'Duplicar';

  @override
  String get maintenanceLog => 'Registro de manutenção';

  @override
  String maintenanceLogTitle(String printer) {
    return 'Registro · $printer';
  }

  @override
  String get maintenanceLogEmpty =>
      'Nenhuma manutenção foi registrada para esta impressora ainda';

  @override
  String maintenanceLogLoadMore(int shown, int total) {
    return 'Carregar mais · $shown de $total';
  }

  @override
  String maintenanceLogHours(int hours) {
    return '$hours h';
  }

  @override
  String get maintenanceLogExportPrinter => 'Exportar CSV, esta impressora';

  @override
  String get maintenanceLogExportAll => 'Exportar CSV, todas as impressoras';

  @override
  String get maintenanceLogCleanUpPrinter => 'Limpar, esta impressora…';

  @override
  String get maintenanceLogCleanUpAll => 'Limpar, todas as impressoras…';

  @override
  String maintenanceLogSaved(String name) {
    return 'Registro salvo: $name';
  }

  @override
  String get maintenanceLogCleanUpTitle =>
      'Excluir entradas antigas do registro?';

  @override
  String maintenanceLogCleanUpMessage(String printer) {
    return 'Exclui permanentemente as entradas de $printer mais antigas que a idade escolhida. O último dia sempre permanece e os contadores das tarefas não são alterados. Exporte o registro antes para manter uma cópia.';
  }

  @override
  String get maintenanceLogCleanUpMessageAll =>
      'Exclui permanentemente as entradas de todas as impressoras visíveis que sejam mais antigas que a idade escolhida. O último dia sempre permanece e os contadores das tarefas não são alterados. Exporte o registro antes para manter uma cópia.';

  @override
  String maintenanceLogAge(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days dias',
      one: '$days dia',
      zero: '$days dias',
    );
    return '$_temp0';
  }

  @override
  String maintenanceLogCleanedUp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entradas excluídas',
      one: '1 entrada excluída',
      zero: 'Nenhuma entrada excluída',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceLogDeleteEntryTitle =>
      'Excluir esta entrada do registro?';

  @override
  String maintenanceLogDeleteEntryMessage(String task, String date) {
    return '“$task” de $date é removida permanentemente do registro. A última redefinição da tarefa permanece como está: excluir a entrada não a desfaz.';
  }

  @override
  String get maintenanceLogEntryDeleted => 'Entrada do registro excluída';

  @override
  String get maintenanceLogDelete => 'Excluir';

  @override
  String get maintenanceLogYear => '1 ano';

  @override
  String get spoolScanTitle => 'Escanear uma bobina';

  @override
  String get spoolScanModeCamera => 'Câmera';

  @override
  String get spoolScanModeNfc => 'NFC';

  @override
  String get spoolScanNfcHint => 'Encoste a bobina na parte de trás do celular';

  @override
  String get spoolScanNfcHelp =>
      'A etiqueta é lida onde fica a antena NFC, em geral perto da câmera.';

  @override
  String get spoolScanNfcOff => 'O NFC está desligado';

  @override
  String get spoolScanNfcOffHelp =>
      'Ative-o nas configurações do sistema para ler etiquetas.';

  @override
  String get spoolScanNfcOpenSettings => 'Abrir configurações';

  @override
  String get spoolScanTagUnknown => 'Nenhuma bobina tem esta etiqueta';

  @override
  String spoolScanTagUnknownHelp(String tag) {
    return 'A etiqueta $tag não está vinculada a nenhuma bobina em Filamentos. Vincule-a com o SpoolBuddy e tente novamente.';
  }

  @override
  String spoolScanOpening(String name) {
    return 'Abrindo $name';
  }

  @override
  String get maintenanceLogPrinter => 'Impressora';

  @override
  String get externalSpoolShort => 'E';

  @override
  String get announcementsSourceMobile => 'App móvel';

  @override
  String get appUpdateTitle => 'Nova versão do app disponível';

  @override
  String get appUpdateBody => 'Disponível no Google Play.';

  @override
  String get appUpdateDownloading => 'Baixando…';

  @override
  String get appUpdateButton => 'Atualizar';

  @override
  String get appUpdateReady => 'Atualização baixada';

  @override
  String get appUpdateRestart => 'Reiniciar';

  @override
  String get mwBrowse => 'Explorar o MakerWorld';

  @override
  String get mwOrPaste => 'Ou cole um link de modelo';

  @override
  String get mwImportToBambuddy => 'Importar para o Bambuddy';

  @override
  String get mwSelectedOnMakerworld => 'Selecionado no MakerWorld';

  @override
  String get mwNotAModel => 'Abra primeiro a página de um modelo';

  @override
  String get mappingAuto => 'Auto';

  @override
  String get mappingNeedsShort => 'Requer:';

  @override
  String amsLoadAms3pEmpty(int slot) {
    return 'O slot $slot não tem filamento. Coloque uma bobina no slot, defina o filamento e carregue novamente.';
  }

  @override
  String get maintenanceIntervalPrints => 'Número de impressões';

  @override
  String get maintenanceIntervalGrams => 'Filamento (g)';

  @override
  String maintenanceEveryPrints(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'A cada $count impressões',
      one: 'Cada impressão',
      zero: 'A cada $count impressões',
    );
    return '$_temp0';
  }

  @override
  String maintenanceEveryWeight(String weight) {
    return 'A cada $weight';
  }

  @override
  String maintenanceDurationPrints(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impressões',
      one: '$count impressão',
      zero: '$count impressões',
    );
    return '$_temp0';
  }

  @override
  String maintenanceDurationDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dias',
      one: '$count dia',
      zero: '$count dias',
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
      zero: '$count semanas',
    );
    return '$_temp0';
  }

  @override
  String maintenanceDurationMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count meses',
      one: '$count mês',
      zero: '$count meses',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceDueToday => 'Vence hoje';

  @override
  String get maintenanceOverdueNow => 'Atrasada';

  @override
  String maintenanceTimeLeft(String duration) {
    return 'Faltam $duration';
  }

  @override
  String get maintenanceDisabled => 'Desativada';

  @override
  String archivePurgeFavoritesKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count favoritos mantidos',
      one: '1 favorito mantido',
    );
    return '$_temp0';
  }

  @override
  String get inventorySpoolAssignedWaitsPrinter =>
      'Atribuído. O slot será configurado quando a impressora voltar a ficar online.';

  @override
  String get inventorySpoolAssignedWaitsSpool =>
      'Atribuído. O slot será configurado quando a bobina for inserida.';

  @override
  String get queueSettingsRereadSpoolsTitle =>
      'Ler novas bobinas antes de um trabalho';

  @override
  String get queueSettingsRereadSpoolsDesc =>
      'Lê as bobinas do AMS carregadas durante uma impressão. Mantém a impressora parada por até 2 minutos.';

  @override
  String get printerCardLayoutTitle => 'Layout do cartão da impressora';

  @override
  String get printerCardLayoutPreview =>
      'Tela de impressoras com uma impressora e um AMS';

  @override
  String get printerCardLayoutStandard => 'Padrão';

  @override
  String get printerCardLayoutStandardDesc =>
      'Controles com texto. Filamento em Detalhes.';

  @override
  String get printerCardLayoutDense => 'Compacto';

  @override
  String get printerCardLayoutDenseDesc =>
      'Estado no ícone, ferramentas em uma linha, filamento sempre visível.';

  @override
  String get ctrlFans => 'Ventiladores';

  @override
  String get amsViewTitle => 'Visão do filamento AMS';

  @override
  String get amsViewHint =>
      'Como os slots de filamento aparecem em cada cartão de impressora.';

  @override
  String get amsViewList => 'Lista detalhada';

  @override
  String get amsViewListDesc => 'Uma linha por slot com o nome do filamento.';

  @override
  String get amsViewTiles => 'Blocos';

  @override
  String get amsViewTilesDesc => 'Cor, material, nome e quantidade.';

  @override
  String get amsViewShort => 'Blocos curtos';

  @override
  String get amsViewShortDesc => 'Cor, material e quantidade, sem nome.';

  @override
  String get amsQuickLook => 'Lista detalhada do filamento';

  @override
  String get editPrinterPlateClear => 'Confirmar que a placa está vazia';

  @override
  String get editPrinterPlateClearFollowOn => 'Seguir a configuração (ativado)';

  @override
  String get editPrinterPlateClearFollowOff =>
      'Seguir a configuração (desativado)';

  @override
  String get editPrinterPlateClearOn => 'Ativado';

  @override
  String get editPrinterPlateClearOff => 'Desativado';

  @override
  String get editPrinterPlateClearHelp =>
      'Substitui a configuração do servidor para esta impressora. Desativado serve para uma impressora com trocador de placas automático.';

  @override
  String get editPrinterPlateCapacity => 'Capacidade do trocador de placas';

  @override
  String get editPrinterPlateCapacityHelp =>
      'Quantas placas cabem no trocador. Deixe vazio se não houver.';

  @override
  String get editPrinterPlateCapacityInvalid =>
      'Digite um número inteiro de 1 a 999';

  @override
  String get editPrinterPlateShowCount => 'Mostrar a contagem no cartão';

  @override
  String get editPrinterPlateShowCountHelp =>
      'Um trocador vazio é sempre mostrado.';

  @override
  String get plateRefillAction => 'Reabastecer';

  @override
  String get plateRefillTitle => 'Reabastecer o trocador de placas?';

  @override
  String plateRefillBody(String printer, int capacity) {
    return 'Volta o contador de $printer para $capacity. Os trabalhos na fila desta impressora são retomados.';
  }

  @override
  String get plateRefilledSnack => 'Trocador de placas reabastecido';

  @override
  String plateChangerLast(int remaining, int capacity) {
    return 'Última placa · $remaining/$capacity';
  }

  @override
  String plateChangerEmpty(int remaining, int capacity) {
    return 'Trocador vazio · $remaining/$capacity';
  }

  @override
  String plateChangerLabel(int remaining, int capacity) {
    return 'Trocador de placas: restam $remaining de $capacity. Toque para reabastecer.';
  }

  @override
  String get queueOptClearsPlate => 'Limpa a própria placa';

  @override
  String get queueClearsPlateSome =>
      'Limpa a própria placa em algumas impressoras';

  @override
  String get queueTodoTab => 'A fazer';

  @override
  String queueTodoTabLabel(int count) {
    return 'A fazer: $count';
  }

  @override
  String get queueTodoEmpty => 'Nada a fazer. A fila não espera ninguém.';

  @override
  String get queueTodoPlateClear => 'Confirme que a placa está limpa';

  @override
  String get queueTodoPlateChangerEmpty => 'Trocador de placas vazio';

  @override
  String get queueTodoLoadFilament => 'Carregar filamento';

  @override
  String queueTodoLoadFilamentOn(String printers) {
    return 'Carregar filamento em $printers';
  }

  @override
  String get queueTodoReplaceSpool => 'Substituir carretel';

  @override
  String queueTodoReplaceSpoolOn(String printers) {
    return 'Substituir carretel em $printers';
  }

  @override
  String get queueTodoOr => 'ou';

  @override
  String get queueTodoStartStaged => 'Iniciar o trabalho preparado';

  @override
  String get queueTodoSensor => 'Bloqueado por um sensor';

  @override
  String get queueTodoPowerOnFailed => 'A impressora não ligou';

  @override
  String get queueTodoUnknown => 'Precisa de atenção';

  @override
  String queueTodoJobs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trabalhos',
      one: '1 trabalho',
    );
    return '$_temp0';
  }

  @override
  String get queueTodoNoStock => 'sem estoque no inventário';

  @override
  String queueTodoShortPlain(String filament) {
    return 'Não há $filament suficiente';
  }

  @override
  String queueTodoShortIn(String filament, String slots) {
    return 'Não há $filament suficiente em $slots';
  }

  @override
  String queueTodoShortHas(String filament, String slots, int remaining) {
    return 'Não há $filament suficiente: $slots tem $remaining g';
  }

  @override
  String queueTodoShortNeeds(
    String filament,
    String slots,
    int remaining,
    int required,
  ) {
    return 'Não há $filament suficiente: $slots tem $remaining g, o trabalho precisa de $required g';
  }

  @override
  String queuePrinterWrongGcode(String model) {
    return 'incompatível com o G-code de $model';
  }

  @override
  String queuePrinterWrongGcodeNote(String sliced, String model) {
    return 'Fatiado para $sliced, não imprime na $model';
  }

  @override
  String get wearPrinterOtherModel => 'Outro modelo';

  @override
  String get inventoryFieldNozzleMin => 'Bico mín.';

  @override
  String get inventoryFieldNozzleMax => 'Máx.';

  @override
  String get inventoryNozzleFromPreset => 'Do preset';

  @override
  String get inventoryNozzleIncomplete =>
      'Informe ambas as temperaturas ou nenhuma';

  @override
  String get inventoryNozzleInvalid =>
      'Graus inteiros 1–500, mín. não acima do máx.';

  @override
  String get sliceNozzle => 'Bico';

  @override
  String get sliceNozzles => 'Bicos';

  @override
  String sliceNozzleAsFitted(String name) {
    return 'Como em $name';
  }

  @override
  String get sliceNozzleFlowUnknown => 'Nenhuma impressora informa o fluxo';

  @override
  String get sliceNozzleFlowSection => 'Fluxo';

  @override
  String get sliceNozzleSideSection => 'Lado por filamento';

  @override
  String get sliceSideLeft => 'Esquerdo';

  @override
  String get sliceSideRight => 'Direito';

  @override
  String get sliceSideAuto => 'Auto';

  @override
  String sliceSideAutoTo(String side) {
    return 'Auto: $side';
  }

  @override
  String sliceNozzleMisfit(String printer, String size, String profile) {
    return '$printer tem ali um bico de $size mm e o perfil é para $profile mm';
  }

  @override
  String sliceNozzleMisfitRow(
    String n,
    String side,
    String size,
    String profile,
  ) {
    return 'Filamento $n, $side: bico $size mm, perfil $profile mm';
  }

  @override
  String get queueLabelField => 'Rótulo';

  @override
  String get queueLabelPlaceholder => 'ex.: #7652';

  @override
  String get queueLabelFilterHint => 'Filtrar por rótulo';

  @override
  String get queueLabelSet => 'Definir como';

  @override
  String get queueLabelRemove => 'Remover';

  @override
  String queueLabelSemantic(String label) {
    return 'Rótulo: $label';
  }

  @override
  String queueHistoryClearLabelledMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Remover do histórico os $count trabalhos que correspondem ao filtro?',
      one: 'Remover do histórico o trabalho que corresponde ao filtro?',
    );
    return '$_temp0';
  }

  @override
  String projectFileDoneOfTarget(int done, int target) {
    return 'Concluídos $done / $target';
  }

  @override
  String projectFileDoneCount(int count) {
    return 'Concluídos: $count';
  }

  @override
  String projectFilePrinting(int count) {
    return '$count imprimindo';
  }

  @override
  String projectFileQueued(int count) {
    return '$count na fila';
  }

  @override
  String projectFileFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count falharam',
      one: '1 falhou',
    );
    return '$_temp0';
  }

  @override
  String projectFileRejected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rejeitadas',
      one: '1 rejeitada',
    );
    return '$_temp0';
  }

  @override
  String projectPlannedSets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count planejados',
      one: '1 planejado',
    );
    return '$_temp0';
  }

  @override
  String get projectFileFilterLabel => 'Status de impressão';

  @override
  String get projectFileFilterAll => 'Todos';

  @override
  String get projectFileFilterNotStarted => 'Não iniciados';

  @override
  String get projectFileFilterQueued => 'Na fila';

  @override
  String get projectFileFilterPrinting => 'Imprimindo';

  @override
  String get projectFileFilterFailed => 'Com falha';

  @override
  String get projectFileFilterDone => 'Concluídos';

  @override
  String get projectFileFilterRemaining => 'Restantes';

  @override
  String projectFileFilterOption(String name, int count) {
    return '$name ($count)';
  }

  @override
  String get projectFileFilterNoMatch =>
      'Nenhum arquivo corresponde ao filtro.';

  @override
  String get queueVersions => 'Versões';

  @override
  String get queueVersionsNote =>
      'Estas versões foram definidas ao enfileirar o trabalho. Para alterá-las, cancele e enfileire de novo.';

  @override
  String get fmVersionsDeleteAll => 'Excluir todas as versões';

  @override
  String fmVersionsDeleteConfirm(int count, String name) {
    return 'Isso exclui todas as $count versões de \"$name\".';
  }

  @override
  String fmVersionsDeleteElsewhere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count delas estão em outras pastas.',
      one: '$count delas está em outra pasta.',
    );
    return '$_temp0';
  }

  @override
  String fmVersionsUngroupConfirm(int count, String name) {
    return 'As $count versões de \"$name\" voltam a ser arquivos separados. Nenhum arquivo é excluído.';
  }

  @override
  String get fmVersionsRemove => 'Remover do grupo';

  @override
  String get fmVersionsRemoved => 'Removido do grupo';

  @override
  String get fmVersionsLocked =>
      'Você não tem permissão para alterar este grupo';

  @override
  String get fmVersionsDeleteDenied => 'Você não pode excluir todas as versões';

  @override
  String fmVersionsInFolder(String folder) {
    return 'em $folder';
  }

  @override
  String get fmVersionsInRoot => 'na raiz da biblioteca';

  @override
  String get fmVersionsElsewhere => 'em outra pasta';

  @override
  String get fmVersionsMixed => 'Misto';

  @override
  String get fmVersionsPartialTitle => 'Adicionar como um único trabalho?';

  @override
  String fmVersionsPartialMessage(int selected, int total, String name) {
    return '$selected de $total versões de \"$name\" estão selecionadas. Adicionar as $total como um único trabalho com impressoras alternativas?';
  }

  @override
  String get fmVersionsAsOneJob => 'Como um único trabalho';

  @override
  String get fmVersionsSelectedOnly => 'Só os selecionados';

  @override
  String get preheatHeating => 'Pré-aquecendo';

  @override
  String get preheatSoaking => 'Estabilização térmica';

  @override
  String preheatSoakLeft(String time) {
    return 'faltam $time';
  }

  @override
  String preheatBed(String now, int target) {
    return 'Mesa $now / $target °C';
  }

  @override
  String preheatChamber(String now, int target) {
    return 'Câmara $now / $target °C';
  }

  @override
  String get preheatStartNow => 'Iniciar agora';

  @override
  String get preheatGone => 'O trabalho não está mais pré-aquecendo';

  @override
  String preheatShortChamber(int reached, int target) {
    return 'A câmara chegou a $reached de $target °C, iniciando mesmo assim';
  }

  @override
  String preheatShortBed(int reached, int target) {
    return 'A mesa chegou a $reached de $target °C, iniciando mesmo assim';
  }

  @override
  String preheatNoteChamber(int minutes, int reached, int target) {
    return 'Após $minutes min de pré-aquecimento, a câmara estava a $reached de $target °C. Enviado mesmo assim.';
  }

  @override
  String preheatNoteBed(int minutes, int reached, int target) {
    return 'Após $minutes min de pré-aquecimento, a mesa estava a $reached de $target °C. Enviado mesmo assim.';
  }

  @override
  String get threedfpDescription =>
      'Busque filamentos pelo código de barras e veja preços de lojas com um link para comprar novamente no formulário do carretel. Cada usuário conecta a própria conta; uma conta gratuita permite 100 buscas por mês.';

  @override
  String get threedfpConnected => 'Conectado';

  @override
  String threedfpConnectedAs(String email) {
    return 'Conectado como $email';
  }

  @override
  String get threedfpConnectedToast => 'Conectado ao 3D Filament Profiles';

  @override
  String threedfpPlan(String plan) {
    return 'Plano: $plan';
  }

  @override
  String get threedfpPlanFree => 'Gratuito';

  @override
  String get threedfpPlanApi => 'Acesso à API';

  @override
  String threedfpQuota(int remaining, int limit) {
    return 'Restam $remaining de $limit solicitações neste mês';
  }

  @override
  String get threedfpSyncNeedsApi =>
      'A sincronização de carretéis requer acesso à API no 3D Filament Profiles.';

  @override
  String get threedfpUpgrade => 'Obter acesso à API';

  @override
  String get threedfpDisconnect => 'Desconectar';

  @override
  String get threedfpDisconnected => 'Desconectado do 3D Filament Profiles';

  @override
  String get threedfpDeviceInstruction =>
      'Abra o 3D Filament Profiles, confira se ele mostra este código e aprove. O Bambuddy se conecta assim que você aprovar.';

  @override
  String get threedfpDeviceOpen => 'Abrir 3D Filament Profiles';

  @override
  String threedfpDeviceWaiting(String time) {
    return 'Aguardando aprovação… (o código expira em $time)';
  }

  @override
  String get threedfpStartFailed =>
      'Não foi possível iniciar a conexão com o 3D Filament Profiles.';

  @override
  String get threedfpDenied => 'A conexão foi negada no 3D Filament Profiles.';

  @override
  String get threedfpExpired =>
      'O código expirou. Toque em Conectar para tentar novamente.';

  @override
  String get threedfpPollFailed =>
      'O contato foi perdido enquanto aguardava a aprovação. Tente novamente.';

  @override
  String get threedfpAccountFailed =>
      'Não foi possível carregar os dados da conta do 3D Filament Profiles.';

  @override
  String get threedfpDisconnectFailed =>
      'Não foi possível desconectar do 3D Filament Profiles.';

  @override
  String get threedfpPlaceholder => 'Código de barras, ID do filamento ou link';

  @override
  String get threedfpLookup => 'Buscar';

  @override
  String get threedfpPick => 'Vários filamentos correspondem. Escolha um:';

  @override
  String get threedfpNoResults => 'Nada encontrado no 3D Filament Profiles.';

  @override
  String get threedfpApplied => 'Preenchido a partir do 3D Filament Profiles';

  @override
  String threedfpLinkedTo(int id) {
    return 'Vinculado ao filamento #$id do 3D Filament Profiles';
  }

  @override
  String get threedfpViewOn => 'Ver no 3D Filament Profiles';

  @override
  String get threedfpUnlink => 'Desvincular';

  @override
  String get threedfpReorder => 'Comprar novamente';

  @override
  String get threedfpNoStores => 'Nenhum preço de loja conhecido.';

  @override
  String get threedfpDiscontinued => 'Descontinuado';

  @override
  String get threedfpInStock => 'em estoque';

  @override
  String get threedfpOutOfStock => 'esgotado';

  @override
  String get threedfpLinkSaveFailed =>
      'O carretel foi salvo, mas o vínculo com o 3D Filament Profiles não.';

  @override
  String get threedfpErrorDisconnected =>
      'O 3D Filament Profiles não aceita mais a conexão. Conecte novamente em Configurações.';

  @override
  String get threedfpErrorNoAccess =>
      'Seu plano do 3D Filament Profiles não inclui isso.';

  @override
  String get threedfpErrorRateLimited =>
      'O limite de solicitações do 3D Filament Profiles foi atingido. Tente novamente mais tarde.';

  @override
  String get threedfpErrorBadQuery =>
      'Informe um código de barras, um ID de filamento ou um link para um filamento.';

  @override
  String get threedfpErrorFailed =>
      'Não foi possível acessar o 3D Filament Profiles.';

  @override
  String get serverSettingsThreedfpSubtitle =>
      'Busca de filamentos por código de barras e preços';

  @override
  String get threedfpConnect => 'Conectar';

  @override
  String get threedfpConnectHint =>
      'Conecte-o nas configurações do servidor para buscar carretéis';

  @override
  String get threedfpFill => 'Preencher a partir de código, ID ou link';

  @override
  String get threedfpScan => 'Ler código de barras';

  @override
  String get threedfpScanHint =>
      'Aponte a câmera para o código de barras na caixa ou no carretel';

  @override
  String threedfpShops(int count) {
    return 'Lojas: $count';
  }

  @override
  String get threedfpSearchAnother => 'Buscar outro';

  @override
  String get threedfpTitle => '3D Filament Profiles';

  @override
  String get threedfpLinkReadFailed =>
      'Não foi possível ler o vínculo deste carretel. Toque para tentar novamente.';

  @override
  String get cameraNoPermission => 'Você não tem permissão para ver as câmeras';

  @override
  String get cameraOwnPrintOnly =>
      'Você só pode ver a câmera enquanto uma impressão que você colocou na fila estiver em andamento aqui';

  @override
  String get groupCameraViewOwnHint =>
      'Somente enquanto a impressora executa uma impressão que o próprio usuário colocou na fila.';

  @override
  String get queueSettingsInventoryColoursTitle =>
      'Mostrar cores do inventário';

  @override
  String get queueSettingsInventoryColoursDesc =>
      'Ao imprimir em qualquer impressora de um modelo, oferece cores do inventário que nenhuma tem carregadas, com o estoque.';

  @override
  String get queueOverrideGroupLoaded => 'Carregados agora';

  @override
  String get queueOverrideGroupInventory => 'No inventário, não carregados';

  @override
  String get queueOverrideGroupSaved => 'Salvo com este trabalho';

  @override
  String queueStockSpools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count carretéis',
      one: '1 carretel',
    );
    return '$_temp0';
  }

  @override
  String get queueStockNone => 'esgotado no inventário';

  @override
  String get queueStockNoneWarning =>
      'Não há mais deste filamento no inventário.';

  @override
  String get queueStockNoneWaits =>
      'O trabalho vai esperar até ele ser carregado.';

  @override
  String queueStockShortWarning(int required, int remaining) {
    return 'Este trabalho precisa de $required g deste filamento; o inventário tem $remaining g.';
  }

  @override
  String get notifEvtFilamentWait => 'Trabalho aguardando filamento';

  @override
  String get notifEvtFilamentWaitDesc =>
      'Um trabalho na fila precisa de filamento: carregar ou comprar';

  @override
  String get notifFilamentWaitWhen => 'Alerta de filamento';

  @override
  String get notifFilamentWaitAlways => 'Sempre';

  @override
  String get notifFilamentWaitNoStock => 'Esgotado';

  @override
  String get notifFilamentWaitNeedsSetting =>
      'Enviado somente enquanto “Mostrar cores do inventário” estiver ativado.';

  @override
  String get notifFilamentOutOfStockTitle => 'Filamento esgotado';

  @override
  String notifFilamentWaitLoadBody(
    String jobs,
    String printer,
    String filament,
  ) {
    return '$jobs ($printer): carregue $filament';
  }

  @override
  String notifFilamentWaitNoStockBody(
    String jobs,
    String printer,
    String filament,
  ) {
    return '$jobs ($printer) está aguardando $filament';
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
    return 'Seu grupo não pode usar $filament';
  }

  @override
  String filamentBlockedFile(String filaments) {
    return 'Este arquivo usa um filamento com o qual seu grupo não pode imprimir: $filaments';
  }

  @override
  String get mappingStatusBlocked => 'Bloqueado';

  @override
  String get groupFilamentsTitle => 'Acesso aos filamentos';

  @override
  String get groupFilamentsAdmins =>
      'Administradores sempre podem usar todos os filamentos.';

  @override
  String get groupFilamentsLimit => 'Limitar filamentos';

  @override
  String get groupFilamentsOpen =>
      'Sem limite: os membros podem imprimir com qualquer filamento.';

  @override
  String get groupFilamentsBlockMode => 'Bloquear estes filamentos';

  @override
  String get groupFilamentsAllowMode => 'Permitir apenas estes filamentos';

  @override
  String get groupFilamentsMaterial => 'Tipo de material';

  @override
  String get groupFilamentsId => 'ID do filamento';

  @override
  String get groupFilamentsValue => 'Valor da regra';

  @override
  String get groupFilamentsMaterialExample => 'ex.: PETG';

  @override
  String get groupFilamentsIdExample => 'ex.: GFG03';

  @override
  String get groupFilamentsAddRule => 'Adicionar regra';

  @override
  String groupFilamentsRemoveRule(String value) {
    return 'Remover $value';
  }

  @override
  String get groupFilamentsNoRules => 'Nenhuma regra ainda.';

  @override
  String get groupFilamentsEmptyAllow =>
      'Sem regras, uma lista de permitidos bloqueia todos os filamentos.';

  @override
  String get groupFilamentsHint =>
      'Um tipo de material corresponde pelo nome (PETG não corresponde a PETG-CF); PA-CF, PA12-CF e PAHT-CF contam como um só material, como a impressora os trata. Um ID de filamento é o ID da predefinição do fatiador, ex.: GFG03 para Bambu PETG Matte. Um membro pode usar um filamento se qualquer um dos seus grupos limitados permitir.';

  @override
  String get groupFilamentsSummaryOpen => 'Sem limite';

  @override
  String groupFilamentsSummaryBlock(String values) {
    return 'Bloqueia: $values';
  }

  @override
  String groupFilamentsSummaryAllow(String values) {
    return 'Apenas: $values';
  }

  @override
  String get groupFilamentsDone => 'Concluído';

  @override
  String get nozzleFlowTpuHigh => 'TPU alto fluxo';

  @override
  String get nozzleFlowTpu285 => 'TPU 2,85 mm';

  @override
  String get nozzleFlowE3dHigh => 'E3D alto fluxo';

  @override
  String get serverLabelPrinterSubtitle =>
      'Brother QL na rede do servidor, para todos';

  @override
  String get serverLabelPrinterType => 'Tipo de impressora';

  @override
  String get serverLabelPrinterOff => 'Desativada';

  @override
  String get serverLabelPrinterBrotherQl => 'Brother QL (rede)';

  @override
  String get serverLabelPrinterAddress => 'Endereço';

  @override
  String get serverLabelPrinterModel => 'Modelo da impressora';

  @override
  String get serverLabelPrinterTape => 'Fita carregada';

  @override
  String get serverLabelPrinterTest => 'Impressão de teste';

  @override
  String get serverLabelPrinterTestSent => 'Etiqueta de teste enviada.';

  @override
  String serverLabelPrinterTestAnswered(int width, String media) {
    return 'Etiqueta de teste enviada. A impressora respondeu: fita $media de $width mm';
  }

  @override
  String serverLabelPrinterTestErrors(String errors) {
    return 'A impressora informa: $errors';
  }

  @override
  String get serverLabelPrinterSaved => 'Impressora de etiquetas salva';

  @override
  String get labelRollTemplate => 'Rolo (fita da impressora de etiquetas)';

  @override
  String get labelRollTemplateHint =>
      'Fita contínua cortada no comprimento escolhido.';

  @override
  String get labelRollMedia => 'Tamanho da mídia';

  @override
  String get labelRollLength => 'Comprimento (mm)';

  @override
  String labelRollLengthInvalid(int min, int max) {
    return 'Informe um comprimento de $min a $max mm.';
  }

  @override
  String get labelSendServerPrinter => 'Impressora do servidor';

  @override
  String get labelServerPrintNote =>
      'Impresso em preto e branco na impressora de etiquetas.';

  @override
  String labelServerPrintWrongTape(String media) {
    return 'A impressora de etiquetas tem fita de $media.';
  }

  @override
  String labelServerPrintTooMany(int max) {
    return 'No máximo $max etiquetas por vez. Escolha menos carretéis.';
  }

  @override
  String labelServerPrintTooLong(int total, int max) {
    return '$total mm de fita passam do limite de $max mm por impressão. Escolha menos etiquetas ou mais curtas.';
  }

  @override
  String labelJobPrinting(int count) {
    return 'Imprimindo etiquetas: $count…';
  }

  @override
  String labelJobPrinted(int count) {
    return 'Etiquetas impressas: $count';
  }

  @override
  String labelJobError(String reason) {
    return 'Não foi possível imprimir: $reason';
  }

  @override
  String get labelJobFailed => 'As etiquetas não foram impressas.';

  @override
  String get labelJobUnknown =>
      'O servidor não conhece mais esta impressão. Verifique se as etiquetas saíram.';

  @override
  String get labelJobTimedOut =>
      'Ainda imprimindo após 30 minutos. Verifique a impressora de etiquetas.';

  @override
  String get labelJobUnreachable =>
      'O servidor parou de responder. Verifique se as etiquetas saíram.';

  @override
  String get spoolPrintLabelAfterSave => 'Imprimir etiqueta após salvar';

  @override
  String get spoolPrintLabelAfterSaveHint =>
      'Na impressora de etiquetas do servidor';

  @override
  String spoolLabelPrintFailed(String reason) {
    return 'Carretel salvo, mas a etiqueta não foi impressa: $reason';
  }

  @override
  String spoolLabelPrintPartial(int printed, int total, String reason) {
    return 'Carretéis salvos, mas a impressão parou após $printed de $total etiquetas: $reason';
  }

  @override
  String get projectLabelAction => 'Imprimir etiqueta';

  @override
  String get projectLabelTitle => 'Etiqueta do projeto';

  @override
  String get projectLabelQuantity => 'Quantidade no saco';

  @override
  String get projectLabelQuantityHint => 'Deixe vazio para não imprimir';

  @override
  String projectLabelQuantityInvalid(int max) {
    return 'Informe um número inteiro de 1 a $max.';
  }

  @override
  String get projectLabelNote => 'Nota';

  @override
  String get projectLabelCopies => 'Número de etiquetas';

  @override
  String get projectLabelPrint => 'Imprimir na impressora do servidor';

  @override
  String get labelServerPrintRollOnly =>
      'A impressora do servidor só aceita o formato Rolo.';

  @override
  String labelServerPrintTooLongFixed(int total, int max) {
    return '$total mm de etiquetas passam do limite de $max mm por impressão. Escolha menos.';
  }

  @override
  String spoolLabelsPrintFailed(String reason) {
    return 'Carretéis salvos, mas as etiquetas não foram impressas: $reason';
  }

  @override
  String get newsTitle => 'DoYouHost news';

  @override
  String get newsDesc =>
      'Avisos sobre o app, obtidos de news.doyouhost.dev. Desativado: o app não se conecta a esse servidor.';

  @override
  String get newsTurnOff => 'Desativar DoYouHost news';

  @override
  String get newsOffNote => 'DoYouHost news está desativado.';

  @override
  String get newsTurnOn => 'Ativar';

  @override
  String get newsLoadFailed => 'Não foi possível carregar esta publicação';

  @override
  String get newsVideoFailed => 'Não foi possível baixar o vídeo';

  @override
  String newsDownloading(String received, String total) {
    return '$received de $total';
  }

  @override
  String get newsPostGone => 'Esta publicação não está mais disponível.';

  @override
  String get usageSectionTitle => 'Estatísticas de uso';

  @override
  String get usageSwitchTitle => 'Estatísticas de uso anônimas';

  @override
  String get usageSwitchDesc =>
      'Uma vez por dia: quais telas e botões são usados. Sem nomes de impressoras, arquivos ou senhas. Desativado: nada é enviado.';

  @override
  String get usageDetailsTitle => 'O que é enviado';

  @override
  String get usageDetailsSubtitle => 'A lista e um exemplo';

  @override
  String get usagePromptTitle => 'Ajudar a melhorar o app?';

  @override
  String get usagePromptBody =>
      'Uma vez por dia enviamos um registro anônimo das telas e botões usados. Sem nomes de impressoras, arquivos ou senhas.';

  @override
  String get usagePromptDetails => 'O que exatamente é enviado';

  @override
  String get usagePromptAllow => 'Concordo';

  @override
  String get usagePromptDecline => 'Não, obrigado';

  @override
  String get usageSentHeader => 'Enviado';

  @override
  String get usageSentScreens => 'Telas abertas';

  @override
  String get usageSentScreensEx => 'p. ex. Fila';

  @override
  String get usageSentTaps => 'Botões pressionados';

  @override
  String get usageSentTapsEx => 'p. ex. Adicionar à fila';

  @override
  String get usageSentWrites => 'Gravações aceitas pelo servidor';

  @override
  String get usageSentWritesEx => 'p. ex. Iniciar impressão';

  @override
  String get usageSentSystem => 'Versão do app e do Android, idioma';

  @override
  String get usageSentNote =>
      'No máximo uma vez por dia, sem contagem nem horário de uso.';

  @override
  String get usageExampleHeader => 'Exemplo: um dia';

  @override
  String get usageNotSentHeader => 'Não enviado';

  @override
  String get usageNotSentNames => 'Nomes de impressoras, arquivos e filamentos';

  @override
  String get usageNotSentSecrets => 'Endereço do servidor, senhas e chaves';

  @override
  String get usageNotSentDevice => 'Modelo do celular';

  @override
  String get usageSentServer => 'Versão do servidor bambuddy, só números';

  @override
  String get usageServerNote =>
      'Contado com o Aptabase, software de código aberto, no servidor do próprio desenvolvedor.';

  @override
  String get addPrinterType => 'Tipo de impressora';

  @override
  String get addPrinterHost => 'Nome do host ou endereço IP';

  @override
  String get addPrinterPrinterUuid => 'UUID da impressora';

  @override
  String get addPrinterOctoprintUrl => 'URL do OctoPrint';

  @override
  String get addPrinterApiUrl => 'URL da API (opcional)';

  @override
  String get addPrinterApiUrlHelp => 'Só para outra porta ou um proxy reverso.';

  @override
  String get addPrinterTokenOptional => 'Token da API (opcional)';

  @override
  String get addPrinterApiKey => 'Chave da API';

  @override
  String get addPrinterPassword => 'Senha ou chave da API';

  @override
  String get addPrinterAccessToken => 'Token de acesso';

  @override
  String get addPrinterUsername => 'Nome de usuário';

  @override
  String get addPrinterUsernameHelp => 'Deixe vazio para usar maker.';

  @override
  String get addPrinterRevealSecret => 'Mostrar chave ou token';

  @override
  String get addPrinterHideSecret => 'Ocultar chave ou token';

  @override
  String get addPrinterConnectionNoteHttp =>
      'O servidor verifica a conexão antes de salvar, então um endereço ou uma chave errados são informados e nada é criado.';

  @override
  String get addPrinterErrConnectionHttp =>
      'Não foi possível conectar à impressora. Verifique o endereço e a chave ou o token.';

  @override
  String get addPrinterErrOctoprintKey =>
      'O OctoPrint não aceitou a chave da API. Copie uma chave de usuário ou de aplicativo das configurações dele.';

  @override
  String addPrinterErrOctoprintPermissions(String permissions) {
    return 'A chave do OctoPrint não tem as permissões: $permissions.';
  }

  @override
  String get editPrinterPowerWatts => 'Potência ao imprimir (W)';

  @override
  String get editPrinterPowerWattsHelp =>
      'Consumo médio, para a estimativa de energia. Deixe vazio para nenhum.';

  @override
  String get editPrinterPowerWattsInvalid => 'Digite um número de 0 a 10000';

  @override
  String get controllerMoveUnsupported =>
      'O firmware desta impressora não aceita comandos de movimento.';

  @override
  String get controllerNoTargetControl =>
      'O firmware desta impressora não aceita aqui uma temperatura alvo.';

  @override
  String get cameraNotSetUp => 'Esta impressora não tem câmera configurada';

  @override
  String get pfmUpload => 'Enviar arquivo';

  @override
  String get pfmUploading => 'Enviando…';

  @override
  String get pfmUploadUnsupported =>
      'Só é possível enviar arquivos G-code, BGCode e 3MF para a impressora';

  @override
  String pfmUploaded(String name) {
    return '$name enviado';
  }

  @override
  String get pfmUploadExistsTitle => 'Já está na impressora';

  @override
  String pfmUploadExistsBody(String name) {
    return '$name já está nesta pasta.';
  }

  @override
  String get pfmKeepBoth => 'Manter ambos';

  @override
  String get pfmReplace => 'Substituir';

  @override
  String get pfmKeepBothDesc => 'Salva o novo arquivo como cópia numerada.';

  @override
  String get pfmReplaceDesc => 'Substitui o arquivo na impressora.';

  @override
  String get pfmPrint => 'Imprimir';

  @override
  String get pfmPrintConfirmTitle => 'Iniciar a impressão?';

  @override
  String pfmPrintConfirmBody(String file, String printer) {
    return 'Imprimir $file em $printer agora? Começa assim que você confirmar.';
  }

  @override
  String pfmPrintStarted(String file) {
    return 'Imprimindo $file';
  }

  @override
  String get demoServerBody => 'Qual servidor você usa?';

  @override
  String get demoBambuddyDesc => 'Impressoras Bambu Lab';

  @override
  String get demoPrintbuddyDesc => 'Também Klipper e OctoPrint';

  @override
  String editPrinterAbrasiveWearCost(String currency) {
    return 'Custo de desgaste abrasivo por hora de impressão ($currency)';
  }

  @override
  String get editPrinterAbrasiveWearCostHelp =>
      'Para filamentos com fibra de carbono ou de vidro (CF, GF): cobrado sobre a parte deles na impressão. Vazio usa a taxa normal.';

  @override
  String queueTimeUpTo(String duration) {
    return 'até $duration';
  }

  @override
  String get queueSortPosition => 'Posição';

  @override
  String get queueSortSchedule => 'Agendamento';

  @override
  String get queueSortPrintTime => 'Tempo de impressão';

  @override
  String get queueSortShortestFirst =>
      '“Trabalho mais curto primeiro” está ativado, então o servidor define a ordem.';

  @override
  String get queueTimesTitle => 'Tempo de impressão por modelo de impressora';

  @override
  String get ctrlDryDryerSlots => 'Slots do secador';

  @override
  String get ctrlDrySlotNotLoaded => 'não carregada';

  @override
  String get ctrlDrySlotBypass => 'bypass';

  @override
  String ctrlDryAgoDays(int count) {
    return 'há $count d';
  }

  @override
  String ctrlDryAgoHours(int count) {
    return 'há $count h';
  }

  @override
  String get ctrlDryPlanLoading => 'Carregando as configurações recomendadas…';

  @override
  String get ctrlDryPlanFailed =>
      'Não foi possível carregar as configurações recomendadas, mostrando a predefinição do material';

  @override
  String get ctrlDryPlanNoSettings =>
      'Nenhum carretel no secador tem configurações de secagem, mostrando a predefinição do material';

  @override
  String ctrlDryOverLimit(int count, int temp, String slots) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$temp °C está acima do que os slots $slots suportam',
      one: '$temp °C está acima do que o slot $slots suporta',
    );
    return '$_temp0';
  }

  @override
  String ctrlDryWantsTemp(String spool, int temp) {
    return '$spool precisa de $temp °C e só secará em parte';
  }

  @override
  String ctrlDryWantsTempSlots(String slots, int temp) {
    return 'Os slots $slots precisam de $temp °C e só secarão em parte';
  }

  @override
  String ctrlDryTimeBy(int count, int hours, String slots) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$hours h definidas pelos slots $slots',
      one: '$hours h definidas pelo slot $slots',
    );
    return '$_temp0';
  }

  @override
  String ctrlDryPullOut(int temp, String spools, int safeTemp) {
    return '$temp °C exige puxar para fora da entrada do AMS a ponta do filamento de $spools; enquanto estiver carregado, o secador fica limitado a $safeTemp °C.';
  }

  @override
  String ctrlDryPullOutFirst(int temp) {
    return 'Usar $temp °C, vou retirá-lo';
  }

  @override
  String ctrlDryKeepLoaded(int temp) {
    return 'Usar $temp °C, mantê-lo carregado';
  }

  @override
  String ctrlDryNotFullyDryable(String spool) {
    return 'Este AMS não consegue secar $spool por completo.';
  }

  @override
  String ctrlDryNoSettingsFor(String spool) {
    return 'Sem configurações de secagem para $spool, não conta para a temperatura.';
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
  String get ctrlDryStatNow => 'Atual';

  @override
  String ctrlDryLeft(String time) {
    return 'faltam $time';
  }

  @override
  String ctrlDryOfTotal(String time) {
    return 'de $time';
  }

  @override
  String get ctrlDryRestart => 'Reiniciar';

  @override
  String get ctrlDryRestartNotIdle =>
      'O AMS ainda não terminou de parar o último ciclo, então o novo não foi iniciado. Tente novamente em instantes.';

  @override
  String ctrlDrySpools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count carretéis',
      one: '$count carretel',
    );
    return '$_temp0';
  }

  @override
  String get ctrlDryStopTitle => 'Parar a secagem?';

  @override
  String ctrlDryStopBody(String ams) {
    return 'O $ams para de aquecer agora e o ciclo termina.';
  }

  @override
  String get ctrlDrySlotAssign => 'Abre o slot para atribuir um carretel';

  @override
  String get ctrlDryDryerSlotsUnknown =>
      'O AMS ainda não informou quais slots o secador aquece';

  @override
  String get ctrlDryRotate => 'Girar os carretéis durante a secagem';

  @override
  String get ctrlDryRotateUnavailable =>
      'Um slot deste AMS está carregado até o cabeçote, então os carretéis não podem girar. Recolha o filamento primeiro.';

  @override
  String get externalSlotsTitle => 'Slots externos';

  @override
  String get externalSlotsEdit => 'Nome e link dos slots externos';

  @override
  String get externalSlotsIntro =>
      'Dê a cada entrada externa um nome e, se quiser, um link para a página do dispositivo que a alimenta (um alimentador, um secador). O link abre na folha do slot.';

  @override
  String get externalSlotNameLink => 'Nome e link';

  @override
  String get externalSlotName => 'Nome';

  @override
  String get externalSlotLink => 'Link (opcional)';

  @override
  String get externalSlotLinkInvalid =>
      'Use um endereço que comece com http:// ou https://.';

  @override
  String get externalSlotSave => 'Salvar';

  @override
  String get externalSlotSaveFailed =>
      'Não foi possível salvar. Verifique os links e tente novamente.';

  @override
  String get externalSlotSaveError =>
      'Não foi possível salvar. Tente novamente.';

  @override
  String get externalSlotLoadFailed =>
      'Não foi possível carregar os nomes. Tente novamente.';

  @override
  String externalSlotOpen(String name) {
    return 'Abrir $name';
  }

  @override
  String get externalSlotHasLink => 'Tem um link';

  @override
  String sliceMixedHeading(int count) {
    return 'Filamento misturado · $count';
  }

  @override
  String get sliceMixedHint =>
      'Impresso alternando camadas finas dos filamentos acima. Não está carregado em um slot.';

  @override
  String sliceMixedSlot(String n) {
    return 'Slot $n';
  }

  @override
  String get sliceMixedTuned => 'Ajustado';

  @override
  String get sliceMixedUnused => 'Não está nesta placa';

  @override
  String sliceMixedTuneTitle(String n) {
    return 'Ajustar o slot $n';
  }

  @override
  String sliceMixedShareOf(String name) {
    return 'Parte de $name';
  }

  @override
  String sliceMixedRemainder(String name, int percent) {
    return '$name: $percent% (o resto)';
  }

  @override
  String sliceMixedGradientStart(String name) {
    return 'Início · $name';
  }

  @override
  String sliceMixedGradientEnd(String name) {
    return 'Fim · $name';
  }

  @override
  String get sliceMixedMinShare => 'Cada filamento mantém pelo menos 1%.';

  @override
  String get sliceMixedBefore => 'Antes';

  @override
  String get sliceMixedAfter => 'Novo';

  @override
  String get sliceMixedReset => 'Redefinir';

  @override
  String get sliceMixedSave => 'Salvar';

  @override
  String get sliceMixedTune => 'Ajustar';

  @override
  String get sliceMixedSublayerOff =>
      'As misturas em gradiente são impressas como camadas alternadas 50/50 com as subcamadas de cor mista desligadas.';

  @override
  String get sliceMixedTurnOn => 'Ligar';

  @override
  String get sliceMixedVariableLayer =>
      'A subcamada de cor mista está ativa. Usá-la com altura de camada variável pode afetar a qualidade de impressão.';

  @override
  String get sliceMixedOrca =>
      'O OrcaSlicer não consegue fatiar filamentos misturados. Mude o slicer para o Bambu Studio nas configurações para fatiar este projeto.';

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
    return 'Configurações do filamento: $slot';
  }

  @override
  String sliceFilamentSettingsTitle(String slot) {
    return '$slot: configurações';
  }

  @override
  String get sliceFilamentSettingsHint =>
      'Somente para este fatiamento. Campos vazios mantêm o valor da predefinição.';

  @override
  String sliceFilamentSettingsUseFile(int count) {
    return 'Usar as configurações de filamento do arquivo ($count)';
  }

  @override
  String get sliceFilamentSettingsUseFileHint =>
      'O que o autor do arquivo alterou para este filamento, ajustado à impressora para a qual foi feito. Um valor digitado tem prioridade.';

  @override
  String sliceFilamentSettingsFileValue(String value) {
    return 'Arquivo: $value';
  }

  @override
  String sliceFilamentSettingsUseFileValue(
    String setting,
    String value,
    String slot,
  ) {
    return 'Usar $setting do arquivo ($value) para $slot';
  }

  @override
  String get sliceFilamentSettingsFromPreset => 'Da predefinição';

  @override
  String get sliceFilamentSettingsNotNumber => 'Digite um número';

  @override
  String get sliceFilamentSettingsNotWhole => 'Digite um número inteiro';

  @override
  String sliceFilamentSettingsRange(String min, String max) {
    return 'De $min a $max';
  }

  @override
  String sliceFilamentSettingsRangeAbove(String min, String max) {
    return 'Mais de $min, até $max';
  }

  @override
  String get sliceFilamentSettingsReset => 'Redefinir';

  @override
  String sliceFilamentSettingsResetField(String setting) {
    return 'Redefinir $setting';
  }

  @override
  String get sliceFilamentSettingsSave => 'Salvar';

  @override
  String get sliceFilamentSettingNozzleTemperature => 'Temperatura do bico';

  @override
  String get sliceFilamentSettingNozzleTemperatureFirstLayer =>
      'Temperatura do bico, primeira camada';

  @override
  String get sliceFilamentSettingFlowRatio => 'Razão de fluxo';

  @override
  String get sliceFilamentSettingRetractionLength => 'Comprimento de retração';

  @override
  String get sliceFilamentSettingMaxVolumetricSpeed =>
      'Velocidade volumétrica máxima';

  @override
  String get certProblemTitle => 'Problema com o certificado';

  @override
  String get certCauseWrongAddress => 'O certificado é de outro endereço';

  @override
  String get certCauseExpired => 'O certificado expirou';

  @override
  String get certCauseNotYetValid => 'O certificado ainda não está em vigor';

  @override
  String get certCauseIncompleteChain =>
      'O servidor não envia a cadeia de certificados completa';

  @override
  String get certCauseUnknownIssuer => 'Este celular não confia no emissor';

  @override
  String certHintWrongAddress(String name, String host) {
    return 'O servidor enviou um certificado emitido para $name. Você se conectou a $host. Use esse nome no lugar.';
  }

  @override
  String get certHintWrongAddressNoName =>
      'O certificado foi emitido para um nome diferente daquele em que você se conectou. Use o nome do certificado.';

  @override
  String get certHintIncompleteChain =>
      'O servidor envia só o próprio certificado. Deveria enviar também a cadeia completa: use fullchain.pem em vez de cert.pem.';

  @override
  String get certHintUnknownIssuer =>
      'Se for a sua própria autoridade certificadora, importe o certificado dela. Uma autoridade pública também pode falhar quando o servidor omite o certificado intermediário.';

  @override
  String certHintExpired(String date) {
    return 'Expirou em $date. Verifique o servidor e o relógio deste celular.';
  }

  @override
  String certHintNotYetValid(String date) {
    return 'Passa a valer em $date. Verifique o relógio deste celular.';
  }

  @override
  String get certHintOther =>
      'Este celular não conseguiu verificar o certificado. Compare com o que você espera.';

  @override
  String get certSheetSent => 'O que o servidor enviou';

  @override
  String get certIssuedTo => 'Emitido para';

  @override
  String get certIssuedBy => 'Emitido por';

  @override
  String get certValid => 'Validade';

  @override
  String get certFingerprint => 'Impressão digital (SHA-256)';

  @override
  String get certCopyFingerprint => 'Copiar impressão digital';

  @override
  String get certFingerprintCopied => 'Impressão digital copiada';

  @override
  String get certViewNote => 'Ver um certificado não é confiar nele.';

  @override
  String get certUnavailable =>
      'Não foi possível ler o certificado do servidor.';

  @override
  String get certHintClock => 'Verifique o servidor e o relógio deste celular.';

  @override
  String get queueSettingsWakeTitle =>
      'Ligar uma impressora que aguarda a placa';

  @override
  String get queueSettingsWakeDesc =>
      'Para um trabalho na fila de uma só impressora. Desativado: uma impressora desligada continua desligada até a placa ser confirmada. Ativado: ela liga mesmo assim, por exemplo para verificar a placa pela câmera.';

  @override
  String get archiveSettingsTitle => 'Arquivo';

  @override
  String get serverSettingsArchiveSubtitle => 'Timelapses na impressora';

  @override
  String get archiveDeleteTimelapseTitle =>
      'Apagar os timelapses da impressora';

  @override
  String get archiveDeleteTimelapseDesc =>
      'Um timelapse é apagado do armazenamento da impressora quando já está no arquivo e o tamanho foi verificado. Desativado mantém os vídeos na impressora.';

  @override
  String get sliceOnePerPlate => 'Um arquivo por placa';

  @override
  String get sliceOnePerPlateHint =>
      'Cada placa salva em um arquivo próprio numerado.';

  @override
  String get sliceAllPlatesSeparateHint =>
      'Os filamentos cobrem todos os slots do projeto.';

  @override
  String sliceAllPlatesSeparate(int count) {
    return 'Fatiar $count placas em arquivos separados';
  }

  @override
  String sliceDoneFiles(int count) {
    return 'Salvo em $count arquivos';
  }

  @override
  String get queueEditAlsoPrintOn => 'Imprimir também em';

  @override
  String sliceObjectCount(int count) {
    return 'Alterações: $count';
  }

  @override
  String get sliceObjectNoSource =>
      'Nenhuma fonte não fatiada está salva neste arquivo. Os controles de geometria estão indisponíveis.';

  @override
  String sliceObjectFallback(int index) {
    return 'Objeto $index';
  }

  @override
  String get sliceObjectsEmpty =>
      'Nenhum objeto que possa ser girado foi encontrado neste arquivo.';

  @override
  String sliceObjectRotationAxis(String axis) {
    return 'Rotação em torno do eixo $axis em graus';
  }

  @override
  String sliceObjectRotateMinus(String axis, int degrees) {
    return 'Girar −$degrees graus em torno do eixo $axis';
  }

  @override
  String sliceObjectRotatePlus(String axis, int degrees) {
    return 'Girar +$degrees graus em torno do eixo $axis';
  }

  @override
  String sliceObjectPositionAxis(String axis) {
    return 'Posição $axis (mm)';
  }

  @override
  String get sliceObjectReset => 'Redefinir objeto';

  @override
  String get sliceObjectResetAll => 'Redefinir todas as alterações';

  @override
  String get sliceObjectRotate => 'Girar';

  @override
  String get sliceObjectMove => 'Mover';

  @override
  String get sliceObjectDegreesHint =>
      'Os ângulos são somados à orientação salva no arquivo e aplicados na ordem X, Y e, por fim, Z.';

  @override
  String get sliceObjectOrientLocked =>
      'A orientação automática controla as rotações na pré-visualização e no fatiamento. As rotações manuais são temporariamente ignoradas.';

  @override
  String get sliceObjectArrangeLocked =>
      'A organização automática controla o posicionamento na pré-visualização e no fatiamento. As movimentações manuais são temporariamente ignoradas.';

  @override
  String get sliceObjects => 'Girar e mover objetos';

  @override
  String get sliceObjectsDone => 'Concluído';

  @override
  String get sliceModelError => 'Não foi possível carregar o modelo';

  @override
  String sliceModelHttpError(int status) {
    return 'O servidor não entregou o arquivo do modelo ($status).';
  }

  @override
  String get labelGroupPrinter => 'Impressora de etiquetas';

  @override
  String get labelGroupSheet => 'Folha de adesivos, impressora comum';

  @override
  String get labelGroupAms => 'Suporte AMS';

  @override
  String get labelMoreOptions => 'Mais opções';

  @override
  String get labelServerPrinterSetUp => 'Configurar a impressora do servidor';

  @override
  String get inventoryLabelsDymo99012 => 'DYMO 99012 / 99013 (89 × 36 mm)';

  @override
  String get inventoryLabelsDymo11352 => 'DYMO 11352 (54 × 25 mm)';

  @override
  String get inventoryLabelsDymoHint =>
      'Uma por página; imprima com o driver da DYMO.';

  @override
  String get labelSheetPage4x6 => '4 × 6 pol.';

  @override
  String stepLower(String step) {
    return 'Diminuir $step';
  }

  @override
  String stepRaise(String step) {
    return 'Aumentar $step';
  }

  @override
  String stepDecrease(String step) {
    return 'Reduzir $step';
  }

  @override
  String stepIncrease(String step) {
    return 'Aumentar $step';
  }

  @override
  String get dryTempLess => 'Temperatura: diminuir 1°C';

  @override
  String get dryTempMore => 'Temperatura: aumentar 1°C';

  @override
  String get dryTimeLess => 'Tempo: diminuir uma hora';

  @override
  String get dryTimeMore => 'Tempo: aumentar uma hora';

  @override
  String get colorNameTeal => 'Verde-azulado';

  @override
  String get colorWheelHint =>
      'Disco de cores. Você também pode digitar a cor como código HEX';

  @override
  String pickerIconName(String icon) {
    String _temp0 = intl.Intl.selectLogic(icon, {
      'droplet': 'Gota',
      'flame': 'Chama',
      'ruler': 'Régua',
      'sparkles': 'Brilhos',
      'square': 'Quadrado',
      'cable': 'Cabo',
      'wrench': 'Chave inglesa',
      'calendar': 'Calendário',
      'timer': 'Temporizador',
      'cog': 'Engrenagem',
      'fan': 'Ventilador',
      'zap': 'Raio',
      'wind': 'Vento',
      'thermometer': 'Termômetro',
      'layers': 'Camadas',
      'box': 'Caixa',
      'target': 'Alvo',
      'refreshcw': 'Atualizar',
      'settings': 'Configurações',
      'filter': 'Filtro',
      'circledot': 'Ponto em um círculo',
      'globe': 'Globo',
      'link': 'Link',
      'externallink': 'Link externo',
      'book': 'Livro',
      'filetext': 'Documento',
      'home': 'Casa',
      'star': 'Estrela',
      'heart': 'Coração',
      'bookmark': 'Marcador',
      'shoppingcart': 'Carrinho de compras',
      'music': 'Nota musical',
      'video': 'Vídeo',
      'image': 'Imagem',
      'camera': 'Câmera',
      'map': 'Mapa',
      'compass': 'Bússola',
      'coffee': 'Café',
      'gift': 'Presente',
      'cloud': 'Nuvem',
      'database': 'Banco de dados',
      'folder': 'Pasta',
      'mail': 'Envelope',
      'phone': 'Telefone',
      'user': 'Pessoa',
      'users': 'Pessoas',
      'server': 'Servidor',
      'terminal': 'Terminal',
      'code': 'Código',
      'other': 'Ícone',
    });
    return '$_temp0';
  }

  @override
  String get sliceCopies => 'Cópias da bandeja';

  @override
  String get sliceCopiesHint =>
      'O fatiador as organiza em uma única mesa. Falha se não couberem.';

  @override
  String get sliceObjectCopiesLocked =>
      'O fatiador posiciona as cópias, então o movimento manual é ignorado.';

  @override
  String get airPurifier => 'Purificador de ar';

  @override
  String get airPurifierFan => 'Ventilador';

  @override
  String airPurifierFanRpm(String rpm) {
    return '$rpm rpm';
  }

  @override
  String get airPurifierFilterUsed => 'Filtro usado';

  @override
  String get airPurifierModeMax => 'Máx.';

  @override
  String get airPurifierModeStandard => 'Padrão';

  @override
  String get airPurifierModeSilent => 'Silencioso';

  @override
  String get airPurifierModeOff => 'Desligado';

  @override
  String get spoolbuddyTitle => 'SpoolBuddy';

  @override
  String get serverSettingsSpoolbuddySubtitle =>
      'Peso a partir do qual lê as etiquetas';

  @override
  String get scanStartWeight => 'Ler a partir de';

  @override
  String get scanStartWeightDesc =>
      'O que for mais leve é ignorado, p. ex. uma tampa.';

  @override
  String get scanStartWeightFailed => 'Não foi possível salvar o peso';

  @override
  String get scanStartWeightLess => 'Menos peso';

  @override
  String get scanStartWeightMore => 'Mais peso';

  @override
  String get spoolbuddyNone => 'Nenhum SpoolBuddy com esta configuração';

  @override
  String get liveviewChamber => 'Câmara';

  @override
  String liveviewNow(String camera) {
    return 'Ao vivo: $camera';
  }

  @override
  String liveviewSwitching(String camera) {
    return 'Mudando para: $camera…';
  }

  @override
  String liveviewSwitched(String camera) {
    return 'Ao vivo: $camera. O Bambu Studio e o Handy também mudaram.';
  }

  @override
  String get liveviewNotConfirmed =>
      'A impressora não confirmou a mudança. Pode estar ocupada.';

  @override
  String liveviewChangedElsewhere(String camera) {
    return 'A imagem ao vivo foi mudada em outro lugar: $camera';
  }

  @override
  String get editPrinterDetectionCamera => 'Câmera de detecção de falhas';

  @override
  String get editPrinterDetectionCameraHelp =>
      'A detecção funciona enquanto esta câmera está ao vivo.';

  @override
  String get editPrinterDetectionAtStart => 'Ligá-la durante as impressões';

  @override
  String get editPrinterDetectionAtStartHelp =>
      'O Bambu Studio e o Handy também mudam.';

  @override
  String get aiDetectionPaused => 'Detecção em pausa';

  @override
  String aiDetectionPausedWhy(String wanted, String live) {
    return 'A detecção de falhas usa a câmera “$wanted”, mas ao vivo está “$live”.';
  }

  @override
  String aiDetectionSwitchBack(String camera) {
    return 'Mudar para: $camera';
  }

  @override
  String aiDetectionReadLive(String camera) {
    return 'Detectar com: $camera';
  }

  @override
  String get aiDetectionReadLiveHelp => 'A visualização ao vivo não muda.';

  @override
  String get plateCheckTitle => 'Verificação da placa';

  @override
  String get plateCheckSwitch => 'Verificar antes de imprimir';

  @override
  String get plateCheckSwitchHint =>
      'Se houver algo na placa, o servidor pausa a impressão.';

  @override
  String get plateCheckEmpty => 'A placa parece vazia';

  @override
  String get plateCheckNotEmpty => 'Há algo na placa';

  @override
  String plateCheckDifference(String difference) {
    return 'Diferença: $difference';
  }

  @override
  String plateCheckConfidence(String confidence) {
    return 'Certeza: $confidence';
  }

  @override
  String get plateCheckNow => 'Verificar agora';

  @override
  String get plateCheckRunning => 'Verificando a placa';

  @override
  String get plateCheckEditArea => 'Alterar área';

  @override
  String plateCheckPhotos(int count, int max) {
    return 'Fotos da placa vazia ($count de $max)';
  }

  @override
  String get plateCheckUnnamed => 'Sem nome';

  @override
  String get plateCheckAddPhoto => 'Adicionar foto';

  @override
  String get plateCheckFirstTitle => 'Tire uma foto da placa vazia';

  @override
  String get plateCheckFirstBody =>
      'Retire tudo de cima dela. O servidor compara a placa com esta foto antes de cada impressão.';

  @override
  String plateCheckNoPhotoFrom(String camera) {
    return 'Ainda não há nenhuma foto desta câmera: $camera';
  }

  @override
  String get plateCheckTakePhoto => 'Tirar foto';

  @override
  String get plateCheckPhotoSaved => 'Foto salva';

  @override
  String get plateCheckPhotoFailed => 'Não foi possível salvar a foto';

  @override
  String get plateCheckDeleteTitle => 'Excluir esta foto?';

  @override
  String get plateCheckDeleteBody =>
      'O servidor não vai mais comparar a placa com ela.';

  @override
  String get plateCheckArea => 'Área da placa';

  @override
  String get plateCheckAreaHint =>
      'Arraste a moldura ou os cantos para cobrir apenas a placa.';

  @override
  String plateCheckAreaLeft(int percent) {
    return 'A partir da esquerda: $percent%';
  }

  @override
  String plateCheckAreaTop(int percent) {
    return 'A partir de cima: $percent%';
  }

  @override
  String plateCheckAreaWidth(int percent) {
    return 'Largura: $percent%';
  }

  @override
  String plateCheckAreaHeight(int percent) {
    return 'Altura: $percent%';
  }

  @override
  String get plateCheckNotRun => 'Não foi possível verificar a placa';

  @override
  String plateCheckFailedBody(String printer, String reason) {
    return '$printer continua imprimindo. Motivo: $reason';
  }

  @override
  String get plateCheckNoFrame => 'a câmera não enviou imagem';

  @override
  String get plateCheckBadFrame => 'não foi possível ler a imagem da câmera';

  @override
  String get plateCheckAnalysisFailed => 'não foi possível analisar a imagem';

  @override
  String get plateCheckNoAnalysis =>
      'o servidor não tem a análise de imagem instalada';

  @override
  String get plateCheckNoPhoto => 'não há foto da placa vazia';

  @override
  String get plateCheckNoCameraPhoto => 'ainda não há foto da câmera ao vivo';

  @override
  String get plateCheckError => 'um erro inesperado';

  @override
  String get plateCheckListChanged =>
      'A lista de fotos acabou de ser atualizada. Tente novamente.';

  @override
  String widgetUntil(String time) {
    return 'até $time';
  }

  @override
  String widgetStale(String hours) {
    return 'Dados de $hours h atrás';
  }

  @override
  String widgetLastState(String state) {
    return 'Último estado: $state. Toque para atualizar.';
  }

  @override
  String get widgetSettingsTitle => 'Widget';

  @override
  String get widgetSettingsAuto => 'A que estiver imprimindo';

  @override
  String get widgetSettingsPrinter => 'Impressora';

  @override
  String get widgetSettingsSave => 'Salvar';

  @override
  String get inventoryGroupSpools => 'Agrupar bobinas idênticas';

  @override
  String get inventoryStockByColour => 'Estoque por cor';
}
