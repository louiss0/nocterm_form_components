import 'dart:convert';
import 'dart:io';

import 'package:nocterm/nocterm.dart';
import 'package:nocterm_form_components/nocterm_form_components.dart';

/// Runs the same developer-onboarding questionnaire as either a single form
/// or a paginated form.
///
/// ```sh
/// dart run example/questionnaire_example.dart single
/// dart run example/questionnaire_example.dart paginated
/// ```
Future<void> main(List<String> args) async {
  final mode = args.isEmpty ? 'single' : args.first;
  if (mode != 'single' && mode != 'paginated') {
    stderr.writeln(
      'Usage: dart run example/questionnaire_example.dart [single|paginated]',
    );
    exitCode = 64;
    return;
  }

  Map<String, Object?>? submission;
  await runApp(
    NoctermApp(
      title:
          'Developer questionnaire '
          '(${mode == 'single' ? 'single' : 'paginated'})',
      child: buildQuestionnaireForm(
        mode: mode,
        onSubmit: (values) {
          submission = values;
          shutdownApp();
        },
      ),
    ),
  );

  final values = submission;
  if (values != null) {
    stdout.writeln('Submitted questionnaire values:');
    stdout.writeln(const JsonEncoder.withIndent('  ').convert(values));
  }
}

/// Builds the questionnaire in one of the two canonical form presentations.
///
/// The same section builders are used in both modes so the single and
/// paginated demonstrations ask exactly the same questions with exactly the
/// same labels.
Component buildQuestionnaireForm({
  required String mode,
  required void Function(Map<String, Object?> values) onSubmit,
}) {
  if (mode == 'paginated') {
    return PaginatedForm(
      onSubmit: onSubmit,
      pages: [
        FormPage(title: 'Profile', children: [profileSection()]),
        FormPage(title: 'Preferences', children: [preferencesSection()]),
        FormPage(title: 'Follow-up', children: [followUpSection()]),
      ],
    );
  }

  return FormFrame(
    title: 'Developer onboarding questionnaire',
    introduction:
        'All answers are emitted as one label-keyed map. '
        'The example application owns validation.',
    body: SingleForm(
      onSubmit: onSubmit,
      children: [profileSection(), preferencesSection(), followUpSection()],
    ),
  );
}

Component profileSection() {
  return FormSection(
    title: 'Profile',
    description: 'Tell the team who you are and how to reach you.',
    children: const [
      TextInput(label: 'full name', placeholder: 'Ada Lovelace', width: 42),
      EmailInput(label: 'email', placeholder: 'ada@example.com', width: 42),
    ],
  );
}

Component preferencesSection() {
  return FormSection(
    title: 'Preferences',
    description: 'Choose the work you would like to start with.',
    children: [
      RadioList<String>(
        label: 'primary interest',
        initialValue: 'cli',
        options: const [
          ChoiceOption(value: 'cli', label: 'Command-line tools'),
          ChoiceOption(value: 'ui', label: 'Terminal user interfaces'),
          ChoiceOption(value: 'services', label: 'Backend services'),
        ],
      ),
      CheckboxGroup<String>(
        label: 'languages',
        initialValues: const ['dart'],
        maxSelections: 3,
        options: const [
          ChoiceOption(value: 'dart', label: 'Dart'),
          ChoiceOption(value: 'rust', label: 'Rust'),
          ChoiceOption(value: 'go', label: 'Go'),
          ChoiceOption(value: 'python', label: 'Python'),
        ],
      ),
    ],
  );
}

Component followUpSection() {
  return FormSection(
    title: 'Follow-up',
    description: 'These answers are optional as far as the form is concerned.',
    children: const [
      YesNoField(label: 'subscribe to updates'),
      MultilineTextInput(
        label: 'anything else',
        placeholder: 'Notes, constraints, or questions',
        width: 48,
        maxLines: 3,
      ),
    ],
  );
}
