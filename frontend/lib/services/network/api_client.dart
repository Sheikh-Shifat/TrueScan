import 'dart:async';
import '../cache/memory_cache.dart';

/// Represents an error from a local mock or future remote API call.
class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.isOffline = false,
    this.isTimeout = false,
    this.statusCode,
  });

  final String message;
  final bool isOffline;
  final bool isTimeout;
  final int? statusCode;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// Typed result wrapper for non-throwing repository responses.
sealed class Result<T> {
  const Result();

  bool get isSuccess => this is ApiSuccess<T>;

  T? get dataOrNull => switch (this) {
    ApiSuccess<T>(data: final d) => d,
    ApiFailure<T>() => null,
  };
}

final class ApiSuccess<T> extends Result<T> {
  const ApiSuccess(this.data, {this.fromCache = false});

  final T data;
  final bool fromCache;
}

final class ApiFailure<T> extends Result<T> {
  const ApiFailure(this.error, {this.staleData});

  final ApiException error;
  final T? staleData;
}

/// UI-friendly progressive loading state for lazy screens and async fetches.
sealed class AsyncState<T> {
  const AsyncState();

  T? get valueOrNull => switch (this) {
    AsyncData<T>(data: final d) => d,
    AsyncLoading<T>(previousData: final p) => p,
    AsyncError<T>(fallbackData: final f) => f,
    AsyncInitial<T>() => null,
  };

  bool get isLoading => this is AsyncLoading<T> || this is AsyncInitial<T>;
}

final class AsyncInitial<T> extends AsyncState<T> {
  const AsyncInitial();
}

final class AsyncLoading<T> extends AsyncState<T> {
  const AsyncLoading({this.previousData});
  final T? previousData;
}

final class AsyncData<T> extends AsyncState<T> {
  const AsyncData(this.data, {this.fromCache = false});
  final T data;
  final bool fromCache;
}

final class AsyncError<T> extends AsyncState<T> {
  const AsyncError(this.message, {this.fallbackData});
  final String message;
  final T? fallbackData;
}

/// Fast, cache-first network client with request deduplication, strict
/// timeouts, retry/backoff, and offline fallback.
///
/// TODO(backend): Inject SupabaseClient / HTTP client when connecting live APIs.
class ApiClient {
  ApiClient({
    MemoryCache? cache,
    this.requestTimeout = const Duration(milliseconds: 1200),
    this.maxRetries = 2,
    this.retryBaseDelay = const Duration(milliseconds: 120),
  }) : cache = cache ?? MemoryCache();

  final MemoryCache cache;
  final Duration requestTimeout;
  final int maxRetries;
  final Duration retryBaseDelay;

  final Map<String, Future<Object?>> _inFlight = {};

  /// Simulated offline mode toggle for testing offline fallback states.
  bool simulateOffline = false;

  /// Executes a cache-first, deduplicated fetch operation.
  Future<Result<T>> getCachedOrFetch<T>({
    required String cacheKey,
    required Future<T> Function() fetcher,
    Duration ttl = const Duration(minutes: 5),
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh) {
      final cached = cache.get<T>(cacheKey);
      if (cached != null) {
        return ApiSuccess<T>(cached, fromCache: true);
      }
    }

    if (simulateOffline) {
      final stale = cache.getStale<T>(cacheKey);
      return ApiFailure<T>(
        const ApiException(
          message: 'Offline mode active — showing cached snapshot if available.',
          isOffline: true,
        ),
        staleData: stale,
      );
    }

    // Deduplicate concurrent calls sharing the same cacheKey.
    final existing = _inFlight[cacheKey];
    if (existing != null) {
      try {
        final data = await existing as T;
        return ApiSuccess<T>(data);
      } catch (e) {
        return _failureWithStale<T>(cacheKey, e);
      }
    }

    final future = _executeWithRetry<T>(fetcher);
    _inFlight[cacheKey] = future;

    try {
      final data = await future;
      cache.set<T>(cacheKey, data, ttl: ttl);
      return ApiSuccess<T>(data);
    } catch (e) {
      return _failureWithStale<T>(cacheKey, e);
    } finally {
      _inFlight.remove(cacheKey);
    }
  }

  /// Runs a mutation/write operation with timeout protection and cache busting.
  Future<Result<T>> mutate<T>({
    required Future<T> Function() action,
    List<String> invalidatePrefixes = const [],
  }) async {
    if (simulateOffline) {
      return ApiFailure<T>(
        const ApiException(
          message: 'Cannot submit changes while offline.',
          isOffline: true,
        ),
      );
    }

    try {
      final data = await action().timeout(requestTimeout);
      for (final prefix in invalidatePrefixes) {
        cache.invalidatePrefix(prefix);
      }
      return ApiSuccess<T>(data);
    } on TimeoutException {
      return ApiFailure<T>(
        const ApiException(
          message: 'Request timed out. Please try again.',
          isTimeout: true,
        ),
      );
    } catch (e) {
      return ApiFailure<T>(ApiException(message: e.toString()));
    }
  }

  Future<T> _executeWithRetry<T>(Future<T> Function() fetcher) async {
    var attempt = 0;
    while (true) {
      try {
        return await fetcher().timeout(requestTimeout);
      } catch (e) {
        if (attempt >= maxRetries) rethrow;
        attempt++;
        final backoff = retryBaseDelay * (1 << (attempt - 1));
        await Future<void>.delayed(backoff);
      }
    }
  }

  ApiFailure<T> _failureWithStale<T>(String cacheKey, Object error) {
    final stale = cache.getStale<T>(cacheKey);
    if (error is TimeoutException) {
      return ApiFailure<T>(
        const ApiException(
          message: 'Connection timed out.',
          isTimeout: true,
        ),
        staleData: stale,
      );
    }
    return ApiFailure<T>(
      ApiException(message: error.toString()),
      staleData: stale,
    );
  }
}
