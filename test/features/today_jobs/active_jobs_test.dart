import 'package:seito_licence_app/features/today_jobs/domain/entities/job.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job_category.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job_status.dart';
import 'package:seito_licence_app/features/today_jobs/domain/usecases/active_jobs.dart';
import 'package:test/test.dart';

Job _job(String id, {JobStatus status = JobStatus.pending}) => Job(
      jobId: id,
      jobNo: 'job-$id',
      shopName: 'shop-$id',
      problem: 'p',
      createdAt: DateTime(2026, 12, 14, 9),
      expectedArriveAt: null,
      assigneeName: 'tester',
      category: JobCategory.normal,
      distanceMeters: null,
      myStatus: status,
    );

void main() {
  group('findActiveJobs', () {
    test('enRoute / onSite / repairing / awaitingSign 都算进行中', () {
      final jobs = [
        _job('a', status: JobStatus.enRoute),
        _job('b', status: JobStatus.onSite),
        _job('c', status: JobStatus.repairing),
        _job('d', status: JobStatus.awaitingSign),
      ];
      final result = findActiveJobs(jobs, excludingJobId: 'x');
      expect(result.map((j) => j.jobId), ['a', 'b', 'c', 'd']);
    });

    test('pending / completed / removedByServer 不算占用', () {
      final jobs = [
        _job('a'),
        _job('b', status: JobStatus.completed),
        _job('c', status: JobStatus.removedByServer),
      ];
      expect(findActiveJobs(jobs, excludingJobId: 'x'), isEmpty);
    });

    test('排除自身（自己的 enRoute 不算冲突）', () {
      final jobs = [_job('self', status: JobStatus.enRoute)];
      expect(findActiveJobs(jobs, excludingJobId: 'self'), isEmpty);
    });
  });
}
