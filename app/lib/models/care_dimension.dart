import '../constants/care_category.dart';

class CareDimension {
  final int careDimID;
  final CareCategory category;
  final String code;
  final String label;

  CareDimension({required this.careDimID, 
    required this.category, 
    required this.code, 
    required this.label});
}