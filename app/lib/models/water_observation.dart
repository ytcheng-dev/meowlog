class WaterObservation {
  final int waterObsID;
  final int catID;
  final DateTime eventDate;
  final String waterLevelOptText;
  final String? note;

  WaterObservation({required this.waterObsID, required this.catID, required this.eventDate, required this.waterLevelOptText, this.note});
}
