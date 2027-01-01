// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get printersTitle => 'Imprimantes';

  @override
  String get changeServer => 'Changer de serveur';

  @override
  String get sessionExpired => 'Session expirée — reconnectez-vous';

  @override
  String get signInRequiredTitle => 'Se reconnecter';

  @override
  String get signInRequiredBody =>
      'Le serveur a rejeté votre mot de passe enregistré, l\'application a donc cessé de réessayer — des tentatives répétées risquent de bloquer votre compte. Reconnectez-vous et utilisez un nouveau mot de passe s\'il a été modifié.';

  @override
  String get signInRequiredAction => 'Se connecter';

  @override
  String get signInRequiredTwoFactorBody =>
      'Votre compte requiert désormais un deuxième facteur d\'authentification et l\'application ne peut pas le fournir en arrière-plan — elle a donc cessé de se connecter automatiquement. Reconnectez-vous et saisissez le code.';

  @override
  String get signInRequiredMissingBody =>
      'Une mise à jour de sécurité ou une sauvegarde restaurée a invalidé la clé qui chiffrait votre connexion enregistrée. Rien d\'autre n\'a été perdu.';

  @override
  String get serverUnreachableStale =>
      'Serveur inaccessible — les données peuvent être obsolètes';

  @override
  String get wsReconnecting =>
      'Aucune connexion en direct — actualisation toutes les 5 s';

  @override
  String get connLive => 'En direct';

  @override
  String get connLiveTooltip => 'Mises à jour en temps réel via WebSocket';

  @override
  String get connPolling => 'Interrogation';

  @override
  String get connPollingTooltip =>
      'Aucune connexion en direct — actualisation toutes les 5 s (REST)';

  @override
  String get connectFailed => 'Impossible de se connecter au serveur';

  @override
  String get filePickerFailed =>
      'Impossible d\'ouvrir le sélecteur de fichiers';

  @override
  String get retry => 'Réessayer';

  @override
  String get back => 'Retour';

  @override
  String get searchPrinters => 'Rechercher des imprimantes…';

  @override
  String get noPrinters => 'Aucune imprimante — ajoutez-en sur le serveur';

  @override
  String noSearchResults(String query) {
    return 'Aucun résultat pour « $query »';
  }

  @override
  String get noPrintersMatchFilters =>
      'Aucune imprimante ne correspond aux filtres actuels';

  @override
  String get dashboardFilters => 'Filtres et tri';

  @override
  String get filterStatus => 'Statut';

  @override
  String get filtersClear => 'Effacer';

  @override
  String get hideOffline => 'Masquer les imprimantes hors ligne';

  @override
  String get statusAll => 'Toutes';

  @override
  String get statusPrinting => 'En impression';

  @override
  String get statusIdle => 'Inactive';

  @override
  String get statusPaused => 'En pause';

  @override
  String get statusFinished => 'Terminée';

  @override
  String get statusErrorFilter => 'Erreur';

  @override
  String get statusOfflineFilter => 'Hors ligne';

  @override
  String get addPrinterTitle => 'Ajouter une imprimante';

  @override
  String get addPrinterName => 'Nom';

  @override
  String get addPrinterIp => 'Adresse IP';

  @override
  String get addPrinterSerial => 'Numéro de série';

  @override
  String get addPrinterAccessCode => 'Code d\'accès';

  @override
  String get addPrinterRevealAccessCode => 'Afficher le code d\'accès';

  @override
  String get addPrinterHideAccessCode => 'Masquer le code d\'accès';

  @override
  String get addPrinterModel => 'Modèle';

  @override
  String get addPrinterModelOptional => 'Facultatif';

  @override
  String get addPrinterModelNone => 'Non défini';

  @override
  String get addPrinterLocation => 'Emplacement';

  @override
  String get addPrinterLocationOptional => 'Facultatif';

  @override
  String get printerLocationsManage => 'Gérer les emplacements';

  @override
  String get addPrinterSubmit => 'Ajouter l\'imprimante';

  @override
  String get addPrinterConnectionNote =>
      'Le serveur vérifie la connexion avant d\'enregistrer. Une adresse IP ou un code d\'accès incorrect sera donc signalé et rien ne sera créé.';

  @override
  String get addPrinterRequiredField => 'Obligatoire';

  @override
  String get addPrinterSuccess => 'Imprimante ajoutée';

  @override
  String get addPrinterErrConnection =>
      'Impossible de se connecter à l\'imprimante. Vérifiez l\'adresse IP, le numéro de série et le code d\'accès, et assurez-vous que le mode LAN uniquement est activé.';

  @override
  String get addPrinterErrDuplicate =>
      'Une imprimante avec ce numéro de série existe déjà';

  @override
  String get addPrinterErrForbidden =>
      'Vous n\'avez pas l\'autorisation d\'ajouter des imprimantes';

  @override
  String get addPrinterErrGeneric =>
      'Impossible d\'ajouter l\'imprimante. Réessayez.';

  @override
  String get addPrinterAutoArchive =>
      'Archiver automatiquement les impressions terminées';

  @override
  String get editPrinterTitle => 'Modifier l\'imprimante';

  @override
  String get editPrinterSubmit => 'Enregistrer les modifications';

  @override
  String get editPrinterSaved => 'Imprimante enregistrée';

  @override
  String get editPrinterSerialLocked =>
      'Le numéro de série ne peut pas être modifié';

  @override
  String get editPrinterAccessCodeKeep => 'Laissez vide pour garder l\'actuel';

  @override
  String get editPrinterMaintenance => 'Mode maintenance';

  @override
  String get editPrinterMaintenanceHelp =>
      'Connexion, file d\'attente et notifications de cette imprimante en pause.';

  @override
  String editPrinterWearCost(String currency) {
    return 'Coût d\'usure par heure d\'impression ($currency)';
  }

  @override
  String get editPrinterWearCostHelp =>
      'S\'ajoute uniquement aux nouvelles impressions. Laissez vide pour le désactiver.';

  @override
  String get editPrinterWearCostInvalid =>
      'Saisissez un nombre entre 0 et 100000';

  @override
  String get editPrinterPreflightWarning =>
      'Certaines vérifications de connexion ont échoué. Cette imprimante pourrait apparaître hors ligne. Examinez les vérifications ci-dessous, corrigez ce que vous pouvez ou enregistrez quand même.';

  @override
  String get editPrinterSaveAnyway => 'Enregistrer quand même';

  @override
  String get addPrinterScanTitle => 'Rechercher des imprimantes sur le réseau';

  @override
  String get addPrinterSubnet => 'Sous-réseau à analyser';

  @override
  String get addPrinterScanButton =>
      'Analyser le sous-réseau pour trouver des imprimantes';

  @override
  String get addPrinterDiscoverNetwork =>
      'Détecter les imprimantes sur le réseau';

  @override
  String addPrinterScanning(int scanned, int total) {
    return 'Analyse en cours… $scanned/$total';
  }

  @override
  String get addPrinterScanningPlain => 'Analyse en cours…';

  @override
  String get addPrinterScanNoResults => 'Aucune imprimante trouvée';

  @override
  String get addPrinterScanError => 'Échec de l\'analyse. Réessayez.';

  @override
  String get addPrinterSubnetCustomOption => 'Sous-réseau personnalisé…';

  @override
  String get addPrinterSubnetCustomLabel => 'Sous-réseau personnalisé (CIDR)';

  @override
  String get addPrinterSubnetDockerNote =>
      'Docker détecté. Saisissez le sous-réseau de votre imprimante en notation CIDR. Nécessite network_mode: host dans le fichier docker-compose.yml.';

  @override
  String get addPrinterSubnetCustomNote =>
      'Utilisez un sous-réseau personnalisé si votre imprimante se trouve sur un réseau différent de celui du serveur. Les ports FTP (990) et MQTT (8883) doivent être accessibles à travers le routage.';

  @override
  String get addPrinterDiagnostic => 'Exécuter le diagnostic';

  @override
  String get addPrinterDiagnosticRunning => 'Diagnostic en cours…';

  @override
  String get addPrinterDiagnosticError => 'Échec du diagnostic. Réessayez.';

  @override
  String get diagOverallOk => 'Tous les contrôles ont réussi';

  @override
  String get diagOverallWarnings => 'Terminé avec des avertissements';

  @override
  String get diagOverallProblems => 'Problèmes détectés';

  @override
  String get diagCheckPortMqtt => 'Port MQTT (8883)';

  @override
  String get diagCheckPortFtps => 'Port FTPS (990)';

  @override
  String get diagCheckPortRtsps => 'Port caméra (322)';

  @override
  String get diagCheckNetworkMode => 'Mode réseau';

  @override
  String get diagCheckSubnet => 'Accessibilité du sous-réseau';

  @override
  String get diagCheckMqttAuth => 'Identifiants MQTT';

  @override
  String get diagCheckDeveloperMode => 'Mode développeur / LAN';

  @override
  String get changeServerQuestion => 'Changer de serveur ?';

  @override
  String get changeServerWarning =>
      'Le profil et les identifiants enregistrés seront supprimés.';

  @override
  String get cancel => 'Annuler';

  @override
  String get clear => 'Effacer';

  @override
  String get change => 'Modifier';

  @override
  String get noActivePrints => 'Aucune impression en cours';

  @override
  String printingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impressions en cours',
      one: '$count impression en cours',
    );
    return '$_temp0';
  }

  @override
  String get nextAvailableLabel => 'Prochaine disponible : ';

  @override
  String get tempNozzle => 'Buse';

  @override
  String get tempBed => 'Plateau';

  @override
  String get tempChamber => 'Chambre';

  @override
  String tempNozzleNumbered(String n) {
    return 'Buse $n';
  }

  @override
  String get ctrlFanPart => 'Ventilateur de pièce';

  @override
  String get ctrlFanAux => 'Ventilateur auxiliaire';

  @override
  String get ctrlFanAux2 => 'Ventilateur auxiliaire gauche';

  @override
  String get ctrlFanChamber => 'Ventilateur de chambre';

  @override
  String get ctrlFanExhaust => 'Ventilateur d\'extraction';

  @override
  String get ctrlFanPartShort => 'Pièce';

  @override
  String get ctrlFanAuxShort => 'Aux';

  @override
  String get ctrlFanAux2Short => 'Aux G';

  @override
  String get ctrlFanChamberShort => 'Chambre';

  @override
  String get ctrlFanExhaustShort => 'Extraction';

  @override
  String get ctrlFanPartLabel => 'Refroidissement pièce';

  @override
  String get ctrlFanAuxLabel => 'Auxiliaire';

  @override
  String get ctrlFanAux2Label => 'Auxiliaire gauche';

  @override
  String get ctrlFanChamberLabel => 'Chambre';

  @override
  String get ctrlFanExhaustLabel => 'Extraction';

  @override
  String get ctrlSpeed => 'Vitesse';

  @override
  String get ctrlLight => 'Éclairage de la chambre';

  @override
  String get ctrlAirduct => 'Conduit d\'air';

  @override
  String get ctrlAirductCooling => 'Refroidissement';

  @override
  String get ctrlAirductHeating => 'Chauffage';

  @override
  String get ctrlAirductPrintTitle =>
      'Basculer la chambre pendant une impression ?';

  @override
  String get ctrlAirductPrintBody =>
      'Passer du chauffage au refroidissement en cours d\'impression modifie la température d\'impression et peut ruiner la pièce.';

  @override
  String get ctrlOff => 'Arrêt';

  @override
  String get ctrlSet => 'Définir';

  @override
  String get ctrlActivate => 'Activer';

  @override
  String get ctrlNozzleActive => 'Active';

  @override
  String get amsDryer => 'Séchoir';

  @override
  String get ctrlDry => 'Séchage';

  @override
  String get ctrlDrying => 'Séchage en cours';

  @override
  String get ctrlDryNotRunning => 'À l\'arrêt';

  @override
  String get ctrlDryNotRunningHint =>
      'L\'imprimante garde une minuterie de séchage, mais elle ne décompte pas et l\'AMS ne signale aucun séchage. Le cycle n\'a jamais démarré ou a été mis en pause, par exemple par la limite de puissance ou l\'impression en cours.';

  @override
  String get ctrlDryStart => 'Démarrer';

  @override
  String get ctrlDryFilament => 'Filament';

  @override
  String get ctrlDryTemp => 'Température';

  @override
  String get ctrlDryDuration => 'Durée';

  @override
  String ctrlDryHours(int h) {
    return '$h h';
  }

  @override
  String get ctrlDryAutoIdle =>
      'Séchage automatique en cas d\'humidité élevée.';

  @override
  String get ctrlDryAutoQueue =>
      'Séchage automatique entre les impressions en file d\'attente.';

  @override
  String get ctrlDryAutoWhilePrinting => 'Pendant les impressions également.';

  @override
  String get ctrlDryStartWhen => 'Heure de début';

  @override
  String get ctrlDryStartNow => 'Maintenant';

  @override
  String get ctrlDryStartAfter => 'Plus tard';

  @override
  String get ctrlDryStartAt => 'À une heure précise';

  @override
  String get ctrlDryPickTime => 'Choisir une heure';

  @override
  String get ctrlDrySchedule => 'Programmer';

  @override
  String get ctrlDryScheduled => 'Séchage programmé';

  @override
  String get ctrlDryScheduleTimePast => 'Choisissez une heure dans le futur';

  @override
  String ctrlDryScheduledFor(String time) {
    return 'Séchage à $time';
  }

  @override
  String get ctrlDryScheduledAsap =>
      'Séchage programmé, en attente de l\'imprimante';

  @override
  String get ctrlDryScheduleCancel => 'Annuler le séchage programmé';

  @override
  String get ctrlDryScheduleDismiss => 'Ignorer';

  @override
  String ctrlDryScheduleFailed(String reason) {
    return 'Échec du séchage programmé : $reason';
  }

  @override
  String get ctrlDryScheduleFailedUnknown => 'erreur inconnue';

  @override
  String get ctrlDryWaitPower => 'Branchez l\'adaptateur secteur de l\'AMS';

  @override
  String get ctrlDryWaitRetract =>
      'Rétractez le filament à la sortie de l\'AMS';

  @override
  String get ctrlDryWaitBlocked =>
      'L\'AMS ne peut pas lancer le séchage pour le moment';

  @override
  String get ctrlDryWaitAmsNotFound => 'En attente de la détection de l\'AMS';

  @override
  String get ctrlDryWaitOffline =>
      'En attente de la connexion de l\'imprimante';

  @override
  String get ctrlDryWaitBusy => 'En attente que l\'imprimante soit disponible';

  @override
  String get ctrlDryWaitAlreadyDrying =>
      'En attente de la fin du cycle en cours';

  @override
  String get ctrlDryWaitInterrupted =>
      'Interrompu, redémarrera lorsque l\'imprimante sera disponible';

  @override
  String get ctrlMove => 'Déplacer';

  @override
  String get ctrlMoveHome => 'Retour à l\'origine';

  @override
  String get ctrlMoveHomeStarted => 'Retour à l\'origine démarré';

  @override
  String get ctrlMoveStep => 'Pas';

  @override
  String get ctrlMoveZ => 'Z';

  @override
  String get ctrlMoveZUp => 'Haut';

  @override
  String get ctrlMoveZDown => 'Bas';

  @override
  String get ctrlMoveZUnknownDirection =>
      'Le sens de l\'axe Z de cette imprimante dépend de la version du serveur, qui n\'a pas pu être confirmée : les mouvements en Z sont donc désactivés ici. Si le serveur était injoignable, rouvrez ce panneau ; sinon, mettez-le à jour.';

  @override
  String get ctrlMoveZNoModel =>
      'Aucun modèle n\'est défini pour cette imprimante dans Bambuddy : l\'application ne sait donc pas si l\'axe Z déplace le plateau ou la tête, et les mouvements en Z sont désactivés ici. Définissez le modèle de l\'imprimante dans Bambuddy pour les utiliser.';

  @override
  String get ctrlMoveExtrude => 'Extruder';

  @override
  String get ctrlMoveRetract => 'Rétracter';

  @override
  String get ctrlMoveLength => 'Longueur';

  @override
  String ctrlMoveMm(int d) {
    return '$d mm';
  }

  @override
  String ctrlMoveAxisPlus(String axis) {
    return 'Déplacer $axis, sens positif';
  }

  @override
  String ctrlMoveAxisMinus(String axis) {
    return 'Déplacer $axis, sens négatif';
  }

  @override
  String get ctrlPause => 'Pause';

  @override
  String get ctrlResume => 'Reprendre';

  @override
  String get ctrlStop => 'Arrêter';

  @override
  String get ctrlStopConfirmTitle => 'Arrêter l\'impression ?';

  @override
  String get ctrlStopConfirmBody =>
      'Cela annule l\'impression en cours. Elle ne pourra pas être reprise.';

  @override
  String get ctrlForbidden =>
      'Aucune autorisation pour contrôler cette imprimante';

  @override
  String get ctrlFailed => 'Impossible d\'envoyer la commande';

  @override
  String get skipObjectsTitle => 'Ignorer des objets';

  @override
  String get skipObjectsSkip => 'Ignorer';

  @override
  String get skipObjectsSkippedTag => 'Ignoré';

  @override
  String skipObjectsSkippedToast(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count objets ignorés',
      one: '« $names » ignoré',
    );
    return '$_temp0';
  }

  @override
  String skipObjectsConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ignorer $count objets ?',
      one: 'Ignorer cet objet ?',
    );
    return '$_temp0';
  }

  @override
  String skipObjectsConfirmBody(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '« $names » seront ignorés pour le reste de cette impression. Cette action est irréversible.',
      one:
          '« $names » sera ignoré pour le reste de cette impression. Cette action est irréversible.',
    );
    return '$_temp0';
  }

  @override
  String skipObjectsSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sélectionnés',
      one: '$count sélectionné',
    );
    return '$_temp0';
  }

  @override
  String get skipObjectsSelectHint =>
      'Appuyez sur un objet ci-dessus ou ci-dessous pour le sélectionner';

  @override
  String get skipObjectsMatchInfo =>
      'Faites correspondre les identifiants avec l\'écran de l\'imprimante';

  @override
  String get skipObjectsMatchHint =>
      'L\'écran de l\'imprimante affiche les identifiants des objets sur le plateau d\'impression';

  @override
  String skipObjectsCounter(int skipped, int total) {
    return '$skipped/$total ignorés';
  }

  @override
  String skipObjectsActiveCount(int count) {
    return '$count actifs';
  }

  @override
  String skipObjectsWaitForLayer(int layer) {
    return 'Ignorer des objets est possible à partir de la couche 2 (couche actuelle : $layer)';
  }

  @override
  String get skipObjectsEmpty => 'Aucun objet imprimable';

  @override
  String get skipObjectsEmptyHint =>
      'Les objets se chargent au lancement d\'une impression. Rechargez si une impression est en cours.';

  @override
  String get skipObjectsReload => 'Recharger';

  @override
  String get skipObjectsLoadFailed =>
      'Impossible de charger les objets imprimables.';

  @override
  String get speedSilent => 'Silencieux';

  @override
  String get speedStandard => 'Standard';

  @override
  String get speedSport => 'Sport';

  @override
  String get speedLudicrous => 'Insensé';

  @override
  String get smartPlugOn => 'Allumée';

  @override
  String get smartPlugOff => 'Éteinte';

  @override
  String get smartPlugUnreachable => 'Inaccessible';

  @override
  String get smartPlugMonitorOnly => 'Surveillance uniquement';

  @override
  String get smartPlugCantPowerOff =>
      'Impossible de couper l\'alimentation pendant que l\'imprimante imprime';

  @override
  String get smartPlugOffConfirmTitle => 'Couper l\'alimentation ?';

  @override
  String get smartPlugOffConfirmBody =>
      'L\'imprimante perdra immédiatement son alimentation.';

  @override
  String get smartPlugTurnOff => 'Éteindre';

  @override
  String get smartPlugOnConfirmTitle => 'Mettre sous tension ?';

  @override
  String get smartPlugOnConfirmBody => 'L\'imprimante sera mise sous tension.';

  @override
  String get smartPlugTurnOn => 'Allumer';

  @override
  String powerWatts(int watts) {
    return '$watts W';
  }

  @override
  String get totalPowerTooltip => 'Consommation totale de toutes les prises';

  @override
  String get powerBreakdownTitle => 'Consommation électrique';

  @override
  String get powerUnassignedPlugs => 'Non attribuées à une imprimante';

  @override
  String get plugStateOn => 'Allumé';

  @override
  String get plugStateOff => 'Éteint';

  @override
  String get queueEmpty => 'La file d\'attente est vide';

  @override
  String get queueAmsFromSlicer => 'AMS depuis le slicer';

  @override
  String queueColorSubstitution(int slot, String got, String wanted) {
    return 'L\'emplacement $slot a imprimé en $got, le fichier demande $wanted';
  }

  @override
  String queueColorSubstitutionSlots(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count emplacements',
      one: '$count emplacement',
    );
    return '$_temp0';
  }

  @override
  String get queueColorSubstitutionTitle => 'Imprimé dans une autre couleur';

  @override
  String get queueColorSubstitutionWhy =>
      'Aucune bobine de la couleur du fichier n\'était chargée, ou l\'emplacement a été choisi à la main.';

  @override
  String queueColorSubstitutionSlot(int slot) {
    return 'Emplacement $slot';
  }

  @override
  String get queueColorSubstitutionPrinted => 'Imprimé en';

  @override
  String get queueColorSubstitutionWanted => 'Le fichier demande';

  @override
  String queueAnyOfModels(String models) {
    return 'Au choix parmi : $models';
  }

  @override
  String get queueDeleteTitle => 'Retirer de la file d\'attente ?';

  @override
  String get queueDeleteBody =>
      'Cela retire l\'élément de la file d\'attente d\'impression.';

  @override
  String get queueDeleteConfirm => 'Retirer';

  @override
  String get queueStart => 'Démarrer maintenant';

  @override
  String get queueStartNext => 'Lancer le suivant';

  @override
  String get queueCancel => 'Annuler';

  @override
  String get queueStop => 'Arrêter l\'impression';

  @override
  String get queueStopTitle => 'Arrêter cette impression ?';

  @override
  String get queueStopBody =>
      'L\'imprimante arrête d\'imprimer et l\'élément quitte la file d\'attente. Ce qui a été imprimé jusqu\'à présent ne peut pas être repris.';

  @override
  String get queueStopConfirm => 'Arrêter l\'impression';

  @override
  String get queueRemove => 'Retirer de la file d\'attente';

  @override
  String get queueRemoveStoppedTitle => 'Retirer de la file d\'attente ?';

  @override
  String get queueRemoveStoppedBody =>
      'L\'imprimante n\'affiche pas cette impression comme étant en cours. La retirer efface l\'élément de la file d\'attente.';

  @override
  String get queueStopped => 'Impression arrêtée';

  @override
  String get queueRemoved => 'Retiré de la file d\'attente';

  @override
  String get queueRemovalStatusChanged =>
      'Cet élément n\'est plus dans l\'état affiché. Actualisez la file d\'attente et réessayez.';

  @override
  String queueResumeBanner(String printer, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tâches ignorées',
      one: '1 tâche ignorée',
    );
    return '$printer : $_temp0 après un échec d\'impression';
  }

  @override
  String queueResumeModelBanner(String model, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tâches attendent',
      one: '1 tâche attend',
    );
    return 'N\'importe quelle $model : $_temp0 après une impression échouée';
  }

  @override
  String queueResumeModelConfirmBody(String model) {
    return 'Les tâches en attente démarreront sur la prochaine imprimante $model libre. Les imprimantes sont-elles prêtes ?';
  }

  @override
  String get queueResumeButton => 'Reprendre';

  @override
  String get queueResumeConfirmTitle => 'Reprendre la file après un échec ?';

  @override
  String queueResumeConfirmBody(int count, String printer) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tâches ignorées reviennent',
      one: '1 tâche ignorée revient',
    );
    return '$_temp0 dans la file de $printer. L\'imprimante est-elle prête ?';
  }

  @override
  String queueResumed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tâches de retour dans la file',
      one: '1 tâche de retour dans la file',
      zero: 'File d\'attente reprise',
    );
    return '$_temp0';
  }

  @override
  String queueSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sélectionnés',
      one: '1 sélectionné',
    );
    return '$_temp0';
  }

  @override
  String get queueSelectAll => 'Sélectionner toutes les tâches en attente';

  @override
  String get queueBulkEdit => 'Modifier la sélection';

  @override
  String queueBulkTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Modifier $count éléments',
      one: 'Modifier 1 élément',
    );
    return '$_temp0';
  }

  @override
  String get queueBulkIntro =>
      'Seul ce que vous choisissez change. Touchez à nouveau un choix pour l\'annuler.';

  @override
  String get queueBulkNoChange => 'Aucun changement';

  @override
  String get queueBulkUnassigned => 'Aucune imprimante (non assigné)';

  @override
  String get queueBulkQueueOptions => 'Options de la file';

  @override
  String get queueBulkApply => 'Appliquer les changements';

  @override
  String get queueOptUseAms => 'Utiliser l\'AMS';

  @override
  String queueBulkUpdated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments modifiés',
      one: '1 élément modifié',
    );
    return '$_temp0';
  }

  @override
  String get queueBulkNothingUpdated => 'Rien n\'a changé';

  @override
  String queueBulkSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ignorés',
      one: '1 ignoré',
    );
    return '$_temp0';
  }

  @override
  String get queueNoFreePrinters =>
      'Aucune imprimante disponible pour le moment';

  @override
  String get queuePrintStarted => 'Impression démarrée';

  @override
  String get queueStatusPending => 'En attente';

  @override
  String get queueStatusScheduled => 'Programmé';

  @override
  String get queueStatusPrinting => 'En cours d\'impression';

  @override
  String get queueStatusPaused => 'En pause';

  @override
  String get archiveSearchHint => 'Rechercher dans les archives';

  @override
  String get archiveEmpty => 'Aucune impression archivée';

  @override
  String get archiveNoMatches =>
      'Aucune impression ne correspond à vos filtres';

  @override
  String get archiveFilters => 'Filtres';

  @override
  String get archiveFiltersClear => 'Effacer les filtres';

  @override
  String get archiveSortLabel => 'Trier par';

  @override
  String get archiveSortDateDesc => 'Plus récentes d\'abord';

  @override
  String get archiveSortDateAsc => 'Plus anciennes d\'abord';

  @override
  String get archiveSortNameAsc => 'Nom A–Z';

  @override
  String get archiveSortNameDesc => 'Nom Z–A';

  @override
  String get archiveSortSizeDesc => 'Plus volumineuses d\'abord';

  @override
  String get archiveSortSizeAsc => 'Moins volumineuses d\'abord';

  @override
  String get archiveFilterFileType => 'Fichiers';

  @override
  String get archiveFileTypeAll => 'Tous les fichiers';

  @override
  String get archiveFileTypeGcode => 'Découpés';

  @override
  String get archiveFileTypeSource => 'Source';

  @override
  String get archiveFilterFlags => 'Afficher';

  @override
  String get archiveFilterFavorites => 'Favoris';

  @override
  String get archiveFilterHideFailed => 'Masquer les échecs';

  @override
  String get archiveFilterHideDuplicates => 'Masquer les doublons';

  @override
  String get archiveFilterPrinter => 'Imprimante';

  @override
  String get archiveFilterMaterial => 'Matériau';

  @override
  String get archiveFilterColors => 'Couleurs';

  @override
  String get archiveColorModeAny => 'Au moins une';

  @override
  String get archiveColorModeAll => 'Toutes';

  @override
  String get archiveFavorite => 'Ajouter aux favoris';

  @override
  String get archiveUnfavorite => 'Retirer des favoris';

  @override
  String get archiveFavoriteFailed => 'Impossible de mettre à jour le favori';

  @override
  String get archiveReprint => 'Réimprimer';

  @override
  String get archiveAddToQueue => 'Ajouter à la file d\'attente';

  @override
  String get archiveReprintNoQueue =>
      'Pas d\'autorisation pour la file d\'attente';

  @override
  String get archiveReprintNotAllowed =>
      'Pas d\'autorisation de réimprimer ceci';

  @override
  String get archiveTimelapse => 'Regarder le timelapse';

  @override
  String archivePhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Voir les photos ($count)',
      one: 'Voir la photo',
    );
    return '$_temp0';
  }

  @override
  String get archiveMediaAction => 'Enregistrements et photos';

  @override
  String get archiveMediaOnServer => 'Sur le serveur';

  @override
  String archiveMediaOnPrinter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sur l\'imprimante ($count)',
      zero: 'Sur l\'imprimante',
    );
    return '$_temp0';
  }

  @override
  String get archiveMediaSearching => 'Recherche sur l\'imprimante…';

  @override
  String get archiveMediaNothingOnPrinter => 'Rien sur l\'imprimante';

  @override
  String archiveMediaPhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: 'une photo',
    );
    return '$_temp0';
  }

  @override
  String get archiveMediaKindTimelapse => 'Timelapse';

  @override
  String get archiveMediaKindIpcam => 'Caméra';

  @override
  String archiveMediaDownloadSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers',
      one: 'un fichier',
      zero: 'la sélection',
    );
    return 'Télécharger $_temp0';
  }

  @override
  String get archiveMediaSaved => 'Vidéo enregistrée';

  @override
  String get archiveMediaNoFilePermission =>
      'Aucune autorisation pour les fichiers de l\'imprimante';

  @override
  String get archiveMediaPrinterMissing =>
      'L\'imprimante n\'est plus disponible';

  @override
  String get archiveMediaTimelapseUnavailable =>
      'Timelapses : aucune réponse de l\'imprimante';

  @override
  String get archiveMediaIpcamUnavailable =>
      'Caméra : aucune réponse de l\'imprimante';

  @override
  String archivePlate(int plate) {
    return 'Plateau $plate';
  }

  @override
  String archivePlateDetail(int plate) {
    return 'Plateau $plate d\'un fichier multi-plateaux';
  }

  @override
  String get archivePhotosTitle => 'Photos';

  @override
  String get archivePhotosEmpty => 'Aucune photo pour cette impression';

  @override
  String get archivePhotoFailed => 'Impossible de charger cette photo.';

  @override
  String get archiveFilamentUsed => 'Filament utilisé';

  @override
  String archiveFilamentGrams(String grams) {
    return '$grams g';
  }

  @override
  String archiveFilamentActual(String grams, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$grams consommés sur $count exécutions',
      one: '$grams consommés',
    );
    return '$_temp0';
  }

  @override
  String get archiveFilamentNoActual => 'Aucune utilisation enregistrée';

  @override
  String get archiveFilamentSaving => 'Enregistrement…';

  @override
  String get archiveFilamentNone => 'Non enregistré';

  @override
  String get archiveFilamentLabel => 'Poids (g)';

  @override
  String get archiveFilamentNotANumber =>
      'Entrez un nombre ou laissez vide pour effacer le poids.';

  @override
  String archiveFilamentOutOfRange(String max) {
    return 'Un poids compris entre 0 et $max g.';
  }

  @override
  String get archiveFilamentSaved => 'Poids du filament enregistré';

  @override
  String get archiveFilamentUnsupported =>
      'Ce serveur ne prend pas encore en charge la saisie manuelle du poids du filament. Mettez à jour le serveur.';

  @override
  String get archiveHasTimelapse => 'Avec timelapse';

  @override
  String archiveHasPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Avec $count photos',
      one: 'Avec une photo',
    );
    return '$_temp0';
  }

  @override
  String get timelapseTitle => 'Timelapse';

  @override
  String get timelapseError => 'Impossible de lire ce timelapse.';

  @override
  String timelapseHttpError(int status) {
    return 'Le serveur n\'a pas pu fournir ce timelapse ($status).';
  }

  @override
  String get timelapseStalled =>
      'Le serveur transmet la vidéo, mais le lecteur ne l\'a jamais démarrée.';

  @override
  String get timelapsePlay => 'Lire';

  @override
  String get timelapsePause => 'Pause';

  @override
  String get timelapseSave => 'Enregistrer dans la galerie';

  @override
  String get timelapseShare => 'Partager';

  @override
  String get timelapseSaved => 'Enregistré dans la galerie';

  @override
  String get timelapseSaveFailed => 'Impossible d\'enregistrer la vidéo';

  @override
  String get timelapseSaveDenied =>
      'Bambuddy a besoin de l\'autorisation d\'écriture dans la galerie sur cette version d\'Android.';

  @override
  String get timelapseEdit => 'Modifier';

  @override
  String get timelapseEditSave => 'Enregistrer';

  @override
  String get timelapseEditTitle => 'Modifier le timelapse';

  @override
  String get timelapseEditTrim => 'Raccourcir';

  @override
  String get timelapseEditSpeed => 'Vitesse';

  @override
  String timelapseEditOutput(String length) {
    return 'Résultat : $length';
  }

  @override
  String timelapseEditSource(String length, int width, int height) {
    return 'Original : $length en $width×$height';
  }

  @override
  String get timelapseEditSaveTitle => 'Écraser l\'enregistrement ?';

  @override
  String get timelapseEditSaveMessage =>
      'Le serveur encode à nouveau le timelapse et remplace l\'original. Aucune copie ne permettra de revenir en arrière.';

  @override
  String get timelapseEditProcessing =>
      'Le serveur encode à nouveau la vidéo. Sur une machine peu puissante, cela prend plusieurs minutes — quitter cet écran n\'interrompt pas le processus.';

  @override
  String get timelapseEdited => 'Timelapse mis à jour';

  @override
  String get gcodeViewerTitle => 'Aperçu du G-code';

  @override
  String get gcodeViewerOpen => 'Aperçu du G-code';

  @override
  String get gcodeViewerError => 'Impossible de charger l\'aperçu du G-code.';

  @override
  String get gcodeViewerLoading => 'Téléchargement du G-code…';

  @override
  String get gcodeViewerParsing => 'Lecture de la trajectoire d\'outil…';

  @override
  String get gcodeViewerTravels => 'Déplacements à vide';

  @override
  String get gcodeViewerColorByFilament => 'Filament';

  @override
  String get gcodeViewerColorByFeature => 'Type de ligne';

  @override
  String get gcodeViewerColorByHeight => 'Hauteur';

  @override
  String get gcodeViewerColorByWidth => 'Largeur';

  @override
  String get gcodeSingleLayer => 'couche unique';

  @override
  String gcodeViewerFilamentSlot(int n) {
    return 'Filament $n';
  }

  @override
  String get gcodeViewerEmpty =>
      'Ce fichier ne contient aucune trajectoire — il n\'a pas encore été découpé.';

  @override
  String gcodeViewerHttpError(int status) {
    return 'Le serveur n\'a pas pu fournir le G-code pour ce fichier ($status).';
  }

  @override
  String get gcodeFeatureWall => 'Parois';

  @override
  String get gcodeFeatureSparseInfill => 'Remplissage clairsemé';

  @override
  String get gcodeFeatureSolidInfill => 'Remplissage plein';

  @override
  String get gcodeFeatureSkirt => 'Jupe / bordure';

  @override
  String get gcodeFeatureSupport => 'Support';

  @override
  String get gcodeFeatureGapFill => 'Remplissage des espaces';

  @override
  String get gcodeFeatureBridge => 'Pont / surplomb';

  @override
  String get gcodeFeatureIroning => 'Repassage';

  @override
  String get gcodeFeaturePrimeTower => 'Tour d\'amorçage';

  @override
  String get archiveNo3mfTitle =>
      'Certaines impressions récentes ont été archivées sans miniature';

  @override
  String get archiveNo3mfBody =>
      'Le slicer n\'a pas laissé le fichier .gcode.3mf sur la carte de l\'imprimante, Bambuddy n\'a donc pas pu récupérer la miniature ni les métadonnées du slicer. En général, l\'option « Store sent files on external storage » est désactivée dans l\'onglet Device du slicer.';

  @override
  String get archiveNo3mfTitleInternal =>
      'Certaines impressions récentes sont restées sur le stockage interne de l\'imprimante';

  @override
  String get archiveNo3mfBodyInternal =>
      'Bambu Studio a placé le fichier découpé sur le stockage interne de l\'imprimante au lieu de la carte, il n\'y avait donc rien à lire via FTP. Sur les séries H2 et la P2S, le bouton Imprimer fait systématiquement cela — activer le paramètre du slicer ne change rien. Ces impressions sont tout de même archivées avec leur nom et leur durée, mais sans miniature ni métadonnées du slicer. Pour des archives complètes, lancez l\'impression depuis Bambuddy ou découpez dans OrcaSlicer — dans les deux cas avec une carte ou une clé USB dans l\'imprimante.';

  @override
  String get archiveNo3mfTitleNoStorage =>
      'Certaines impressions récentes n\'ont pas pu être archivées — aucun stockage dans l\'imprimante';

  @override
  String get archiveNo3mfBodyNoStorage =>
      'L\'imprimante n\'indique aucune carte ni clé USB dans son logement, le fichier découpé n\'avait donc nulle part où s\'enregistrer et Bambuddy n\'avait rien à lire. Insérez-en une et la prochaine impression sera intégralement archivée.';

  @override
  String get archiveNo3mfDocs => 'Voir l\'étape 4 de l\'installation';

  @override
  String get archiveNo3mfDocsWhy => 'Pourquoi cela se produit';

  @override
  String get archiveNo3mfDismiss => 'Ignorer cet avis';

  @override
  String get archiveNotSliceable =>
      'Cette impression ne dispose d\'aucun fichier source ni modèle, elle ne peut donc pas être redécoupée.';

  @override
  String get archiveDelete => 'Supprimer';

  @override
  String get archiveDeleteTitle => 'Supprimer l\'impression ?';

  @override
  String archiveDeleteBody(String name) {
    return 'Supprimer « $name » de l\'archive.';
  }

  @override
  String get archiveDeletePurgeStats => 'Supprimer aussi des statistiques';

  @override
  String get archiveDeletePurgeStatsHint =>
      'Sinon, l\'impression est conservée dans vos totaux statistiques.';

  @override
  String get archiveDeleted => 'Impression supprimée';

  @override
  String get archiveDeleteFailed => 'Impossible de supprimer l\'impression';

  @override
  String get archiveSelectAll => 'Tout sélectionner';

  @override
  String archiveSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sélectionnés',
      one: '1 sélectionné',
    );
    return '$_temp0';
  }

  @override
  String archiveDeleteSelectedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Supprimer $count impressions ?',
      one: 'Supprimer 1 impression ?',
    );
    return '$_temp0';
  }

  @override
  String get archiveDeleteSelectedBody =>
      'Supprimer les impressions sélectionnées de l\'archive.';

  @override
  String archiveDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impressions supprimées',
      one: '1 impression supprimée',
    );
    return '$_temp0';
  }

  @override
  String archiveDeleteSomeFailed(int ok, int failed) {
    return '$ok supprimées, $failed en échec';
  }

  @override
  String get archivePurgeOlder => 'Purger les anciennes impressions…';

  @override
  String get archivePurgeTitle => 'Purger les anciennes impressions';

  @override
  String get archivePurgeOlderThan => 'Plus anciennes que';

  @override
  String archivePurgeDaysOption(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days jours',
      one: '1 jour',
    );
    return '$_temp0';
  }

  @override
  String archivePurgePreview(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impressions · $size',
      one: '1 impression · $size',
    );
    return '$_temp0';
  }

  @override
  String get archivePurgeNothing => 'Aucune impression plus ancienne que cela.';

  @override
  String get archivePurgePreviewError => 'Impossible de charger l\'aperçu.';

  @override
  String archivePurgeResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impressions purgées',
      one: '1 impression purgée',
      zero: 'Aucune impression purgée',
    );
    return '$_temp0';
  }

  @override
  String get pickPrinterTitle => 'Choisir une imprimante';

  @override
  String get detailsShow => 'Détails';

  @override
  String get detailsHide => 'Masquer les détails';

  @override
  String get cameraTooltip => 'Caméra';

  @override
  String get cameraConnecting => 'Connexion à la caméra…';

  @override
  String get cameraError => 'Impossible de charger le flux de la caméra';

  @override
  String get cameraDemoUnavailable =>
      'Cette imprimante de démo est hors ligne, il n\'y a donc pas d\'image de caméra.';

  @override
  String get nozzleRack => 'Rack à buses';

  @override
  String get nozzleRackMounted => 'sur la tête d\'outil';

  @override
  String nozzleRackPosition(int position, String diameter) {
    return 'Position $position : $diameter mm';
  }

  @override
  String nozzleRackPositionEmpty(int position) {
    return 'Position $position : vide';
  }

  @override
  String get externalInputs => 'Entrées externes';

  @override
  String externalInputsEmpty(int count) {
    return 'Les $count entrées externes sont vides';
  }

  @override
  String get externalSpool => 'Bobine externe';

  @override
  String get traySlotEmpty => 'Vide';

  @override
  String get traySlotUnconfigured => 'Non configuré';

  @override
  String get amsSlotFilament => 'Filament';

  @override
  String get amsLoad => 'Charger';

  @override
  String get amsUnload => 'Décharger';

  @override
  String get amsRfidReread => 'Relire le tag RFID';

  @override
  String get amsLoadStarted => 'Chargement du filament…';

  @override
  String get amsUnloadStarted => 'Déchargement du filament…';

  @override
  String get amsRfidRereadStarted => 'Relecture du tag RFID…';

  @override
  String amsFeedTitle(String slot) {
    return 'Dans quelle buse charger $slot ?';
  }

  @override
  String get amsFeedPrompt =>
      'Le Filament Track Switch peut acheminer cet emplacement vers l\'une ou l\'autre buse, l\'imprimante ne peut donc pas déterminer où envoyer le filament.';

  @override
  String get amsFeedAlreadyLoaded => 'déjà chargé';

  @override
  String get amsSwitchNotReady =>
      'Le Filament Track Switch n\'est pas encore configuré. Assignez chaque AMS à une entrée sur l\'imprimante, puis réessayez.';

  @override
  String get amsUnloadSlotNotLoaded =>
      'Aucune buse n\'est alimentée depuis cet emplacement';

  @override
  String amsUnloadAms3h(int slot) {
    return 'Déchargement de l\'emplacement $slot. Quand l\'imprimante le demande, retirez le filament de l\'AMS 3H à la main.';
  }

  @override
  String amsLoadAms3hEmpty(int slot) {
    return 'L\'emplacement $slot n\'a pas de filament. Poussez-le dans l\'entrée jusqu\'à ce que l\'AMS 3H le saisisse, puis rechargez.';
  }

  @override
  String dryAms3hSlots(int a, int b) {
    return 'L\'AMS 3H ne sèche que les emplacements $a et $b';
  }

  @override
  String get amsActionsWhilePrinting => 'Indisponible pendant l\'impression';

  @override
  String get amsSlotConfigure => 'Configurer l\'emplacement';

  @override
  String get amsSlotConfigTitle => 'Configuration de l\'emplacement';

  @override
  String get amsSlotConfigSearch => 'Rechercher des préréglages';

  @override
  String get amsSlotConfigColour => 'Couleur';

  @override
  String get amsSlotConfigApply => 'Écrire sur l\'imprimante';

  @override
  String get amsSlotConfigStarted => 'Configuration de l\'emplacement…';

  @override
  String get amsSlotConfigNameNotSaved =>
      'Emplacement configuré, mais le nom du préréglage n\'a pas pu être enregistré';

  @override
  String get amsSlotConfigEmpty => 'Aucun préréglage de filament disponible';

  @override
  String get amsSlotConfigNoMatch =>
      'Aucun préréglage ne correspond à la recherche';

  @override
  String get amsSlotConfigCloudHint =>
      'Connectez-vous à Bambu Cloud pour choisir parmi vos propres préréglages.';

  @override
  String get amsSlotConfigCloudAction => 'Se connecter';

  @override
  String get amsSlotConfigTierLocal => 'Importés';

  @override
  String get amsSlotConfigTierCloud => 'Bambu Cloud';

  @override
  String get amsSlotConfigTierBuiltin => 'Intégrés';

  @override
  String amsSlotConfigOnlyPrinter(String model) {
    return 'Uniquement pour $model';
  }

  @override
  String amsSlotConfigOnlyPrinterHiding(String model, int hidden) {
    return 'Uniquement pour $model ($hidden masqués)';
  }

  @override
  String get amsSlotConfigModelUnknown =>
      'Modèle d\'imprimante inconnu — affichage de tous les préréglages';

  @override
  String get amsSlotConfigCurrent => 'Actuellement défini';

  @override
  String get amsSlotConfigKProfile => 'Profil K';

  @override
  String amsSlotConfigKProfileDefault(String value) {
    return 'Par défaut (K $value)';
  }

  @override
  String get amsSlotConfigKProfileOther => 'Autres profils';

  @override
  String get amsSlotConfigKProfileNone =>
      'Cette imprimante n\'a aucun profil K enregistré pour cette buse';

  @override
  String get amsSlotConfigKProfileUnavailable =>
      'Impossible de lire les profils K de l\'imprimante';

  @override
  String amsSlotConfigNozzleGuess(String diameter) {
    return 'L\'imprimante n\'a pas indiqué la taille de sa buse — $diameter mm supposé';
  }

  @override
  String amsSlotConfigKProfileValue(String value) {
    return 'K $value';
  }

  @override
  String get amsSlotConfigColourCatalogue => 'Couleurs du catalogue';

  @override
  String get amsSlotReset => 'Réinitialiser l\'emplacement';

  @override
  String get amsSlotResetConfirmTitle => 'Réinitialiser cet emplacement ?';

  @override
  String get amsSlotResetConfirmMessage =>
      'L\'imprimante oublie le filament configuré ici et bambuddy oublie de quel préréglage il s\'agissait.';

  @override
  String get amsSlotResetStarted => 'Réinitialisation de l\'emplacement…';

  @override
  String get extruderLeft => 'Extrudeur gauche';

  @override
  String get extruderRight => 'Extrudeur droit';

  @override
  String get extruderLeftShort => 'G';

  @override
  String get extruderRightShort => 'D';

  @override
  String amsHistoryTitle(String ams) {
    return 'Historique de $ams';
  }

  @override
  String get amsHistoryHumidity => 'Humidité';

  @override
  String get amsHistoryTemperature => 'Température';

  @override
  String get sensorHistoryCurrent => 'Actuel';

  @override
  String get sensorHistoryAverage => 'Moyenne';

  @override
  String get sensorHistoryMin => 'Min';

  @override
  String get sensorHistoryMax => 'Max';

  @override
  String get sensorHistoryRange6h => '6 h';

  @override
  String get sensorHistoryRange24h => '24 h';

  @override
  String get sensorHistoryRange48h => '48 h';

  @override
  String get sensorHistoryRange7d => '7 j';

  @override
  String get amsHistoryGood => 'Bonne';

  @override
  String get amsHistoryFair => 'Correcte';

  @override
  String get sensorHistoryEmpty => 'Aucune donnée pour cette période';

  @override
  String get sensorHistoryError => 'Impossible de charger l\'historique';

  @override
  String get amsHistoryRecordingInfo =>
      'Enregistré toutes les 5 minutes lorsque l\'imprimante est connectée';

  @override
  String get heaterHistoryTitle => 'Historique des températures';

  @override
  String get heaterHistoryReading => 'Mesure';

  @override
  String get heaterHistoryTarget => 'Cible';

  @override
  String get heaterHistoryRecordingInfo =>
      'Enregistré chaque minute lorsque l\'imprimante est connectée';

  @override
  String get doorOpen => 'Porte ouverte';

  @override
  String get doorClosed => 'Porte fermée';

  @override
  String get firmwareUpToDate => 'Firmware à jour';

  @override
  String firmwareUpdateAvailable(String version) {
    return 'Mise à jour du firmware disponible : $version';
  }

  @override
  String get statusUnavailable => 'état non disponible';

  @override
  String get statusOffline => 'HORS LIGNE';

  @override
  String get online => 'en ligne';

  @override
  String get offline => 'hors ligne';

  @override
  String get widgetNoPrinter => 'Aucune imprimante';

  @override
  String get widgetStatusPrinting => 'Impression';

  @override
  String get widgetStatusPaused => 'En pause';

  @override
  String get widgetStatusFinished => 'Terminée';

  @override
  String get widgetStatusIdle => 'Inactive';

  @override
  String get widgetStatusOffline => 'Hors ligne';

  @override
  String get widgetStatusError => 'Erreur';

  @override
  String get widgetMultiTitle => 'Imprimantes';

  @override
  String widgetMultiActive(int active, int total) {
    return '$active/$total actives';
  }

  @override
  String widgetMultiIdleCount(int count) {
    return '$count inactives';
  }

  @override
  String widgetMultiOfflineCount(int count) {
    return '$count hors ligne';
  }

  @override
  String remaining(String time) {
    return '$time restant';
  }

  @override
  String eta(String time) {
    return 'Fin $time';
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
  String get connectToServer => 'Se connecter au serveur';

  @override
  String get serverAddressLabel => 'Adresse du serveur bambuddy';

  @override
  String get serverAddressHint => 'ex. 192.168.1.10:8000';

  @override
  String get serverAddressHelper =>
      'Accès distant : utilisez HTTPS via un proxy inverse';

  @override
  String get testConnection => 'Tester la connexion';

  @override
  String get serverRequiresAuth => 'Le serveur requiert une authentification';

  @override
  String get authModeApiKey => 'Clé API (recommandée)';

  @override
  String get authModeLogin => 'Nom d\'utilisateur et mot de passe';

  @override
  String get apiKeyExplain =>
      'Une clé API n\'expire pas et dispose de permissions limitées — créez-en une sur le serveur : Paramètres → Clés API.';

  @override
  String get apiKeyLabel => 'Clé API';

  @override
  String get saveAndConnect => 'Enregistrer et connecter';

  @override
  String get loginExplain =>
      'Une session de connexion expire après 24 h. Cochez « Se souvenir de moi » pour que l\'application se reconnecte automatiquement.';

  @override
  String get usernameLabel => 'Nom d\'utilisateur ou e-mail';

  @override
  String get passwordLabel => 'Mot de passe';

  @override
  String get rememberMe => 'Se souvenir de moi';

  @override
  String get rememberMeSubtitle =>
      'Le mot de passe est stocké dans un espace sécurisé chiffré (Android Keystore)';

  @override
  String get signInAndConnect => 'Se connecter';

  @override
  String get twoFactorTitle => 'Authentification à deux facteurs';

  @override
  String get twoFactorMethodTotp => 'Authenticator';

  @override
  String get twoFactorMethodEmail => 'E-mail';

  @override
  String get twoFactorMethodBackup => 'Code de secours';

  @override
  String get twoFactorExplainTotp =>
      'Saisissez le code à 6 chiffres de votre application d\'authentification.';

  @override
  String get twoFactorExplainEmail =>
      'Demandez au serveur de vous envoyer un code à 6 chiffres par e-mail, puis saisissez-le ici.';

  @override
  String get twoFactorExplainEmailSent =>
      'Un code à 6 chiffres a été envoyé à l\'adresse de votre compte. Il expirera dans 10 minutes.';

  @override
  String get twoFactorExplainBackup =>
      'Saisissez l\'un des codes de secours à 8 caractères enregistrés lors de la configuration de la 2FA. Chaque code ne fonctionne qu\'une seule fois.';

  @override
  String get twoFactorCodeLabel => 'Code';

  @override
  String get twoFactorSendEmail => 'M\'envoyer un code par e-mail';

  @override
  String get twoFactorResendEmail => 'Envoyer un autre code';

  @override
  String get twoFactorVerify => 'Confirmer et se connecter';

  @override
  String get twoFactorBack => 'Utiliser un autre compte';

  @override
  String get twoFactorSessionNote =>
      'L\'application ne peut pas renouveler une session 2FA d\'elle-même et vous redemandera de vous connecter à son expiration. Une clé API n\'expire pas et évite cette étape.';

  @override
  String get tryDemo => 'Essayer la démo';

  @override
  String customCaTrusted(String name) {
    return 'AC de confiance : $name';
  }

  @override
  String get customCaRemove => 'Retirer le certificat d\'AC';

  @override
  String get certificateImport => 'Importer un certificat';

  @override
  String get certificateInvalid => 'Ce fichier ne contient aucun certificat';

  @override
  String get clientCertInvalid =>
      'Ce fichier ne contient aucun certificat avec sa clé';

  @override
  String get customCaPickFailed => 'Impossible d\'ouvrir le fichier';

  @override
  String clientCertInUse(String name) {
    return 'Certificat client : $name';
  }

  @override
  String get clientCertRemove => 'Retirer le certificat client';

  @override
  String get clientCertWrongPassword => 'Mot de passe du certificat incorrect';

  @override
  String get clientCertPasswordTitle => 'Mot de passe du certificat';

  @override
  String get certificatesTitle => 'Certificats';

  @override
  String get customCaRemoveTitle => 'Retirer le certificat d\'AC ?';

  @override
  String get customCaRemoveMessage =>
      'L\'application ne fera plus confiance aux serveurs qu\'il a signés.';

  @override
  String get clientCertRemoveTitle => 'Retirer le certificat client ?';

  @override
  String get clientCertRemoveMessage =>
      'Un serveur qui le demande refusera l\'application.';

  @override
  String get certificatesRemoveAll => 'Retirer tous les certificats';

  @override
  String get certificatesRemoveAllTitle => 'Retirer tous les certificats ?';

  @override
  String get certificatesRemoveAllMessage =>
      'L\'application ne joindra plus les serveurs qui en ont besoin.';

  @override
  String get certificateRemoveConfirm => 'Retirer';

  @override
  String get scanApiKeyTitle => 'Scanner la clé API';

  @override
  String get scanApiKeyHint =>
      'Pointez l\'appareil photo vers le code QR de la clé API';

  @override
  String get cameraPermissionTitle => 'Accès à l\'appareil photo requis';

  @override
  String get cameraPermissionBody =>
      'Autorisez l\'accès à l\'appareil photo pour scanner des codes QR.';

  @override
  String get scannerTorch => 'Lampe torche';

  @override
  String get errMissingUrl => 'Saisissez l\'adresse du serveur';

  @override
  String get errMissingApiKey => 'Saisissez la clé API';

  @override
  String get errMissingCredentials =>
      'Saisissez le nom d\'utilisateur et le mot de passe';

  @override
  String get errRequiresServerSetup =>
      'Le serveur nécessite une configuration initiale — terminez-la dans un navigateur puis revenez ici.';

  @override
  String get errServerUnreachable => 'Serveur inaccessible';

  @override
  String get errUnauthorized => 'Non autorisé';

  @override
  String get errForbidden => 'Non autorisé — le serveur a refusé cette action';

  @override
  String errForbiddenDetail(String reason) {
    return 'Non autorisé : $reason';
  }

  @override
  String get errApiKeyOwnerDisabled =>
      'Le compte propriétaire de cette clé API a été désactivé ou supprimé — la clé restera refusée tant que ce compte ne sera pas restauré.';

  @override
  String errBadResponse(int code) {
    return 'Le serveur a renvoyé l\'erreur $code';
  }

  @override
  String get errBadCertificate =>
      'Le certificat du serveur n\'est pas approuvé';

  @override
  String get errClientCertRefused =>
      'Le serveur exige un certificat client valide';

  @override
  String get errConnection => 'Erreur de connexion';

  @override
  String get errMalformedResponse => 'Réponse du serveur malformée';

  @override
  String get errNotBambuddy =>
      'Cette adresse n\'est pas un serveur compatible Bambuddy — vérifiez le port et supprimez le chemin qui le suit, s\'il y en a un.';

  @override
  String get errInvalidCredentials =>
      'Nom d\'utilisateur ou mot de passe incorrect';

  @override
  String get errTwoFactorUnsupported =>
      'Ce compte nécessite l\'authentification 2FA — non prise en charge dans cette version. Utilisez une clé API (Paramètres → Clés API sur le serveur).';

  @override
  String get errTwoFactorCodeRejected =>
      'Code incorrect — vérifiez-le et réessayez.';

  @override
  String get errTwoFactorChallengeExpired =>
      'La tentative de connexion a expiré — saisissez à nouveau votre mot de passe pour obtenir un nouveau code.';

  @override
  String get errTwoFactorMethodUnavailable =>
      'Cette méthode n\'est pas disponible pour ce compte — choisissez-en une autre.';

  @override
  String get errTwoFactorEmailUnavailable =>
      'Le serveur n\'a pas pu envoyer le code — aucun e-mail n\'est configuré ou votre compte ne possède pas d\'adresse. Utilisez une autre méthode.';

  @override
  String get errMissingTwoFactorCode => 'Saisissez le code';

  @override
  String get errApiKeyRejected =>
      'Clé API refusée — vérifiez la clé et ses autorisations (can_read_status requis)';

  @override
  String get errTooManyAttempts =>
      'Trop de tentatives — le serveur bloque la connexion pendant quelques minutes. Patientez et réessayez ou utilisez une clé API.';

  @override
  String notifOngoingBody(int percent, String eta) {
    return '$percent % · fin $eta';
  }

  @override
  String get demoSettingsSection => 'Démo';

  @override
  String get demoPrintingCountTitle => 'Imprimantes en cours d\'impression';

  @override
  String get demoPrintingCountDesc =>
      'Combien d\'imprimantes de la démo impriment en même temps — pour voir ce que plusieurs font au tableau de bord et à la notification permanente.';

  @override
  String notifOngoingMultiBody(String printer, int percent, String eta) {
    return '$printer ($percent % · fin $eta)';
  }

  @override
  String notifOngoingMultiBodyNoEta(String printer, int percent) {
    return '$printer ($percent %)';
  }

  @override
  String get printFinishedTitle => 'Impression terminée';

  @override
  String printFinishedBody(String name) {
    return '$name est terminé';
  }

  @override
  String get printFailedTitle => 'Échec de l\'impression';

  @override
  String printFailedBody(String name) {
    return '$name a échoué';
  }

  @override
  String get notifStartedTitle => 'Impression démarrée';

  @override
  String notifStartedBody(String name) {
    return 'L\'impression de $name a commencé';
  }

  @override
  String get notifFirstLayerTitle => 'Première couche terminée';

  @override
  String notifFirstLayerBody(String name) {
    return '$name a terminé sa première couche';
  }

  @override
  String notifMilestoneTitle(int percent) {
    return '$percent % imprimé';
  }

  @override
  String notifMilestoneBody(String name, int percent) {
    return '$name est terminé à $percent %';
  }

  @override
  String get notifPlateTitle => 'Plateau non vide';

  @override
  String notifPlateBody(String printer) {
    return 'Le plateau de $printer doit être libéré avant la prochaine impression';
  }

  @override
  String get notifOfflineTitle => 'Imprimante hors ligne';

  @override
  String notifOfflineBody(String printer) {
    return '$printer a perdu la connexion';
  }

  @override
  String get notifErrorTitle => 'Erreur de l\'imprimante';

  @override
  String notifErrorBody(String printer, String detail) {
    return '$printer : $detail';
  }

  @override
  String get notifLowFilamentTitle => 'Niveau de filament bas';

  @override
  String notifLowFilamentBody(String printer, int percent) {
    return 'Il reste $percent % de filament sur $printer';
  }

  @override
  String get notifHumidityTitle => 'Humidité AMS élevée';

  @override
  String get notifHumidityHtTitle => 'Humidité AMS-HT élevée';

  @override
  String notifHumidityBody(String printer, int value) {
    return 'L\'humidité de l\'AMS de $printer est de $value %';
  }

  @override
  String get notifBedCooledTitle => 'Plateau refroidi';

  @override
  String notifBedCooledBody(String printer, int temp) {
    return 'Le plateau de $printer a refroidi à $temp °C';
  }

  @override
  String get notifSettingsTitle => 'Notifications';

  @override
  String get notifSettingsHint =>
      'Choisissez les événements qui déclenchent une notification. Les modifications s\'appliqueront au prochain démarrage de la surveillance en arrière-plan.';

  @override
  String get notifMasterTitle => 'Notifications d\'événements';

  @override
  String get notifMasterDesc =>
      'Désactivez cette option pour couper toutes les alertes. La notification de progression de l\'impression en cours sera conservée.';

  @override
  String get notifEventsHeader => 'Événements';

  @override
  String get notifExtrasHeader => 'Détails';

  @override
  String get notifFinishPhotoTitle => 'Photo de l\'impression terminée';

  @override
  String get notifFinishPhotoDesc =>
      'Ajoute la photo prise par le serveur à la fin d\'une impression à la notification de réussite ou d\'échec, dès sa réception';

  @override
  String get alarmHeader => 'Alarme';

  @override
  String get alarmTitle => 'Me réveiller avec une alarme';

  @override
  String get alarmDesc =>
      'Sonne sur l\'écran de verrouillage jusqu\'à ce que vous l\'arrêtiez';

  @override
  String get alarmEvtFinished => 'Impression terminée';

  @override
  String get alarmEvtFinishedDesc =>
      'Une impression s\'est terminée avec succès';

  @override
  String get alarmEvtBlocked => 'Impression arrêtée par une erreur';

  @override
  String get alarmEvtBlockedDesc =>
      'Une erreur a mis en pause ou arrêté l\'impression, ou l\'impression a échoué';

  @override
  String get alarmEvtDrying => 'Séchage terminé';

  @override
  String get alarmEvtDryingDesc =>
      'Un cycle de séchage de l\'AMS est arrivé à son terme';

  @override
  String get alarmWindowTitle => 'Seulement aux heures choisies';

  @override
  String get alarmWindowDesc =>
      'En dehors de ces heures, l\'alarme ne sonne pas';

  @override
  String get alarmWindowFrom => 'De';

  @override
  String get alarmWindowTo => 'À';

  @override
  String alarmRingFor(int minutes) {
    return 'Sonne pendant $minutes min';
  }

  @override
  String get alarmRingForDesc => 'Elle s\'arrête ensuite d\'elle-même';

  @override
  String alarmMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get alarmStop => 'Arrêter';

  @override
  String get alarmTest => 'Tester l\'alarme';

  @override
  String get alarmTestBody => 'Voici le son de l\'alarme';

  @override
  String get alarmTestFailed =>
      'L\'alarme n\'a pas pu sonner. Vérifiez que les notifications sont activées.';

  @override
  String get alarmFullScreenNeeded =>
      'Sans autorisation, l\'alarme ne couvrira pas l\'écran de verrouillage';

  @override
  String get alarmFullScreenAllow => 'Autoriser';

  @override
  String get alarmHoursHeader => 'Horaires';

  @override
  String get alarmLengthHeader => 'Durée';

  @override
  String get alarmSettingsSubtitle =>
      'Ce qui la déclenche, ses horaires et sa durée';

  @override
  String get alarmExcludedLocationsHeader => 'Emplacements exclus';

  @override
  String get alarmExcludedPrintersHeader => 'Imprimantes exclues';

  @override
  String get alarmExcludeLocationDesc =>
      'Aucune imprimante d\'ici ne déclenche l\'alarme';

  @override
  String get alarmExcludePrinterDesc =>
      'Cette imprimante ne déclenche jamais l\'alarme';

  @override
  String alarmExcludedWithLocation(String location) {
    return 'Exclue avec l\'emplacement $location';
  }

  @override
  String get notifThresholdsHeader => 'Seuils';

  @override
  String get notifEvtStarted => 'Impression démarrée';

  @override
  String get notifEvtStartedDesc => 'Lorsqu\'une impression commence';

  @override
  String get notifEvtFinished => 'Impression terminée';

  @override
  String get notifEvtFinishedDesc =>
      'Lorsqu\'une impression se termine avec succès';

  @override
  String get notifEvtFailed => 'Échec de l\'impression';

  @override
  String get notifEvtFailedDesc => 'Lorsqu\'une impression échoue';

  @override
  String get notifEvtFirstLayer => 'Première couche terminée';

  @override
  String get notifEvtFirstLayerDesc =>
      'Lorsque la première couche est terminée';

  @override
  String get notifEvtMilestones => 'Paliers de progression';

  @override
  String get notifEvtMilestonesDesc => 'À 25 %, 50 % et 75 %';

  @override
  String get notifEvtPlate => 'Plateau non vide';

  @override
  String get notifEvtPlateDesc =>
      'Lorsque le plateau doit être libéré avant la prochaine tâche';

  @override
  String get notifEvtOffline => 'Imprimante hors ligne';

  @override
  String get notifEvtOfflineDesc => 'Lorsqu\'une imprimante perd la connexion';

  @override
  String get notifEvtError => 'Erreur de l\'imprimante (HMS)';

  @override
  String get notifEvtErrorDesc =>
      'Lorsque l\'imprimante signale une erreur HMS';

  @override
  String get notifEvtLowFilament => 'Niveau de filament bas';

  @override
  String get notifEvtLowFilamentDesc =>
      'Lorsque le filament restant passe en dessous du seuil';

  @override
  String get notifEvtHumidity => 'Humidité AMS élevée';

  @override
  String get notifEvtHumidityDesc =>
      'Lorsque l\'humidité de l\'AMS dépasse le seuil';

  @override
  String get notifEvtBedCooled => 'Plateau refroidi';

  @override
  String get notifEvtBedCooledDesc =>
      'Lorsque le plateau refroidit après une impression';

  @override
  String notifBedCooledThreshold(int temp) {
    return 'Plateau refroidi en dessous de $temp °C';
  }

  @override
  String printPauseAtLayer(int layer) {
    return 'couche $layer';
  }

  @override
  String printPauseA11yIn(String duration, int layer) {
    return 'Pause suivante dans $duration, à la couche $layer';
  }

  @override
  String printPauseA11yLayer(int layer) {
    return 'Prochaine pause à la couche $layer';
  }

  @override
  String get serverSettingsPauseWarningSubtitle =>
      'Combien de temps avant une pause prévenir';

  @override
  String get pauseWarningTitle => 'Avertissement de pause';

  @override
  String pauseWarningLabel(String duration) {
    return 'Prévenir $duration avant une pause';
  }

  @override
  String get pauseWarningDesc =>
      'Réglage du serveur : il fixe aussi le moment où le serveur prévient lui-même, et s\'applique à tous les appareils.';

  @override
  String get notifEvtPauseUpcoming => 'Pause à venir';

  @override
  String get notifEvtPauseUpcomingDesc =>
      'Avertissement avant une pause placée par le slicer dans l\'impression';

  @override
  String get notifPauseUpcomingTitle => 'Pause à venir';

  @override
  String notifPauseUpcomingBody(String name, int minutes, int layer) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '$minutes minute',
      zero: 'moins d\'une minute',
    );
    return '$name : une pause dans $_temp0, à la couche $layer';
  }

  @override
  String notifHumidityThreshold(int value) {
    return 'Humidité AMS au-dessus de $value %';
  }

  @override
  String notifLowFilamentThreshold(int percent) {
    return 'Filament bas en dessous de $percent %';
  }

  @override
  String get notifEventsMenu => 'Événements de notification';

  @override
  String get hmsViewInWiki => 'Ouvrir dans le wiki Bambu';

  @override
  String hmsErrorsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count erreurs',
      one: '1 erreur',
    );
    return '$_temp0';
  }

  @override
  String get hmsDismissAll => 'Tout ignorer';

  @override
  String get hmsDismissed => 'Erreurs effacées sur l\'imprimante';

  @override
  String hmsStillReported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'L\'imprimante signale toujours $count erreurs',
      one: 'L\'imprimante signale toujours 1 erreur',
    );
    return '$_temp0';
  }

  @override
  String get hmsActionSent => 'Envoyé à l\'imprimante';

  @override
  String get hmsActionNotAcknowledged =>
      'L\'imprimante n\'a pas confirmé l\'action — vérifiez son écran';

  @override
  String get hmsStopConfirmTitle => 'Arrêter l\'impression ?';

  @override
  String hmsStopConfirmBody(String printer) {
    return '$printer va annuler le travail d\'impression. Cette action est irréversible.';
  }

  @override
  String get hmsStopConfirmAction => 'Arrêter l\'impression';

  @override
  String get hmsActionResume => 'Reprendre';

  @override
  String get hmsActionResumeDefects => 'Reprendre quand même';

  @override
  String get hmsActionResumeSolved => 'Résolu, reprendre';

  @override
  String get hmsActionProblemSolvedResume => 'Résolu, reprendre';

  @override
  String get hmsActionFilamentLoadedResume => 'Chargé, reprendre';

  @override
  String get hmsActionProceed => 'Continuer';

  @override
  String get hmsActionStopPrinting => 'Arrêter';

  @override
  String get hmsActionIgnoreResume => 'Ignorer, reprendre';

  @override
  String get hmsActionIgnoreNoReminder => 'Toujours ignorer';

  @override
  String get hmsActionDontRemind => 'Ne plus rappeler';

  @override
  String get hmsActionNoReminder => 'Ignorer';

  @override
  String get hmsActionFilamentExtruded => 'Extrudé';

  @override
  String get hmsActionRetryFilamentExtruded => 'Pas encore, réessayer';

  @override
  String get hmsActionContinue => 'Terminé, continuer';

  @override
  String get hmsActionRetrySolved => 'Résolu, réessayer';

  @override
  String get hmsActionDone => 'Terminé';

  @override
  String get hmsActionRetry => 'Réessayer';

  @override
  String get hmsActionResumePlain => 'Reprendre';

  @override
  String get hmsActionConfirm => 'Confirmer';

  @override
  String get hmsActionAbort => 'Interrompre';

  @override
  String get hmsActionOk => 'OK';

  @override
  String get hmsActionRecheck => 'Revérifier';

  @override
  String get hmsActionTurnOffFireAlarm => 'Désactiver l\'alarme';

  @override
  String get hmsActionStopDrying => 'Arrêter le séchage';

  @override
  String get hmsActionDisablePurification => 'Désactiver la purification';

  @override
  String get batteryOptTitle => 'Notifications fiables en arrière-plan';

  @override
  String get batteryOptBody =>
      'Pour que les notifications d\'impression fonctionnent lorsque l\'application est en arrière-plan, autorisez Bambuddy à s\'exécuter sans restriction de batterie. C\'est indispensable sur les téléphones Samsung.';

  @override
  String get batteryOptAllow => 'Ouvrir les paramètres';

  @override
  String get batteryOptLater => 'Plus tard';

  @override
  String get batteryOptMenu => 'Notifications en arrière-plan';

  @override
  String get notificationsReady => 'Les notifications sont prêtes';

  @override
  String get notificationsBlocked =>
      'Les notifications sont désactivées — activez-les dans les paramètres système';

  @override
  String get bgServiceTitle => 'Bambuddy';

  @override
  String get bgServiceText => 'Surveillance des imprimantes';

  @override
  String get wearOngoingChannel => 'Progression de l\'impression';

  @override
  String get bgMonitoringToggle => 'Surveillance en arrière-plan';

  @override
  String get bgMonitoringSubtitle =>
      'Continuez à surveiller les impressions lorsque l\'application est fermée. Affiche une notification permanente.';

  @override
  String get bgMonitoringOn => 'Surveillance en arrière-plan activée';

  @override
  String get bgMonitoringOff => 'Surveillance en arrière-plan désactivée';

  @override
  String get navDashboard => 'Imprimantes';

  @override
  String get navQueue => 'File d\'attente';

  @override
  String get navArchive => 'Archives';

  @override
  String get navMaintenance => 'Maintenance';

  @override
  String get navFilaments => 'Filaments';

  @override
  String get inventoryEmpty => 'Aucune bobine dans l\'inventaire';

  @override
  String get inventoryNoMatches =>
      'Aucun filament ne correspond à votre recherche';

  @override
  String get inventorySearchHint =>
      'Rechercher un ID, un matériau, une marque, une couleur…';

  @override
  String get inventoryLowStock => 'Faible';

  @override
  String get inventoryFilters => 'Filtres';

  @override
  String get inventoryFilterStatus => 'Statut';

  @override
  String get inventoryStatusActive => 'Actif';

  @override
  String get inventoryStatusArchived => 'Archivé';

  @override
  String get inventoryFilterStock => 'Stock';

  @override
  String get inventoryStockAll => 'Tous';

  @override
  String get inventoryStockLow => 'Stock faible';

  @override
  String get inventoryFilterMaterial => 'Matériau';

  @override
  String get inventoryFilterBrand => 'Marque';

  @override
  String get inventoryFiltersClear => 'Tout effacer';

  @override
  String get inventorySortLabel => 'Trier par';

  @override
  String get inventorySortStandard => 'Par défaut';

  @override
  String get inventorySortUsage => 'Utilisation';

  @override
  String get inventorySortAdded => 'Date d\'ajout';

  @override
  String get inventorySortPrice => 'Prix/kg';

  @override
  String get inventorySortId => 'ID';

  @override
  String inventorySpoolCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobines',
      one: 'bobine',
    );
    return '$count $_temp0';
  }

  @override
  String inventoryRemaining(String grams) {
    return '$grams g restants';
  }

  @override
  String inventoryTotalConsumed(String weight) {
    return '$weight consommés';
  }

  @override
  String inventoryOfTotal(int total) {
    return 'sur $total g';
  }

  @override
  String get inventoryLocation => 'Emplacement';

  @override
  String get inventoryNozzleTemp => 'Temp. de la buse';

  @override
  String get inventoryNote => 'Note';

  @override
  String get inventoryTag => 'Tag';

  @override
  String get inventoryUsageHistory => 'Historique d\'utilisation';

  @override
  String get inventoryUsageEmpty =>
      'Aucune utilisation enregistrée pour le moment';

  @override
  String inventoryUsageWeight(String grams) {
    return '$grams g';
  }

  @override
  String get inventoryKProfiles => 'Calibrage (K)';

  @override
  String inventoryKProfileLine(String nozzle, String k) {
    return '$nozzle mm · K $k';
  }

  @override
  String get inventoryAddSpool => 'Ajouter une bobine';

  @override
  String inventoryAddSpools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobines',
      one: 'bobine',
    );
    return 'Ajouter $count $_temp0';
  }

  @override
  String get inventoryNewSpool => 'Nouvelle bobine';

  @override
  String get inventoryEditSpool => 'Modifier la bobine';

  @override
  String get inventorySave => 'Enregistrer';

  @override
  String get inventoryQuantityHint =>
      'Créer plusieurs bobines identiques à la fois';

  @override
  String get inventoryEdit => 'Modifier';

  @override
  String get inventoryDuplicate => 'Dupliquer';

  @override
  String get inventoryDelete => 'Supprimer';

  @override
  String get inventoryArchive => 'Archiver';

  @override
  String get inventoryRestore => 'Restaurer';

  @override
  String get inventoryResetUsage => 'Réinitialiser l\'utilisation';

  @override
  String get inventoryFieldSlicerPreset => 'Préréglage du slicer';

  @override
  String get inventorySlicerPresetHint =>
      'Préréglage avec lequel cette bobine est ajoutée';

  @override
  String get inventorySlicerPresetNone => 'Aucun préréglage';

  @override
  String get inventorySlicerPresetSearch => 'Rechercher des préréglages…';

  @override
  String get inventorySlicerPresetUnavailable =>
      'Aucun préréglage de slicer disponible. Activez le découpage sur le serveur (et connectez Bambu Cloud pour les préréglages cloud).';

  @override
  String get inventorySectionPrinterPresets =>
      'Préréglages par modèle d\'imprimante';

  @override
  String get inventoryPrinterPresetsHint =>
      'Le choix effectué ici prévaut sur le préréglage de la bobine.';

  @override
  String get inventoryPrinterPresetDefault => 'Comme sur la bobine';

  @override
  String inventoryPrinterPresetNozzle(String model, String diameter) {
    return '$model · buse de $diameter';
  }

  @override
  String get inventoryPrinterPresetsLoadFailed =>
      'Non lus — l\'enregistrement les laissera inchangés.';

  @override
  String inventoryProfileDefaultPrefilled(String product) {
    return 'Rempli d\'après les valeurs par défaut de $product';
  }

  @override
  String get inventoryProfileDefaultUse => 'Utiliser par défaut';

  @override
  String inventoryProfileDefaultFor(String product) {
    return 'pour $product';
  }

  @override
  String get inventoryProfileDefaultNeedsMaterial =>
      'Indiquez d\'abord le matériau';

  @override
  String get inventoryProfileDefaultScope => 'S\'applique à';

  @override
  String get inventoryProfileDefaultAllColors => 'Toutes les couleurs';

  @override
  String inventoryProfileDefaultColorOnly(String color) {
    return 'Seulement $color';
  }

  @override
  String get inventoryProfileDefaultSaveFailed =>
      'Bobine enregistrée, mais pas ses valeurs par défaut.';

  @override
  String get serverSettingsProfileDefaultsSubtitle =>
      'Ce que reçoivent les nouvelles bobines';

  @override
  String get profileDefaultsTitle => 'Valeurs par défaut des profils';

  @override
  String get profileDefaultsDescription =>
      'Enregistrez-en une avec « Utiliser par défaut » dans le formulaire de la bobine. Appliquer ne complète que ce qui manque aux bobines.';

  @override
  String get profileDefaultsEmpty => 'Aucune valeur par défaut enregistrée';

  @override
  String get profileDefaultsApply => 'Appliquer aux bobines';

  @override
  String profileDefaultsApplied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bobines complétées',
      one: '$count bobine complétée',
      zero: 'Aucune bobine n\'en avait besoin',
    );
    return '$_temp0';
  }

  @override
  String get profileDefaultsDeleteTitle => 'Supprimer ces valeurs par défaut ?';

  @override
  String profileDefaultsDeleteBody(String product) {
    return '$product : les nouvelles bobines ne démarreront plus avec. Celles qui l\'ont déjà reçu le gardent.';
  }

  @override
  String profileDefaultsModelPresets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count préréglages par modèle',
      one: '$count préréglage par modèle',
    );
    return '$_temp0';
  }

  @override
  String profileDefaultsKProfiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count profils K',
      one: '$count profil K',
    );
    return '$_temp0';
  }

  @override
  String get inventoryFieldMaterial => 'Matériau';

  @override
  String get inventoryFieldBrand => 'Marque';

  @override
  String get inventoryFieldSubtype => 'Variante';

  @override
  String get inventoryFieldColorName => 'Nom de la couleur';

  @override
  String get inventoryFieldColorHex => 'Couleur (hex)';

  @override
  String get inventoryFieldLabelWeight => 'Poids de la bobine (g)';

  @override
  String get inventoryFieldCostPerKg => 'Coût par kg';

  @override
  String get inventoryFieldLowStock => 'Seuil de stock bas (%)';

  @override
  String get inventoryFieldLocation => 'Lieu de stockage';

  @override
  String get inventoryFieldNote => 'Note';

  @override
  String get inventoryFieldRequired => 'Obligatoire';

  @override
  String get inventoryFieldInvalidNumber => 'Saisissez un nombre';

  @override
  String inventoryFieldRange(int min, int max) {
    return 'Saisissez une valeur comprise entre $min et $max';
  }

  @override
  String get inventoryFieldNegative =>
      'Saisissez une valeur supérieure ou égale à 0';

  @override
  String get inventorySectionFilament => 'Filament';

  @override
  String get inventorySectionColor => 'Couleur';

  @override
  String get inventorySectionAdditional => 'Informations complémentaires';

  @override
  String get inventoryFieldEmptySpoolWeight => 'Poids de la bobine vide (g)';

  @override
  String get inventoryCoreWeightSelect => 'Sélectionner…';

  @override
  String get inventoryCoreWeightSearch => 'Rechercher des bobines…';

  @override
  String get inventoryFieldRemainingWeight => 'Poids restant (g)';

  @override
  String get inventoryFieldMeasuredWeight => 'Poids mesuré (g)';

  @override
  String get inventoryFieldCategory => 'Catégorie';

  @override
  String get inventoryFieldMaterialNumber => 'Numéro de matériau';

  @override
  String get inventoryMaterialNumberHint =>
      'Commun à toutes les bobines d’un produit.';

  @override
  String get inventorySpoolmanCannotClear =>
      'Spoolman ne permet pas de supprimer cette valeur. Remplacez-la plutôt.';

  @override
  String get inventoryFieldExtraColors => 'Couleurs supplémentaires';

  @override
  String get inventoryExtraColorsHint =>
      '2–8 valeurs hex, séparées par des virgules';

  @override
  String get inventoryFieldEffect => 'Effet';

  @override
  String get inventoryEffectNone => 'Aucun';

  @override
  String get inventoryColorCatalog => 'Catalogue de couleurs';

  @override
  String get inventoryColorSearchHint => 'Rechercher des couleurs…';

  @override
  String get inventoryColorPickTitle => 'Choisir une couleur';

  @override
  String get inventoryColorSelect => 'Sélectionner';

  @override
  String get inventoryColorNone => 'Aucune couleur';

  @override
  String get inventoryLowStockHint =>
      'Laisser vide pour utiliser le seuil global';

  @override
  String inventoryRemainingOfLabel(int total) {
    return 'sur $total g';
  }

  @override
  String get inventoryDeleteTitle => 'Supprimer la bobine ?';

  @override
  String inventoryDeleteConfirm(String name) {
    return 'Supprimer définitivement $name ? Cette action est irréversible.';
  }

  @override
  String get inventoryResetUsageConfirm =>
      'Réinitialiser le compteur de filament consommé à zéro ? Les futures impressions repartiront de zéro — le poids restant ne sera pas modifié.';

  @override
  String get inventorySpoolCreated => 'Bobine ajoutée';

  @override
  String inventorySpoolsCreated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobines ajoutées',
      one: 'bobine ajoutée',
    );
    return '$count $_temp0';
  }

  @override
  String get inventorySpoolUpdated => 'Bobine mise à jour';

  @override
  String get inventorySpoolDeleted => 'Bobine supprimée';

  @override
  String get inventorySpoolArchived => 'Bobine archivée';

  @override
  String get inventorySpoolRestored => 'Bobine restaurée';

  @override
  String get inventoryUsageReset => 'Compteur réinitialisé';

  @override
  String get inventoryUnassign => 'Désassigner';

  @override
  String get inventoryAssign => 'Assigner à un emplacement';

  @override
  String get inventoryAssignPrinter => 'Imprimante';

  @override
  String get inventoryAssignNoPrinters => 'Aucune imprimante disponible';

  @override
  String get inventorySlotAms => 'Emplacement AMS';

  @override
  String get inventoryAssignUnit => 'Unité AMS';

  @override
  String get inventoryAssignSlot => 'Emplacement';

  @override
  String get inventoryAssignInput => 'Entrée';

  @override
  String get inventoryAssignExtruder => 'Extrudeur';

  @override
  String get inventoryAssignExternalHint =>
      'Assigne au support de bobine externe';

  @override
  String get inventoryAssignConfirm => 'Assigner';

  @override
  String get inventoryAssignTitle => 'Assigner la bobine';

  @override
  String get inventoryAssignCurrent => 'Actuellement dans cet emplacement';

  @override
  String get inventoryAssignPick => 'Choisir une bobine';

  @override
  String get inventoryTagBound =>
      'La bobine de cet emplacement a un tag RFID : elle est associée par ce tag et non assignée ici.';

  @override
  String get inventoryReassignTitle => 'Déplacer la bobine ?';

  @override
  String inventoryReassignMessage(String slot) {
    return 'Cette bobine est actuellement dans $slot. Elle en sera retirée et assignée à cet emplacement.';
  }

  @override
  String get inventoryReassignAction => 'Déplacer';

  @override
  String get inventorySpoolAssigned => 'Bobine assignée';

  @override
  String get inventorySpoolUnassigned => 'Bobine désassignée';

  @override
  String get inventoryFromSlot => 'Ajouter à l\'inventaire';

  @override
  String get inventoryFromSlotHint =>
      'Enregistre la bobine à tag RFID que l\'imprimante signale dans cet emplacement';

  @override
  String get inventoryFromSlotDone =>
      'Bobine ajoutée et assignée à l\'emplacement';

  @override
  String get inventoryFromSlotNoTag =>
      'L\'imprimante ne signale plus de bobine à tag RFID dans cet emplacement';

  @override
  String get inventoryFromSlotOffline =>
      'L\'imprimante n\'est pas connectée, elle ne peut donc pas indiquer ce qui se trouve dans l\'emplacement';

  @override
  String get inventoryFromSlotUnsupported =>
      'Cette version du serveur ne peut pas ajouter une bobine directement depuis un emplacement';

  @override
  String get inventoryScanSpool => 'Scanner le QR';

  @override
  String get inventoryScanTitle => 'Scanner le QR de la bobine';

  @override
  String get inventoryScanHint =>
      'Pointez l\'appareil photo vers le code QR de la bobine';

  @override
  String inventoryScanNotFound(int id) {
    return 'Bobine #$id introuvable';
  }

  @override
  String inventorySelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sélectionnées',
      one: '$count sélectionnée',
    );
    return '$_temp0';
  }

  @override
  String get inventorySelectAll => 'Tout sélectionner';

  @override
  String inventoryBulkArchiveTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobines',
      one: 'bobine',
    );
    return 'Archiver $count $_temp0 ?';
  }

  @override
  String get inventoryBulkArchiveBody =>
      'Elles seront masquées de la liste active. Vous pourrez les restaurer plus tard.';

  @override
  String inventoryBulkRestoreTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobines',
      one: 'bobine',
    );
    return 'Restaurer $count $_temp0 ?';
  }

  @override
  String get inventoryBulkRestoreBody =>
      'Elles retourneront dans la liste active.';

  @override
  String inventoryBulkDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobines',
      one: 'bobine',
    );
    return 'Supprimer $count $_temp0 ?';
  }

  @override
  String get inventoryBulkDeleteBody =>
      'Cette action est permanente et irréversible.';

  @override
  String inventoryBulkResetTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobines',
      one: 'bobine',
    );
    return 'Réinitialiser l\'utilisation de $count $_temp0 ?';
  }

  @override
  String get inventoryBulkResetBody =>
      'Leurs compteurs de filament consommé reviennent à zéro. Les poids restants ne sont pas modifiés.';

  @override
  String inventoryBulkDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobines mises',
      one: 'bobine mise',
    );
    return '$count $_temp0 à jour';
  }

  @override
  String inventoryBulkPartial(int ok, int failed) {
    return '$ok réussies, $failed en échec';
  }

  @override
  String inventoryBulkSkipped(int ok, int skipped) {
    return '$ok réussies, $skipped déjà en place';
  }

  @override
  String inventoryBulkPartialSkipped(int ok, int skipped, int failed) {
    return '$ok réussies, $skipped déjà en place, $failed en échec';
  }

  @override
  String get inventoryBulkEdit => 'Modifier les champs';

  @override
  String inventoryBulkEditTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobines',
      one: 'bobine',
    );
    return 'Modifier $count $_temp0';
  }

  @override
  String get inventoryBulkEditHint =>
      'Seuls les champs que vous remplissez seront modifiés. Laissez le reste vide.';

  @override
  String get inventoryBulkEditUnchanged => 'Inchangé';

  @override
  String inventoryBulkEditApply(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobines',
      one: 'bobine',
    );
    return 'Appliquer à $count $_temp0';
  }

  @override
  String inventoryBulkEditConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bobines',
      one: 'bobine',
    );
    return 'Modifier $count $_temp0 ?';
  }

  @override
  String inventoryBulkEditConfirmBody(int fields) {
    String _temp0 = intl.Intl.pluralLogic(
      fields,
      locale: localeName,
      other: 'champs seront écrasés',
      one: 'champ sera écrasé',
    );
    return '$fields $_temp0 sur chaque bobine sélectionnée.';
  }

  @override
  String get inventoryBulkEditUnsupported =>
      'Ce serveur est trop ancien pour la modification en masse. Modifiez les bobines une par une, ou mettez à jour le serveur.';

  @override
  String get inventoryBulkEditConfirmSuppliers =>
      'Les fournisseurs seront ajoutés à chaque bobine sélectionnée.';

  @override
  String get inventoryApply => 'Appliquer';

  @override
  String get inventoryLabelsTitle => 'Imprimer des étiquettes de bobine';

  @override
  String get inventoryLabelsPrint => 'Imprimer les étiquettes';

  @override
  String get inventoryLabelsPrintAll =>
      'Imprimer les étiquettes de toutes les bobines';

  @override
  String get inventoryClimateTitle => 'Conditions de stockage';

  @override
  String get inventoryClimateTitleAlerting =>
      'Conditions de stockage : hors de la plage d\'alerte';

  @override
  String get inventoryClimateSource =>
      'Le serveur les lit depuis Home Assistant. Les capteurs sont liés à un emplacement dans l\'interface web de Bambuddy.';

  @override
  String get inventoryClimateNoReading => 'aucune mesure';

  @override
  String inventoryClimateReading(String name, String value) {
    return '$name : $value';
  }

  @override
  String inventoryClimateReadingAlerting(String name, String value) {
    return '$name : $value, hors de la plage d\'alerte';
  }

  @override
  String inventoryClimateReadingStale(String name, String value) {
    return '$name : $value, capteur inaccessible';
  }

  @override
  String get inventoryLabelsSearchHint => 'Rechercher par nom, marque ou #ID';

  @override
  String get inventoryLabelsPickSpools =>
      'Choisissez les bobines pour lesquelles imprimer des étiquettes :';

  @override
  String get inventoryLabelsMaterial => 'Matériau :';

  @override
  String get inventoryLabelsAllMaterials => 'Tous';

  @override
  String get inventoryLabelsSort => 'Trier :';

  @override
  String get inventoryLabelsSortById => 'Par ID';

  @override
  String get inventoryLabelsSortByColor => 'Par couleur';

  @override
  String get inventoryLabelsSelectVisible => 'Sélectionner les visibles';

  @override
  String get inventoryLabelsDeselectVisible => 'Désélectionner les visibles';

  @override
  String get inventoryLabelsClearAll => 'Tout effacer';

  @override
  String get inventoryLabelsNoMatches =>
      'Aucune bobine ne correspond à la recherche ou au filtre actuel.';

  @override
  String get inventoryLabelsMonochrome =>
      'Monochrome (imprimante noir et blanc)';

  @override
  String get inventoryLabelsMonochromeHint =>
      'Supprime l\'échantillon de couleur et élargit le texte';

  @override
  String get inventoryLabelsShare => 'Partager le PDF plutôt que d\'imprimer';

  @override
  String get inventoryLabelsPickTemplate => 'Sur quoi imprimez-vous ?';

  @override
  String inventoryLabelsTooMany(int max) {
    return 'Sélectionnez au maximum $max bobines par impression';
  }

  @override
  String get inventoryLabelsFailed => 'Impossible de générer les étiquettes';

  @override
  String get inventoryLabelsAmsSmall => 'Support AMS — petit (74 × 33 mm)';

  @override
  String get inventoryLabelsAmsSmallHint =>
      'Une par page ; correspond à l\'étiquette imprimable du modèle MakerWorld 752566.';

  @override
  String get inventoryLabelsAmsLarge => 'Support AMS — grand (75 × 55 mm)';

  @override
  String get inventoryLabelsAmsLargeHint =>
      'Une par page ; convient à la variante avec insert cartonné du même support.';

  @override
  String get inventoryLabelsBox40 => 'Étiquette boîte (40 × 30 mm)';

  @override
  String get inventoryLabelsBox40Hint =>
      'Une par page ; taille de rouleau DK/Brother courante, idéale pour les sacs et bacs.';

  @override
  String get inventoryLabelsBox62 => 'Étiquette boîte (62 × 29 mm)';

  @override
  String get inventoryLabelsBox62Hint =>
      'Une par page ; dimensionnée pour Brother PT/QL et les petites étiquettes Dymo.';

  @override
  String get inventoryLabelsAveryL7160 =>
      'Avery L7160 — feuille A4 (38,1 × 63,5 mm × 21)';

  @override
  String get inventoryLabelsAveryL7160Hint =>
      'Format européen ; 21 étiquettes par page A4.';

  @override
  String get inventoryLabelsAvery5160 =>
      'Avery 5160 — feuille US Letter (25,4 × 66,7 mm × 30)';

  @override
  String get inventoryLabelsAvery5160Hint =>
      'Format américain ; 30 étiquettes par page Letter.';

  @override
  String get inventoryLabelsStartTitle => 'Première étiquette libre';

  @override
  String get inventoryLabelsStartHint =>
      'Appuyez sur la case de la première étiquette à imprimer — celles qui la précèdent restent vides, pour terminer une feuille partiellement utilisée plutôt que d\'en commencer une nouvelle.';

  @override
  String inventoryLabelsStartSlot(int position) {
    return 'Position $position';
  }

  @override
  String get labelSheetCustom => 'Planche personnalisée';

  @override
  String get labelSheetCustomHint =>
      'Votre propre page, la taille des étiquettes et la grille';

  @override
  String get labelSheetSavedTitle => 'Modèles enregistrés';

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
      other: '$count étiquettes',
      one: '$count étiquette',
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
  String get labelSheetLabelWidth => 'Largeur de l’étiquette, mm';

  @override
  String get labelSheetLabelHeight => 'Hauteur de l’étiquette, mm';

  @override
  String get labelSheetColumns => 'Colonnes';

  @override
  String get labelSheetRows => 'Lignes';

  @override
  String get labelSheetTopMargin => 'Marge supérieure, mm';

  @override
  String get labelSheetLeftMargin => 'Marge gauche, mm';

  @override
  String get labelSheetColumnGap => 'Espace entre colonnes, mm';

  @override
  String get labelSheetRowGap => 'Espace entre lignes, mm';

  @override
  String get labelSheetIncomplete => 'Saisissez un nombre dans chaque champ.';

  @override
  String labelSheetTooSmall(int minWidth, int minHeight) {
    return 'Les étiquettes doivent mesurer au moins $minWidth mm de large et $minHeight mm de haut.';
  }

  @override
  String labelSheetTooLong(int max) {
    return 'Les tailles, marges et espaces ne peuvent pas dépasser $max mm.';
  }

  @override
  String labelSheetColumnsRange(int max) {
    return 'Le nombre de colonnes doit être un entier de 1 à $max.';
  }

  @override
  String labelSheetRowsRange(int max) {
    return 'Le nombre de lignes doit être un entier de 1 à $max.';
  }

  @override
  String get labelSheetNegative =>
      'Les marges et les espaces ne peuvent pas être négatifs.';

  @override
  String labelSheetTooWide(String size, String page) {
    return 'Avec la marge gauche, les étiquettes font $size mm de large, mais la page ne fait que $page mm.';
  }

  @override
  String labelSheetTooTall(String size, String page) {
    return 'Avec la marge supérieure, les étiquettes font $size mm de haut, mais la page ne fait que $page mm.';
  }

  @override
  String get labelSheetUse => 'Utiliser cette planche';

  @override
  String get labelSheetName => 'Nom du modèle';

  @override
  String get labelSheetNameTaken => 'Un modèle portant ce nom existe déjà.';

  @override
  String get labelSheetSaveAs => 'Enregistrer comme modèle';

  @override
  String get labelSheetSaveChanges => 'Enregistrer les modifications';

  @override
  String get labelSheetDelete => 'Supprimer le modèle';

  @override
  String labelSheetSaved(String name) {
    return 'Modèle « $name » enregistré';
  }

  @override
  String labelSheetDeleted(String name) {
    return 'Modèle « $name » supprimé';
  }

  @override
  String labelSheetDeleteTitle(String name) {
    return 'Supprimer « $name » ?';
  }

  @override
  String get labelSheetDeleteBody =>
      'Les étiquettes déjà imprimées ne changent pas.';

  @override
  String get labelSheetEdit => 'Modifier le modèle';

  @override
  String get labelSheetSaveAsNew => 'Enregistrer comme nouveau';

  @override
  String labelPngTooLarge(int maxPages, int dpi, int pages) {
    return 'Le PNG est limité à $maxPages pages de planche à $dpi dpi, et cette impression en demande $pages. Utilisez le PDF, une résolution plus basse ou moins de bobines.';
  }

  @override
  String get maintenanceEmpty => 'Aucune donnée de maintenance';

  @override
  String maintenanceTotalHours(int hours) {
    return '$hours h au total';
  }

  @override
  String maintenanceDueBadge(int count) {
    return '$count à faire';
  }

  @override
  String maintenanceDueIn(String duration) {
    return 'À faire dans $duration';
  }

  @override
  String maintenanceOverdueBy(String duration) {
    return 'En retard de $duration';
  }

  @override
  String get maintenancePerform => 'Marquer comme effectuée';

  @override
  String get maintenancePerformConfirm =>
      'Réinitialiser le compteur de cette tâche de maintenance ?';

  @override
  String get maintenanceNotesHint => 'Notes (facultatif)';

  @override
  String get maintenanceHistory => 'Historique';

  @override
  String get maintenanceHistoryEmpty => 'Aucun historique pour l\'instant';

  @override
  String get maintenanceDone => 'Maintenance marquée comme effectuée';

  @override
  String get maintenanceSaved => 'Enregistré';

  @override
  String get maintenanceSettingsTitle => 'Paramètres de maintenance';

  @override
  String get maintenanceOverridesTitle => 'Intervalles personnalisés';

  @override
  String get maintenanceOverridesSubtitle =>
      'Mettre en sourdine les tâches ou personnaliser les intervalles par imprimante';

  @override
  String get maintenanceMute => 'Mettre en sourdine';

  @override
  String get maintenanceUnmute => 'Réactiver';

  @override
  String get maintenanceMuted => 'Tâche mise en sourdine';

  @override
  String get maintenanceUnmuted => 'Tâche réactivée';

  @override
  String get maintenanceEditInterval => 'Modifier l\'intervalle';

  @override
  String get maintenanceResetInterval => 'Rétablir la valeur par défaut';

  @override
  String get maintenanceTypesTitle => 'Types de maintenance';

  @override
  String get maintenanceTypesSubtitle =>
      'Types système et tâches personnalisées';

  @override
  String get maintenanceRestoreDefaults => 'Restaurer les valeurs par défaut';

  @override
  String get maintenanceRestoreConfirm =>
      'Restaurer tous les types de maintenance par défaut masqués ?';

  @override
  String get maintenanceAddType => 'Ajouter un type personnalisé';

  @override
  String get maintenanceEditType => 'Modifier le type';

  @override
  String get maintenanceSystemType => 'Système';

  @override
  String maintenanceEveryHours(int count) {
    return 'Toutes les $count h';
  }

  @override
  String maintenanceEveryDays(int count) {
    return 'Tous les $count jours';
  }

  @override
  String get maintenanceDeleteTypeTitle => 'Supprimer le type de maintenance ?';

  @override
  String maintenanceDeleteTypeConfirm(String name) {
    return 'Supprimer « $name » ? Cette action est irréversible.';
  }

  @override
  String maintenanceHideTypeConfirm(String name) {
    return 'Masquer le type par défaut « $name » ? Vous pourrez le restaurer plus tard.';
  }

  @override
  String get maintenanceFieldName => 'Nom';

  @override
  String get maintenanceFieldNameHint => 'ex. : Remplacer le filtre HEPA';

  @override
  String get maintenanceFieldIntervalType => 'Type d\'intervalle';

  @override
  String get maintenanceFieldInterval => 'Intervalle';

  @override
  String get maintenanceIntervalHours => 'Heures d\'impression';

  @override
  String get maintenanceIntervalDays => 'Jours';

  @override
  String get maintenanceIntervalInvalid => 'Entrez une valeur ≥ 1';

  @override
  String get maintenanceFieldIcon => 'Icône';

  @override
  String get maintenanceFieldDocLink => 'Lien de documentation (facultatif)';

  @override
  String get maintenanceAssignPrinters => 'Assigner aux imprimantes';

  @override
  String get maintenanceSelectPrinter => 'Sélectionnez au moins une imprimante';

  @override
  String get notifEvtMaintenance => 'Maintenance requise';

  @override
  String get notifEvtMaintenanceDesc =>
      'Lorsqu\'une tâche de maintenance est en retard';

  @override
  String get maintenanceNotifTitle => 'Maintenance requise';

  @override
  String maintenanceNotifBody(String printer, String task) {
    return '$printer : $task';
  }

  @override
  String get maintenanceReminderTitle => 'Rappel de maintenance';

  @override
  String maintenanceReminderBody(String printer, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'tâches de maintenance en retard',
      one: 'tâche de maintenance en retard',
    );
    return '$count $_temp0 sur $printer';
  }

  @override
  String get maintenanceNotifAction => 'Marquer comme effectuée';

  @override
  String get menuStatistics => 'Statistiques';

  @override
  String get statsTitle => 'Statistiques';

  @override
  String get statsRangeAllTime => 'Depuis toujours';

  @override
  String get statsRangeLast7Days => '7 derniers jours';

  @override
  String get statsRangeLast30Days => '30 derniers jours';

  @override
  String get statsRangeLast90Days => '90 derniers jours';

  @override
  String get statsRangeThisYear => 'Cette année';

  @override
  String get statsRangeCustom => 'Plage personnalisée';

  @override
  String get statsEmpty => 'Aucune impression sur cette période';

  @override
  String get statsLoadFailed => 'Impossible de charger les statistiques';

  @override
  String get statsOverview => 'Vue d\'ensemble';

  @override
  String get statsTotalPrints => 'Impressions au total';

  @override
  String get statsPrintTime => 'Temps d\'impression';

  @override
  String get statsFilamentUsed => 'Filament utilisé';

  @override
  String get statsFilamentCost => 'Coût du filament';

  @override
  String get statsEnergyUsed => 'Énergie consommée';

  @override
  String get statsEnergyCost => 'Coût de l\'énergie';

  @override
  String get statsWearCost => 'Coût d\'usure';

  @override
  String get statsTotalCost => 'Coût total';

  @override
  String get statsEnergyWarmingUp =>
      'Les données d\'énergie sont encore en cours de collecte';

  @override
  String get statsSuccessRate => 'Taux de réussite';

  @override
  String statsSuccessful(int count) {
    return 'Réussies : $count';
  }

  @override
  String statsFailed(int count) {
    return 'Échouées : $count';
  }

  @override
  String statsCancelled(int count) {
    return 'Annulées : $count';
  }

  @override
  String get statsAllUsers => 'Tous les utilisateurs';

  @override
  String get statsNoUser => 'Aucun utilisateur (système)';

  @override
  String get statsTimeAccuracy => 'Précision du temps';

  @override
  String get statsTimeAccuracyHint => '100 % = estimation parfaite';

  @override
  String get statsByPrinter => 'Impressions par imprimante';

  @override
  String statsPrintsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impressions',
      one: '$count impression',
    );
    return '$_temp0';
  }

  @override
  String statsHours(String hours) {
    return '$hours h';
  }

  @override
  String statsPrinterFallback(String id) {
    return 'Imprimante #$id';
  }

  @override
  String get statsMetricWeight => 'Poids';

  @override
  String get statsMetricPrints => 'Impressions';

  @override
  String get statsMetricTime => 'Temps';

  @override
  String get statsFailureAnalysis => 'Analyse des échecs';

  @override
  String statsFailedOfTotal(int failed, int total) {
    return '$failed / $total impressions échouées';
  }

  @override
  String get statsTopFailureReasons => 'Principales causes d\'échec';

  @override
  String get statsNoFailures => 'Aucun échec sur cette période';

  @override
  String get statsPrintActivity => 'Activité d\'impression';

  @override
  String get statsHeatmapLess => 'Moins';

  @override
  String get statsHeatmapMore => 'Plus';

  @override
  String get statsRecords => 'Records';

  @override
  String get statsLongestPrint => 'Impression la plus longue';

  @override
  String get statsHeaviestPrint => 'Impression la plus lourde';

  @override
  String get statsMostExpensive => 'Impression la plus coûteuse';

  @override
  String get statsBusiestDay => 'Jour le plus actif';

  @override
  String get statsSuccessStreak => 'Série de réussites';

  @override
  String statsConsecutive(int count) {
    return '$count d\'affilée';
  }

  @override
  String get statsFilamentTrends => 'Tendances du filament';

  @override
  String get statsPeriodFilament => 'Filament de la période';

  @override
  String get statsPeriodCost => 'Coût de la période';

  @override
  String get statsAvgPerPrint => 'Moyenne par impression';

  @override
  String get statsUsageOverTime => 'Utilisation dans le temps';

  @override
  String get statsEnergyOverTime => 'Énergie dans le temps';

  @override
  String get statsMostEnergy => 'Plus grande consommation d\'énergie';

  @override
  String statsKwh(String value) {
    return '$value kWh';
  }

  @override
  String get statsByMaterialTitle => 'Par matériau';

  @override
  String get statsSuccessByMaterial => 'Réussite par matériau';

  @override
  String get statsColorDistribution => 'Répartition des couleurs';

  @override
  String get statsColorShareHint => 'Part du filament utilisé, par poids';

  @override
  String statsColorsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'couleurs',
      one: 'couleur',
    );
    return '$count $_temp0';
  }

  @override
  String statsMoreCount(int count) {
    return '+$count de plus';
  }

  @override
  String get statsPrintDuration => 'Durée d\'impression';

  @override
  String get statsPrintHabits => 'Habitudes d\'impression';

  @override
  String get statsPrintTimeOfDay => 'Heure d\'impression dans la journée';

  @override
  String get aboutMenu => 'À propos';

  @override
  String get aboutTitle => 'À propos';

  @override
  String get aboutTagline =>
      'Client Android natif pour bambuddy — un gestionnaire d\'imprimantes Bambu Lab auto-hébergé.';

  @override
  String appVersionLabel(String version) {
    return 'Application $version';
  }

  @override
  String serverVersionLabel(String version) {
    return 'Serveur $version';
  }

  @override
  String get serverVersionUnknown => 'Version du serveur inconnue';

  @override
  String get aboutLicenseHeader => 'Licence';

  @override
  String get aboutLicenseBody =>
      'Bambuddy est un logiciel libre publié sous la licence GNU Affero General Public License v3.0 (AGPL-3.0). Vous pouvez l\'utiliser, l\'étudier, le partager et le modifier ; si vous exécutez une version modifiée en tant que service réseau, vous devez en fournir le code source à ses utilisateurs.';

  @override
  String get aboutViewLicense => 'Lire la licence AGPL-3.0';

  @override
  String get aboutSourceHeader => 'Code source';

  @override
  String get aboutSourceBody =>
      'Le code source complet est disponible sur GitHub.';

  @override
  String get aboutSourceLink => 'Ouvrir le dépôt du code source';

  @override
  String get aboutThirdParty => 'Licences open source';

  @override
  String get aboutThirdPartySubtitle => 'Licences des bibliothèques incluses';

  @override
  String get fileManagerMenu => 'Gestionnaire de fichiers';

  @override
  String get fileManagerTitle => 'Gestionnaire de fichiers';

  @override
  String get fmRoot => 'Tous les fichiers';

  @override
  String get fmSearchHint => 'Rechercher des fichiers…';

  @override
  String get fmEmpty => 'Ce dossier est vide';

  @override
  String get fmNoMatches => 'Aucun fichier ne correspond à vos filtres';

  @override
  String get fmSortBy => 'Trier par';

  @override
  String get fmSortDateNewest => 'Plus récents d\'abord';

  @override
  String get fmSortDateOldest => 'Plus anciens d\'abord';

  @override
  String get fmSortNameAZ => 'Nom A–Z';

  @override
  String get fmSortNameZA => 'Nom Z–A';

  @override
  String get fmSortSizeLargest => 'Plus volumineux d\'abord';

  @override
  String get fmSortSizeSmallest => 'Moins volumineux d\'abord';

  @override
  String get fmFilterType => 'Type de fichier';

  @override
  String get fmAllTypes => 'Tous les types';

  @override
  String get fmNewFolder => 'Nouveau dossier';

  @override
  String get fmFolderName => 'Nom du dossier';

  @override
  String get fmFileName => 'Nom du fichier';

  @override
  String get fmSave => 'Enregistrer';

  @override
  String get fmRename => 'Renommer';

  @override
  String get fmRenameFolder => 'Renommer le dossier';

  @override
  String get fmRenameFile => 'Renommer le fichier';

  @override
  String get fmRenamed => 'Renommé';

  @override
  String get fmFolderCreated => 'Dossier créé';

  @override
  String get fmDelete => 'Supprimer';

  @override
  String get fmDeleted => 'Déplacé vers la corbeille';

  @override
  String get fmDeleteFile => 'Supprimer le fichier';

  @override
  String fmDeleteFileConfirm(String name) {
    return 'Déplacer « $name » vers la corbeille ?';
  }

  @override
  String get fmDeleteFolder => 'Supprimer le dossier';

  @override
  String fmDeleteFolderConfirm(String name) {
    return 'Supprimer le dossier « $name » et tout son contenu ?';
  }

  @override
  String fmDeleteSelectedConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'fichiers',
      one: 'fichier',
    );
    return 'Déplacer $count $_temp0 vers la corbeille ?';
  }

  @override
  String get fmMoveTo => 'Déplacer vers…';

  @override
  String get fmMoved => 'Déplacé';

  @override
  String fmFolderItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'éléments',
      one: 'élément',
    );
    return '$count $_temp0';
  }

  @override
  String get fmPrint => 'Imprimer';

  @override
  String get fmAddToQueue => 'Ajouter à la file d\'attente';

  @override
  String get fmAddedToQueue => 'Ajouté à la file d\'attente';

  @override
  String fmQueueTargetTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Où imprimer ces $count fichiers ?',
      one: 'Où imprimer ce fichier ?',
    );
    return '$_temp0';
  }

  @override
  String fmQueueCostCenterTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sur quel centre de coûts imputer ces $count impressions ?',
      one: 'Sur quel centre de coûts imputer cette impression ?',
    );
    return '$_temp0';
  }

  @override
  String get fmQueueTargetAuto => 'Modèle indiqué dans le fichier';

  @override
  String get fmQueueTargetAutoHint =>
      'Chaque fichier attend une imprimante du modèle pour lequel il a été découpé';

  @override
  String fmAddedToQueuePartial(int added, int total, String reason) {
    String _temp0 = intl.Intl.pluralLogic(
      added,
      locale: localeName,
      other: '$added fichiers sur $total ajoutés à la file d\'attente.',
      one: '1 fichier sur $total ajouté à la file d\'attente.',
    );
    return '$_temp0 $reason';
  }

  @override
  String get fmQueueErrWrongModel =>
      'Découpage prévu pour un autre modèle d\'imprimante.';

  @override
  String get fmQueueErrNotSliced =>
      'Non découpé : seuls les fichiers G-code peuvent être mis en file d\'attente.';

  @override
  String get fmFileDetails => 'Photos, lien et notes';

  @override
  String get fmPhotosEmpty => 'Pas encore de photo de l\'impression';

  @override
  String get fmPhotoAdd => 'Ajouter une photo';

  @override
  String get fmPhotoFromCamera => 'Prendre une photo';

  @override
  String get fmPhotoFromGallery => 'Choisir dans la galerie';

  @override
  String get fmPhotoFromFiles => 'Choisir dans les fichiers';

  @override
  String get fmPhotoAdded => 'Photo ajoutée';

  @override
  String get fmPhotoDelete => 'Supprimer la photo';

  @override
  String get fmPhotoDeleteConfirm => 'Supprimer cette photo du fichier ?';

  @override
  String get fmPhotoDeleted => 'Photo supprimée';

  @override
  String get fmPhotoErrType =>
      'Seules les photos JPG, PNG ou WebP peuvent être ajoutées.';

  @override
  String get fmPhotoErrTooLarge => 'La photo dépasse 10 Mo.';

  @override
  String get fmPhotoPickFailed =>
      'Impossible d\'ouvrir l\'appareil photo ou le sélecteur.';

  @override
  String get fmLink => 'Lien';

  @override
  String get fmLinkNone => 'Aucun lien';

  @override
  String get fmLinkEdit => 'Modifier le lien';

  @override
  String get fmLinkField => 'Adresse';

  @override
  String get fmLinkSaved => 'Lien enregistré';

  @override
  String get fmLinkErrScheme =>
      'Le lien doit commencer par http:// ou https://.';

  @override
  String get linkOpenFailed => 'Impossible d\'ouvrir le lien.';

  @override
  String get fmSource => 'Importé depuis';

  @override
  String get fmNotes => 'Notes';

  @override
  String get fmNotesNone => 'Aucune note';

  @override
  String get fmNotesEdit => 'Modifier les notes';

  @override
  String get fmNotesSaved => 'Notes enregistrées';

  @override
  String get fmGroupAsVariants => 'Grouper comme versions';

  @override
  String get fmQueueAsVariants =>
      'Mettre en file d\'attente comme une seule tâche';

  @override
  String get fmUngroupVariants => 'Dissocier';

  @override
  String fmVariantsGrouped(int count) {
    return '$count fichiers groupés comme versions';
  }

  @override
  String get fmVariantsUngrouped => 'Versions dissociées';

  @override
  String fmVariantsMemberCount(int count) {
    return 'Versions : $count';
  }

  @override
  String get fmVariantsGone => 'Ce groupe n\'existe plus';

  @override
  String get fmUpload => 'Téléverser un fichier';

  @override
  String get fmAddFiles => 'Ajouter des fichiers';

  @override
  String get fmUploading => 'Téléversement…';

  @override
  String fmUploaded(String name) {
    return 'Téléversement terminé : $name';
  }

  @override
  String get fmUploadFailed => 'Échec du téléversement';

  @override
  String fmSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sélectionnés',
      one: '$count sélectionné',
    );
    return '$_temp0';
  }

  @override
  String fmStatsFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'fichiers',
      one: 'fichier',
    );
    return '$count $_temp0';
  }

  @override
  String fmStatsFolders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'dossiers',
      one: 'dossier',
    );
    return '$count $_temp0';
  }

  @override
  String fmStatsFree(String size) {
    return '$size libres';
  }

  @override
  String get fmTrash => 'Corbeille';

  @override
  String get fmTrashTitle => 'Corbeille';

  @override
  String get fmTrashEmpty => 'La corbeille est vide';

  @override
  String get fmRestore => 'Restaurer';

  @override
  String get fmRestored => 'Restauré';

  @override
  String get fmEmptyTrash => 'Vider la corbeille';

  @override
  String get fmEmptyTrashConfirm =>
      'Supprimer définitivement tous les fichiers de la corbeille ? Cette action est irréversible.';

  @override
  String get fmHardDelete => 'Supprimer définitivement';

  @override
  String fmHardDeleteConfirm(String name) {
    return 'Supprimer définitivement « $name » ? Cette action est irréversible.';
  }

  @override
  String get fmDeletedForever => 'Supprimé définitivement';

  @override
  String get fmTags => 'Étiquettes';

  @override
  String get fmTagsFilterTitle => 'Filtrer par étiquettes';

  @override
  String get fmTagsFilterHint =>
      'Les étiquettes recherchent dans toute la bibliothèque — le dossier actuel est ignoré.';

  @override
  String get fmTagsManage => 'Gérer les étiquettes';

  @override
  String get fmTagsEmpty => 'Aucune étiquette pour l\'instant';

  @override
  String get fmTagsNone => 'Aucune étiquette';

  @override
  String get fmTagsApply => 'Appliquer';

  @override
  String get fmTagNew => 'Nouvelle étiquette';

  @override
  String get fmTagName => 'Nom de l\'étiquette';

  @override
  String get fmTagRename => 'Renommer l\'étiquette';

  @override
  String get fmTagDelete => 'Supprimer l\'étiquette';

  @override
  String fmTagDeleteConfirm(String name) {
    return 'Supprimer l\'étiquette « $name » ? Les fichiers conservent tout le reste — ils perdent uniquement cette étiquette.';
  }

  @override
  String get fmTagCreated => 'Étiquette créée';

  @override
  String get fmTagDeleted => 'Étiquette supprimée';

  @override
  String get fmTagExists => 'Une étiquette portant ce nom existe déjà';

  @override
  String get fmTagsSaved => 'Étiquettes mises à jour';

  @override
  String fmTagsPartial(int count, int total) {
    return '$count sur $total fichiers mis à jour — vous n\'avez pas l\'autorisation de modifier le reste';
  }

  @override
  String fmTagsBulkTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'fichiers',
      one: 'fichier',
    );
    return 'Étiqueter $count $_temp0';
  }

  @override
  String get fmTagsAdd => 'Ajouter';

  @override
  String get fmTagsRemove => 'Retirer';

  @override
  String get fmTagsReplace => 'Remplacer';

  @override
  String fmTagsReplaceConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'fichiers',
      one: 'fichier',
    );
    return 'Remplacer toutes les étiquettes de $count $_temp0 par celles sélectionnées ?';
  }

  @override
  String get fmTagsPickSome => 'Sélectionnez au moins une étiquette';

  @override
  String get makerworldTitle => 'MakerWorld';

  @override
  String get modelSourcesTitle => 'Sources de modèles';

  @override
  String get manyfoldTitle => 'Manyfold';

  @override
  String get mfDescription =>
      'Parcourez et recherchez votre bibliothèque Manyfold, puis importez ses fichiers pour les trancher et les imprimer.';

  @override
  String get mfNotConnectedTitle => 'Manyfold n\'est pas connecté';

  @override
  String get mfNotConnectedBody =>
      'Demandez à un administrateur de connecter votre bibliothèque Manyfold.';

  @override
  String get mfConnectionTitle => 'Connexion à Manyfold';

  @override
  String get mfConnectionHelp =>
      'Dans Manyfold, ouvrez Paramètres → API et créez une application avec les autorisations « public » et « read ». Saisissez ici son identifiant client et son secret. Bambuddy voit les modèles visibles par le propriétaire de l\'application.';

  @override
  String get mfUrl => 'URL de Manyfold';

  @override
  String get mfUrlPlaceholder => 'http://192.168.1.10:3214';

  @override
  String get mfClientId => 'Identifiant client';

  @override
  String get mfClientSecret => 'Secret client';

  @override
  String get mfClientSecretStored =>
      'Enregistré. Laissez vide pour le conserver.';

  @override
  String get mfTest => 'Tester la connexion';

  @override
  String get mfSave => 'Enregistrer';

  @override
  String get mfSaved => 'Paramètres enregistrés';

  @override
  String mfTestOk(int count) {
    return 'Connecté. Modèles visibles par Bambuddy : $count';
  }

  @override
  String get mfDisconnect => 'Déconnecter';

  @override
  String get mfDisconnectTitle => 'Déconnecter Manyfold ?';

  @override
  String get mfDisconnectBody =>
      'Bambuddy oublie l\'URL, l\'identifiant client et le secret de Manyfold. Les fichiers importés restent dans votre bibliothèque.';

  @override
  String get mfDisconnected => 'Manyfold déconnecté';

  @override
  String get mfEditConnection => 'Connexion';

  @override
  String get mfSearchPlaceholder => 'Rechercher des modèles';

  @override
  String mfModelCount(int count) {
    return 'Modèles : $count';
  }

  @override
  String get mfNoModels => 'Aucun modèle trouvé.';

  @override
  String get mfPrevious => 'Précédent';

  @override
  String get mfNext => 'Suivant';

  @override
  String mfPage(int page) {
    return 'Page $page';
  }

  @override
  String get mfOpenInManyfold => 'Ouvrir dans Manyfold';

  @override
  String get mfLicense => 'Licence';

  @override
  String get mfFiles => 'Fichiers';

  @override
  String get mfNoFiles => 'Ce modèle n\'a aucun fichier.';

  @override
  String get mfImportTo => 'Importer dans';

  @override
  String get mfFolderAuto => 'Dossier « Manyfold »';

  @override
  String get mfImport => 'Importer';

  @override
  String get mfImporting => 'Importation…';

  @override
  String mfImported(String filename) {
    return '$filename importé';
  }

  @override
  String get mfAlreadyInLibrary => 'Déjà dans votre bibliothèque';

  @override
  String get mfInLibrary => 'Dans la bibliothèque';

  @override
  String get mfShowInLibrary => 'Afficher dans la bibliothèque';

  @override
  String get mfNotImportable =>
      'Bambuddy ne peut ni trancher ni imprimer ce type de fichier';

  @override
  String get mfSelectAll => 'Tout sélectionner';

  @override
  String mfSelectFile(String name) {
    return 'Sélectionner $name';
  }

  @override
  String mfImportSelected(int count) {
    return 'Importer la sélection ($count)';
  }

  @override
  String get mfImportAll => 'Tout importer';

  @override
  String mfImportProgress(int current, int total) {
    return 'Importation $current/$total';
  }

  @override
  String mfBulkDone(int imported, int existing, int failed) {
    return 'Importés : $imported · déjà dans la bibliothèque : $existing · échecs : $failed';
  }

  @override
  String mfBulkFailed(String names, String reason) {
    return 'Non importés : $names. $reason';
  }

  @override
  String get mfBulkNothing =>
      'Rien à importer : tous les fichiers imprimables sont déjà dans votre bibliothèque.';

  @override
  String mfSelectModel(String name) {
    return 'Sélectionner $name';
  }

  @override
  String get mfSelectPage => 'Sélectionner la page';

  @override
  String mfModelsSelected(int count) {
    return 'Modèles sélectionnés : $count';
  }

  @override
  String get mfImportModels => 'Importer leurs fichiers';

  @override
  String get mfClearSelection => 'Effacer la sélection';

  @override
  String mfCollectProgress(int current, int total) {
    return 'Lecture des modèles $current/$total';
  }

  @override
  String mfModelsUnreadable(String names) {
    return 'Lecture impossible : $names';
  }

  @override
  String get mfErrNotConfigured => 'Manyfold n\'est pas connecté.';

  @override
  String get mfErrCredentials =>
      'Manyfold n\'a pas accepté l\'identifiant client ou le secret.';

  @override
  String get mfErrScope =>
      'L\'application Manyfold a besoin de l\'autorisation « read ». Modifiez-la dans Manyfold sous Paramètres → API.';

  @override
  String get mfErrRateLimited =>
      'Manyfold limite les connexions. Réessayez dans quelques minutes.';

  @override
  String get mfErrUnreachable =>
      'Bambuddy ne parvient pas à joindre Manyfold. Vérifiez l\'URL et que Manyfold fonctionne.';

  @override
  String get mfErrForbidden =>
      'Manyfold a refusé l\'accès. Vérifiez que le propriétaire de l\'application peut voir ce modèle.';

  @override
  String get mfErrNotFound => 'Manyfold ne trouve pas ce modèle ou ce fichier.';

  @override
  String get mfErrTooLarge => 'Le fichier dépasse 200 Mo.';

  @override
  String get mfErrNotImportable =>
      'Seuls les fichiers 3MF, STL et STEP peuvent être importés.';

  @override
  String get mfErrBadUrl =>
      'Saisissez l\'URL de Manyfold en commençant par http:// ou https://.';

  @override
  String get mfErrSecretRequired => 'Saisissez le secret client.';

  @override
  String get mfErrFailed => 'Manyfold a répondu par une erreur.';

  @override
  String get mwUrlHint =>
      'https://makerworld.com/en/models/… ou tout lien MakerWorld';

  @override
  String get mwResolve => 'Résoudre';

  @override
  String get mwEnterUrl => 'Saisissez une URL MakerWorld';

  @override
  String get mwUntitledModel => 'Modèle sans titre';

  @override
  String mwPlatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plateaux',
      one: '1 plateau',
      zero: 'Aucun plateau',
    );
    return '$_temp0';
  }

  @override
  String get mwNoPlates => 'Aucun plateau trouvé pour ce modèle.';

  @override
  String get mwImport => 'Importer';

  @override
  String mwShowAllPlates(int count) {
    return 'Afficher les $count plateaux';
  }

  @override
  String get mwShowLess => 'Afficher moins';

  @override
  String get mwInLibrary => 'Dans la bibliothèque';

  @override
  String get mwImported => 'Importé dans votre bibliothèque';

  @override
  String get mwAlreadyInLibrary => 'Déjà dans votre bibliothèque';

  @override
  String get mwViewInFiles => 'Ouvrir les fichiers';

  @override
  String get mwRecentImports => 'Importations récentes';

  @override
  String get mwNoRecent => 'Aucune importation récente pour l\'instant';

  @override
  String get mwOpenOnMakerworld => 'Ouvrir sur MakerWorld';

  @override
  String get mwLoginRequired =>
      'Connectez-vous à votre compte Bambu Cloud pour télécharger des modèles MakerWorld.';

  @override
  String get cloudAccountMenu => 'Compte Bambu Cloud';

  @override
  String get cloudAccountTitle => 'Bambu Cloud';

  @override
  String get cloudCredsNote =>
      'Connectez-vous avec votre compte Bambu Lab. Ces identifiants sont uniquement utilisés pour télécharger des modèles depuis MakerWorld.';

  @override
  String get cloudEmail => 'E-mail';

  @override
  String get cloudPassword => 'Mot de passe';

  @override
  String get cloudShowPassword => 'Afficher le mot de passe';

  @override
  String get cloudHidePassword => 'Masquer le mot de passe';

  @override
  String get cloudRegionGlobal => 'Global';

  @override
  String get cloudRegionChina => 'Chine';

  @override
  String get cloudSignIn => 'Se connecter';

  @override
  String get cloudSignOut => 'Se déconnecter';

  @override
  String get cloudSignedIn => 'Connecté';

  @override
  String get cloudSignedInOk => 'Connecté à Bambu Cloud';

  @override
  String get cloudSignInFailed => 'Échec de la connexion';

  @override
  String get cloudFillCredentials =>
      'Saisissez votre e-mail et votre mot de passe';

  @override
  String get cloudVerify => 'Vérifier';

  @override
  String get cloudVerificationCode => 'Code de vérification';

  @override
  String get cloudVerificationPrompt =>
      'Saisissez le code de vérification pour finaliser la connexion.';

  @override
  String get cloudEnterCode => 'Saisissez le code de vérification';

  @override
  String get swatchCodesMenu => 'Codes d\'échantillons';

  @override
  String get swatchCodesTitle => 'Codes d\'échantillons';

  @override
  String get swatchSearchHint => 'Rechercher par code ou par nom';

  @override
  String get swatchSectionCodes => 'Codes';

  @override
  String get swatchSectionUncoded => 'Filaments de l\'inventaire sans code';

  @override
  String get swatchNoCodes => 'Aucun code d\'échantillon pour l\'instant';

  @override
  String get swatchNoCodesHint =>
      'Créez un code pour étiqueter un échantillon de filament.';

  @override
  String swatchNoMatch(String query) {
    return 'Aucun code ne correspond à « $query »';
  }

  @override
  String get swatchAllCoded =>
      'Tous les filaments de l\'inventaire ont un code';

  @override
  String get swatchNewCode => 'Nouveau code';

  @override
  String get swatchGenerate => 'Générer';

  @override
  String get swatchGenerateCode => 'Générer un code';

  @override
  String get swatchExists => 'Ce filament a déjà un code';

  @override
  String swatchCreatedSnack(String code) {
    return 'Code $code créé';
  }

  @override
  String swatchUpdatedSnack(String code) {
    return 'Code $code mis à jour';
  }

  @override
  String swatchCopied(String code) {
    return '$code copié';
  }

  @override
  String get swatchDelete => 'Supprimer';

  @override
  String get swatchDeleteTitle => 'Supprimer le code ?';

  @override
  String swatchDeleteBody(String code, String name) {
    return 'Le code $code pour $name sera supprimé.';
  }

  @override
  String get swatchExport => 'Exporter';

  @override
  String get swatchImport => 'Importer';

  @override
  String get swatchExportEmpty => 'Aucun code à exporter';

  @override
  String swatchExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count codes exportés',
      one: '1 code exporté',
    );
    return '$_temp0';
  }

  @override
  String get swatchExportFailed => 'Échec de l\'exportation';

  @override
  String get swatchImportTitle => 'Importer les codes ?';

  @override
  String swatchImportWarning(int existing, int incoming) {
    return 'Cette opération remplace les $existing codes existants par les $incoming codes du fichier. Cette action est irréversible.';
  }

  @override
  String get swatchImportConfirm => 'Tout remplacer';

  @override
  String swatchImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count codes importés',
      one: '1 code importé',
    );
    return '$_temp0';
  }

  @override
  String get swatchImportFailed => 'Impossible de lire ce fichier';

  @override
  String get swatchImportEmpty => 'Aucun code trouvé dans le fichier';

  @override
  String get swatchFormTitle => 'Nouveau code d\'échantillon';

  @override
  String get swatchEditTitle => 'Modifier le code';

  @override
  String get swatchSave => 'Enregistrer';

  @override
  String get swatchRegenerate => 'Régénérer';

  @override
  String get swatchFieldCode => 'Code';

  @override
  String get swatchCodeInvalid =>
      'Utilisez 6 caractères : chiffres et lettres, sans 0, 1, I, L ni O';

  @override
  String get swatchCodeTaken => 'Ce code est déjà utilisé';

  @override
  String get swatchFieldBrand => 'Fabricant';

  @override
  String get swatchFieldMaterial => 'Matériau';

  @override
  String get swatchFieldVariant => 'Variante';

  @override
  String get swatchFieldColor => 'Couleur';

  @override
  String get swatchFieldHex => 'Code couleur hex';

  @override
  String get swatchMaterialRequired => 'Le matériau est obligatoire';

  @override
  String get swatchNoCatalogColors =>
      'Aucune couleur disponible dans le catalogue. Saisissez manuellement un nom de couleur et son code hex.';

  @override
  String get projectsMenu => 'Projets';

  @override
  String get projectsTitle => 'Projets';

  @override
  String get projectsEmpty => 'Aucun projet pour l\'instant';

  @override
  String get projectsFilterAll => 'Tous';

  @override
  String get projectCreate => 'Nouveau projet';

  @override
  String get projectEdit => 'Modifier le projet';

  @override
  String get projectDelete => 'Supprimer';

  @override
  String get projectDeleteTitle => 'Supprimer le projet ?';

  @override
  String projectDeleteBody(String name) {
    return '« $name » sera supprimé. Les impressions associées resteront dans les archives.';
  }

  @override
  String get projectDeleted => 'Projet supprimé';

  @override
  String get projectSaved => 'Projet enregistré';

  @override
  String get projectName => 'Nom';

  @override
  String get projectNameRequired => 'Le nom est obligatoire';

  @override
  String get projectDescription => 'Description';

  @override
  String get projectNotes => 'Notes';

  @override
  String get projectStatus => 'Statut';

  @override
  String get projectPriority => 'Priorité';

  @override
  String get projectColor => 'Couleur';

  @override
  String get projectDueDate => 'Date d\'échéance';

  @override
  String get projectDueDateClear => 'Effacer';

  @override
  String get projectBudget => 'Budget';

  @override
  String get projectTargetCount => 'Plateaux cibles';

  @override
  String get projectTargetPartsCount => 'Pièces cibles';

  @override
  String get projectTargetSets => 'Ensembles cibles';

  @override
  String get projectTargetSetsHint =>
      'Nombre de fois où chaque fichier du projet doit être imprimé';

  @override
  String get projectTags => 'Étiquettes (séparées par des virgules)';

  @override
  String get projectUrl => 'Lien';

  @override
  String get projectParent => 'Projet parent';

  @override
  String get projectParentNone => 'Aucun';

  @override
  String get projectSave => 'Enregistrer';

  @override
  String get projectStatusPlanning => 'Planification';

  @override
  String get projectStatusActive => 'Actif';

  @override
  String get projectStatusOnHold => 'En attente';

  @override
  String get projectStatusCompleted => 'Terminé';

  @override
  String get projectStatusArchived => 'Archivé';

  @override
  String get projectPriorityLow => 'Basse';

  @override
  String get projectPriorityNormal => 'Normale';

  @override
  String get projectPriorityHigh => 'Haute';

  @override
  String get projectPriorityUrgent => 'Urgente';

  @override
  String get projectTabBom => 'BOM';

  @override
  String get projectTabTimeline => 'Chronologie';

  @override
  String get projectTabFiles => 'Fichiers';

  @override
  String get projectTabAttachments => 'Pièces jointes';

  @override
  String get projectStatProgress => 'Progression';

  @override
  String get projectStatPartsProgress => 'Pièces';

  @override
  String get projectStatSets => 'Ensembles complets';

  @override
  String projectSetsOfTarget(int done, int target) {
    return '$done sur $target';
  }

  @override
  String get projectStatPrints => 'Plateaux';

  @override
  String get projectStatCompleted => 'Terminés';

  @override
  String get projectStatFailed => 'Échoués';

  @override
  String get projectStatQueued => 'En file d\'attente';

  @override
  String get projectStatPrintTime => 'Temps d\'impression';

  @override
  String get projectStatFilament => 'Filament';

  @override
  String get projectStatCost => 'Coût estimé';

  @override
  String get projectStatEnergy => 'Énergie';

  @override
  String get projectStatBom => 'BOM';

  @override
  String get projectChildren => 'Sous-projets';

  @override
  String projectDueOn(String date) {
    return 'Échéance le $date';
  }

  @override
  String get projectAddArchives => 'Ajouter des archives';

  @override
  String get archiveAddToProject => 'Ajouter au projet';

  @override
  String get projectArchivesAdded => 'Ajouté au projet';

  @override
  String get projectPickTitle => 'Sélectionner un projet';

  @override
  String get projectBomEmpty => 'Aucun élément dans la BOM';

  @override
  String get bomAdd => 'Ajouter un élément';

  @override
  String get bomEditTitle => 'Modifier l\'élément';

  @override
  String get bomAddTitle => 'Nouvel élément';

  @override
  String get bomName => 'Nom';

  @override
  String get bomQtyNeeded => 'Quantité';

  @override
  String get bomUnitPrice => 'Prix unitaire';

  @override
  String get bomSourcingUrl => 'URL d\'approvisionnement';

  @override
  String get bomRemarks => 'Remarques';

  @override
  String get bomDelete => 'Supprimer l\'élément';

  @override
  String get projectTimelineEmpty => 'Aucun événement pour l\'instant';

  @override
  String get projectAttachmentsEmpty => 'Aucune pièce jointe';

  @override
  String get projectFilesEmpty => 'Aucun fichier imprimable';

  @override
  String get projectAttachmentUpload => 'Téléverser un fichier';

  @override
  String get projectAttachmentDownload => 'Télécharger';

  @override
  String get projectAttachmentDelete => 'Supprimer';

  @override
  String get projectAttachmentDeleted => 'Pièce jointe supprimée';

  @override
  String get projectAttachmentUploaded => 'Pièce jointe téléversée';

  @override
  String projectFileSaved(String path) {
    return 'Enregistré dans $path';
  }

  @override
  String get projectDownloadFailed => 'Échec du téléchargement';

  @override
  String get projectCoverUpload => 'Définir l\'image de couverture';

  @override
  String get projectCoverDelete => 'Supprimer l\'image de couverture';

  @override
  String get projectCoverUpdated => 'Couverture mise à jour';

  @override
  String get projectCoverRemoved => 'Couverture supprimée';

  @override
  String get projectMenuExport => 'Exporter';

  @override
  String get projectMenuCreateTemplate => 'Enregistrer comme modèle';

  @override
  String get projectMenuImport => 'Importer un projet';

  @override
  String get projectFromTemplate => 'Créer à partir d\'un modèle';

  @override
  String projectExported(String path) {
    return 'Exporté vers $path';
  }

  @override
  String get projectTemplateCreated => 'Modèle créé';

  @override
  String get projectImported => 'Projet importé';

  @override
  String get projectImportFailed => 'Échec de l\'importation';

  @override
  String get projectUploading => 'Téléversement…';

  @override
  String get projectLinkFolder => 'Lier un dossier';

  @override
  String get projectNoFoldersToLink => 'Aucun dossier disponible à lier';

  @override
  String get projectUnlinkFolder => 'Délier le dossier';

  @override
  String get projectFolderLinked => 'Dossier lié';

  @override
  String get projectFolderUnlinked => 'Dossier délié';

  @override
  String get projectNotesEmpty => 'Aucune note pour l\'instant';

  @override
  String projectFolderFileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers',
      one: '$count fichier',
    );
    return '$_temp0';
  }

  @override
  String projectRemainingShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count restants',
      one: '$count restant',
    );
    return '$_temp0';
  }

  @override
  String get sliceAction => 'Découper';

  @override
  String get sliceTitle => 'Découper le fichier';

  @override
  String get slicePrinter => 'Imprimante';

  @override
  String get sliceProcess => 'Processus / Qualité';

  @override
  String get sliceBedType => 'Type de plaque';

  @override
  String get sliceBedDefault => 'Par défaut (du préréglage)';

  @override
  String get sliceFilament => 'Filament';

  @override
  String sliceFilamentNumbered(String n) {
    return 'Filament $n';
  }

  @override
  String get sliceAutoOrient => 'Orientation automatique';

  @override
  String get sliceAutoOrientHint =>
      'Oriente chaque objet sur sa face d\'impression optimale.';

  @override
  String get sliceAutoArrange => 'Disposition automatique';

  @override
  String get sliceAutoArrangeHint => 'Réorganise les objets sur le plateau.';

  @override
  String sliceDesignedFor(String printer) {
    return 'Ce fichier est conçu pour $printer';
  }

  @override
  String get sliceUseDesignedPrinter => 'Changer';

  @override
  String get sliceAsDesigned => 'Utiliser les paramètres d\'origine du fichier';

  @override
  String get sliceAsDesignedHint =>
      'Les paramètres du créateur au lieu des préréglages ci-dessus.';

  @override
  String get sliceAsDesignedInactive => 'Non utilisé — défini par le fichier';

  @override
  String get sliceFilamentUnused => 'Non utilisé sur ce plateau';

  @override
  String get processSettingsTitle => 'Paramètres du processus';

  @override
  String get sliceProcessSettingsNeedsProcess =>
      'Choisissez d\'abord un préréglage de processus';

  @override
  String get sliceProcessSettingsUnchanged => 'Préréglage utilisé tel quel';

  @override
  String sliceProcessSettingsChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count modifiés',
      one: '$count modifié',
    );
    return '$_temp0';
  }

  @override
  String get processSettingsModeSimple => 'Simple';

  @override
  String get processSettingsModeAdvanced => 'Avancé';

  @override
  String get processSettingsModeExpert => 'Expert';

  @override
  String get processSettingsSearchHint => 'Rechercher des paramètres';

  @override
  String get processSettingsNoMatches =>
      'Aucun paramètre ne correspond à cette recherche.';

  @override
  String get processSettingsRevert => 'Rétablir la valeur du préréglage';

  @override
  String processSettingsRevertAll(int count) {
    return 'Rétablir $count';
  }

  @override
  String processSettingsOutOfRange(String range) {
    return 'Le slicer accepte $range';
  }

  @override
  String get processSettingsDisabledHint =>
      'Le slicer ignore ce paramètre avec vos réglages actuels.';

  @override
  String get processSettingsUnavailable =>
      'Ce serveur ne peut pas indiquer les paramètres de processus pour le préréglage sélectionné.';

  @override
  String get processSettingsDefaultsOutdatedSidecar =>
      'Valeurs par défaut du slicer affichées : votre sidecar de slicer est antérieur à cette fonctionnalité et ne peut pas lire les valeurs du préréglage. Mettez à jour l\'image du sidecar pour les afficher. Tout ce que vous ne modifiez pas continuera d\'utiliser le préréglage.';

  @override
  String get processSettingsDefaultsNotConfigured =>
      'Valeurs par défaut du slicer affichées : aucun sidecar de slicer n\'est configuré, les valeurs du préréglage ne peuvent donc pas être lues. Tout ce que vous ne modifiez pas continuera d\'utiliser le préréglage.';

  @override
  String get processSettingsDefaultsSidecarUnavailable =>
      'Valeurs par défaut du slicer affichées : le sidecar du slicer n\'a pas répondu, les valeurs du préréglage ne peuvent donc pas être lues. Tout ce que vous ne modifiez pas continuera d\'utiliser le préréglage.';

  @override
  String get processSettingsDefaultsUnavailable =>
      'Valeurs par défaut du slicer affichées : les valeurs du préréglage sélectionné n\'ont pas pu être lues. Tout ce que vous ne modifiez pas continuera d\'utiliser le préréglage.';

  @override
  String get processSettingsFilamentDefault =>
      'Par défaut (le filament de la zone)';

  @override
  String processSettingsFilamentSlot(String slot, String name) {
    return '$slot : $name';
  }

  @override
  String processSettingsFilamentSlotMissing(String slot) {
    return 'Emplacement $slot — ce fichier ne comporte aucun emplacement de ce type';
  }

  @override
  String get sliceSelect => 'Appuyer pour sélectionner';

  @override
  String get sliceStart => 'Découper';

  @override
  String get sliceShowAll => 'Tout';

  @override
  String get sliceSearchHint => 'Rechercher des préréglages';

  @override
  String get sliceOnlyOnline => 'Uniquement les imprimantes en ligne';

  @override
  String get sliceOnlyOnlineHint =>
      'Profils d\'imprimante des modèles connectés en ce moment, pour toutes les tailles de buse.';

  @override
  String get sliceOnlyLoaded => 'Uniquement les bobines chargées';

  @override
  String get sliceOnlyLoadedHint =>
      'Profils de filament des bobines dans les imprimantes connectées du modèle choisi. Un profil choisi par vous est conservé.';

  @override
  String get sliceNoneOnline =>
      'Aucune imprimante n\'est en ligne, tous les profils sont donc affichés.';

  @override
  String get sliceNoneLoaded =>
      'Aucune bobine chargée n\'a de profil pour cette imprimante, tous les profils de filament sont donc affichés.';

  @override
  String get sliceLoadedNoneOfModel =>
      'Aucune imprimante de ce modèle n\'est en ligne.';

  @override
  String get sliceLoadedNothing => 'Ni AMS ni bobine externe.';

  @override
  String get sliceSpoolUnidentified => 'Bobine non identifiée';

  @override
  String get sliceSpoolEmpty => 'Vide';

  @override
  String sliceAllPlates(int count) {
    return 'Découper les $count plateaux';
  }

  @override
  String get sliceAllPlatesHint =>
      'Tous les plateaux dans un seul fichier. Les filaments couvrent chaque emplacement du projet.';

  @override
  String get sliceTabSpools => 'Bobines';

  @override
  String get sliceTabProfiles => 'Profils';

  @override
  String sliceNeedsMaterial(String material) {
    return 'Le plateau demande : $material';
  }

  @override
  String get sliceFilterPrinter => 'Imprimante';

  @override
  String get sliceFilterMaterial => 'Matériau';

  @override
  String get sliceFilterBrand => 'Fabricant';

  @override
  String sliceProfilesShown(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total profils',
      one: '1 profil',
    );
    return '$shown sur $_temp0';
  }

  @override
  String get sliceSpoolsUnavailable => 'Indisponibles :';

  @override
  String sliceSpoolFrom(String source) {
    return 'D\'une bobine · $source';
  }

  @override
  String get sliceSpoolNoProfileShort => 'aucun profil';

  @override
  String get sliceOwnedEmpty =>
      'Aucun préréglage correspondant pour votre imprimante et vos filaments. Activez « Tout » pour parcourir le catalogue complet.';

  @override
  String get sliceNoPresets => 'Aucun préréglage disponible';

  @override
  String get sliceInProgress => 'Découpage en cours…';

  @override
  String get sliceDone => 'Découpage terminé';

  @override
  String get sliceFailed => 'Échec du découpage';

  @override
  String get sliceExternalFallback =>
      'Enregistré dans la bibliothèque du serveur — le dossier du fichier n\'a pas pu l\'accueillir.';

  @override
  String get sliceExternalReadonly =>
      'Ce dossier est configuré en lecture seule.';

  @override
  String get sliceExternalNoPath =>
      'Aucun chemin n\'est configuré pour ce dossier.';

  @override
  String get sliceExternalUnreachable =>
      'Le chemin de ce dossier n\'est pas accessible pour le moment.';

  @override
  String get sliceExternalNotWritable =>
      'Le serveur ne peut pas écrire dans ce dossier.';

  @override
  String get sliceExternalInvalidName =>
      'Ce dossier n\'a pas accepté le nom du fichier.';

  @override
  String get sliceClose => 'Fermer';

  @override
  String sliceResultTime(String time) {
    return 'Temps estimé : $time';
  }

  @override
  String get sliceRefusedStep =>
      'Les fichiers STEP ne peuvent pas être découpés. Exportez d\'abord le modèle au format STL ou 3MF depuis votre logiciel de CAO.';

  @override
  String get sliceRefusedFormat =>
      'Le fichier source doit être un STL ou un 3MF.';

  @override
  String get sliceRefusedNoSource =>
      'Cette archive n\'a conservé que le G-code imprimé, pas le modèle — il n\'y a rien à redécouper.';

  @override
  String sliceResultFilament(String grams) {
    return 'Filament : $grams g';
  }

  @override
  String get sliceTierLocal => 'Préréglage local';

  @override
  String get sliceTierCloud => 'Bambu Cloud';

  @override
  String get sliceTierOrcaCloud => 'Orca Cloud';

  @override
  String get sliceTierStandard => 'Intégré';

  @override
  String get pipelineSection => 'Pipeline';

  @override
  String get pipelineApply => 'Appliquer le pipeline…';

  @override
  String get pipelineApplyEmpty => 'Aucun pipeline enregistré';

  @override
  String pipelineApplied(String name) {
    return '« $name » appliqué';
  }

  @override
  String get pipelineSaveAs => 'Enregistrer comme pipeline';

  @override
  String get pipelineNameHint => 'Nom du pipeline';

  @override
  String get pipelineSaveConfirm => 'Enregistrer';

  @override
  String get pipelineSaved => 'Pipeline enregistré';

  @override
  String get pipelineSaveHint =>
      'L\'imprimante, le processus, les filaments et le plateau ci-dessus, réunis sous un nom réutilisable pour le prochain fichier.';

  @override
  String get pipelinesMenu => 'Pipelines';

  @override
  String get pipelinesTitle => 'Pipelines';

  @override
  String get pipelinesEmpty => 'Aucun pipeline pour l\'instant';

  @override
  String get pipelinesEmptyHint =>
      'Enregistrez-en un depuis le formulaire de découpage : imprimante, processus, filaments et plateau regroupés pour les réappliquer en un seul geste.';

  @override
  String pipelineFilamentsCount(int count) {
    return 'Filaments ($count)';
  }

  @override
  String get pipelineHistory => 'Historique des exécutions';

  @override
  String get pipelineCardActions => 'Actions du pipeline';

  @override
  String pipelineSlotNumbered(int n) {
    return 'Filament $n';
  }

  @override
  String get pipelineBed => 'Plaque';

  @override
  String get pipelinePresetGone => 'Plus disponible dans le catalogue';

  @override
  String get pipelineNeedsTarget =>
      'Définissez une cible avant de lancer ce pipeline.';

  @override
  String get pipelineNoTargetChip => 'Aucune cible';

  @override
  String get pipelineEditTitle => 'Modifier le pipeline';

  @override
  String get pipelineDescriptionHint => 'Description (facultatif)';

  @override
  String get pipelineTargetType => 'Cible';

  @override
  String get pipelineTargetSpecific => 'Une imprimante';

  @override
  String get pipelineTargetClass => 'Modèle d\'imprimante';

  @override
  String get pipelineTargetPickPrinter => 'Choisir une imprimante';

  @override
  String get pipelineTargetPickClass => 'Choisir un modèle';

  @override
  String get pipelineTargetNone => '— aucune cible —';

  @override
  String pipelineTargetPrinterGone(int id) {
    return 'Imprimante #$id (disparue)';
  }

  @override
  String get pipelineFanout => 'Répartition des exemplaires';

  @override
  String get pipelineFanoutMaxParallel =>
      'Parallélisme maximal — sur toute imprimante compatible inactive';

  @override
  String get pipelineFanoutRoundRobin =>
      'Tour de rôle (round-robin) — alterne entre les imprimantes éligibles';

  @override
  String get pipelineFanoutFillOneFirst =>
      'Remplir une imprimante d\'abord — tous les exemplaires sur la même';

  @override
  String get pipelineDelete => 'Supprimer le pipeline';

  @override
  String pipelineDeleteConfirm(String name) {
    return 'Supprimer « $name » ? Les exécutions déjà effectuées conserveront leur nom.';
  }

  @override
  String get pipelineDeleted => 'Pipeline supprimé';

  @override
  String get pipelineRun => 'Lancer';

  @override
  String get pipelineRunCopies => 'Exemplaires';

  @override
  String get pipelineRunStart => 'Démarrer';

  @override
  String get pipelineRunStarted => 'Exécution lancée';

  @override
  String get pipelineRunAnyway => 'Lancer quand même';

  @override
  String pipelineRunMaxCopies(int max) {
    return 'Ce serveur autorise au maximum $max.';
  }

  @override
  String get pipelineEligibilityOk => 'Prêt à être lancé.';

  @override
  String pipelineEligibilityClassCount(int ok, int total) {
    return '$ok sur $total imprimantes prêtes';
  }

  @override
  String get pipelineEligibilityBlocked =>
      'Aucune imprimante ne peut prendre cette exécution pour le moment.';

  @override
  String get pipelineEligibilityAdvisory => 'À vérifier avant de lancer.';

  @override
  String get pipelineIssuePrinterNotSet =>
      'Ce pipeline n\'a pas d\'imprimante cible.';

  @override
  String get pipelineIssuePrinterNotFound =>
      'L\'imprimante cible n\'existe plus.';

  @override
  String get pipelineIssuePrinterDisabled =>
      'L\'imprimante cible est désactivée dans bambuddy.';

  @override
  String get pipelineIssuePrinterOffline =>
      'L\'imprimante cible est hors ligne.';

  @override
  String get pipelineIssueFilamentType => 'Type de filament chargé incorrect.';

  @override
  String get pipelineIssueFilamentColor =>
      'Le filament chargé est d\'une couleur différente.';

  @override
  String get pipelineIssueAmsSlotMissing =>
      'L\'AMS a moins d\'emplacements que ce que requiert ce pipeline.';

  @override
  String get pipelineIssueFilamentUnverified =>
      'Ce préréglage de filament ne peut pas être vérifié d\'ici — vérifiez-le vous-même.';

  @override
  String get pipelineIssueNoClassMatches =>
      'Aucune imprimante de ce modèle n\'est installée.';

  @override
  String get pipelineIssueClassNotSet =>
      'Ce pipeline n\'a aucun modèle d\'imprimante défini.';

  @override
  String pipelineIssueSlot(int n) {
    return 'Emplacement $n';
  }

  @override
  String pipelineIssueWantedGot(String expected, String actual) {
    return 'attendu : $expected, chargé : $actual';
  }

  @override
  String pipelineIssueWanted(String expected) {
    return 'attendu : $expected';
  }

  @override
  String get pipelineRunsTitle => 'Exécutions du pipeline';

  @override
  String get pipelineRunsEmpty => 'Aucune exécution pour l\'instant';

  @override
  String get pipelineRunsNoneMatch =>
      'Aucune exécution ne correspond à ces filtres';

  @override
  String get pipelineRunsFilter => 'Filtrer les exécutions';

  @override
  String get copiesLess => 'Un exemplaire de moins';

  @override
  String get copiesMore => 'Un exemplaire de plus';

  @override
  String get pipelineEligible => 'Prêt';

  @override
  String get pipelineIneligible => 'Non prêt';

  @override
  String pipelineRunsFilterActive(int count) {
    return 'Filtrer les exécutions ($count actifs)';
  }

  @override
  String get pipelineRunsFilterAny => 'Tous';

  @override
  String get pipelineRunsFilterStatus => 'Statut';

  @override
  String get pipelineRunsFilterStatusHint =>
      'Le filtre porte sur le dernier statut enregistré : une exécution peut donc encore correspondre à l\'étape précédant celle où elle se trouve.';

  @override
  String get pipelineRunsFilterTarget => 'Cible';

  @override
  String get pipelineRunsFilterTargetHint =>
      'Là où pointe le pipeline actuellement — changer sa cible déplace tout son historique.';

  @override
  String get pipelineRunsFilterPipelineHint =>
      'Les exécutions d\'un pipeline supprimé ne peuvent pas être filtrées.';

  @override
  String get pipelineRunsFilterClear => 'Effacer les filtres';

  @override
  String get pipelineRunsLoadMore => 'Charger plus';

  @override
  String pipelineRunsShowingAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tous les $count affichés',
      one: '$count affiché',
    );
    return '$_temp0';
  }

  @override
  String get pipelineRunsDone => 'Terminé';

  @override
  String get pipelineRunsClear => 'Effacer les terminées';

  @override
  String pipelineRunsCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count supprimées',
      one: '$count supprimée',
    );
    return '$_temp0';
  }

  @override
  String get pipelineRunsClearConfirm =>
      'Supprimer de cette liste toutes les exécutions terminées ?';

  @override
  String pipelineRunCopiesProgress(int done, int total) {
    return '$done sur $total exemplaires';
  }

  @override
  String get pipelineRunCancel => 'Annuler l\'exécution';

  @override
  String get pipelineRunCancelConfirm =>
      'Annuler cette exécution ? Les exemplaires non encore envoyés seront abandonnés ; toute impression déjà en cours doit être arrêtée directement sur l\'imprimante.';

  @override
  String get pipelineRunCancelled => 'Exécution annulée';

  @override
  String get pipelineRunRetry => 'Réessayer les échecs';

  @override
  String pipelineRunRetryStarted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nouvelle tentative pour $count exemplaires',
      one: 'Nouvelle tentative pour $count exemplaire',
    );
    return '$_temp0';
  }

  @override
  String get pipelineRunOverridden =>
      'Démarré malgré l\'échec d\'une vérification';

  @override
  String get pipelineRunDeletedPipeline => 'Pipeline supprimé';

  @override
  String pipelineRunSource(String name) {
    return 'Depuis $name';
  }

  @override
  String pipelineRunRetryOf(int id) {
    return 'Nouvelle tentative de l\'exécution #$id';
  }

  @override
  String pipelineRunOnPrinter(String printer) {
    return 'Sur $printer';
  }

  @override
  String pipelineRunOnClass(String model) {
    return 'Sur n\'importe quelle $model';
  }

  @override
  String get pipelineStatusQueued => 'En file d\'attente';

  @override
  String get pipelineStatusSlicing => 'Découpage';

  @override
  String get pipelineStatusDispatching => 'Envoi';

  @override
  String get pipelineStatusInProgress => 'Impression';

  @override
  String get pipelineStatusCompleted => 'Terminée';

  @override
  String get pipelineStatusFailed => 'Échouée';

  @override
  String get pipelineStatusPartial => 'Partiellement échouée';

  @override
  String get pipelineStatusCancelled => 'Annulée';

  @override
  String get pipelineStatusUnknown => 'Inconnue';

  @override
  String pipelineJobCopy(int n) {
    return 'Exemplaire $n';
  }

  @override
  String get pipelineJobPending => 'En attente';

  @override
  String get pipelineJobAwaitingPrinter => 'En attente d\'une imprimante';

  @override
  String get pipelineJobQueued => 'En file d\'attente';

  @override
  String get pipelineJobPrinting => 'Impression';

  @override
  String get pipelineJobCompleted => 'Terminé';

  @override
  String get pipelineJobFailed => 'Échoué';

  @override
  String get pipelineJobCancelled => 'Annulé';

  @override
  String get pipelineJobUnknown => 'Inconnu';

  @override
  String get queueFilamentMapping => 'Mappage des filaments';

  @override
  String get mappingNoSlots =>
      'Aucune information de filament pour ce fichier.';

  @override
  String mappingNoAms(String printer) {
    return 'Aucun filament AMS chargé sur $printer.';
  }

  @override
  String get mappingPickTray => 'Sélectionner un emplacement AMS';

  @override
  String get mappingExternalSpool => 'Bobine externe';

  @override
  String get mappingSaved => 'Mappage des filaments enregistré';

  @override
  String get mappingStatusReady => 'Prêt';

  @override
  String get mappingStatusColorMismatch => 'Couleur différente';

  @override
  String get mappingStatusTypeNotFound => 'Type introuvable';

  @override
  String get mappingTapToChange =>
      'Appuyez sur un filament pour changer son emplacement';

  @override
  String get mappingExactColor => 'Couleur exacte';

  @override
  String mappingSameTypeOtherColor(String required, String loaded) {
    return 'Même type, autre couleur : il faut $required, l’emplacement contient $loaded';
  }

  @override
  String get mappingTypeNotLoaded => 'Type de filament non chargé';

  @override
  String get mappingManual => 'Choisi manuellement';

  @override
  String mappingRequired(String name, String color) {
    return 'Requis : $name, $color';
  }

  @override
  String get mappingUseSlicer => 'Correspondance du slicer';

  @override
  String get mappingUseSlicerHint =>
      'Choisir chaque emplacement d’après la correspondance AMS enregistrée par le slicer avec cette impression, plutôt que par type et couleur.';

  @override
  String get mappingReRead => 'Relire';

  @override
  String mappingFtsSameInlet(String inlet) {
    return 'Tous les filaments de cette impression sont sur l’entrée IN-$inlet du Filament Track Switch. Changer de filament sur la même entrée est plus lent : déplacez-en un vers un AMS de l’autre entrée pour accélérer le changement.';
  }

  @override
  String get mappingRackPosition => 'Position dans le rack';

  @override
  String get mappingRackPositionHint =>
      'Quelle buse du rack imprime ce filament. Les positions sont numérotées comme sur l’imprimante.';

  @override
  String mappingRackNeeds(String nozzle) {
    return 'Ce filament nécessite une buse $nozzle.';
  }

  @override
  String get mappingRackEmptyPosition => 'Cette position du rack est vide';

  @override
  String mappingRackWrongNozzle(String has, String needs) {
    return 'Elle contient une buse $has ; ce filament nécessite $needs';
  }

  @override
  String mappingRackSlot(int position) {
    return 'R$position';
  }

  @override
  String get colorFamilyRed => 'Rouge';

  @override
  String get colorFamilyOrange => 'Orange';

  @override
  String get colorFamilyYellow => 'Jaune';

  @override
  String get colorFamilyGreen => 'Vert';

  @override
  String get colorFamilyCyan => 'Cyan';

  @override
  String get colorFamilyBlue => 'Bleu';

  @override
  String get colorFamilyPurple => 'Violet';

  @override
  String get colorFamilyPink => 'Rose';

  @override
  String get colorFamilyBrown => 'Marron';

  @override
  String get colorFamilyWhite => 'Blanc';

  @override
  String get colorFamilyLightGray => 'Gris clair';

  @override
  String get colorFamilyGray => 'Gris';

  @override
  String get colorFamilyDarkGray => 'Gris foncé';

  @override
  String get colorFamilyBlack => 'Noir';

  @override
  String get colorFamilyClear => 'Transparent';

  @override
  String get colorFamilyUnknown => 'Inconnu';

  @override
  String get plateClearTitle => 'Le plateau est-il dégagé ?';

  @override
  String get plateClearBody =>
      'Assurez-vous que le plateau d\'impression est vide avant de lancer cette impression.';

  @override
  String get plateClearConfirm => 'Le plateau est dégagé';

  @override
  String get plateClearAction => 'Marquer le plateau comme dégagé';

  @override
  String get plateClearBadge => 'Plateau non dégagé';

  @override
  String get plateClearedSnack => 'Plateau marqué comme dégagé';

  @override
  String get plateClearNeedsOnline =>
      'Ce serveur ne libère le plateau que lorsque l\'imprimante est connectée. Mettez à jour le serveur pour pouvoir le faire sur une imprimante éteinte.';

  @override
  String get pfmTitle => 'Gestionnaire de fichiers';

  @override
  String get pfmTooltip => 'Fichiers sur l\'imprimante';

  @override
  String pfmStorageUsed(String size) {
    return 'Utilisé : $size';
  }

  @override
  String get pfmTabRoot => 'Racine';

  @override
  String get pfmTabCache => 'Cache';

  @override
  String get pfmTabModels => 'Modèles';

  @override
  String get pfmTabTimelapse => 'Timelapse';

  @override
  String get pfmSearchHint => 'Filtrer les fichiers…';

  @override
  String get pfmSortTooltip => 'Trier';

  @override
  String get pfmRefreshTooltip => 'Actualiser';

  @override
  String get pfmSortNameAsc => 'Nom (A–Z)';

  @override
  String get pfmSortNameDesc => 'Nom (Z–A)';

  @override
  String get pfmSortSizeLargest => 'Taille (plus grande)';

  @override
  String get pfmSortSizeSmallest => 'Taille (plus petite)';

  @override
  String get pfmSortDateNewest => 'Date (plus récente)';

  @override
  String get pfmSortDateOldest => 'Date (plus ancienne)';

  @override
  String get pfmUp => 'Dossier parent';

  @override
  String get pfmSelectAll => 'Tout sélectionner';

  @override
  String get pfmDeselectAll => 'Tout désélectionner';

  @override
  String pfmSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sélectionnés',
      one: '$count sélectionné',
    );
    return '$_temp0';
  }

  @override
  String get pfmEmpty => 'Ce dossier est vide';

  @override
  String get pfmNoMatches => 'Aucun fichier ne correspond à votre filtre';

  @override
  String get pfmPrinterUnavailable =>
      'L\'imprimante n\'a pas répondu, ses fichiers n\'ont pas pu être listés';

  @override
  String get pfmDownloadTooLarge =>
      'La sélection est trop volumineuse pour être regroupée par le serveur';

  @override
  String get pfmDownloadNoServerSpace =>
      'Le serveur n\'a pas assez d\'espace pour préparer ce téléchargement';

  @override
  String get pfmDownloadTookTooLong =>
      'La préparation du téléchargement a pris trop de temps et le serveur a abandonné';

  @override
  String get pfmPreparingOnServer => 'Préparation sur le serveur…';

  @override
  String get pfmDownloading => 'Téléchargement…';

  @override
  String get pfmDownloadCancelled => 'Téléchargement annulé';

  @override
  String get pfmDownloadPrepareFailed =>
      'Le serveur n\'a pas pu préparer ce téléchargement';

  @override
  String pfmDownloadPartial(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count fichiers n\'ont pas pu être lus depuis l\'imprimante et ont été ignorés',
      one:
          'Un fichier n\'a pas pu être lu depuis l\'imprimante et a été ignoré',
    );
    return '$_temp0';
  }

  @override
  String get pfmDownloadSaved => 'Fichier enregistré';

  @override
  String get pfmDownloadNotSaved =>
      'Le fichier n\'a pas pu être enregistré à l\'emplacement choisi';

  @override
  String get pfmDownload => 'Télécharger';

  @override
  String get pfmDelete => 'Supprimer';

  @override
  String get pfmDeleteConfirmTitle => 'Supprimer les fichiers ?';

  @override
  String pfmDeleteConfirmBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'fichiers',
      one: 'fichier',
    );
    return 'Supprimer définitivement $count $_temp0 de l\'imprimante ? Cette action est irréversible.';
  }

  @override
  String pfmDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers supprimés',
      one: '$count fichier supprimé',
    );
    return '$_temp0';
  }

  @override
  String get wearConnectionFailed => 'Échec de connexion';

  @override
  String get wearNoPrinters => 'Aucune imprimante';

  @override
  String get wearPrinterUnavailable => 'Imprimante indisponible';

  @override
  String get wearWaitingForState => 'En attente de l\'état actuel';

  @override
  String get wearNoActions => 'Aucune action disponible';

  @override
  String get wearClearPlate => 'Vider le plateau';

  @override
  String get wearPlateCleared => 'Plateau vidé';

  @override
  String get wearPlateNeedsOnline =>
      'Ce serveur nécessite l\'imprimante en ligne';

  @override
  String get wearStarted => 'Démarré';

  @override
  String get wearNothingQueuedHere =>
      'Rien dans la file d\'attente pour cette imprimante';

  @override
  String get wearPhoneUnreachable => 'Téléphone injoignable';

  @override
  String get wearPhoneNoResponse => 'Le téléphone n\'a pas répondu';

  @override
  String get wearConfirm => 'Confirmer';

  @override
  String get wearAuthKey => 'Clé';

  @override
  String get wearAuthLogin => 'Compte';

  @override
  String get wearSetupPhoneTitle => 'Configurer depuis le téléphone';

  @override
  String get wearSetupPhoneBody =>
      'Ouvrez Bambuddy sur votre téléphone jumelé — la montre y récupère le serveur et la connexion.';

  @override
  String get wearSetupPhoneCheck => 'Vérifier à nouveau';

  @override
  String get wearSetupPhoneEmpty => 'Rien reçu du téléphone pour l\'instant.';

  @override
  String get wearPhoneAppMissing => 'Pas encore sur votre téléphone ?';

  @override
  String get wearPhoneAppInstall => 'Installer sur le téléphone';

  @override
  String get wearPhoneAppOpened => 'Continuez sur votre téléphone';

  @override
  String get wearPhoneAppOpenFailed => 'Impossible de joindre le téléphone.';

  @override
  String get wearSetupDemo => 'Démo';

  @override
  String get wearSettingsTitle => 'Paramètres';

  @override
  String get wearFromPhone => 'Depuis le téléphone';

  @override
  String get wearFromPhoneUse => 'Utiliser ce serveur';

  @override
  String get wearFromPhoneLater => 'Pas maintenant';

  @override
  String get wearAuthNone => 'Sans connexion';

  @override
  String get wearFromPhoneWaiting => 'Le téléphone propose un autre serveur.';

  @override
  String get wearCurrentServer => 'Serveur actuel';

  @override
  String get wearOk => 'OK';

  @override
  String get commonOn => 'Activé';

  @override
  String get commonOff => 'Désactivé';

  @override
  String get commonAuto => 'Auto';

  @override
  String get queueEdit => 'Modifier';

  @override
  String get queueEditTitle => 'Modifier l\'élément de la file';

  @override
  String get queueEditSave => 'Enregistrer';

  @override
  String get queueEditSaved => 'Élément de la file mis à jour';

  @override
  String get queueCreateTitle => 'Imprimer';

  @override
  String get queueCreateSubmit => 'Imprimer';

  @override
  String get queueCreateAdded => 'Ajouté à la file d\'attente';

  @override
  String get queueEditPrintJob => 'Travail d\'impression';

  @override
  String get queueEditTarget => 'Cible';

  @override
  String get queueEditSpecificPrinter => 'Imprimante spécifique';

  @override
  String get queueEditPrinter => 'Imprimante';

  @override
  String queueEditAnyModel(String model) {
    return 'N\'importe quelle $model';
  }

  @override
  String get queueEditAnyModelGeneric => 'N\'importe quel modèle';

  @override
  String get queueEditTargetModel => 'Modèle';

  @override
  String get queueEditTargetLocation => 'Emplacement';

  @override
  String get queueEditAnyLocation => 'Tout emplacement';

  @override
  String get queueEditMappingNeedsPrinter =>
      'Sélectionnez une imprimante pour associer les filaments';

  @override
  String queueEditMappingSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'emplacements associés',
      one: 'emplacement associé',
    );
    return '$count $_temp0';
  }

  @override
  String get queueEditMappingAuto => 'Auto (aucune association manuelle)';

  @override
  String get queueEditPlate => 'Plateau';

  @override
  String queueEditPlateSelected(int plate) {
    return 'Plateau $plate';
  }

  @override
  String queueEditPlateNamed(int plate, String name) {
    return 'Plateau $plate · $name';
  }

  @override
  String queueEditPlateFixed(int plate) {
    return 'Ce travail imprime le plateau $plate';
  }

  @override
  String get queuePlatePickTitle => 'Quel plateau ?';

  @override
  String queuePlateObjects(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count objets',
      one: '1 objet',
      zero: 'Aucun objet',
    );
    return '$_temp0';
  }

  @override
  String get queueEditPrintOptions => 'Options d\'impression';

  @override
  String get queueOptBedLevelling => 'Nivellement du plateau';

  @override
  String get queueOptBedLevellingDesc =>
      'Niveler automatiquement le plateau avant l\'impression';

  @override
  String get queueOptFlowCali => 'Calibrage du débit';

  @override
  String get queueOptFlowCaliDesc => 'Calibrer le débit d\'extrusion';

  @override
  String get queueOptVibrationCali => 'Calibrage des vibrations';

  @override
  String get queueOptVibrationCaliDesc => 'Réduire les artefacts de résonance';

  @override
  String get queueOptLayerInspect => 'Inspection de la première couche';

  @override
  String get queueOptLayerInspectDesc =>
      'Inspection de la première couche par IA';

  @override
  String get queueOptTimelapse => 'Timelapse';

  @override
  String get queueOptTimelapseDesc => 'Enregistrer une vidéo timelapse';

  @override
  String get queueOptNozzleOffset => 'Calibrage du décalage de la buse';

  @override
  String get queueOptNozzleOffsetDesc =>
      'Calibrer les décalages de buse entre les extrudeurs';

  @override
  String get queueEditPreheat => 'Préchauffage et stabilisation thermique';

  @override
  String get queueEditPreheatDesc =>
      'Chauffe le plateau et la chambre avant le début de l\'impression. Utilise par défaut le réglage global Paramètres → Flux de travail.';

  @override
  String get queuePreheatInherit => 'Hériter';

  @override
  String get queueEditChamberTarget =>
      'Remplacer la température de chambre (°C, vide = défaut du filament)';

  @override
  String queueEditChamberTargetRange(int max) {
    return '0–$max °C';
  }

  @override
  String get queueEditWhenToPrint => 'Quand imprimer';

  @override
  String get queueScheduleAsap => 'Dès que possible';

  @override
  String get queueScheduleQueue => 'File d\'attente';

  @override
  String get queueScheduleSchedule => 'Planifier';

  @override
  String get queueEditPickTime => 'Choisir la date et l\'heure';

  @override
  String get queueEditRequireManualStart => 'Exiger un démarrage manuel';

  @override
  String get queueBadgeStaged => 'Préparé';

  @override
  String get queueBadgeAwaitingReview => 'En attente de validation';

  @override
  String get queueAwaitingReviewRefused =>
      'Ce travail attend une validation : une personne qui gère la file doit le lancer.';

  @override
  String get queueEditAwaitingReviewNote =>
      'Votre impression attend une validation : elle démarre quand une personne qui gère la file la lance.';

  @override
  String get queueEditRequirePrevious =>
      'Démarrer uniquement si l\'impression précédente a réussi';

  @override
  String get queueEditPowerOff => 'Éteindre l\'imprimante une fois terminé';

  @override
  String get queueEditGcodeInjection =>
      'Injecter le G-code d\'impression automatique';

  @override
  String queueEditGcodeInjectionNoSnippet(String model) {
    return 'Aucun extrait G-code pour $model — rien ne sera injecté.';
  }

  @override
  String get queueEditNoModel => 'Sélectionnez un modèle cible';

  @override
  String get queueEditNoPrinter => 'Sélectionnez une imprimante';

  @override
  String get queueEditFilamentOverride => 'Substitution de filament';

  @override
  String get queueEditFilamentOverrideDesc =>
      'Remplacez éventuellement les filaments pour l\'attribution basée sur le modèle. Le planificateur utilisera vos filaments sélectionnés au lieu des valeurs initiales du 3MF.';

  @override
  String get queueEditNoFilamentReqs =>
      'Aucune exigence de filament pour ce travail.';

  @override
  String get queueEditOriginal => 'Original';

  @override
  String queueEditSlotLabel(String slot, String type) {
    return 'Emplacement $slot · $type';
  }

  @override
  String get queueEditForceColorMatch => 'Forcer la correspondance de couleur';

  @override
  String get queueEditRackPickStale =>
      'La position choisie ne convient plus à ce filament — choisissez-en une autre, sinon l\'impression sera refusée au démarrage.';

  @override
  String queueEditRackNoFit(String nozzle) {
    return 'Aucune position du rack ne contient de buse $nozzle — installez-en une, sinon l\'imprimante décidera d\'elle-même.';
  }

  @override
  String get nozzleFlowStandard => 'Standard';

  @override
  String get nozzleFlowHigh => 'Haut débit';

  @override
  String get bugReportMenu => 'Signaler un bug ou proposer une idée';

  @override
  String get bugReportTitle => 'Signaler un bug ou proposer une idée';

  @override
  String get bugReportLogScreens =>
      'Les écrans que vous ouvrez et les boutons sur lesquels vous appuyez';

  @override
  String get bugReportLogRequests => 'Les requêtes au serveur et ses réponses';

  @override
  String get bugReportLogService =>
      'La vue en direct, et les notifications envoyées ou ignorées par le service d\'arrière-plan';

  @override
  String get bugReportLogErrors =>
      'Les erreurs et les plantages, y compris ceux que vous ne voyez jamais';

  @override
  String get bugReportLogSetup =>
      'Version de l\'application et du serveur, votre téléphone, votre langue';

  @override
  String get bugReportLogNoKey => 'Votre clé API ou mot de passe';

  @override
  String get bugReportLogNoTyping => 'Le texte que vous saisissez';

  @override
  String get bugReportLogNoAddress =>
      'L\'adresse de votre serveur — uniquement http ou https, nom ou IP, et le port';

  @override
  String get bugReportLogNoData =>
      'Les numéros de série de l\'imprimante, ou les noms de vos fichiers, modèles et bobines';

  @override
  String get bugReportRequestNoData =>
      'Rien sur vos imprimantes ni votre téléphone';

  @override
  String get usersTitle => 'Utilisateurs';

  @override
  String get usersEmpty => 'Aucun compte sur ce serveur.';

  @override
  String get usersYou => 'vous';

  @override
  String get usersRoleAdmin => 'Administrateur';

  @override
  String get usersRoleUser => 'Utilisateur';

  @override
  String get usersInactive => 'Inactif';

  @override
  String get usersEmailLabel => 'E-mail';

  @override
  String get usersEmailNone => 'aucun';

  @override
  String get usersGroupsLabel => 'Groupes';

  @override
  String get usersNoGroups => 'aucun';

  @override
  String get usersPermissionsLabel => 'Permissions';

  @override
  String usersPermissionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count permissions',
      one: '1 permission',
      zero: 'aucune',
    );
    return '$_temp0';
  }

  @override
  String get usersPermissionsUnknown => 'non communiqué par le serveur';

  @override
  String get usersAuthSourceLabel => 'Connexion';

  @override
  String get usersAuthSourceLocal => 'Compte local';

  @override
  String get usersCreatedLabel => 'Créé';

  @override
  String get usersOwnedTitle => 'CRÉÉ PAR CE COMPTE';

  @override
  String get usersOwnedArchives => 'Impressions';

  @override
  String get usersOwnedQueue => 'File d\'attente';

  @override
  String get usersOwnedLibrary => 'Fichiers';

  @override
  String get usersOwnedFailed =>
      'Impossible de lire le contenu appartenant à ce compte.';

  @override
  String get usersCreate => 'Ajouter un compte';

  @override
  String get usersCreateTitle => 'Nouveau compte';

  @override
  String get usersEdit => 'Modifier';

  @override
  String get usersEditTitle => 'Modifier le compte';

  @override
  String get usersDelete => 'Supprimer';

  @override
  String get usersSave => 'Enregistrer';

  @override
  String get usersSaved => 'Compte enregistré';

  @override
  String get usersSaveFailed => 'Impossible d\'enregistrer le compte.';

  @override
  String get usersDeleted => 'Compte supprimé';

  @override
  String get usersFieldUsername => 'Nom d\'utilisateur';

  @override
  String get usersFieldEmail => 'E-mail (facultatif)';

  @override
  String get usersFieldEmailRequired => 'E-mail';

  @override
  String get usersFieldPassword => 'Mot de passe';

  @override
  String get usersFieldNewPassword => 'Nouveau mot de passe';

  @override
  String get usersFieldConfirmPassword => 'Répéter le mot de passe';

  @override
  String get usersFieldActive => 'Actif';

  @override
  String get usersFieldGroups => 'Groupes';

  @override
  String get usersGroupSystem => '(intégré)';

  @override
  String get usersFieldRequired => 'Veuillez remplir ce champ';

  @override
  String get usersPasswordsDoNotMatch =>
      'Les deux mots de passe sont différents.';

  @override
  String get usersGroupsAdminHint =>
      'L\'appartenance au groupe Administrators est ce qui confère à un compte les droits d\'administrateur.';

  @override
  String get usersActiveHint => 'Un compte inactif ne peut pas se connecter.';

  @override
  String get usersEmailAdvancedHint =>
      'Ce serveur envoie le mot de passe par e-mail, il a donc besoin d\'une adresse.';

  @override
  String get usersPasswordMailed =>
      'Le serveur génère lui-même le mot de passe et l\'envoie à cette adresse. Personne, y compris vous, ne pourra le voir.';

  @override
  String get usersNoSmtpWarning =>
      'Aucun serveur de messagerie n\'est configuré, le message n\'arrivera donc pas — le compte serait créé avec un mot de passe que personne ne connaît.';

  @override
  String get usersLdapPasswordNote =>
      'Ce compte se connecte via l\'annuaire (LDAP). Son mot de passe y est géré et ne peut pas être défini ici.';

  @override
  String get usersPasswordKeepHint =>
      'Laisser vide pour conserver le mot de passe actuel.';

  @override
  String get usersPasswordRulesHint =>
      'Au moins 8 caractères, avec une majuscule, une minuscule, un chiffre et un symbole.';

  @override
  String get usersPasswordTooShort => 'Au moins 8 caractères.';

  @override
  String get usersPasswordNoUppercase => 'Ajoutez une majuscule.';

  @override
  String get usersPasswordNoLowercase => 'Ajoutez une minuscule.';

  @override
  String get usersPasswordNoDigit => 'Ajoutez un chiffre.';

  @override
  String get usersPasswordNoSpecial => 'Ajoutez un symbole.';

  @override
  String usersDeleteTitle(String username) {
    return 'Supprimer $username ?';
  }

  @override
  String get usersDeleteBody =>
      'Le compte, ses clés API et son état de connexion seront supprimés. Cette action est irréversible.';

  @override
  String usersDeleteOwnsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ce compte a créé $count éléments',
      one: 'Ce compte a créé 1 élément',
    );
    return '$_temp0';
  }

  @override
  String get usersDeleteItemsToo => 'Les supprimer aussi';

  @override
  String get usersDeleteItemsTooHint =>
      'Ses impressions, éléments en file d\'attente et fichiers seront supprimés avec le compte.';

  @override
  String get usersDeleteItemsKeepHint =>
      'Ses impressions, éléments en file d\'attente et fichiers seront conservés, sans propriétaire.';

  @override
  String get usersDeleteConfirm => 'Supprimer';

  @override
  String get usersErrLastAdmin =>
      'Il s\'agit du dernier administrateur — le serveur doit en conserver un.';

  @override
  String get usersErrLastAdminDelete =>
      'Le dernier administrateur ne peut pas être supprimé — le serveur se retrouverait sans personne pour le gérer.';

  @override
  String get usersErrLastAdminDeactivate =>
      'Le dernier administrateur ne peut pas être désactivé — le serveur se retrouverait sans personne pour le gérer.';

  @override
  String get usersErrLastAdminRole =>
      'Le dernier administrateur ne peut pas être rétrogradé — le serveur se retrouverait sans personne pour le gérer.';

  @override
  String get usersErrSelfDelete =>
      'Vous ne pouvez pas supprimer le compte avec lequel vous êtes connecté.';

  @override
  String get usersErrUsernameTaken => 'Ce nom d\'utilisateur est déjà pris.';

  @override
  String get usersErrEmailTaken =>
      'Cet e-mail est déjà associé à un autre compte.';

  @override
  String get usersErrLdapPassword =>
      'Le mot de passe d\'un compte d\'annuaire (LDAP) ne peut pas être défini ici.';

  @override
  String get usersErrEmailRequired =>
      'Ce serveur requiert une adresse e-mail pour un nouveau compte.';

  @override
  String get usersErrPasswordRequired =>
      'Ce serveur requiert un mot de passe pour un nouveau compte.';

  @override
  String get usersErrGroupsInvalid =>
      'L\'un des groupes n\'existe plus — rouvrez le formulaire.';

  @override
  String get groupsTitle => 'Groupes';

  @override
  String get groupsEmpty => 'Aucun groupe sur ce serveur.';

  @override
  String get groupsNoDescription => 'Aucune description';

  @override
  String get groupsSystemPill => 'Intégré';

  @override
  String get groupsSystemNote =>
      'Un groupe intégré ne peut pas être renommé et ses permissions sont fixes — seuls ses membres peuvent changer.';

  @override
  String groupsMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count comptes',
      one: '1 compte',
      zero: 'aucun compte',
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
      zero: 'aucune permission',
    );
    return '$_temp0';
  }

  @override
  String get groupsMembersHeader => 'MEMBRES';

  @override
  String get groupsNoMembers => 'Personne ne fait partie de ce groupe.';

  @override
  String get groupsAddMember => 'Ajouter un membre';

  @override
  String groupsAddMemberTitle(String group) {
    return 'Ajouter à $group';
  }

  @override
  String get groupsEveryoneIsIn =>
      'Tous les comptes font déjà partie de ce groupe.';

  @override
  String get groupsRemoveMember => 'Retirer';

  @override
  String groupsRemoveMemberQuestion(String username, String group) {
    return 'Retirer $username de $group ?';
  }

  @override
  String get groupsRemoveMemberBody =>
      'Le compte est conservé et perd ce que ce groupe lui accordait.';

  @override
  String get groupsCreate => 'Nouveau groupe';

  @override
  String get groupsCreateTitle => 'Nouveau groupe';

  @override
  String get groupsEditTitle => 'Modifier le groupe';

  @override
  String get groupsDelete => 'Supprimer le groupe';

  @override
  String get groupsSaved => 'Groupe enregistré';

  @override
  String get groupsDeleted => 'Groupe supprimé';

  @override
  String groupsDeleteQuestion(String group) {
    return 'Supprimer $group ?';
  }

  @override
  String get groupsDeleteBody =>
      'Les permissions qu\'il accorde disparaîtront avec lui.';

  @override
  String groupsDeleteBodyWithMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count comptes en font partie et seront conservés — ils perdront simplement ce que ce groupe leur accordait.',
      one:
          '1 compte en fait partie et sera conservé — il perdra simplement ce que ce groupe lui accordait.',
    );
    return '$_temp0';
  }

  @override
  String get groupsFieldName => 'Nom';

  @override
  String get groupsFieldDescription => 'À quoi il sert';

  @override
  String get groupsSystemFormNote =>
      'Groupe intégré : son nom et ses permissions sont fixés par le serveur. Seule la description peut être modifiée ici.';

  @override
  String get groupsPermissionsHeader => 'PERMISSIONS';

  @override
  String groupsPermissionsSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sélectionnées',
      one: '$count sélectionnée',
    );
    return '$_temp0';
  }

  @override
  String get groupsAdvancedPermissions => 'Administration du serveur';

  @override
  String get groupsAdvancedHint =>
      'Utilisateurs, clés API, paramètres, sauvegardes — tout ce pour quoi l\'application n\'a pas d\'écran dédié.';

  @override
  String get serverSettingsMenu => 'Paramètres du serveur';

  @override
  String get serverSettingsTitle => 'Paramètres du serveur';

  @override
  String get serverSettingsQueueSubtitle =>
      'Planification, préchauffage, maintien du plateau chaud entre les impressions et demande du résultat';

  @override
  String get serverSettingsMaintenanceSubtitle =>
      'Types de tâches et intervalles par imprimante';

  @override
  String get serverSettingsAdminSubtitle => 'Comptes, groupes et clés API';

  @override
  String get serverSettingsCloudSubtitle =>
      'Le compte Bambu avec lequel le serveur effectue les téléchargements';

  @override
  String get queueSettingsTitle => 'File d\'attente et préchauffage';

  @override
  String get queueSettingsReadOnlyApiKey =>
      'Une clé API ne peut jamais modifier les paramètres du serveur. Connectez-vous avec un compte pour les changer.';

  @override
  String get queueSettingsReadOnlyPermission =>
      'Votre compte peut consulter ces paramètres, mais pas les modifier.';

  @override
  String get queueSettingsUnavailable =>
      'Ce serveur ne signale aucun de ces paramètres. Soit sa version est antérieure à leur prise en charge, soit ils n\'ont pas pu être lus — glissez vers le bas pour réessayer.';

  @override
  String get queueSettingsQueueHeader => 'File d\'attente';

  @override
  String get queueSettingsPlateClearTitle =>
      'Confirmer que le plateau est vide';

  @override
  String get queueSettingsPlateClearDesc =>
      'Après une impression, l\'imprimante attend que quelqu\'un confirme que le plateau est vide.';

  @override
  String get queueSettingsShortestFirstTitle =>
      'Travail le plus court en premier';

  @override
  String get queueSettingsShortestFirstDesc =>
      'Prendre le travail en attente le plus court plutôt que celui qui attend depuis le plus longtemps.';

  @override
  String queueSettingsMaxUploads(int count) {
    return 'Fichiers téléversés simultanément : $count';
  }

  @override
  String get queueSettingsPreheatHeader => 'Préchauffage';

  @override
  String get queueSettingsPreheatTitle => 'Préchauffer avant un travail';

  @override
  String get queueSettingsPreheatDesc =>
      'Chauffe la chambre avant l\'envoi du fichier. Un travail en file d\'attente peut l\'outrepasser individuellement.';

  @override
  String queueSettingsPreheatMaxWait(String duration) {
    return 'Limite d\'attente de la chambre : $duration';
  }

  @override
  String queueSettingsPreheatSoak(String duration) {
    return 'Stabilisation après atteinte de la température : $duration';
  }

  @override
  String get queueSettingsNoSoak => 'aucune stabilisation';

  @override
  String get queueSettingsPreheatOffNote =>
      'Le préchauffage est désactivé, les paramètres ci-dessous n\'ont donc aucun effet.';

  @override
  String get queueSettingsKeepWarmHeader => 'Maintien au chaud';

  @override
  String get queueSettingsKeepWarmTitle =>
      'Maintenir le plateau chaud entre les impressions';

  @override
  String get queueSettingsKeepWarmDesc =>
      'Tant que personne ne retire l\'impression terminée, le plateau reste chaud afin que le prochain travail nécessitant une chambre chaude ne démarre pas à froid. Ignoré pour le PLA et le PETG.';

  @override
  String queueSettingsKeepWarmTemp(int temp) {
    return 'Température du plateau pour chauffer la chambre : $temp °C';
  }

  @override
  String queueSettingsKeepWarmMax(String duration) {
    return 'Durée maximale de maintien du plateau : $duration';
  }

  @override
  String get queueSettingsMaxUploadsDesc =>
      'Avant qu\'un travail en file d\'attente ne démarre, son fichier est envoyé à l\'imprimante par FTP, ce qui peut prendre des minutes. Cela définit le nombre de transferts simultanés — cela n\'a d\'effet qu\'avec plusieurs imprimantes.';

  @override
  String get queueSettingsPreheatMaxWaitDesc =>
      'Une X1C ou P2S n\'a pas de chauffage de chambre — la chambre chauffe grâce au plateau, ce qui peut prendre 15 à 30 minutes. Passé ce délai, la file d\'attente cesse d\'attendre et passe à la stabilisation.';

  @override
  String get queueSettingsPreheatSoakDesc =>
      'Durée de maintien à température une fois celle-ci atteinte par la chambre, ou après expiration du délai d\'attente ci-dessus. Zéro pour ignorer.';

  @override
  String get queueSettingsKeepWarmTempDesc =>
      '90 maintient la chaleur de la chambre sur une imprimante fermée et déclenche les chauffages de chambre d\'appoint, qui s\'activent généralement lorsque le plateau est à 80. Une température de plateau plus élevée définie dans le fichier prévaut toujours.';

  @override
  String get queueSettingsKeepWarmMaxDesc =>
      'Réglez cette valeur en fonction du temps qu\'il vous faut raisonnablement pour vous rendre à l\'imprimante. Une durée trop courte obligera seulement l\'impression suivante à une stabilisation à froid ; en l\'absence de limite, un plateau non dégagé resterait chaud indéfiniment.';

  @override
  String get queueSettingsKeepWarmOffNote =>
      'Le maintien au chaud est désactivé. La température de plateau ci-dessus s\'applique toujours au préchauffage.';

  @override
  String get adminTitle => 'Administration';

  @override
  String adminSignedInAs(String username) {
    return 'Connecté en tant que $username';
  }

  @override
  String get adminUsersSubtitle =>
      'Qui dispose d\'un compte et ce que chacun peut faire';

  @override
  String get adminGroupsSubtitle =>
      'Ensembles de permissions et utilisateurs qui les détiennent';

  @override
  String get adminApiKeysSubtitle =>
      'Identifiants pour tout ce qui n\'est pas cette application';

  @override
  String get apiKeysTitle => 'Clés API';

  @override
  String get apiKeysEmpty => 'Aucune clé n\'a été générée.';

  @override
  String get apiKeysCreate => 'Nouvelle clé';

  @override
  String get apiKeysCreateTitle => 'Nouvelle clé API';

  @override
  String get apiKeysEditTitle => 'Modifier la clé';

  @override
  String get apiKeysSaved => 'Clé enregistrée';

  @override
  String get apiKeysRevoke => 'Révoquer';

  @override
  String get apiKeysRevoked => 'Clé révoquée';

  @override
  String apiKeysRevokeQuestion(String name) {
    return 'Révoquer $name ?';
  }

  @override
  String get apiKeysRevokeBody =>
      'Tout ce qui utilise cette clé cessera immédiatement de fonctionner. Cette action est irréversible — une nouvelle clé devra être générée.';

  @override
  String apiKeysLastUsed(String date) {
    return 'dernière utilisation le $date';
  }

  @override
  String get apiKeysNeverUsed => 'jamais utilisée';

  @override
  String get apiKeysDisabled => 'Désactivée';

  @override
  String get apiKeysExpired => 'Expirée';

  @override
  String apiKeysExpiresOn(String date) {
    return 'jusqu\'au $date';
  }

  @override
  String apiKeysPrinterLimited(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count imprimantes',
      one: '1 imprimante',
    );
    return '$_temp0';
  }

  @override
  String get apiKeysLegacy => 'Sans propriétaire';

  @override
  String get apiKeysFieldName => 'Nom';

  @override
  String get apiKeysFieldNameHint =>
      'Ce qui utilise cette clé — « Home Assistant », « SpoolBuddy ».';

  @override
  String get apiKeysFieldEnabled => 'Active';

  @override
  String get apiKeysFieldEnabledHint =>
      'La désactiver empêche la clé de fonctionner sans la supprimer.';

  @override
  String get apiKeysScopesHeader => 'CE QU\'ELLE PEUT FAIRE';

  @override
  String get apiKeysScopesHint =>
      'Une clé ne peut jamais gérer les comptes, les groupes, les clés ou les paramètres — le serveur refuse ces actions à toutes les clés.';

  @override
  String get apiKeysPrintersHeader => 'IMPRIMANTES';

  @override
  String get apiKeysAllPrinters => 'Toutes les imprimantes';

  @override
  String get apiKeysAllPrintersHint =>
      'Désactivé : choisissez les imprimantes auxquelles cette clé peut accéder.';

  @override
  String get apiKeysExpiryHeader => 'EXPIRATION';

  @override
  String get apiKeysNoExpiry => 'N\'expire jamais';

  @override
  String get apiKeysExpiryHint =>
      'Appuyez pour choisir une date après laquelle la clé cessera de fonctionner.';

  @override
  String get apiKeysExpiryClear => 'Aucune expiration';

  @override
  String get apiKeysCreatedTitle => 'Clé créée';

  @override
  String get apiKeysCreatedWarning =>
      'Copiez-la maintenant. Le serveur ne conserve qu\'un hash — c\'est la dernière fois qu\'elle pourra être affichée.';

  @override
  String get apiKeysCopy => 'Copier';

  @override
  String get apiKeysCopied => 'Clé copiée';

  @override
  String get apiKeysCreatedDone => 'Terminé';

  @override
  String get apiKeyScopeRead => 'Lecture de l\'état';

  @override
  String get apiKeyScopeReadHint =>
      'Imprimantes, file d\'attente, archives, bibliothèque, statistiques — lecture seule.';

  @override
  String get apiKeyScopeQueue => 'File d\'attente';

  @override
  String get apiKeyScopeControl => 'Contrôler les imprimantes';

  @override
  String get apiKeyScopeControlHint =>
      'Pause, arrêt, températures, AMS, prises connectées.';

  @override
  String get apiKeyScopeLibrary => 'Fichiers';

  @override
  String get apiKeyScopeInventory => 'Filaments';

  @override
  String get apiKeyScopeMaintenance => 'Maintenance';

  @override
  String get apiKeyScopeArchives => 'Archives';

  @override
  String get apiKeyScopeProjects => 'Projets';

  @override
  String get apiKeyScopeCloud => 'Bambu Cloud';

  @override
  String get apiKeyScopeCloudHint =>
      'Consulte le cloud au nom du compte qui a créé la clé. Nécessite que l\'authentification soit activée côté serveur.';

  @override
  String get apiKeyScopeEnergy => 'Prix de l\'énergie';

  @override
  String get apiKeyScopeEnergyHint =>
      'La seule valeur de paramètre qu\'une clé peut modifier — pour une tarification dynamique.';

  @override
  String get apiKeyScopeNotifications => 'Envoyer des notifications';

  @override
  String get apiKeyScopeNotificationsHint =>
      'Une autre application peut envoyer un message aux canaux de notification qui acceptent les messages des applications connectées. Le propriétaire de la clé doit aussi avoir l\'autorisation de gérer les notifications.';

  @override
  String get printLogTitle => 'Historique des impressions';

  @override
  String get printLogSearchHint => 'Rechercher des impressions';

  @override
  String get printLogEmpty => 'Aucune impression enregistrée pour le moment';

  @override
  String get printLogNoMatches =>
      'Aucune impression ne correspond à vos filtres';

  @override
  String get printLogLoadFailed =>
      'Impossible de charger l\'historique des impressions';

  @override
  String get printLogFilters => 'Filtres';

  @override
  String get printLogFilterPrinter => 'Imprimante';

  @override
  String get printLogFilterUser => 'Utilisateur';

  @override
  String get printLogFilterStatus => 'Statut';

  @override
  String get printLogFilterDates => 'Plage de dates';

  @override
  String get printLogAnyPrinter => 'Toutes les imprimantes';

  @override
  String get printLogAnyUser => 'Tous les utilisateurs';

  @override
  String get printLogAnyStatus => 'Tous les statuts';

  @override
  String get printLogNoUser => 'Aucun utilisateur';

  @override
  String get printLogOrphan => 'Archive supprimée';

  @override
  String printLogShowing(int loaded, int total) {
    return '$loaded sur $total';
  }

  @override
  String get printLogLoadMore => 'Charger plus';

  @override
  String get printLogSort => 'Trier par';

  @override
  String get printLogSortDate => 'Date';

  @override
  String get printLogSortName => 'Nom';

  @override
  String get printLogSortPrinter => 'Imprimante';

  @override
  String get printLogSortUser => 'Utilisateur';

  @override
  String get printLogSortStatus => 'Statut';

  @override
  String get printLogSortDuration => 'Durée';

  @override
  String get printLogSortFilament => 'Filament utilisé';

  @override
  String get printLogSortCost => 'Coût';

  @override
  String get printLogSortEnergy => 'Énergie';

  @override
  String get printLogSortDirection => 'Ordre';

  @override
  String get printLogSortDescending => 'Décroissant';

  @override
  String get printLogSortAscending => 'Croissant';

  @override
  String get printLogStatusCompleted => 'Terminée';

  @override
  String get printLogStatusFailed => 'Échouée';

  @override
  String get printLogStatusStopped => 'Arrêtée';

  @override
  String get printLogStatusCancelled => 'Annulée';

  @override
  String get printLogStatusSkipped => 'Ignorée';

  @override
  String get printLogStatusAborted => 'Interrompue';

  @override
  String printLogEnergy(String value) {
    return '$value kWh';
  }

  @override
  String get printLogClassifyTitle => 'Classifier cette impression';

  @override
  String get printLogDetailStarted => 'Début';

  @override
  String get printLogDetailFinished => 'Fin';

  @override
  String get printLogDetailDuration => 'Durée';

  @override
  String get printLogDetailFilament => 'Filament';

  @override
  String get printLogDetailCost => 'Coût';

  @override
  String get printLogDetailEnergy => 'Énergie';

  @override
  String get printLogFailureCause => 'Cause de l\'échec';

  @override
  String get printLogNoClassification => 'Non classée';

  @override
  String get printLogStatusLabel => 'Statut';

  @override
  String get printLogCountsAsFailure =>
      'Comptabilisé comme un échec — cette impression et sa cause apparaîtront dans l\'analyse des échecs.';

  @override
  String get printLogNotCountedAsFailure =>
      'Non comptabilisé comme un échec, la cause est donc exclue de l\'analyse des échecs.';

  @override
  String printLogStatusOneWay(String status) {
    return 'Ce serveur ne peut pas rétablir « $status ». Si vous le modifiez, il sera définitivement perdu.';
  }

  @override
  String get printLogSave => 'Enregistrer';

  @override
  String get printLogSaveFailed =>
      'Impossible d\'enregistrer la classification';

  @override
  String get printLogDelete => 'Supprimer l\'impression';

  @override
  String get printLogDeleteTitle => 'Supprimer cette impression ?';

  @override
  String get printLogDeleteBody =>
      'Elle sera retirée de l\'historique, et son filament, son coût et sa durée quitteront les statistiques. L\'archive vers laquelle elle pointe sera conservée.';

  @override
  String get printLogDeleteFailed => 'Impossible de supprimer l\'impression';

  @override
  String get printLogClear => 'Effacer l\'historique des impressions';

  @override
  String get printLogClearTitle =>
      'Effacer tout l\'historique des impressions ?';

  @override
  String printLogClearBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Toutes les $count impressions seront supprimées',
      one: 'L\'unique impression de l\'historique sera supprimée',
    );
    return '$_temp0 — celles de tous les utilisateurs, pas seulement les vôtres — et leur filament, leur coût et leur durée seront retirés des statistiques. Les archives et la file d\'attente ne sont pas affectées. Cette action est irréversible.';
  }

  @override
  String get printLogClearBodyFiltered =>
      'Toutes les impressions de l\'historique seront supprimées — celles de tous les utilisateurs, pas seulement les vôtres, et le filtre appliqué ne les limite pas — et leur filament, leur coût et leur durée seront retirés des statistiques. Les archives et la file d\'attente ne sont pas affectées. Cette action est irréversible.';

  @override
  String printLogCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impressions supprimées',
      one: '$count impression supprimée',
    );
    return '$_temp0';
  }

  @override
  String get printLogClearFailed =>
      'Impossible d\'effacer l\'historique des impressions';

  @override
  String get failureReasonAdhesion => 'Défaut d\'adhérence';

  @override
  String get failureReasonSpaghetti => 'Spaghetti / impression décollée';

  @override
  String get failureReasonLayerShift => 'Décalage de couches';

  @override
  String get failureReasonCloggedNozzle => 'Buse bouchée';

  @override
  String get failureReasonFilamentRunout => 'Fin de filament';

  @override
  String get failureReasonWarping => 'Déformation (warping)';

  @override
  String get failureReasonStringing => 'Fils (stringing)';

  @override
  String get failureReasonUnderExtrusion => 'Sous-extrusion';

  @override
  String get failureReasonPowerFailure => 'Coupure de courant';

  @override
  String get failureReasonUserCancelled => 'Annulée par l\'utilisateur';

  @override
  String get failureReasonOther => 'Autre';

  @override
  String get failureReasonUnknown => 'Inconnu';

  @override
  String get appSettingsMenu => 'Paramètres de l\'application';

  @override
  String get appSettingsTitle => 'Paramètres de l\'application';

  @override
  String get appearanceTitle => 'Apparence';

  @override
  String get appearanceAccent => 'Couleur d\'accent';

  @override
  String get appearanceAccentBambuddy => 'Vert Bambuddy';

  @override
  String get appearanceAccentSystem => 'Système (Material You)';

  @override
  String get appearanceAccentBlue => 'Bleu';

  @override
  String get appearanceAccentPurple => 'Violet';

  @override
  String get appearanceAccentOrange => 'Orange';

  @override
  String get appearanceAccentPink => 'Rose';

  @override
  String get appearanceAccentGraphite => 'Graphite';

  @override
  String get appearanceMode => 'Thème';

  @override
  String get appearanceModeSystem => 'Système';

  @override
  String get appearanceModeLight => 'Clair';

  @override
  String get appearanceModeDark => 'Sombre';

  @override
  String get appSettingsPhone => 'Téléphone';

  @override
  String get appSettingsLabelPrinter => 'Imprimante';

  @override
  String get watchSettingsTitle => 'Montre';

  @override
  String get watchThemeFromFace => 'Thème du cadran';

  @override
  String get watchThemeFromFaceDesc =>
      'Wear OS 6 ou ultérieur. Si le cadran ne fournit pas de couleurs, la montre prend le thème du téléphone.';

  @override
  String get watchThemeFromPhone => 'Thème du téléphone';

  @override
  String get watchThemeFromPhoneDesc =>
      'La même couleur d\'accent que dans cette app.';

  @override
  String get appSettingsNotificationsSubtitle =>
      'Quels événements envoient une notification, et à partir de quels seuils';

  @override
  String get collapsePrinterCardsTitle => 'Cartes d\'imprimante réduites';

  @override
  String get collapsePrinterCardsDesc =>
      'Les cartes s\'ouvrent en n\'affichant que le nom, l\'état et la progression de l\'impression. Chaque carte peut toujours être développée.';

  @override
  String get printerCardExpand => 'Développer la carte';

  @override
  String get printerCardCollapse => 'Réduire la carte';

  @override
  String get ordersTitle => 'Commandes groupées';

  @override
  String get ordersEmpty => 'Aucune commande avec ce statut.';

  @override
  String get ordersFilterActive => 'Actives';

  @override
  String get ordersFilterCompleted => 'Terminées';

  @override
  String get ordersFilterCancelled => 'Annulées';

  @override
  String get ordersFilterAll => 'Toutes';

  @override
  String get ordersStatusActive => 'Active';

  @override
  String get ordersStatusCompleted => 'Terminée';

  @override
  String get ordersStatusCancelled => 'Annulée';

  @override
  String get ordersStatusUnknown => 'Statut inconnu';

  @override
  String get ordersGroupingOnly => 'Regroupement seul';

  @override
  String ordersBy(String name) {
    return 'Ajoutée par $name';
  }

  @override
  String ordersDue(String date) {
    return 'Échéance : $date';
  }

  @override
  String ordersProgress(int completed, int total) {
    return '$completed sur $total faits';
  }

  @override
  String ordersPrinting(int count) {
    return '$count en impression';
  }

  @override
  String ordersPending(int count) {
    return '$count en attente';
  }

  @override
  String ordersFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count échoués',
      one: '1 échoué',
    );
    return '$_temp0';
  }

  @override
  String ordersOwed(int count) {
    return '$count restants';
  }

  @override
  String ordersCostSoFar(String amount) {
    return '$amount jusqu’ici';
  }

  @override
  String ordersStrandedNotice(int runs, int owed) {
    return '$runs des $owed impressions restantes ne peuvent pas être mises en file : mettez leur plateau une fois en file depuis le fichier.';
  }

  @override
  String get ordersStrandedPlate =>
      'Mettez ce plateau une fois en file depuis le fichier';

  @override
  String ordersPlateProgress(int completed, int target) {
    return '$completed sur $target';
  }

  @override
  String get ordersWholeFile => 'Fichier entier';

  @override
  String ordersDispatchRemaining(int count) {
    return 'Mettre en file ($count)';
  }

  @override
  String get ordersDispatchPlate => 'Mettre en file';

  @override
  String ordersDispatched(String name) {
    return 'Impressions restantes de $name mises en file';
  }

  @override
  String get ordersCancel => 'Annuler la commande';

  @override
  String get ordersCancelTitle => 'Annuler cette commande ?';

  @override
  String get ordersCancelBody =>
      'Les impressions encore en file sont annulées, et la commande cesse de réclamer ce qui n’a pas été produit. Une impression déjà en cours continue.';

  @override
  String get ordersCancelled => 'Commande annulée';

  @override
  String get ordersUngroup => 'Dégrouper';

  @override
  String get ordersUngroupTitle => 'Dégrouper ce lot ?';

  @override
  String get ordersUngroupBody =>
      'Ses éléments restent dans la file comme travaux séparés.';

  @override
  String get ordersUngroupOrderBody =>
      'Ses éléments restent dans la file comme travaux séparés. Quand il n’en contient plus aucun, la commande est supprimée avec ses objectifs et sa progression ; les éléments d’autres utilisateurs que vous ne pouvez pas modifier la maintiennent.';

  @override
  String ordersUngrouped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments dégroupés',
      one: '1 élément dégroupé',
      zero: 'Rien à dégrouper',
    );
    return '$_temp0';
  }

  @override
  String ordersErrStranded(String plates) {
    return 'Pour $plates, il ne reste aucune impression en file ou terminée dont copier les réglages. Mettez le plateau une fois en file depuis le fichier, puis le reste d’ici.';
  }

  @override
  String get ordersErrCancelled => 'Cette commande est annulée.';

  @override
  String get ordersErrGone => 'Cette commande n’existe plus.';

  @override
  String queueInBatch(String name) {
    return 'Lot : $name';
  }

  @override
  String get orderEditTitle => 'Modifier la commande';

  @override
  String get orderEditSave => 'Enregistrer';

  @override
  String get orderEditName => 'Nom';

  @override
  String get orderEditErrName => 'La commande doit avoir un nom.';

  @override
  String get orderEditDue => 'Échéance';

  @override
  String get orderEditDueNone => 'Pas d’échéance';

  @override
  String get orderEditDueHint =>
      'Le serveur peut modifier une échéance, mais pas la supprimer.';

  @override
  String get orderEditProject => 'Projet';

  @override
  String get orderEditProjectNone => 'Aucun projet';

  @override
  String get orderEditProjectHint =>
      'Le serveur peut déplacer une commande vers un autre projet, mais pas la retirer d’un projet.';

  @override
  String get orderEditNotes => 'Notes';

  @override
  String get orderEditTargets => 'Impressions par plateau';

  @override
  String get orderEditTargetsHint =>
      'Baisser un objectif n’annule pas les impressions déjà en file ; 0 marque un plateau comme inutile.';

  @override
  String orderEditPlateDone(int count) {
    return 'Faites jusqu’ici : $count';
  }

  @override
  String get orderEditSaved => 'Commande enregistrée';

  @override
  String get orderEditErrNothingAsked =>
      'Au moins un plateau doit avoir un objectif supérieur à 0.';

  @override
  String get orderEditErrProject => 'Ce projet n’existe plus.';

  @override
  String get ordersEdit => 'Modifier';

  @override
  String get ordersReopen => 'Rouvrir la commande';

  @override
  String get ordersReopened => 'Commande rouverte';

  @override
  String get ordersGroup => 'Grouper des éléments de la file';

  @override
  String get ordersGroupName => 'Nom du lot';

  @override
  String get ordersGroupHint =>
      'Choisissez au moins deux travaux en attente qui ne sont pas encore dans un lot.';

  @override
  String get ordersGroupEmpty =>
      'Rien à grouper : moins de deux travaux en attente sont hors d’un lot.';

  @override
  String get ordersGroupConfirm => 'Grouper';

  @override
  String ordersGrouped(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count travaux groupés sous $name',
      one: '1 travail groupé sous $name',
    );
    return '$_temp0';
  }

  @override
  String ordersPlateDispatched(String plate, String name) {
    return 'Impressions restantes de $plate mises en file ($name)';
  }

  @override
  String get queueEditCopies => 'Copies';

  @override
  String get queueEditCopiesHint =>
      'Les copies sont mises en file comme un seul lot.';

  @override
  String get queueEditCopiesOrder =>
      'Une commande est créée : une copie échouée peut être remise en file depuis Commandes groupées.';

  @override
  String get ordersGroupedNone => 'Aucun travail n’a pu être groupé.';

  @override
  String get orderEditTargetLess => 'Une impression de moins';

  @override
  String get orderEditTargetMore => 'Une impression de plus';

  @override
  String get queueEditOrderRefused =>
      'La commande n’a pas pu être créée, les copies ont donc été mises en file comme un simple lot.';

  @override
  String get inventoryQuantityLess => 'Une bobine de moins à ajouter';

  @override
  String get inventoryQuantityMore => 'Une bobine de plus à ajouter';

  @override
  String get outcomeGoodPart => 'Bonne pièce';

  @override
  String get outcomeRejected => 'Rebut';

  @override
  String get outcomeAwaiting => 'Verdict en attente';

  @override
  String get outcomeNotRecorded => 'Aucun verdict enregistré';

  @override
  String get outcomeSourceDialog => 'Enregistré dans l\'application.';

  @override
  String get outcomeSourceLink => 'Enregistré via un lien rapide.';

  @override
  String get outcomeSourcePlateClear =>
      'Enregistré lors de la libération du plateau.';

  @override
  String get outcomeSourcePrinterCard =>
      'Enregistré depuis la carte imprimante.';

  @override
  String get outcomeSourceApi => 'Enregistré par API.';

  @override
  String get outcomeSourceReaction =>
      'Enregistré par une réaction dans le chat.';

  @override
  String get outcomeTitle => 'Comment votre impression est-elle sortie ?';

  @override
  String get outcomeGood => 'Bonne';

  @override
  String get outcomeReject => 'Rebut';

  @override
  String get outcomeLater => 'Me redemander plus tard';

  @override
  String get outcomeClear => 'Effacer le verdict';

  @override
  String get outcomeRejectReason => 'Raison du rebut (facultatif)';

  @override
  String get outcomeNoReason => 'Aucune raison';

  @override
  String get outcomeSaveReject => 'Enregistrer';

  @override
  String get outcomeRejectAndReprint => 'Réimprimer';

  @override
  String get outcomeSavedGood => 'Marquée comme bonne pièce';

  @override
  String get outcomeSavedReject => 'Marquée comme rebut';

  @override
  String get outcomeCleared => 'Verdict effacé';

  @override
  String get outcomeUnsupported =>
      'Le serveur n\'a pas enregistré le verdict. Mettez le serveur à jour pour consigner le résultat des impressions.';

  @override
  String get queueOptConfirmOutcome => 'Demander le résultat';

  @override
  String get queueOptConfirmOutcomeDesc =>
      'Demander si l\'impression est bien sortie une fois terminée';

  @override
  String get queueSettingsOutcomeHeader => 'Résultat de l\'impression';

  @override
  String get queueSettingsOutcomeDefaultTitle =>
      'Demander le résultat des nouvelles impressions';

  @override
  String get queueSettingsOutcomeDefaultDesc =>
      'Les nouveaux travaux demandent leur résultat par défaut : dans le formulaire d\'impression, où chaque travail peut encore le changer, et là où il n\'y a pas de formulaire, comme l\'ajout de plusieurs fichiers à la file d\'attente ou l\'exécution d\'un pipeline.';

  @override
  String get queueSettingsOutcomeExternalTitle =>
      'Demander aussi pour les impressions lancées hors de Bambuddy';

  @override
  String get queueSettingsOutcomeExternalDesc =>
      'Une impression lancée sur l\'imprimante, dans Bambu Studio ou dans Bambu Handy et archivée par Bambuddy reçoit aussi la demande de résultat.';

  @override
  String get queueSettingsOutcomePlateClearTitle =>
      'Compter les impressions sans réponse comme bonnes une fois le plateau confirmé vide';

  @override
  String get queueSettingsOutcomePlateClearDesc =>
      'Quand quelqu\'un confirme que le plateau est vide — ou, si cette confirmation est désactivée, quand le travail suivant de la file d\'attente part vers cette imprimante —, une impression terminée qui attend encore son verdict est enregistrée comme bonne pièce. Un lien de notification ouvert ensuite affiche seulement le résultat enregistré.';

  @override
  String get notifEvtOutcome => 'Demande de résultat';

  @override
  String get notifEvtOutcomeDesc =>
      'Quand une impression qui demande son résultat se termine : répondre « Bonne » ou « Rebut » depuis la notification';

  @override
  String get notifEvtBilling => 'Problèmes de facturation';

  @override
  String get notifEvtBillingDesc =>
      'Quand le serveur arrête une impression non autorisée ou ne peut pas facturer une impression terminée';

  @override
  String get notifBillingKillTitle => 'Impression non autorisée arrêtée';

  @override
  String notifBillingKillBody(String printer, String filename) {
    return 'Le coupe-circuit de facturation a arrêté une impression non autorisée sur $printer : $filename';
  }

  @override
  String get notifBillingChargeTitle => 'Échec de la facturation';

  @override
  String notifBillingChargeBody(String printer, String filename) {
    return 'La facturation de $filename sur $printer a échoué. La réserve de budget a été conservée ; consultez les journaux du serveur.';
  }

  @override
  String get notifBillingUnknownFile => 'fichier inconnu';

  @override
  String outcomeNotifTitle(String name) {
    return 'Comment est sortie l\'impression $name ?';
  }

  @override
  String get outcomeNotifBody =>
      'Répondez ici ou touchez pour voir d\'abord la photo de fin.';

  @override
  String get queueOptConfirmOutcomeSticky =>
      'Cette impression demande déjà son résultat et chaque réimpression aussi';

  @override
  String get wallModeTitle => 'Mode mural';

  @override
  String get wallModeExit => 'Quitter le mode mural';

  @override
  String get wallKeepAwakeTitle => 'Garder l\'écran allumé';

  @override
  String get wallKeepAwakeDesc =>
      'L\'écran reste allumé tant que le mode mural est ouvert. Si l\'option est désactivée, la mise en veille de l\'appareil s\'applique.';

  @override
  String get wallPanelFarm => 'Ferme';

  @override
  String get wallPanelSettings => 'Paramètres';

  @override
  String get wallPanelExpand => 'Déplier le panneau';

  @override
  String get wallPanelCollapse => 'Replier le panneau';

  @override
  String get wallErrorsTitle => 'Erreurs';

  @override
  String get wallNoFaults => 'Aucune erreur active';

  @override
  String wallQueueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dans la file d\'attente',
      one: '1 dans la file d\'attente',
    );
    return '$_temp0';
  }

  @override
  String get wallLivePaused => 'Direct en pause';

  @override
  String get wallLiveCameraTitle => 'Caméra en direct';

  @override
  String get wallLiveCameraDesc =>
      'Désactivée, chaque vignette n\'affiche que l\'état de l\'imprimante et n\'ouvre aucun flux vidéo.';

  @override
  String get wallPrintersTitle => 'Imprimantes sur le mur';

  @override
  String get wallAllHidden =>
      'Toutes les imprimantes sont masquées sur ce mur — affichez-les dans les paramètres.';

  @override
  String get controllerTitle => 'Contrôleur';

  @override
  String get controllerExit => 'Quitter le contrôleur';

  @override
  String get controllerSwitchPrinter => 'Changer d\'imprimante';

  @override
  String get controllerTabOverview => 'Aperçu';

  @override
  String get controllerPrinterGone =>
      'Cette imprimante n\'est plus sur le serveur.';

  @override
  String get controllerLiveBadge => 'EN DIRECT';

  @override
  String get controllerPreviewBadge => 'APERÇU DU FICHIER';

  @override
  String get controllerNoPreview => 'Aucun aperçu';

  @override
  String get controllerPower => 'Alimentation';

  @override
  String get controllerTabHeat => 'Chauffe';

  @override
  String get controllerNoChamberHeater => 'Pas de chauffage de chambre';

  @override
  String get controllerMoveLocked =>
      'Les axes sont verrouillés pendant l\'impression';

  @override
  String get controllerTabFilament => 'Filament';

  @override
  String get controllerTabFiles => 'Fichiers';

  @override
  String get controllerTabPrints => 'Impressions';

  @override
  String controllerQueueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tâches',
      one: '1 tâche',
      zero: 'Aucune tâche',
    );
    return '$_temp0';
  }

  @override
  String get controllerQueueEmpty => 'Aucune tâche n\'attend cette imprimante';

  @override
  String get controllerQueueCrossModel =>
      'Cette tâche a des imprimantes alternatives et démarre sur la première libre.';

  @override
  String get controllerQueueNoStart =>
      'Votre compte ne peut pas démarrer cette tâche.';

  @override
  String get controllerArchiveEmpty =>
      'Rien n\'a encore été imprimé sur cette imprimante';

  @override
  String get controllerArchiveLoadingMore =>
      'Chargement des impressions précédentes…';

  @override
  String get controllerFileNotSliced => 'Non découpé';

  @override
  String get controllerFileReasonNotSliced =>
      'Seuls les fichiers découpés peuvent être imprimés.';

  @override
  String controllerFileReasonModel(String model) {
    return 'Découpé pour $model, que cette imprimante ne prend pas en charge.';
  }

  @override
  String get controllerFilesReadOnly => 'Ce dossier est en lecture seule.';

  @override
  String get controllerPrintTitle => 'Préparer l\'impression';

  @override
  String get controllerPrintNow => 'Maintenant';

  @override
  String get controllerPrintNowAction => 'Imprimer maintenant';

  @override
  String controllerPrintAutoMatched(String printer) {
    return 'Associé automatiquement à $printer';
  }

  @override
  String get controllerPrintManualMapping => 'Association manuelle';

  @override
  String get controllerPrintResetMapping => 'Revenir à auto';

  @override
  String get controllerPrintNotLoaded => 'Non chargé';

  @override
  String controllerPrintUnmapped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filaments n\'ont pas d\'emplacement correspondant',
      one: '1 filament n\'a pas d\'emplacement correspondant',
    );
    return '$_temp0';
  }

  @override
  String get controllerPrintBusy =>
      'L\'imprimante est occupée. Le travail démarre dès qu\'elle est libre.';

  @override
  String get controllerPrintOffline =>
      'L\'imprimante est hors ligne. Le travail attend son retour.';

  @override
  String get controllerPrintJob => 'Tâche';

  @override
  String get controllerPrintOptions => 'Options';

  @override
  String get controllerPrintMore => 'Plus';

  @override
  String get controllerPrintMoreTitle => 'Plus d’options';

  @override
  String controllerPrintCostCenter(String name) {
    return 'Centre de coûts : $name';
  }

  @override
  String get controllerPrintNoCostCenter =>
      'Aucun centre de coûts pour imprimer';

  @override
  String get controllerPrintCostCentersRefused =>
      'Ce compte ne voit pas les centres de coûts';

  @override
  String get controllerPrintChamber => 'Cible chambre';

  @override
  String controllerPrintWrongModel(String model, String printer) {
    return 'Découpé pour $model ; cette imprimante est une $printer.';
  }

  @override
  String get controllerExtruder => 'Extrudeur';

  @override
  String get controllerEditSlot => 'Modifier l\'emplacement';

  @override
  String get controllerTouchToWake => 'Touchez pour réveiller';

  @override
  String get controllerPrintPaused => 'Impression en pause';

  @override
  String get controllerTabSettings => 'Réglages';

  @override
  String get controllerSaverTitle => 'Économiseur d\'écran';

  @override
  String get controllerSaverAfter => 'Démarre après';

  @override
  String get controllerSaverNever => 'Jamais';

  @override
  String get controllerSaverNeverTitle => 'Ne jamais assombrir l\'écran ?';

  @override
  String get controllerSaverNeverBody =>
      'Une image qui ne bouge jamais peut marquer l\'écran, surtout un écran OLED. Désactivez l\'économiseur seulement si vous acceptez ce risque.';

  @override
  String get controllerSaverNeverConfirm => 'Désactiver';

  @override
  String get controllerSaverBrightness => 'Luminosité';

  @override
  String get controllerSaverBrightnessHint =>
      'Luminosité de l\'écran pendant l\'économiseur';

  @override
  String get controllerWakeOnWarnings => 'Réveiller sur avertissement';

  @override
  String get controllerWakeOnWarningsHint =>
      'Les erreurs qui mettent l\'impression en pause le réveillent toujours.';

  @override
  String get controllerSaverPreview => 'Aperçu';

  @override
  String get controllerDisplayTitle => 'Affichage';

  @override
  String get controllerKeepAwakeHint =>
      'Le téléphone n\'éteint pas l\'écran. L\'économiseur fonctionne toujours.';

  @override
  String get controllerLiveCameraHint =>
      'Désactivée, affiche l\'aperçu du fichier.';

  @override
  String get controllerKeepAwake => 'Écran toujours allumé';

  @override
  String get controllerSaverNeedsAwake =>
      'Sans cette option, l\'économiseur est désactivé.';

  @override
  String get inventorySuppliersTitle => 'Fournisseurs';

  @override
  String get inventorySuppliersHint =>
      'Les fournisseurs sont les boutiques qui vous vendent le filament, pas la marque qui l\'a fabriqué. Associez-les à une bobine dans son formulaire ; un fournisseur encore associé à une bobine ne peut pas être supprimé.';

  @override
  String get inventorySuppliersEmpty => 'Aucun fournisseur pour le moment';

  @override
  String get inventorySuppliersLoadFailed =>
      'Impossible de charger les fournisseurs';

  @override
  String get inventorySupplierAdd => 'Ajouter';

  @override
  String get inventorySupplierNew => 'Nouveau fournisseur';

  @override
  String get inventorySupplierEdit => 'Modifier le fournisseur';

  @override
  String get inventorySupplierFieldName => 'Nom';

  @override
  String get inventorySupplierFieldWebsite => 'Site web';

  @override
  String get inventorySupplierFieldCustomerNumber => 'Votre numéro client';

  @override
  String inventorySupplierCustomerNumberValue(String number) {
    return 'N° client $number';
  }

  @override
  String get inventorySupplierNameSeparator =>
      'Le nom ne peut pas contenir de point-virgule';

  @override
  String get inventorySupplierNameTaken =>
      'Un fournisseur portant ce nom existe déjà';

  @override
  String get inventorySupplierSaved => 'Fournisseur enregistré';

  @override
  String get inventorySupplierDeleted => 'Fournisseur supprimé';

  @override
  String inventorySupplierDeleteTitle(String name) {
    return 'Supprimer $name ?';
  }

  @override
  String get inventorySupplierDeleteBody =>
      'Il est retiré de la liste des fournisseurs.';

  @override
  String inventorySupplierInUse(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Associé à $count bobines — retirez-le d\'abord de ces bobines',
      one: 'Associé à 1 bobine — retirez-le d\'abord de cette bobine',
    );
    return '$_temp0';
  }

  @override
  String get inventorySupplierInUseUnknown =>
      'Encore associé à une bobine — retirez-le d\'abord de celle-ci';

  @override
  String get inventorySupplierBoughtHere => 'Achetée ici';

  @override
  String inventorySupplierArticleValue(String number) {
    return 'Réf. $number';
  }

  @override
  String inventorySupplierQuotedPrice(String price) {
    return 'proposé à $price/kg';
  }

  @override
  String get inventorySupplierLinksHint =>
      'Où acheter ce produit. Indiquez la boutique qui vous a vendu cette bobine.';

  @override
  String get inventoryBulkSupplierLinksHint =>
      'Ajoutés à chaque bobine sélectionnée ; ses fournisseurs actuels sont conservés. « Achetée ici » remplace la boutique indiquée jusqu’ici.';

  @override
  String get inventorySupplierAssign => 'Ajouter un fournisseur';

  @override
  String get inventorySupplierUnassign => 'Retirer de cette bobine';

  @override
  String get inventorySupplierFieldArticle => 'Réf. article';

  @override
  String get inventorySupplierFieldQuotedPrice => 'Prix proposé/kg';

  @override
  String get inventorySupplierNoneLeft =>
      'Tous les fournisseurs sont déjà associés à cette bobine';

  @override
  String get statsBySupplier => 'Par fournisseur';

  @override
  String get statsBySupplierHint =>
      'Filament consommé sur les bobines achetées chez chaque fournisseur et son coût. Le stock compte les bobines actives et ne dépend pas de la période.';

  @override
  String get statsBySupplierFailed =>
      'Impossible de charger les chiffres des fournisseurs';

  @override
  String get statsByMaterialNumber => 'Par numéro de matériau';

  @override
  String get statsByMaterialNumberHint =>
      'Filament consommé sur les bobines partageant un même numéro de matériau et son coût. Le stock compte les bobines actives et ne dépend pas de la période.';

  @override
  String get statsByMaterialNumberFailed =>
      'Impossible de charger les chiffres par numéro de matériau';

  @override
  String statsSupplierDetail(String spools, String remaining, String cost) {
    return '$spools · $remaining en stock · coût $cost';
  }

  @override
  String get inventoryDetailSlot => 'Emplacement';

  @override
  String get inventoryDetailNotLoaded => 'Non chargée';

  @override
  String get inventoryDetailConsumedSinceReset =>
      'Consommé depuis la réinitialisation';

  @override
  String get inventoryLastDried => 'Dernier séchage';

  @override
  String get inventoryLastDriedNow => 'Maintenant';

  @override
  String get inventoryLastDriedHelp =>
      'Renseigné après un séchage AMS. Indiquez-le à la main pour une bobine séchée ailleurs.';

  @override
  String inventorySupplierArchivedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivées',
      one: '$count archivée',
    );
    return '$_temp0';
  }

  @override
  String get timeJustNow => 'À l’instant';

  @override
  String get timeNow => 'Maintenant';

  @override
  String timeMinutesAgo(int count) {
    return 'il y a $count min';
  }

  @override
  String timeInMinutes(int count) {
    return 'dans $count min';
  }

  @override
  String timeHoursAgo(int count) {
    return 'il y a $count h';
  }

  @override
  String timeInHours(int count) {
    return 'dans $count h';
  }

  @override
  String timeDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'il y a $count jours',
      one: 'il y a 1 jour',
    );
    return '$_temp0';
  }

  @override
  String timeInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'dans $count jours',
      one: 'dans 1 jour',
    );
    return '$_temp0';
  }

  @override
  String get queueHistory => 'Historique';

  @override
  String queueItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments',
      one: '1 élément',
    );
    return '$_temp0';
  }

  @override
  String get queueHistoryEmpty =>
      'Pas encore d’historique. Les impressions terminées, annulées et échouées apparaîtront ici.';

  @override
  String get queueHistoryShowMore => 'Afficher plus';

  @override
  String queueHistoryShowing(int shown, int total) {
    return 'Affichage de $shown sur $total';
  }

  @override
  String get queueHistorySort => 'Tri';

  @override
  String get queueHistorySortDate => 'Par date';

  @override
  String get queueHistorySortName => 'Par nom';

  @override
  String get queueHistorySortPrinter => 'Par imprimante';

  @override
  String get queueHistoryNewestFirst => 'Plus récents d’abord';

  @override
  String get queueHistoryOldestFirst => 'Plus anciens d’abord';

  @override
  String get queueHistoryClear => 'Effacer l’historique';

  @override
  String get queueHistoryClearTitle => 'Effacer l’historique ?';

  @override
  String queueHistoryClearMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Retirer les $count éléments de l’historique ?',
      one: 'Retirer 1 élément de l’historique ?',
    );
    return '$_temp0';
  }

  @override
  String queueHistoryCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments effacés.',
      one: '1 élément effacé.',
    );
    return '$_temp0';
  }

  @override
  String queueHistoryKeptForOrders(int kept) {
    return '$kept conservés, car des commandes en ont encore besoin.';
  }

  @override
  String get queueHistoryClearFailed => 'Impossible d’effacer l’historique.';

  @override
  String get queueHistoryNoClear =>
      'Vous n’avez pas l’autorisation d’effacer tout l’historique';

  @override
  String get queueHistoryRequeue => 'Remettre en file';

  @override
  String get queueHistoryNoRequeue =>
      'Vous n’avez pas l’autorisation de remettre en file';

  @override
  String get queueHistoryRemove => 'Retirer';

  @override
  String get queueHistoryNoRemove =>
      'Vous n’avez pas l’autorisation de retirer cet élément';

  @override
  String get queueHistoryRemoveTitle => 'Retirer de l’historique ?';

  @override
  String queueHistoryRemoveMessage(String name) {
    return 'Retirer « $name » de l’historique de la file ?';
  }

  @override
  String queueHistoryAddedBy(String name) {
    return 'Ajouté par $name';
  }

  @override
  String get queueHistoryBatch => 'Lot';

  @override
  String get queueHistoryRemoved => 'Élément retiré';

  @override
  String get queueHistoryKeptForOrder =>
      'Annulé au lieu d’être retiré : cette impression est la seule dont la commande puisse remettre cette plaque en file';

  @override
  String get queueBillingUseWeb =>
      'La facturation est activée sur ce serveur : chaque impression nécessite un centre de coûts que cette action ne peut pas définir. Ouvrez l’impression dans l’application pour en choisir un, ou utilisez Bambuddy dans un navigateur.';

  @override
  String get financeMenu => 'Finances';

  @override
  String get financeTitle => 'Finances';

  @override
  String get financeBalance => 'Solde du compte personnel';

  @override
  String get financeMyCostCenters => 'Mes centres de coûts';

  @override
  String get financeNoCostCenters => 'Aucun centre de coûts trouvé.';

  @override
  String financeAccountBalance(String amount) {
    return 'Solde du compte : $amount';
  }

  @override
  String get financeUnlimited => 'Illimité';

  @override
  String get financeBudgetMonthly => 'Budget mensuel';

  @override
  String get financeBudgetTotal => 'Budget total';

  @override
  String get financeBudgetNone => 'Aucun budget';

  @override
  String get financeRecentTransactions => 'Transactions récentes';

  @override
  String get financeType => 'Type';

  @override
  String get financeAllTypes => 'Tous les types';

  @override
  String get financeCostCenter => 'Centre de coûts';

  @override
  String get financeAllCostCenters => 'Tous les centres de coûts';

  @override
  String get financeTypePrintCharge => 'Coût d’impression';

  @override
  String get financeTypeDeposit => 'Dépôt';

  @override
  String get financeTypeWithdraw => 'Retrait';

  @override
  String get financeTypeAdjustment => 'Ajustement';

  @override
  String get financeNoTransactions => 'Aucune transaction disponible.';

  @override
  String get financeNoTransactionsForFilter =>
      'Aucune transaction ne correspond aux filtres choisis.';

  @override
  String financeBalanceAfter(String amount) {
    return 'Solde après : $amount';
  }

  @override
  String get financePartialAborted => 'Interrompue';

  @override
  String get financePartialFailed => 'Échouée';

  @override
  String get financePartialCancelled => 'Annulée';

  @override
  String get financeLoadMore => 'Charger plus';

  @override
  String financeShowing(int shown, int total) {
    return '$shown sur $total';
  }

  @override
  String get financeLoadFailed => 'Impossible de charger vos finances.';

  @override
  String get financeAddCharge => 'Ajouter le débit';

  @override
  String get financeButtonNewCenter => 'Nouveau centre';

  @override
  String get financeButtonWallet => 'Portefeuille';

  @override
  String get financeButtonManualPrint => 'Impression manuelle';

  @override
  String get financeAddManualPrint => 'Ajouter une impression manuelle';

  @override
  String get financeAddMember => 'Ajouter un membre';

  @override
  String get financeAdjustWallet => 'Ajuster le portefeuille';

  @override
  String get financeAdminView => 'Vue administrateur';

  @override
  String get financeAmount => 'Montant';

  @override
  String get financeAmountInvalid => 'Le montant doit être un nombre valide';

  @override
  String get financeAmountPositive => 'Le montant doit être supérieur à zéro';

  @override
  String get financeApplyAdjustment => 'Appliquer l’ajustement';

  @override
  String get financeBudgetType => 'Type de budget';

  @override
  String get financeCanPrint => 'Autorisé à imprimer';

  @override
  String financeConfirmDeleteCostCenter(String name) {
    return 'Supprimer le centre de coûts « $name » ?';
  }

  @override
  String get financeCostCenterCreated => 'Centre de coûts créé';

  @override
  String get financeCostCenterDeleted => 'Centre de coûts supprimé';

  @override
  String get financeCostCenterName => 'Nom';

  @override
  String get financeCostCenterNameRequired =>
      'Le nom du centre de coûts est obligatoire';

  @override
  String get financeCostCenterRequired => 'Veuillez choisir un centre de coûts';

  @override
  String get financeCostCenters => 'Centres de coûts';

  @override
  String get financeCostCenterUpdated => 'Centre de coûts mis à jour';

  @override
  String get financeCreate => 'Créer';

  @override
  String get financeCreateCostCenter => 'Créer un centre de coûts';

  @override
  String get financeDelete => 'Supprimer';

  @override
  String get financeDeleteBlockedReservations =>
      'Ce centre de coûts ne peut pas être supprimé tant que des impressions en file réservent une partie de son budget.';

  @override
  String get financeDeleteBlockedTransactions =>
      'Ce centre de coûts ne peut pas être supprimé tant que des transactions y font référence.';

  @override
  String get financeDeleteCostCenter => 'Supprimer le centre de coûts';

  @override
  String get financeDeleteTransaction => 'Supprimer la transaction';

  @override
  String get financeDeleteTransactionConfirm =>
      'Supprimer cette transaction ? Les soldes seront recalculés automatiquement.';

  @override
  String get financeRebuildLedger =>
      'Reconstruire le grand livre du portefeuille';

  @override
  String get financeRebuildLedgerConfirm =>
      'Cela reconstruit les soldes cumulés du grand livre du portefeuille pour réparer les valeurs historiques. À n’exécuter que si vous savez ce que vous faites.';

  @override
  String get financeRebuildLedgerRun => 'Exécuter';

  @override
  String get financeLedgerRebuilt => 'Grand livre reconstruit';

  @override
  String get financeDepositDone => 'Dépôt effectué';

  @override
  String get financeDescription => 'Description (facultatif)';

  @override
  String get financeEdit => 'Modifier';

  @override
  String get financeEditCostCenter => 'Modifier le centre de coûts';

  @override
  String get financeEditTransaction => 'Modifier la transaction';

  @override
  String get financeManageMembers => 'Gérer les membres du centre de coûts';

  @override
  String get financeManualPrintDone =>
      'Débit d’impression manuel ajouté et registre recalculé';

  @override
  String get financeMemberCanPrint => 'Le membre peut imprimer';

  @override
  String get financeMemberCanPrintHint =>
      'Sans cela, le membre voit le centre de coûts, mais ne peut pas lui imputer d’impressions.';

  @override
  String get financeMemberRemoved => 'Membre retiré';

  @override
  String get financeMembers => 'Membres';

  @override
  String get financeMemberSaved => 'Membre enregistré';

  @override
  String get financeNoCostCenter => 'Aucun centre de coûts';

  @override
  String get financeNoEligibleUsers => 'Aucun utilisateur disponible';

  @override
  String get financeNoMembers => 'Aucun membre assigné.';

  @override
  String get financePersonalView => 'Vue personnelle';

  @override
  String get financePrivateBudgetOnly =>
      'Un centre de coûts personnel garde son nom ; seul son budget peut changer. Mettez 0 pour l’empêcher d’imprimer.';

  @override
  String get financeRemoveMember => 'Retirer le membre';

  @override
  String get financeSave => 'Enregistrer';

  @override
  String get financeNoUser => 'Aucun utilisateur';

  @override
  String get financeDeletedUser => 'Utilisateur supprimé';

  @override
  String get financeShared => 'Partagé';

  @override
  String get financeTransactionDeleted => 'Transaction supprimée';

  @override
  String get financeTransactionEdited =>
      'Transaction mise à jour et registre recalculé';

  @override
  String get financeTransactions => 'Transactions';

  @override
  String get financeUser => 'Utilisateur';

  @override
  String get financeUserRequired => 'Veuillez choisir un utilisateur';

  @override
  String financeUserWithId(int id) {
    return 'Utilisateur n° $id';
  }

  @override
  String get financeWithdrawDone => 'Retrait effectué';

  @override
  String get queueBillingCostCentersRefused =>
      'La facturation est activée sur ce serveur : chaque impression nécessite un centre de coûts, mais ce compte ne peut pas lister les siens dans l’application. Mettez en file, modifiez et lancez cette impression dans Bambuddy depuis un navigateur.';

  @override
  String get queueBillingNoCostCenter =>
      'Aucun centre de coûts actif n’est disponible pour imprimer. Demandez à un administrateur de vous accorder l’accès à l’impression.';

  @override
  String get queueCostCenterTitle => 'Centre de coûts';

  @override
  String queueCostCenterPersonal(String name) {
    return '$name (personnel)';
  }

  @override
  String get queueCostCenterUnlimited =>
      'Illimité : aucun budget n’est défini.';

  @override
  String get queueCostCenterLoadFailed =>
      'Impossible de charger vos centres de coûts.';

  @override
  String queueEstimatedCost(String amount) {
    return 'Coût estimé : $amount';
  }

  @override
  String get queueCostNotAvailable => 'n. d.';

  @override
  String queueEstimatedCostForCopies(String amount) {
    return 'total : $amount';
  }

  @override
  String get queueInsufficientBudget =>
      'Budget dépassé pour ce centre de coûts.';

  @override
  String get queueBillingEstimateRequired =>
      'Le serveur n’a pas pu calculer le coût de cette impression, car le fichier n’indique aucune consommation de filament, et un centre de coûts en a besoin.';

  @override
  String get queueBillingCostCenterInactive =>
      'Ce centre de coûts n’est plus actif. Choisissez-en un autre.';

  @override
  String get queueBillingCostCenterNoAccess =>
      'Vous n’avez pas le droit d’imprimer avec ce centre de coûts. Choisissez-en un autre.';

  @override
  String get queueBillingBudgetExceeded =>
      'Cette impression coûte davantage que le budget restant de ce centre de coûts.';

  @override
  String get labelPrinterTitle => 'Imprimante d\'étiquettes';

  @override
  String get labelPrinterIntro =>
      'Un serveur d\'impression distinct pour imprimantes d\'étiquettes Brother QL. Les étiquettes de bobines lui sont envoyées directement, sans passer par la boîte de dialogue d\'impression du système.';

  @override
  String get labelPrinterNotSet => 'Aucune imprimante d\'étiquettes choisie';

  @override
  String labelPrinterReady(String model, String label) {
    return '$model · étiquettes $label';
  }

  @override
  String get labelPrinterPrinterOff =>
      'Le serveur répond, mais l\'imprimante n\'est pas connectée';

  @override
  String get labelPrinterOffline => 'Aucune réponse';

  @override
  String labelPrinterWrongStock(String label) {
    return 'Étiquettes $label chargées, alors que celles des bobines demandent du 62 × 29 mm';
  }

  @override
  String get labelPrinterSearch => 'Chercher sur le réseau';

  @override
  String get labelPrinterSearching => 'Recherche…';

  @override
  String get labelPrinterNoneFound =>
      'Rien trouvé. Vérifiez que le téléphone est sur le même Wi-Fi, ou saisissez l\'adresse ci-dessous.';

  @override
  String get labelPrinterDiscoveryFailed =>
      'La recherche sur le réseau n\'est pas disponible sur cet appareil';

  @override
  String get labelPrinterAddress => 'Adresse du serveur';

  @override
  String get labelPrinterSave => 'Enregistrer';

  @override
  String get labelPrinterRemove => 'Retirer';

  @override
  String get labelPrinterNotAServer =>
      'Aucun serveur d\'impression d\'étiquettes ne répond à cette adresse';

  @override
  String get labelPrinterVlanNote =>
      'La recherche ne traverse ni les VLAN ni le Wi-Fi invité ; saisissez alors l\'adresse à la main.';

  @override
  String get labelPrinterPrintOn => 'Imprimer sur l\'imprimante d\'étiquettes';

  @override
  String get labelPrinterSent => 'Envoyé à l\'imprimante d\'étiquettes';

  @override
  String get labelPrinterFailed =>
      'L\'imprimante d\'étiquettes n\'a pas accepté le travail';

  @override
  String get labelPrinterUnreachable =>
      'L\'imprimante d\'étiquettes ne répond pas';

  @override
  String labelPrinterRefused(String detail) {
    return 'L\'imprimante d\'étiquettes a refusé le travail : $detail';
  }

  @override
  String get labelPrinterSetUp => 'Configurer une imprimante d\'étiquettes';

  @override
  String get labelPrinterSetUpHint =>
      'Imprimez ces étiquettes sur un serveur d\'impression Brother QL de votre réseau';

  @override
  String get labelOptionsTitle => 'Options d\'impression';

  @override
  String get labelFieldsTitle => 'Imprimer sur l\'étiquette';

  @override
  String get labelFieldsReset => 'Rétablir les valeurs par défaut';

  @override
  String get labelFieldBrand => 'Marque';

  @override
  String get labelFieldMaterial => 'Matériau et sous-type';

  @override
  String get labelFieldHex => 'Code couleur';

  @override
  String get labelFieldName => 'Couleur ou nom du filament';

  @override
  String get labelFieldLocation => 'Emplacement de stockage';

  @override
  String get labelFieldMaterialNumber => 'Numéro de matériau';

  @override
  String get labelFieldTemps => 'Température de la buse';

  @override
  String get labelFieldWeight => 'Poids net';

  @override
  String get labelFieldNote => 'Note';

  @override
  String get labelFieldAdded => 'Date d\'ajout';

  @override
  String get labelFieldQr => 'Code QR';

  @override
  String get labelFieldSpoolId => 'ID de la bobine';

  @override
  String get labelFormatTitle => 'Sortie';

  @override
  String get labelFormatPngHint =>
      'Réglez la résolution sur celle de votre imprimante. Plusieurs étiquettes arrivent dans un ZIP.';

  @override
  String get labelDpiTitle => 'Résolution';

  @override
  String get labelSendToTitle => 'Envoyer vers';

  @override
  String get labelSendSystem => 'Boîte d\'impression';

  @override
  String get labelSendShare => 'Partager';

  @override
  String get labelSendSave => 'Enregistrer dans un fichier';

  @override
  String get labelSendPrinter => 'Imprimante d\'étiquettes';

  @override
  String get labelPrinterCopies => 'Copies';

  @override
  String get labelPrinterCutAtEnd => 'Couper après la dernière étiquette';

  @override
  String get labelPrinterCutEvery => 'Étiquettes entre deux coupes';

  @override
  String get labelPrinterCutEveryHint =>
      'Avec 0, il n\'y a pas de coupe entre les étiquettes.';

  @override
  String get labelCutEveryLess => 'Une étiquette de moins entre les coupes';

  @override
  String get labelCutEveryMore => 'Une étiquette de plus entre les coupes';

  @override
  String get labelSaved => 'Étiquettes enregistrées';

  @override
  String get printerLocationsMenu => 'Emplacements des imprimantes';

  @override
  String printerLocationsSubtitle(int grouped, int ungrouped) {
    return 'Dans un emplacement : $grouped, sans emplacement : $ungrouped';
  }

  @override
  String get printerLocationsSearch => 'Rechercher un emplacement';

  @override
  String get printerLocationsHideEmpty => 'Masquer les vides';

  @override
  String get printerLocationsSortNameAsc => 'Nom A→Z';

  @override
  String get printerLocationsSortNameDesc => 'Nom Z→A';

  @override
  String get printerLocationsSortCountAsc => 'Moins d\'imprimantes';

  @override
  String get printerLocationsSortCountDesc => 'Plus d\'imprimantes';

  @override
  String get printerLocationsSort => 'Trier';

  @override
  String get printerLocationsSelect => 'Sélectionner';

  @override
  String get printerLocationsDone => 'Terminé';

  @override
  String get printerLocationsNew => 'Nouvel emplacement';

  @override
  String get printerLocationsCreateTitle => 'Créer un emplacement';

  @override
  String get printerLocationsEditTitle => 'Modifier l\'emplacement';

  @override
  String get printerLocationsCreate => 'Créer';

  @override
  String get printerLocationsSave => 'Enregistrer';

  @override
  String get printerLocationsFieldName => 'Nom de l\'emplacement';

  @override
  String get printerLocationsFieldIcon => 'Icône';

  @override
  String get printerLocationsFieldColor => 'Couleur';

  @override
  String get printerLocationsNoColor => 'Aucune couleur';

  @override
  String get printerLocationsEmpty =>
      'Aucun emplacement d\'imprimante pour l\'instant';

  @override
  String get printerLocationsNoResults =>
      'Aucun emplacement ne correspond à la recherche';

  @override
  String printerLocationsPrinterCount(int count) {
    return 'Imprimantes : $count';
  }

  @override
  String get printerLocationsNoPrinters =>
      'Aucune imprimante dans cet emplacement';

  @override
  String get printerLocationsSelectPrinter => 'Sélectionner l\'imprimante';

  @override
  String get printerLocationsMove => 'Déplacer vers un autre emplacement';

  @override
  String get printerLocationsMoveButton => 'Déplacer';

  @override
  String get printerLocationsRemoveFromLocation => 'Retirer de l\'emplacement';

  @override
  String printerLocationsUngrouped(int count) {
    return 'Imprimantes sans emplacement : $count';
  }

  @override
  String get printerLocationsSelectAll => 'Tout sélectionner';

  @override
  String get printerLocationsDeselectAll => 'Tout désélectionner';

  @override
  String printerLocationsSelected(int count) {
    return 'Sélectionnées : $count';
  }

  @override
  String get printerLocationsDeleteSelected => 'Supprimer la sélection';

  @override
  String get printerLocationsMoveTitle => 'Déplacer l\'imprimante';

  @override
  String printerLocationsMoveTitleMany(int count) {
    return 'Déplacer les imprimantes ($count)';
  }

  @override
  String get printerLocationsTargetHint => 'Choisir un emplacement';

  @override
  String get printerLocationsNoLocation => 'Aucun emplacement';

  @override
  String get printerLocationsDeleteTitle => 'Supprimer l\'emplacement';

  @override
  String printerLocationsDeleteTitleMany(int count) {
    return 'Supprimer les emplacements ($count)';
  }

  @override
  String printerLocationsDeleteMessage(String names, int count) {
    return 'Supprimer $names ? Imprimantes restant sans emplacement : $count.';
  }

  @override
  String get printerLocationsCreated => 'Emplacement créé';

  @override
  String get printerLocationsSaved => 'Emplacement enregistré';

  @override
  String printerLocationsDeleted(int count) {
    return 'Emplacements supprimés : $count';
  }

  @override
  String printerLocationsMoved(int count) {
    return 'Imprimantes déplacées : $count';
  }

  @override
  String get printerLocationsNameTaken =>
      'Un emplacement portant ce nom existe déjà';

  @override
  String get printerLocationsReadOnly =>
      'Seul un compte utilisateur peut modifier les emplacements ; une clé d\'API ne peut que les lire.';

  @override
  String get dashboardSortTitle => 'Trier par';

  @override
  String get dashboardSortName => 'Nom';

  @override
  String get dashboardSortModel => 'Modèle';

  @override
  String get dashboardSortLocation => 'Emplacement';

  @override
  String get dashboardSortEta => 'Temps restant';

  @override
  String get dashboardSortAscending => 'Croissant';

  @override
  String get dashboardSortDescending => 'Décroissant';

  @override
  String get dashboardLocationAll => 'Tous les emplacements';

  @override
  String get dashboardGroupUngrouped => 'Sans emplacement';

  @override
  String get dashboardGroupUnknownModel => 'Modèle inconnu';

  @override
  String get announcementsTitle => 'Annonces';

  @override
  String announcementsUnread(int count) {
    return 'Annonces non lues : $count';
  }

  @override
  String get announcementsEmpty => 'Aucune annonce pour le moment.';

  @override
  String get linkedAppsTitle => 'Applications liées';

  @override
  String get linkedAppsEmpty => 'Aucune application liée.';

  @override
  String announcementsEarlier(int count) {
    return 'Précédentes ($count)';
  }

  @override
  String get announcementsNew => 'Nouveau';

  @override
  String get announcementsReadMore => 'En savoir plus';

  @override
  String get announcementsSource =>
      'Les entrées Bambuddy viennent de ses développeurs et sont récupérées depuis GitHub.';

  @override
  String get announcementLevelInfo => 'Information';

  @override
  String get announcementLevelImportant => 'Importante';

  @override
  String get announcementLevelCritical => 'Critique';

  @override
  String get announcementsMarkAllRead => 'Tout marquer comme lu';

  @override
  String archiveRunCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count passages',
      one: '1 passage',
    );
    return '$_temp0';
  }

  @override
  String archiveLayerCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count couches',
      one: '1 couche',
    );
    return '$_temp0';
  }

  @override
  String archiveObjectCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count objets',
      one: '1 objet',
    );
    return '$_temp0';
  }

  @override
  String get archivePrintCost => 'Coût d’impression';

  @override
  String archiveSlicedFor(String model) {
    return 'Tranché pour $model';
  }

  @override
  String archiveTimeDetail(String estimated, String actual) {
    return 'Estimé $estimated, réel $actual';
  }

  @override
  String get archiveOpenLink => 'Lien';

  @override
  String archiveSlot(int slot) {
    return 'emplacement $slot';
  }

  @override
  String get tourDemoNote =>
      'Données de démo : rien de ce que vous faites ici n\'atteint vos imprimantes.';

  @override
  String get tourSkip => 'Passer la visite';

  @override
  String get tourNext => 'Suivant';

  @override
  String get tourFinish => 'Terminer';

  @override
  String tourStepCounter(int current, int total) {
    return 'Étape $current sur $total';
  }

  @override
  String get tourStepTabs =>
      'La barre du bas regroupe les sections principales : File d\'attente, Archives, Maintenance et Filaments. Ouvrez chacune d\'elles.';

  @override
  String get tourStepDrawer =>
      'Ouvrez le menu. Les autres sections s\'y trouvent : Gestionnaire de fichiers, Statistiques, Projets, Sources de modèles et les paramètres.';

  @override
  String get tourStepEditPrinter =>
      'Appuyez longuement sur le nom d\'une imprimante pour la modifier.';

  @override
  String get tourStepReorder =>
      'Saisissez la poignée et faites glisser la tâche pour changer l\'ordre d\'impression.';

  @override
  String get tourStepSwipe =>
      'Balayez une tâche vers la gauche pour la retirer de la file d\'attente.';

  @override
  String get tourStepSelect =>
      'Appuyez longuement sur une impression pour en sélectionner plusieurs à la fois. Le Gestionnaire de fichiers et les Filaments fonctionnent de la même façon.';

  @override
  String get tourStepWall =>
      'Le mode mural affiche toute la ferme sur un seul écran, par exemple sur une tablette près des imprimantes. Il s\'ouvre depuis ce menu.';

  @override
  String get tourStepStats =>
      'Les statistiques montrent la consommation de filament, les coûts et la part des impressions réussies. Touchez Statistiques pour les ouvrir.';

  @override
  String get tourStepDone =>
      'C\'est tout. Tous les gestes sont listés dans Paramètres de l\'application → Astuces, d\'où vous pouvez aussi relancer cette visite.';

  @override
  String get tipsTitle => 'Astuces';

  @override
  String get tipsSubtitle => 'Gestes cachés et visite guidée';

  @override
  String get tipsRunTour => 'Lancer la visite guidée';

  @override
  String get tipsEditPrinterTitle => 'Modifier une imprimante';

  @override
  String get tipsEditPrinterBody =>
      'Appuyez longuement sur le nom de l\'imprimante sur sa carte.';

  @override
  String get tipsReorderTitle => 'Ordre d\'impression';

  @override
  String get tipsReorderBody =>
      'Dans la file d\'attente, faites glisser une tâche par la poignée à sa gauche.';

  @override
  String get tipsSwipeTitle => 'Supprimer';

  @override
  String get tipsSwipeBody =>
      'Balayez vers la gauche une tâche de la file d\'attente ou une impression des archives.';

  @override
  String get tipsSelectTitle => 'Sélectionner plusieurs éléments';

  @override
  String get tipsSelectBody =>
      'Appuyez longuement sur un élément des archives, du gestionnaire de fichiers ou des filaments.';

  @override
  String get tipsZoomTitle => 'Ignorer des objets';

  @override
  String get tipsZoomBody =>
      'Écartez deux doigts pour agrandir le plateau ; touchez deux fois pour revenir à la vue d\'ensemble.';

  @override
  String get tipsTrimTitle => 'Découper un timelapse';

  @override
  String get tipsTrimBody =>
      'Faites glisser les poignées de la bande d\'images ; touchez ou faites glisser ailleurs pour déplacer la tête de lecture.';

  @override
  String get tipsWallTitle => 'Mode mural';

  @override
  String get tipsWallBody =>
      'Sur l\'écran Imprimantes, ouvrez le menu ⋮ et choisissez Mode mural.';

  @override
  String get archiveRunsTitle => 'Impressions';

  @override
  String get archiveRunsEmpty => 'Ce fichier n\'a pas encore été imprimé.';

  @override
  String archiveRunsBeforeLog(String status) {
    return 'Imprimé avant que Bambuddy n\'enregistre chaque impression : $status.';
  }

  @override
  String get archiveRunsPlateEmpty => 'Ce plateau n\'a pas encore été imprimé.';

  @override
  String get archiveRunsAllPlates => 'Tous les plateaux';

  @override
  String archiveRunPlate(int plate) {
    return 'Plateau $plate';
  }

  @override
  String get archiveRunNoPrinter => 'Imprimante supprimée';

  @override
  String archiveRunWithEstimate(String value, String estimate) {
    return '$value (estimé $estimate)';
  }

  @override
  String archiveRunTimeVsEstimate(String value, String estimate, String delta) {
    return '$value / $estimate ($delta)';
  }

  @override
  String archiveRunTimeOf(String value, String estimate) {
    return '$value sur $estimate';
  }

  @override
  String get archiveRunStartedEnded => 'Début / fin';

  @override
  String get archiveRunEnergy => 'Énergie';

  @override
  String get archiveRunFailureReason => 'Raison de l\'échec';

  @override
  String get archiveRunStartedBy => 'Lancée par';

  @override
  String get archiveRunNote => 'Note sur cette impression';

  @override
  String get archiveRunVideo => 'Vidéo timelapse';

  @override
  String archiveRunPhotos(int count) {
    return 'Photos ($count)';
  }

  @override
  String archiveGoodCount(int count) {
    return 'Réussies : $count';
  }

  @override
  String archiveFailedCount(int count) {
    return 'Échouées : $count';
  }

  @override
  String get archiveRunSetOutcome => 'Indiquer le résultat';

  @override
  String get archiveRunChangeOutcome => 'Modifier le résultat';

  @override
  String get archiveRunAddNote => 'Ajouter une note';

  @override
  String get archiveRunEditNote => 'Modifier la note';

  @override
  String get archiveRunNoteSaved => 'Note enregistrée';

  @override
  String get archivePlatesTitle => 'Plateaux';

  @override
  String archivePlateEstimate(String value) {
    return 'Estimation $value';
  }

  @override
  String archivePlateLastVsEstimate(String value) {
    return 'Dernière impression vs estimation : $value';
  }

  @override
  String get archivePrintThisPlate => 'Imprimer ce plateau';

  @override
  String get archiveShowPlatePrints => 'Voir ses impressions';

  @override
  String get archiveRunReprint => 'Réimprimer cette impression';

  @override
  String archiveMergeBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count groupes d\'archives en double',
      one: '1 groupe d\'archives en double',
    );
    return '$_temp0';
  }

  @override
  String get archiveMergeButton => 'Fusionner';

  @override
  String get archiveMergeDismiss => 'Masquer';

  @override
  String get archiveMergeMenu => 'Fusionner les doublons';

  @override
  String get archiveMergeTitle => 'Fusionner les archives en double';

  @override
  String get archiveMergeEffectKeep =>
      'L\'archive la plus ancienne de chaque groupe est conservée et reprend toutes les impressions des autres, avec leurs photos, vidéos et fichiers.';

  @override
  String get archiveMergeEffectLinks =>
      'Les autres disparaissent des archives ; leurs anciens liens ouvrent celle dans laquelle elles ont été fusionnées.';

  @override
  String get archiveMergeEffectMoney =>
      'Les débits du portefeuille et les réservations de budget restent là où ils ont été enregistrés.';

  @override
  String get archiveMergeNone => 'Aucun doublon à fusionner.';

  @override
  String archiveMergeMember(String name, String date, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impressions',
      one: '1 impression',
    );
    return '$name · créée le $date · $_temp0';
  }

  @override
  String get archiveMergeStays => 'Conservée';

  @override
  String get archiveMergeWaiting => 'Écartés pour l\'instant';

  @override
  String get archiveMergeLeftOut => 'Écartés lors de la fusion';

  @override
  String get archiveMergeSkipBusy =>
      'En cours d\'utilisation : impression, file d\'attente ou impression récente. Réessayez plus tard.';

  @override
  String get archiveMergeSkipConflicting =>
      'Les archives contiennent des fichiers source ou de conception différents, ou des vidéos. Gardez-en d\'abord un à la main.';

  @override
  String get archiveMergeSkipFailed => 'La fusion a échoué.';

  @override
  String get archiveMergeSkipNotAGroup =>
      'Ce n\'est plus un groupe de doublons.';

  @override
  String archiveMergeAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fusionner $count groupes',
      one: 'Fusionner 1 groupe',
    );
    return '$_temp0';
  }

  @override
  String get archiveMergeConfirmBody =>
      'Cela ne peut pas être annulé dans l\'application.';

  @override
  String archiveMergeDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count groupes fusionnés.',
      one: '1 groupe fusionné.',
    );
    return '$_temp0';
  }

  @override
  String archiveMergeDoneSome(int count, int left) {
    return 'Fusionnés : $count. Écartés : $left.';
  }

  @override
  String get archiveCalendarView => 'Calendrier';

  @override
  String get archiveListView => 'Liste';

  @override
  String get archiveCalendarToday => 'Aujourd\'hui';

  @override
  String get archiveCalendarPrevious => 'Mois précédent';

  @override
  String get archiveCalendarNext => 'Mois suivant';

  @override
  String get archiveCalendarPrints => 'Impressions ce mois-ci';

  @override
  String get archiveCalendarSuccessful => 'Réussies';

  @override
  String get archiveCalendarFailed => 'Échouées';

  @override
  String get archiveCalendarNoPrints => 'Aucune impression ce jour-là';

  @override
  String get archiveCalendarSelectDay =>
      'Sélectionnez un jour pour voir ses impressions';

  @override
  String archiveCalendarDay(String date, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impressions',
      one: '1 impression',
      zero: 'aucune impression',
    );
    return '$date : $_temp0';
  }

  @override
  String get serverSettingsWledSubtitle =>
      'Préréglages lumineux selon l\'état de l\'imprimante';

  @override
  String get wledTitle => 'WLED';

  @override
  String get wledDescription =>
      'Les couleurs et les effets se règlent dans WLED. Le serveur bascule seulement sur le préréglage associé à l\'état de l\'imprimante.';

  @override
  String get wledPrinter => 'Imprimante';

  @override
  String get wledEnabled => 'Intégration WLED';

  @override
  String get wledEnabledDesc =>
      'Changer de préréglage quand l\'état de l\'imprimante change';

  @override
  String get wledUrl => 'Adresse WLED';

  @override
  String get wledUrlRequired => 'Requise tant que l\'intégration est active';

  @override
  String get wledLoadPresets => 'Charger les préréglages';

  @override
  String get wledTestConnection => 'Tester la connexion';

  @override
  String wledConnected(String name) {
    return 'Connecté à $name';
  }

  @override
  String wledConnectedVersion(String name, String version) {
    return 'Connecté à $name, version $version';
  }

  @override
  String get wledUnreachable => 'WLED ne répond pas';

  @override
  String wledPresetsLoaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count préréglages chargés',
      one: '1 préréglage chargé',
      zero: 'WLED n\'a aucun préréglage',
    );
    return '$_temp0';
  }

  @override
  String get wledPresetsOffline =>
      'WLED est injoignable. Les préréglages enregistrés sont conservés.';

  @override
  String get wledMappingHeader => 'Préréglage par état';

  @override
  String get wledSegmentHint =>
      'En créant un préréglage dans WLED, sélectionnez son segment et activez « Checked segments only ».';

  @override
  String get wledNoPreset => 'Aucun préréglage';

  @override
  String wledPresetSaved(int id) {
    return 'Préréglage enregistré $id';
  }

  @override
  String wledPresetOption(String name, int id) {
    return '$name ($id)';
  }

  @override
  String wledTestPreset(String state) {
    return 'Tester le préréglage $state';
  }

  @override
  String get wledPresetTested => 'Préréglage activé';

  @override
  String get wledPresetTestFailed => 'WLED n\'a pas changé de préréglage';

  @override
  String get wledFinishedTimeout => 'Retour à « Inactive » après (secondes)';

  @override
  String get wledFinishedTimeoutHint =>
      'Secondes après la fin d\'une impression avant le préréglage « Inactive ». 0 le désactive.';

  @override
  String get wledFinishedTimeoutInvalid => 'Un nombre entier de 0 à 86400';

  @override
  String get wledSave => 'Enregistrer';

  @override
  String get wledSaved => 'Réglages WLED enregistrés';

  @override
  String wledRefused(String reason) {
    return 'Refusé : $reason';
  }

  @override
  String get wledNoPrinters => 'Aucune imprimante à configurer';

  @override
  String get wledStateIdle => 'Inactive';

  @override
  String get wledStatePrepare => 'Préparation';

  @override
  String get wledStatePrinting => 'En impression';

  @override
  String get wledStatePaused => 'En pause';

  @override
  String get wledStateFinished => 'Terminée';

  @override
  String get wledStateError => 'Erreur';

  @override
  String get wledStateQueueWaiting => 'Plateau à libérer';

  @override
  String get wledStateFilamentProblem => 'Problème de filament';

  @override
  String get wledStateHmsError => 'Erreur HMS';

  @override
  String get wledStateOffline => 'Hors ligne';

  @override
  String get fmMoveBlockedCurrent => 'Déjà ici';

  @override
  String get fmMoveBlockedSelf => 'Le dossier déplacé';

  @override
  String get fmMoveBlockedInside => 'Dans le dossier déplacé';

  @override
  String get fmMoveBlockedExternal => 'Dossier externe';

  @override
  String get fmMoveBlockedNotWritable => 'Ni à vous ni partagé';

  @override
  String get fmMoveBlockedReadOnly => 'Dossier en lecture seule';

  @override
  String get fmNotMoved => 'Fichier non déplacé';

  @override
  String fmNotMovedReason(String reason) {
    return 'Fichier non déplacé : $reason';
  }

  @override
  String get aiDetectionSafe => 'Sûr';

  @override
  String get aiDetectionWarning => 'Avertissement';

  @override
  String get aiDetectionFailure => 'Échec';

  @override
  String get aiDetectionNotChecking => 'Ne vérifie pas';

  @override
  String get aiDetectionStarting => 'Démarrage';

  @override
  String aiDetectionTipStatus(String status) {
    return 'Détection d\'échec par IA : $status';
  }

  @override
  String aiDetectionTipScore(String status, String score) {
    return 'Détection d\'échec par IA : $status (score $score)';
  }

  @override
  String aiDetectionTipQuality(String status, int quality) {
    return 'Détection d\'échec par IA : $status (qualité d\'impression $quality/10)';
  }

  @override
  String aiDetectionTipError(String reason) {
    return 'La détection d\'échec par IA ne vérifie pas cette impression : $reason';
  }

  @override
  String get aiDetectionTipErrorNoReason =>
      'La détection d\'échec par IA ne vérifie pas cette impression';

  @override
  String get aiDetectionTipStarting =>
      'Détection d\'échec par IA : en attente du premier résultat';

  @override
  String get aiDetectionLimitReached => 'limite d\'utilisation atteinte';

  @override
  String notifLowStockTitle(String percent) {
    return 'Filament bas en dessous de $percent %';
  }

  @override
  String get notifLowStockDesc =>
      'Défini sur le serveur pour tous. Le seuil propre à une bobine prévaut.';

  @override
  String get notifLowStockEdit => 'Modifier le seuil de filament bas';

  @override
  String get notifLowStockInputLabel => 'Pourcentage du poids de l\'étiquette';

  @override
  String get notifLowStockInvalid => 'Saisissez un nombre de 0,1 à 99,9.';

  @override
  String get pandaBreath => 'Panda Breath';

  @override
  String get pandaBreathSent => 'Envoyé au Panda Breath';

  @override
  String get pandaBreathOffline => 'Chauffage hors ligne';

  @override
  String get pandaBreathTurnOn => 'Allumer';

  @override
  String get pandaBreathTurnOff => 'Éteindre';

  @override
  String get pandaBreathMode => 'Mode';

  @override
  String get pandaBreathModeOn => 'Toujours allumé';

  @override
  String get pandaBreathModeDrying => 'Séchage';

  @override
  String pandaBreathDryingLeft(int minutes) {
    return 'Séchage, encore $minutes min';
  }

  @override
  String pandaBreathTarget(int max) {
    return 'Température cible 0–$max °C';
  }

  @override
  String get queueSettingsDispatchLabel =>
      'Imprimante pour les travaux de modèle quelconque';

  @override
  String get queueSettingsDispatchDesc =>
      'Quelle imprimante reçoit un travail mis en file pour tout un modèle. Les imprimantes occupées ou hors ligne sont passées.';

  @override
  String get queueSettingsDispatchFewestHours =>
      'Le moins d\'heures d\'impression';

  @override
  String get queueSettingsDispatchMostHours =>
      'Le plus d\'heures d\'impression';

  @override
  String get queueSettingsDispatchLeastRecentlyUsed =>
      'Inactive depuis le plus longtemps';

  @override
  String get queueSettingsDispatchPriority => 'Priorité de l\'imprimante';

  @override
  String get editPrinterDispatchPriority =>
      'Priorité pour les travaux de modèle quelconque';

  @override
  String get editPrinterDispatchPriorityHelp =>
      'Le plus petit nombre passe en premier, vide en dernier. S\'applique quand les travaux de modèle quelconque suivent la priorité des imprimantes.';

  @override
  String get editPrinterDispatchPriorityInvalid =>
      'Saisissez un nombre entier de 0 à 100000';

  @override
  String nozzleSheetTitle(int position) {
    return 'Position $position';
  }

  @override
  String get nozzleSectionTitle => 'Buse';

  @override
  String get nozzleLabelDiameter => 'Diamètre';

  @override
  String get nozzleLabelType => 'Type';

  @override
  String get nozzleLabelFlow => 'Débit';

  @override
  String get nozzleLabelStatus => 'État';

  @override
  String get nozzleLabelWear => 'Usure';

  @override
  String get nozzleLabelPrintTime => 'Temps d\'impression';

  @override
  String get nozzleLabelMaxTemp => 'Temp. max.';

  @override
  String get nozzleLabelSerial => 'N° de série';

  @override
  String get nozzleLabelFilament => 'Filament';

  @override
  String get nozzleMaterialStainless => 'Acier inoxydable';

  @override
  String get nozzleMaterialHardened => 'Acier trempé';

  @override
  String get nozzleMaterialTungsten => 'Carbure de tungstène';

  @override
  String get nozzleStatusDocked => 'Dans le rack';

  @override
  String get nozzleStatusMounted => 'Sur la tête d\'outil';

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
      'Le serveur est protégé par Cloudflare Access';

  @override
  String get errEdgeAccessRejected =>
      'Cloudflare Access n\'a pas accepté l\'identifiant enregistré';

  @override
  String get edgeAccessTitle => 'Cloudflare Access';

  @override
  String get edgeAccessSetUp => 'Configurer';

  @override
  String get edgeAccessServiceToken => 'Jeton de service';

  @override
  String get edgeAccessServiceTokenHint =>
      'Fonctionne en arrière-plan, donc les alertes et la montre continuent de marcher.';

  @override
  String get edgeAccessClientId => 'Identifiant client';

  @override
  String get edgeAccessClientSecret => 'Secret client';

  @override
  String edgeAccessFor(String host) {
    return 'Pour $host';
  }

  @override
  String edgeAccessConfigured(String host) {
    return 'Jeton de service pour $host';
  }

  @override
  String get edgeAccessSave => 'Enregistrer';

  @override
  String get edgeAccessRemove => 'Retirer';

  @override
  String get edgeAccessRemoveTitle => 'Retirer Cloudflare Access ?';

  @override
  String get edgeAccessRemoveMessage =>
      'L\'app ne pourra plus joindre ce serveur tant que vous ne l\'aurez pas reconfiguré.';

  @override
  String get edgeAccessRecommended => 'Recommandé';

  @override
  String get edgeAccessBrowser => 'Connexion par le navigateur';

  @override
  String get edgeAccessBrowserHint =>
      'Expire. Vous vous reconnectez à la main.';

  @override
  String get edgeAccessSignIn => 'Se connecter';

  @override
  String get edgeAccessWarnTitle => 'La connexion par navigateur expire';

  @override
  String get edgeAccessWarnMessage =>
      'Quand la session Cloudflare se termine, les alertes, la notification en cours, les widgets et la montre cessent de fonctionner jusqu\'à une nouvelle connexion. Un jeton de service n\'exige aucune connexion. Certains fournisseurs, dont Google, refusent la connexion dans un navigateur intégré ; utilisez alors un jeton de service.';

  @override
  String get edgeAccessWarnConfirm => 'Continuer quand même';

  @override
  String get edgeAccessWarnUseToken => 'Utiliser un jeton de service';

  @override
  String get edgeAccessSignInFailed => 'La page ne s\'est pas chargée.';

  @override
  String edgeAccessConfiguredBrowser(String host) {
    return 'Connexion par navigateur pour $host';
  }

  @override
  String get notifEdgeSessionTitle => 'Session Cloudflare expirée';

  @override
  String get notifEdgeSessionBody =>
      'Les alertes sont coupées. Reconnectez-vous pour les réactiver.';

  @override
  String get notifEvtEdgeSession => 'Cloudflare Access';

  @override
  String get notifEvtEdgeSessionDesc =>
      'Quand Cloudflare n\'accepte plus la connexion ou le jeton de service de l\'app et que les alertes s\'arrêtent';

  @override
  String get edgeSessionBanner => 'Session Cloudflare expirée';

  @override
  String get notifEdgeTokenTitle => 'Cloudflare a refusé le jeton de service';

  @override
  String get notifEdgeTokenBody =>
      'Les alertes sont coupées. Remplacez le jeton de service pour les réactiver.';

  @override
  String get edgeTokenBanner => 'Cloudflare a refusé le jeton de service';

  @override
  String get amsUnloadAll => 'Tout décharger';

  @override
  String get amsUnloadAllTitle => 'Décharger tous les emplacements ?';

  @override
  String amsUnloadAllMessage(String unit) {
    return 'L\'imprimante décharge tous les emplacements chargés de l\'$unit, l\'un après l\'autre. Quand elle le demande, retirez le filament de l\'$unit à la main : restez près de l\'imprimante.';
  }

  @override
  String amsUnloadAllStarted(String unit) {
    return 'Déchargement de tous les emplacements chargés. Quand l\'imprimante le demande, retirez le filament de l\'$unit à la main.';
  }

  @override
  String get amsUnloadAllNoneLoaded =>
      'Aucun emplacement n\'a son filament dans un hotend';

  @override
  String queueDuplicateAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count copies ajoutées à la fin de la file d\'attente',
      one: '1 copie ajoutée à la fin de la file d\'attente',
    );
    return '$_temp0';
  }

  @override
  String queueDuplicateSkipped(int count, int skipped) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count copies ajoutées',
      one: '1 copie ajoutée',
    );
    String _temp1 = intl.Intl.pluralLogic(
      skipped,
      locale: localeName,
      other: '$skipped éléments ne peuvent pas être dupliqués',
      one: '1 élément ne peut pas être dupliqué',
    );
    return '$_temp0 ; $_temp1';
  }

  @override
  String get queueDuplicateNone => 'Aucun ne peut être dupliqué';

  @override
  String get queueDuplicate => 'Dupliquer';

  @override
  String get maintenanceLog => 'Journal de maintenance';

  @override
  String maintenanceLogTitle(String printer) {
    return 'Journal · $printer';
  }

  @override
  String get maintenanceLogEmpty =>
      'Aucune maintenance n\'a encore été consignée pour cette imprimante';

  @override
  String maintenanceLogLoadMore(int shown, int total) {
    return 'Charger plus · $shown sur $total';
  }

  @override
  String maintenanceLogHours(int hours) {
    return '$hours h';
  }

  @override
  String get maintenanceLogExportPrinter => 'Exporter en CSV, cette imprimante';

  @override
  String get maintenanceLogExportAll =>
      'Exporter en CSV, toutes les imprimantes';

  @override
  String get maintenanceLogCleanUpPrinter => 'Nettoyer, cette imprimante…';

  @override
  String get maintenanceLogCleanUpAll => 'Nettoyer, toutes les imprimantes…';

  @override
  String maintenanceLogSaved(String name) {
    return 'Journal enregistré : $name';
  }

  @override
  String get maintenanceLogCleanUpTitle => 'Supprimer les anciennes entrées ?';

  @override
  String maintenanceLogCleanUpMessage(String printer) {
    return 'Supprime définitivement les entrées de $printer plus anciennes que l\'âge choisi. Le dernier jour reste toujours et les compteurs des tâches ne changent pas. Exportez d\'abord le journal pour en garder une copie.';
  }

  @override
  String get maintenanceLogCleanUpMessageAll =>
      'Supprime définitivement les entrées de toutes les imprimantes que vous pouvez voir, plus anciennes que l\'âge choisi. Le dernier jour reste toujours et les compteurs des tâches ne changent pas. Exportez d\'abord le journal pour en garder une copie.';

  @override
  String maintenanceLogAge(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days jours',
      one: '$days jour',
    );
    return '$_temp0';
  }

  @override
  String maintenanceLogCleanedUp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entrées supprimées',
      one: '1 entrée supprimée',
      zero: 'Aucune entrée supprimée',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceLogDeleteEntryTitle =>
      'Supprimer cette entrée du journal ?';

  @override
  String maintenanceLogDeleteEntryMessage(String task, String date) {
    return '« $task » du $date est définitivement retirée du journal. La dernière réinitialisation de la tâche reste en place : supprimer l\'entrée ne l\'annule pas.';
  }

  @override
  String get maintenanceLogEntryDeleted => 'Entrée supprimée';

  @override
  String get maintenanceLogDelete => 'Supprimer';

  @override
  String get maintenanceLogYear => '1 an';

  @override
  String get spoolScanTitle => 'Scanner une bobine';

  @override
  String get spoolScanModeCamera => 'Caméra';

  @override
  String get spoolScanModeNfc => 'NFC';

  @override
  String get spoolScanNfcHint =>
      'Approchez la bobine de l\'arrière du téléphone';

  @override
  String get spoolScanNfcHelp =>
      'Le tag est lu là où se trouve l\'antenne NFC, en général près de l\'appareil photo.';

  @override
  String get spoolScanNfcOff => 'Le NFC est désactivé';

  @override
  String get spoolScanNfcOffHelp =>
      'Activez-le dans les réglages du système pour scanner des tags.';

  @override
  String get spoolScanNfcOpenSettings => 'Ouvrir les réglages';

  @override
  String get spoolScanTagUnknown => 'Aucune bobine n\'a ce tag';

  @override
  String spoolScanTagUnknownHelp(String tag) {
    return 'Le tag $tag n\'est lié à aucune bobine dans Filaments. Liez-le dans SpoolBuddy, puis réessayez.';
  }

  @override
  String spoolScanOpening(String name) {
    return 'Ouverture de $name';
  }

  @override
  String get maintenanceLogPrinter => 'Imprimante';

  @override
  String get externalSpoolShort => 'E';

  @override
  String get announcementsSourceMobile => 'Application mobile';

  @override
  String get appUpdateTitle => 'Nouvelle version de l’application disponible';

  @override
  String get appUpdateBody => 'Disponible sur Google Play.';

  @override
  String get appUpdateDownloading => 'Téléchargement…';

  @override
  String get appUpdateButton => 'Mettre à jour';

  @override
  String get appUpdateReady => 'Mise à jour téléchargée';

  @override
  String get appUpdateRestart => 'Redémarrer';

  @override
  String get mwBrowse => 'Parcourir MakerWorld';

  @override
  String get mwOrPaste => 'Ou collez le lien d’un modèle';

  @override
  String get mwImportToBambuddy => 'Importer dans Bambuddy';

  @override
  String get mwSelectedOnMakerworld => 'Sélectionné sur MakerWorld';

  @override
  String get mwNotAModel => 'Ouvrez d’abord la page d’un modèle';

  @override
  String get mappingAuto => 'Automatique';

  @override
  String get mappingNeedsShort => 'Requis :';

  @override
  String amsLoadAms3pEmpty(int slot) {
    return 'L’emplacement $slot n’a pas de filament. Placez une bobine dans l’emplacement, réglez son filament, puis chargez à nouveau.';
  }

  @override
  String get maintenanceIntervalPrints => 'Nombre d’impressions';

  @override
  String get maintenanceIntervalGrams => 'Filament (g)';

  @override
  String maintenanceEveryPrints(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Toutes les $count impressions',
      one: 'Toutes les impressions',
    );
    return '$_temp0';
  }

  @override
  String maintenanceEveryWeight(String weight) {
    return 'Tous les $weight';
  }

  @override
  String maintenanceDurationPrints(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impressions',
      one: '$count impression',
    );
    return '$_temp0';
  }

  @override
  String maintenanceDurationDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jours',
      one: '$count jour',
    );
    return '$_temp0';
  }

  @override
  String maintenanceDurationWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count semaines',
      one: '$count semaine',
    );
    return '$_temp0';
  }

  @override
  String maintenanceDurationMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mois',
      one: '$count mois',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceDueToday => 'À faire aujourd’hui';

  @override
  String get maintenanceOverdueNow => 'En retard';

  @override
  String maintenanceTimeLeft(String duration) {
    return '$duration restant';
  }

  @override
  String get maintenanceDisabled => 'Désactivé';

  @override
  String archivePurgeFavoritesKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count favoris sont conservés',
      one: '1 favori est conservé',
    );
    return '$_temp0';
  }

  @override
  String get inventorySpoolAssignedWaitsPrinter =>
      'Attribuée. L’emplacement sera configuré lorsque l’imprimante sera de nouveau en ligne.';

  @override
  String get inventorySpoolAssignedWaitsSpool =>
      'Attribuée. L’emplacement sera configuré à l’insertion de la bobine.';

  @override
  String get queueSettingsRereadSpoolsTitle =>
      'Lire les nouvelles bobines avant une tâche';

  @override
  String get queueSettingsRereadSpoolsDesc =>
      'Lit les bobines de l’AMS chargées pendant une impression. L’imprimante est retenue 2 minutes au maximum.';

  @override
  String get printerCardLayoutTitle => 'Disposition de la carte imprimante';

  @override
  String get printerCardLayoutPreview =>
      'Écran des imprimantes avec une imprimante et un AMS';

  @override
  String get printerCardLayoutStandard => 'Standard';

  @override
  String get printerCardLayoutStandardDesc =>
      'Commandes nommées. Filament sous « Détails ».';

  @override
  String get printerCardLayoutDense => 'Dense';

  @override
  String get printerCardLayoutDenseDesc =>
      'L’état dans l’icône, les outils sur une ligne, le filament toujours visible.';

  @override
  String get ctrlFans => 'Ventilateurs';

  @override
  String get amsViewTitle => 'Affichage du filament AMS';

  @override
  String get amsViewHint =>
      'Comment les emplacements de filament s’affichent sur chaque carte d’imprimante.';

  @override
  String get amsViewList => 'Liste détaillée';

  @override
  String get amsViewListDesc =>
      'Une ligne par emplacement avec le nom du filament.';

  @override
  String get amsViewTiles => 'Tuiles';

  @override
  String get amsViewTilesDesc => 'Couleur, matière, nom et quantité.';

  @override
  String get amsViewShort => 'Tuiles courtes';

  @override
  String get amsViewShortDesc => 'Couleur, matière et quantité, sans nom.';

  @override
  String get amsQuickLook => 'Liste détaillée du filament';

  @override
  String get editPrinterPlateClear => 'Confirmer que le plateau est vide';

  @override
  String get editPrinterPlateClearFollowOn => 'Suivre le réglage (activé)';

  @override
  String get editPrinterPlateClearFollowOff => 'Suivre le réglage (désactivé)';

  @override
  String get editPrinterPlateClearOn => 'Activé';

  @override
  String get editPrinterPlateClearOff => 'Désactivé';

  @override
  String get editPrinterPlateClearHelp =>
      'Remplace le réglage du serveur pour cette imprimante. Désactivé convient à une imprimante avec changeur de plateaux automatique.';

  @override
  String get editPrinterPlateCapacity => 'Capacité du changeur de plateaux';

  @override
  String get editPrinterPlateCapacityHelp =>
      'Nombre de plateaux que contient le changeur. Laissez vide s\'il n\'y en a pas.';

  @override
  String get editPrinterPlateCapacityInvalid =>
      'Saisissez un nombre entier de 1 à 999';

  @override
  String get editPrinterPlateShowCount => 'Afficher le compteur sur la carte';

  @override
  String get editPrinterPlateShowCountHelp =>
      'Un changeur vide s\'affiche toujours.';

  @override
  String get plateRefillAction => 'Remplir';

  @override
  String get plateRefillTitle => 'Remplir le changeur de plateaux ?';

  @override
  String plateRefillBody(String printer, int capacity) {
    return 'Le compteur de $printer repasse à $capacity. Les travaux en file d\'attente de cette imprimante reprennent.';
  }

  @override
  String get plateRefilledSnack => 'Changeur de plateaux rempli';

  @override
  String plateChangerLast(int remaining, int capacity) {
    return 'Dernier plateau · $remaining/$capacity';
  }

  @override
  String plateChangerEmpty(int remaining, int capacity) {
    return 'Changeur vide · $remaining/$capacity';
  }

  @override
  String plateChangerLabel(int remaining, int capacity) {
    return 'Changeur de plateaux : $remaining sur $capacity restants. Touchez pour remplir.';
  }

  @override
  String get queueOptClearsPlate => 'Dégage son plateau';

  @override
  String get queueClearsPlateSome =>
      'Dégage son plateau sur certaines imprimantes';

  @override
  String get queueTodoTab => 'À faire';

  @override
  String queueTodoTabLabel(int count) {
    return 'À faire : $count';
  }

  @override
  String get queueTodoEmpty => 'Rien à faire. La file n\'attend personne.';

  @override
  String get queueTodoPlateClear => 'Confirmer que le plateau est dégagé';

  @override
  String get queueTodoPlateChangerEmpty => 'Changeur de plateaux vide';

  @override
  String get queueTodoLoadFilament => 'Charger du filament';

  @override
  String queueTodoLoadFilamentOn(String printers) {
    return 'Charger du filament sur $printers';
  }

  @override
  String get queueTodoReplaceSpool => 'Remplacer la bobine';

  @override
  String queueTodoReplaceSpoolOn(String printers) {
    return 'Remplacer la bobine sur $printers';
  }

  @override
  String get queueTodoOr => 'ou';

  @override
  String get queueTodoStartStaged => 'Lancer la tâche préparée';

  @override
  String get queueTodoSensor => 'Bloqué par un capteur';

  @override
  String get queueTodoPowerOnFailed => 'L\'imprimante ne s\'est pas allumée';

  @override
  String get queueTodoUnknown => 'Demande une action';

  @override
  String queueTodoJobs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tâches',
      one: '1 tâche',
    );
    return '$_temp0';
  }

  @override
  String get queueTodoNoStock => 'plus de stock dans l\'inventaire';

  @override
  String queueTodoShortPlain(String filament) {
    return 'Pas assez de $filament';
  }

  @override
  String queueTodoShortIn(String filament, String slots) {
    return 'Pas assez de $filament dans $slots';
  }

  @override
  String queueTodoShortHas(String filament, String slots, int remaining) {
    return 'Pas assez de $filament : $slots en a $remaining g';
  }

  @override
  String queueTodoShortNeeds(
    String filament,
    String slots,
    int remaining,
    int required,
  ) {
    return 'Pas assez de $filament : $slots en a $remaining g, la tâche en demande $required g';
  }

  @override
  String queuePrinterWrongGcode(String model) {
    return 'incompatible avec le G-code $model';
  }

  @override
  String queuePrinterWrongGcodeNote(String sliced, String model) {
    return 'Découpé pour $sliced, impossible à imprimer sur $model';
  }

  @override
  String get wearPrinterOtherModel => 'Autre modèle';

  @override
  String get inventoryFieldNozzleMin => 'Buse min.';

  @override
  String get inventoryFieldNozzleMax => 'Max.';

  @override
  String get inventoryNozzleFromPreset => 'Du préréglage';

  @override
  String get inventoryNozzleIncomplete =>
      'Saisissez les deux températures ou aucune';

  @override
  String get inventoryNozzleInvalid =>
      'Degrés entiers 1–500, min. pas au-dessus du max.';

  @override
  String get sliceNozzle => 'Buse';

  @override
  String get sliceNozzles => 'Buses';

  @override
  String sliceNozzleAsFitted(String name) {
    return 'Comme sur $name';
  }

  @override
  String get sliceNozzleFlowUnknown => 'Aucune imprimante n’indique le débit';

  @override
  String get sliceNozzleFlowSection => 'Débit';

  @override
  String get sliceNozzleSideSection => 'Côté par filament';

  @override
  String get sliceSideLeft => 'Gauche';

  @override
  String get sliceSideRight => 'Droite';

  @override
  String get sliceSideAuto => 'Auto';

  @override
  String sliceSideAutoTo(String side) {
    return 'Auto : $side';
  }

  @override
  String sliceNozzleMisfit(String printer, String size, String profile) {
    return 'La buse de $printer fait $size mm de ce côté, le profil est prévu pour $profile mm';
  }

  @override
  String sliceNozzleMisfitRow(
    String n,
    String side,
    String size,
    String profile,
  ) {
    return 'Filament $n, $side : buse $size mm, profil $profile mm';
  }

  @override
  String get queueLabelField => 'Libellé';

  @override
  String get queueLabelPlaceholder => 'p. ex. #7652';

  @override
  String get queueLabelFilterHint => 'Filtrer par libellé';

  @override
  String get queueLabelSet => 'Définir';

  @override
  String get queueLabelRemove => 'Supprimer';

  @override
  String queueLabelSemantic(String label) {
    return 'Libellé : $label';
  }

  @override
  String queueHistoryClearLabelledMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Retirer de l’historique les $count travaux correspondant au filtre ?',
      one: 'Retirer de l’historique le travail correspondant au filtre ?',
    );
    return '$_temp0';
  }

  @override
  String projectFileDoneOfTarget(int done, int target) {
    return 'Terminés $done / $target';
  }

  @override
  String projectFileDoneCount(int count) {
    return 'Terminés : $count';
  }

  @override
  String projectFilePrinting(int count) {
    return '$count en impression';
  }

  @override
  String projectFileQueued(int count) {
    return '$count en file';
  }

  @override
  String projectFileFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count échouées',
      one: '1 échouée',
    );
    return '$_temp0';
  }

  @override
  String projectFileRejected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rebutées',
      one: '1 rebutée',
    );
    return '$_temp0';
  }

  @override
  String projectPlannedSets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count prévus',
      one: '1 prévu',
    );
    return '$_temp0';
  }

  @override
  String get projectFileFilterLabel => 'État d’impression';

  @override
  String get projectFileFilterAll => 'Tous';

  @override
  String get projectFileFilterNotStarted => 'Pas commencés';

  @override
  String get projectFileFilterQueued => 'En file';

  @override
  String get projectFileFilterPrinting => 'En impression';

  @override
  String get projectFileFilterFailed => 'Échoués';

  @override
  String get projectFileFilterDone => 'Terminés';

  @override
  String get projectFileFilterRemaining => 'Restants';

  @override
  String projectFileFilterOption(String name, int count) {
    return '$name ($count)';
  }

  @override
  String get projectFileFilterNoMatch =>
      'Aucun fichier ne correspond au filtre.';

  @override
  String get queueVersions => 'Versions';

  @override
  String get queueVersionsNote =>
      'Ces versions ont été définies lors de la mise en file. Pour les modifier, annulez le travail et remettez-le en file.';

  @override
  String get fmVersionsDeleteAll => 'Supprimer toutes les versions';

  @override
  String fmVersionsDeleteConfirm(int count, String name) {
    return 'Cela supprime les $count versions de « $name ».';
  }

  @override
  String fmVersionsDeleteElsewhere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count se trouvent dans d’autres dossiers.',
      one: '$count se trouve dans un autre dossier.',
    );
    return '$_temp0';
  }

  @override
  String fmVersionsUngroupConfirm(int count, String name) {
    return 'Les $count versions de « $name » redeviennent des fichiers indépendants. Aucun fichier n’est supprimé.';
  }

  @override
  String get fmVersionsRemove => 'Retirer du groupe';

  @override
  String get fmVersionsRemoved => 'Retiré du groupe';

  @override
  String get fmVersionsLocked =>
      'Vous n’avez pas la permission de modifier ce groupe';

  @override
  String get fmVersionsDeleteDenied =>
      'Vous ne pouvez pas supprimer chaque version';

  @override
  String fmVersionsInFolder(String folder) {
    return 'dans $folder';
  }

  @override
  String get fmVersionsInRoot => 'à la racine de la bibliothèque';

  @override
  String get fmVersionsElsewhere => 'dans un autre dossier';

  @override
  String get fmVersionsMixed => 'Mixte';

  @override
  String get fmVersionsPartialTitle => 'Ajouter en une seule tâche ?';

  @override
  String fmVersionsPartialMessage(int selected, int total, String name) {
    return '$selected versions sur $total de « $name » sont sélectionnées. Ajouter les $total en une seule tâche avec des imprimantes alternatives ?';
  }

  @override
  String get fmVersionsAsOneJob => 'En une seule tâche';

  @override
  String get fmVersionsSelectedOnly => 'Sélection seulement';

  @override
  String get preheatHeating => 'Préchauffage';

  @override
  String get preheatSoaking => 'Stabilisation thermique';

  @override
  String preheatSoakLeft(String time) {
    return 'reste $time';
  }

  @override
  String preheatBed(String now, int target) {
    return 'Plateau $now / $target °C';
  }

  @override
  String preheatChamber(String now, int target) {
    return 'Caisson $now / $target °C';
  }

  @override
  String get preheatStartNow => 'Démarrer maintenant';

  @override
  String get preheatGone => 'La tâche n’est plus en préchauffage';

  @override
  String preheatShortChamber(int reached, int target) {
    return 'Le caisson a atteint $reached sur $target °C, démarrage quand même';
  }

  @override
  String preheatShortBed(int reached, int target) {
    return 'Le plateau a atteint $reached sur $target °C, démarrage quand même';
  }

  @override
  String preheatNoteChamber(int minutes, int reached, int target) {
    return 'Après $minutes min de préchauffage, le caisson était à $reached sur $target °C. Envoyé quand même.';
  }

  @override
  String preheatNoteBed(int minutes, int reached, int target) {
    return 'Après $minutes min de préchauffage, le plateau était à $reached sur $target °C. Envoyé quand même.';
  }

  @override
  String get threedfpDescription =>
      'Recherchez des filaments par code-barres et voyez les prix en boutique avec un lien pour recommander dans le formulaire de bobine. Chaque utilisateur connecte son propre compte ; un compte gratuit permet 100 recherches par mois.';

  @override
  String get threedfpConnected => 'Connecté';

  @override
  String threedfpConnectedAs(String email) {
    return 'Connecté en tant que $email';
  }

  @override
  String get threedfpConnectedToast => 'Connecté à 3D Filament Profiles';

  @override
  String threedfpPlan(String plan) {
    return 'Offre : $plan';
  }

  @override
  String get threedfpPlanFree => 'Gratuite';

  @override
  String get threedfpPlanApi => 'Accès API';

  @override
  String threedfpQuota(int remaining, int limit) {
    return '$remaining requêtes sur $limit restantes ce mois-ci';
  }

  @override
  String get threedfpSyncNeedsApi =>
      'La synchronisation des bobines nécessite un accès API sur 3D Filament Profiles.';

  @override
  String get threedfpUpgrade => 'Obtenir l\'accès API';

  @override
  String get threedfpDisconnect => 'Déconnecter';

  @override
  String get threedfpDisconnected => 'Déconnecté de 3D Filament Profiles';

  @override
  String get threedfpDeviceInstruction =>
      'Ouvrez 3D Filament Profiles, vérifiez qu\'il affiche ce code et approuvez. Bambuddy se connecte dès que c\'est fait.';

  @override
  String get threedfpDeviceOpen => 'Ouvrir 3D Filament Profiles';

  @override
  String threedfpDeviceWaiting(String time) {
    return 'En attente d\'approbation… (le code expire dans $time)';
  }

  @override
  String get threedfpStartFailed =>
      'Impossible de lancer la connexion à 3D Filament Profiles.';

  @override
  String get threedfpDenied =>
      'La connexion a été refusée sur 3D Filament Profiles.';

  @override
  String get threedfpExpired =>
      'Le code a expiré. Touchez Connecter pour réessayer.';

  @override
  String get threedfpPollFailed =>
      'Contact perdu pendant l\'attente de l\'approbation. Veuillez réessayer.';

  @override
  String get threedfpAccountFailed =>
      'Impossible de charger les détails du compte depuis 3D Filament Profiles.';

  @override
  String get threedfpDisconnectFailed =>
      'Impossible de se déconnecter de 3D Filament Profiles.';

  @override
  String get threedfpPlaceholder => 'Code-barres, ID de filament ou lien';

  @override
  String get threedfpLookup => 'Rechercher';

  @override
  String get threedfpPick =>
      'Plusieurs filaments correspondent. Choisissez-en un :';

  @override
  String get threedfpNoResults => 'Rien trouvé sur 3D Filament Profiles.';

  @override
  String get threedfpApplied => 'Rempli depuis 3D Filament Profiles';

  @override
  String threedfpLinkedTo(int id) {
    return 'Lié au filament #$id de 3D Filament Profiles';
  }

  @override
  String get threedfpViewOn => 'Voir sur 3D Filament Profiles';

  @override
  String get threedfpUnlink => 'Délier';

  @override
  String get threedfpReorder => 'Recommander';

  @override
  String get threedfpNoStores => 'Aucun prix en boutique connu.';

  @override
  String get threedfpDiscontinued => 'Arrêté';

  @override
  String get threedfpInStock => 'en stock';

  @override
  String get threedfpOutOfStock => 'en rupture';

  @override
  String get threedfpLinkSaveFailed =>
      'La bobine a été enregistrée, mais pas son lien avec 3D Filament Profiles.';

  @override
  String get threedfpErrorDisconnected =>
      '3D Filament Profiles n\'accepte plus la connexion. Reconnectez-vous dans les Paramètres.';

  @override
  String get threedfpErrorNoAccess =>
      'Votre offre 3D Filament Profiles n\'inclut pas cela.';

  @override
  String get threedfpErrorRateLimited =>
      'La limite de requêtes de 3D Filament Profiles est atteinte. Réessayez plus tard.';

  @override
  String get threedfpErrorBadQuery =>
      'Saisissez un code-barres, un ID de filament ou un lien vers un filament.';

  @override
  String get threedfpErrorFailed =>
      'Impossible de joindre 3D Filament Profiles.';

  @override
  String get serverSettingsThreedfpSubtitle =>
      'Recherche de filaments par code-barres et prix';

  @override
  String get threedfpConnect => 'Connecter';

  @override
  String get threedfpConnectHint =>
      'Connectez-le dans les réglages du serveur pour chercher des bobines';

  @override
  String get threedfpFill => 'Remplir depuis un code, un ID ou un lien';

  @override
  String get threedfpScan => 'Scanner le code-barres';

  @override
  String get threedfpScanHint =>
      'Visez le code-barres sur la boîte ou la bobine';

  @override
  String threedfpShops(int count) {
    return 'Boutiques : $count';
  }

  @override
  String get threedfpSearchAnother => 'Chercher un autre';

  @override
  String get threedfpTitle => '3D Filament Profiles';

  @override
  String get threedfpLinkReadFailed =>
      'Impossible de lire le lien de cette bobine. Touchez pour réessayer.';

  @override
  String get cameraNoPermission =>
      'Vous n’avez pas l’autorisation de voir les caméras';

  @override
  String get cameraOwnPrintOnly =>
      'Vous ne pouvez voir la caméra que pendant l’impression d’une tâche que vous avez mise en file';

  @override
  String get groupCameraViewOwnHint =>
      'Uniquement pendant une impression que l’utilisateur a lui-même mise en file.';

  @override
  String get queueSettingsInventoryColoursTitle =>
      'Afficher les couleurs de l’inventaire';

  @override
  String get queueSettingsInventoryColoursDesc =>
      'Pour une impression sur n’importe quelle imprimante d’un modèle, propose les couleurs de l’inventaire non chargées, avec leur stock.';

  @override
  String get queueOverrideGroupLoaded => 'Chargés actuellement';

  @override
  String get queueOverrideGroupInventory => 'En stock, non chargés';

  @override
  String get queueOverrideGroupSaved => 'Enregistré avec cette tâche';

  @override
  String queueStockSpools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bobines',
      one: '1 bobine',
    );
    return '$_temp0';
  }

  @override
  String get queueStockNone => 'épuisé en stock';

  @override
  String get queueStockNoneWarning =>
      'Il ne reste plus de ce filament en stock.';

  @override
  String get queueStockNoneWaits => 'La tâche attendra qu’il soit chargé.';

  @override
  String queueStockShortWarning(int required, int remaining) {
    return 'Cette tâche demande $required g de ce filament ; le stock en contient $remaining g.';
  }

  @override
  String get notifEvtFilamentWait => 'Tâche en attente de filament';

  @override
  String get notifEvtFilamentWaitDesc =>
      'Une tâche en file a besoin de filament à charger ou à acheter';

  @override
  String get notifFilamentWaitWhen => 'Alerte filament';

  @override
  String get notifFilamentWaitAlways => 'Toujours';

  @override
  String get notifFilamentWaitNoStock => 'Épuisé';

  @override
  String get notifFilamentWaitNeedsSetting =>
      'Envoyée uniquement lorsque « Afficher les couleurs de l’inventaire » est activé.';

  @override
  String get notifFilamentOutOfStockTitle => 'Filament épuisé';

  @override
  String notifFilamentWaitLoadBody(
    String jobs,
    String printer,
    String filament,
  ) {
    return '$jobs ($printer) : charger $filament';
  }

  @override
  String notifFilamentWaitNoStockBody(
    String jobs,
    String printer,
    String filament,
  ) {
    return '$jobs ($printer) attend $filament';
  }

  @override
  String notifFilamentWaitShortBody(
    String jobs,
    String printer,
    String detail,
  ) {
    return '$jobs ($printer) : $detail';
  }

  @override
  String filamentBlockedSlot(String filament) {
    return 'Votre groupe ne peut pas utiliser $filament';
  }

  @override
  String filamentBlockedFile(String filaments) {
    return 'Ce fichier utilise un filament avec lequel votre groupe ne peut pas imprimer : $filaments';
  }

  @override
  String get mappingStatusBlocked => 'Bloqué';

  @override
  String get groupFilamentsTitle => 'Accès aux filaments';

  @override
  String get groupFilamentsAdmins =>
      'Les administrateurs peuvent toujours utiliser tous les filaments.';

  @override
  String get groupFilamentsLimit => 'Limiter les filaments';

  @override
  String get groupFilamentsOpen =>
      'Non limité : les membres peuvent imprimer avec n’importe quel filament.';

  @override
  String get groupFilamentsBlockMode => 'Bloquer ces filaments';

  @override
  String get groupFilamentsAllowMode => 'Autoriser uniquement ces filaments';

  @override
  String get groupFilamentsMaterial => 'Type de matériau';

  @override
  String get groupFilamentsId => 'ID du filament';

  @override
  String get groupFilamentsValue => 'Valeur de la règle';

  @override
  String get groupFilamentsMaterialExample => 'ex. PETG';

  @override
  String get groupFilamentsIdExample => 'ex. GFG03';

  @override
  String get groupFilamentsAddRule => 'Ajouter une règle';

  @override
  String groupFilamentsRemoveRule(String value) {
    return 'Retirer $value';
  }

  @override
  String get groupFilamentsNoRules => 'Aucune règle pour l’instant.';

  @override
  String get groupFilamentsEmptyAllow =>
      'Sans règle, une liste d’autorisation bloque tous les filaments.';

  @override
  String get groupFilamentsHint =>
      'Un type de matériau correspond par son nom (PETG ne correspond pas à PETG-CF) ; PA-CF, PA12-CF et PAHT-CF comptent comme un seul matériau, comme l’imprimante les traite. Un ID de filament est l’ID du préréglage du slicer, ex. GFG03 pour Bambu PETG Matte. Un membre peut utiliser un filament si l’un de ses groupes limités l’autorise.';

  @override
  String get groupFilamentsSummaryOpen => 'Non limité';

  @override
  String groupFilamentsSummaryBlock(String values) {
    return 'Bloque : $values';
  }

  @override
  String groupFilamentsSummaryAllow(String values) {
    return 'Uniquement : $values';
  }

  @override
  String get groupFilamentsDone => 'Terminé';

  @override
  String get nozzleFlowTpuHigh => 'TPU haut débit';

  @override
  String get nozzleFlowTpu285 => 'TPU 2,85 mm';

  @override
  String get nozzleFlowE3dHigh => 'E3D haut débit';

  @override
  String get serverLabelPrinterSubtitle =>
      'Brother QL sur le réseau du serveur, pour tous';

  @override
  String get serverLabelPrinterType => 'Type d\'imprimante';

  @override
  String get serverLabelPrinterOff => 'Désactivée';

  @override
  String get serverLabelPrinterBrotherQl => 'Brother QL (réseau)';

  @override
  String get serverLabelPrinterAddress => 'Adresse';

  @override
  String get serverLabelPrinterModel => 'Modèle d\'imprimante';

  @override
  String get serverLabelPrinterTape => 'Ruban installé';

  @override
  String get serverLabelPrinterTest => 'Impression de test';

  @override
  String get serverLabelPrinterTestSent => 'Étiquette de test envoyée.';

  @override
  String serverLabelPrinterTestAnswered(int width, String media) {
    return 'Étiquette de test envoyée. L\'imprimante a répondu : ruban $media de $width mm';
  }

  @override
  String serverLabelPrinterTestErrors(String errors) {
    return 'L\'imprimante signale : $errors';
  }

  @override
  String get serverLabelPrinterSaved => 'Imprimante d\'étiquettes enregistrée';

  @override
  String get labelRollTemplate => 'Rouleau (ruban d\'imprimante d\'étiquettes)';

  @override
  String get labelRollTemplateHint =>
      'Ruban continu coupé à la longueur choisie.';

  @override
  String get labelRollMedia => 'Taille du support';

  @override
  String get labelRollLength => 'Longueur (mm)';

  @override
  String labelRollLengthInvalid(int min, int max) {
    return 'Saisissez une longueur de $min à $max mm.';
  }

  @override
  String get labelSendServerPrinter => 'Imprimante du serveur';

  @override
  String get labelServerPrintNote =>
      'Imprimé en noir et blanc sur l\'imprimante d\'étiquettes.';

  @override
  String labelServerPrintWrongTape(String media) {
    return 'L\'imprimante d\'étiquettes contient du ruban $media.';
  }

  @override
  String labelServerPrintTooMany(int max) {
    return '$max étiquettes au maximum à la fois. Choisissez moins de bobines.';
  }

  @override
  String labelServerPrintTooLong(int total, int max) {
    return '$total mm de ruban dépassent la limite de $max mm par impression. Choisissez moins d\'étiquettes ou plus courtes.';
  }

  @override
  String labelJobPrinting(int count) {
    return 'Impression des étiquettes : $count…';
  }

  @override
  String labelJobPrinted(int count) {
    return 'Étiquettes imprimées : $count';
  }

  @override
  String labelJobError(String reason) {
    return 'Impression impossible : $reason';
  }

  @override
  String get labelJobFailed => 'Les étiquettes n\'ont pas été imprimées.';

  @override
  String get labelJobUnknown =>
      'Le serveur ne connaît plus cette impression. Vérifiez si les étiquettes sont sorties.';

  @override
  String get labelJobTimedOut =>
      'Toujours en cours d\'impression au bout de 30 minutes. Vérifiez l\'imprimante d\'étiquettes.';

  @override
  String get labelJobUnreachable =>
      'Le serveur ne répond plus. Vérifiez si les étiquettes sont sorties.';

  @override
  String get spoolPrintLabelAfterSave =>
      'Imprimer l\'étiquette après l\'enregistrement';

  @override
  String get spoolPrintLabelAfterSaveHint =>
      'Sur l\'imprimante d\'étiquettes du serveur';

  @override
  String spoolLabelPrintFailed(String reason) {
    return 'Bobine enregistrée, mais l\'étiquette n\'a pas été imprimée : $reason';
  }

  @override
  String spoolLabelPrintPartial(int printed, int total, String reason) {
    return 'Bobines enregistrées, mais l\'impression s\'est arrêtée après $printed étiquettes sur $total : $reason';
  }

  @override
  String get projectLabelAction => 'Imprimer une étiquette';

  @override
  String get projectLabelTitle => 'Étiquette du projet';

  @override
  String get projectLabelQuantity => 'Quantité dans le sachet';

  @override
  String get projectLabelQuantityHint => 'Laissez vide pour ne pas l\'imprimer';

  @override
  String projectLabelQuantityInvalid(int max) {
    return 'Saisissez un nombre entier de 1 à $max.';
  }

  @override
  String get projectLabelNote => 'Note';

  @override
  String get projectLabelCopies => 'Nombre d\'étiquettes';

  @override
  String get projectLabelPrint => 'Imprimer sur l\'imprimante du serveur';

  @override
  String get labelServerPrintRollOnly =>
      'L\'imprimante du serveur n\'accepte que le format Rouleau.';

  @override
  String labelServerPrintTooLongFixed(int total, int max) {
    return '$total mm d\'étiquettes dépassent la limite de $max mm par impression. Choisissez-en moins.';
  }

  @override
  String spoolLabelsPrintFailed(String reason) {
    return 'Bobines enregistrées, mais les étiquettes n\'ont pas été imprimées : $reason';
  }

  @override
  String get newsTitle => 'DoYouHost news';

  @override
  String get newsDesc =>
      'Annonces sur l\'application, récupérées sur news.doyouhost.dev. Désactivé : l\'application ne contacte pas ce serveur.';

  @override
  String get newsTurnOff => 'Désactiver DoYouHost news';

  @override
  String get newsOffNote => 'La lecture de DoYouHost news est désactivée.';

  @override
  String get newsTurnOn => 'Activer';

  @override
  String get newsLoadFailed => 'Impossible de charger cette publication';

  @override
  String get newsVideoFailed => 'Impossible de télécharger la vidéo';

  @override
  String newsDownloading(String received, String total) {
    return '$received sur $total';
  }

  @override
  String get newsPostGone => 'Cette publication n\'est plus disponible.';

  @override
  String get usageSectionTitle => 'Statistiques d\'utilisation';

  @override
  String get usageSwitchTitle => 'Statistiques d\'utilisation anonymes';

  @override
  String get usageSwitchDesc =>
      'Une fois par jour : quels écrans et boutons sont utilisés. Sans noms d\'imprimantes, fichiers ni mots de passe. Désactivé : rien n\'est envoyé.';

  @override
  String get usageDetailsTitle => 'Ce qui est envoyé';

  @override
  String get usageDetailsSubtitle => 'La liste et un exemple';

  @override
  String get usagePromptTitle => 'Aider à améliorer l\'application ?';

  @override
  String get usagePromptBody =>
      'Une fois par jour, nous envoyons une liste anonyme des écrans et boutons utilisés. Sans noms d\'imprimantes, fichiers ni mots de passe.';

  @override
  String get usagePromptDetails => 'Ce qui est envoyé exactement';

  @override
  String get usagePromptAllow => 'J\'accepte';

  @override
  String get usagePromptDecline => 'Non, merci';

  @override
  String get usageSentHeader => 'Envoyé';

  @override
  String get usageSentScreens => 'Écrans ouverts';

  @override
  String get usageSentScreensEx => 'p. ex. File d\'attente';

  @override
  String get usageSentTaps => 'Boutons appuyés';

  @override
  String get usageSentTapsEx => 'p. ex. Ajouter à la file';

  @override
  String get usageSentWrites => 'Écritures acceptées par le serveur';

  @override
  String get usageSentWritesEx => 'p. ex. Lancer l\'impression';

  @override
  String get usageSentSystem =>
      'Version de l\'application et d\'Android, langue';

  @override
  String get usageSentNote =>
      'Au plus une fois par jour, sans nombre ni heure d\'usage.';

  @override
  String get usageExampleHeader => 'Exemple : une journée';

  @override
  String get usageNotSentHeader => 'Non envoyé';

  @override
  String get usageNotSentNames =>
      'Noms d\'imprimantes, de fichiers et de filaments';

  @override
  String get usageNotSentSecrets => 'Adresse du serveur, mots de passe et clés';

  @override
  String get usageNotSentDevice => 'Modèle du téléphone';

  @override
  String get usageSentServer =>
      'Version du serveur bambuddy, chiffres seulement';

  @override
  String get usageServerNote =>
      'Compté avec Aptabase, un logiciel libre, sur le serveur du développeur.';

  @override
  String get addPrinterType => 'Type d\'imprimante';

  @override
  String get addPrinterHost => 'Nom d\'hôte ou adresse IP';

  @override
  String get addPrinterPrinterUuid => 'UUID de l\'imprimante';

  @override
  String get addPrinterOctoprintUrl => 'URL d\'OctoPrint';

  @override
  String get addPrinterApiUrl => 'URL de l\'API (facultatif)';

  @override
  String get addPrinterApiUrlHelp =>
      'Seulement pour un autre port ou un proxy inverse.';

  @override
  String get addPrinterTokenOptional => 'Jeton d\'API (facultatif)';

  @override
  String get addPrinterApiKey => 'Clé d\'API';

  @override
  String get addPrinterPassword => 'Mot de passe ou clé d\'API';

  @override
  String get addPrinterAccessToken => 'Jeton d\'accès';

  @override
  String get addPrinterUsername => 'Nom d\'utilisateur';

  @override
  String get addPrinterUsernameHelp => 'Laisser vide pour maker.';

  @override
  String get addPrinterRevealSecret => 'Afficher la clé ou le jeton';

  @override
  String get addPrinterHideSecret => 'Masquer la clé ou le jeton';

  @override
  String get addPrinterConnectionNoteHttp =>
      'Le serveur vérifie la connexion avant d\'enregistrer : une adresse ou une clé erronée est signalée et rien n\'est créé.';

  @override
  String get addPrinterErrConnectionHttp =>
      'Impossible de se connecter à l\'imprimante. Vérifiez l\'adresse et la clé ou le jeton.';

  @override
  String get addPrinterErrOctoprintKey =>
      'OctoPrint n\'a pas accepté la clé d\'API. Copiez une clé d\'utilisateur ou d\'application depuis ses réglages.';

  @override
  String addPrinterErrOctoprintPermissions(String permissions) {
    return 'Il manque des autorisations à la clé OctoPrint : $permissions.';
  }

  @override
  String get editPrinterPowerWatts => 'Puissance en impression (W)';

  @override
  String get editPrinterPowerWattsHelp =>
      'Consommation moyenne, pour l\'estimation d\'énergie. Laisser vide si aucune.';

  @override
  String get editPrinterPowerWattsInvalid => 'Saisissez un nombre de 0 à 10000';

  @override
  String get controllerMoveUnsupported =>
      'Le firmware de cette imprimante n\'accepte aucune commande de déplacement.';

  @override
  String get controllerNoTargetControl =>
      'Le firmware de cette imprimante n\'accepte pas de consigne ici.';

  @override
  String get cameraNotSetUp =>
      'Aucune caméra n\'est configurée pour cette imprimante';

  @override
  String get pfmUpload => 'Envoyer un fichier';

  @override
  String get pfmUploading => 'Envoi…';

  @override
  String get pfmUploadUnsupported =>
      'Seuls les fichiers G-code, BGCode et 3MF peuvent être envoyés à une imprimante';

  @override
  String pfmUploaded(String name) {
    return 'Envoyé : $name';
  }

  @override
  String get pfmUploadExistsTitle => 'Déjà sur l\'imprimante';

  @override
  String pfmUploadExistsBody(String name) {
    return '$name est déjà dans ce dossier.';
  }

  @override
  String get pfmKeepBoth => 'Garder les deux';

  @override
  String get pfmReplace => 'Remplacer';

  @override
  String get pfmKeepBothDesc =>
      'Enregistre le nouveau fichier comme copie numérotée.';

  @override
  String get pfmReplaceDesc => 'Écrase le fichier sur l’imprimante.';

  @override
  String get pfmPrint => 'Imprimer';

  @override
  String get pfmPrintConfirmTitle => 'Lancer l\'impression ?';

  @override
  String pfmPrintConfirmBody(String file, String printer) {
    return 'Imprimer $file sur $printer maintenant ? L\'impression démarre dès la confirmation.';
  }

  @override
  String pfmPrintStarted(String file) {
    return 'Impression de $file';
  }

  @override
  String get demoServerBody => 'Quel serveur utilisez-vous ?';

  @override
  String get demoBambuddyDesc => 'Imprimantes Bambu Lab';

  @override
  String get demoPrintbuddyDesc => 'Aussi Klipper et OctoPrint';

  @override
  String editPrinterAbrasiveWearCost(String currency) {
    return 'Coût d\'usure abrasive par heure d\'impression ($currency)';
  }

  @override
  String get editPrinterAbrasiveWearCostHelp =>
      'Pour les filaments à fibre de carbone ou de verre (CF, GF) : facturé sur leur part de l\'impression. Vide : le tarif normal.';

  @override
  String queueTimeUpTo(String duration) {
    return 'jusqu\'à $duration';
  }

  @override
  String get queueSortPosition => 'Position';

  @override
  String get queueSortSchedule => 'Planification';

  @override
  String get queueSortPrintTime => 'Durée d\'impression';

  @override
  String get queueSortShortestFirst =>
      '« Travail le plus court en premier » est activé : le serveur fixe l\'ordre.';

  @override
  String get queueTimesTitle => 'Durée d\'impression par modèle d\'imprimante';

  @override
  String get ctrlDryDryerSlots => 'Emplacements du séchoir';

  @override
  String get ctrlDrySlotNotLoaded => 'non chargée';

  @override
  String get ctrlDrySlotBypass => 'bypass';

  @override
  String ctrlDryAgoDays(int count) {
    return 'il y a $count j';
  }

  @override
  String ctrlDryAgoHours(int count) {
    return 'il y a $count h';
  }

  @override
  String get ctrlDryPlanLoading => 'Chargement des réglages recommandés…';

  @override
  String get ctrlDryPlanFailed =>
      'Impossible de charger les réglages recommandés, le préréglage du matériau est affiché';

  @override
  String get ctrlDryPlanNoSettings =>
      'Aucune bobine du séchoir n\'a de réglages de séchage, le préréglage du matériau est affiché';

  @override
  String ctrlDryOverLimit(int count, int temp, String slots) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'La limite des emplacements $slots est dépassée à $temp °C',
      one: 'La limite de l\'emplacement $slots est dépassée à $temp °C',
    );
    return '$_temp0';
  }

  @override
  String ctrlDryWantsTemp(String spool, int temp) {
    return '$spool demande $temp °C et ne séchera que partiellement';
  }

  @override
  String ctrlDryWantsTempSlots(String slots, int temp) {
    return 'Les emplacements $slots demandent $temp °C et ne sécheront que partiellement';
  }

  @override
  String ctrlDryTimeBy(int count, int hours, String slots) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$hours h fixées par les emplacements $slots',
      one: '$hours h fixées par l\'emplacement $slots',
    );
    return '$_temp0';
  }

  @override
  String ctrlDryPullOut(int temp, String spools, int safeTemp) {
    return 'Pour atteindre $temp °C, il faut sortir de l\'entrée de l\'AMS le bout du filament de $spools ; tant qu\'il reste chargé, le séchoir est limité à $safeTemp °C.';
  }

  @override
  String ctrlDryPullOutFirst(int temp) {
    return 'Utiliser $temp °C, je le sors';
  }

  @override
  String ctrlDryKeepLoaded(int temp) {
    return 'Utiliser $temp °C, le laisser chargé';
  }

  @override
  String ctrlDryNotFullyDryable(String spool) {
    return 'Cet AMS ne peut pas sécher $spool complètement.';
  }

  @override
  String ctrlDryNoSettingsFor(String spool) {
    return 'Pas de réglages de séchage pour $spool, la bobine ne compte pas pour la température.';
  }

  @override
  String ctrlDrySpoolSlot(String spool, int slot) {
    return '$spool (emplacement $slot)';
  }

  @override
  String ctrlDrySlotN(int slot) {
    return 'Emplacement $slot';
  }

  @override
  String get ctrlDryStatNow => 'Actuel';

  @override
  String ctrlDryLeft(String time) {
    return 'reste $time';
  }

  @override
  String ctrlDryOfTotal(String time) {
    return 'sur $time';
  }

  @override
  String get ctrlDryRestart => 'Redémarrer';

  @override
  String get ctrlDryRestartNotIdle =>
      'L\'AMS n\'a pas fini d\'arrêter le cycle précédent, le nouveau n\'a donc pas démarré. Réessayez dans un instant.';

  @override
  String ctrlDrySpools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bobines',
      one: '$count bobine',
    );
    return '$_temp0';
  }

  @override
  String get ctrlDryStopTitle => 'Arrêter le séchage ?';

  @override
  String ctrlDryStopBody(String ams) {
    return '$ams arrête de chauffer maintenant et le cycle prend fin.';
  }

  @override
  String get ctrlDrySlotAssign =>
      'Ouvre l\'emplacement pour assigner une bobine';

  @override
  String get ctrlDryDryerSlotsUnknown =>
      'L\'AMS n\'a pas encore indiqué quels emplacements son séchoir chauffe';

  @override
  String get ctrlDryRotate => 'Faire tourner les bobines pendant le séchage';

  @override
  String get ctrlDryRotateUnavailable =>
      'Un emplacement de cet AMS est chargé jusqu\'à la tête, les bobines ne peuvent donc pas tourner. Rétractez d\'abord le filament.';

  @override
  String get externalSlotsTitle => 'Emplacements externes';

  @override
  String get externalSlotsEdit => 'Nom et lien des emplacements externes';

  @override
  String get externalSlotsIntro =>
      'Donnez à chaque entrée externe un nom et, si vous le souhaitez, un lien vers la page de l’appareil qui l’alimente (un chargeur, un séchoir). Le lien s’ouvre depuis la feuille de l’emplacement.';

  @override
  String get externalSlotNameLink => 'Nom et lien';

  @override
  String get externalSlotName => 'Nom';

  @override
  String get externalSlotLink => 'Lien (facultatif)';

  @override
  String get externalSlotLinkInvalid =>
      'Utilisez une adresse commençant par http:// ou https://.';

  @override
  String get externalSlotSave => 'Enregistrer';

  @override
  String get externalSlotSaveFailed =>
      'Enregistrement impossible. Vérifiez les liens et réessayez.';

  @override
  String get externalSlotSaveError => 'Enregistrement impossible. Réessayez.';

  @override
  String get externalSlotLoadFailed =>
      'Impossible de charger les noms. Réessayez.';

  @override
  String externalSlotOpen(String name) {
    return 'Ouvrir $name';
  }

  @override
  String get externalSlotHasLink => 'Avec un lien';

  @override
  String sliceMixedHeading(int count) {
    return 'Filament mélangé · $count';
  }

  @override
  String get sliceMixedHint =>
      'Imprimé en alternant de fines couches des filaments ci-dessus. Non chargé dans un emplacement.';

  @override
  String sliceMixedSlot(String n) {
    return 'Emplacement $n';
  }

  @override
  String get sliceMixedTuned => 'Ajusté';

  @override
  String get sliceMixedUnused => 'Absent de ce plateau';

  @override
  String sliceMixedTuneTitle(String n) {
    return 'Ajuster l’emplacement $n';
  }

  @override
  String sliceMixedShareOf(String name) {
    return 'Part de $name';
  }

  @override
  String sliceMixedRemainder(String name, int percent) {
    return '$name : $percent % (le reste)';
  }

  @override
  String sliceMixedGradientStart(String name) {
    return 'Début · $name';
  }

  @override
  String sliceMixedGradientEnd(String name) {
    return 'Fin · $name';
  }

  @override
  String get sliceMixedMinShare => 'Chaque filament garde au moins 1 %.';

  @override
  String get sliceMixedBefore => 'Avant';

  @override
  String get sliceMixedAfter => 'Nouveau';

  @override
  String get sliceMixedReset => 'Réinitialiser';

  @override
  String get sliceMixedSave => 'Enregistrer';

  @override
  String get sliceMixedTune => 'Ajuster';

  @override
  String get sliceMixedSublayerOff =>
      'Les mélanges en dégradé s’impriment en couches alternées 50/50 quand les sous-couches de couleur mélangée sont désactivées.';

  @override
  String get sliceMixedTurnOn => 'Activer';

  @override
  String get sliceMixedVariableLayer =>
      'La sous-couche de couleur mélangée est activée. Avec une hauteur de couche variable, elle peut dégrader la qualité d’impression.';

  @override
  String get sliceMixedOrca =>
      'OrcaSlicer ne sait pas trancher les filaments mélangés. Passez le slicer sur Bambu Studio dans les réglages pour trancher ce projet.';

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
    return 'Réglages du filament : $slot';
  }

  @override
  String sliceFilamentSettingsTitle(String slot) {
    return '$slot : réglages';
  }

  @override
  String get sliceFilamentSettingsHint =>
      'Pour cette découpe uniquement. Un champ vide garde la valeur du préréglage.';

  @override
  String sliceFilamentSettingsUseFile(int count) {
    return 'Utiliser les réglages de filament du fichier ($count)';
  }

  @override
  String get sliceFilamentSettingsUseFileHint =>
      'Ce que l’auteur du fichier a modifié pour ce filament, réglé pour l’imprimante visée. Une valeur saisie l’emporte.';

  @override
  String sliceFilamentSettingsFileValue(String value) {
    return 'Fichier : $value';
  }

  @override
  String sliceFilamentSettingsUseFileValue(
    String setting,
    String value,
    String slot,
  ) {
    return 'Utiliser $setting du fichier ($value) pour $slot';
  }

  @override
  String get sliceFilamentSettingsFromPreset => 'Du préréglage';

  @override
  String get sliceFilamentSettingsNotNumber => 'Saisissez un nombre';

  @override
  String get sliceFilamentSettingsNotWhole => 'Saisissez un nombre entier';

  @override
  String sliceFilamentSettingsRange(String min, String max) {
    return 'De $min à $max';
  }

  @override
  String sliceFilamentSettingsRangeAbove(String min, String max) {
    return 'Plus de $min, jusqu’à $max';
  }

  @override
  String get sliceFilamentSettingsReset => 'Réinitialiser';

  @override
  String sliceFilamentSettingsResetField(String setting) {
    return 'Réinitialiser $setting';
  }

  @override
  String get sliceFilamentSettingsSave => 'Enregistrer';

  @override
  String get sliceFilamentSettingNozzleTemperature => 'Température de la buse';

  @override
  String get sliceFilamentSettingNozzleTemperatureFirstLayer =>
      'Température de la buse, première couche';

  @override
  String get sliceFilamentSettingFlowRatio => 'Ratio de débit';

  @override
  String get sliceFilamentSettingRetractionLength => 'Longueur de rétraction';

  @override
  String get sliceFilamentSettingMaxVolumetricSpeed =>
      'Vitesse volumétrique maximale';

  @override
  String get certProblemTitle => 'Problème de certificat';

  @override
  String get certCauseWrongAddress =>
      'Le certificat est pour une autre adresse';

  @override
  String get certCauseExpired => 'Le certificat a expiré';

  @override
  String get certCauseNotYetValid => 'Le certificat n\'est pas encore valide';

  @override
  String get certCauseIncompleteChain =>
      'Le serveur n\'envoie pas toute la chaîne de certificats';

  @override
  String get certCauseUnknownIssuer =>
      'Ce téléphone ne fait pas confiance à l\'émetteur';

  @override
  String certHintWrongAddress(String name, String host) {
    return 'Le serveur a envoyé un certificat émis pour $name. Vous vous êtes connecté à $host. Utilisez plutôt ce nom.';
  }

  @override
  String get certHintWrongAddressNoName =>
      'Le certificat a été émis pour un autre nom que celui utilisé pour la connexion. Utilisez le nom du certificat.';

  @override
  String get certHintIncompleteChain =>
      'Le serveur n\'envoie que son propre certificat. Il doit aussi envoyer la chaîne complète : utilisez fullchain.pem au lieu de cert.pem.';

  @override
  String get certHintUnknownIssuer =>
      'S\'il s\'agit de votre propre autorité de certification, importez son certificat. Une autorité publique peut aussi échouer quand le serveur omet son certificat intermédiaire.';

  @override
  String certHintExpired(String date) {
    return 'Il a expiré le $date. Vérifiez le serveur et l\'horloge de ce téléphone.';
  }

  @override
  String certHintNotYetValid(String date) {
    return 'Il sera valide le $date. Vérifiez l\'horloge de ce téléphone.';
  }

  @override
  String get certHintOther =>
      'Ce téléphone n\'a pas pu vérifier le certificat. Comparez-le à celui que vous attendez.';

  @override
  String get certSheetSent => 'Ce que le serveur a envoyé';

  @override
  String get certIssuedTo => 'Émis pour';

  @override
  String get certIssuedBy => 'Émis par';

  @override
  String get certValid => 'Validité';

  @override
  String get certFingerprint => 'Empreinte (SHA-256)';

  @override
  String get certCopyFingerprint => 'Copier l\'empreinte';

  @override
  String get certFingerprintCopied => 'Empreinte copiée';

  @override
  String get certViewNote =>
      'Voir un certificat ne signifie pas lui faire confiance.';

  @override
  String get certUnavailable => 'Impossible de lire le certificat du serveur.';

  @override
  String get certHintClock =>
      'Vérifiez le serveur et l\'horloge de ce téléphone.';

  @override
  String get queueSettingsWakeTitle =>
      'Allumer une imprimante qui attend son plateau';

  @override
  String get queueSettingsWakeDesc =>
      'Pour un travail en file d\'une seule imprimante. Désactivé : une imprimante éteinte reste éteinte jusqu\'à la confirmation du plateau. Activé : elle est allumée quand même, par exemple pour vérifier le plateau avec sa caméra.';

  @override
  String get archiveSettingsTitle => 'Archive';

  @override
  String get serverSettingsArchiveSubtitle => 'Timelapses sur l\'imprimante';

  @override
  String get archiveDeleteTimelapseTitle =>
      'Supprimer les timelapses de l\'imprimante';

  @override
  String get archiveDeleteTimelapseDesc =>
      'Un timelapse est supprimé du stockage de l\'imprimante une fois dans l\'archive et sa taille vérifiée. Désactivé laisse les vidéos sur l\'imprimante.';

  @override
  String get sliceOnePerPlate => 'Un fichier par plateau';

  @override
  String get sliceOnePerPlateHint =>
      'Chaque plateau dans son propre fichier numéroté.';

  @override
  String get sliceAllPlatesSeparateHint =>
      'Les filaments couvrent chaque emplacement du projet.';

  @override
  String sliceAllPlatesSeparate(int count) {
    return 'Découper $count plateaux en fichiers séparés';
  }

  @override
  String sliceDoneFiles(int count) {
    return 'Enregistré en $count fichiers';
  }

  @override
  String get queueEditAlsoPrintOn => 'Imprimer aussi sur';

  @override
  String sliceObjectCount(int count) {
    return 'Modifications : $count';
  }

  @override
  String get sliceObjectNoSource =>
      'Aucune source non découpée n’est enregistrée pour cette archive. Les commandes de géométrie sont indisponibles.';

  @override
  String sliceObjectFallback(int index) {
    return 'Objet $index';
  }

  @override
  String get sliceObjectsEmpty =>
      'Aucun objet pouvant pivoter n\'a été trouvé dans ce fichier.';

  @override
  String sliceObjectRotationAxis(String axis) {
    return 'Rotation autour de $axis en degrés';
  }

  @override
  String sliceObjectRotateMinus(String axis, int degrees) {
    return 'Faire pivoter $axis de −$degrees degrés';
  }

  @override
  String sliceObjectRotatePlus(String axis, int degrees) {
    return 'Faire pivoter $axis de +$degrees degrés';
  }

  @override
  String sliceObjectPositionAxis(String axis) {
    return 'Position en $axis (mm)';
  }

  @override
  String get sliceObjectReset => 'Réinitialiser l\'objet';

  @override
  String get sliceObjectResetAll => 'Réinitialiser toutes les modifications';

  @override
  String get sliceObjectRotate => 'Faire pivoter';

  @override
  String get sliceObjectMove => 'Déplacer';

  @override
  String get sliceObjectDegreesHint =>
      'Les rotations utilisent les coordonnées de l\'imprimante dans l\'ordre X, Y, puis Z. Les décalages de position sont exprimés en millimètres par rapport à la source.';

  @override
  String get sliceObjectOrientLocked =>
      'L\'orientation automatique contrôle les rotations pendant l\'aperçu et le découpage. Les rotations manuelles sont temporairement ignorées.';

  @override
  String get sliceObjectArrangeLocked =>
      'La disposition automatique contrôle le placement pendant l\'aperçu et le découpage. Les déplacements manuels sont temporairement ignorés.';

  @override
  String get sliceObjects => 'Faire pivoter et déplacer les objets';

  @override
  String get sliceObjectsDone => 'Terminé';

  @override
  String get sliceModelError => 'Impossible de charger le modèle';

  @override
  String sliceModelHttpError(int status) {
    return 'Le serveur n\'a pas fourni le fichier du modèle ($status).';
  }

  @override
  String get labelGroupPrinter => 'Imprimante d’étiquettes';

  @override
  String get labelGroupSheet => 'Feuille d’étiquettes, imprimante classique';

  @override
  String get labelGroupAms => 'Support AMS';

  @override
  String get labelMoreOptions => 'Plus d’options';

  @override
  String get labelServerPrinterSetUp => 'Configurer l’imprimante du serveur';

  @override
  String get inventoryLabelsDymo99012 => 'DYMO 99012 / 99013 (89 × 36 mm)';

  @override
  String get inventoryLabelsDymo11352 => 'DYMO 11352 (54 × 25 mm)';

  @override
  String get inventoryLabelsDymoHint =>
      'Une par page ; à imprimer avec le pilote DYMO.';

  @override
  String get labelSheetPage4x6 => '4 × 6 po';

  @override
  String stepLower(String step) {
    return 'Baisser de $step';
  }

  @override
  String stepRaise(String step) {
    return 'Augmenter de $step';
  }

  @override
  String stepDecrease(String step) {
    return 'Réduire de $step';
  }

  @override
  String stepIncrease(String step) {
    return 'Accroître de $step';
  }

  @override
  String get dryTempLess => 'Température : baisser de 1°C';

  @override
  String get dryTempMore => 'Température : augmenter de 1°C';

  @override
  String get dryTimeLess => 'Durée : réduire d’une heure';

  @override
  String get dryTimeMore => 'Durée : ajouter une heure';

  @override
  String get colorNameTeal => 'Bleu canard';

  @override
  String get colorWheelHint =>
      'Roue des couleurs. Vous pouvez aussi saisir la couleur en code HEX';

  @override
  String pickerIconName(String icon) {
    String _temp0 = intl.Intl.selectLogic(icon, {
      'droplet': 'Goutte',
      'flame': 'Flamme',
      'ruler': 'Règle',
      'sparkles': 'Étincelles',
      'square': 'Carré',
      'cable': 'Câble',
      'wrench': 'Clé',
      'calendar': 'Calendrier',
      'timer': 'Minuteur',
      'cog': 'Engrenage',
      'fan': 'Ventilateur',
      'zap': 'Éclair',
      'wind': 'Vent',
      'thermometer': 'Thermomètre',
      'layers': 'Couches',
      'box': 'Boîte',
      'target': 'Cible',
      'refreshcw': 'Actualiser',
      'settings': 'Réglages',
      'filter': 'Filtre',
      'circledot': 'Point dans un cercle',
      'globe': 'Globe',
      'link': 'Lien',
      'externallink': 'Lien externe',
      'book': 'Livre',
      'filetext': 'Document',
      'home': 'Maison',
      'star': 'Étoile',
      'heart': 'Cœur',
      'bookmark': 'Signet',
      'shoppingcart': 'Chariot',
      'music': 'Note de musique',
      'video': 'Vidéo',
      'image': 'Image',
      'camera': 'Appareil photo',
      'map': 'Carte',
      'compass': 'Boussole',
      'coffee': 'Café',
      'gift': 'Cadeau',
      'cloud': 'Nuage',
      'database': 'Base de données',
      'folder': 'Dossier',
      'mail': 'Enveloppe',
      'phone': 'Téléphone',
      'user': 'Personne',
      'users': 'Personnes',
      'server': 'Serveur',
      'terminal': 'Terminal',
      'code': 'Code',
      'other': 'Icône',
    });
    return '$_temp0';
  }

  @override
  String get sliceCopies => 'Copies du plateau';

  @override
  String get sliceCopiesHint =>
      'Le trancheur les dispose sur un plateau. Échec si elles ne tiennent pas.';

  @override
  String get sliceObjectCopiesLocked =>
      'Le trancheur place les copies : les déplacements manuels sont ignorés.';

  @override
  String get airPurifier => 'Purificateur d’air';

  @override
  String get airPurifierFan => 'Ventilateur';

  @override
  String airPurifierFanRpm(String rpm) {
    return '$rpm tr/min';
  }

  @override
  String get airPurifierFilterUsed => 'Usure du filtre';

  @override
  String get airPurifierModeMax => 'Max.';

  @override
  String get airPurifierModeStandard => 'Standard';

  @override
  String get airPurifierModeSilent => 'Silencieux';

  @override
  String get airPurifierModeOff => 'Arrêté';

  @override
  String get spoolbuddyTitle => 'SpoolBuddy';

  @override
  String get serverSettingsSpoolbuddySubtitle =>
      'Poids à partir duquel il scanne';

  @override
  String get scanStartWeight => 'Scanner à partir de';

  @override
  String get scanStartWeightDesc =>
      'Tout ce qui est plus léger est ignoré, p. ex. un couvercle.';

  @override
  String get scanStartWeightFailed => 'Impossible d’enregistrer le poids';

  @override
  String get scanStartWeightLess => 'Moins de poids';

  @override
  String get scanStartWeightMore => 'Plus de poids';

  @override
  String get spoolbuddyNone => 'Aucun SpoolBuddy avec ce réglage';

  @override
  String get liveviewChamber => 'Chambre';

  @override
  String liveviewNow(String camera) {
    return 'Vue en direct : $camera';
  }

  @override
  String liveviewSwitching(String camera) {
    return 'Passage à : $camera…';
  }

  @override
  String liveviewSwitched(String camera) {
    return 'Vue en direct : $camera. Bambu Studio et Handy ont changé aussi.';
  }

  @override
  String get liveviewNotConfirmed =>
      'L’imprimante n’a pas confirmé le changement. Elle est peut-être occupée.';

  @override
  String liveviewChangedElsewhere(String camera) {
    return 'Vue en direct changée ailleurs : $camera';
  }

  @override
  String get editPrinterDetectionCamera => 'Caméra de détection d’échecs';

  @override
  String get editPrinterDetectionCameraHelp =>
      'La détection marche tant que cette caméra est en vue en direct.';

  @override
  String get editPrinterDetectionAtStart => 'L’activer pendant les impressions';

  @override
  String get editPrinterDetectionAtStartHelp =>
      'Bambu Studio et Handy changent aussi.';

  @override
  String get aiDetectionPaused => 'Détection en pause';

  @override
  String aiDetectionPausedWhy(String wanted, String live) {
    return 'La détection d’échec utilise la caméra « $wanted », mais « $live » est en direct.';
  }

  @override
  String aiDetectionSwitchBack(String camera) {
    return 'Passer à : $camera';
  }

  @override
  String aiDetectionReadLive(String camera) {
    return 'Détecter avec : $camera';
  }

  @override
  String get aiDetectionReadLiveHelp => 'La vue en direct ne change pas.';

  @override
  String get plateCheckTitle => 'Vérification du plateau';

  @override
  String get plateCheckSwitch => 'Vérifier avant l\'impression';

  @override
  String get plateCheckSwitchHint =>
      'S\'il reste un objet sur le plateau, le serveur met l\'impression en pause.';

  @override
  String get plateCheckEmpty => 'Le plateau semble vide';

  @override
  String get plateCheckNotEmpty => 'Il y a quelque chose sur le plateau';

  @override
  String plateCheckDifference(String difference) {
    return 'Différence : $difference';
  }

  @override
  String plateCheckConfidence(String confidence) {
    return 'Certitude : $confidence';
  }

  @override
  String get plateCheckNow => 'Vérifier';

  @override
  String get plateCheckRunning => 'Vérification du plateau en cours';

  @override
  String get plateCheckEditArea => 'Modifier la zone';

  @override
  String plateCheckPhotos(int count, int max) {
    return 'Photos du plateau vide ($count sur $max)';
  }

  @override
  String get plateCheckUnnamed => 'Sans nom';

  @override
  String get plateCheckAddPhoto => 'Ajouter une photo';

  @override
  String get plateCheckFirstTitle => 'Prenez une photo du plateau vide';

  @override
  String get plateCheckFirstBody =>
      'Retirez tout ce qui s\'y trouve. Le serveur compare le plateau à cette photo avant chaque impression.';

  @override
  String plateCheckNoPhotoFrom(String camera) {
    return 'Il n\'y a pas encore de photo de cette caméra : $camera';
  }

  @override
  String get plateCheckTakePhoto => 'Prendre la photo';

  @override
  String get plateCheckPhotoSaved => 'Photo enregistrée';

  @override
  String get plateCheckPhotoFailed => 'La photo n\'a pas pu être enregistrée';

  @override
  String get plateCheckDeleteTitle => 'Supprimer cette photo ?';

  @override
  String get plateCheckDeleteBody =>
      'Le serveur ne comparera plus le plateau à cette photo.';

  @override
  String get plateCheckArea => 'Zone du plateau';

  @override
  String get plateCheckAreaHint =>
      'Faites glisser le cadre ou ses coins pour qu\'il ne couvre que le plateau.';

  @override
  String plateCheckAreaLeft(int percent) {
    return 'Depuis la gauche : $percent %';
  }

  @override
  String plateCheckAreaTop(int percent) {
    return 'Depuis le haut : $percent %';
  }

  @override
  String plateCheckAreaWidth(int percent) {
    return 'Largeur : $percent %';
  }

  @override
  String plateCheckAreaHeight(int percent) {
    return 'Hauteur : $percent %';
  }

  @override
  String get plateCheckNotRun => 'Le plateau n\'a pas pu être vérifié';

  @override
  String plateCheckFailedBody(String printer, String reason) {
    return '$printer continue d\'imprimer. Raison : $reason';
  }

  @override
  String get plateCheckNoFrame => 'aucune image de la caméra';

  @override
  String get plateCheckBadFrame => 'l\'image de la caméra est illisible';

  @override
  String get plateCheckAnalysisFailed => 'l\'image n\'a pas pu être analysée';

  @override
  String get plateCheckNoAnalysis =>
      'l\'analyse d\'image n\'est pas installée sur le serveur';

  @override
  String get plateCheckNoPhoto => 'il n\'y a pas de photo du plateau vide';

  @override
  String get plateCheckNoCameraPhoto =>
      'il n\'y a pas encore de photo de la caméra en direct';

  @override
  String get plateCheckError => 'une erreur inattendue';

  @override
  String get plateCheckListChanged =>
      'La liste des photos vient d\'être actualisée. Réessayez.';

  @override
  String widgetUntil(String time) {
    return 'jusqu\'à $time';
  }

  @override
  String widgetStale(String hours) {
    return 'Données d’il y a $hours h';
  }

  @override
  String widgetLastState(String state) {
    return 'Dernier état : $state. Touchez pour actualiser.';
  }

  @override
  String get widgetSettingsTitle => 'Widget';

  @override
  String get widgetSettingsAuto => 'Celle qui imprime';

  @override
  String get widgetSettingsPrinter => 'Imprimante';

  @override
  String get widgetSettingsSave => 'Enregistrer';

  @override
  String get inventoryGroupSpools => 'Regrouper les bobines identiques';

  @override
  String get inventoryStockByColour => 'Stock par couleur';
}
