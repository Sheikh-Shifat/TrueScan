/// Lightweight in-memory TTL cache for instant repeated lookups.
class MemoryCache {
  MemoryCache({this.defaultTtl = const Duration(minutes: 5)});

  final Duration defaultTtl;
  final Map<String, _CacheEntry<Object?>> _entries = {};

  /// Returns the cached value if present and not expired, otherwise `null`.
  T? get<T>(String key) {
    final entry = _entries[key];
    if (entry == null) return null;
    if (entry.isExpired) {
      _entries.remove(key);
      return null;
    }
    return entry.value as T?;
  }

  /// Returns a cached value even if expired, used for offline fallback.
  T? getStale<T>(String key) {
    final entry = _entries[key];
    if (entry == null) return null;
    return entry.value as T?;
  }

  /// Stores [value] under [key] with an optional custom [ttl].
  void set<T>(String key, T value, {Duration? ttl}) {
    _entries[key] = _CacheEntry<Object?>(
      value: value,
      expiresAt: DateTime.now().add(ttl ?? defaultTtl),
    );
  }

  /// Removes a single entry by [key].
  void invalidate(String key) {
    _entries.remove(key);
  }

  /// Removes all entries whose keys start with [prefix].
  void invalidatePrefix(String prefix) {
    _entries.removeWhere((key, _) => key.startsWith(prefix));
  }

  /// Clears all cached entries.
  void clear() {
    _entries.clear();
  }

  int get length => _entries.length;
}

class _CacheEntry<T> {
  _CacheEntry({required this.value, required this.expiresAt});

  final T value;
  final DateTime expiresAt;

  bool get isExpired => DateTime.now().isAfter(expiresAt);
}
