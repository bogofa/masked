class CategoryChipItem {
  const CategoryChipItem({
    required this.id,
    required this.displayName,
    required this.iconEmoji,
    this.count = 0,
    this.isSelected = false,
    this.isAddButton = false,
    this.isLocked = false,
    this.unlockProgress = 0,
  });

  final String id;
  final String displayName;
  final String iconEmoji;
  final int count;
  final bool isSelected;
  final bool isAddButton;
  final bool isLocked;
  final int unlockProgress;

  CategoryChipItem copyWith({
    bool? isSelected,
    int? count,
    bool? isLocked,
    int? unlockProgress,
  }) {
    return CategoryChipItem(
      id: id,
      displayName: displayName,
      iconEmoji: iconEmoji,
      count: count ?? this.count,
      isSelected: isSelected ?? this.isSelected,
      isAddButton: isAddButton,
      isLocked: isLocked ?? this.isLocked,
      unlockProgress: unlockProgress ?? this.unlockProgress,
    );
  }
}
