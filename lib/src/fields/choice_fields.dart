import 'package:nocterm/nocterm.dart';

import '../core/field_shell.dart';
import '../core/form_field.dart';

/// A typed option in a choice field.
///
/// The [value] is the answer contributed to form emissions. [label] is the
/// visible text for that value; [description] is optional explanatory text.
/// Disabled options remain visible but are skipped by keyboard movement and
/// cannot be selected. [initiallySelected] seeds a control when no explicit
/// initial value is supplied.
class ChoiceOption<T> {
  const ChoiceOption({
    required this.value,
    required this.label,
    this.description,
    this.disabled = false,
    this.initiallySelected = false,
  });

  /// The typed answer value represented by this option.
  final T value;

  /// The visible option label.
  final String label;

  /// Optional explanatory text rendered with the label.
  final String? description;

  /// Whether this option is visible but unavailable for selection.
  final bool disabled;

  /// Whether this option seeds the control's initial answer.
  final bool initiallySelected;
}

/// A single-choice radio list.
///
/// The answer is `null` until the user explicitly commits an enabled option
/// or the control is seeded. Arrow keys move the highlight without changing
/// the answer, Enter or Space commits the highlighted option, and Ctrl+U
/// clears the answer. The control takes one form focus stop.
class RadioList<T> extends StatefulFormField {
  RadioList({
    super.key,
    required super.label,
    required List<ChoiceOption<T>> options,
    this.initialValue,
    this.horizontal = false,
    super.standaloneFocused,
  }) : options = _checkedOptions(options);

  /// The immutable configured options.
  final List<ChoiceOption<T>> options;

  /// The initial typed answer seed. Later edits are owned by the component.
  final T? initialValue;

  /// Whether options are laid out horizontally and use Left/Right movement.
  final bool horizontal;

  @override
  State<RadioList<T>> createState() => RadioListState<T>();
}

/// Public state for [RadioList], exposing its current typed answer.
class RadioListState<T> extends FormFieldState<RadioList<T>> {
  late T? _value = component.initialValue ?? _optionInitialValue();
  late int _highlightedIndex = _initialHighlight(component.options, _value);

  /// The current typed answer, or null when unanswered.
  T? get value => _value;

  /// The currently highlighted option index.
  int get highlightedIndex => _highlightedIndex;

  @override
  T? readValue() => _value;

  T? _optionInitialValue() {
    for (final option in component.options) {
      if (option.initiallySelected) {
        return option.value;
      }
    }
    return null;
  }

  bool _handleKey(KeyboardEvent event) {
    final delta = _movementDelta(event, horizontal: component.horizontal);
    if (delta != null) {
      final next = _nextEnabledIndex(
        component.options,
        _highlightedIndex,
        delta,
      );
      if (next != _highlightedIndex) {
        setState(() => _highlightedIndex = next);
      }
      return true;
    }
    if (_isActivation(event)) {
      final index = _highlightedIndex;
      if (index >= 0 && !component.options[index].disabled) {
        setState(() => _value = component.options[index].value);
      }
      return true;
    }
    if (_isClear(event)) {
      setState(() => _value = null);
      return true;
    }
    return false;
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final children = <Component>[
      for (var i = 0; i < component.options.length; i++)
        _optionLine(
          theme,
          isFocused && i == _highlightedIndex,
          '${_value == component.options[i].value ? '(•)' : '( )'} '
          '${_optionText(component.options[i])}',
          disabled: component.options[i].disabled,
        ),
    ];
    return FieldShell(
      label: component.label,
      focused: isFocused,
      child: Focusable(
        focused: isFocused,
        onKeyEvent: _handleKey,
        child: component.horizontal
            ? Row(children: _spaced(children))
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: children,
              ),
      ),
    );
  }
}

/// A compact nullable single-choice control with inline expansion.
///
/// Collapsed, it occupies one row and displays the selected label or
/// [placeholder]. Enter or Space expands it. While expanded, arrows move the
/// highlight without committing, Enter or Space chooses the highlighted
/// option and collapses, Escape or focus loss cancels unchanged, and Ctrl+U
/// clears the answer.
class CompactSingleSelect<T> extends StatefulFormField {
  CompactSingleSelect({
    super.key,
    required super.label,
    required List<ChoiceOption<T>> options,
    this.initialValue,
    this.placeholder = 'Select…',
    super.standaloneFocused,
  }) : options = _checkedOptions(options);

  /// The immutable configured options.
  final List<ChoiceOption<T>> options;

  /// The initial typed answer seed.
  final T? initialValue;

  /// Text shown while the control has no answer.
  final String placeholder;

  @override
  State<CompactSingleSelect<T>> createState() => CompactSingleSelectState<T>();
}

/// Public state for [CompactSingleSelect].
class CompactSingleSelectState<T>
    extends FormFieldState<CompactSingleSelect<T>> {
  late T? _value = component.initialValue ?? _optionInitialValue();
  late int _highlightedIndex = _initialHighlight(component.options, _value);
  var _isExpanded = false;

  /// The current typed answer, or null when unanswered.
  T? get value => _value;

  /// Whether the inline option list is currently expanded.
  bool get isExpanded => _isExpanded;

  /// The currently highlighted option index.
  int get highlightedIndex => _highlightedIndex;

  @override
  T? readValue() => _value;

  T? _optionInitialValue() {
    for (final option in component.options) {
      if (option.initiallySelected) {
        return option.value;
      }
    }
    return null;
  }

  void _open() {
    setState(() {
      _isExpanded = true;
      _highlightedIndex = _initialHighlight(component.options, _value);
    });
  }

  bool _handleKey(KeyboardEvent event) {
    if (_isClear(event)) {
      setState(() {
        _value = null;
        _isExpanded = false;
      });
      return true;
    }
    if (!_isExpanded) {
      if (_isActivation(event)) {
        _open();
        return true;
      }
      return false;
    }

    if (event.logicalKey == LogicalKey.escape) {
      setState(() => _isExpanded = false);
      return true;
    }
    if (event.logicalKey == LogicalKey.tab) {
      setState(() => _isExpanded = false);
      return false;
    }
    final delta = _movementDelta(event, horizontal: false);
    if (delta != null) {
      final next = _nextEnabledIndex(
        component.options,
        _highlightedIndex,
        delta,
      );
      if (next != _highlightedIndex) {
        setState(() => _highlightedIndex = next);
      }
      return true;
    }
    if (_isActivation(event)) {
      final index = _highlightedIndex;
      if (index >= 0 && !component.options[index].disabled) {
        setState(() {
          _value = component.options[index].value;
          _isExpanded = false;
        });
      }
      return true;
    }
    return false;
  }

  @override
  Component build(BuildContext context) {
    // A controller-driven focus loss rebuilds this component. Discard the
    // expansion during that rebuild so no uncommitted editing state survives.
    if (!isFocused && _isExpanded) {
      _isExpanded = false;
    }
    final theme = TuiTheme.of(context);
    final selectedLabel = _value == null
        ? null
        : _labelFor(component.options, _value as T);
    return FieldShell(
      label: component.label,
      focused: isFocused,
      child: Focusable(
        focused: isFocused,
        onKeyEvent: _handleKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${selectedLabel ?? component.placeholder} '
              '${_isExpanded ? '^' : 'v'}',
              style: TextStyle(
                color: isFocused ? theme.primary : theme.onSurface,
                fontWeight: isFocused ? FontWeight.bold : FontWeight.normal,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
            if (_isExpanded)
              for (var i = 0; i < component.options.length; i++)
                _optionLine(
                  theme,
                  i == _highlightedIndex,
                  '${_value == component.options[i].value ? '●' : '○'} '
                  '${_optionText(component.options[i])}',
                  disabled: component.options[i].disabled,
                ),
          ],
        ),
      ),
    );
  }
}

/// A multiple-choice checkbox group.
///
/// The answer is `null` until the user meaningfully toggles an option or the
/// control is seeded. Selected values are exposed in user selection order as
/// an immutable list. Enter or Space toggles the highlighted enabled option,
/// arrows move without changing the answer, and Ctrl+U clears the answer.
class CheckboxGroup<T> extends StatefulFormField {
  CheckboxGroup({
    super.key,
    required super.label,
    required List<ChoiceOption<T>> options,
    this.initialValues,
    int minSelections = 0,
    int? maxSelections,
    this.horizontal = false,
    super.standaloneFocused,
  }) : options = _checkedOptions(options),
       minSelections = _checkedMinSelections(minSelections),
       maxSelections = _checkedMaxSelections(minSelections, maxSelections);

  /// The immutable configured options.
  final List<ChoiceOption<T>> options;

  /// Initial selected values in first-selection order.
  final List<T>? initialValues;

  /// Minimum count expected by the application. V1 does not validate it.
  final int minSelections;

  /// Maximum selections accepted by the control's keyboard interaction.
  final int? maxSelections;

  /// Whether options are laid out horizontally and use Left/Right movement.
  final bool horizontal;

  @override
  State<CheckboxGroup<T>> createState() => CheckboxGroupState<T>();
}

/// Public state for [CheckboxGroup].
class CheckboxGroupState<T> extends FormFieldState<CheckboxGroup<T>> {
  late List<T>? _values = _initialValues();
  late int _highlightedIndex = _firstEnabledIndex(component.options);
  String? _feedback;

  /// The current selected values in user selection order, or null when the
  /// control has not been meaningfully answered.
  List<T>? get values =>
      _values == null ? null : List<T>.unmodifiable(_values!);

  /// The currently highlighted option index.
  int get highlightedIndex => _highlightedIndex;

  @override
  List<T>? readValue() => values;

  List<T>? _initialValues() {
    final seed = component.initialValues;
    if (seed != null) {
      return _deduplicated(seed);
    }
    final flagged = [
      for (final option in component.options)
        if (option.initiallySelected) option.value,
    ];
    return flagged.isEmpty ? null : _deduplicated(flagged);
  }

  void _toggleHighlighted() {
    final index = _highlightedIndex;
    if (index < 0 || component.options[index].disabled) {
      return;
    }
    final value = component.options[index].value;
    final current = List<T>.of(_values ?? const []);
    if (current.contains(value)) {
      current.remove(value);
      _feedback = null;
      setState(() => _values = current);
      return;
    }

    final maximum = component.maxSelections;
    if (maximum != null && current.length >= maximum) {
      _feedback =
          'At most $maximum ${maximum == 1 ? 'selection' : 'selections'}.';
      setState(() {});
      return;
    }

    current.add(value);
    _feedback = null;
    setState(() => _values = current);
  }

  bool _handleKey(KeyboardEvent event) {
    final delta = _movementDelta(event, horizontal: component.horizontal);
    if (delta != null) {
      final next = _nextEnabledIndex(
        component.options,
        _highlightedIndex,
        delta,
      );
      setState(() {
        _highlightedIndex = next;
        _feedback = null;
      });
      return true;
    }
    if (_isActivation(event)) {
      _toggleHighlighted();
      return true;
    }
    if (_isClear(event)) {
      setState(() {
        _values = null;
        _feedback = null;
      });
      return true;
    }
    return false;
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final selected = _values ?? <T>[];
    final children = <Component>[
      for (var i = 0; i < component.options.length; i++)
        _optionLine(
          theme,
          isFocused && i == _highlightedIndex,
          '[${selected.contains(component.options[i].value) ? 'x' : ' '}] '
          '${_optionText(component.options[i])}',
          disabled: component.options[i].disabled,
        ),
    ];
    return FieldShell(
      label: component.label,
      focused: isFocused,
      child: Focusable(
        focused: isFocused,
        onKeyEvent: _handleKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (component.horizontal)
              Row(children: _spaced(children))
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: children,
              ),
            if (_feedback != null)
              Text(_feedback!, style: TextStyle(color: theme.error)),
          ],
        ),
      ),
    );
  }
}

/// A compact nullable multiple-choice control with inline expansion.
///
/// Space toggles temporary editing state while expanded; Enter commits the
/// temporary selections in user selection order and closes. Escape, Tab, or
/// focus loss cancels uncommitted changes. Ctrl+U clears the answer to null.
class CompactMultiSelect<T> extends StatefulFormField {
  CompactMultiSelect({
    super.key,
    required super.label,
    required List<ChoiceOption<T>> options,
    this.initialValues,
    int minSelections = 0,
    int? maxSelections,
    this.placeholder = 'Select…',
    super.standaloneFocused,
  }) : options = _checkedOptions(options),
       minSelections = _checkedMinSelections(minSelections),
       maxSelections = _checkedMaxSelections(minSelections, maxSelections);

  /// The immutable configured options.
  final List<ChoiceOption<T>> options;

  /// Initial selected values in first-selection order.
  final List<T>? initialValues;

  /// Minimum count expected by the application. V1 does not validate it.
  final int minSelections;

  /// Maximum selections accepted by the control's keyboard interaction.
  final int? maxSelections;

  /// Text shown while the control has no answer.
  final String placeholder;

  @override
  State<CompactMultiSelect<T>> createState() => CompactMultiSelectState<T>();
}

/// Public state for [CompactMultiSelect].
class CompactMultiSelectState<T> extends FormFieldState<CompactMultiSelect<T>> {
  late List<T>? _values = _initialValues();
  var _temporaryValues = <T>[];
  late int _highlightedIndex = _firstEnabledIndex(component.options);
  var _isExpanded = false;
  String? _feedback;

  /// The committed selected values in user selection order, or null when
  /// unanswered.
  List<T>? get values =>
      _values == null ? null : List<T>.unmodifiable(_values!);

  /// Whether the inline option list is currently expanded.
  bool get isExpanded => _isExpanded;

  /// The currently highlighted option index.
  int get highlightedIndex => _highlightedIndex;

  @override
  List<T>? readValue() => values;

  List<T>? _initialValues() {
    final seed = component.initialValues;
    if (seed != null) {
      return _deduplicated(seed);
    }
    final flagged = [
      for (final option in component.options)
        if (option.initiallySelected) option.value,
    ];
    return flagged.isEmpty ? null : _deduplicated(flagged);
  }

  void _open() {
    setState(() {
      _temporaryValues = List<T>.of(_values ?? const []);
      _highlightedIndex = _firstEnabledIndex(component.options);
      _isExpanded = true;
      _feedback = null;
    });
  }

  void _cancel() {
    _isExpanded = false;
    _temporaryValues = <T>[];
    _feedback = null;
  }

  void _toggleHighlighted() {
    final index = _highlightedIndex;
    if (index < 0 || component.options[index].disabled) {
      return;
    }
    final value = component.options[index].value;
    if (_temporaryValues.contains(value)) {
      _temporaryValues.remove(value);
      _feedback = null;
    } else {
      final maximum = component.maxSelections;
      if (maximum != null && _temporaryValues.length >= maximum) {
        _feedback =
            'At most $maximum ${maximum == 1 ? 'selection' : 'selections'}.';
      } else {
        _temporaryValues.add(value);
        _feedback = null;
      }
    }
    setState(() {});
  }

  bool _handleKey(KeyboardEvent event) {
    if (_isClear(event)) {
      setState(() {
        _values = null;
        _cancel();
      });
      return true;
    }
    if (!_isExpanded) {
      if (_isActivation(event)) {
        _open();
        return true;
      }
      return false;
    }

    if (event.logicalKey == LogicalKey.escape) {
      setState(_cancel);
      return true;
    }
    if (event.logicalKey == LogicalKey.tab) {
      setState(_cancel);
      return false;
    }
    final delta = _movementDelta(event, horizontal: false);
    if (delta != null) {
      final next = _nextEnabledIndex(
        component.options,
        _highlightedIndex,
        delta,
      );
      setState(() {
        _highlightedIndex = next;
        _feedback = null;
      });
      return true;
    }
    if (event.logicalKey == LogicalKey.space) {
      _toggleHighlighted();
      return true;
    }
    if (event.logicalKey == LogicalKey.enter) {
      setState(() {
        _values = List<T>.of(_temporaryValues);
        _isExpanded = false;
        _temporaryValues = <T>[];
        _feedback = null;
      });
      return true;
    }
    return false;
  }

  @override
  Component build(BuildContext context) {
    // Focus loss cancels uncommitted expansion state. The base state has
    // already scheduled this rebuild in response to the controller change.
    if (!isFocused && _isExpanded) {
      _cancel();
    }
    final theme = TuiTheme.of(context);
    final summary = _values == null
        ? component.placeholder
        : _values!.isEmpty
        ? '(empty selection)'
        : _labelsFor(component.options, _values!).join(', ');
    return FieldShell(
      label: component.label,
      focused: isFocused,
      child: Focusable(
        focused: isFocused,
        onKeyEvent: _handleKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$summary ${_isExpanded ? '^' : 'v'}',
              style: TextStyle(
                color: isFocused ? theme.primary : theme.onSurface,
                fontWeight: isFocused ? FontWeight.bold : FontWeight.normal,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
            if (_isExpanded)
              for (var i = 0; i < component.options.length; i++)
                _optionLine(
                  theme,
                  i == _highlightedIndex,
                  '[${_temporaryValues.contains(component.options[i].value) ? 'x' : ' '}] '
                  '${_optionText(component.options[i])}',
                  disabled: component.options[i].disabled,
                ),
            if (_isExpanded)
              Text(
                ' Enter=done Escape=cancel',
                style: TextStyle(color: theme.outline),
              ),
            if (_feedback != null)
              Text(_feedback!, style: TextStyle(color: theme.error)),
          ],
        ),
      ),
    );
  }
}

List<ChoiceOption<T>> _checkedOptions<T>(List<ChoiceOption<T>> options) {
  final seen = <T>{};
  for (final option in options) {
    if (!seen.add(option.value)) {
      throw ArgumentError.value(
        option.value,
        'options',
        'Duplicate choice option value',
      );
    }
  }
  return List<ChoiceOption<T>>.unmodifiable(options);
}

int _checkedMinSelections(int minSelections) {
  if (minSelections < 0) {
    throw RangeError.value(
      minSelections,
      'minSelections',
      'Must not be negative',
    );
  }
  return minSelections;
}

int? _checkedMaxSelections(int minSelections, int? maxSelections) {
  if (maxSelections == null) {
    return null;
  }
  if (maxSelections < minSelections) {
    throw RangeError.value(
      maxSelections,
      'maxSelections',
      'Must be greater than or equal to minSelections',
    );
  }
  return maxSelections;
}

List<T> _deduplicated<T>(Iterable<T> values) {
  final result = <T>[];
  for (final value in values) {
    if (!result.contains(value)) {
      result.add(value);
    }
  }
  return result;
}

bool _isActivation(KeyboardEvent event) {
  return event.logicalKey == LogicalKey.enter ||
      event.logicalKey == LogicalKey.space;
}

bool _isClear(KeyboardEvent event) {
  return event.matches(LogicalKey.keyU, ctrl: true);
}

int? _movementDelta(KeyboardEvent event, {required bool horizontal}) {
  final forward = horizontal ? LogicalKey.arrowRight : LogicalKey.arrowDown;
  final backward = horizontal ? LogicalKey.arrowLeft : LogicalKey.arrowUp;
  if (event.logicalKey == forward) {
    return 1;
  }
  if (event.logicalKey == backward) {
    return -1;
  }
  return null;
}

int _firstEnabledIndex<T>(List<ChoiceOption<T>> options) {
  for (var i = 0; i < options.length; i++) {
    if (!options[i].disabled) {
      return i;
    }
  }
  return -1;
}

int _initialHighlight<T>(List<ChoiceOption<T>> options, T? selected) {
  if (selected != null) {
    for (var i = 0; i < options.length; i++) {
      if (!options[i].disabled && options[i].value == selected) {
        return i;
      }
    }
  }
  return _firstEnabledIndex(options);
}

int _nextEnabledIndex<T>(
  List<ChoiceOption<T>> options,
  int current,
  int delta,
) {
  if (options.isEmpty) {
    return -1;
  }
  var index = current;
  for (var step = 0; step < options.length; step++) {
    index = (index + delta) % options.length;
    if (!options[index].disabled) {
      return index;
    }
  }
  return current.clamp(-1, options.length - 1);
}

String _optionText<T>(ChoiceOption<T> option) {
  final description = option.description;
  final suffix = option.disabled ? ' (unavailable)' : '';
  return description == null
      ? '${option.label}$suffix'
      : '${option.label} — $description$suffix';
}

String _labelFor<T>(List<ChoiceOption<T>> options, T value) {
  for (final option in options) {
    if (option.value == value) {
      return option.label;
    }
  }
  return value.toString();
}

List<String> _labelsFor<T>(List<ChoiceOption<T>> options, Iterable<T> values) {
  return [for (final value in values) _labelFor(options, value)];
}

Component _optionLine<T>(
  TuiThemeData theme,
  bool highlighted,
  String text, {
  bool disabled = false,
}) {
  return Text(
    '${highlighted ? '>' : ' '} $text',
    style: TextStyle(
      color: disabled
          ? theme.outline
          : highlighted
          ? theme.onPrimary
          : theme.onSurface,
      backgroundColor: highlighted ? theme.primary : null,
      fontWeight: highlighted ? FontWeight.bold : FontWeight.normal,
    ),
  );
}

List<Component> _spaced(List<Component> children) {
  if (children.length < 2) {
    return children;
  }
  return [
    for (var i = 0; i < children.length; i++) ...[
      if (i > 0) const SizedBox(width: 1),
      children[i],
    ],
  ];
}
