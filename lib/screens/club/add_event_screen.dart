import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/event.dart';
import '../../repositories/data_exception.dart';
import '../../state/club_auth_provider.dart';
import '../../state/event_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/club_theme.dart';
import '../../utils/date_labels.dart';
import '../../utils/event_category_labels.dart';
import '../../utils/validators.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/event_poster.dart';
import '../../widgets/form/form_error_banner.dart';
import '../../widgets/form/labeled_text_field.dart';
import '../../widgets/primary_button.dart';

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
  static const previewDelay = Duration(milliseconds: 600);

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

  /// The valid image address being previewed, or null for no preview. It
  /// follows the field after a short pause, so the preview does not reload
  /// on every keystroke.
  String? _previewUrl;
  Timer? _previewTimer;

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
    _imageUrlController.addListener(_onImageUrlChanged);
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
    _previewUrl = event.imageUrl;
  }

  void _onImageUrlChanged() {
    final cleaned = Event.cleanImageUrl(_imageUrlController.text);
    final url = cleaned != null && Event.imageUrlProblem(cleaned) == null
        ? cleaned
        : null;
    _previewTimer?.cancel();
    if (url == null) {
      if (_previewUrl != null) setState(() => _previewUrl = null);
      return;
    }
    if (url == _previewUrl) return;
    _previewTimer = Timer(AddEventScreen.previewDelay, () {
      if (mounted) setState(() => _previewUrl = url);
    });
  }

  void _removeImage() {
    _previewTimer?.cancel();
    _imageUrlController.clear();
    setState(() => _previewUrl = null);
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
    _previewTimer?.cancel();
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
    final messenger = ScaffoldMessenger.of(context);
    if (!_formKey.currentState!.validate()) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Please fix the highlighted fields.')),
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
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Event updated.')));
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
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing ? 'Edit Event' : 'Create New Event',
          style: AppTextStyles.sectionTitle(
            context,
          )?.copyWith(color: ClubPalette.primary, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Form(
                key: _formKey,
                child: Scrollbar(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.xl,
                      AppSpacing.sm,
                      AppSpacing.xl,
                      AppSpacing.lg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _isEditing
                              ? 'UPDATE YOUR EVENT'
                              : 'PUBLISH TO CAMPUS',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: ClubPalette.muted,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.4,
                              ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'All fields are required unless marked optional.',
                          style: AppTextStyles.caption(context),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        LabeledTextField(
                          label: 'Event Title',
                          controller: _titleController,
                          hintText: 'Enter an event title',
                          textInputAction: TextInputAction.next,
                          validator: (value) => Validators.length(
                            value,
                            'Event title',
                            min: 3,
                            max: 80,
                          ),
                        ),
                        LabeledTextField(
                          label: 'Date',
                          controller: _dateController,
                          hintText: 'Select a date',
                          readOnly: true,
                          onTap: _pickDate,
                          suffixIcon: const Icon(Icons.calendar_today_outlined),
                          validator: _validateDate,
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: LabeledTextField(
                                label: 'Start Time',
                                controller: _startController,
                                hintText: 'Start',
                                readOnly: true,
                                onTap: () => _pickTime(isStart: true),
                                suffixIcon: const Icon(Icons.schedule),
                                validator: _validateStart,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: LabeledTextField(
                                label: 'End Time',
                                controller: _endController,
                                hintText: 'End',
                                readOnly: true,
                                onTap: () => _pickTime(isStart: false),
                                suffixIcon: const Icon(Icons.schedule),
                                validator: _validateEnd,
                              ),
                            ),
                          ],
                        ),
                        LabeledTextField(
                          label: 'Location',
                          controller: _locationController,
                          hintText: 'e.g. Innovation Lab · Room 204',
                          textInputAction: TextInputAction.next,
                          suffixIcon: const Icon(Icons.location_on_outlined),
                          validator: (value) => Validators.length(
                            value,
                            'Location',
                            min: 3,
                            max: 120,
                          ),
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
                                          color: ClubPalette.category(
                                            category,
                                          ).background,
                                          border: Border.all(
                                            color: ClubPalette.category(
                                              category,
                                            ).foreground,
                                          ),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                      Text(categoryLabel(category)),
                                    ],
                                  ),
                                ),
                            ],
                            onChanged: (value) =>
                                setState(() => _category = value),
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
                          maxLines: 4,
                          keyboardType: TextInputType.multiline,
                          validator: (value) => Validators.length(
                            value,
                            'Description',
                            min: 10,
                            max: 500,
                          ),
                        ),
                        ListenableBuilder(
                          listenable: _imageUrlController,
                          builder: (context, _) => LabeledTextField(
                            label: 'Poster Image URL (optional)',
                            controller: _imageUrlController,
                            hintText: 'https://…',
                            keyboardType: TextInputType.url,
                            textInputAction: TextInputAction.done,
                            validator: Event.imageUrlProblem,
                            suffixIcon: _imageUrlController.text.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: 'Clear image URL',
                                    icon: const Icon(Icons.close),
                                    onPressed: _removeImage,
                                  ),
                          ),
                        ),
                        if (_previewUrl != null)
                          _PosterPreview(
                            // A new key per address restarts the loading.
                            key: ValueKey(_previewUrl),
                            url: _previewUrl!,
                            category: _category ?? EventCategory.clubs,
                            onRemove: _removeImage,
                          )
                        else
                          Text(
                            'Without an image, students see the artwork of '
                            'the event category.',
                            style: AppTextStyles.caption(
                              context,
                            )?.copyWith(color: AppColors.muted),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.sm,
                AppSpacing.xl,
                AppSpacing.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_errorMessage != null)
                    FormErrorBanner(message: _errorMessage!),
                  PrimaryButton(
                    label: _isEditing ? 'Save Changes' : 'Publish Event',
                    onPressed: _save,
                    isLoading: _isSaving,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A preview of the poster address in the form: a spinner while it loads,
/// the image when it works, and a message when it cannot be loaded.
class _PosterPreview extends StatelessWidget {
  const _PosterPreview({
    super.key,
    required this.url,
    required this.category,
    required this.onRemove,
  });

  final String url;
  final EventCategory category;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final caption = AppTextStyles.caption(
      context,
    )?.copyWith(color: AppColors.muted);

    Widget message(IconData icon, String text, {Color? color}) => Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color ?? AppColors.muted),
            const SizedBox(height: AppSpacing.sm),
            Text(text, textAlign: TextAlign.center, style: caption),
          ],
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            label: 'Poster preview',
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.card),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    EventCategoryArtwork(category: category),
                    Image.network(
                      url,
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                      // Until the first frame arrives, say that it loads.
                      frameBuilder: (context, child, frame, synchronous) =>
                          frame == null && !synchronous
                          ? message(Icons.hourglass_empty, 'Loading preview...')
                          : child,
                      errorBuilder: (context, error, stackTrace) => ColoredBox(
                        color: AppColors.surface.withValues(alpha: 0.9),
                        child: message(
                          Icons.broken_image_outlined,
                          'This link did not load as an image. Check the '
                          'address; until it works, students see the '
                          'category artwork.',
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              onPressed: onRemove,
              icon: const Icon(Icons.delete_outline, size: AppIconSize.md),
              label: const Text('Remove image'),
            ),
          ),
        ],
      ),
    );
  }
}
