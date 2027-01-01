class MedicalRecord {
  final int medRecID;
  final int catID;
  final DateTime eventDate;
  final String reason;
  final int? costAmount;
  final String? note;

  MedicalRecord({required this.medRecID, required this.catID, required this.eventDate, required this.reason, this.costAmount, this.note});
}