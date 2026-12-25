import 'package:ani_albumu/widgets/album_page_card.dart';
import 'package:ani_albumu/widgets/page_turn.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late PageTurnController turner;
  late int opening;

  Future<void> pumpBook(
    WidgetTester tester, {
    int pages = 4,
    bool spread = false,
  }) async {
    turner = PageTurnController();
    opening = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => PageTurnView(
            controller: turner,
            pageCount: pages,
            isSpread: spread,
            opening: opening,
            onOpeningChanged: (next) => setState(() => opening = next),
            pageId: (i) => 'sayfa$i',
            pageBuilder: (_, i) => ColoredBox(
              color: Colors.white,
              child: Center(child: Text('sayfa $i')),
            ),
            paperColor: Colors.white,
            padding: const EdgeInsets.all(20),
            frame: const SizedBox(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('sağa dokununca ileri, sola dokununca geri gider', (t) async {
    await pumpBook(t);
    await t.tapAt(const Offset(700, 300));
    await t.pumpAndSettle();
    expect(opening, 1);
    await t.tapAt(const Offset(100, 300));
    await t.pumpAndSettle();
    expect(opening, 0);
    await t.tapAt(const Offset(100, 300));
    await t.pumpAndSettle();
    expect(opening, 0, reason: 'ilk sayfadan geri gidilmez');
  });

  testWidgets('hızlı dokunuşların hiçbiri kaybolmaz', (t) async {
    await pumpBook(t);
    for (var i = 0; i < 3; i++) {
      await t.tapAt(const Offset(700, 300));
      await t.pump(const Duration(milliseconds: 90));
    }
    await t.pumpAndSettle();
    expect(opening, 3);
  });

  testWidgets('yarım bırakılan sürükleme sayfayı geri bırakır', (t) async {
    await pumpBook(t);
    await t.timedDragFrom(
      const Offset(600, 300),
      const Offset(-120, 0),
      const Duration(seconds: 2),
    );
    await t.pumpAndSettle();
    expect(opening, 0);
    await t.timedDragFrom(
      const Offset(700, 300),
      const Offset(-450, 0),
      const Duration(seconds: 2),
    );
    await t.pumpAndSettle();
    expect(opening, 1);
  });

  testWidgets('çift sayfada tek sayılı son açılıma gidilir', (t) async {
    await pumpBook(t, pages: 5, spread: true);
    turner.goTo(2);
    await t.pumpAndSettle();
    expect(opening, 2);
    expect(find.text('sayfa 4'), findsOneWidget);
  });

  test('not altı satırı geçmez, uzun yapıştırma kırpılır', () {
    const limiter = VisualLineLimiter(
      maxLines: 6,
      style: TextStyle(fontSize: 14),
      maxWidth: 200,
    );
    TextEditingValue value(String text) => TextEditingValue(text: text);
    final pasted = limiter.formatEditUpdate(value(''), value('kelime ' * 100));
    expect(pasted.text, isNotEmpty);
    expect(pasted.text.length, lessThan(700));
    final lines = limiter.formatEditUpdate(
      value('1\n2\n3\n4\n5\n6'),
      value('1\n2\n3\n4\n5\n6\n'),
    );
    expect(lines.text, '1\n2\n3\n4\n5\n6');
  });
}
