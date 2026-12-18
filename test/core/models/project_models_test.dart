import 'package:bambuddy_mobile/core/models/library_file.dart';
import 'package:bambuddy_mobile/core/models/project.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ProjectListResponse', () {
    test('fromJson parses summary and counts with tolerant numbers', () {
      final json = {
        'id': 1,
        'name': 'Chess Set',
        'description': '3D printed chess set',
        'color': '#FF8800',
        'status': 'active',
        'target_count': '32',
        'target_sets': 1,
        'budget': '45.50',
        'archive_count': 10,
        'total_items': '12',
        'completed_count': 8,
        'failed_count': 1,
        'queue_count': 3,
        'progress_percent': '75.5',
      };

      final proj = ProjectListResponse.fromJson(json);

      expect(proj.id, 1);
      expect(proj.name, 'Chess Set');
      expect(proj.description, '3D printed chess set');
      expect(proj.color, '#FF8800');
      expect(proj.status, 'active');
      expect(proj.targetCount, 32);
      expect(proj.targetSets, 1);
      expect(proj.budget, 45.50);
      expect(proj.archiveCount, 10);
      expect(proj.totalItems, 12);
      expect(proj.completedCount, 8);
      expect(proj.failedCount, 1);
      expect(proj.queueCount, 3);
      expect(proj.progressPercent, 75.5);
    });
  });

  group('ProjectStats', () {
    test('fromJson parses stats with defaults and tolerant conversion', () {
      final json = {
        'total_archives': '5',
        'total_items': 8,
        'completed_prints': 6,
        'failed_prints': 1,
        'queued_prints': 1,
        'total_print_time_hours': '14.5',
        'total_filament_grams': 350.0,
        'progress_percent': 75.0,
        'estimated_cost': '24.99',
      };

      final stats = ProjectStats.fromJson(json);

      expect(stats.totalArchives, 5);
      expect(stats.totalItems, 8);
      expect(stats.completedPrints, 6);
      expect(stats.failedPrints, 1);
      expect(stats.queuedPrints, 1);
      expect(stats.totalPrintTimeHours, 14.5);
      expect(stats.totalFilamentGrams, 350.0);
      expect(stats.progressPercent, 75.0);
      expect(stats.estimatedCost, 24.99);
    });
  });

  // The web's `projectFileProgress.test.ts` rules (server #3745).
  group('a project file by its counts', () {
    ProjectFileProgress counts({
      int done = 0,
      int queued = 0,
      int printing = 0,
      int failed = 0,
      int rejected = 0,
    }) => ProjectFileProgress(
      fileId: 1,
      completedCount: done,
      queuedCount: queued,
      printingCount: printing,
      failedCount: failed,
      rejectedCount: rejected,
    );

    test('an older server sends the finished count alone', () {
      final row = ProjectFileProgress.fromJson({
        'file_id': 4,
        'completed_count': 2,
      });
      expect(row.completedCount, 2);
      expect(row.plannedCount, 2);
      expect(row.unsuccessfulCount, 0);
    });

    test('its status is what is happening to it now', () {
      ProjectFileStatus at(ProjectFileProgress c, [int? target = 3]) =>
          projectFileStatus(c, target);
      expect(at(counts(done: 3, printing: 1)), ProjectFileStatus.done);
      expect(at(counts(printing: 1, queued: 2)), ProjectFileStatus.printing);
      expect(at(counts(done: 1, queued: 2)), ProjectFileStatus.queued);
      expect(at(counts(done: 1)), ProjectFileStatus.inProgress);
      expect(at(counts(failed: 2)), ProjectFileStatus.none);
      expect(at(counts(done: 1), null), ProjectFileStatus.done);
      expect(at(counts(done: 1), 0), ProjectFileStatus.done);
    });

    test('each filter keeps what the web keeps', () {
      List<ProjectFileFilter> under(ProjectFileProgress c, [int? target = 3]) =>
          [
            for (final f in ProjectFileFilter.values)
              if (f.matches(c, target)) f,
          ];
      const all = ProjectFileFilter.all;
      expect(under(counts()), [
        all,
        ProjectFileFilter.notStarted,
        ProjectFileFilter.remaining,
      ]);
      expect(under(counts(rejected: 1)), [
        all,
        ProjectFileFilter.failed,
        ProjectFileFilter.remaining,
      ]);
      expect(under(counts(done: 1, queued: 1, printing: 1)), [
        all,
        ProjectFileFilter.queued,
        ProjectFileFilter.printing,
      ]);
      expect(under(counts(done: 3)), [all, ProjectFileFilter.done]);
      // Without a target nothing is short of it, and any print is done.
      expect(under(counts(done: 1), null), [all, ProjectFileFilter.done]);
    });

    test('planned sets count what is on its way', () {
      final rows = [
        const ProjectFileProgress(fileId: 1, completedCount: 2),
        const ProjectFileProgress(fileId: 2, queuedCount: 1, printingCount: 1),
      ];
      expect(completeSetsFor([1, 2], rows), 0);
      expect(plannedSetsFor([1, 2], rows), 2);
      expect(plannedSetsFor([1, 2, 3], rows), 0);
      expect(plannedSetsFor(const [], rows), 0);
    });
  });

  group('projectSets', () {
    LibraryFile file(int id, String name, [String type = '3mf']) => LibraryFile(
      id: id,
      filename: name,
      fileType: type,
      fileSize: 1,
      printCount: 0,
    );
    const rows = [
      ProjectFileProgress(fileId: 1, completedCount: 5, queuedCount: 1),
    ];

    test('counts the printable files only, and stops at the target', () {
      final files = [
        file(1, 'part.gcode.3mf'),
        // Never sliced: it can have no print, and must not hold the sets at 0.
        file(2, 'part.stl', 'stl'),
      ];
      expect(projectSets(files, rows, 3), (complete: 3, planned: 3));
      expect(projectSets(files, rows, 9), (complete: 5, planned: 6));
    });

    test('a sliced file is known by its type as well as its name', () {
      expect(projectSets([file(1, 'plate', 'gcode.3mf')], rows, 9), isNotNull);
    });

    test('is nothing where no file can be printed', () {
      expect(projectSets([file(2, 'part.stl', 'stl')], rows, 3), isNull);
      expect(projectSets(const [], rows, 3), isNull);
      expect(projectSets([file(1, 'part.gcode.3mf')], rows, 0), isNull);
    });
  });

  group('completeSetsFor', () {
    test('returns 0 when fileIds is empty', () {
      final sets = completeSetsFor([], [
        const ProjectFileProgress(fileId: 1, completedCount: 5),
      ]);
      expect(sets, 0);
    });

    test('returns the smallest completed count across all required files', () {
      final progress = [
        const ProjectFileProgress(fileId: 1, completedCount: 10),
        const ProjectFileProgress(fileId: 2, completedCount: 3),
        const ProjectFileProgress(fileId: 3, completedCount: 7),
      ];

      final sets = completeSetsFor([1, 2, 3], progress);
      expect(sets, 3);
    });

    test('returns 0 if any required file has not been completed yet', () {
      final progress = [
        const ProjectFileProgress(fileId: 1, completedCount: 10),
        const ProjectFileProgress(fileId: 2, completedCount: 5),
        // file 3 is missing from progress entirely
      ];

      final sets = completeSetsFor([1, 2, 3], progress);
      expect(sets, 0);
    });

    test('returns 0 if any required file has completedCount of 0', () {
      final progress = [
        const ProjectFileProgress(fileId: 1, completedCount: 10),
        const ProjectFileProgress(fileId: 2, completedCount: 0),
      ];

      final sets = completeSetsFor([1, 2], progress);
      expect(sets, 0);
    });
  });
}
