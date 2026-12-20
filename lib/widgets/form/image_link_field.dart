import 'dart:async';

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import 'labeled_text_field.dart';

/// An optional image address with a compact preview, used for event
/// posters and project images.
///
/// The preview only loads an address that passes [validator], and only once
/// typing pauses for [previewDelay], so it never loads half-typed links. An
/// address already in the field when the form opens, such as the image of
/// the event being edited, shows at once. The preview can replace the
/// address (it selects the field's text) or remove it.
class ImageLinkField extends StatefulWidget {
  const ImageLinkField({
    super.key,
    required this.controller,
    required this.label,
    required this.validator,
    required this.fallback,
    required this.previewLabel,
    required this.emptyMessage,
    required this.loadedMessage,
    required this.brokenMessage,
    this.aspectRatio = 16 / 9,
  });

  /// How long typing must pause before the preview follows the field.
  static const previewDelay = Duration(milliseconds: 600);

  final TextEditingController controller;
  final String label;

  /// Checks the address. The preview loads only addresses it accepts.
  final FormFieldValidator<String> validator;

  /// What students see without a working image, such as the category
  /// artwork. Shown in the preview while it loads and when it fails.
  final Widget fallback;

  /// The preview's name for screen readers, such as "Poster preview".
  final String previewLabel;

  /// Shown under an empty field: what students see without an image.
  final String emptyMessage;

  /// Shown beside an image that loaded: where students see it.
  final String loadedMessage;

  /// Shown beside a link that did not load as an image.
  final String brokenMessage;

  /// Width to height of the preview, as the image is shown in the app.
  final double aspectRatio;

  @override
  State<ImageLinkField> createState() => _ImageLinkFieldState();
}

class _ImageLinkFieldState extends State<ImageLinkField> {
  final _focusNode = FocusNode();

  /// The valid address being previewed, or null for no preview.
  String? _previewUrl;
  Timer? _previewTimer;

  @override
  void initState() {
    super.initState();
    _previewUrl = _previewable(widget.controller.text);
    widget.controller.addListener(_onChanged);
  }

  @override
  void didUpdateWidget(ImageLinkField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onChanged);
      widget.controller.addListener(_onChanged);
      _previewUrl = _previewable(widget.controller.text);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    _previewTimer?.cancel();
    _focusNode.dispose();
    super.dispose();
  }

  /// [text] trimmed when it is an address the preview may load, else null.
  String? _previewable(String text) {
    final url = text.trim();
    return url.isEmpty || widget.validator(url) != null ? null : url;
  }

  void _onChanged() {
    final url = _previewable(widget.controller.text);
    _previewTimer?.cancel();
    if (url == null) {
      if (_previewUrl != null) setState(() => _previewUrl = null);
      return;
    }
    if (url == _previewUrl) return;
    _previewTimer = Timer(ImageLinkField.previewDelay, () {
      if (mounted) setState(() => _previewUrl = url);
    });
  }

  void _remove() {
    _previewTimer?.cancel();
    widget.controller.clear();
    setState(() => _previewUrl = null);
  }

  /// Puts the cursor in the field with the old address selected, so typing
  /// or pasting replaces it.
  void _replace() {
    _focusNode.requestFocus();
    widget.controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.controller.text.length,
    );
  }

  @override
  Widget build(BuildContext context) {
    final url = _previewUrl;
    return FieldLabel(
      label: widget.label,
      child: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: widget.controller,
              focusNode: _focusNode,
              validator: widget.validator,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.done,
              autocorrect: false,
              enableSuggestions: false,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              decoration: campuslyInputDecoration(
                context,
                hintText: 'https://…',
                suffixIcon: widget.controller.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear image URL',
                        icon: const Icon(Icons.close),
                        onPressed: _remove,
                      ),
              ),
            ),
            if (url != null) ...[
              const SizedBox(height: AppSpacing.sm),
              ImageLinkPreview(
                // A new key per address restarts the loading.
                key: ValueKey(url),
                image: NetworkImage(url),
                semanticLabel: widget.previewLabel,
                fallback: widget.fallback,
                aspectRatio: widget.aspectRatio,
                loadedMessage: widget.loadedMessage,
                brokenMessage: widget.brokenMessage,
                onReplace: _replace,
                onRemove: _remove,
              ),
            ] else if (widget.controller.text.trim().isEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                widget.emptyMessage,
                style: AppTextStyles.caption(
                  context,
                )?.copyWith(color: AppColors.muted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A compact preview of an image address: a small thumbnail beside what it
/// means for students, with Replace and Remove buttons.
///
/// While the image loads, and when it cannot be loaded, the thumbnail shows
/// the [fallback] students would see, with an icon for the state.
class ImageLinkPreview extends StatelessWidget {
  const ImageLinkPreview({
    super.key,
    required this.image,
    required this.semanticLabel,
    required this.fallback,
    required this.loadedMessage,
    required this.brokenMessage,
    required this.onReplace,
    required this.onRemove,
    this.aspectRatio = 16 / 9,
  });

  final ImageProvider image;
  final String semanticLabel;
  final Widget fallback;
  final String loadedMessage;
  final String brokenMessage;
  final VoidCallback onReplace;
  final VoidCallback onRemove;
  final double aspectRatio;

  /// Width of the thumbnail.
  static const thumbnailWidth = 112.0;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final decodeWidth =
        (thumbnailWidth * MediaQuery.devicePixelRatioOf(context) * 2).round();

    Widget fallbackWith(IconData icon, Color color) => Stack(
      fit: StackFit.expand,
      children: [
        fallback,
        // Mostly covers the fallback's own icon, so the two don't clash.
        ColoredBox(color: AppColors.surface.withValues(alpha: 0.9)),
        Center(
          child: Icon(icon, size: AppIconSize.md, color: color),
        ),
      ],
    );

    Widget row({
      required Widget thumbnail,
      required String title,
      required String message,
      Color titleColor = AppColors.ink,
    }) => Row(
      children: [
        Semantics(
          label: semanticLabel,
          image: true,
          child: SizedBox(
            width: thumbnailWidth,
            child: AspectRatio(
              aspectRatio: aspectRatio,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: thumbnail,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: textTheme.bodyMedium?.copyWith(
                  color: titleColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                message,
                style: AppTextStyles.caption(
                  context,
                )?.copyWith(color: AppColors.muted),
              ),
            ],
          ),
        ),
      ],
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: const Border.fromBorderSide(AppBorders.hairline),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.xs,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Image(
              image: ResizeImage.resizeIfNeeded(decodeWidth, null, image),
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              excludeFromSemantics: true,
              frameBuilder: (context, child, frame, synchronous) =>
                  frame == null && !synchronous
                  ? row(
                      thumbnail: fallbackWith(
                        Icons.hourglass_empty,
                        AppColors.muted,
                      ),
                      title: 'Loading preview...',
                      message: 'Checking the link.',
                    )
                  : row(
                      thumbnail: child,
                      title: 'Image loaded',
                      message: loadedMessage,
                    ),
              errorBuilder: (context, error, stackTrace) => row(
                thumbnail: fallbackWith(
                  Icons.broken_image_outlined,
                  AppColors.error,
                ),
                title: 'Image did not load',
                titleColor: AppColors.error,
                message: brokenMessage,
              ),
            ),
            OverflowBar(
              alignment: MainAxisAlignment.end,
              overflowAlignment: OverflowBarAlignment.end,
              spacing: AppSpacing.xs,
              children: [
                TextButton.icon(
                  onPressed: onReplace,
                  icon: const Icon(Icons.edit_outlined, size: AppIconSize.md),
                  label: const Text('Replace image'),
                ),
                TextButton.icon(
                  onPressed: onRemove,
                  icon: const Icon(Icons.delete_outline, size: AppIconSize.md),
                  label: const Text('Remove image'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
