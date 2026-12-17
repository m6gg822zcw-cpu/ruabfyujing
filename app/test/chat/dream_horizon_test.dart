import 'package:dsh_app/pets/pet_signals.dart';
import 'package:dsh_app/ui/chat/dream_horizon.dart';
import 'package:dsh_app/ui/shell/brand_mark.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final size in [const Size(390, 844), const Size(320, 640), const Size(640, 320)]) {
    testWidgets('greeting avatar gives way to the pet without moving the chat at $size', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      Future<void> render(bool pet) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [petTakesWhaleProvider.overrideWithValue(pet)],
            child: const MaterialApp(home: Scaffold(body: DreamHorizon())),
          ),
        );
        await tester.pumpAndSettle();
      }

      await render(false);
      final fox = find.byType(Image);
      expect(tester.widget<Image>(fox).image, const AssetImage('assets/pets/yunzhao/portrait.png'));
      expect(find.byType(BrandMark), findsNothing);
      final rect = tester.getRect(find.byType(DreamHorizon));
      expect(rect.width, size.width);
      expect(rect.height, lessThanOrEqualTo(size.height / 4));

      await render(true);
      expect(fox, findsNothing);
      expect(find.byType(BrandMark), findsOneWidget);
      expect(tester.getRect(find.byType(DreamHorizon)), rect);
    });
  }
}
