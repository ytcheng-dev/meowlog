class Feed {
  final int feedID;
  final String foodName;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? feedGranuleOptText;
  final String? note;

  Feed({required this.feedID, required this.foodName, this.startDate, this.endDate, this.feedGranuleOptText, this.note});
}