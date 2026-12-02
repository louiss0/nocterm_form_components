import 'package:nocterm/nocterm.dart';

import '../core/field_shell.dart';
import '../core/form_field.dart';

/// A standalone strict-boolean checkbox field.
///
/// Checkbox answers are always true or false and default to false. Enter or
/// Space toggles the answer. False is a real answer, not a missing value.
class CheckboxField extends StatefulFormField {
  const CheckboxField({
    super.key,
    required super.label,
    this.initialValue = false,
    super.standaloneFocused,
  });

  /// The initial boolean answer seed.
  final bool initialValue;

  @override
  State<CheckboxField> createState() => CheckboxFieldState();
}

/// Public state for [CheckboxField].
class CheckboxFieldState extends FormFieldState<CheckboxField> {
  late bool _value = component.initialValue;

  /// The current strict boolean answer.
  bool get value => _value;

  @override
  bool readValue() => _value;

  bool _handleKey(KeyboardEvent event) {
    if (event.logicalKey == LogicalKey.enter ||
        event.logicalKey == LogicalKey.space) {
      setState(() => _value = !_value);
      return true;
    }
    return false;
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    return FieldShell(
      label: component.label,
      focused: isFocused,
      child: Focusable(
        focused: isFocused,
        onKeyEvent: _handleKey,
        child: Text(
          '[${_value ? 'x' : ' '}] ${_value ? 'checked' : 'unchecked'}',
          style: TextStyle(
            color: isFocused ? theme.primary : theme.onSurface,
            fontWeight: isFocused ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

/// A strict-boolean switch field.
///
/// Switch answers are always true or false and default to false. Enter or
/// Space toggles the answer.
class SwitchField extends StatefulFormField {
  const SwitchField({
    super.key,
    required super.label,
    this.initialValue = false,
    super.standaloneFocused,
  });

  /// The initial boolean answer seed.
  final bool initialValue;

  @override
  State<SwitchField> createState() => SwitchFieldState();
}

/// Public state for [SwitchField].
class SwitchFieldState extends FormFieldState<SwitchField> {
  late bool _value = component.initialValue;

  /// The current strict boolean answer.
  bool get value => _value;

  @override
  bool readValue() => _value;

  bool _handleKey(KeyboardEvent event) {
    if (event.logicalKey == LogicalKey.enter ||
        event.logicalKey == LogicalKey.space) {
      setState(() => _value = !_value);
      return true;
    }
    return false;
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    return FieldShell(
      label: component.label,
      focused: isFocused,
      child: Focusable(
        focused: isFocused,
        onKeyEvent: _handleKey,
        child: Text(
          '${_value ? '[on ]' : '[off]'} ${_value ? 'enabled' : 'disabled'}',
          style: TextStyle(
            color: isFocused ? theme.primary : theme.onSurface,
            fontWeight: isFocused ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

/// A nullable yes/no answer field.
///
/// The answer is null until Yes or No is explicitly activated. Left and
/// Right move the highlight without answering, Enter or Space activates the
/// highlighted side, Y and N answer directly, and Ctrl+U clears the answer.
class YesNoField extends StatefulFormField {
  const YesNoField({
    super.key,
    required super.label,
    this.initialValue,
    this.yesLabel = 'Yes',
    this.noLabel = 'No',
    super.standaloneFocused,
  });

  /// The initial nullable boolean answer seed.
  final bool? initialValue;

  /// The visible affirmative label.
  final String yesLabel;

  /// The visible negative label.
  final String noLabel;

  @override
  State<YesNoField> createState() => YesNoFieldState();
}

/// Public state for [YesNoField].
class YesNoFieldState extends FormFieldState<YesNoField> {
  late bool? _value = component.initialValue;
  late int _highlightedIndex = switch (component.initialValue) {
    true => 0,
    false => 1,
    null => 0,
  };

  /// The current nullable boolean answer.
  bool? get value => _value;

  /// Zero when Yes is highlighted, one when No is highlighted.
  int get highlightedIndex => _highlightedIndex;

  @override
  bool? readValue() => _value;

  bool _handleKey(KeyboardEvent event) {
    if (event.logicalKey == LogicalKey.arrowLeft ||
        event.logicalKey == LogicalKey.arrowRight) {
      setState(
        () => _highlightedIndex = event.logicalKey == LogicalKey.arrowLeft
            ? 0
            : 1,
      );
      return true;
    }
    if (event.logicalKey == LogicalKey.keyY) {
      setState(() => _value = true);
      return true;
    }
    if (event.logicalKey == LogicalKey.keyN) {
      setState(() => _value = false);
      return true;
    }
    if (event.logicalKey == LogicalKey.enter ||
        event.logicalKey == LogicalKey.space) {
      setState(() => _value = _highlightedIndex == 0);
      return true;
    }
    if (event.matches(LogicalKey.keyU, ctrl: true)) {
      setState(() => _value = null);
      return true;
    }
    return false;
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);

    Component choice(int index, String label, bool answer) {
      final highlighted = isFocused && _highlightedIndex == index;
      final selected = _value == answer;
      return Text(
        ' ${highlighted ? '>' : ' '}${selected ? '●' : '○'} $label ',
        style: TextStyle(
          color: highlighted ? theme.onPrimary : theme.onSurface,
          backgroundColor: highlighted ? theme.primary : null,
          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
        ),
      );
    }

    return FieldShell(
      label: component.label,
      focused: isFocused,
      child: Focusable(
        focused: isFocused,
        onKeyEvent: _handleKey,
        child: Row(
          children: [
            choice(0, component.yesLabel, true),
            const SizedBox(width: 1),
            choice(1, component.noLabel, false),
          ],
        ),
      ),
    );
  }
}
