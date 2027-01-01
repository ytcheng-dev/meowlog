import '../constants/excretion_type.dart';

class ExcretionRecord {
  final int excRecID;
  final int catID;
  final DateTime eventDate;
  final Duration? eventTime;
  final ExcretionType excretionType;
  final String? stoolGranuleOptText;
  final String? stoolTexOptText;
  final String? urineCondOptText;
  final String? note;

  ExcretionRecord({required this.excRecID, required this.catID, required this.eventDate, this.eventTime, required this.excretionType, this.stoolGranuleOptText, this.stoolTexOptText, this.urineCondOptText, this.note});
}