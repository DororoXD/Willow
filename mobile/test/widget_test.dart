// Kept here so `flutter create .` does not generate the default counter-app test.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:willow/features/garden/willow_tree_painter.dart';

void main() {
  for (var stage = 0; stage <= 5; stage++) {
    testWidgets('Willow tree paints at stage $stage', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox(
            width: 300,
            height: 300,
            child: CustomPaint(
              size: Size.infinite,
              painter: WillowTreePainter(stage: stage, leafHealth: stage.isEven ? 1 : 0.4, waterFill: 0.5),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
