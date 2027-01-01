class WeightRecord {
  final int wgtRecID;
  final int catID;
  final DateTime eventDate;
  final int weightInGrams;
  final String? note;

  WeightRecord({required this.wgtRecID, required this.catID, required this.eventDate, required this.weightInGrams, this.note});
}
