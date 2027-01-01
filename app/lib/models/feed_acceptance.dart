class FeedAcceptance {
  final int feedAcptID;
  final int feedID;
  final int catID;
  final String? acceptanceOptText;
  final String? note;

  FeedAcceptance({required this.feedAcptID, required this.feedID, required this.catID, this.acceptanceOptText, this.note});
}
