import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyloop/shared/widgets/progress_ring.dart';
import 'package:studyloop/shared/widgets/streak_heatmap.dart';

void main() {
  testWidgets('progress ring shows its centre child', (tester) async {
    await tester.pumpWidget(const Directionality(
      textDirection: TextDirection.ltr,
      child: ProgressRing(
        progress: 0.5,
        color: Color(0xFF3F51B5),
        trackColor: Color(0xFFE0E0E0),
        child: Text('5 due'),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('5 due'), findsOneWidget);
  });

  testWidgets('heatmap draws 7 squares for each week', (tester) async {
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: SizedBox(
          width: 300,
          child: StreakHeatmap(
            counts: {DateTime(2026, 12, 3): 4},
            color: const Color(0xFF3F51B5),
            emptyColor: const Color(0xFFE0E0E0),
            weeks: 12,
            now: DateTime(2026, 12, 3),
          ),
        ),
      ),
    ));

    expect(find.byType(DecoratedBox), findsNWidgets(7 * 12));
  });
}
