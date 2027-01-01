({int limit, int offset})? toLimitOffset({int? pageNo, int? pageSize}) {
  if (pageSize == null) return null;  // 不分頁
  
  return (limit: pageSize, offset: ((pageNo ?? 1) - 1) * pageSize);
}