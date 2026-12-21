class ApiResponse<T> {
  const ApiResponse({
    required this.data,
    this.meta,
  });

  final T data;
  final Map<String, dynamic>? meta;
}
