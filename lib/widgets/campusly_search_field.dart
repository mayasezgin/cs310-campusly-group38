import 'package:flutter/material.dart';

import 'form/labeled_text_field.dart';

/// The Campusly search bar: a white rounded field with a search icon and a
/// clear button that shows while there is text.
class CampuslySearchField extends StatefulWidget {
  const CampuslySearchField({
    super.key,
    this.controller,
    this.hintText = 'Search',
    this.onChanged,
    this.onSubmitted,
    this.focusNode,
    this.autofocus = false,
  });

  /// Optional controller. Without one the field keeps its own.
  final TextEditingController? controller;
  final String hintText;

  /// Called on every change, and with an empty string when cleared.
  final ValueChanged<String>? onChanged;

  /// Called when the keyboard's search key is pressed.
  final ValueChanged<String>? onSubmitted;

  final FocusNode? focusNode;
  final bool autofocus;

  @override
  State<CampuslySearchField> createState() => _CampuslySearchFieldState();
}

class _CampuslySearchFieldState extends State<CampuslySearchField> {
  TextEditingController? _ownController;

  TextEditingController get _controller =>
      widget.controller ?? (_ownController ??= TextEditingController());

  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_updateHasText);
    _hasText = _controller.text.isNotEmpty;
  }

  @override
  void didUpdateWidget(covariant CampuslySearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _ownController)?.removeListener(_updateHasText);
      _controller.addListener(_updateHasText);
      _hasText = _controller.text.isNotEmpty;
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_updateHasText);
    _ownController?.dispose();
    super.dispose();
  }

  void _updateHasText() {
    final hasText = _controller.text.isNotEmpty;
    if (hasText != _hasText) setState(() => _hasText = hasText);
  }

  void _clear() {
    _controller.clear();
    widget.onChanged?.call('');
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      textInputAction: TextInputAction.search,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      decoration: campuslyInputDecoration(
        context,
        hintText: widget.hintText,
        prefixIcon: const Icon(Icons.search),
        suffixIcon: _hasText
            ? IconButton(
                tooltip: 'Clear search',
                icon: const Icon(Icons.close),
                onPressed: _clear,
              )
            : null,
      ),
    );
  }
}
