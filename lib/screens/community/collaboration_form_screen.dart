import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/collaboration.dart';
import '../../repositories/data_exception.dart';
import '../../state/collaboration_provider.dart';
import '../../utils/validators.dart';
import '../../widgets/form/form_scaffold.dart';
import '../../widgets/form/form_section.dart';
import '../../widgets/form/labeled_text_field.dart';
import 'community_widgets.dart';
import '../../widgets/feedback_snack_bar.dart';

/// Form for posting a Project Collaboration idea, or editing one of the
/// signed-in student's ideas when [collaboration] is given.
///
/// Saves through [CollaborationProvider]; the lists update by themselves.
class CollaborationFormScreen extends StatefulWidget {
  const CollaborationFormScreen({super.key, this.collaboration});

  /// The idea to edit, or null to post a new one.
  final Collaboration? collaboration;

  /// Opens the form with the Campusly palette.
  static Future<void> open(
    BuildContext context, {
    Collaboration? collaboration,
  }) => pushCommunityScreen<void>(
    context,
    CollaborationFormScreen(collaboration: collaboration),
  );

  @override
  State<CollaborationFormScreen> createState() =>
      _CollaborationFormScreenState();
}

class _CollaborationFormScreenState extends State<CollaborationFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _skills;
  late int _maxCollaborators;

  bool _isSaving = false;
  String? _errorMessage;

  bool get _isEditing => widget.collaboration != null;

  /// The limit can't drop below the teammates already accepted.
  int get _minCollaborators {
    final accepted = widget.collaboration?.collaboratorIds.length ?? 0;
    return accepted < 1 ? 1 : accepted;
  }

  @override
  void initState() {
    super.initState();
    final collaboration = widget.collaboration;
    _title = TextEditingController(text: collaboration?.title);
    _description = TextEditingController(text: collaboration?.description);
    _skills = TextEditingController(text: collaboration?.skills.join(', '));
    final initial = collaboration?.maxCollaborators ?? 2;
    _maxCollaborators = initial < _minCollaborators
        ? _minCollaborators
        : initial;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _skills.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    // A second tap can arrive before the button shows that it is busy.
    if (_isSaving) return;
    setState(() => _errorMessage = null);
    if (!_formKey.currentState!.validate()) {
      showFeedback(
        context,
        'Please fix the errors above.',
        kind: FeedbackKind.warning,
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);

    final provider = context.read<CollaborationProvider>();
    final skills = parseCommaList(_skills.text);
    try {
      final original = widget.collaboration;
      if (original == null) {
        await provider.createCollaboration(
          title: _title.text,
          description: _description.text,
          skills: skills,
          maxCollaborators: _maxCollaborators,
        );
      } else {
        await provider.updateCollaboration(
          original.copyWith(
            title: _title.text,
            description: _description.text,
            skills: skills,
            maxCollaborators: _maxCollaborators,
          ),
        );
      }
    } on DataException catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorMessage = e.message;
        });
      }
      return;
    }
    if (!mounted) return;
    showFeedback(
      context,
      _isEditing ? 'Collaboration updated.' : 'Collaboration posted.',
      kind: FeedbackKind.success,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return FormScaffold(
      title: _isEditing ? 'Edit Collaboration' : 'Find Teammates',
      intro: 'All fields are required.',
      formKey: _formKey,
      submitLabel: _isEditing ? 'Save Changes' : 'Post Collaboration',
      onSubmit: _save,
      isSaving: _isSaving,
      errorMessage: _errorMessage,
      fields: [
        FormSection(
          title: 'Idea',
          first: true,
          children: [
            LabeledTextField(
              label: 'Project Idea',
              controller: _title,
              hintText: 'e.g. Study group matching app',
              textInputAction: TextInputAction.next,
              validator: (value) => Validators.length(
                value,
                'Project idea',
                min: 3,
                max: Collaboration.titleMaxLength,
              ),
            ),
            LabeledTextField(
              label: 'Description',
              controller: _description,
              hintText:
                  'What is the project about, and what will teammates do?',
              // Starts compact and grows with the text.
              minLines: 3,
              maxLines: 8,
              keyboardType: TextInputType.multiline,
              validator: (value) => Validators.length(
                value,
                'Description',
                min: 10,
                max: Collaboration.descriptionMaxLength,
              ),
            ),
          ],
        ),
        FormSection(
          title: 'Team',
          children: [
            LabeledTextField(
              label: 'Skills Needed',
              controller: _skills,
              hintText: 'Flutter, UI design, Python',
              textInputAction: TextInputAction.done,
              validator: commaListValidator(
                'Skills',
                maxItems: Collaboration.maxSkills,
                maxLength: Collaboration.skillMaxLength,
                required: true,
              ),
            ),
            FieldLabel(
              label: 'Teammates Needed',
              child: DropdownButtonFormField<int>(
                initialValue: _maxCollaborators,
                // Fills the field, so large text shortens the label instead
                // of overflowing.
                isExpanded: true,
                decoration: campuslyInputDecoration(context),
                items: [
                  for (
                    var count = _minCollaborators;
                    count <= Collaboration.collaboratorLimit;
                    count++
                  )
                    DropdownMenuItem(
                      value: count,
                      child: Text(
                        count == 1 ? '1 teammate' : '$count teammates',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: _isSaving
                    ? null
                    : (value) => setState(() => _maxCollaborators = value!),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
