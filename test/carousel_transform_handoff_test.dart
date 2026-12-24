import 'package:flutter_test/flutter_test.dart';
import 'package:m3_carousel/m3_carousel.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/carousel_test_helpers.dart';

void main() {
  testWidgets(
    'carousel track is hidden while show all is open',
    _carouselTrackHiddenWhileShowAllOpen,
  );
  testWidgets(
    'carousel item is hidden while open and its content cross-fades',
    _carouselItemContentCrossFades,
  );
  testWidgets(
    'show all row is hidden while open and its content cross-fades',
    _showAllRowContentCrossFades,
  );
  testWidgets(
    'closing partway through opening returns to the item',
    _closeWhileOpening,
  );
}

/// Whether an [Opacity] of 0 sits above [finder] (origin hidden).
bool _hidden(Finder finder) => find
    .ancestor(
      of: finder,
      matching: find.byWidgetPredicate((w) => w is Opacity && w.opacity == 0),
    )
    .evaluate()
    .isNotEmpty;

Future<void> _carouselTrackHiddenWhileShowAllOpen(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 400,
          height: 320,
          child: M3Carousel(
            header: const Text('Trips'),
            children: carouselItems(4),
          ),
        ),
      ),
    ),
  );
  await tester.pump();

  await tester.tap(find.byType(IconButton));
  await tester.pump();
  expect(find.byType(RawImage), findsOneWidget);
  await tester.pumpAndSettle();
  expect(find.byType(M3CarouselShowAll), findsOneWidget);
  expect(_hidden(find.byType(M3CarouselWrapper)), isTrue);

  M3CarouselContainerTransformScope.closeOf(
    tester.element(find.byType(M3CarouselShowAll)),
  );
  await tester.pumpAndSettle();
  expect(find.byType(M3CarouselShowAll), findsNothing);
  expect(_hidden(find.byType(M3CarouselWrapper)), isFalse);
}

Future<void> _carouselItemContentCrossFades(WidgetTester tester) async {
  await tester.pumpWidget(
    const MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 400,
          height: 200,
          child: M3Carousel(
            type: M3CarouselType.uncontained,
            uncontainedItemExtent: 160,
            children: <M3CarouselItem>[
              M3CarouselItem(
                onTap: enableCarouselItem,
                transform: Text('Item dest'),
                image: SizedBox.expand(child: Text('item0')),
              ),
              M3CarouselItem(onTap: enableCarouselItem, image: Text('item1')),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pump();

  // The transform opens on tap; catch its first frame.
  await tester.tap(find.byType(InkWell).first);
  var sawSnapshot = false;
  for (var i = 0; i < 100 && !sawSnapshot; i++) {
    await tester.pump(const Duration(milliseconds: 16));
    sawSnapshot = find.byType(RawImage).evaluate().isNotEmpty;
  }
  expect(sawSnapshot, isTrue);
  expect(_hidden(find.text('item0')), isTrue);

  await tester.pumpAndSettle();
  expect(find.text('Item dest'), findsOneWidget);
  M3CarouselContainerTransformScope.closeOf(
    tester.element(find.text('Item dest')),
  );
  await tester.pumpAndSettle();
  expect(find.text('Item dest'), findsNothing);
  expect(_hidden(find.text('item0')), isFalse);
}

Future<void> _showAllRowContentCrossFades(WidgetTester tester) async {
  await tester.pumpWidget(
    const MaterialApp(
      home: M3CarouselShowAll(
        children: <M3CarouselItem>[
          M3CarouselItem(
            semanticLabel: 'Row',
            transform: Text('Row dest'),
            image: SizedBox.expand(),
          ),
        ],
      ),
    ),
  );
  await tester.pump();

  await tester.tap(find.text('Row'));
  await tester.pump();
  await tester.pump();
  expect(find.byType(RawImage), findsOneWidget);
  expect(_hidden(find.text('Row')), isTrue);

  await tester.pumpAndSettle();
  M3CarouselContainerTransformScope.closeOf(
    tester.element(find.text('Row dest')),
  );
  await tester.pumpAndSettle();
  expect(find.text('Row dest'), findsNothing);
  expect(_hidden(find.text('Row')), isFalse);
}

Future<void> _closeWhileOpening(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 400,
          height: 320,
          child: M3Carousel(
            header: const Text('Trips'),
            children: carouselItems(4),
          ),
        ),
      ),
    ),
  );
  await tester.pump();

  await tester.tap(find.byType(IconButton));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 60));
  expect(find.byType(RawImage), findsOneWidget);
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();

  expect(find.byType(M3CarouselShowAll), findsNothing);
  expect(_hidden(find.byType(M3CarouselWrapper)), isFalse);
}
