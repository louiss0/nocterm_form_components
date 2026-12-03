import 'dart:convert';
import 'dart:io';

import 'package:nocterm/nocterm.dart';
import 'package:nocterm_form_components/nocterm_form_components.dart';

Future<void> main(List<String> args) async {
  final structureName = args.isEmpty ? 'cardShell' : args[0];
  final widthName = args.length < 2 ? 'wide' : args[1];

  PaginatedFormStructureTheme? structureTheme;
  for (final value in PaginatedFormStructureTheme.values) {
    if (value.name == structureName) {
      structureTheme = value;
    }
  }

  PaginatedFormWidth? width;
  for (final value in PaginatedFormWidth.values) {
    if (value.name == widthName) {
      width = value;
    }
  }

  if (structureTheme == null || width == null) {
    stderr.writeln(
      'Usage: dart run example/paginated_structure_theme_example.dart '
      '[cardShell|minimal|summaryAside|stepperHeader|modalFrame|inverseBands] '
      '[compact|wide|full]',
    );
    exitCode = 64;
    return;
  }

  Map<String, Object?>? submission;
  await runApp(
    NoctermApp(
      title: 'Paginated structure theme example',
      child: PaginatedForm(
        width: width,
        structureTheme: structureTheme,
        onSubmit: (values) {
          submission = values;
          shutdownApp();
        },
        pages: [
          FormPage(
            title: 'Profile',
            children: [
              TextInput(
                label: 'full name',
                placeholder: 'Ada Lovelace',
                width: 42,
              ),
              SizedBox(height: 1),
              EmailInput(
                label: 'email',
                placeholder: 'ada@example.com',
                width: 42,
              ),
            ],
          ),
          FormPage(
            title: 'Preferences',
            children: [
              RadioList<String>(
                label: 'primary interest',
                initialValue: 'cli',
                options: [
                  ChoiceOption(value: 'cli', label: 'Command-line tools'),
                  ChoiceOption(value: 'ui', label: 'Terminal user interfaces'),
                  ChoiceOption(value: 'services', label: 'Backend services'),
                ],
              ),
              SizedBox(height: 1),
              YesNoField(label: 'subscribe to updates'),
            ],
          ),
          FormPage(
            title: 'Notes',
            children: [
              MultilineTextInput(
                label: 'anything else',
                placeholder: 'Notes, constraints, or questions',
                width: 48,
                maxLines: 3,
              ),
            ],
          ),
        ],
      ),
    ),
  );

  final values = submission;
  if (values != null) {
    stdout.writeln('Submitted values:');
    stdout.writeln(const JsonEncoder.withIndent('  ').convert(values));
  }
}
