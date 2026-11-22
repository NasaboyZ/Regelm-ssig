/// Converts CBOR maps into the string-keyed shape used by tracking snapshots.
Map<String, dynamic> decodeCborMapWithStringKeys(
  Map<Object?, Object?> input,
) => {
  for (final entry in input.entries)
    if (entry.key is String) entry.key as String: decodeCborValue(entry.value),
};

/// Recursively normalizes CBOR containers without changing scalar values.
dynamic decodeCborValue(dynamic value) {
  if (value is Map) return decodeCborMapWithStringKeys(value);
  if (value is List) return value.map(decodeCborValue).toList();
  return value;
}
