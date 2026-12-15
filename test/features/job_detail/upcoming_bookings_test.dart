import 'package:seito_licence_app/features/job_detail/domain/usecases/upcoming_bookings.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job_category.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job_status.dart';
import 'package:test/test.dart';

Job _job(
  String id, {
  DateTime? expectedArriveAt,
  JobStatus status = JobStatus.pending,
}) =>
    Job(
      jobId: id,
      jobNo: 'job-$id',
      shopName: 'shop-$id',
      problem: 'p',
      createdAt: DateTime(2026, 12, 14, 9),
      expectedArriveAt: expectedArriveAt,
      assigneeName: 'tester',
      category: expectedArriveAt == null
          ? JobCategory.normal
          : JobCategory.bookedToday,
      distanceMeters: null,
      myStatus: status,
    );

void main() {
  final now = DateTime(2026, 12, 14, 15, 0);

  group('findUpcomingBookings', () {
    test('returns bookings starting within the window, sorted by time', () {
      final jobs = [
        _job('in59', expectedArriveAt: now.add(const Duration(minutes: 59))),
        _job('in5', expectedArriveAt: now.add(const Duration(minutes: 5))),
        _job('in61', expectedArriveAt: now.add(const Duration(minutes: 61))),
      ];
      final result = findUpcomingBookings(jobs,
          excludingJobId: 'self', now: now);
      expect(result.map((j) => j.jobId), ['in5', 'in59']);
    });

    test('includes the exact 60-minute boundary and now itself', () {
      final jobs = [
        _job('now', expectedArriveAt: now),
        _job('edge', expectedArriveAt: now.add(const Duration(hours: 1))),
        _job('past', expectedArriveAt: now.subtract(const Duration(minutes: 1))),
      ];
      final result =
          findUpcomingBookings(jobs, excludingJobId: 'x', now: now);
      expect(result.map((j) => j.jobId), ['now', 'edge']);
    });

    test('excludes self, non-booked, completed and removed jobs', () {
      final jobs = [
        _job('self', expectedArriveAt: now.add(const Duration(minutes: 10))),
        _job('plain'),
        _job('done',
            expectedArriveAt: now.add(const Duration(minutes: 10)),
            status: JobStatus.completed),
        _job('removed',
            expectedArriveAt: now.add(const Duration(minutes: 10)),
            status: JobStatus.removedByServer),
      ];
      final result =
          findUpcomingBookings(jobs, excludingJobId: 'self', now: now);
      expect(result, isEmpty);
    });

    test('custom window narrows the range', () {
      final jobs = [
        _job('in25', expectedArriveAt: now.add(const Duration(minutes: 25))),
      ];
      final result = findUpcomingBookings(jobs,
          excludingJobId: 'x', now: now, window: const Duration(minutes: 20));
      expect(result, isEmpty);
    });
  });
}
