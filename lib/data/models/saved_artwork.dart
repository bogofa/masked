class SavedArtwork {
  const SavedArtwork({
    required this.filePath,
    required this.modifiedAt,
  });

  final String filePath;
  final DateTime modifiedAt;
}
