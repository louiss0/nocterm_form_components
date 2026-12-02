import 'package:nocterm/nocterm.dart';

import 'form_controller.dart';

/// Exposes a [FormController] to descendant field and action components.
///
/// Fields and actions look up the nearest [FormScope] to register their
/// value readers and participate in controller-managed focus traversal.
/// Components work standalone when no scope is present.
class FormScope extends InheritedComponent {
  const FormScope({
    super.key,
    required this.controller,
    required super.child,
  });

  /// The controller coordinating this form subtree.
  final FormController controller;

  /// Returns the controller of the nearest enclosing [FormScope], or null
  /// when the component is not inside a form.
  static FormController? maybeOf(BuildContext context) {
    return context.dependOnInheritedComponentOfExactType<FormScope>()?.controller;
  }

  /// Returns the controller of the nearest enclosing [FormScope].
  ///
  /// Throws when no form scope exists; use [maybeOf] when standalone use
  /// is supported.
  static FormController of(BuildContext context) {
    final controller = maybeOf(context);
    if (controller == null) {
      throw StateError('No FormScope found in the component tree');
    }
    return controller;
  }

  @override
  bool updateShouldNotify(FormScope oldComponent) {
    return controller != oldComponent.controller;
  }
}

/// Exposes page index and activity to descendants of a paginated form page.
///
/// Every page of a paginated form stays mounted for its whole lifetime.
/// Inactive pages are invisible, unfocusable, and unreachable; the scope
/// tells participants which page they belong to so the controller can skip
/// them during traversal while their state is retained.
class FormPageScope extends InheritedComponent {
  const FormPageScope({
    super.key,
    required this.index,
    required this.isActive,
    required super.child,
  });

  /// The zero-based index of this page within the paginated form.
  final int index;

  /// Whether this page is the currently active page.
  final bool isActive;

  /// Returns the nearest enclosing [FormPageScope], or null when the
  /// component is not inside a paginated page.
  static FormPageScope? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedComponentOfExactType<FormPageScope>();
  }

  @override
  bool updateShouldNotify(FormPageScope oldComponent) {
    return index != oldComponent.index || isActive != oldComponent.isActive;
  }
}
