/// Reusable terminal form components built on Nocterm.
///
/// Field components own their editing and answer state. Forms are
/// composition plus aggregation: they read live component values by label
/// and emit one fixed map when the user activates Submit.
library;

export 'src/core/form_controller.dart';
export 'src/core/form_scope.dart';
export 'src/core/form_field.dart';
export 'src/core/form_action.dart';
export 'src/core/field_shell.dart';
export 'src/forms/single_form.dart';
export 'src/forms/paginated_form.dart';
export 'src/fields/text_fields.dart';
export 'src/fields/choice_fields.dart';
export 'src/fields/boolean_fields.dart';
export 'src/fields/numeric_fields.dart';
export 'src/fields/date_time_fields.dart';
export 'src/fields/file_fields.dart';
export 'src/fields/color_fields.dart';
export 'src/presentation/form_frame.dart';
export 'src/presentation/section.dart';
export 'src/presentation/field_text.dart';
export 'src/presentation/form_note.dart';
