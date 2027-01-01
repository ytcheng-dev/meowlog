class Cat {
  final int catID;
  final String name;
  final DateTime? birthDate;
  final bool isArchived;

  Cat({required this.catID, required this.name, required this.isArchived, this.birthDate});
}