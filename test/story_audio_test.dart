import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_wa_noor/audio/story_audio.dart';
import 'package:siyar_wa_noor/motion.dart';

void main() {
  test('narration URL scheme: single Releases base + file name from story id', () {
    expect(storyAudioFileName('ashab-alkahf'), 'ashab-alkahf.mp3');
    expect(
      storyAudioUrl('ashab-alkahf'),
      'https://github.com/ahmedking2005/SiyarWaNoor/releases/download/audio-v1/ashab-alkahf.mp3',
    );
    expect(storyAudioUrl('seerah-01'), startsWith(kStoryAudioBaseUrl));
  });

  testWidgets('StaggerItem animates a onceKey once, then renders the child bare', (tester) async {
    Widget item() => const MaterialApp(
          home: StaggerItem(index: 0, onceKey: 'test-once-key', child: Text('بطاقة')),
        );

    // First appearance: mid-entrance it is wrapped in an Opacity layer.
    await tester.pumpWidget(item());
    expect(find.byType(Opacity), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(Opacity), findsNothing);

    // Rebuild/recycle with the same key: no replay, child renders directly.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(item());
    expect(find.byType(Opacity), findsNothing);
    expect(find.text('بطاقة'), findsOneWidget);
  });
}
