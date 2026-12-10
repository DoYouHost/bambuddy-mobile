import 'package:bambuddy_mobile/core/models/plate_list.dart';
import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/features/queue/queue_filaments.dart';
import 'package:flutter_test/flutter_test.dart';

/// What each alternative of a cross-model job prints (server #3846), by the
/// web's `queuePlannedFilaments.ts` rules.
void main() {
  PlateList plates(int count, {String? secondName}) => PlateList.fromJson({
    'is_multi_plate': count > 1,
    'plates': [
      for (var i = 1; i <= count; i++)
        {
          'index': i,
          'name': i == 2 ? secondName : null,
          'filaments': [
            {
              'slot_id': 1,
              'type': 'PLA',
              'color': '#FF0000',
              'used_grams': 5,
              'used_in_plate': true,
            },
          ],
        },
    ],
  });

  Map<String, dynamic> version(
    String model,
    int file, {
    int? plate,
    String? colour,
    bool served = true,
  }) => {
    'library_file_id': file,
    'filename': '$model.3mf',
    'target_model': model,
    'position': 0,
    if (served) ...{
      'plate_id': plate,
      'filament_overrides': colour == null
          ? null
          : [
              {'slot_id': 1, 'type': 'PLA', 'color': colour},
            ],
    },
  };

  QueueItem job(List<Map<String, dynamic>> versions, {int? printerId}) =>
      QueueItem.fromJson({
        'id': 1,
        'position': 1,
        'status': 'pending',
        'printer_id': printerId,
        'variants': versions,
      });

  List<VariantPlan> plansOf(QueueItem item, Map<int, PlateList> files) =>
      variantPlans(item, (id) => files[id], (n) => 'plate $n');

  test('each version prints its own plate in its own colours', () {
    final plans = plansOf(
      job([version('P1S', 1, plate: 2, colour: '#00FF00'), version('X1C', 2)]),
      {1: plates(2, secondName: 'Lid'), 2: plates(1)},
    );

    expect(plans.map((p) => p.model), ['P1S', 'X1C']);
    expect(plans.map((p) => p.plate), ['Lid', null]);
    expect(plans.map((p) => p.filaments.single.color), ['#00FF00', '#FF0000']);
    expect(variantPlansAgree(plans), isFalse);
  });

  test('an unnamed plate goes by its number', () {
    final plans = plansOf(job([version('P1S', 1, plate: 2)]), {1: plates(2)});
    expect(plans.single.plate, 'plate 2');
  });

  test('versions alike in all but case and alpha agree', () {
    final plans = plansOf(
      job([
        version('P1S', 1, colour: '#00ff00ff'),
        version('X1C', 2, colour: '#00FF00'),
      ]),
      {1: plates(1), 2: plates(1)},
    );
    expect(variantPlansAgree(plans), isTrue);
  });

  test('the overrides stand in while the plates load', () {
    final plans = plansOf(job([version('P1S', 1, colour: '#00FF00')]), {});
    expect(plans.single.filaments.single.color, '#00FF00');
    expect(plans.single.plate, isNull);
  });

  test('nothing is said where there is nothing to say', () {
    final files = {1: plates(1)};
    // A server that names no plate: a colour could be another print's.
    expect(plansOf(job([version('P1S', 1, served: false)]), files), isEmpty);
    // A printer already picked: the job's own file describes it.
    expect(plansOf(job([version('P1S', 1)], printerId: 3), files), isEmpty);
    expect(plansOf(job(const []), files), isEmpty);
  });

  test('a version with a null plate is reported all the same', () {
    final item = job([version('P1S', 1)]);
    expect(item.variants.single.plateReported, isTrue);
    expect(item.variants.single.plateId, isNull);
    expect(item.variants.single.filamentOverrides, isNull);
  });
}
