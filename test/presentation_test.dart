import 'package:nocterm/nocterm.dart';
import 'package:nocterm_form_components/nocterm_form_components.dart';
import 'package:test/test.dart';

import 'test_fields.dart';

void main() {
  test('section renders title description and children', () async {
    await testNocterm('section presentation', size: const Size(50, 12), (
      tester,
    ) async {
      await tester.pumpComponent(
        const FormSection(
          title: 'Contact details',
          description: 'How we can reach you.',
          children: [Text('Name editor')],
        ),
      );

      expect(tester.terminalState.containsText('Contact details'), isTrue);
      expect(
        tester.terminalState.containsText('How we can reach you.'),
        isTrue,
      );
      expect(tester.terminalState.containsText('Name editor'), isTrue);
    });
  });

  test(
    'field label uses a text required marker and help wraps narrowly',
    () async {
      await testNocterm('narrow field text', size: const Size(24, 10), (
        tester,
      ) async {
        await tester.pumpComponent(
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FieldLabel('A very long contact label', required: true),
              FieldHelpText('Use an address where we can reach you.'),
            ],
          ),
        );

        final labelStart = tester.terminalState.findText('A very long').single;
        final labelEnd = tester.terminalState.findText('label *').single;
        expect(labelEnd.y, greaterThan(labelStart.y));

        final helpStart = tester.terminalState
            .findText('Use an address')
            .single;
        final helpEnd = tester.terminalState.findText('reach you.').single;
        expect(helpEnd.y, greaterThan(helpStart.y));
      });
    },
  );

  test('note and section add no answers or tab stops inside a form', () async {
    await testNocterm('presentational traversal', size: const Size(60, 16), (
      tester,
    ) async {
      Map<String, Object?>? submitted;
      await tester.pumpComponent(
        SingleForm(
          onSubmit: (values) => submitted = values,
          children: const [
            FormNote('Answers are only used to reply to you.'),
            FormSection(
              title: 'Contact details',
              children: [TestTextField(label: 'name')],
            ),
          ],
        ),
      );

      expect(
        tester.terminalState.containsText(
          'Answers are only used to reply to you.',
        ),
        isTrue,
      );
      expect(tester.terminalState.containsText('> name'), isTrue);
      await tester.sendTab();
      await tester.sendEnter();

      expect(submitted, {'name': ''});
    });
  });

  test('form frame scrolls title body and actions together', () async {
    await testNocterm('scrolling form frame', size: const Size(42, 10), (
      tester,
    ) async {
      final scrollController = ScrollController();
      await tester.pumpComponent(
        FormFrame(
          title: 'Questionnaire',
          introduction: 'Tell us how to reach you.',
          scrollController: scrollController,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [for (var i = 1; i <= 8; i++) Text('Body line $i')],
          ),
          actions: const [Text('[ Submit ]')],
        ),
      );

      expect(tester.terminalState.containsText('Questionnaire'), isTrue);
      expect(
        tester.terminalState.containsText('Tell us how to reach you.'),
        isTrue,
      );
      expect(tester.terminalState.containsText('[ Submit ]'), isFalse);

      scrollController.scrollToEnd();
      await tester.pump();

      expect(tester.terminalState.containsText('[ Submit ]'), isTrue);
      expect(tester.terminalState.containsText('Body line 1'), isFalse);

      scrollController.dispose();
    });
  });
}
