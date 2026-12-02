/// Numeric field components.
///
/// These fields own their editing and answer state. Numeric text is
/// text-centric and therefore emits the exact typed text, including malformed
/// or unfinished input; validation belongs to the consuming application.
/// Steppers and ranges are intrinsically typed controls and emit `int` or
/// finite `double` values.
library;

import 'dart:math' as math;

import 'package:nocterm/nocterm.dart';

import '../core/field_shell.dart';
import '../core/form_field.dart';

/// The accepted numeric shape of a [NumericTextField].
///
/// The mode controls parsing for optional keyboard stepping only. It does not
/// validate or filter typed input: all text is preserved exactly so the
/// application can validate it.
enum NumericTextMode {
  /// Signed base-10 integer syntax.
  integer,

  /// Signed plain base-10 decimal syntax.
  decimal,
}

/// A standalone, state-owning numeric text input.
///
/// The exact typed text is the answer state. Leading zeroes, signs, malformed
/// input, and unfinished input such as `-`, `.`, or `1.` are preserved. The
/// optional numeric constraints are used only when [keyboardStepping] is
/// enabled; they are never a validation gate and never block form submission.
class NumericTextField extends StatefulFormField {
  const NumericTextField({
    super.key,
    required super.label,
    super.standaloneFocused,
    this.mode = NumericTextMode.integer,
    this.initialValue = '',
    this.minimum,
    this.maximum,
    this.step = 1,
    this.keyboardStepping = false,
    this.width = 24,
    this.placeholder,
  }) : assert(step > 0, 'step must be positive'),
       assert(
         minimum == null || maximum == null || minimum <= maximum,
         'minimum must not exceed maximum',
       );

  /// Whether keyboard stepping interprets the text as an integer or decimal.
  final NumericTextMode mode;

  /// Initial text seed. It is copied into component-owned state and later
  /// changes to this property do not control the field.
  final String initialValue;

  /// Inclusive lower bound used by optional keyboard stepping.
  final num? minimum;

  /// Inclusive upper bound used by optional keyboard stepping.
  final num? maximum;

  /// Increment used by optional Up/Down keyboard stepping.
  final num step;

  /// Whether ArrowUp and ArrowDown numerically adjust the text.
  ///
  /// When the current text is blank or unparsable, adjustment starts from the
  /// minimum when configured and from zero otherwise. The result snaps to the
  /// step base (`minimum` when configured, otherwise zero) and clamps to the
  /// inclusive bounds.
  final bool keyboardStepping;

  /// Width of the editable area in terminal cells.
  final double width;

  /// Placeholder displayed while the field is empty.
  final String? placeholder;

  @override
  State<NumericTextField> createState() => NumericTextFieldState();
}

/// State for [NumericTextField].
class NumericTextFieldState extends FormFieldState<NumericTextField> {
  late final TextEditingController _controller = TextEditingController(
    text: component.initialValue,
  );

  /// The exact current text, including unfinished or malformed input.
  String get text => _controller.text;

  @override
  Object? readValue() => _controller.text;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _interceptKey(KeyboardEvent event) {
    if (!component.keyboardStepping ||
        (event.logicalKey != LogicalKey.arrowUp &&
            event.logicalKey != LogicalKey.arrowDown)) {
      return false;
    }
    final direction = event.logicalKey == LogicalKey.arrowUp ? 1 : -1;
    final base = component.minimum ?? 0;
    final trimmed = _controller.text.trim();
    num? current = component.mode == NumericTextMode.integer
        ? int.tryParse(trimmed)
        : double.tryParse(trimmed);
    if (current is double && !current.isFinite) {
      current = null;
    }
    current ??= base;

    final snapped = component.mode == NumericTextMode.integer
        ? _snapNumber(
            current + direction * component.step,
            component.step,
            base,
          )
        : _nextAlignedDouble(
            current.toDouble(),
            component.step.toDouble(),
            base.toDouble(),
            direction,
          );
    final clamped = _clampNumber(snapped, component.minimum, component.maximum);
    final nextText = component.mode == NumericTextMode.integer
        ? clamped.round().toString()
        : _formatDouble(clamped.toDouble());
    _controller.text = nextText;
    _controller.selection = TextSelection.collapsed(offset: nextText.length);
    setState(() {});
    return true;
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    return FieldShell(
      label: component.label,
      focused: isFocused,
      child: TextField(
        controller: _controller,
        focused: isFocused,
        width: component.width,
        placeholder: component.placeholder,
        placeholderStyle: TextStyle(color: theme.outline),
        style: TextStyle(color: theme.onSurface),
        cursorColor: theme.primary,
        selectionColor: theme.selectionColor,
        onKeyEvent: _interceptKey,
        onChanged: (_) => setState(() {}),
      ),
    );
  }
}

/// A standalone, state-owning integer stepper.
///
/// The answer is always a typed `int`. ArrowUp/ArrowRight increment by
/// [step], ArrowDown/ArrowLeft decrement by [step], PageUp/PageDown use
/// [pageStep] (ten steps by default), and Home/End jump to configured inclusive
/// bounds. Adjustments snap to `minimum` (or zero) plus a whole number of
/// steps and clamp without wrapping.
class IntegerStepperField extends StatefulFormField {
  const IntegerStepperField({
    super.key,
    required super.label,
    super.standaloneFocused,
    this.initialValue,
    this.minimum,
    this.maximum,
    this.step = 1,
    this.pageStep,
  }) : assert(step > 0, 'step must be positive'),
       assert(pageStep == null || pageStep > 0, 'pageStep must be positive'),
       assert(
         minimum == null || maximum == null || minimum <= maximum,
         'minimum must not exceed maximum',
       );

  /// Initial value seed; defaults to [minimum] when configured, otherwise 0.
  final int? initialValue;

  /// Optional inclusive lower bound.
  final int? minimum;

  /// Optional inclusive upper bound.
  final int? maximum;

  /// Small increment.
  final int step;

  /// Large increment; defaults to ten [step]s.
  final int? pageStep;

  @override
  State<IntegerStepperField> createState() => IntegerStepperFieldState();
}

/// State for [IntegerStepperField].
class IntegerStepperFieldState extends FormFieldState<IntegerStepperField> {
  late int _value = _normalizeInitial();

  /// The current typed integer answer.
  int get value => _value;

  @override
  Object? readValue() => _value;

  int get _base => component.minimum ?? 0;
  int get _pageStep => component.pageStep ?? component.step * 10;

  int _normalizeInitial() {
    final seed = component.initialValue ?? component.minimum ?? 0;
    return _clampInt(_snapInt(seed, component.step, _base));
  }

  int _clampInt(int value) {
    var result = value;
    final minimum = component.minimum;
    final maximum = component.maximum;
    if (minimum != null && result < minimum) result = minimum;
    if (maximum != null && result > maximum) result = maximum;
    return result;
  }

  void _setValue(int value) {
    final next = _clampInt(_snapInt(value, component.step, _base));
    if (next != _value) {
      setState(() => _value = next);
    }
  }

  bool _handleKey(KeyboardEvent event) {
    if (event.logicalKey == LogicalKey.arrowUp ||
        event.logicalKey == LogicalKey.arrowRight) {
      _setValue(_value + component.step);
      return true;
    }
    if (event.logicalKey == LogicalKey.arrowDown ||
        event.logicalKey == LogicalKey.arrowLeft) {
      _setValue(_value - component.step);
      return true;
    }
    if (event.logicalKey == LogicalKey.pageUp) {
      _setValue(_value + _pageStep);
      return true;
    }
    if (event.logicalKey == LogicalKey.pageDown) {
      _setValue(_value - _pageStep);
      return true;
    }
    if (event.logicalKey == LogicalKey.home && component.minimum != null) {
      _setValue(component.minimum!);
      return true;
    }
    if (event.logicalKey == LogicalKey.end && component.maximum != null) {
      _setValue(component.maximum!);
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
          '< $_value >',
          style: TextStyle(
            color: isFocused ? theme.primary : theme.onSurface,
            fontWeight: isFocused ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

/// A standalone, state-owning decimal stepper.
///
/// Its interaction and keyboard contract match [IntegerStepperField], but the
/// answer is always a finite typed `double` and decimal steps are snapped with
/// decimal-aware rounding to avoid binary floating-point artifacts.
class DecimalStepperField extends StatefulFormField {
  const DecimalStepperField({
    super.key,
    required super.label,
    super.standaloneFocused,
    this.initialValue,
    this.minimum,
    this.maximum,
    this.step = 1,
    this.pageStep,
  }) : assert(step > 0, 'step must be positive'),
       assert(pageStep == null || pageStep > 0, 'pageStep must be positive'),
       assert(
         minimum == null || maximum == null || minimum <= maximum,
         'minimum must not exceed maximum',
       );

  /// Initial value seed; defaults to [minimum] when configured, otherwise 0.
  final double? initialValue;

  /// Optional inclusive lower bound.
  final double? minimum;

  /// Optional inclusive upper bound.
  final double? maximum;

  /// Small increment.
  final double step;

  /// Large increment; defaults to ten [step]s.
  final double? pageStep;

  @override
  State<DecimalStepperField> createState() => DecimalStepperFieldState();
}

/// State for [DecimalStepperField].
class DecimalStepperFieldState extends FormFieldState<DecimalStepperField> {
  late double _value = _normalizeInitial();

  /// The current typed decimal answer.
  double get value => _value;

  /// Canonical compact display of [value].
  String get displayText => _formatDouble(_value);

  @override
  Object? readValue() => _value;

  double get _base => component.minimum ?? 0;
  double get _pageStep => component.pageStep ?? component.step * 10;

  double _normalizeInitial() {
    final seed = component.initialValue ?? component.minimum ?? 0.0;
    return _clampDouble(_snapDouble(seed, component.step, _base));
  }

  double _clampDouble(double value) {
    var result = value;
    final minimum = component.minimum;
    final maximum = component.maximum;
    if (minimum != null && result < minimum) result = minimum;
    if (maximum != null && result > maximum) result = maximum;
    return result;
  }

  void _setValue(double value) {
    final next = _clampDouble(_snapDouble(value, component.step, _base));
    if (next != _value) {
      setState(() => _value = next);
    }
  }

  void _adjust(int direction, double amount) {
    final aligned = _snapDouble(_value, component.step, _base);
    final target = aligned + direction * amount;
    _setValue(target);
  }

  bool _handleKey(KeyboardEvent event) {
    if (event.logicalKey == LogicalKey.arrowUp ||
        event.logicalKey == LogicalKey.arrowRight) {
      _adjust(1, component.step);
      return true;
    }
    if (event.logicalKey == LogicalKey.arrowDown ||
        event.logicalKey == LogicalKey.arrowLeft) {
      _adjust(-1, component.step);
      return true;
    }
    if (event.logicalKey == LogicalKey.pageUp) {
      _adjust(1, _pageStep);
      return true;
    }
    if (event.logicalKey == LogicalKey.pageDown) {
      _adjust(-1, _pageStep);
      return true;
    }
    if (event.logicalKey == LogicalKey.home && component.minimum != null) {
      _setValue(component.minimum!);
      return true;
    }
    if (event.logicalKey == LogicalKey.end && component.maximum != null) {
      _setValue(component.maximum!);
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
          '< $displayText >',
          style: TextStyle(
            color: isFocused ? theme.primary : theme.onSurface,
            fontWeight: isFocused ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

/// A keyboard-first integer range control.
///
/// A range always has a value and defaults to the HTML-like domain 0..100
/// with step 1. Left/Right adjust by one step, Up/Down adjust by [pageStep]
/// (ten steps by default), and Home/End jump to the inclusive bounds. The
/// answer is a typed `int`.
class IntegerRangeField extends StatefulFormField {
  const IntegerRangeField({
    super.key,
    required super.label,
    super.standaloneFocused,
    this.initialValue,
    this.minimum = 0,
    this.maximum = 100,
    this.step = 1,
    this.pageStep,
    this.trackWidth = 18,
  }) : assert(minimum <= maximum, 'minimum must not exceed maximum'),
       assert(step > 0, 'step must be positive'),
       assert(pageStep == null || pageStep > 0, 'pageStep must be positive'),
       assert(trackWidth >= 2, 'trackWidth must be at least two cells');

  /// Initial value seed; defaults to [minimum].
  final int? initialValue;

  /// Inclusive lower bound.
  final int minimum;

  /// Inclusive upper bound.
  final int maximum;

  /// Small increment.
  final int step;

  /// Large increment; defaults to ten [step]s.
  final int? pageStep;

  /// Number of cells used for the compact visual track.
  final int trackWidth;

  @override
  State<IntegerRangeField> createState() => IntegerRangeFieldState();
}

/// State for [IntegerRangeField].
class IntegerRangeFieldState extends FormFieldState<IntegerRangeField> {
  late int _value = _clampInt(
    _snapInt(component.initialValue ?? component.minimum),
  );

  /// The current typed integer answer.
  int get value => _value;

  @override
  Object? readValue() => _value;

  int get _pageStep => component.pageStep ?? component.step * 10;

  int _snapInt(int value) {
    final units = ((value - component.minimum) / component.step).round();
    return component.minimum + units * component.step;
  }

  int _clampInt(int value) =>
      value.clamp(component.minimum, component.maximum).toInt();

  void _setValue(int value) {
    final next = _clampInt(_snapInt(value));
    if (next != _value) {
      setState(() => _value = next);
    }
  }

  bool _handleKey(KeyboardEvent event) {
    if (event.logicalKey == LogicalKey.arrowRight) {
      _setValue(_value + component.step);
      return true;
    }
    if (event.logicalKey == LogicalKey.arrowLeft) {
      _setValue(_value - component.step);
      return true;
    }
    if (event.logicalKey == LogicalKey.arrowUp ||
        event.logicalKey == LogicalKey.pageUp) {
      _setValue(_value + _pageStep);
      return true;
    }
    if (event.logicalKey == LogicalKey.arrowDown ||
        event.logicalKey == LogicalKey.pageDown) {
      _setValue(_value - _pageStep);
      return true;
    }
    if (event.logicalKey == LogicalKey.home) {
      _setValue(component.minimum);
      return true;
    }
    if (event.logicalKey == LogicalKey.end) {
      _setValue(component.maximum);
      return true;
    }
    return false;
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final track = _track(
      component.minimum.toDouble(),
      component.maximum.toDouble(),
      _value.toDouble(),
      component.trackWidth,
    );
    return FieldShell(
      label: component.label,
      focused: isFocused,
      child: Focusable(
        focused: isFocused,
        onKeyEvent: _handleKey,
        child: Text(
          '$track $_value',
          style: TextStyle(
            color: isFocused ? theme.primary : theme.onSurface,
            fontWeight: isFocused ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

/// A keyboard-first decimal range control.
///
/// Its keyboard contract matches [IntegerRangeField]. The answer is a finite
/// typed `double`, with decimal-aware snapping so a step such as 0.1 displays
/// and emits 0.4 rather than a long binary floating-point expansion.
class DecimalRangeField extends StatefulFormField {
  const DecimalRangeField({
    super.key,
    required super.label,
    super.standaloneFocused,
    this.initialValue,
    this.minimum = 0,
    this.maximum = 100,
    this.step = 1,
    this.pageStep,
    this.trackWidth = 18,
  }) : assert(minimum <= maximum, 'minimum must not exceed maximum'),
       assert(step > 0, 'step must be positive'),
       assert(pageStep == null || pageStep > 0, 'pageStep must be positive'),
       assert(trackWidth >= 2, 'trackWidth must be at least two cells');

  /// Initial value seed; defaults to [minimum].
  final double? initialValue;

  /// Inclusive lower bound.
  final double minimum;

  /// Inclusive upper bound.
  final double maximum;

  /// Small increment.
  final double step;

  /// Large increment; defaults to ten [step]s.
  final double? pageStep;

  /// Number of cells used for the compact visual track.
  final int trackWidth;

  @override
  State<DecimalRangeField> createState() => DecimalRangeFieldState();
}

/// State for [DecimalRangeField].
class DecimalRangeFieldState extends FormFieldState<DecimalRangeField> {
  late double _value = _clampDouble(
    _snapDouble(
      component.initialValue ?? component.minimum,
      component.step,
      component.minimum,
    ),
  );

  /// The current typed decimal answer.
  double get value => _value;

  /// Canonical compact display of [value].
  String get displayText => _formatDouble(_value);

  @override
  Object? readValue() => _value;

  double get _pageStep => component.pageStep ?? component.step * 10;

  double _clampDouble(double value) =>
      value.clamp(component.minimum, component.maximum).toDouble();

  void _setValue(double value) {
    final next = _clampDouble(
      _snapDouble(value, component.step, component.minimum),
    );
    if (next != _value) {
      setState(() => _value = next);
    }
  }

  bool _handleKey(KeyboardEvent event) {
    if (event.logicalKey == LogicalKey.arrowRight) {
      _setValue(_value + component.step);
      return true;
    }
    if (event.logicalKey == LogicalKey.arrowLeft) {
      _setValue(_value - component.step);
      return true;
    }
    if (event.logicalKey == LogicalKey.arrowUp ||
        event.logicalKey == LogicalKey.pageUp) {
      _setValue(_value + _pageStep);
      return true;
    }
    if (event.logicalKey == LogicalKey.arrowDown ||
        event.logicalKey == LogicalKey.pageDown) {
      _setValue(_value - _pageStep);
      return true;
    }
    if (event.logicalKey == LogicalKey.home) {
      _setValue(component.minimum);
      return true;
    }
    if (event.logicalKey == LogicalKey.end) {
      _setValue(component.maximum);
      return true;
    }
    return false;
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final track = _track(
      component.minimum,
      component.maximum,
      _value,
      component.trackWidth,
    );
    return FieldShell(
      label: component.label,
      focused: isFocused,
      child: Focusable(
        focused: isFocused,
        onKeyEvent: _handleKey,
        child: Text(
          '$track $displayText',
          style: TextStyle(
            color: isFocused ? theme.primary : theme.onSurface,
            fontWeight: isFocused ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

int _snapInt(int value, int step, int base) {
  final units = ((value - base) / step).round();
  return base + units * step;
}

num _clampNumber(num value, num? minimum, num? maximum) {
  var result = value;
  if (minimum != null && result < minimum) result = minimum;
  if (maximum != null && result > maximum) result = maximum;
  return result;
}

num _snapNumber(num value, num step, num base) {
  if (step is int && value is int && base is int) {
    return _snapInt(value, step, base);
  }
  return _snapDouble(value.toDouble(), step.toDouble(), base.toDouble());
}

double _nextAlignedDouble(
  double current,
  double step,
  double base,
  int direction,
) {
  final rawUnits = (current - base) / step;
  const epsilon = 0.0000001;
  final units = direction > 0
      ? (rawUnits + epsilon).floor() + 1
      : (rawUnits - epsilon).ceil() - 1;
  return _roundForStep(base + units * step, step);
}

double _snapDouble(double value, double step, double base) {
  final units = ((value - base) / step).round();
  final snapped = base + units * step;
  return _roundForStep(snapped, step);
}

double _roundForStep(double value, double step) {
  final places = math.min(12, _decimalPlaces(step) + 2);
  final factor = math.pow(10, places).toDouble();
  return (value * factor).roundToDouble() / factor;
}

int _decimalPlaces(double value) {
  final text = value.toString();
  final exponentIndex = text.indexOf('e');
  if (exponentIndex < 0) {
    final dot = text.indexOf('.');
    return dot < 0 ? 0 : text.length - dot - 1;
  }
  final mantissa = text.substring(0, exponentIndex);
  final exponent = int.parse(text.substring(exponentIndex + 1));
  final dot = mantissa.indexOf('.');
  final mantissaPlaces = dot < 0 ? 0 : mantissa.length - dot - 1;
  return math.max(0, mantissaPlaces - exponent);
}

String _formatDouble(double value) {
  final rounded = _roundForStep(value, 0.000000000001);
  return rounded.toString();
}

String _track(double minimum, double maximum, double value, int cells) {
  final span = maximum - minimum;
  final ratio = span == 0 ? 0.0 : (value - minimum) / span;
  final position = (ratio * (cells - 1)).round().clamp(0, cells - 1);
  return '[${List.generate(cells, (i) => i == position ? '#' : '-').join()}]';
}
