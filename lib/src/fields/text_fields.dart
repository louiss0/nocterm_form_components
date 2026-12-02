/// Text-like field components.
///
/// These components wrap Nocterm's text editor in the form-field contract:
/// each owns its editing state, renders its label by default, preserves the
/// exact current text as its answer, and works both standalone and inside a
/// form. They intentionally do not validate or normalize input.
library;

import 'package:nocterm/nocterm.dart';

import '../core/field_shell.dart';
import '../core/form_field.dart';

/// A presentational suggestion for a [SuggestedTextInput].
///
/// [label] is what the user sees and what typed text is matched against.
/// When accepted, [value] is inserted instead when one was supplied;
/// otherwise the label itself is inserted. Accepting a suggestion never
/// constrains later edits: the answer remains free text.
class TextSuggestion {
  const TextSuggestion({required this.label, this.value});

  /// The visible suggestion text.
  final String label;

  /// The app-supplied value inserted on acceptance, or null to insert [label].
  final String? value;

  /// The text inserted when this suggestion is accepted.
  String get insertionValue => value ?? label;
}

/// Shared configuration for the text-like catalog components.
abstract class _TextInputBase extends StatefulFormField {
  const _TextInputBase({
    super.key,
    required super.label,
    super.standaloneFocused,
    this.initialValue = '',
    this.placeholder,
    this.width = 38,
    this.maxLines,
    this.obscureText = false,
    this.obscuringCharacter = '•',
  }) : assert(maxLines == null || maxLines > 0),
       assert(width > 0);

  /// The initial text used to seed the independently owned editing state.
  final String initialValue;

  /// Placeholder text shown while the editor is empty.
  final String? placeholder;

  /// The editor width in terminal cells, including its border and padding.
  final double width;

  /// The maximum number of lines, or null for an unlimited multiline editor.
  final int? maxLines;

  /// Whether the editor masks the displayed text.
  final bool obscureText;

  /// The display mask used when [obscureText] is true.
  final String obscuringCharacter;
}

/// A standalone single-line text field.
///
/// The exact typed string is the answer, including whitespace and malformed
/// or unfinished input. Plain Enter is consumed by the editor and does not
/// activate form actions.
class TextInput extends _TextInputBase {
  const TextInput({
    super.key,
    required super.label,
    super.standaloneFocused,
    super.initialValue,
    super.placeholder,
    super.width,
  }) : super(maxLines: 1);

  @override
  State createState() => TextInputState<TextInput>();
}

/// A standalone multiline text field.
///
/// Plain Enter inserts a newline rather than submitting, changing pages, or
/// activating a form action. Embedded newlines are preserved exactly in the
/// answer.
class MultilineTextInput extends _TextInputBase {
  const MultilineTextInput({
    super.key,
    required super.label,
    super.standaloneFocused,
    super.initialValue,
    super.placeholder,
    super.width,
    super.maxLines = 3,
  });

  @override
  State createState() => TextInputState<MultilineTextInput>();
}

/// A semantic single-line search field.
///
/// Search preserves exact free text. As a small editing affordance, Ctrl+U
/// clears the current search text.
class SearchInput extends _TextInputBase {
  const SearchInput({
    super.key,
    required super.label,
    super.standaloneFocused,
    super.initialValue,
    super.placeholder,
    super.width,
  }) : super(maxLines: 1);

  @override
  State createState() => TextInputState<SearchInput>();
}

/// A semantic single-line email field.
///
/// Nocterm Form Components v1 is not a validation framework: this component
/// preserves exactly what was typed and leaves address validation to the
/// consuming application.
class EmailInput extends _TextInputBase {
  const EmailInput({
    super.key,
    required super.label,
    super.standaloneFocused,
    super.initialValue,
    super.placeholder,
    super.width,
  }) : super(maxLines: 1);

  @override
  State createState() => TextInputState<EmailInput>();
}

/// A semantic single-line URL field.
///
/// The exact typed text is emitted without validation or normalization.
class UrlInput extends _TextInputBase {
  const UrlInput({
    super.key,
    required super.label,
    super.standaloneFocused,
    super.initialValue,
    super.placeholder,
    super.width,
  }) : super(maxLines: 1);

  @override
  State createState() => TextInputState<UrlInput>();
}

/// A semantic single-line telephone field.
///
/// The exact typed text is emitted without validation or normalization.
class TelephoneInput extends _TextInputBase {
  const TelephoneInput({
    super.key,
    required super.label,
    super.standaloneFocused,
    super.initialValue,
    super.placeholder,
    super.width,
  }) : super(maxLines: 1);

  @override
  State createState() => TextInputState<TelephoneInput>();
}

/// A masked single-line password field.
///
/// Masking is display-only. The exact password string remains the answer so
/// the consuming application can perform its own authentication or storage
/// behavior. This component does not provide encryption, secure storage,
/// confirmation pairing, strength measurement, or reveal behavior.
class PasswordInput extends _TextInputBase {
  const PasswordInput({
    super.key,
    required super.label,
    super.standaloneFocused,
    super.initialValue,
    super.placeholder,
    super.width,
    super.obscuringCharacter,
  }) : super(maxLines: 1, obscureText: true);

  @override
  State createState() => TextInputState<PasswordInput>();
}

/// A free-text single-line field with inline suggestions.
///
/// Suggestions are hints, not a hidden choice constraint. Matching labels
/// appear beneath the focused editor, Arrow Up/Down moves the highlight,
/// plain Enter accepts a highlighted suggestion, and Escape dismisses the
/// list until the text changes or an arrow key reopens it. Users can still
/// submit arbitrary text that matches no suggestion.
class SuggestedTextInput extends _TextInputBase {
  const SuggestedTextInput({
    super.key,
    required super.label,
    super.standaloneFocused,
    super.initialValue,
    super.placeholder,
    super.width,
    this.suggestions = const [],
  }) : super(maxLines: 1);

  /// The suggestion hints matched by their visible labels.
  final List<TextSuggestion> suggestions;

  @override
  State createState() => TextInputState<SuggestedTextInput>();
}

/// The state shared by all text-like catalog components.
///
/// Exposes the current exact text through [text], [value], and [readValue].
/// Because the controller is owned here, changing the component's initial
/// value in a later rebuild does not control or overwrite this state.
class TextInputState<T extends StatefulFormField> extends FormFieldState<T> {
  late final TextEditingController _controller;
  late String _lastText;
  var _suggestionIndex = -1;
  var _suggestionsSuppressed = false;

  _TextInputBase get _input => component as _TextInputBase;

  /// The exact current text owned by this field.
  String get text => _controller.text;

  /// The exact current answer value.
  String get value => text;

  /// The controller owned by this field.
  ///
  /// This is exposed for advanced embedding and tests. Prefer [text] or form
  /// aggregation for ordinary answer access; do not replace the controller.
  TextEditingController get controller => _controller;

  @override
  Object? readValue() => text;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _input.initialValue);
    _lastText = _controller.text;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final focused = isFocused;
    final input = _input;
    final editor = TextField(
      controller: _controller,
      focused: focused,
      obscureText: input.obscureText,
      obscuringCharacter: input.obscuringCharacter,
      maxLines: input.maxLines,
      width: input.width,
      placeholder: input.placeholder,
      placeholderStyle: TextStyle(color: theme.outline),
      style: TextStyle(color: theme.onSurface),
      cursorColor: theme.primary,
      selectionColor: theme.selectionColor,
      onChanged: _handleTextChanged,
      onKeyEvent: _handleEditorKey,
      onPaste: input.maxLines == 1 ? _rejectPasteContainingNewline : null,
      decoration: InputDecoration(
        border: BoxBorder.all(
          color: theme.outlineVariant,
          style: BoxBorderStyle.rounded,
        ),
        focusedBorder: BoxBorder.all(
          color: theme.primary,
          style: BoxBorderStyle.bold,
        ),
        fillColor: focused ? theme.selectionColor : theme.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 1),
      ),
    );

    return FieldShell(
      label: component.label,
      focused: focused,
      child: _buildBody(context, editor, focused),
    );
  }

  Component _buildBody(BuildContext context, Component editor, bool focused) {
    final input = component;
    if (input is! SuggestedTextInput) {
      return editor;
    }

    final matches = _matchingSuggestions(input);
    final visible = focused && !_suggestionsSuppressed && matches.isNotEmpty;
    if (!visible) {
      return editor;
    }

    final theme = TuiTheme.of(context);
    final highlight = _suggestionIndex < matches.length ? _suggestionIndex : -1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        editor,
        for (var i = 0; i < matches.length; i++)
          Text(
            '${i == highlight ? '>' : ' '} ${matches[i].label}',
            style: TextStyle(
              color: i == highlight ? theme.primary : theme.outline,
              backgroundColor: i == highlight ? theme.selectionColor : null,
              fontWeight: i == highlight ? FontWeight.bold : FontWeight.normal,
            ),
          ),
      ],
    );
  }

  List<TextSuggestion> _matchingSuggestions(SuggestedTextInput input) {
    final query = _controller.text.toLowerCase();
    return [
      for (final suggestion in input.suggestions)
        if (suggestion.label.toLowerCase().startsWith(query)) suggestion,
    ];
  }

  void _handleTextChanged(String value) {
    if (value != _lastText) {
      _lastText = value;
      _suggestionIndex = -1;
      _suggestionsSuppressed = false;
    }
    if (mounted) {
      setState(() {});
    }
  }

  bool _rejectPasteContainingNewline(String pastedText) {
    return pastedText.contains('\n') || pastedText.contains('\r');
  }

  bool _handleEditorKey(KeyboardEvent event) {
    if (_handleSuggestionKey(event)) {
      return true;
    }

    if (_input is SearchInput && event.matches(LogicalKey.keyU, ctrl: true)) {
      _controller.text = '';
      _controller.selection = const TextSelection.collapsed(offset: 0);
      return true;
    }

    final plainEnter =
        event.logicalKey == LogicalKey.enter &&
        !event.isShiftPressed &&
        !event.isControlPressed &&
        !event.isAltPressed;
    if (plainEnter) {
      if (_input.maxLines != 1) {
        _insertNewlineAtSelection();
      }
      return true;
    }

    return false;
  }

  bool _handleSuggestionKey(KeyboardEvent event) {
    final input = component;
    if (input is! SuggestedTextInput) {
      return false;
    }

    final matches = _matchingSuggestions(input);
    final key = event.logicalKey;
    final plainEnter =
        key == LogicalKey.enter &&
        !event.isShiftPressed &&
        !event.isControlPressed &&
        !event.isAltPressed;

    if ((key == LogicalKey.arrowDown || key == LogicalKey.arrowUp) &&
        matches.isNotEmpty) {
      setState(() {
        _suggestionsSuppressed = false;
        if (_suggestionIndex < 0 || _suggestionIndex >= matches.length) {
          _suggestionIndex = key == LogicalKey.arrowDown
              ? 0
              : matches.length - 1;
        } else if (key == LogicalKey.arrowDown) {
          _suggestionIndex = (_suggestionIndex + 1) % matches.length;
        } else {
          _suggestionIndex =
              (_suggestionIndex - 1 + matches.length) % matches.length;
        }
      });
      return true;
    }

    if (plainEnter &&
        !_suggestionsSuppressed &&
        _suggestionIndex >= 0 &&
        _suggestionIndex < matches.length) {
      final accepted = matches[_suggestionIndex].insertionValue;
      _controller.text = accepted;
      _controller.selection = TextSelection.collapsed(offset: accepted.length);
      setState(() {
        _lastText = accepted;
        _suggestionIndex = -1;
        _suggestionsSuppressed = true;
      });
      return true;
    }

    if (key == LogicalKey.escape &&
        !_suggestionsSuppressed &&
        matches.isNotEmpty) {
      setState(() {
        _suggestionIndex = -1;
        _suggestionsSuppressed = true;
      });
      return true;
    }

    return false;
  }

  void _insertNewlineAtSelection() {
    final text = _controller.text;
    final selection = _controller.selection;
    final maxLines = _input.maxLines;

    if (maxLines != null && maxLines > 1) {
      final currentLines = text.split('\n').length;
      if (currentLines + 1 > maxLines) {
        return;
      }
    }

    final start = _clampOffset(selection.start, text.length);
    final end = _clampOffset(selection.end, text.length);
    final extent = _clampOffset(selection.extentOffset, text.length);
    final collapsed = start == end;

    final String newText;
    final int newOffset;
    if (!collapsed) {
      newText = '${text.substring(0, start)}\n${text.substring(end)}';
      newOffset = start + 1;
    } else {
      newText = '${text.substring(0, extent)}\n${text.substring(extent)}';
      newOffset = extent + 1;
    }

    _controller.text = newText;
    _controller.selection = TextSelection.collapsed(offset: newOffset);
  }

  static int _clampOffset(int offset, int length) {
    if (offset < 0) {
      return 0;
    }
    if (offset > length) {
      return length;
    }
    return offset;
  }
}
