import 'package:nocterm/nocterm.dart';

import 'form_controller.dart';
import 'form_scope.dart';

/// A focusable form action such as Submit, Next, or Back.
///
/// Actions participate in the same controller-managed traversal order as
/// fields but never contribute answer entries to the submission map.
/// Enter or Space activates the action. Actions work standalone when no
/// form exists.
class FormAction extends StatefulComponent {
  const FormAction({
    super.key,
    required this.label,
    required this.onActivated,
    this.primary = false,
    this.standaloneFocused = true,
    this.focusableWhen,
  });

  /// The visible text of the action.
  final String label;

  /// Invoked when the user activates the action with Enter or Space.
  final void Function() onActivated;

  /// Whether the action is rendered as the primary action.
  final bool primary;

  /// Whether the action is keyboard-focused when used outside any form.
  final bool standaloneFocused;

  final bool Function()? focusableWhen;

  @override
  State<FormAction> createState() => _FormActionState();
}

class _FormActionState extends State<FormAction> {
  FormController? _controller;
  int? _token;
  int? _pageIndex;

  bool get _focused {
    final controller = _controller;
    final token = _token;
    if (controller == null || token == null) {
      return component.standaloneFocused;
    }
    return controller.isFocused(token);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = FormScope.maybeOf(context);
    final pageIndex = FormPageScope.maybeOf(context)?.index;
    if (controller == _controller && pageIndex == _pageIndex) {
      return;
    }
    _unregister();
    _controller = controller;
    _pageIndex = pageIndex;
    if (controller != null) {
      _token = controller.registerAction(
        pageIndex: pageIndex,
        focusableWhen: component.focusableWhen,
      );
      controller.addListener(_handleControllerChange);
    }
  }

  @override
  void dispose() {
    _unregister();
    super.dispose();
  }

  void _unregister() {
    final controller = _controller;
    final token = _token;
    if (controller != null && token != null) {
      controller.removeListener(_handleControllerChange);
      controller.unregister(token);
    }
    _controller = null;
    _token = null;
  }

  void _handleControllerChange() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final focused = _focused;
    return Focusable(
      focused: focused,
      onKeyEvent: (event) {
        if (event.logicalKey == LogicalKey.enter ||
            event.logicalKey == LogicalKey.space) {
          component.onActivated();
          return true;
        }
        return false;
      },
      child: Text(
        '[ ${component.label} ]',
        style: TextStyle(
          color: focused
              ? (component.primary ? theme.onPrimary : theme.primary)
              : theme.onSurface,
          backgroundColor: focused && component.primary ? theme.primary : null,
          fontWeight: focused ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }
}
