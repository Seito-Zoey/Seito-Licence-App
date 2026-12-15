import 'package:seito_licence_app/features/today_jobs/domain/entities/job_status.dart';
import 'package:seito_licence_app/features/today_jobs/domain/state_machine/job_action.dart';
import 'package:seito_licence_app/features/today_jobs/domain/state_machine/job_state_machine.dart';
import 'package:test/test.dart';

/// 迁移表穷举：表内每条边都可达，表外所有组合一律非法。
void main() {
  group('JobStateMachine 合法迁移', () {
    final expected = {
      JobStatus.pending: {
        JobAction.depart: JobStatus.enRoute,
        JobAction.arrive: JobStatus.onSite,
        JobAction.serverRemove: JobStatus.removedByServer,
      },
      JobStatus.enRoute: {
        JobAction.cancelDepart: JobStatus.pending,
        JobAction.arrive: JobStatus.onSite,
        JobAction.serverRemove: JobStatus.removedByServer,
      },
      JobStatus.onSite: {
        JobAction.cancelArrive: JobStatus.enRoute,
        JobAction.startRepair: JobStatus.repairing,
        JobAction.serverRemove: JobStatus.removedByServer,
      },
      JobStatus.repairing: {
        JobAction.sign: JobStatus.awaitingSign,
        JobAction.serverRemove: JobStatus.removedByServer,
      },
      JobStatus.awaitingSign: {
        JobAction.submit: JobStatus.completed,
        JobAction.backToRepair: JobStatus.repairing,
        JobAction.serverRemove: JobStatus.removedByServer,
      },
      JobStatus.completed: <JobAction, JobStatus>{},
      JobStatus.removedByServer: <JobAction, JobStatus>{},
    };

    for (final status in JobStatus.values) {
      for (final action in JobAction.values) {
        final want = expected[status]?[action];
        if (want == null) {
          test('$status -x- $action 非法', () {
            expect(JobStateMachine.can(status, action), isFalse);
            expect(
              () => JobStateMachine.next(status, action),
              throwsA(isA<IllegalJobTransition>()),
            );
          });
        } else {
          test('$status -$action→ $want', () {
            expect(JobStateMachine.can(status, action), isTrue);
            expect(JobStateMachine.next(status, action), want);
          });
        }
      }
    }
  });
}
