import 'package:nocterm/nocterm.dart';
import 'package:nocterm_form_components/nocterm_form_components.dart';
import 'package:test/test.dart';

import 'test_fields.dart';

PaginatedForm layoutForm({
  PaginatedFormWidth width = PaginatedFormWidth.wide,
  PaginatedFormStructureTheme structureTheme =
      PaginatedFormStructureTheme.minimal,
  void Function(Map<String, Object?>)? onSubmit,
}) {
  return PaginatedForm(
    width: width,
    structureTheme: structureTheme,
    onSubmit: onSubmit ?? (_) {},
    pages: const [
      FormPage(
        title: 'Identity',
        children: [TestTextField(label: 'name')],
      ),
      FormPage(
        title: 'Contact',
        children: [TestTextField(label: 'email')],
      ),
    ],
  );
}

void main() {
  test('structural themes are the six layout-only options', () {
    expect(PaginatedFormStructureTheme.values.map((theme) => theme.name), [
      'cardShell',
      'minimal',
      'summaryAside',
      'stepperHeader',
      'modalFrame',
      'inverseBands',
    ]);
    expect(PaginatedFormWidth.values.map((width) => width.name), [
      'compact',
      'wide',
      'full',
    ]);
  });

  test(
    'width states use exactly 60, 80, and 100 percent of the screen',
    () async {
      final cases = [
        (PaginatedFormWidth.compact, 22),
        (PaginatedFormWidth.wide, 12),
        (PaginatedFormWidth.full, 2),
      ];

      for (final (width, expectedX) in cases) {
        await testNocterm(
          'paginated form ${width.name} width',
          size: const Size(100, 30),
          (tester) async {
            await tester.pumpComponent(layoutForm(width: width));
            final header = tester.terminalState
                .findText('Step 1/2: Identity')
                .first;
            expect(header.x, expectedX, reason: width.name);
          },
        );
      }
    },
  );

  test('every structural theme keeps pagination at the bottom and preserves paging', () async {
    for (final structureTheme in PaginatedFormStructureTheme.values) {
      await testNocterm(
        'paginated form ${structureTheme.name}',
        size: const Size(100, 30),
        (tester) async {
          await tester.pumpComponent(
            layoutForm(structureTheme: structureTheme),
          );

          final next = tester.terminalState.findText('Next >').first;
          expect(next.y, greaterThanOrEqualTo(25), reason: structureTheme.name);

          await tester.sendTab();
          await tester.sendEnter();
          expect(
            tester.terminalState.containsText('> email'),
            isTrue,
            reason: structureTheme.name,
          );
          expect(tester.terminalState.containsText('Submit'), isTrue);
        },
      );
    }
  });

  test('inverse bands take colors from the ambient theme instead of a coupled palette', () async {
    const primary = Color(0x123456);
    const onPrimary = Color(0xfedcba);
    final themeData = TuiThemeData.dark.copyWith(
      primary: primary,
      onPrimary: onPrimary,
    );

    await testNocterm(
      'structural theme color independence',
      size: const Size(100, 30),
      (tester) async {
        await tester.pumpComponent(
          TuiTheme(
            data: themeData,
            child: layoutForm(
              structureTheme: PaginatedFormStructureTheme.inverseBands,
            ),
          ),
        );

        final header = tester.terminalState
            .findText('Step 1/2: Identity')
            .first;
        final cell = tester.terminalState.getCellAt(header.x, header.y)!;
        expect(cell.style.color, onPrimary);
        expect(cell.style.backgroundColor, primary);
      },
    );
  });
}
