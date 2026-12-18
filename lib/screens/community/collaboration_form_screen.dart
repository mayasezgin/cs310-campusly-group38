import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/collaboration.dart';
import '../../repositories/data_exception.dart';
import '../../state/collaboration_provider.dart';
import '../../utils/validators.dart';
import '../../widgets/form/labeled_text_field.dart';
import 'community_form_scaffold.dart';
import 'community_widgets.dart';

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
    setState(() => _errorMessage = null);
    if (!_formKey.currentState!.validate()) {
      showCommunitySnackBar(context, 'Please fix the errors above.');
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
    showCommunitySnackBar(
      context,
      _isEditing ? 'Collaboration updated.' : 'Collaboration posted.',
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return CommunityFormScaffold(
      title: _isEditing ? 'Edit Collaboration' : 'Find Teammates',
      eyebrow: _isEditing ? 'Update your idea' : 'Project collaboration',
      hint: 'Describe your idea and the skills you are looking for.',
      formKey: _formKey,
      submitLabel: _isEditing ? 'Save Changes' : 'Post Collaboration',
      onSubmit: _save,
      isSaving: _isSaving,
      errorMessage: _errorMessage,
      fields: [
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
          hintText: 'What is the project about, and what will teammates do?',
          maxLines: 5,
          keyboardType: TextInputType.multiline,
          validator: (value) => Validators.length(
            value,
            'Description',
            min: 10,
            max: Collaboration.descriptionMaxLength,
          ),
        ),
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
            decoration: campuslyInputDecoration(context),
            items: [
              for (
                var count = _minCollaborators;
                count <= Collaboration.collaboratorLimit;
                count++
              )
                DropdownMenuItem(
                  value: count,
                  child: Text(count == 1 ? '1 teammate' : '$count teammates'),
                ),
            ],
            onChanged: _isSaving
                ? null
                : (value) => setState(() => _maxCollaborators = value!),
          ),
        ),
      ],
    );
  }
}
