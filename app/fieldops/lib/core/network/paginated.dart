/// One page of a list from the API. Every list endpoint answers with
/// `{data: [...], meta: {page, limit, total, totalPages}}`.
class Paginated<T> {
  const Paginated({
    required this.data,
    required this.page,
    required this.limit,
    required this.total,
    required this.totalPages,
  });

  /// [itemFromJson] turns one item of `data` into a [T], e.g. `Task.fromJson`.
  factory Paginated.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic> json) itemFromJson,
  ) {
    final meta = json['meta'] as Map<String, dynamic>;
    return Paginated(
      data: (json['data'] as List)
          .map((item) => itemFromJson(item as Map<String, dynamic>))
          .toList(),
      page: meta['page'] as int,
      limit: meta['limit'] as int,
      total: meta['total'] as int,
      totalPages: meta['totalPages'] as int,
    );
  }

  final List<T> data;

  /// Which page this is. The first one is 1.
  final int page;

  /// The most items a page can have.
  final int limit;

  /// How many items there are on all pages together.
  final int total;
  final int totalPages;

  bool get hasNextPage => page < totalPages;
}
