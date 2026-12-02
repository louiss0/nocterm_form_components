import 'package:nocterm/nocterm.dart';
import 'package:nocterm_form_components/nocterm_form_components.dart';

/// Minimal smoke example for the core form architecture.
///
/// The full questionnaire example arrives with the examples/acceptance
/// worker; this file only proves the public API composes end to end.
void main() async {
  await runApp(
    NoctermApp(
      title: 'Nocterm Form Components',
      child: SingleForm(
        onSubmit: (values) {
          shutdownApp();
        },
        children: const [],
      ),
    ),
  );
}
