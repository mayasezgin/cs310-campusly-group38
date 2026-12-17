
import 'package:flutter/material.dart';

enum StudentDataState {
  loading,
  empty,
  error,
}

class StudentDataStateView extends StatelessWidget {
  const StudentDataStateView.loading({
    super.key,
    this.message = 'Loading...',
  })  : state = StudentDataState.loading,
        onRetry = null;

  const StudentDataStateView.empty({
    super.key,
    this.message = 'No data available yet.',
    this.onRetry,
  }) : state = StudentDataState.empty;

  const StudentDataStateView.error({
    super.key,
    this.message = 'Something went wrong.',
    this.onRetry,
  }) : state = StudentDataState.error;

  final StudentDataState state;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isLoading = state == StudentDataState.loading;
    final isError = state == StudentDataState.error;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isLoading)
              const CircularProgressIndicator()
            else
              Icon(
                isError
                    ? Icons.error_outline
                    : Icons.inbox_outlined,
                size: 48,
                color: colors.primary,
              ),

            const SizedBox(height: 16),

            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),

            if (onRetry != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Try Again'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
