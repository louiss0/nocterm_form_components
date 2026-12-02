import 'package:nocterm/nocterm.dart';
import 'package:test/test.dart';

import '../example/themed_component_gallery_prototype.dart';

KeyboardEvent ctrlKey(LogicalKey key) =>
    KeyboardEvent(logicalKey: key, modifiers: const ModifierKeys(ctrl: true));

Future<void> ctrlPageDown(NoctermTester tester) async {
  await tester.sendKeyEvent(ctrlKey(LogicalKey.pageDown));
  await tester.pump();
}

void main() {
  test('themed gallery renders and switches component-family pages', () async {
    await testNocterm('themed gallery shell', size: const Size(110, 38), (
      tester,
    ) async {
      await tester.pumpComponent(const ThemedComponentGalleryPrototype());

      expect(
        tester.terminalState.containsText('THEMED COMPONENT GALLERY'),
        isTrue,
      );
      expect(tester.terminalState.containsText('Page 1/5'), isTrue);
      expect(
        tester.terminalState.containsText('Text/contact/credentials'),
        isTrue,
      );
      expect(tester.terminalState.containsText('Single-line text'), isTrue);
      final titleBefore = tester.terminalState.findText('THEMED').first;
      final darkTitleColor = tester.terminalState
          .getCellAt(titleBefore.x, titleBefore.y)!
          .style
          .color;

      await ctrlPageDown(tester);

      expect(tester.terminalState.containsText('Page 2/5'), isTrue);
      expect(tester.terminalState.containsText('Choice/boolean'), isTrue);
      expect(tester.terminalState.containsText('Radio list'), isTrue);
      expect(tester.terminalState.containsText('Compact multi-select'), isTrue);
      expect(tester.terminalState.containsText('radio=null'), isTrue);

      await tester.sendKeyEvent(ctrlKey(LogicalKey.keyT));
      await tester.pump();
      expect(tester.terminalState.containsText('Theme: Light'), isTrue);
      final lightTitleColor = tester.terminalState
          .getCellAt(titleBefore.x, titleBefore.y)!
          .style
          .color;
      expect(lightTitleColor, isNot(darkTitleColor));
    });
  });

  test(
    'tab reaches real field focus and compact select opens inline',
    () async {
      await testNocterm('themed gallery focus', size: const Size(110, 38), (
        tester,
      ) async {
        await tester.pumpComponent(const ThemedComponentGalleryPrototype());

        for (var i = 0; i < 4; i++) {
          await tester.sendTab();
        }
        await tester.pump();
        expect(tester.terminalState.containsText('> Single-line text'), isTrue);

        await ctrlPageDown(tester);

        for (var i = 0; i < 5; i++) {
          await tester.sendTab();
        }
        await tester.pump();
        expect(
          tester.terminalState.containsText('> Compact single-select'),
          isTrue,
        );

        await tester.sendEnter();
        await tester.pump();
        expect(tester.terminalState.containsText('Email'), isTrue);
        expect(tester.terminalState.containsText('Phone'), isTrue);
      });
    },
  );

  test('focus presentations alter fill and border independently', () async {
    await testNocterm(
      'focus presentation comparison',
      size: const Size(110, 38),
      (tester) async {
        await tester.pumpComponent(const ThemedComponentGalleryPrototype());
        for (var i = 0; i < 4; i++) {
          await tester.sendTab();
        }
        await tester.pump();

        final dark = TuiThemeData.dark;
        final match = tester.terminalState.findText('Ada Lovelace').first;
        final content = tester.terminalState.getCellAt(match.x, match.y)!;
        final border = tester.terminalState.getCellAt(match.x - 2, match.y)!;
        expect(content.style.backgroundColor, dark.selectionColor);
        expect(border.char, '┃');

        await tester.sendKeyEvent(ctrlKey(LogicalKey.keyF));
        await tester.pump();
        final borderOnlyContent = tester.terminalState.getCellAt(
          match.x,
          match.y,
        )!;
        final borderOnlyBorder = tester.terminalState.getCellAt(
          match.x - 2,
          match.y,
        )!;
        expect(borderOnlyContent.style.backgroundColor, dark.surface);
        expect(borderOnlyBorder.char, '┃');

        await tester.sendKeyEvent(ctrlKey(LogicalKey.keyF));
        await tester.pump();
        final filledContent = tester.terminalState.getCellAt(match.x, match.y)!;
        final filledBorder = tester.terminalState.getCellAt(
          match.x - 2,
          match.y,
        )!;
        expect(filledContent.style.backgroundColor, dark.selectionColor);
        expect(filledBorder.char, '│');
      },
    );
  });

  test('all remaining component families render', () async {
    await testNocterm(
      'themed gallery all families',
      size: const Size(110, 38),
      (tester) async {
        await tester.pumpComponent(const ThemedComponentGalleryPrototype());

        for (var i = 0; i < 2; i++) {
          await ctrlPageDown(tester);
        }
        expect(tester.terminalState.containsText('Integer range'), isTrue);
        expect(tester.terminalState.containsText('ISO week'), isTrue);
        expect(tester.terminalState.containsText('Local date-time'), isTrue);

        await ctrlPageDown(tester);
        expect(tester.terminalState.containsText('Page 4/5'), isTrue);
        expect(tester.terminalState.containsText('Keyboard picker'), isTrue);
        expect(
          tester.terminalState.containsText('Labeled swatch grid'),
          isTrue,
        );
        expect(tester.terminalState.containsText('rebecca'), isTrue);

        await ctrlPageDown(tester);
        expect(tester.terminalState.containsText('Page 5/5'), isTrue);
        expect(tester.terminalState.containsText('Read-only field'), isTrue);
        expect(tester.terminalState.containsText('Disabled field'), isTrue);
      },
    );
  });

  test('labeled swatch grid navigates and inserts canonical hex', () async {
    await testNocterm('swatch grid interaction', size: const Size(110, 38), (
      tester,
    ) async {
      await tester.pumpComponent(const ThemedComponentGalleryPrototype());
      for (var i = 0; i < 3; i++) {
        await ctrlPageDown(tester);
      }
      for (var i = 0; i < 7; i++) {
        await tester.sendTab();
      }
      await tester.pump();
      expect(
        tester.terminalState.containsText('> Labeled swatch grid'),
        isTrue,
      );

      await tester.sendArrowLeft();
      await tester.sendEnter();
      await tester.pump();
      expect(
        tester.terminalState.containsText('Inserted #000000 from black'),
        isTrue,
      );
    });
  });

  test('reset confirmation traps focus and escape cancels safely', () async {
    await testNocterm('reset confirmation', size: const Size(110, 38), (
      tester,
    ) async {
      await tester.pumpComponent(const ThemedComponentGalleryPrototype());
      for (var i = 0; i < 4; i++) {
        await ctrlPageDown(tester);
      }
      for (var i = 0; i < 6; i++) {
        await tester.sendTab();
      }
      await tester.pump();
      expect(tester.terminalState.containsText('> Reset'), isTrue);

      await tester.sendEnter();
      await tester.pump();
      expect(tester.terminalState.containsText('Confirm reset'), isTrue);
      expect(tester.terminalState.containsText('> Keep editing'), isTrue);

      await tester.sendTab();
      await tester.pump();
      expect(tester.terminalState.containsText('> Confirm reset'), isTrue);

      await tester.sendEscape();
      await tester.pump();
      expect(tester.terminalState.containsText('Reset canceled.'), isTrue);
    });
  });

  test('narrow terminals keep a scrollable single-column layout', () async {
    await testNocterm('narrow gallery layout', size: const Size(80, 24), (
      tester,
    ) async {
      await tester.pumpComponent(const ThemedComponentGalleryPrototype());
      expect(tester.terminalState.containsText('Core text'), isTrue);
      expect(tester.terminalState.containsText('Password'), isFalse);

      await tester.sendKey(LogicalKey.pageDown);
      await tester.pump();
      await tester.sendKey(LogicalKey.pageDown);
      await tester.pump();

      expect(tester.terminalState.containsText('Password'), isTrue);
    });
  });

  test('color text parses HSL and reports channel values', () async {
    await testNocterm('hsl color parsing', size: const Size(110, 38), (
      tester,
    ) async {
      await tester.pumpComponent(const ThemedComponentGalleryPrototype());
      for (var i = 0; i < 3; i++) {
        await ctrlPageDown(tester);
      }
      for (var i = 0; i < 6; i++) {
        await tester.sendTab();
      }
      for (var i = 0; i < 7; i++) {
        await tester.sendBackspace();
      }
      await tester.enterText('hsl(300, 100%, 50%)');
      await tester.pump();

      expect(tester.terminalState.containsText('rgb=255,0,255'), isTrue);
      expect(tester.terminalState.containsText('alpha=255'), isTrue);
    });
  });
}
