// files if we want to implement this kind of caching later. instead of current one. so we can use a global one :)

class CacheEntry {
  final Object? data;
  final DateTime cachedAt;
  final DateTime expiresAt;

  const CacheEntry({
    required this.data,
    required this.cachedAt,
    required this.expiresAt,
  });

  /// Whether this cached information has passed its expiration time.
  bool get isExpired => !DateTime.now().isBefore(expiresAt);

  /// How long ago this information was originally saved.
  Duration get age => DateTime.now().difference(cachedAt);

  /// Convert the cache entry into JSON for local storage.
  Map<String, dynamic> toJson() {
    return {
      'data': data,
      'cachedAt': cachedAt.toIso8601String(),
      'expiresAt': expiresAt.toIso8601String(),
    };
  }

  /// Restore a cache entry from JSON.
  factory CacheEntry.fromJson(Map<String, dynamic> json) {
    if (!json.containsKey('data')) {
      throw const FormatException('Cache data is missing.');
    }

    return CacheEntry(
      data: json['data'],
      cachedAt: DateTime.parse(json['cachedAt'] as String),
      expiresAt: DateTime.parse(json['expiresAt'] as String),
    );
  }
}
