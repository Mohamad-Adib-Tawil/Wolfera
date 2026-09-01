class PaginatedResult<T> {
  const PaginatedResult({
    required this.items,
    required this.nextOffset,
    required this.hasMore,
  });

  final List<T> items;
  final int nextOffset;
  final bool hasMore;
}
