import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_hub/core/errors/api_exception.dart';
import 'package:job_hub/core/widgets/data_load_error.dart';

void main() {
  testWidgets('offline guidance remains usable at large text size',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 400);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var retries = 0;
    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(
          size: Size(360, 400),
          textScaler: TextScaler.linear(2),
        ),
        child: Scaffold(
          body: DataLoadError(
            error: const ApiException(
                type: ApiErrorType.network, message: 'offline'),
            onRetry: () => retries++,
          ),
        ),
      ),
    ));
    expect(find.text('Unable to connect. Check your connection and try again.'),
        findsOneWidget);
    await tester.ensureVisible(find.text('Try again'));
    await tester.tap(find.text('Try again'));
    expect(retries, 1);
    expect(tester.takeException(), isNull);
  });
}
