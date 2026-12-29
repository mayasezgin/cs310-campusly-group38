import 'package:flutter/material.dart';

/// Shows when a previously loaded list is displayed from local cache.
///
/// The caller must supply an accurate cache status from its data provider.
/// Being signed in or having no internet alone does not prove that the
/// currently displayed data came from the cache.
class CachedDataNotice extends StatelessWidget {
  const CachedDataNotice({super.key, required this.isStale, this.onRetry});

  /// Whether the displayed data may be out of date.
  final bool isStale;

  /// Optional action to request fresh data when a connection is available.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    if (!isStale) return const SizedBox.shrink();

    return Semantics(
      liveRegion: true,
      child: Material(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(
                children: [
                  Icon(Icons.cloud_off_outlined),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Showing saved data. Some information may be out of date.',
                    ),
                  ),
                ],
              ),
              if (onRetry != null) ...[
                const SizedBox(height: 4),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
