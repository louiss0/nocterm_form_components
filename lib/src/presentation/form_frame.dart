import 'package:nocterm/nocterm.dart';

/// Optional visual container for a form.
///
/// The frame arranges its optional title and introduction, [body], and
/// [actions] in one vertical scroll area. Actions are intentionally inside
/// that area rather than pinned outside it. The frame is presentational
/// only: it registers no answers, performs no validation, and adds no Tab
/// stops. Interactive form children keep their ordinary behavior.
///
/// Scrolling uses the surrounding layout's bounded height when one exists.
/// Supply [scrollController] to control or observe scrolling from app code.
class FormFrame extends StatelessComponent {
  const FormFrame({
    super.key,
    required this.body,
    this.title,
    this.introduction,
    this.actions = const [],
    this.scrollController,
    this.scrollable = true,
    this.bordered = true,
    this.decoration,
    this.padding = const EdgeInsets.symmetric(horizontal: 1),
    this.width,
  });

  /// The main form content.
  final Component body;

  /// Optional visible form title.
  final String? title;

  /// Optional explanatory text shown below the title.
  final String? introduction;

  /// Optional action presentation below the body.
  ///
  /// Each item is placed on its own line in the shared scroll area. Pass a
  /// single row component when horizontal action arrangement is desired.
  final List<Component> actions;

  /// Controller for the frame's vertical scroll area.
  final ScrollController? scrollController;

  /// Whether the frame clips and scrolls content that exceeds its height.
  final bool scrollable;

  /// Whether to use the plain bordered default frame.
  final bool bordered;

  /// Optional replacement decoration. When supplied, it takes precedence
  /// over the default created for [bordered].
  final BoxDecoration? decoration;

  /// Padding inside the frame.
  final EdgeInsets padding;

  /// Optional fixed frame width.
  final double? width;

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    return Container(
      width: width,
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
      child: LayoutBuilder(
        builder: (context, constraints) {
          final content = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title != null)
                Text(
                  title!,
                  style: TextStyle(
                    color: theme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              if (introduction != null)
                Text(introduction!, style: TextStyle(color: theme.onSurface)),
              if (title != null || introduction != null)
                const SizedBox(height: 1),
              body,
              if (actions.isNotEmpty) ...[
                const SizedBox(height: 1),
                ...actions,
              ],
            ],
          );

          final boundedContent = constraints.maxWidth.isFinite
              ? ConstrainedBox(
                  constraints: BoxConstraints(minWidth: constraints.maxWidth),
                  child: content,
                )
              : content;

          if (!scrollable) {
            return boundedContent;
          }
          return SingleChildScrollView(
            controller: scrollController,
            child: boundedContent,
          );
        },
      ),
    );
  }
}
