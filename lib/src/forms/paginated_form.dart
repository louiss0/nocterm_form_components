import 'package:nocterm/nocterm.dart';

import '../core/form_action.dart';
import '../core/form_controller.dart';
import '../core/form_scope.dart';

/// One fixed page of a [PaginatedForm].
class FormPage {
  const FormPage({
    required this.title,
    required this.children,
  });

  /// The visible page title.
  final String title;

  /// The page body, typically field components in display order.
  final List<Component> children;
}

/// A form that presents a fixed sequence of pages one at a time.
///
/// Every page stays mounted for the form's whole lifetime so component
/// state survives page changes. Inactive pages are zero-sized and clipped:
/// invisible, unfocusable, and unreachable during traversal, while their
/// values remain part of the form's aggregate state. Back moves one page
/// backward and is unavailable on the first page; Next moves one page
/// forward; Submit is available on the final page and emits values from
/// every page, including pages the user never visited. Page changes never
/// validate, clear, emit, or transform values.
class PaginatedForm extends StatefulComponent {
  const PaginatedForm({
    super.key,
    required this.pages,
    required this.onSubmit,
    this.submitLabel = 'Submit',
    this.backLabel = '< Back',
    this.nextLabel = 'Next >',
    this.controller,
  });

  /// The fixed page sequence in presentation order.
  final List<FormPage> pages;

  /// Called with the fixed label-keyed submission map when Submit is
  /// activated on the final page.
  final void Function(Map<String, Object?> values) onSubmit;

  /// The visible label of the submit action.
  final String submitLabel;

  /// The visible label of the back action.
  final String backLabel;

  /// The visible label of the next action.
  final String nextLabel;

  /// An externally owned controller. When omitted the form creates and
  /// owns one.
  final FormController? controller;

  @override
  State<PaginatedForm> createState() => _PaginatedFormState();
}

class _PaginatedFormState extends State<PaginatedForm> {
  late final FormController _controller =
      component.controller ?? FormController();

  var _pageIndex = 0;

  bool get _isFirstPage => _pageIndex == 0;
  bool get _isLastPage => _pageIndex == component.pages.length - 1;

  void _goToPage(int index) {
    setState(() {
      _pageIndex = index.clamp(0, component.pages.length - 1);
    });
    _controller.setActivePage(_pageIndex);
  }

  void _submit() {
    component.onSubmit(_controller.snapshot());
  }

  bool _handleRootKey(KeyboardEvent event) {
    if (event.logicalKey == LogicalKey.tab) {
      _controller.moveFocus(event.isShiftPressed ? -1 : 1);
      return true;
    }
    return false;
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final pages = component.pages;
    return FormScope(
      controller: _controller,
      child: Focusable(
        focused: true,
        onKeyEvent: _handleRootKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Step ${_pageIndex + 1}/${pages.length}: '
              '${pages[_pageIndex].title}',
              style: TextStyle(
                color: theme.secondary,
                fontWeight: FontWeight.bold,
              ),
            ),
            for (var i = 0; i < pages.length; i++) _page(i, pages[i]),
            Row(
              children: [
                if (!_isFirstPage) ...[
                  FormAction(
                    label: component.backLabel,
                    onActivated: () => _goToPage(_pageIndex - 1),
                  ),
                  const SizedBox(width: 1),
                ],
                if (_isLastPage)
                  FormAction(
                    label: component.submitLabel,
                    primary: true,
                    onActivated: _submit,
                  )
                else
                  FormAction(
                    label: component.nextLabel,
                    primary: true,
                    onActivated: () => _goToPage(_pageIndex + 1),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Component _page(int index, FormPage page) {
    final active = index == _pageIndex;
    return SizedBox(
      width: active ? null : 0,
      height: active ? null : 0,
      child: ClipRect(
        child: FormPageScope(
          index: index,
          isActive: active,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: page.children,
          ),
        ),
      ),
    );
  }
}
