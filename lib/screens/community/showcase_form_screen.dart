import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/showcase.dart';
import '../../repositories/data_exception.dart';
import '../../state/showcase_provider.dart';
import '../../utils/validators.dart';
import '../../widgets/community_tags.dart';
import '../../widgets/form/form_scaffold.dart';
import '../../widgets/form/form_section.dart';
import '../../widgets/form/image_link_field.dart';
import '../../widgets/form/labeled_text_field.dart';
import 'community_widgets.dart';
import '../../widgets/feedback_snack_bar.dart';

/// Form for posting a new Student Showcase project, or editing one of the
/// signed-in student's projects when [showcase] is given.
///
/// Saves through [ShowcaseProvider]; the lists update by themselves.
class ShowcaseFormScreen extends StatefulWidget {
  const ShowcaseFormScreen({super.key, this.showcase});

  /// The project to edit, or null to post a new one.
  final Showcase? showcase;

  /// Opens the form with the Campusly palette.
  static Future<void> open(BuildContext context, {Showcase? showcase}) =>
      pushCommunityScreen<void>(
        context,
        ShowcaseFormScreen(showcase: showcase),
      );

  @override
  State<ShowcaseFormScreen> createState() => _ShowcaseFormScreenState();
}

class _ShowcaseFormScreenState extends State<ShowcaseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _tags;
  late final TextEditingController _projectUrl;
  late final TextEditingController _imageUrl;

  bool _isSaving = false;
  String? _errorMessage;

  bool get _isEditing => widget.showcase != null;

  @override
  void initState() {
    super.initState();
    final showcase = widget.showcase;
    _title = TextEditingController(text: showcase?.title);
    _description = TextEditingController(text: showcase?.description);
    _tags = TextEditingController(text: showcase?.tags.join(', '));
    _projectUrl = TextEditingController(text: showcase?.projectUrl);
    _imageUrl = TextEditingController(text: showcase?.imageUrl);
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _tags.dispose();
    _projectUrl.dispose();
    _imageUrl.dispose();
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

    final provider = context.read<ShowcaseProvider>();
    final tags = parseCommaList(_tags.text);
    try {
      final original = widget.showcase;
      if (original == null) {
        await provider.createShowcase(
          title: _title.text,
          description: _description.text,
          tags: tags,
          projectUrl: _projectUrl.text,
          imageUrl: _imageUrl.text,
        );
      } else {
        // An empty link removes it, see Showcase.copyWith.
        await provider.updateShowcase(
          original.copyWith(
            title: _title.text,
            description: _description.text,
            tags: tags,
            projectUrl: _projectUrl.text.trim(),
            imageUrl: _imageUrl.text.trim(),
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
      _isEditing ? 'Project updated.' : 'Project shared with the community.',
      kind: FeedbackKind.success,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return FormScaffold(
      title: _isEditing ? 'Edit Project' : 'Share a Project',
      intro: 'All fields are required unless marked optional.',
      formKey: _formKey,
      submitLabel: _isEditing ? 'Save Changes' : 'Share Project',
      onSubmit: _save,
      isSaving: _isSaving,
      errorMessage: _errorMessage,
      fields: [
        FormSection(
          title: 'Project',
          first: true,
          children: [
            LabeledTextField(
              label: 'Project Title',
              controller: _title,
              hintText: 'e.g. Campus Navigation App',
              textInputAction: TextInputAction.next,
              validator: (value) => Validators.length(
                value,
                'Project title',
                min: 3,
                max: Showcase.titleMaxLength,
              ),
            ),
            LabeledTextField(
              label: 'Description',
              controller: _description,
              hintText: 'What did you build, and how?',
              // Starts compact and grows with the text.
              minLines: 3,
              maxLines: 8,
              keyboardType: TextInputType.multiline,
              validator: (value) => Validators.length(
                value,
                'Description',
                min: 10,
                max: Showcase.descriptionMaxLength,
              ),
            ),
            LabeledTextField(
              label: 'Tags (optional)',
              controller: _tags,
              hintText: 'Flutter, Firebase, UI design',
              textInputAction: TextInputAction.next,
              validator: commaListValidator(
                'Tags',
                maxItems: Showcase.maxTags,
                maxLength: Showcase.tagMaxLength,
              ),
            ),
          ],
        ),
        FormSection(
          title: 'Link and image',
          children: [
            LabeledTextField(
              label: 'Project Link (optional)',
              controller: _projectUrl,
              hintText: 'https://github.com/...',
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.next,
              validator: optionalLinkValidator(
                maxLength: Showcase.urlMaxLength,
              ),
            ),
            ImageLinkField(
              controller: _imageUrl,
              label: 'Project Image URL (optional)',
              validator: optionalLinkValidator(
                maxLength: Showcase.urlMaxLength,
              ),
              fallback: const ProjectImageFallback(),
              aspectRatio: ProjectImage.aspectRatio,
              previewLabel: 'Project image preview',
              emptyMessage:
                  'Without an image, your project shows a light bulb tile.',
              loadedMessage: 'Shown on your project card.',
              brokenMessage:
                  'Check the link. Until it works, your project shows a light '
                  'bulb tile.',
            ),
          ],
        ),
      ],
    );
  }
}
