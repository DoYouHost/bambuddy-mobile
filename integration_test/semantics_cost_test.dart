// ignore_for_file: depend_on_referenced_packages

import 'dart:developer' as developer;
import 'dart:io';
import 'dart:isolate';
import 'dart:ui';

import 'package:bambuddy_mobile/features/shell/root_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:vm_service/vm_service.dart' as vm;
import 'package:vm_service/vm_service_io.dart';

import 'support/demo_session.dart';

/// What it costs to keep the semantics tree built all the time — the price of
/// recording every tap for usage statistics, since the interaction probe names a
/// tap from that tree. Not a pass/fail test: it prints one `RESULT` line per
/// scenario and mode, and the numbers are read by a person.
///
/// Runs the real app in demo mode on a device, alternating semantics off and on
/// in A-B-B-A order so that thermal drift and a warming JIT land on both sides.
/// Profile mode is the only one whose numbers mean anything:
///
///     flutter drive --profile --driver=test_driver/integration_test.dart \
///         --target=integration_test/semantics_cost_test.dart \
///         -d emulator-5554 --flavor mobile
///
/// An emulator on a desktop CPU flatters every number; the ratio between the two
/// modes is the result, not the milliseconds.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  /// utime + stime of the whole process in milliseconds, from `/proc/self/stat`
  /// (clock ticks, 100 a second on Android). Energy on a phone follows CPU time
  /// far more closely than anything else a host test can read, which makes it
  /// the stand-in for battery: an emulator has no power model of its own.
  int cpuMs() {
    final raw = File('/proc/self/stat').readAsStringSync();
    // The command name may hold spaces; everything after its closing paren is
    // plain fields, and utime / stime are the 12th and 13th of those.
    final fields = raw.substring(raw.lastIndexOf(')') + 2).split(' ');
    return (int.parse(fields[11]) + int.parse(fields[12])) * 10;
  }

  double pssMb() {
    final line = File(
      '/proc/self/smaps_rollup',
    ).readAsLinesSync().firstWhere((l) => l.startsWith('Pss:'));
    return int.parse(RegExp(r'\d+').firstMatch(line)!.group(0)!) / 1024;
  }

  /// Dart heap after a forced collection, so a tree that is merely garbage does
  /// not count and one that is still referenced does.
  Future<double> heapMbAfterGc(vm.VmService service, String isolateId) async {
    await service.getAllocationProfile(isolateId, gc: true);
    final usage = await service.getMemoryUsage(isolateId);
    return ((usage.heapUsage ?? 0) + (usage.externalUsage ?? 0)) / (1 << 20);
  }

  var lastCpuMs = 0;
  var lastWallMs = 0;

  // Frame timings arrive in batches, some of them after the scenario ended.
  Future<List<FrameTiming>> measure(
    WidgetTester tester,
    Future<void> Function() scenario,
  ) async {
    final frames = <FrameTiming>[];
    void collect(List<FrameTiming> batch) => frames.addAll(batch);
    SchedulerBinding.instance.addTimingsCallback(collect);
    final cpuBefore = cpuMs();
    final wallBefore = DateTime.now();
    await scenario();
    lastCpuMs = cpuMs() - cpuBefore;
    lastWallMs = DateTime.now().difference(wallBefore).inMilliseconds;
    await pumpFor(tester, const Duration(milliseconds: 600));
    SchedulerBinding.instance.removeTimingsCallback(collect);
    // The first frames after a mode switch pay for building or dropping the tree
    // once; that is a cost of switching, not of living with it.
    return frames.length > 10 ? frames.sublist(5) : frames;
  }

  double ms(Duration d) => d.inMicroseconds / 1000;

  double percentile(List<double> sorted, double p) =>
      sorted[((sorted.length - 1) * p).round()];

  String summarise(
    List<FrameTiming> frames,
    Iterable<double> Function(FrameTiming) pick,
  ) {
    final v = frames.expand(pick).toList()..sort();
    if (v.isEmpty) return 'n/a';
    final mean = v.reduce((a, b) => a + b) / v.length;
    return 'mean ${mean.toStringAsFixed(2)} '
        'p90 ${percentile(v, .9).toStringAsFixed(2)} '
        'p99 ${percentile(v, .99).toStringAsFixed(2)}';
  }

  testWidgets(
    'semantics always on vs off',
    (tester) async {
      await enterDemo(tester);

      final router = GoRouter.of(tester.element(find.byType(RootScaffold)));

      final scenarios = <String, Future<void> Function()>{
        'dashboard idle 8s': () async {
          router.go('/');
          await pumpFor(tester, const Duration(seconds: 1));
          await pumpFor(tester, const Duration(seconds: 8));
        },
        'inventory fling x8': () async {
          router.go('/inventory');
          await pumpFor(tester, const Duration(seconds: 2));
          for (var i = 0; i < 4; i++) {
            await tester.fling(
              find.byType(Scrollable).first,
              const Offset(0, -700),
              2500,
            );
            await pumpFor(tester, const Duration(milliseconds: 900));
            await tester.fling(
              find.byType(Scrollable).first,
              const Offset(0, 700),
              2500,
            );
            await pumpFor(tester, const Duration(milliseconds: 900));
          }
        },
      };

      expect(
        SemanticsBinding.instance.semanticsEnabled,
        isFalse,
        reason: 'the baseline must really be semantics off',
      );

      for (final entry in scenarios.entries) {
        final results = <bool, List<FrameTiming>>{true: [], false: []};
        final cpu = <bool, int>{true: 0, false: 0};
        final wall = <bool, int>{true: 0, false: 0};
        for (final on in [false, true, true, false]) {
          final handle = on
              ? SemanticsBinding.instance.ensureSemantics()
              : null;
          // One settling pass so the tree exists before the first measured frame.
          await pumpFor(tester, const Duration(milliseconds: 500));
          results[on]!.addAll(await measure(tester, entry.value));
          cpu[on] = cpu[on]! + lastCpuMs;
          wall[on] = wall[on]! + lastWallMs;
          handle?.dispose();
          await pumpFor(tester, const Duration(milliseconds: 500));
        }
        for (final on in [false, true]) {
          final f = results[on]!;
          final janky = f.where((t) => ms(t.buildDuration) > 16.7).length;
          // ignore: avoid_print
          print(
            'RESULT ${entry.key} | semantics ${on ? 'ON ' : 'OFF'} | '
            'frames ${f.length} | '
            'build ms ${summarise(f, (t) => [ms(t.buildDuration)])} | '
            'raster ms ${summarise(f, (t) => [ms(t.rasterDuration)])} | '
            'build>16.7ms $janky | '
            'cpu ${cpu[on]} ms over ${wall[on]} ms wall = '
            '${(100 * cpu[on]! / wall[on]!).toStringAsFixed(1)}% of one core',
          );
        }
      }

      // Memory: the same screens, settled, with the tree built and with it
      // dropped, A-B-B-A. The tree is Dart objects, so the heap after a forced
      // collection is the direct reading; PSS is the process as Android bills it.
      final info = await developer.Service.getInfo();
      final ws = info.serverWebSocketUri;
      vm.VmService? service;
      if (ws != null) {
        // The service listens on the device's loopback, and which family it
        // took differs between builds.
        for (final host in ['::1', '127.0.0.1', 'localhost']) {
          try {
            service = await vmServiceConnectUri(
              ws.replace(host: host).toString(),
            );
            break;
          } on Object {
            continue;
          }
        }
      }
      final isolateId = developer.Service.getIsolateId(Isolate.current)!;
      // ignore: avoid_print
      print(
        'MEMORY heap source: ${service == null ? 'UNAVAILABLE' : 'vm service'}',
      );
      for (final screen in const ['/', '/inventory']) {
        router.go(screen);
        final heap = <bool, List<double>>{true: [], false: []};
        final pss = <bool, List<double>>{true: [], false: []};
        for (final on in [false, true, true, false]) {
          final handle = on
              ? SemanticsBinding.instance.ensureSemantics()
              : null;
          await pumpFor(tester, const Duration(seconds: 3));
          if (service != null) {
            heap[on]!.add(await heapMbAfterGc(service, isolateId));
          }
          pss[on]!.add(pssMb());
          handle?.dispose();
          await pumpFor(tester, const Duration(seconds: 2));
        }
        double mean(List<double> v) =>
            v.isEmpty ? double.nan : v.reduce((a, b) => a + b) / v.length;
        for (final on in [false, true]) {
          // ignore: avoid_print
          print(
            'RESULT memory $screen | semantics ${on ? 'ON ' : 'OFF'} | '
            'dart heap MB ${heap[on]!.map((e) => e.toStringAsFixed(2)).toList()} '
            'mean ${mean(heap[on]!).toStringAsFixed(2)} | '
            'PSS MB ${pss[on]!.map((e) => e.toStringAsFixed(1)).toList()} '
            'mean ${mean(pss[on]!).toStringAsFixed(1)}',
          );
        }
      }
      await service?.dispose();
    },
    semanticsEnabled: false,
    timeout: const Timeout(Duration(minutes: 8)),
  );
}
