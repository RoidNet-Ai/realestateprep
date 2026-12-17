import 'package:material_ui/material_ui.dart';

import '../models/question.dart';

/// English-only explanations for this app (owner decision 2026-12-17).
/// The explanation stored on the question is shown as-is.
class ExplanationText extends StatelessWidget {
  const ExplanationText(this.question, {super.key, this.style});
  final Question question;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Text(question.explanation, style: style);
  }
}
