import 'package:dr_hakeem/core/shared_widgets/thera_success.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(TheraFeedback.dismiss);

  testWidgets(
    'error feedback replaces success with an accessible dismissible error card',
    (tester) async {
      late BuildContext feedbackContext;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              feedbackContext = context;
              return const Scaffold();
            },
          ),
        ),
      );
      TheraFeedback.success(feedbackContext, message: 'saved');
      await tester.pumpAndSettle();
      TheraFeedback.error(feedbackContext, message: 'تعذّر الاتصال بالخادم');
      await tester.pumpAndSettle();
      expect(find.byType(TheraSuccessCard), findsNothing);
      expect(find.byKey(const ValueKey('thera_error_card')), findsOneWidget);
      expect(find.text('تعذّر الاتصال بالخادم'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('dismiss_error')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('thera_error_card')), findsNothing);
    },
  );

  testWidgets('new feedback replaces the existing card and can be dismissed', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    onPressed: () => TheraFeedback.success(
                      context,
                      message: 'first operation',
                    ),
                    child: const Text('first'),
                  ),
                  TextButton(
                    onPressed: () => TheraFeedback.success(
                      context,
                      message: 'second operation',
                    ),
                    child: const Text('second'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('first'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('second'));
    await tester.pumpAndSettle();
    expect(find.byType(TheraSuccessCard), findsOneWidget);
    expect(find.text('first operation'), findsNothing);
    expect(find.text('second operation'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('dismiss_success')));
    await tester.pumpAndSettle();
    expect(find.byType(TheraSuccessCard), findsNothing);
  });

  testWidgets(
    'feedback survives returning from a saved form and expires automatically',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (context) => Scaffold(
                        body: Center(
                          child: TextButton(
                            onPressed: () {
                              TheraFeedback.success(context, message: 'saved');
                              Navigator.pop(context);
                            },
                            child: const Text('save'),
                          ),
                        ),
                      ),
                    ),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('save'));
      await tester.pumpAndSettle();
      expect(find.text('open'), findsOneWidget);
      expect(find.text('saved'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.byType(TheraSuccessCard), findsNothing);
    },
  );
}
