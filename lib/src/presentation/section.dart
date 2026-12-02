import 'package:nocterm/nocterm.dart';

/// Visual grouping for related form content.
///
/// A section may have a title and description and can be used on a single
/// screen or within a page. It introduces no draft, validation scope,
/// answer entry, or Tab stop; any fields placed in [children] keep their
/// own normal form behavior.
class FormSection extends StatelessComponent {
  const FormSection({
    super.key,
    this.title,
    this.description,
    this.children = const [],
    this.bordered = true,
    this.decoration,
    this.padding = const EdgeInsets.symmetric(horizontal: 1),
  });

  /// Optional visible section title.
  final String? title;

  /// Optional explanatory text shown below the title.
  final String? description;

  /// The grouped content.
  final List<Component> children;

  /// Whether to use the plain bordered default visual grouping.
  final bool bordered;

  /// Optional replacement decoration. When supplied, it takes precedence
  /// over the default created for [bordered].
  final BoxDecoration? decoration;

  /// Padding inside the visual grouping.
  final EdgeInsets padding;

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final title = this.title;
    final description = this.description;
    return Container(
      margin: const EdgeInsets.only(bottom: 1),
      decoration:
          decoration ??
          (bordered
              ? BoxDecoration(
                  color: theme.surface,
                  border: BoxBorder.all(
                    color: theme.outlineVariant,
                    style: BoxBorderStyle.rounded,
                  ),
                )
              : null),
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null)
            Text(
              title,
              style: TextStyle(
                color: theme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          if (description != null)
            Text(description, style: TextStyle(color: theme.outline)),
          if ((title != null || description != null) && children.isNotEmpty)
            const SizedBox(height: 1),
          ...children,
        ],
      ),
    );
  }
}
