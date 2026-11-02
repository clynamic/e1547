import 'package:dio/dio.dart';
import 'package:e1547/client/client.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

String hostWords(BuildContext context) =>
    Uri.tryParse(context.read<Client>().identity.host)?.host ?? 'The server';

bool isNotFoundError(Object? error) =>
    error is QueryMissingException ||
    (error is DioException && error.response?.statusCode == 404);

bool isConnectionError(Object? error) =>
    error is DioException &&
    error.response == null &&
    error.type != DioExceptionType.cancel;

class LoadFailure extends StatelessWidget {
  const LoadFailure({
    super.key,
    required this.error,
    this.onRetry,
    this.notFound,
  });

  final Object? error;
  final VoidCallback? onRetry;
  final String? notFound;

  @override
  Widget build(BuildContext context) {
    if (notFound case final String missing when isNotFoundError(error)) {
      return ResultsMessage(
        icon: Icon(Icons.search_off, size: 28, color: dimTextColor(context)),
        title: missing,
      );
    }
    final bool offline = isConnectionError(error);
    final String host = hostWords(context);
    return ResultsMessage(
      icon: Icon(
        offline ? Icons.cloud_off : Icons.error_outline,
        size: 28,
        color: dimTextColor(context),
      ),
      title: offline ? 'No connection' : 'Did not load',
      body: offline ? '$host did not answer.' : '$host answered with an error.',
      action: onRetry == null
          ? null
          : ResultsButton(
              label: 'Retry',
              icon: Icons.refresh,
              filled: true,
              onPressed: onRetry!,
            ),
    );
  }
}

class LargeTitleFailure extends StatelessWidget {
  const LargeTitleFailure({
    super.key,
    required this.title,
    required this.error,
    required this.onRetry,
    required this.notFound,
  });

  final String title;
  final Object? error;
  final VoidCallback onRetry;
  final String notFound;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: LargeTitleScrollView(
      title: title,
      slivers: [
        SliverToBoxAdapter(
          child: LoadFailure(
            error: error,
            onRetry: onRetry,
            notFound: notFound,
          ),
        ),
      ],
    ),
  );
}
