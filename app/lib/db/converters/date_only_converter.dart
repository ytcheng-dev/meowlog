import 'package:drift/drift.dart';

class DateOnlyConverter extends TypeConverter<DateTime, String> {
  const DateOnlyConverter();

  @override
  String toSql(DateTime d) {
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  @override
  DateTime fromSql(String d) {
    List<String> dateList = d.split('-');

    return DateTime(int.parse(dateList[0]), int.parse(dateList[1]), int.parse(dateList[2]));
  }
}

Expression<bool> isDateOnlyText(Expression<String> column) {
    return column.isExp(FunctionCallExpression<String>('date', [column]));
}