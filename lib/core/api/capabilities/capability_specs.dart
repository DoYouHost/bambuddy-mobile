/// Every [ServerFeature], written once as a question about a server's own
/// OpenAPI document (docs/20-printbuddy-support.md §4.2).
///
/// Each predicate names the route or field the app's gate guards, and is checked
/// against the documents of five servers in `test/contract/` (Bambuddy 1.2.5,
/// 1.2.5.7, 1.3.0, daily, Printbuddy). A field in a schema is the right oracle for
/// the *silent drop* behind most rows (docs/20-server-gates.md): an old server drops
/// an unknown key exactly because its model has no such field.
///
/// Not every row is a predicate. A feature that is a behaviour no document
/// states answers `null` here and is left to the next rung.
library;

import '../server_version.dart';
import 'capability_spec.dart';

const _slice = '/library/files/{}/slice';
const _queue = '/queue/';
const _labels = '/inventory/labels';

/// The question behind each row. A row absent from the map has no document
/// answer, and the next rung speaks.
const Map<ServerFeature, CapabilitySpec> capabilitySpecs = {
  // `bed_levelling` / `flow_cali` / `nozzle_offset_cali` took booleans before
  // 1.2.5; `auto` is a 422 there.
  ServerFeature.triStateCalibration: EnumValueSpec(
    'POST',
    _queue,
    'bed_levelling',
    'auto',
  ),

  ServerFeature.crossModelVariants: AllSpec([
    RouteSpec('POST', '/library/variant-groups'),
    RequestFieldSpec('POST', _queue, 'variants'),
  ]),
  ServerFeature.sliceLayoutOptions: AllSpec([
    RequestFieldSpec('POST', _slice, 'auto_orient'),
    RequestFieldSpec('POST', _slice, 'auto_arrange'),
  ]),
  ServerFeature.processOverrides: AllSpec([
    RequestFieldSpec('POST', _slice, 'process_overrides'),
    RouteSpec('GET', '/slicer/preset-values'),
  ]),
  ServerFeature.printerSensorHistory: RouteSpec(
    'GET',
    '/printer-sensor-history/{}',
  ),
  ServerFeature.usersSlimListing: RouteSpec('GET', '/users/slim'),
  // A printer is a Bambu unless the create body can say otherwise.
  ServerFeature.printerProviders: RequestFieldSpec(
    'POST',
    '/printers/',
    'provider',
  ),
  // The cost columns are in the response of every build; the sort keys are
  // what an older server lacks.
  ServerFeature.printLogCostEnergy: AllSpec([
    QueryParamSpec('GET', '/print-log/', 'sort_by'),
    QueryParamSpec('GET', '/print-log/', 'sort_dir'),
  ]),
  ServerFeature.labelStartingPosition: RequestFieldSpec(
    'POST',
    _labels,
    'starting_position',
  ),
  ServerFeature.labelFields: AllSpec([
    RequestFieldSpec('POST', _labels, 'fields'),
    RequestFieldSpec('POST', _labels, 'format'),
    RequestFieldSpec('POST', _labels, 'dpi'),
  ]),
  // The stocks are enum values, and `dymo_11352` stands for all of them.
  ServerFeature.labelStock141: EnumValueSpec(
    'POST',
    _labels,
    'template',
    'dymo_11352',
  ),
  // Both arrive together; offering an upload with no way to print it, or the
  // reverse, would be half a feature.
  ServerFeature.printerFileUpload: AllSpec([
    RouteSpec('POST', '/printers/{}/files/upload'),
    RouteSpec('POST', '/printers/{}/files/start'),
  ]),
  ServerFeature.printerFilesDownloadJob: RouteSpec(
    'POST',
    '/printers/{}/files/download-job',
  ),
  ServerFeature.scheduledDryings: RouteSpec('GET', '/scheduled-dryings'),
  ServerFeature.dryingPlan: RouteSpec('GET', '/printers/{}/ams/{}/drying-plan'),
  ServerFeature.externalSlots: RouteSpec('GET', '/printers/{}/external-slots'),
  ServerFeature.archivePrinterMedia: AllSpec([
    RouteSpec('GET', '/archives/{}/printer-media'),
    RouteSpec('POST', '/archives/{}/media-download-token'),
  ]),
  ServerFeature.locationHaSensors: RouteSpec('GET', '/location-ha-sensors/'),
  ServerFeature.printerLocations: RouteSpec('GET', '/printer-locations/'),
  ServerFeature.spoolModelPresets: RouteSpec(
    'GET',
    '/inventory/spools/{}/filament-presets',
  ),
  // A behaviour: a 400 on tray id 128. The one thing a document says about it is
  // the sentence on the parameter, which both servers that load it carry.
  ServerFeature.amsHtLoad: DescriptionContainsSpec(
    'POST',
    '/printers/{}/ams/load',
    '128-135 for an AMS-HT',
  ),
  ServerFeature.libraryQueueTarget: AllSpec([
    RequestFieldSpec('POST', '/library/files/add-to-queue', 'printer_id'),
    RequestFieldSpec('POST', '/library/files/add-to-queue', 'target_model'),
  ]),
  ServerFeature.libraryFileExtras: AllSpec([
    ResponseFieldSpec('GET', '/library/files', 'photo_count'),
    RouteSpec('POST', '/library/files/{}/photos'),
  ]),
  ServerFeature.batchListing: RouteSpec('GET', '/queue/batches'),
  ServerFeature.batchGrouping: AllSpec([
    RouteSpec('POST', '/queue/batches'),
    RouteSpec('POST', '/queue/batches/{}/ungroup'),
  ]),
  ServerFeature.batchOrders: AllSpec([
    RouteSpec('PATCH', '/queue/batches/{}'),
    RouteSpec('POST', '/queue/batches/{}/dispatch'),
  ]),
  ServerFeature.printOutcome: RequestFieldSpec(
    'PATCH',
    '/queue/{}',
    'confirm_outcome',
  ),
  ServerFeature.apiKeyNotificationScope: RequestFieldSpec(
    'POST',
    '/api-keys/',
    'can_send_notifications',
  ),
  ServerFeature.spoolSuppliers: RouteSpec('GET', '/inventory/suppliers'),
  ServerFeature.spoolMaterialNumber: RouteSpec(
    'GET',
    '/inventory/stats/material-numbers',
  ),
  ServerFeature.spoolLastDried: RequestFieldSpec(
    'PATCH',
    '/inventory/spools/{}',
    'last_dried_at',
  ),
  ServerFeature.profileDefaults: RouteSpec(
    'GET',
    '/inventory/profile-defaults',
  ),
  ServerFeature.assignmentMove: RequestFieldSpec(
    'POST',
    '/inventory/assignments',
    'move',
  ),
  ServerFeature.archiveRuns: AllSpec([
    RequestFieldSpec('PATCH', '/print-log/{}', 'notes'),
    RequestFieldSpec('PATCH', '/archives/{}', 'run_id'),
  ]),
  ServerFeature.archiveMerge: AllSpec([
    RouteSpec('GET', '/archives/merge-count'),
    RouteSpec('POST', '/archives/merge'),
  ]),
  ServerFeature.archiveCalendar: RouteSpec('GET', '/archives/prints'),
  ServerFeature.labelTemplates: RouteSpec('GET', '/label-templates'),
  ServerFeature.wled: AllSpec([
    RouteSpec('POST', '/printers/{}/wled/presets'),
    RequestFieldSpec('PATCH', '/printers/{}', 'wled_config'),
  ]),
  ServerFeature.ams3hUnloadAll: RouteSpec(
    'POST',
    '/printers/{}/ams/unload-all',
  ),
  ServerFeature.queueDuplicate: RouteSpec('POST', '/queue/duplicate'),
  ServerFeature.clearsPlate: RequestFieldSpec('POST', _queue, 'clears_plate'),
  ServerFeature.projectFileStatus: ResponseFieldSpec(
    'GET',
    '/projects/{}/file-progress',
    'queued_count',
  ),
  ServerFeature.queueLabel: RequestFieldSpec('POST', _queue, 'label'),
  ServerFeature.groupFilamentRules: AllSpec([
    RequestFieldSpec('POST', '/groups/', 'restrict_filaments'),
    RequestFieldSpec('POST', '/groups/', 'filament_rules'),
  ]),
  ServerFeature.sliceNozzles: AllSpec([
    RequestFieldSpec('POST', _slice, 'nozzle_volume_type'),
    RequestFieldSpec('POST', _slice, 'filament_map'),
  ]),
  ServerFeature.sliceFilamentSettings: AllSpec([
    RequestFieldSpec('POST', _slice, 'design_filament_setting_keys'),
    RequestFieldSpec('POST', _slice, 'filament_setting_overrides'),
  ]),
  ServerFeature.sliceOnePerPlate: RequestFieldSpec(
    'POST',
    _slice,
    'one_file_per_plate',
  ),
  ServerFeature.sliceCopies: RequestFieldSpec('POST', _slice, 'copies'),
  ServerFeature.queueExtraModels: RequestFieldSpec(
    'POST',
    _queue,
    'extra_target_models',
  ),
  ServerFeature.sliceObjectRotations: RequestFieldSpec(
    'POST',
    _slice,
    'object_rotations',
  ),
  ServerFeature.queueTodo: RouteSpec('GET', '/queue/todo'),
  ServerFeature.maintenanceLog: RouteSpec(
    'GET',
    '/maintenance/printers/{}/log',
  ),
  ServerFeature.maintenanceCountedIntervals: AllSpec([
    EnumValueSpec('POST', '/maintenance/types', 'interval_type', 'prints'),
    EnumValueSpec('POST', '/maintenance/types', 'interval_type', 'grams'),
  ]),
};

/// The highest chamber target the document lets a request carry: the `maximum`
/// of the `target` parameter. 60 on Bambuddy 1.2.5, 65 from 1.2.5.7.
const chamberTargetSpec = ParamMaxSpec(
  'POST',
  '/printers/{}/temperature/chamber',
  'target',
);

/// What a manifest never believes whatever a document says: the hottest chamber
/// target any measured server accepts. A schema that declares more is a
/// misconfiguration or a server nobody has measured, and raising this is a
/// reviewed code change, never a server's say-so (decision 6).
const chamberTargetCeilingC = 65;
