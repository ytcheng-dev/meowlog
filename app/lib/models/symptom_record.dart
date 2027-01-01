import '../constants/symptom_type.dart';

class SymptomRecord {
  final int symRecID;
  final int catID;
  final DateTime eventDate;
  final SymptomType symptomType;
  final String? note;

  SymptomRecord({required this.symRecID, required this.catID, required this.eventDate, required this.symptomType, this.note});
}