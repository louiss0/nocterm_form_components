import 'package:nocterm/nocterm.dart';

/// Reusable visible label for a field.
///
/// This is presentational only: it does not register an answer, validate,
/// or participate in keyboard traversal. Requiredness is represented by a
/// visible text marker rather than by color alone.
class FieldLabel extends StatelessComponent {
  const FieldLabel(
    this.text, {
    super.key,
    this.required = false,
    this.requiredMarker = '*',
    this.focused = false,
    this.style,
    this.maxLines,
  });

  /// The label text, normally the same string used as the form answer key.
  final String text;

  /// Whether to append a textual required marker.
  final bool required;

  /// The visible marker appended when [required] is true.
  final String requiredMarker;

  /// Whether the associated field is focused.
  ///
  /// This only changes presentation. The field editor remains the keyboard
  /// target; the label itself never becomes a Tab stop.
  final bool focused;

  /// Optional style overrides merged over the plain theme-aware default.
  final TextStyle? style;

  /// Optional maximum line count. Text soft-wraps by default.
  final int? maxLines;

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final defaultStyle = TextStyle(
      color: focused ? theme.primary : theme.onBackground,
      fontWeight: focused ? FontWeight.bold : FontWeight.normal,
    );
    final suffix = required && requiredMarker.isNotEmpty
        ? ' $requiredMarker'
        : '';
    return Text(
      '$text$suffix',
      style: defaultStyle.merge(style),
      maxLines: maxLines,
    );
  }
}

/// Reusable help or description text for a field.
///
/// The piece is non-interactive and adds no answer entry, validation scope,
/// or Tab stop. It soft-wraps when the surrounding layout provides a narrow
/// bounded width.
class FieldHelpText extends StatelessComponent {
  const FieldHelpText(this.text, {super.key, this.style, this.maxLines});

  /// The help text shown below or beside a field editor.
  final String text;

  /// Optional style overrides merged over the muted default.
  final TextStyle? style;

  /// Optional maximum line count. Text soft-wraps by default.
  final int? maxLines;

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    return Text(
      text,
      style: TextStyle(color: theme.outline).merge(style),
      maxLines: maxLines,
    );
  }
}
