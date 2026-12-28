import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/event.dart';
import '../../repositories/data_exception.dart';
import '../../state/club_auth_provider.dart';
import '../../state/event_provider.dart';
import '../../theme/app_spacing.dart';
import '../../theme/club_theme.dart';
import '../../utils/date_labels.dart';
import '../../utils/event_category_labels.dart';
import '../../utils/validators.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/event_poster.dart';
import '../../widgets/form/form_scaffold.dart';
import '../../widgets/form/form_section.dart';
import '../../widgets/form/image_link_field.dart';
import '../../widgets/form/labeled_text_field.dart';
import '../../widgets/feedback_snack_bar.dart';

/// Form that lets a club create a new event, or edit one of its events.
///
/// The event is saved to Firestore through [EventProvider], under the
/// signed-in club's Firebase UID. The Club Dashboard listens to the same
/// provider, so it shows the change without a manual refresh.
class AddEventScreen extends StatefulWidget {
  const AddEventScreen({super.key, this.event, this.now});

  static const routeName = '/club/add-event';

  /// How long typing in the image field must pause before the poster
  /// preview updates.
  static const previewDelay = ImageLinkField.previewDelay;

  /// The event to edit. Null to create a new event.
  final Event? event;

  /// Overrides the current time (used by tests).
  final DateTime Function()? now;

  @override
  State<AddEventScreen> createState() => _AddEventScreenState();
}

class _AddEventScreenState extends State<AddEventScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _dateController = TextEditingController();
  final _startController = TextEditingController();
  final _endController = TextEditingController();
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _imageUrlController = TextEditingController();

  DateTime? _date;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  EventCategory? _category;
  bool _isSaving = false;
  String? _errorMessage;

  bool get _isEditing => widget.event != null;

  DateTime get _now => widget.now?.call() ?? DateTime.now();

  DateTime get _today => DateTime(_now.year, _now.month, _now.day);

  @override
  void initState() {
    super.initState();
    final event = widget.event;
    if (event == null) return;
    // Fill the form with the event being edited.
    _titleController.text = event.title;
    _locationController.text = event.location;
    _descriptionController.text = event.description;
    _date = DateUtils.dateOnly(event.startAt);
    _startTime = TimeOfDay.fromDateTime(event.startAt);
    _endTime = TimeOfDay.fromDateTime(event.endAt);
    _category = event.category;
    _dateController.text = longDateLabel(_date!);
    _startController.text = timeLabel(_startTime!);
    _endController.text = timeLabel(_endTime!);
    _imageUrlController.text = event.imageUrl ?? '';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _dateController.dispose();
    _startController.dispose();
    _endController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  DateTime _combine(DateTime date, TimeOfDay time) =>
      DateTime(date.year, date.month, date.day, time.hour, time.minute);

  Future<void> _pickDate() async {
    final initial = _date ?? _today;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      // Past dates cannot be selected, except the date an edited event
      // already has.
      firstDate: initial.isBefore(_today) ? initial : _today,
      lastDate: _today.add(const Duration(days: 365)),
    );
    if (picked == null) return;
    setState(() {
      _date = picked;
      _dateController.text = longDateLabel(picked);
    });
  }

  Future<void> _pickTime({required bool isStart}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime:
          (isStart ? _startTime : _endTime) ??
          (isStart
              ? const TimeOfDay(hour: 16, minute: 0)
              : const TimeOfDay(hour: 18, minute: 0)),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startTime = picked;
        _startController.text = timeLabel(picked);
      } else {
        _endTime = picked;
        _endController.text = timeLabel(picked);
      }
    });
  }

  /// True when an edited event keeps its original start, so a club can
  /// still fix the title or description of an event that has started.
  bool get _keepsOriginalStart =>
      _isEditing &&
      _date != null &&
      _startTime != null &&
      _combine(_date!, _startTime!) == widget.event!.startAt;

  String? _validateDate(String? _) {
    if (_date == null) return 'Date is required.';
    if (_date!.isBefore(_today) && !_keepsOriginalStart) {
      return 'Date cannot be in the past.';
    }
    return null;
  }

  String? _validateStart(String? _) {
    if (_startTime == null) return 'Start time is required.';
    if (_date != null &&
        !_keepsOriginalStart &&
        !_combine(_date!, _startTime!).isAfter(_now)) {
      return 'Start time must be in the future.';
    }
    return null;
  }

  String? _validateEnd(String? _) {
    if (_endTime == null) return 'End time is required.';
    if (_startTime != null) {
      final start = _startTime!.hour * 60 + _startTime!.minute;
      final end = _endTime!.hour * 60 + _endTime!.minute;
      if (end <= start) return 'End time must be after start time.';
    }
    return null;
  }

  Future<void> _save() async {
    // A second tap can arrive before the button shows that it is busy.
    if (_isSaving) return;
    final messenger = ScaffoldMessenger.of(context);
    if (!_formKey.currentState!.validate()) {
      messenger.showFeedback(
        'Please fix the highlighted fields.',
        kind: FeedbackKind.warning,
      );
      return;
    }

    final account = context.read<ClubAuthProvider>().account;
    if (account == null) {
      setState(() => _errorMessage = 'Please log in again to save events.');
      return;
    }
    final events = context.read<EventProvider>();
    final event = Event(
      // Firestore creates the ID of a new event.
      id: widget.event?.id ?? '',
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      startAt: _combine(_date!, _startTime!),
      endAt: _combine(_date!, _endTime!),
      location: _locationController.text.trim(),
      category: _category!,
      organizerName: account.clubName,
      imagePathOrUrl: widget.event?.imagePathOrUrl,
      // Null when the field is empty, which removes an existing poster.
      imageUrl: Event.cleanImageUrl(_imageUrlController.text),
      ownerId: account.uid,
    );

    FocusScope.of(context).unfocus();
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      if (_isEditing) {
        await events.updateEvent(event);
      } else {
        await events.createEvent(event, ownerId: account.uid);
      }
    } on DataException catch (e) {
      if (mounted) setState(() => _errorMessage = e.message);
      return;
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
    if (!mounted) return;

    if (_isEditing) {
      messenger.showFeedback('Event updated.', kind: FeedbackKind.success);
    } else {
      await showConfirmationDialog(
        context,
        title: 'Event Created',
        message:
            '"${event.title}" has been published and is now visible '
            'to students.',
        buttonLabel: 'Back to Dashboard',
      );
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return FormScaffold(
      title: _isEditing ? 'Edit Event' : 'Create New Event',
      intro: 'All fields are required unless marked optional.',
      formKey: _formKey,
      submitLabel: _isEditing ? 'Save Changes' : 'Publish Event',
      onSubmit: _save,
      isSaving: _isSaving,
      errorMessage: _errorMessage,
      fields: [
        FormSection(
          title: 'Event details',
          first: true,
          children: [
            LabeledTextField(
              label: 'Event Title',
              controller: _titleController,
              hintText: 'Enter an event title',
              textInputAction: TextInputAction.next,
              validator: (value) =>
                  Validators.length(value, 'Event title', min: 3, max: 80),
            ),
            FieldLabel(
              label: 'Category',
              child: DropdownButtonFormField<EventCategory>(
                initialValue: _category,
                isExpanded: true,
                hint: const Text('Select a category'),
                decoration: campuslyInputDecoration(context),
                items: [
                  for (final category in EventCategory.values)
                    DropdownMenuItem(
                      value: category,
                      child: Row(
                        children: [
                          Container(
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              color: ClubPalette.category(category).background,
                              border: Border.all(
                                color: ClubPalette.category(
                                  category,
                                ).foreground,
                              ),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Flexible(child: Text(categoryLabel(category))),
                        ],
                      ),
                    ),
                ],
                onChanged: (value) => setState(() => _category = value),
                validator: (value) =>
                    value == null ? 'Category is required.' : null,
              ),
            ),
            LabeledTextField(
              label: 'Description',
              controller: _descriptionController,
              hintText:
                  'Describe your event, what students will do, '
                  'and what to bring.',
              // Starts compact and grows with the text.
              minLines: 3,
              maxLines: 8,
              keyboardType: TextInputType.multiline,
              validator: (value) =>
                  Validators.length(value, 'Description', min: 10, max: 500),
            ),
          ],
        ),
        FormSection(
          title: 'Date and place',
          children: [
            LabeledTextField(
              label: 'Date',
              controller: _dateController,
              hintText: 'Select a date',
              readOnly: true,
              onTap: _pickDate,
              suffixIcon: const Icon(Icons.calendar_today_outlined),
              validator: _validateDate,
            ),
            _SideBySide(
              first: LabeledTextField(
                label: 'Start Time',
                controller: _startController,
                hintText: 'Start',
                readOnly: true,
                onTap: () => _pickTime(isStart: true),
                suffixIcon: const Icon(Icons.schedule),
                validator: _validateStart,
              ),
              second: LabeledTextField(
                label: 'End Time',
                controller: _endController,
                hintText: 'End',
                readOnly: true,
                onTap: () => _pickTime(isStart: false),
                suffixIcon: const Icon(Icons.schedule),
                validator: _validateEnd,
              ),
            ),
            LabeledTextField(
              label: 'Location',
              controller: _locationController,
              hintText: 'e.g. Innovation Lab · Room 204',
              textInputAction: TextInputAction.next,
              suffixIcon: const Icon(Icons.location_on_outlined),
              validator: (value) =>
                  Validators.length(value, 'Location', min: 3, max: 120),
            ),
          ],
        ),
        FormSection(
          title: 'Poster',
          children: [
            ImageLinkField(
              controller: _imageUrlController,
              label: 'Poster Image URL (optional)',
              validator: Event.imageUrlProblem,
              fallback: EventCategoryArtwork(
                category: _category ?? EventCategory.clubs,
                showLabel: false,
              ),
              previewLabel: 'Poster preview',
              emptyMessage:
                  'Without an image, students see the category artwork.',
              loadedMessage: 'Students see this poster on the event.',
              brokenMessage:
                  'Check the link. Until it works, students see the '
                  'category artwork.',
            ),
          ],
        ),
      ],
    );
  }
}

/// Two fields side by side, or one under the other when the screen is
/// narrow or the text is large, so neither is squeezed.
class _SideBySide extends StatelessWidget {
  const _SideBySide({required this.first, required this.second});

  final Widget first;
  final Widget second;

  /// The least room each field needs, in unscaled points.
  static const _minFieldWidth = 140.0;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return LayoutBuilder(
      builder: (context, constraints) {
        final each = (constraints.maxWidth - AppSpacing.md) / 2;
        if (each / scale < _minFieldWidth) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [first, second],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: first),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: second),
          ],
        );
      },
    );
  }
}
