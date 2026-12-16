import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seito_licence_app/shared/logging/app_bloc_observer.dart';
import 'package:seito_licence_app/shared/logging/app_logger.dart';

class _FakeLogger implements AppLogger {
  final errors = <String>[];
  final fields = <Map<String, Object?>>[];

  @override
  void info(String event, [Map<String, Object?> fields = const {}]) {}

  @override
  void warn(String event, [Map<String, Object?> fields = const {}]) {}

  @override
  void error(
    String event, [
    Map<String, Object?> fields = const {},
    Object? error,
    StackTrace? stackTrace,
  ]) {
    errors.add(event);
    this.fields.add(fields);
  }
}

class _ThrowingBloc extends Bloc<int, int> {
  _ThrowingBloc() : super(0) {
    on<int>((event, emit) => throw StateError('boom'));
  }
}

void main() {
  test('Bloc handler 未捕获异常被 observer 记录，不会静默', () async {
    final logger = _FakeLogger();
    final previous = Bloc.observer;
    Bloc.observer = AppBlocObserver(logger: logger);

    final zoneErrors = <Object>[];
    // Bloc 在 onError 之后仍会把异常抛回 Zone；observer 的价值是「结构化记录」
    await runZonedGuarded(() async {
      final bloc = _ThrowingBloc();
      bloc.add(1);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      await bloc.close();
    }, (error, stackTrace) => zoneErrors.add(error));

    expect(logger.errors, contains('bloc.unhandled_error'));
    expect(logger.fields.first['bloc'], '_ThrowingBloc');
    expect(zoneErrors, isNotEmpty);

    Bloc.observer = previous;
  });
}
