import 'package:drift/drift.dart';

class TimeOnlyConverter extends TypeConverter<Duration, String> {
  const TimeOnlyConverter();

  @override
  String toSql(Duration t) {
    return '${t.inHours.toString().padLeft(2, '0')}:${(t.inMinutes % 60).toString().padLeft(2, '0')}';
  }

  @override
  Duration fromSql(String t) {
    List<String> timeList = t.split(':');

    return Duration(hours: int.parse(timeList[0]), minutes: int.parse(timeList[1]));
  }
}

Expression<bool> isTimeOnlyText(Expression<String> column) {
    return column.isExp(FunctionCallExpression<String>('strftime', [const Constant('%H:%M'), column]));
}