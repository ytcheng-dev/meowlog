// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $CatsTable extends Cats with TableInfo<$CatsTable, Cat> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CatsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _catIDMeta = const VerificationMeta('catID');
  @override
  late final GeneratedColumn<int> catID = GeneratedColumn<int>(
    'catID',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, String> birthDate =
      GeneratedColumn<String>(
        'birthDate',
        aliasedName,
        true,
        check: () => isDateOnlyText(birthDate),
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($CatsTable.$converterbirthDaten);
  static const VerificationMeta _isArchivedMeta = const VerificationMeta(
    'isArchived',
  );
  @override
  late final GeneratedColumn<bool> isArchived = GeneratedColumn<bool>(
    'isArchived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("isArchived" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [catID, name, birthDate, isArchived];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cats';
  @override
  VerificationContext validateIntegrity(
    Insertable<Cat> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('catID')) {
      context.handle(
        _catIDMeta,
        catID.isAcceptableOrUnknown(data['catID']!, _catIDMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('isArchived')) {
      context.handle(
        _isArchivedMeta,
        isArchived.isAcceptableOrUnknown(data['isArchived']!, _isArchivedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {catID};
  @override
  Cat map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Cat(
      catID: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}catID'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      isArchived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}isArchived'],
      )!,
      birthDate: $CatsTable.$converterbirthDaten.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}birthDate'],
        ),
      ),
    );
  }

  @override
  $CatsTable createAlias(String alias) {
    return $CatsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, String> $converterbirthDate =
      const DateOnlyConverter();
  static TypeConverter<DateTime?, String?> $converterbirthDaten =
      NullAwareTypeConverter.wrap($converterbirthDate);
}

class CatsCompanion extends UpdateCompanion<Cat> {
  final Value<int> catID;
  final Value<String> name;
  final Value<DateTime?> birthDate;
  final Value<bool> isArchived;
  const CatsCompanion({
    this.catID = const Value.absent(),
    this.name = const Value.absent(),
    this.birthDate = const Value.absent(),
    this.isArchived = const Value.absent(),
  });
  CatsCompanion.insert({
    this.catID = const Value.absent(),
    required String name,
    this.birthDate = const Value.absent(),
    this.isArchived = const Value.absent(),
  }) : name = Value(name);
  static Insertable<Cat> custom({
    Expression<int>? catID,
    Expression<String>? name,
    Expression<String>? birthDate,
    Expression<bool>? isArchived,
  }) {
    return RawValuesInsertable({
      if (catID != null) 'catID': catID,
      if (name != null) 'name': name,
      if (birthDate != null) 'birthDate': birthDate,
      if (isArchived != null) 'isArchived': isArchived,
    });
  }

  CatsCompanion copyWith({
    Value<int>? catID,
    Value<String>? name,
    Value<DateTime?>? birthDate,
    Value<bool>? isArchived,
  }) {
    return CatsCompanion(
      catID: catID ?? this.catID,
      name: name ?? this.name,
      birthDate: birthDate ?? this.birthDate,
      isArchived: isArchived ?? this.isArchived,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (catID.present) {
      map['catID'] = Variable<int>(catID.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (birthDate.present) {
      map['birthDate'] = Variable<String>(
        $CatsTable.$converterbirthDaten.toSql(birthDate.value),
      );
    }
    if (isArchived.present) {
      map['isArchived'] = Variable<bool>(isArchived.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CatsCompanion(')
          ..write('catID: $catID, ')
          ..write('name: $name, ')
          ..write('birthDate: $birthDate, ')
          ..write('isArchived: $isArchived')
          ..write(')'))
        .toString();
  }
}

class $CareDimensionsTable extends CareDimensions
    with TableInfo<$CareDimensionsTable, CareDimension> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CareDimensionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _careDimIDMeta = const VerificationMeta(
    'careDimID',
  );
  @override
  late final GeneratedColumn<int> careDimID = GeneratedColumn<int>(
    'careDimID',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<CareCategory, String> category =
      GeneratedColumn<String>(
        'category',
        aliasedName,
        false,
        check: () => category.isIn(CareCategory.values.map((e) => e.name)),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<CareCategory>($CareDimensionsTable.$convertercategory);
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
    'code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [careDimID, category, code, label];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'careDimensions';
  @override
  VerificationContext validateIntegrity(
    Insertable<CareDimension> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('careDimID')) {
      context.handle(
        _careDimIDMeta,
        careDimID.isAcceptableOrUnknown(data['careDimID']!, _careDimIDMeta),
      );
    }
    if (data.containsKey('code')) {
      context.handle(
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {careDimID};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {category, code},
  ];
  @override
  CareDimension map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CareDimension(
      careDimID: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}careDimID'],
      )!,
      category: $CareDimensionsTable.$convertercategory.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}category'],
        )!,
      ),
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
    );
  }

  @override
  $CareDimensionsTable createAlias(String alias) {
    return $CareDimensionsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<CareCategory, String, String> $convertercategory =
      const EnumNameConverter<CareCategory>(CareCategory.values);
}

class CareDimensionsCompanion extends UpdateCompanion<CareDimension> {
  final Value<int> careDimID;
  final Value<CareCategory> category;
  final Value<String> code;
  final Value<String> label;
  const CareDimensionsCompanion({
    this.careDimID = const Value.absent(),
    this.category = const Value.absent(),
    this.code = const Value.absent(),
    this.label = const Value.absent(),
  });
  CareDimensionsCompanion.insert({
    this.careDimID = const Value.absent(),
    required CareCategory category,
    required String code,
    required String label,
  }) : category = Value(category),
       code = Value(code),
       label = Value(label);
  static Insertable<CareDimension> custom({
    Expression<int>? careDimID,
    Expression<String>? category,
    Expression<String>? code,
    Expression<String>? label,
  }) {
    return RawValuesInsertable({
      if (careDimID != null) 'careDimID': careDimID,
      if (category != null) 'category': category,
      if (code != null) 'code': code,
      if (label != null) 'label': label,
    });
  }

  CareDimensionsCompanion copyWith({
    Value<int>? careDimID,
    Value<CareCategory>? category,
    Value<String>? code,
    Value<String>? label,
  }) {
    return CareDimensionsCompanion(
      careDimID: careDimID ?? this.careDimID,
      category: category ?? this.category,
      code: code ?? this.code,
      label: label ?? this.label,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (careDimID.present) {
      map['careDimID'] = Variable<int>(careDimID.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(
        $CareDimensionsTable.$convertercategory.toSql(category.value),
      );
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CareDimensionsCompanion(')
          ..write('careDimID: $careDimID, ')
          ..write('category: $category, ')
          ..write('code: $code, ')
          ..write('label: $label')
          ..write(')'))
        .toString();
  }
}

class $CareDimensionOptionsTable extends CareDimensionOptions
    with TableInfo<$CareDimensionOptionsTable, CareDimensionOption> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CareDimensionOptionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _careDimOptIDMeta = const VerificationMeta(
    'careDimOptID',
  );
  @override
  late final GeneratedColumn<int> careDimOptID = GeneratedColumn<int>(
    'careDimOptID',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _careDimIDMeta = const VerificationMeta(
    'careDimID',
  );
  @override
  late final GeneratedColumn<int> careDimID = GeneratedColumn<int>(
    'careDimID',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES careDimensions (careDimID) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _optTextMeta = const VerificationMeta(
    'optText',
  );
  @override
  late final GeneratedColumn<String> optText = GeneratedColumn<String>(
    'optText',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sortOrder',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    careDimOptID,
    careDimID,
    optText,
    sortOrder,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'careDimensionOptions';
  @override
  VerificationContext validateIntegrity(
    Insertable<CareDimensionOption> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('careDimOptID')) {
      context.handle(
        _careDimOptIDMeta,
        careDimOptID.isAcceptableOrUnknown(
          data['careDimOptID']!,
          _careDimOptIDMeta,
        ),
      );
    }
    if (data.containsKey('careDimID')) {
      context.handle(
        _careDimIDMeta,
        careDimID.isAcceptableOrUnknown(data['careDimID']!, _careDimIDMeta),
      );
    } else if (isInserting) {
      context.missing(_careDimIDMeta);
    }
    if (data.containsKey('optText')) {
      context.handle(
        _optTextMeta,
        optText.isAcceptableOrUnknown(data['optText']!, _optTextMeta),
      );
    } else if (isInserting) {
      context.missing(_optTextMeta);
    }
    if (data.containsKey('sortOrder')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sortOrder']!, _sortOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_sortOrderMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {careDimOptID};
  @override
  CareDimensionOption map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CareDimensionOption(
      careDimOptID: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}careDimOptID'],
      )!,
      careDimID: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}careDimID'],
      )!,
      optText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}optText'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sortOrder'],
      )!,
    );
  }

  @override
  $CareDimensionOptionsTable createAlias(String alias) {
    return $CareDimensionOptionsTable(attachedDatabase, alias);
  }
}

class CareDimensionOptionsCompanion
    extends UpdateCompanion<CareDimensionOption> {
  final Value<int> careDimOptID;
  final Value<int> careDimID;
  final Value<String> optText;
  final Value<int> sortOrder;
  const CareDimensionOptionsCompanion({
    this.careDimOptID = const Value.absent(),
    this.careDimID = const Value.absent(),
    this.optText = const Value.absent(),
    this.sortOrder = const Value.absent(),
  });
  CareDimensionOptionsCompanion.insert({
    this.careDimOptID = const Value.absent(),
    required int careDimID,
    required String optText,
    required int sortOrder,
  }) : careDimID = Value(careDimID),
       optText = Value(optText),
       sortOrder = Value(sortOrder);
  static Insertable<CareDimensionOption> custom({
    Expression<int>? careDimOptID,
    Expression<int>? careDimID,
    Expression<String>? optText,
    Expression<int>? sortOrder,
  }) {
    return RawValuesInsertable({
      if (careDimOptID != null) 'careDimOptID': careDimOptID,
      if (careDimID != null) 'careDimID': careDimID,
      if (optText != null) 'optText': optText,
      if (sortOrder != null) 'sortOrder': sortOrder,
    });
  }

  CareDimensionOptionsCompanion copyWith({
    Value<int>? careDimOptID,
    Value<int>? careDimID,
    Value<String>? optText,
    Value<int>? sortOrder,
  }) {
    return CareDimensionOptionsCompanion(
      careDimOptID: careDimOptID ?? this.careDimOptID,
      careDimID: careDimID ?? this.careDimID,
      optText: optText ?? this.optText,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (careDimOptID.present) {
      map['careDimOptID'] = Variable<int>(careDimOptID.value);
    }
    if (careDimID.present) {
      map['careDimID'] = Variable<int>(careDimID.value);
    }
    if (optText.present) {
      map['optText'] = Variable<String>(optText.value);
    }
    if (sortOrder.present) {
      map['sortOrder'] = Variable<int>(sortOrder.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CareDimensionOptionsCompanion(')
          ..write('careDimOptID: $careDimOptID, ')
          ..write('careDimID: $careDimID, ')
          ..write('optText: $optText, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }
}

class $FeedsTable extends Feeds with TableInfo<$FeedsTable, Feed> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FeedsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _feedIDMeta = const VerificationMeta('feedID');
  @override
  late final GeneratedColumn<int> feedID = GeneratedColumn<int>(
    'feedID',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _foodNameMeta = const VerificationMeta(
    'foodName',
  );
  @override
  late final GeneratedColumn<String> foodName = GeneratedColumn<String>(
    'foodName',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, String> startDate =
      GeneratedColumn<String>(
        'startDate',
        aliasedName,
        true,
        check: () => isDateOnlyText(startDate),
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($FeedsTable.$converterstartDaten);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, String> endDate =
      GeneratedColumn<String>(
        'endDate',
        aliasedName,
        true,
        check: () => isDateOnlyText(endDate),
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($FeedsTable.$converterendDaten);
  static const VerificationMeta _feedGranuleOptTextMeta =
      const VerificationMeta('feedGranuleOptText');
  @override
  late final GeneratedColumn<String> feedGranuleOptText =
      GeneratedColumn<String>(
        'feedGranuleOptText',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    feedID,
    foodName,
    startDate,
    endDate,
    feedGranuleOptText,
    note,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'feeds';
  @override
  VerificationContext validateIntegrity(
    Insertable<Feed> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('feedID')) {
      context.handle(
        _feedIDMeta,
        feedID.isAcceptableOrUnknown(data['feedID']!, _feedIDMeta),
      );
    }
    if (data.containsKey('foodName')) {
      context.handle(
        _foodNameMeta,
        foodName.isAcceptableOrUnknown(data['foodName']!, _foodNameMeta),
      );
    } else if (isInserting) {
      context.missing(_foodNameMeta);
    }
    if (data.containsKey('feedGranuleOptText')) {
      context.handle(
        _feedGranuleOptTextMeta,
        feedGranuleOptText.isAcceptableOrUnknown(
          data['feedGranuleOptText']!,
          _feedGranuleOptTextMeta,
        ),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {feedID};
  @override
  Feed map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Feed(
      feedID: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}feedID'],
      )!,
      foodName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}foodName'],
      )!,
      startDate: $FeedsTable.$converterstartDaten.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}startDate'],
        ),
      ),
      endDate: $FeedsTable.$converterendDaten.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}endDate'],
        ),
      ),
      feedGranuleOptText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}feedGranuleOptText'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
    );
  }

  @override
  $FeedsTable createAlias(String alias) {
    return $FeedsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, String> $converterstartDate =
      const DateOnlyConverter();
  static TypeConverter<DateTime?, String?> $converterstartDaten =
      NullAwareTypeConverter.wrap($converterstartDate);
  static TypeConverter<DateTime, String> $converterendDate =
      const DateOnlyConverter();
  static TypeConverter<DateTime?, String?> $converterendDaten =
      NullAwareTypeConverter.wrap($converterendDate);
}

class FeedsCompanion extends UpdateCompanion<Feed> {
  final Value<int> feedID;
  final Value<String> foodName;
  final Value<DateTime?> startDate;
  final Value<DateTime?> endDate;
  final Value<String?> feedGranuleOptText;
  final Value<String?> note;
  const FeedsCompanion({
    this.feedID = const Value.absent(),
    this.foodName = const Value.absent(),
    this.startDate = const Value.absent(),
    this.endDate = const Value.absent(),
    this.feedGranuleOptText = const Value.absent(),
    this.note = const Value.absent(),
  });
  FeedsCompanion.insert({
    this.feedID = const Value.absent(),
    required String foodName,
    this.startDate = const Value.absent(),
    this.endDate = const Value.absent(),
    this.feedGranuleOptText = const Value.absent(),
    this.note = const Value.absent(),
  }) : foodName = Value(foodName);
  static Insertable<Feed> custom({
    Expression<int>? feedID,
    Expression<String>? foodName,
    Expression<String>? startDate,
    Expression<String>? endDate,
    Expression<String>? feedGranuleOptText,
    Expression<String>? note,
  }) {
    return RawValuesInsertable({
      if (feedID != null) 'feedID': feedID,
      if (foodName != null) 'foodName': foodName,
      if (startDate != null) 'startDate': startDate,
      if (endDate != null) 'endDate': endDate,
      if (feedGranuleOptText != null) 'feedGranuleOptText': feedGranuleOptText,
      if (note != null) 'note': note,
    });
  }

  FeedsCompanion copyWith({
    Value<int>? feedID,
    Value<String>? foodName,
    Value<DateTime?>? startDate,
    Value<DateTime?>? endDate,
    Value<String?>? feedGranuleOptText,
    Value<String?>? note,
  }) {
    return FeedsCompanion(
      feedID: feedID ?? this.feedID,
      foodName: foodName ?? this.foodName,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      feedGranuleOptText: feedGranuleOptText ?? this.feedGranuleOptText,
      note: note ?? this.note,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (feedID.present) {
      map['feedID'] = Variable<int>(feedID.value);
    }
    if (foodName.present) {
      map['foodName'] = Variable<String>(foodName.value);
    }
    if (startDate.present) {
      map['startDate'] = Variable<String>(
        $FeedsTable.$converterstartDaten.toSql(startDate.value),
      );
    }
    if (endDate.present) {
      map['endDate'] = Variable<String>(
        $FeedsTable.$converterendDaten.toSql(endDate.value),
      );
    }
    if (feedGranuleOptText.present) {
      map['feedGranuleOptText'] = Variable<String>(feedGranuleOptText.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FeedsCompanion(')
          ..write('feedID: $feedID, ')
          ..write('foodName: $foodName, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('feedGranuleOptText: $feedGranuleOptText, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }
}

class $FeedAcceptancesTable extends FeedAcceptances
    with TableInfo<$FeedAcceptancesTable, FeedAcceptance> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FeedAcceptancesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _feedAcptIDMeta = const VerificationMeta(
    'feedAcptID',
  );
  @override
  late final GeneratedColumn<int> feedAcptID = GeneratedColumn<int>(
    'feedAcptID',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _feedIDMeta = const VerificationMeta('feedID');
  @override
  late final GeneratedColumn<int> feedID = GeneratedColumn<int>(
    'feedID',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES feeds (feedID) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _catIDMeta = const VerificationMeta('catID');
  @override
  late final GeneratedColumn<int> catID = GeneratedColumn<int>(
    'catID',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES cats (catID) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _acceptanceOptTextMeta = const VerificationMeta(
    'acceptanceOptText',
  );
  @override
  late final GeneratedColumn<String> acceptanceOptText =
      GeneratedColumn<String>(
        'acceptanceOptText',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    feedAcptID,
    feedID,
    catID,
    acceptanceOptText,
    note,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'feedAcceptances';
  @override
  VerificationContext validateIntegrity(
    Insertable<FeedAcceptance> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('feedAcptID')) {
      context.handle(
        _feedAcptIDMeta,
        feedAcptID.isAcceptableOrUnknown(data['feedAcptID']!, _feedAcptIDMeta),
      );
    }
    if (data.containsKey('feedID')) {
      context.handle(
        _feedIDMeta,
        feedID.isAcceptableOrUnknown(data['feedID']!, _feedIDMeta),
      );
    } else if (isInserting) {
      context.missing(_feedIDMeta);
    }
    if (data.containsKey('catID')) {
      context.handle(
        _catIDMeta,
        catID.isAcceptableOrUnknown(data['catID']!, _catIDMeta),
      );
    } else if (isInserting) {
      context.missing(_catIDMeta);
    }
    if (data.containsKey('acceptanceOptText')) {
      context.handle(
        _acceptanceOptTextMeta,
        acceptanceOptText.isAcceptableOrUnknown(
          data['acceptanceOptText']!,
          _acceptanceOptTextMeta,
        ),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {feedAcptID};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {feedID, catID},
  ];
  @override
  FeedAcceptance map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FeedAcceptance(
      feedAcptID: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}feedAcptID'],
      )!,
      feedID: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}feedID'],
      )!,
      catID: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}catID'],
      )!,
      acceptanceOptText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}acceptanceOptText'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
    );
  }

  @override
  $FeedAcceptancesTable createAlias(String alias) {
    return $FeedAcceptancesTable(attachedDatabase, alias);
  }
}

class FeedAcceptancesCompanion extends UpdateCompanion<FeedAcceptance> {
  final Value<int> feedAcptID;
  final Value<int> feedID;
  final Value<int> catID;
  final Value<String?> acceptanceOptText;
  final Value<String?> note;
  const FeedAcceptancesCompanion({
    this.feedAcptID = const Value.absent(),
    this.feedID = const Value.absent(),
    this.catID = const Value.absent(),
    this.acceptanceOptText = const Value.absent(),
    this.note = const Value.absent(),
  });
  FeedAcceptancesCompanion.insert({
    this.feedAcptID = const Value.absent(),
    required int feedID,
    required int catID,
    this.acceptanceOptText = const Value.absent(),
    this.note = const Value.absent(),
  }) : feedID = Value(feedID),
       catID = Value(catID);
  static Insertable<FeedAcceptance> custom({
    Expression<int>? feedAcptID,
    Expression<int>? feedID,
    Expression<int>? catID,
    Expression<String>? acceptanceOptText,
    Expression<String>? note,
  }) {
    return RawValuesInsertable({
      if (feedAcptID != null) 'feedAcptID': feedAcptID,
      if (feedID != null) 'feedID': feedID,
      if (catID != null) 'catID': catID,
      if (acceptanceOptText != null) 'acceptanceOptText': acceptanceOptText,
      if (note != null) 'note': note,
    });
  }

  FeedAcceptancesCompanion copyWith({
    Value<int>? feedAcptID,
    Value<int>? feedID,
    Value<int>? catID,
    Value<String?>? acceptanceOptText,
    Value<String?>? note,
  }) {
    return FeedAcceptancesCompanion(
      feedAcptID: feedAcptID ?? this.feedAcptID,
      feedID: feedID ?? this.feedID,
      catID: catID ?? this.catID,
      acceptanceOptText: acceptanceOptText ?? this.acceptanceOptText,
      note: note ?? this.note,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (feedAcptID.present) {
      map['feedAcptID'] = Variable<int>(feedAcptID.value);
    }
    if (feedID.present) {
      map['feedID'] = Variable<int>(feedID.value);
    }
    if (catID.present) {
      map['catID'] = Variable<int>(catID.value);
    }
    if (acceptanceOptText.present) {
      map['acceptanceOptText'] = Variable<String>(acceptanceOptText.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FeedAcceptancesCompanion(')
          ..write('feedAcptID: $feedAcptID, ')
          ..write('feedID: $feedID, ')
          ..write('catID: $catID, ')
          ..write('acceptanceOptText: $acceptanceOptText, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }
}

class $SymptomRecordsTable extends SymptomRecords
    with TableInfo<$SymptomRecordsTable, SymptomRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SymptomRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _symRecIDMeta = const VerificationMeta(
    'symRecID',
  );
  @override
  late final GeneratedColumn<int> symRecID = GeneratedColumn<int>(
    'symRecID',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _catIDMeta = const VerificationMeta('catID');
  @override
  late final GeneratedColumn<int> catID = GeneratedColumn<int>(
    'catID',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES cats (catID) ON DELETE CASCADE',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, String> eventDate =
      GeneratedColumn<String>(
        'eventDate',
        aliasedName,
        false,
        check: () => isDateOnlyText(eventDate),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($SymptomRecordsTable.$convertereventDate);
  @override
  late final GeneratedColumnWithTypeConverter<SymptomType, String> symptomType =
      GeneratedColumn<String>(
        'symptomType',
        aliasedName,
        false,
        check: () => symptomType.isIn(SymptomType.values.map((e) => e.name)),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<SymptomType>($SymptomRecordsTable.$convertersymptomType);
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    symRecID,
    catID,
    eventDate,
    symptomType,
    note,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'symptomRecords';
  @override
  VerificationContext validateIntegrity(
    Insertable<SymptomRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('symRecID')) {
      context.handle(
        _symRecIDMeta,
        symRecID.isAcceptableOrUnknown(data['symRecID']!, _symRecIDMeta),
      );
    }
    if (data.containsKey('catID')) {
      context.handle(
        _catIDMeta,
        catID.isAcceptableOrUnknown(data['catID']!, _catIDMeta),
      );
    } else if (isInserting) {
      context.missing(_catIDMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {symRecID};
  @override
  SymptomRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SymptomRecord(
      symRecID: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}symRecID'],
      )!,
      catID: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}catID'],
      )!,
      eventDate: $SymptomRecordsTable.$convertereventDate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}eventDate'],
        )!,
      ),
      symptomType: $SymptomRecordsTable.$convertersymptomType.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}symptomType'],
        )!,
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
    );
  }

  @override
  $SymptomRecordsTable createAlias(String alias) {
    return $SymptomRecordsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, String> $convertereventDate =
      const DateOnlyConverter();
  static JsonTypeConverter2<SymptomType, String, String> $convertersymptomType =
      const EnumNameConverter<SymptomType>(SymptomType.values);
}

class SymptomRecordsCompanion extends UpdateCompanion<SymptomRecord> {
  final Value<int> symRecID;
  final Value<int> catID;
  final Value<DateTime> eventDate;
  final Value<SymptomType> symptomType;
  final Value<String?> note;
  const SymptomRecordsCompanion({
    this.symRecID = const Value.absent(),
    this.catID = const Value.absent(),
    this.eventDate = const Value.absent(),
    this.symptomType = const Value.absent(),
    this.note = const Value.absent(),
  });
  SymptomRecordsCompanion.insert({
    this.symRecID = const Value.absent(),
    required int catID,
    required DateTime eventDate,
    required SymptomType symptomType,
    this.note = const Value.absent(),
  }) : catID = Value(catID),
       eventDate = Value(eventDate),
       symptomType = Value(symptomType);
  static Insertable<SymptomRecord> custom({
    Expression<int>? symRecID,
    Expression<int>? catID,
    Expression<String>? eventDate,
    Expression<String>? symptomType,
    Expression<String>? note,
  }) {
    return RawValuesInsertable({
      if (symRecID != null) 'symRecID': symRecID,
      if (catID != null) 'catID': catID,
      if (eventDate != null) 'eventDate': eventDate,
      if (symptomType != null) 'symptomType': symptomType,
      if (note != null) 'note': note,
    });
  }

  SymptomRecordsCompanion copyWith({
    Value<int>? symRecID,
    Value<int>? catID,
    Value<DateTime>? eventDate,
    Value<SymptomType>? symptomType,
    Value<String?>? note,
  }) {
    return SymptomRecordsCompanion(
      symRecID: symRecID ?? this.symRecID,
      catID: catID ?? this.catID,
      eventDate: eventDate ?? this.eventDate,
      symptomType: symptomType ?? this.symptomType,
      note: note ?? this.note,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (symRecID.present) {
      map['symRecID'] = Variable<int>(symRecID.value);
    }
    if (catID.present) {
      map['catID'] = Variable<int>(catID.value);
    }
    if (eventDate.present) {
      map['eventDate'] = Variable<String>(
        $SymptomRecordsTable.$convertereventDate.toSql(eventDate.value),
      );
    }
    if (symptomType.present) {
      map['symptomType'] = Variable<String>(
        $SymptomRecordsTable.$convertersymptomType.toSql(symptomType.value),
      );
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SymptomRecordsCompanion(')
          ..write('symRecID: $symRecID, ')
          ..write('catID: $catID, ')
          ..write('eventDate: $eventDate, ')
          ..write('symptomType: $symptomType, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }
}

class $WaterObservationsTable extends WaterObservations
    with TableInfo<$WaterObservationsTable, WaterObservation> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WaterObservationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _waterObsIDMeta = const VerificationMeta(
    'waterObsID',
  );
  @override
  late final GeneratedColumn<int> waterObsID = GeneratedColumn<int>(
    'waterObsID',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _catIDMeta = const VerificationMeta('catID');
  @override
  late final GeneratedColumn<int> catID = GeneratedColumn<int>(
    'catID',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES cats (catID) ON DELETE CASCADE',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, String> eventDate =
      GeneratedColumn<String>(
        'eventDate',
        aliasedName,
        false,
        check: () => isDateOnlyText(eventDate),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($WaterObservationsTable.$convertereventDate);
  static const VerificationMeta _waterLevelOptTextMeta = const VerificationMeta(
    'waterLevelOptText',
  );
  @override
  late final GeneratedColumn<String> waterLevelOptText =
      GeneratedColumn<String>(
        'waterLevelOptText',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    waterObsID,
    catID,
    eventDate,
    waterLevelOptText,
    note,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'waterObservations';
  @override
  VerificationContext validateIntegrity(
    Insertable<WaterObservation> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('waterObsID')) {
      context.handle(
        _waterObsIDMeta,
        waterObsID.isAcceptableOrUnknown(data['waterObsID']!, _waterObsIDMeta),
      );
    }
    if (data.containsKey('catID')) {
      context.handle(
        _catIDMeta,
        catID.isAcceptableOrUnknown(data['catID']!, _catIDMeta),
      );
    } else if (isInserting) {
      context.missing(_catIDMeta);
    }
    if (data.containsKey('waterLevelOptText')) {
      context.handle(
        _waterLevelOptTextMeta,
        waterLevelOptText.isAcceptableOrUnknown(
          data['waterLevelOptText']!,
          _waterLevelOptTextMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_waterLevelOptTextMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {waterObsID};
  @override
  WaterObservation map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WaterObservation(
      waterObsID: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}waterObsID'],
      )!,
      catID: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}catID'],
      )!,
      eventDate: $WaterObservationsTable.$convertereventDate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}eventDate'],
        )!,
      ),
      waterLevelOptText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}waterLevelOptText'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
    );
  }

  @override
  $WaterObservationsTable createAlias(String alias) {
    return $WaterObservationsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, String> $convertereventDate =
      const DateOnlyConverter();
}

class WaterObservationsCompanion extends UpdateCompanion<WaterObservation> {
  final Value<int> waterObsID;
  final Value<int> catID;
  final Value<DateTime> eventDate;
  final Value<String> waterLevelOptText;
  final Value<String?> note;
  const WaterObservationsCompanion({
    this.waterObsID = const Value.absent(),
    this.catID = const Value.absent(),
    this.eventDate = const Value.absent(),
    this.waterLevelOptText = const Value.absent(),
    this.note = const Value.absent(),
  });
  WaterObservationsCompanion.insert({
    this.waterObsID = const Value.absent(),
    required int catID,
    required DateTime eventDate,
    required String waterLevelOptText,
    this.note = const Value.absent(),
  }) : catID = Value(catID),
       eventDate = Value(eventDate),
       waterLevelOptText = Value(waterLevelOptText);
  static Insertable<WaterObservation> custom({
    Expression<int>? waterObsID,
    Expression<int>? catID,
    Expression<String>? eventDate,
    Expression<String>? waterLevelOptText,
    Expression<String>? note,
  }) {
    return RawValuesInsertable({
      if (waterObsID != null) 'waterObsID': waterObsID,
      if (catID != null) 'catID': catID,
      if (eventDate != null) 'eventDate': eventDate,
      if (waterLevelOptText != null) 'waterLevelOptText': waterLevelOptText,
      if (note != null) 'note': note,
    });
  }

  WaterObservationsCompanion copyWith({
    Value<int>? waterObsID,
    Value<int>? catID,
    Value<DateTime>? eventDate,
    Value<String>? waterLevelOptText,
    Value<String?>? note,
  }) {
    return WaterObservationsCompanion(
      waterObsID: waterObsID ?? this.waterObsID,
      catID: catID ?? this.catID,
      eventDate: eventDate ?? this.eventDate,
      waterLevelOptText: waterLevelOptText ?? this.waterLevelOptText,
      note: note ?? this.note,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (waterObsID.present) {
      map['waterObsID'] = Variable<int>(waterObsID.value);
    }
    if (catID.present) {
      map['catID'] = Variable<int>(catID.value);
    }
    if (eventDate.present) {
      map['eventDate'] = Variable<String>(
        $WaterObservationsTable.$convertereventDate.toSql(eventDate.value),
      );
    }
    if (waterLevelOptText.present) {
      map['waterLevelOptText'] = Variable<String>(waterLevelOptText.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WaterObservationsCompanion(')
          ..write('waterObsID: $waterObsID, ')
          ..write('catID: $catID, ')
          ..write('eventDate: $eventDate, ')
          ..write('waterLevelOptText: $waterLevelOptText, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }
}

class $WeightRecordsTable extends WeightRecords
    with TableInfo<$WeightRecordsTable, WeightRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WeightRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _wgtRecIDMeta = const VerificationMeta(
    'wgtRecID',
  );
  @override
  late final GeneratedColumn<int> wgtRecID = GeneratedColumn<int>(
    'wgtRecID',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _catIDMeta = const VerificationMeta('catID');
  @override
  late final GeneratedColumn<int> catID = GeneratedColumn<int>(
    'catID',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES cats (catID) ON DELETE CASCADE',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, String> eventDate =
      GeneratedColumn<String>(
        'eventDate',
        aliasedName,
        false,
        check: () => isDateOnlyText(eventDate),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($WeightRecordsTable.$convertereventDate);
  static const VerificationMeta _weightInGramsMeta = const VerificationMeta(
    'weightInGrams',
  );
  @override
  late final GeneratedColumn<int> weightInGrams = GeneratedColumn<int>(
    'weightInGrams',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    wgtRecID,
    catID,
    eventDate,
    weightInGrams,
    note,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'weightRecords';
  @override
  VerificationContext validateIntegrity(
    Insertable<WeightRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('wgtRecID')) {
      context.handle(
        _wgtRecIDMeta,
        wgtRecID.isAcceptableOrUnknown(data['wgtRecID']!, _wgtRecIDMeta),
      );
    }
    if (data.containsKey('catID')) {
      context.handle(
        _catIDMeta,
        catID.isAcceptableOrUnknown(data['catID']!, _catIDMeta),
      );
    } else if (isInserting) {
      context.missing(_catIDMeta);
    }
    if (data.containsKey('weightInGrams')) {
      context.handle(
        _weightInGramsMeta,
        weightInGrams.isAcceptableOrUnknown(
          data['weightInGrams']!,
          _weightInGramsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_weightInGramsMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {wgtRecID};
  @override
  WeightRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WeightRecord(
      wgtRecID: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}wgtRecID'],
      )!,
      catID: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}catID'],
      )!,
      eventDate: $WeightRecordsTable.$convertereventDate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}eventDate'],
        )!,
      ),
      weightInGrams: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}weightInGrams'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
    );
  }

  @override
  $WeightRecordsTable createAlias(String alias) {
    return $WeightRecordsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, String> $convertereventDate =
      const DateOnlyConverter();
}

class WeightRecordsCompanion extends UpdateCompanion<WeightRecord> {
  final Value<int> wgtRecID;
  final Value<int> catID;
  final Value<DateTime> eventDate;
  final Value<int> weightInGrams;
  final Value<String?> note;
  const WeightRecordsCompanion({
    this.wgtRecID = const Value.absent(),
    this.catID = const Value.absent(),
    this.eventDate = const Value.absent(),
    this.weightInGrams = const Value.absent(),
    this.note = const Value.absent(),
  });
  WeightRecordsCompanion.insert({
    this.wgtRecID = const Value.absent(),
    required int catID,
    required DateTime eventDate,
    required int weightInGrams,
    this.note = const Value.absent(),
  }) : catID = Value(catID),
       eventDate = Value(eventDate),
       weightInGrams = Value(weightInGrams);
  static Insertable<WeightRecord> custom({
    Expression<int>? wgtRecID,
    Expression<int>? catID,
    Expression<String>? eventDate,
    Expression<int>? weightInGrams,
    Expression<String>? note,
  }) {
    return RawValuesInsertable({
      if (wgtRecID != null) 'wgtRecID': wgtRecID,
      if (catID != null) 'catID': catID,
      if (eventDate != null) 'eventDate': eventDate,
      if (weightInGrams != null) 'weightInGrams': weightInGrams,
      if (note != null) 'note': note,
    });
  }

  WeightRecordsCompanion copyWith({
    Value<int>? wgtRecID,
    Value<int>? catID,
    Value<DateTime>? eventDate,
    Value<int>? weightInGrams,
    Value<String?>? note,
  }) {
    return WeightRecordsCompanion(
      wgtRecID: wgtRecID ?? this.wgtRecID,
      catID: catID ?? this.catID,
      eventDate: eventDate ?? this.eventDate,
      weightInGrams: weightInGrams ?? this.weightInGrams,
      note: note ?? this.note,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (wgtRecID.present) {
      map['wgtRecID'] = Variable<int>(wgtRecID.value);
    }
    if (catID.present) {
      map['catID'] = Variable<int>(catID.value);
    }
    if (eventDate.present) {
      map['eventDate'] = Variable<String>(
        $WeightRecordsTable.$convertereventDate.toSql(eventDate.value),
      );
    }
    if (weightInGrams.present) {
      map['weightInGrams'] = Variable<int>(weightInGrams.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WeightRecordsCompanion(')
          ..write('wgtRecID: $wgtRecID, ')
          ..write('catID: $catID, ')
          ..write('eventDate: $eventDate, ')
          ..write('weightInGrams: $weightInGrams, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }
}

class $MedicalRecordsTable extends MedicalRecords
    with TableInfo<$MedicalRecordsTable, MedicalRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MedicalRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _medRecIDMeta = const VerificationMeta(
    'medRecID',
  );
  @override
  late final GeneratedColumn<int> medRecID = GeneratedColumn<int>(
    'medRecID',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _catIDMeta = const VerificationMeta('catID');
  @override
  late final GeneratedColumn<int> catID = GeneratedColumn<int>(
    'catID',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES cats (catID) ON DELETE CASCADE',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, String> eventDate =
      GeneratedColumn<String>(
        'eventDate',
        aliasedName,
        false,
        check: () => isDateOnlyText(eventDate),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($MedicalRecordsTable.$convertereventDate);
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _costAmountMeta = const VerificationMeta(
    'costAmount',
  );
  @override
  late final GeneratedColumn<int> costAmount = GeneratedColumn<int>(
    'costAmount',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    medRecID,
    catID,
    eventDate,
    reason,
    costAmount,
    note,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'medicalRecords';
  @override
  VerificationContext validateIntegrity(
    Insertable<MedicalRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('medRecID')) {
      context.handle(
        _medRecIDMeta,
        medRecID.isAcceptableOrUnknown(data['medRecID']!, _medRecIDMeta),
      );
    }
    if (data.containsKey('catID')) {
      context.handle(
        _catIDMeta,
        catID.isAcceptableOrUnknown(data['catID']!, _catIDMeta),
      );
    } else if (isInserting) {
      context.missing(_catIDMeta);
    }
    if (data.containsKey('reason')) {
      context.handle(
        _reasonMeta,
        reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta),
      );
    } else if (isInserting) {
      context.missing(_reasonMeta);
    }
    if (data.containsKey('costAmount')) {
      context.handle(
        _costAmountMeta,
        costAmount.isAcceptableOrUnknown(data['costAmount']!, _costAmountMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {medRecID};
  @override
  MedicalRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MedicalRecord(
      medRecID: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}medRecID'],
      )!,
      catID: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}catID'],
      )!,
      eventDate: $MedicalRecordsTable.$convertereventDate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}eventDate'],
        )!,
      ),
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      )!,
      costAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}costAmount'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
    );
  }

  @override
  $MedicalRecordsTable createAlias(String alias) {
    return $MedicalRecordsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, String> $convertereventDate =
      const DateOnlyConverter();
}

class MedicalRecordsCompanion extends UpdateCompanion<MedicalRecord> {
  final Value<int> medRecID;
  final Value<int> catID;
  final Value<DateTime> eventDate;
  final Value<String> reason;
  final Value<int?> costAmount;
  final Value<String?> note;
  const MedicalRecordsCompanion({
    this.medRecID = const Value.absent(),
    this.catID = const Value.absent(),
    this.eventDate = const Value.absent(),
    this.reason = const Value.absent(),
    this.costAmount = const Value.absent(),
    this.note = const Value.absent(),
  });
  MedicalRecordsCompanion.insert({
    this.medRecID = const Value.absent(),
    required int catID,
    required DateTime eventDate,
    required String reason,
    this.costAmount = const Value.absent(),
    this.note = const Value.absent(),
  }) : catID = Value(catID),
       eventDate = Value(eventDate),
       reason = Value(reason);
  static Insertable<MedicalRecord> custom({
    Expression<int>? medRecID,
    Expression<int>? catID,
    Expression<String>? eventDate,
    Expression<String>? reason,
    Expression<int>? costAmount,
    Expression<String>? note,
  }) {
    return RawValuesInsertable({
      if (medRecID != null) 'medRecID': medRecID,
      if (catID != null) 'catID': catID,
      if (eventDate != null) 'eventDate': eventDate,
      if (reason != null) 'reason': reason,
      if (costAmount != null) 'costAmount': costAmount,
      if (note != null) 'note': note,
    });
  }

  MedicalRecordsCompanion copyWith({
    Value<int>? medRecID,
    Value<int>? catID,
    Value<DateTime>? eventDate,
    Value<String>? reason,
    Value<int?>? costAmount,
    Value<String?>? note,
  }) {
    return MedicalRecordsCompanion(
      medRecID: medRecID ?? this.medRecID,
      catID: catID ?? this.catID,
      eventDate: eventDate ?? this.eventDate,
      reason: reason ?? this.reason,
      costAmount: costAmount ?? this.costAmount,
      note: note ?? this.note,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (medRecID.present) {
      map['medRecID'] = Variable<int>(medRecID.value);
    }
    if (catID.present) {
      map['catID'] = Variable<int>(catID.value);
    }
    if (eventDate.present) {
      map['eventDate'] = Variable<String>(
        $MedicalRecordsTable.$convertereventDate.toSql(eventDate.value),
      );
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (costAmount.present) {
      map['costAmount'] = Variable<int>(costAmount.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MedicalRecordsCompanion(')
          ..write('medRecID: $medRecID, ')
          ..write('catID: $catID, ')
          ..write('eventDate: $eventDate, ')
          ..write('reason: $reason, ')
          ..write('costAmount: $costAmount, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }
}

class $ExcretionRecordsTable extends ExcretionRecords
    with TableInfo<$ExcretionRecordsTable, ExcretionRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ExcretionRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _excRecIDMeta = const VerificationMeta(
    'excRecID',
  );
  @override
  late final GeneratedColumn<int> excRecID = GeneratedColumn<int>(
    'excRecID',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _catIDMeta = const VerificationMeta('catID');
  @override
  late final GeneratedColumn<int> catID = GeneratedColumn<int>(
    'catID',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES cats (catID) ON DELETE CASCADE',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, String> eventDate =
      GeneratedColumn<String>(
        'eventDate',
        aliasedName,
        false,
        check: () => isDateOnlyText(eventDate),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($ExcretionRecordsTable.$convertereventDate);
  @override
  late final GeneratedColumnWithTypeConverter<Duration?, String> eventTime =
      GeneratedColumn<String>(
        'eventTime',
        aliasedName,
        true,
        check: () => isTimeOnlyText(eventTime),
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Duration?>($ExcretionRecordsTable.$convertereventTimen);
  @override
  late final GeneratedColumnWithTypeConverter<ExcretionType, String>
  excretionType =
      GeneratedColumn<String>(
        'excretionType',
        aliasedName,
        false,
        check: () =>
            excretionType.isIn(ExcretionType.values.map((e) => e.name)),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ExcretionType>(
        $ExcretionRecordsTable.$converterexcretionType,
      );
  static const VerificationMeta _stoolGranuleOptTextMeta =
      const VerificationMeta('stoolGranuleOptText');
  @override
  late final GeneratedColumn<String> stoolGranuleOptText =
      GeneratedColumn<String>(
        'stoolGranuleOptText',
        aliasedName,
        true,
        check: () =>
            excretionType.equals(ExcretionType.stool.name) |
            stoolGranuleOptText.isNull(),
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _stoolTexOptTextMeta = const VerificationMeta(
    'stoolTexOptText',
  );
  @override
  late final GeneratedColumn<String> stoolTexOptText = GeneratedColumn<String>(
    'stoolTexOptText',
    aliasedName,
    true,
    check: () =>
        excretionType.equals(ExcretionType.stool.name) |
        stoolTexOptText.isNull(),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _urineCondOptTextMeta = const VerificationMeta(
    'urineCondOptText',
  );
  @override
  late final GeneratedColumn<String> urineCondOptText = GeneratedColumn<String>(
    'urineCondOptText',
    aliasedName,
    true,
    check: () =>
        excretionType.equals(ExcretionType.urine.name) |
        urineCondOptText.isNull(),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    excRecID,
    catID,
    eventDate,
    eventTime,
    excretionType,
    stoolGranuleOptText,
    stoolTexOptText,
    urineCondOptText,
    note,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'excretionRecords';
  @override
  VerificationContext validateIntegrity(
    Insertable<ExcretionRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('excRecID')) {
      context.handle(
        _excRecIDMeta,
        excRecID.isAcceptableOrUnknown(data['excRecID']!, _excRecIDMeta),
      );
    }
    if (data.containsKey('catID')) {
      context.handle(
        _catIDMeta,
        catID.isAcceptableOrUnknown(data['catID']!, _catIDMeta),
      );
    } else if (isInserting) {
      context.missing(_catIDMeta);
    }
    if (data.containsKey('stoolGranuleOptText')) {
      context.handle(
        _stoolGranuleOptTextMeta,
        stoolGranuleOptText.isAcceptableOrUnknown(
          data['stoolGranuleOptText']!,
          _stoolGranuleOptTextMeta,
        ),
      );
    }
    if (data.containsKey('stoolTexOptText')) {
      context.handle(
        _stoolTexOptTextMeta,
        stoolTexOptText.isAcceptableOrUnknown(
          data['stoolTexOptText']!,
          _stoolTexOptTextMeta,
        ),
      );
    }
    if (data.containsKey('urineCondOptText')) {
      context.handle(
        _urineCondOptTextMeta,
        urineCondOptText.isAcceptableOrUnknown(
          data['urineCondOptText']!,
          _urineCondOptTextMeta,
        ),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {excRecID};
  @override
  ExcretionRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ExcretionRecord(
      excRecID: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}excRecID'],
      )!,
      catID: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}catID'],
      )!,
      eventDate: $ExcretionRecordsTable.$convertereventDate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}eventDate'],
        )!,
      ),
      eventTime: $ExcretionRecordsTable.$convertereventTimen.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}eventTime'],
        ),
      ),
      excretionType: $ExcretionRecordsTable.$converterexcretionType.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}excretionType'],
        )!,
      ),
      stoolGranuleOptText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}stoolGranuleOptText'],
      ),
      stoolTexOptText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}stoolTexOptText'],
      ),
      urineCondOptText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}urineCondOptText'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
    );
  }

  @override
  $ExcretionRecordsTable createAlias(String alias) {
    return $ExcretionRecordsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, String> $convertereventDate =
      const DateOnlyConverter();
  static TypeConverter<Duration, String> $convertereventTime =
      const TimeOnlyConverter();
  static TypeConverter<Duration?, String?> $convertereventTimen =
      NullAwareTypeConverter.wrap($convertereventTime);
  static JsonTypeConverter2<ExcretionType, String, String>
  $converterexcretionType = const EnumNameConverter<ExcretionType>(
    ExcretionType.values,
  );
}

class ExcretionRecordsCompanion extends UpdateCompanion<ExcretionRecord> {
  final Value<int> excRecID;
  final Value<int> catID;
  final Value<DateTime> eventDate;
  final Value<Duration?> eventTime;
  final Value<ExcretionType> excretionType;
  final Value<String?> stoolGranuleOptText;
  final Value<String?> stoolTexOptText;
  final Value<String?> urineCondOptText;
  final Value<String?> note;
  const ExcretionRecordsCompanion({
    this.excRecID = const Value.absent(),
    this.catID = const Value.absent(),
    this.eventDate = const Value.absent(),
    this.eventTime = const Value.absent(),
    this.excretionType = const Value.absent(),
    this.stoolGranuleOptText = const Value.absent(),
    this.stoolTexOptText = const Value.absent(),
    this.urineCondOptText = const Value.absent(),
    this.note = const Value.absent(),
  });
  ExcretionRecordsCompanion.insert({
    this.excRecID = const Value.absent(),
    required int catID,
    required DateTime eventDate,
    this.eventTime = const Value.absent(),
    required ExcretionType excretionType,
    this.stoolGranuleOptText = const Value.absent(),
    this.stoolTexOptText = const Value.absent(),
    this.urineCondOptText = const Value.absent(),
    this.note = const Value.absent(),
  }) : catID = Value(catID),
       eventDate = Value(eventDate),
       excretionType = Value(excretionType);
  static Insertable<ExcretionRecord> custom({
    Expression<int>? excRecID,
    Expression<int>? catID,
    Expression<String>? eventDate,
    Expression<String>? eventTime,
    Expression<String>? excretionType,
    Expression<String>? stoolGranuleOptText,
    Expression<String>? stoolTexOptText,
    Expression<String>? urineCondOptText,
    Expression<String>? note,
  }) {
    return RawValuesInsertable({
      if (excRecID != null) 'excRecID': excRecID,
      if (catID != null) 'catID': catID,
      if (eventDate != null) 'eventDate': eventDate,
      if (eventTime != null) 'eventTime': eventTime,
      if (excretionType != null) 'excretionType': excretionType,
      if (stoolGranuleOptText != null)
        'stoolGranuleOptText': stoolGranuleOptText,
      if (stoolTexOptText != null) 'stoolTexOptText': stoolTexOptText,
      if (urineCondOptText != null) 'urineCondOptText': urineCondOptText,
      if (note != null) 'note': note,
    });
  }

  ExcretionRecordsCompanion copyWith({
    Value<int>? excRecID,
    Value<int>? catID,
    Value<DateTime>? eventDate,
    Value<Duration?>? eventTime,
    Value<ExcretionType>? excretionType,
    Value<String?>? stoolGranuleOptText,
    Value<String?>? stoolTexOptText,
    Value<String?>? urineCondOptText,
    Value<String?>? note,
  }) {
    return ExcretionRecordsCompanion(
      excRecID: excRecID ?? this.excRecID,
      catID: catID ?? this.catID,
      eventDate: eventDate ?? this.eventDate,
      eventTime: eventTime ?? this.eventTime,
      excretionType: excretionType ?? this.excretionType,
      stoolGranuleOptText: stoolGranuleOptText ?? this.stoolGranuleOptText,
      stoolTexOptText: stoolTexOptText ?? this.stoolTexOptText,
      urineCondOptText: urineCondOptText ?? this.urineCondOptText,
      note: note ?? this.note,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (excRecID.present) {
      map['excRecID'] = Variable<int>(excRecID.value);
    }
    if (catID.present) {
      map['catID'] = Variable<int>(catID.value);
    }
    if (eventDate.present) {
      map['eventDate'] = Variable<String>(
        $ExcretionRecordsTable.$convertereventDate.toSql(eventDate.value),
      );
    }
    if (eventTime.present) {
      map['eventTime'] = Variable<String>(
        $ExcretionRecordsTable.$convertereventTimen.toSql(eventTime.value),
      );
    }
    if (excretionType.present) {
      map['excretionType'] = Variable<String>(
        $ExcretionRecordsTable.$converterexcretionType.toSql(
          excretionType.value,
        ),
      );
    }
    if (stoolGranuleOptText.present) {
      map['stoolGranuleOptText'] = Variable<String>(stoolGranuleOptText.value);
    }
    if (stoolTexOptText.present) {
      map['stoolTexOptText'] = Variable<String>(stoolTexOptText.value);
    }
    if (urineCondOptText.present) {
      map['urineCondOptText'] = Variable<String>(urineCondOptText.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExcretionRecordsCompanion(')
          ..write('excRecID: $excRecID, ')
          ..write('catID: $catID, ')
          ..write('eventDate: $eventDate, ')
          ..write('eventTime: $eventTime, ')
          ..write('excretionType: $excretionType, ')
          ..write('stoolGranuleOptText: $stoolGranuleOptText, ')
          ..write('stoolTexOptText: $stoolTexOptText, ')
          ..write('urineCondOptText: $urineCondOptText, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }
}

class $SyncMetasTable extends SyncMetas
    with TableInfo<$SyncMetasTable, SyncMeta> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncMetasTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _syncMetaIDMeta = const VerificationMeta(
    'syncMetaID',
  );
  @override
  late final GeneratedColumn<int> syncMetaID = GeneratedColumn<int>(
    'syncMetaID',
    aliasedName,
    false,
    check: () => syncMetaID.equals(1),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _googleAccountEmailMeta =
      const VerificationMeta('googleAccountEmail');
  @override
  late final GeneratedColumn<String> googleAccountEmail =
      GeneratedColumn<String>(
        'googleAccountEmail',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _lastSyncedAtMeta = const VerificationMeta(
    'lastSyncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastSyncedAt = GeneratedColumn<DateTime>(
    'lastSyncedAt',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _localModifiedAtMeta = const VerificationMeta(
    'localModifiedAt',
  );
  @override
  late final GeneratedColumn<DateTime> localModifiedAt =
      GeneratedColumn<DateTime>(
        'localModifiedAt',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _lastBackupIDMeta = const VerificationMeta(
    'lastBackupID',
  );
  @override
  late final GeneratedColumn<String> lastBackupID = GeneratedColumn<String>(
    'lastBackupID',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    syncMetaID,
    googleAccountEmail,
    lastSyncedAt,
    localModifiedAt,
    lastBackupID,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'syncMetas';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncMeta> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('syncMetaID')) {
      context.handle(
        _syncMetaIDMeta,
        syncMetaID.isAcceptableOrUnknown(data['syncMetaID']!, _syncMetaIDMeta),
      );
    }
    if (data.containsKey('googleAccountEmail')) {
      context.handle(
        _googleAccountEmailMeta,
        googleAccountEmail.isAcceptableOrUnknown(
          data['googleAccountEmail']!,
          _googleAccountEmailMeta,
        ),
      );
    }
    if (data.containsKey('lastSyncedAt')) {
      context.handle(
        _lastSyncedAtMeta,
        lastSyncedAt.isAcceptableOrUnknown(
          data['lastSyncedAt']!,
          _lastSyncedAtMeta,
        ),
      );
    }
    if (data.containsKey('localModifiedAt')) {
      context.handle(
        _localModifiedAtMeta,
        localModifiedAt.isAcceptableOrUnknown(
          data['localModifiedAt']!,
          _localModifiedAtMeta,
        ),
      );
    }
    if (data.containsKey('lastBackupID')) {
      context.handle(
        _lastBackupIDMeta,
        lastBackupID.isAcceptableOrUnknown(
          data['lastBackupID']!,
          _lastBackupIDMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {syncMetaID};
  @override
  SyncMeta map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncMeta(
      syncMetaID: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}syncMetaID'],
      )!,
      googleAccountEmail: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}googleAccountEmail'],
      ),
      lastSyncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}lastSyncedAt'],
      ),
      localModifiedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}localModifiedAt'],
      ),
      lastBackupID: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lastBackupID'],
      ),
    );
  }

  @override
  $SyncMetasTable createAlias(String alias) {
    return $SyncMetasTable(attachedDatabase, alias);
  }
}

class SyncMetasCompanion extends UpdateCompanion<SyncMeta> {
  final Value<int> syncMetaID;
  final Value<String?> googleAccountEmail;
  final Value<DateTime?> lastSyncedAt;
  final Value<DateTime?> localModifiedAt;
  final Value<String?> lastBackupID;
  const SyncMetasCompanion({
    this.syncMetaID = const Value.absent(),
    this.googleAccountEmail = const Value.absent(),
    this.lastSyncedAt = const Value.absent(),
    this.localModifiedAt = const Value.absent(),
    this.lastBackupID = const Value.absent(),
  });
  SyncMetasCompanion.insert({
    this.syncMetaID = const Value.absent(),
    this.googleAccountEmail = const Value.absent(),
    this.lastSyncedAt = const Value.absent(),
    this.localModifiedAt = const Value.absent(),
    this.lastBackupID = const Value.absent(),
  });
  static Insertable<SyncMeta> custom({
    Expression<int>? syncMetaID,
    Expression<String>? googleAccountEmail,
    Expression<DateTime>? lastSyncedAt,
    Expression<DateTime>? localModifiedAt,
    Expression<String>? lastBackupID,
  }) {
    return RawValuesInsertable({
      if (syncMetaID != null) 'syncMetaID': syncMetaID,
      if (googleAccountEmail != null) 'googleAccountEmail': googleAccountEmail,
      if (lastSyncedAt != null) 'lastSyncedAt': lastSyncedAt,
      if (localModifiedAt != null) 'localModifiedAt': localModifiedAt,
      if (lastBackupID != null) 'lastBackupID': lastBackupID,
    });
  }

  SyncMetasCompanion copyWith({
    Value<int>? syncMetaID,
    Value<String?>? googleAccountEmail,
    Value<DateTime?>? lastSyncedAt,
    Value<DateTime?>? localModifiedAt,
    Value<String?>? lastBackupID,
  }) {
    return SyncMetasCompanion(
      syncMetaID: syncMetaID ?? this.syncMetaID,
      googleAccountEmail: googleAccountEmail ?? this.googleAccountEmail,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      localModifiedAt: localModifiedAt ?? this.localModifiedAt,
      lastBackupID: lastBackupID ?? this.lastBackupID,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (syncMetaID.present) {
      map['syncMetaID'] = Variable<int>(syncMetaID.value);
    }
    if (googleAccountEmail.present) {
      map['googleAccountEmail'] = Variable<String>(googleAccountEmail.value);
    }
    if (lastSyncedAt.present) {
      map['lastSyncedAt'] = Variable<DateTime>(lastSyncedAt.value);
    }
    if (localModifiedAt.present) {
      map['localModifiedAt'] = Variable<DateTime>(localModifiedAt.value);
    }
    if (lastBackupID.present) {
      map['lastBackupID'] = Variable<String>(lastBackupID.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncMetasCompanion(')
          ..write('syncMetaID: $syncMetaID, ')
          ..write('googleAccountEmail: $googleAccountEmail, ')
          ..write('lastSyncedAt: $lastSyncedAt, ')
          ..write('localModifiedAt: $localModifiedAt, ')
          ..write('lastBackupID: $lastBackupID')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $CatsTable cats = $CatsTable(this);
  late final $CareDimensionsTable careDimensions = $CareDimensionsTable(this);
  late final $CareDimensionOptionsTable careDimensionOptions =
      $CareDimensionOptionsTable(this);
  late final $FeedsTable feeds = $FeedsTable(this);
  late final $FeedAcceptancesTable feedAcceptances = $FeedAcceptancesTable(
    this,
  );
  late final $SymptomRecordsTable symptomRecords = $SymptomRecordsTable(this);
  late final $WaterObservationsTable waterObservations =
      $WaterObservationsTable(this);
  late final $WeightRecordsTable weightRecords = $WeightRecordsTable(this);
  late final $MedicalRecordsTable medicalRecords = $MedicalRecordsTable(this);
  late final $ExcretionRecordsTable excretionRecords = $ExcretionRecordsTable(
    this,
  );
  late final $SyncMetasTable syncMetas = $SyncMetasTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    cats,
    careDimensions,
    careDimensionOptions,
    feeds,
    feedAcceptances,
    symptomRecords,
    waterObservations,
    weightRecords,
    medicalRecords,
    excretionRecords,
    syncMetas,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'careDimensions',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('careDimensionOptions', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'feeds',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('feedAcceptances', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'cats',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('feedAcceptances', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'cats',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('symptomRecords', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'cats',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('waterObservations', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'cats',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('weightRecords', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'cats',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('medicalRecords', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'cats',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('excretionRecords', kind: UpdateKind.delete)],
    ),
  ]);
  @override
  DriftDatabaseOptions get options =>
      const DriftDatabaseOptions(storeDateTimeAsText: true);
}

typedef $$CatsTableCreateCompanionBuilder = CatsCompanion Function({
  Value<int> catID,
  required String name,
  Value<DateTime?> birthDate,
  Value<bool> isArchived,
});
typedef $$CatsTableUpdateCompanionBuilder = CatsCompanion Function({
  Value<int> catID,
  Value<String> name,
  Value<DateTime?> birthDate,
  Value<bool> isArchived,
});

final class $$CatsTableReferences
    extends BaseReferences<_$AppDatabase, $CatsTable, Cat> {
  $$CatsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$FeedAcceptancesTable, List<FeedAcceptance>>
  _feedAcceptancesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.feedAcceptances,
    aliasName: 'cats__catID__feedAcceptances__catID',
  );

  $$FeedAcceptancesTableProcessedTableManager get feedAcceptancesRefs {
    final manager = $$FeedAcceptancesTableTableManager(
      $_db,
      $_db.feedAcceptances,
    ).filter((f) => f.catID.catID.sqlEquals($_itemColumn<int>('catID')!));

    final cache = $_typedResult.readTableOrNull(
      _feedAcceptancesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SymptomRecordsTable, List<SymptomRecord>>
  _symptomRecordsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.symptomRecords,
    aliasName: 'cats__catID__symptomRecords__catID',
  );

  $$SymptomRecordsTableProcessedTableManager get symptomRecordsRefs {
    final manager = $$SymptomRecordsTableTableManager(
      $_db,
      $_db.symptomRecords,
    ).filter((f) => f.catID.catID.sqlEquals($_itemColumn<int>('catID')!));

    final cache = $_typedResult.readTableOrNull(_symptomRecordsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$WaterObservationsTable, List<WaterObservation>>
  _waterObservationsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.waterObservations,
        aliasName: 'cats__catID__waterObservations__catID',
      );

  $$WaterObservationsTableProcessedTableManager get waterObservationsRefs {
    final manager = $$WaterObservationsTableTableManager(
      $_db,
      $_db.waterObservations,
    ).filter((f) => f.catID.catID.sqlEquals($_itemColumn<int>('catID')!));

    final cache = $_typedResult.readTableOrNull(
      _waterObservationsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$WeightRecordsTable, List<WeightRecord>>
  _weightRecordsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.weightRecords,
    aliasName: 'cats__catID__weightRecords__catID',
  );

  $$WeightRecordsTableProcessedTableManager get weightRecordsRefs {
    final manager = $$WeightRecordsTableTableManager(
      $_db,
      $_db.weightRecords,
    ).filter((f) => f.catID.catID.sqlEquals($_itemColumn<int>('catID')!));

    final cache = $_typedResult.readTableOrNull(_weightRecordsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$MedicalRecordsTable, List<MedicalRecord>>
  _medicalRecordsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.medicalRecords,
    aliasName: 'cats__catID__medicalRecords__catID',
  );

  $$MedicalRecordsTableProcessedTableManager get medicalRecordsRefs {
    final manager = $$MedicalRecordsTableTableManager(
      $_db,
      $_db.medicalRecords,
    ).filter((f) => f.catID.catID.sqlEquals($_itemColumn<int>('catID')!));

    final cache = $_typedResult.readTableOrNull(_medicalRecordsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ExcretionRecordsTable, List<ExcretionRecord>>
  _excretionRecordsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.excretionRecords,
    aliasName: 'cats__catID__excretionRecords__catID',
  );

  $$ExcretionRecordsTableProcessedTableManager get excretionRecordsRefs {
    final manager = $$ExcretionRecordsTableTableManager(
      $_db,
      $_db.excretionRecords,
    ).filter((f) => f.catID.catID.sqlEquals($_itemColumn<int>('catID')!));

    final cache = $_typedResult.readTableOrNull(
      _excretionRecordsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CatsTableFilterComposer extends Composer<_$AppDatabase, $CatsTable> {
  $$CatsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get catID => $composableBuilder(
    column: $table.catID,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, String> get birthDate =>
      $composableBuilder(
        column: $table.birthDate,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> feedAcceptancesRefs(
    Expression<bool> Function($$FeedAcceptancesTableFilterComposer f) f,
  ) {
    final $$FeedAcceptancesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catID,
      referencedTable: $db.feedAcceptances,
      getReferencedColumn: (t) => t.catID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FeedAcceptancesTableFilterComposer(
            $db: $db,
            $table: $db.feedAcceptances,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> symptomRecordsRefs(
    Expression<bool> Function($$SymptomRecordsTableFilterComposer f) f,
  ) {
    final $$SymptomRecordsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catID,
      referencedTable: $db.symptomRecords,
      getReferencedColumn: (t) => t.catID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SymptomRecordsTableFilterComposer(
            $db: $db,
            $table: $db.symptomRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> waterObservationsRefs(
    Expression<bool> Function($$WaterObservationsTableFilterComposer f) f,
  ) {
    final $$WaterObservationsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catID,
      referencedTable: $db.waterObservations,
      getReferencedColumn: (t) => t.catID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WaterObservationsTableFilterComposer(
            $db: $db,
            $table: $db.waterObservations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> weightRecordsRefs(
    Expression<bool> Function($$WeightRecordsTableFilterComposer f) f,
  ) {
    final $$WeightRecordsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catID,
      referencedTable: $db.weightRecords,
      getReferencedColumn: (t) => t.catID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WeightRecordsTableFilterComposer(
            $db: $db,
            $table: $db.weightRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> medicalRecordsRefs(
    Expression<bool> Function($$MedicalRecordsTableFilterComposer f) f,
  ) {
    final $$MedicalRecordsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catID,
      referencedTable: $db.medicalRecords,
      getReferencedColumn: (t) => t.catID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MedicalRecordsTableFilterComposer(
            $db: $db,
            $table: $db.medicalRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> excretionRecordsRefs(
    Expression<bool> Function($$ExcretionRecordsTableFilterComposer f) f,
  ) {
    final $$ExcretionRecordsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catID,
      referencedTable: $db.excretionRecords,
      getReferencedColumn: (t) => t.catID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExcretionRecordsTableFilterComposer(
            $db: $db,
            $table: $db.excretionRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CatsTableOrderingComposer extends Composer<_$AppDatabase, $CatsTable> {
  $$CatsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get catID => $composableBuilder(
    column: $table.catID,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get birthDate => $composableBuilder(
    column: $table.birthDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CatsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CatsTable> {
  $$CatsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get catID =>
      $composableBuilder(column: $table.catID, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, String> get birthDate =>
      $composableBuilder(column: $table.birthDate, builder: (column) => column);

  GeneratedColumn<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => column,
  );

  Expression<T> feedAcceptancesRefs<T extends Object>(
    Expression<T> Function($$FeedAcceptancesTableAnnotationComposer a) f,
  ) {
    final $$FeedAcceptancesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catID,
      referencedTable: $db.feedAcceptances,
      getReferencedColumn: (t) => t.catID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FeedAcceptancesTableAnnotationComposer(
            $db: $db,
            $table: $db.feedAcceptances,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> symptomRecordsRefs<T extends Object>(
    Expression<T> Function($$SymptomRecordsTableAnnotationComposer a) f,
  ) {
    final $$SymptomRecordsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catID,
      referencedTable: $db.symptomRecords,
      getReferencedColumn: (t) => t.catID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SymptomRecordsTableAnnotationComposer(
            $db: $db,
            $table: $db.symptomRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> waterObservationsRefs<T extends Object>(
    Expression<T> Function($$WaterObservationsTableAnnotationComposer a) f,
  ) {
    final $$WaterObservationsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.catID,
          referencedTable: $db.waterObservations,
          getReferencedColumn: (t) => t.catID,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$WaterObservationsTableAnnotationComposer(
                $db: $db,
                $table: $db.waterObservations,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> weightRecordsRefs<T extends Object>(
    Expression<T> Function($$WeightRecordsTableAnnotationComposer a) f,
  ) {
    final $$WeightRecordsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catID,
      referencedTable: $db.weightRecords,
      getReferencedColumn: (t) => t.catID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WeightRecordsTableAnnotationComposer(
            $db: $db,
            $table: $db.weightRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> medicalRecordsRefs<T extends Object>(
    Expression<T> Function($$MedicalRecordsTableAnnotationComposer a) f,
  ) {
    final $$MedicalRecordsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catID,
      referencedTable: $db.medicalRecords,
      getReferencedColumn: (t) => t.catID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MedicalRecordsTableAnnotationComposer(
            $db: $db,
            $table: $db.medicalRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> excretionRecordsRefs<T extends Object>(
    Expression<T> Function($$ExcretionRecordsTableAnnotationComposer a) f,
  ) {
    final $$ExcretionRecordsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catID,
      referencedTable: $db.excretionRecords,
      getReferencedColumn: (t) => t.catID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExcretionRecordsTableAnnotationComposer(
            $db: $db,
            $table: $db.excretionRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CatsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CatsTable,
          Cat,
          $$CatsTableFilterComposer,
          $$CatsTableOrderingComposer,
          $$CatsTableAnnotationComposer,
          $$CatsTableCreateCompanionBuilder,
          $$CatsTableUpdateCompanionBuilder,
          (Cat, $$CatsTableReferences),
          Cat,
          PrefetchHooks Function({
            bool feedAcceptancesRefs,
            bool symptomRecordsRefs,
            bool waterObservationsRefs,
            bool weightRecordsRefs,
            bool medicalRecordsRefs,
            bool excretionRecordsRefs,
          })
        > {
  $$CatsTableTableManager(_$AppDatabase db, $CatsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CatsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CatsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CatsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> catID = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<DateTime?> birthDate = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
              }) => CatsCompanion(
                catID: catID,
                name: name,
                birthDate: birthDate,
                isArchived: isArchived,
              ),
          createCompanionCallback:
              ({
                Value<int> catID = const Value.absent(),
                required String name,
                Value<DateTime?> birthDate = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
              }) => CatsCompanion.insert(
                catID: catID,
                name: name,
                birthDate: birthDate,
                isArchived: isArchived,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CatsTable, Cat>(table),
                  $$CatsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                feedAcceptancesRefs = false,
                symptomRecordsRefs = false,
                waterObservationsRefs = false,
                weightRecordsRefs = false,
                medicalRecordsRefs = false,
                excretionRecordsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (feedAcceptancesRefs) db.feedAcceptances,
                    if (symptomRecordsRefs) db.symptomRecords,
                    if (waterObservationsRefs) db.waterObservations,
                    if (weightRecordsRefs) db.weightRecords,
                    if (medicalRecordsRefs) db.medicalRecords,
                    if (excretionRecordsRefs) db.excretionRecords,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (feedAcceptancesRefs)
                        await $_getPrefetchedData<
                          Cat,
                          $CatsTable,
                          FeedAcceptance
                        >(
                          currentTable: table,
                          referencedTable: $$CatsTableReferences
                              ._feedAcceptancesRefsTable(db),
                          managerFromTypedResult: (p0) => $$CatsTableReferences(
                            db,
                            table,
                            p0,
                          ).feedAcceptancesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.catID == item.catID,
                              ),
                          typedResults: items,
                        ),
                      if (symptomRecordsRefs)
                        await $_getPrefetchedData<
                          Cat,
                          $CatsTable,
                          SymptomRecord
                        >(
                          currentTable: table,
                          referencedTable: $$CatsTableReferences
                              ._symptomRecordsRefsTable(db),
                          managerFromTypedResult: (p0) => $$CatsTableReferences(
                            db,
                            table,
                            p0,
                          ).symptomRecordsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.catID == item.catID,
                              ),
                          typedResults: items,
                        ),
                      if (waterObservationsRefs)
                        await $_getPrefetchedData<
                          Cat,
                          $CatsTable,
                          WaterObservation
                        >(
                          currentTable: table,
                          referencedTable: $$CatsTableReferences
                              ._waterObservationsRefsTable(db),
                          managerFromTypedResult: (p0) => $$CatsTableReferences(
                            db,
                            table,
                            p0,
                          ).waterObservationsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.catID == item.catID,
                              ),
                          typedResults: items,
                        ),
                      if (weightRecordsRefs)
                        await $_getPrefetchedData<
                          Cat,
                          $CatsTable,
                          WeightRecord
                        >(
                          currentTable: table,
                          referencedTable: $$CatsTableReferences
                              ._weightRecordsRefsTable(db),
                          managerFromTypedResult: (p0) => $$CatsTableReferences(
                            db,
                            table,
                            p0,
                          ).weightRecordsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.catID == item.catID,
                              ),
                          typedResults: items,
                        ),
                      if (medicalRecordsRefs)
                        await $_getPrefetchedData<
                          Cat,
                          $CatsTable,
                          MedicalRecord
                        >(
                          currentTable: table,
                          referencedTable: $$CatsTableReferences
                              ._medicalRecordsRefsTable(db),
                          managerFromTypedResult: (p0) => $$CatsTableReferences(
                            db,
                            table,
                            p0,
                          ).medicalRecordsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.catID == item.catID,
                              ),
                          typedResults: items,
                        ),
                      if (excretionRecordsRefs)
                        await $_getPrefetchedData<
                          Cat,
                          $CatsTable,
                          ExcretionRecord
                        >(
                          currentTable: table,
                          referencedTable: $$CatsTableReferences
                              ._excretionRecordsRefsTable(db),
                          managerFromTypedResult: (p0) => $$CatsTableReferences(
                            db,
                            table,
                            p0,
                          ).excretionRecordsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.catID == item.catID,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$CatsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CatsTable,
      Cat,
      $$CatsTableFilterComposer,
      $$CatsTableOrderingComposer,
      $$CatsTableAnnotationComposer,
      $$CatsTableCreateCompanionBuilder,
      $$CatsTableUpdateCompanionBuilder,
      (Cat, $$CatsTableReferences),
      Cat,
      PrefetchHooks Function({
        bool feedAcceptancesRefs,
        bool symptomRecordsRefs,
        bool waterObservationsRefs,
        bool weightRecordsRefs,
        bool medicalRecordsRefs,
        bool excretionRecordsRefs,
      })
    >;
typedef $$CareDimensionsTableCreateCompanionBuilder =
    CareDimensionsCompanion Function({
      Value<int> careDimID,
      required CareCategory category,
      required String code,
      required String label,
    });
typedef $$CareDimensionsTableUpdateCompanionBuilder =
    CareDimensionsCompanion Function({
      Value<int> careDimID,
      Value<CareCategory> category,
      Value<String> code,
      Value<String> label,
    });

final class $$CareDimensionsTableReferences
    extends BaseReferences<_$AppDatabase, $CareDimensionsTable, CareDimension> {
  $$CareDimensionsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<
    $CareDimensionOptionsTable,
    List<CareDimensionOption>
  >
  _careDimensionOptionsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.careDimensionOptions,
        aliasName: 'careDimensions__careDimID__careDimensionOptions__careDimID',
      );

  $$CareDimensionOptionsTableProcessedTableManager
  get careDimensionOptionsRefs {
    final manager =
        $$CareDimensionOptionsTableTableManager(
          $_db,
          $_db.careDimensionOptions,
        ).filter(
          (f) =>
              f.careDimID.careDimID.sqlEquals($_itemColumn<int>('careDimID')!),
        );

    final cache = $_typedResult.readTableOrNull(
      _careDimensionOptionsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CareDimensionsTableFilterComposer
    extends Composer<_$AppDatabase, $CareDimensionsTable> {
  $$CareDimensionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get careDimID => $composableBuilder(
    column: $table.careDimID,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<CareCategory, CareCategory, String>
  get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> careDimensionOptionsRefs(
    Expression<bool> Function($$CareDimensionOptionsTableFilterComposer f) f,
  ) {
    final $$CareDimensionOptionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.careDimID,
      referencedTable: $db.careDimensionOptions,
      getReferencedColumn: (t) => t.careDimID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CareDimensionOptionsTableFilterComposer(
            $db: $db,
            $table: $db.careDimensionOptions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CareDimensionsTableOrderingComposer
    extends Composer<_$AppDatabase, $CareDimensionsTable> {
  $$CareDimensionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get careDimID => $composableBuilder(
    column: $table.careDimID,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CareDimensionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CareDimensionsTable> {
  $$CareDimensionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get careDimID =>
      $composableBuilder(column: $table.careDimID, builder: (column) => column);

  GeneratedColumnWithTypeConverter<CareCategory, String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  Expression<T> careDimensionOptionsRefs<T extends Object>(
    Expression<T> Function($$CareDimensionOptionsTableAnnotationComposer a) f,
  ) {
    final $$CareDimensionOptionsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.careDimID,
          referencedTable: $db.careDimensionOptions,
          getReferencedColumn: (t) => t.careDimID,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$CareDimensionOptionsTableAnnotationComposer(
                $db: $db,
                $table: $db.careDimensionOptions,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$CareDimensionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CareDimensionsTable,
          CareDimension,
          $$CareDimensionsTableFilterComposer,
          $$CareDimensionsTableOrderingComposer,
          $$CareDimensionsTableAnnotationComposer,
          $$CareDimensionsTableCreateCompanionBuilder,
          $$CareDimensionsTableUpdateCompanionBuilder,
          (CareDimension, $$CareDimensionsTableReferences),
          CareDimension,
          PrefetchHooks Function({bool careDimensionOptionsRefs})
        > {
  $$CareDimensionsTableTableManager(
    _$AppDatabase db,
    $CareDimensionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CareDimensionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CareDimensionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CareDimensionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> careDimID = const Value.absent(),
                Value<CareCategory> category = const Value.absent(),
                Value<String> code = const Value.absent(),
                Value<String> label = const Value.absent(),
              }) => CareDimensionsCompanion(
                careDimID: careDimID,
                category: category,
                code: code,
                label: label,
              ),
          createCompanionCallback:
              ({
                Value<int> careDimID = const Value.absent(),
                required CareCategory category,
                required String code,
                required String label,
              }) => CareDimensionsCompanion.insert(
                careDimID: careDimID,
                category: category,
                code: code,
                label: label,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CareDimensionsTable, CareDimension>(table),
                  $$CareDimensionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({careDimensionOptionsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (careDimensionOptionsRefs) db.careDimensionOptions,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (careDimensionOptionsRefs)
                    await $_getPrefetchedData<
                      CareDimension,
                      $CareDimensionsTable,
                      CareDimensionOption
                    >(
                      currentTable: table,
                      referencedTable: $$CareDimensionsTableReferences
                          ._careDimensionOptionsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$CareDimensionsTableReferences(
                            db,
                            table,
                            p0,
                          ).careDimensionOptionsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where(
                            (e) => e.careDimID == item.careDimID,
                          ),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$CareDimensionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CareDimensionsTable,
      CareDimension,
      $$CareDimensionsTableFilterComposer,
      $$CareDimensionsTableOrderingComposer,
      $$CareDimensionsTableAnnotationComposer,
      $$CareDimensionsTableCreateCompanionBuilder,
      $$CareDimensionsTableUpdateCompanionBuilder,
      (CareDimension, $$CareDimensionsTableReferences),
      CareDimension,
      PrefetchHooks Function({bool careDimensionOptionsRefs})
    >;
typedef $$CareDimensionOptionsTableCreateCompanionBuilder =
    CareDimensionOptionsCompanion Function({
      Value<int> careDimOptID,
      required int careDimID,
      required String optText,
      required int sortOrder,
    });
typedef $$CareDimensionOptionsTableUpdateCompanionBuilder =
    CareDimensionOptionsCompanion Function({
      Value<int> careDimOptID,
      Value<int> careDimID,
      Value<String> optText,
      Value<int> sortOrder,
    });

final class $$CareDimensionOptionsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $CareDimensionOptionsTable,
          CareDimensionOption
        > {
  $$CareDimensionOptionsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $CareDimensionsTable _careDimIDTable(_$AppDatabase db) =>
      db.careDimensions.createAlias(
        'careDimensionOptions__careDimID__careDimensions__careDimID',
      );

  $$CareDimensionsTableProcessedTableManager get careDimID {
    final $_column = $_itemColumn<int>('careDimID')!;

    final manager = $$CareDimensionsTableTableManager(
      $_db,
      $_db.careDimensions,
    ).filter((f) => f.careDimID.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_careDimIDTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$CareDimensionOptionsTableFilterComposer
    extends Composer<_$AppDatabase, $CareDimensionOptionsTable> {
  $$CareDimensionOptionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get careDimOptID => $composableBuilder(
    column: $table.careDimOptID,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get optText => $composableBuilder(
    column: $table.optText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  $$CareDimensionsTableFilterComposer get careDimID {
    final $$CareDimensionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.careDimID,
      referencedTable: $db.careDimensions,
      getReferencedColumn: (t) => t.careDimID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CareDimensionsTableFilterComposer(
            $db: $db,
            $table: $db.careDimensions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CareDimensionOptionsTableOrderingComposer
    extends Composer<_$AppDatabase, $CareDimensionOptionsTable> {
  $$CareDimensionOptionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get careDimOptID => $composableBuilder(
    column: $table.careDimOptID,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get optText => $composableBuilder(
    column: $table.optText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  $$CareDimensionsTableOrderingComposer get careDimID {
    final $$CareDimensionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.careDimID,
      referencedTable: $db.careDimensions,
      getReferencedColumn: (t) => t.careDimID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CareDimensionsTableOrderingComposer(
            $db: $db,
            $table: $db.careDimensions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CareDimensionOptionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CareDimensionOptionsTable> {
  $$CareDimensionOptionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get careDimOptID => $composableBuilder(
    column: $table.careDimOptID,
    builder: (column) => column,
  );

  GeneratedColumn<String> get optText =>
      $composableBuilder(column: $table.optText, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  $$CareDimensionsTableAnnotationComposer get careDimID {
    final $$CareDimensionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.careDimID,
      referencedTable: $db.careDimensions,
      getReferencedColumn: (t) => t.careDimID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CareDimensionsTableAnnotationComposer(
            $db: $db,
            $table: $db.careDimensions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CareDimensionOptionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CareDimensionOptionsTable,
          CareDimensionOption,
          $$CareDimensionOptionsTableFilterComposer,
          $$CareDimensionOptionsTableOrderingComposer,
          $$CareDimensionOptionsTableAnnotationComposer,
          $$CareDimensionOptionsTableCreateCompanionBuilder,
          $$CareDimensionOptionsTableUpdateCompanionBuilder,
          (CareDimensionOption, $$CareDimensionOptionsTableReferences),
          CareDimensionOption,
          PrefetchHooks Function({bool careDimID})
        > {
  $$CareDimensionOptionsTableTableManager(
    _$AppDatabase db,
    $CareDimensionOptionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CareDimensionOptionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CareDimensionOptionsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CareDimensionOptionsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> careDimOptID = const Value.absent(),
                Value<int> careDimID = const Value.absent(),
                Value<String> optText = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
              }) => CareDimensionOptionsCompanion(
                careDimOptID: careDimOptID,
                careDimID: careDimID,
                optText: optText,
                sortOrder: sortOrder,
              ),
          createCompanionCallback:
              ({
                Value<int> careDimOptID = const Value.absent(),
                required int careDimID,
                required String optText,
                required int sortOrder,
              }) => CareDimensionOptionsCompanion.insert(
                careDimOptID: careDimOptID,
                careDimID: careDimID,
                optText: optText,
                sortOrder: sortOrder,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CareDimensionOptionsTable, CareDimensionOption>(
                    table,
                  ),
                  $$CareDimensionOptionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({careDimID = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (careDimID) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.careDimID,
                        referencedTable: $$CareDimensionOptionsTableReferences
                            ._careDimIDTable(db),
                        referencedColumn: $$CareDimensionOptionsTableReferences
                            ._careDimIDTable(db)
                            .careDimID,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$CareDimensionOptionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CareDimensionOptionsTable,
      CareDimensionOption,
      $$CareDimensionOptionsTableFilterComposer,
      $$CareDimensionOptionsTableOrderingComposer,
      $$CareDimensionOptionsTableAnnotationComposer,
      $$CareDimensionOptionsTableCreateCompanionBuilder,
      $$CareDimensionOptionsTableUpdateCompanionBuilder,
      (CareDimensionOption, $$CareDimensionOptionsTableReferences),
      CareDimensionOption,
      PrefetchHooks Function({bool careDimID})
    >;
typedef $$FeedsTableCreateCompanionBuilder = FeedsCompanion Function({
  Value<int> feedID,
  required String foodName,
  Value<DateTime?> startDate,
  Value<DateTime?> endDate,
  Value<String?> feedGranuleOptText,
  Value<String?> note,
});
typedef $$FeedsTableUpdateCompanionBuilder = FeedsCompanion Function({
  Value<int> feedID,
  Value<String> foodName,
  Value<DateTime?> startDate,
  Value<DateTime?> endDate,
  Value<String?> feedGranuleOptText,
  Value<String?> note,
});

final class $$FeedsTableReferences
    extends BaseReferences<_$AppDatabase, $FeedsTable, Feed> {
  $$FeedsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$FeedAcceptancesTable, List<FeedAcceptance>>
  _feedAcceptancesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.feedAcceptances,
    aliasName: 'feeds__feedID__feedAcceptances__feedID',
  );

  $$FeedAcceptancesTableProcessedTableManager get feedAcceptancesRefs {
    final manager = $$FeedAcceptancesTableTableManager(
      $_db,
      $_db.feedAcceptances,
    ).filter((f) => f.feedID.feedID.sqlEquals($_itemColumn<int>('feedID')!));

    final cache = $_typedResult.readTableOrNull(
      _feedAcceptancesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$FeedsTableFilterComposer extends Composer<_$AppDatabase, $FeedsTable> {
  $$FeedsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get feedID => $composableBuilder(
    column: $table.feedID,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get foodName => $composableBuilder(
    column: $table.foodName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, String> get startDate =>
      $composableBuilder(
        column: $table.startDate,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, String> get endDate =>
      $composableBuilder(
        column: $table.endDate,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get feedGranuleOptText => $composableBuilder(
    column: $table.feedGranuleOptText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> feedAcceptancesRefs(
    Expression<bool> Function($$FeedAcceptancesTableFilterComposer f) f,
  ) {
    final $$FeedAcceptancesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.feedID,
      referencedTable: $db.feedAcceptances,
      getReferencedColumn: (t) => t.feedID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FeedAcceptancesTableFilterComposer(
            $db: $db,
            $table: $db.feedAcceptances,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$FeedsTableOrderingComposer
    extends Composer<_$AppDatabase, $FeedsTable> {
  $$FeedsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get feedID => $composableBuilder(
    column: $table.feedID,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get foodName => $composableBuilder(
    column: $table.foodName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get endDate => $composableBuilder(
    column: $table.endDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get feedGranuleOptText => $composableBuilder(
    column: $table.feedGranuleOptText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FeedsTableAnnotationComposer
    extends Composer<_$AppDatabase, $FeedsTable> {
  $$FeedsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get feedID =>
      $composableBuilder(column: $table.feedID, builder: (column) => column);

  GeneratedColumn<String> get foodName =>
      $composableBuilder(column: $table.foodName, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, String> get startDate =>
      $composableBuilder(column: $table.startDate, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, String> get endDate =>
      $composableBuilder(column: $table.endDate, builder: (column) => column);

  GeneratedColumn<String> get feedGranuleOptText => $composableBuilder(
    column: $table.feedGranuleOptText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  Expression<T> feedAcceptancesRefs<T extends Object>(
    Expression<T> Function($$FeedAcceptancesTableAnnotationComposer a) f,
  ) {
    final $$FeedAcceptancesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.feedID,
      referencedTable: $db.feedAcceptances,
      getReferencedColumn: (t) => t.feedID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FeedAcceptancesTableAnnotationComposer(
            $db: $db,
            $table: $db.feedAcceptances,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$FeedsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FeedsTable,
          Feed,
          $$FeedsTableFilterComposer,
          $$FeedsTableOrderingComposer,
          $$FeedsTableAnnotationComposer,
          $$FeedsTableCreateCompanionBuilder,
          $$FeedsTableUpdateCompanionBuilder,
          (Feed, $$FeedsTableReferences),
          Feed,
          PrefetchHooks Function({bool feedAcceptancesRefs})
        > {
  $$FeedsTableTableManager(_$AppDatabase db, $FeedsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FeedsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FeedsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FeedsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> feedID = const Value.absent(),
                Value<String> foodName = const Value.absent(),
                Value<DateTime?> startDate = const Value.absent(),
                Value<DateTime?> endDate = const Value.absent(),
                Value<String?> feedGranuleOptText = const Value.absent(),
                Value<String?> note = const Value.absent(),
              }) => FeedsCompanion(
                feedID: feedID,
                foodName: foodName,
                startDate: startDate,
                endDate: endDate,
                feedGranuleOptText: feedGranuleOptText,
                note: note,
              ),
          createCompanionCallback:
              ({
                Value<int> feedID = const Value.absent(),
                required String foodName,
                Value<DateTime?> startDate = const Value.absent(),
                Value<DateTime?> endDate = const Value.absent(),
                Value<String?> feedGranuleOptText = const Value.absent(),
                Value<String?> note = const Value.absent(),
              }) => FeedsCompanion.insert(
                feedID: feedID,
                foodName: foodName,
                startDate: startDate,
                endDate: endDate,
                feedGranuleOptText: feedGranuleOptText,
                note: note,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FeedsTable, Feed>(table),
                  $$FeedsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({feedAcceptancesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (feedAcceptancesRefs) db.feedAcceptances,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (feedAcceptancesRefs)
                    await $_getPrefetchedData<
                      Feed,
                      $FeedsTable,
                      FeedAcceptance
                    >(
                      currentTable: table,
                      referencedTable: $$FeedsTableReferences
                          ._feedAcceptancesRefsTable(db),
                      managerFromTypedResult: (p0) => $$FeedsTableReferences(
                        db,
                        table,
                        p0,
                      ).feedAcceptancesRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.feedID == item.feedID),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$FeedsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FeedsTable,
      Feed,
      $$FeedsTableFilterComposer,
      $$FeedsTableOrderingComposer,
      $$FeedsTableAnnotationComposer,
      $$FeedsTableCreateCompanionBuilder,
      $$FeedsTableUpdateCompanionBuilder,
      (Feed, $$FeedsTableReferences),
      Feed,
      PrefetchHooks Function({bool feedAcceptancesRefs})
    >;
typedef $$FeedAcceptancesTableCreateCompanionBuilder =
    FeedAcceptancesCompanion Function({
      Value<int> feedAcptID,
      required int feedID,
      required int catID,
      Value<String?> acceptanceOptText,
      Value<String?> note,
    });
typedef $$FeedAcceptancesTableUpdateCompanionBuilder =
    FeedAcceptancesCompanion Function({
      Value<int> feedAcptID,
      Value<int> feedID,
      Value<int> catID,
      Value<String?> acceptanceOptText,
      Value<String?> note,
    });

final class $$FeedAcceptancesTableReferences
    extends
        BaseReferences<_$AppDatabase, $FeedAcceptancesTable, FeedAcceptance> {
  $$FeedAcceptancesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $FeedsTable _feedIDTable(_$AppDatabase db) =>
      db.feeds.createAlias('feedAcceptances__feedID__feeds__feedID');

  $$FeedsTableProcessedTableManager get feedID {
    final $_column = $_itemColumn<int>('feedID')!;

    final manager = $$FeedsTableTableManager(
      $_db,
      $_db.feeds,
    ).filter((f) => f.feedID.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_feedIDTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $CatsTable _catIDTable(_$AppDatabase db) =>
      db.cats.createAlias('feedAcceptances__catID__cats__catID');

  $$CatsTableProcessedTableManager get catID {
    final $_column = $_itemColumn<int>('catID')!;

    final manager = $$CatsTableTableManager(
      $_db,
      $_db.cats,
    ).filter((f) => f.catID.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_catIDTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$FeedAcceptancesTableFilterComposer
    extends Composer<_$AppDatabase, $FeedAcceptancesTable> {
  $$FeedAcceptancesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get feedAcptID => $composableBuilder(
    column: $table.feedAcptID,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get acceptanceOptText => $composableBuilder(
    column: $table.acceptanceOptText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  $$FeedsTableFilterComposer get feedID {
    final $$FeedsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.feedID,
      referencedTable: $db.feeds,
      getReferencedColumn: (t) => t.feedID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FeedsTableFilterComposer(
            $db: $db,
            $table: $db.feeds,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CatsTableFilterComposer get catID {
    final $$CatsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catID,
      referencedTable: $db.cats,
      getReferencedColumn: (t) => t.catID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatsTableFilterComposer(
            $db: $db,
            $table: $db.cats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FeedAcceptancesTableOrderingComposer
    extends Composer<_$AppDatabase, $FeedAcceptancesTable> {
  $$FeedAcceptancesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get feedAcptID => $composableBuilder(
    column: $table.feedAcptID,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get acceptanceOptText => $composableBuilder(
    column: $table.acceptanceOptText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  $$FeedsTableOrderingComposer get feedID {
    final $$FeedsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.feedID,
      referencedTable: $db.feeds,
      getReferencedColumn: (t) => t.feedID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FeedsTableOrderingComposer(
            $db: $db,
            $table: $db.feeds,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CatsTableOrderingComposer get catID {
    final $$CatsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catID,
      referencedTable: $db.cats,
      getReferencedColumn: (t) => t.catID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatsTableOrderingComposer(
            $db: $db,
            $table: $db.cats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FeedAcceptancesTableAnnotationComposer
    extends Composer<_$AppDatabase, $FeedAcceptancesTable> {
  $$FeedAcceptancesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get feedAcptID => $composableBuilder(
    column: $table.feedAcptID,
    builder: (column) => column,
  );

  GeneratedColumn<String> get acceptanceOptText => $composableBuilder(
    column: $table.acceptanceOptText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  $$FeedsTableAnnotationComposer get feedID {
    final $$FeedsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.feedID,
      referencedTable: $db.feeds,
      getReferencedColumn: (t) => t.feedID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FeedsTableAnnotationComposer(
            $db: $db,
            $table: $db.feeds,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CatsTableAnnotationComposer get catID {
    final $$CatsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catID,
      referencedTable: $db.cats,
      getReferencedColumn: (t) => t.catID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatsTableAnnotationComposer(
            $db: $db,
            $table: $db.cats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FeedAcceptancesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FeedAcceptancesTable,
          FeedAcceptance,
          $$FeedAcceptancesTableFilterComposer,
          $$FeedAcceptancesTableOrderingComposer,
          $$FeedAcceptancesTableAnnotationComposer,
          $$FeedAcceptancesTableCreateCompanionBuilder,
          $$FeedAcceptancesTableUpdateCompanionBuilder,
          (FeedAcceptance, $$FeedAcceptancesTableReferences),
          FeedAcceptance,
          PrefetchHooks Function({bool feedID, bool catID})
        > {
  $$FeedAcceptancesTableTableManager(
    _$AppDatabase db,
    $FeedAcceptancesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FeedAcceptancesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FeedAcceptancesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FeedAcceptancesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> feedAcptID = const Value.absent(),
                Value<int> feedID = const Value.absent(),
                Value<int> catID = const Value.absent(),
                Value<String?> acceptanceOptText = const Value.absent(),
                Value<String?> note = const Value.absent(),
              }) => FeedAcceptancesCompanion(
                feedAcptID: feedAcptID,
                feedID: feedID,
                catID: catID,
                acceptanceOptText: acceptanceOptText,
                note: note,
              ),
          createCompanionCallback:
              ({
                Value<int> feedAcptID = const Value.absent(),
                required int feedID,
                required int catID,
                Value<String?> acceptanceOptText = const Value.absent(),
                Value<String?> note = const Value.absent(),
              }) => FeedAcceptancesCompanion.insert(
                feedAcptID: feedAcptID,
                feedID: feedID,
                catID: catID,
                acceptanceOptText: acceptanceOptText,
                note: note,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FeedAcceptancesTable, FeedAcceptance>(table),
                  $$FeedAcceptancesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({feedID = false, catID = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (feedID) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.feedID,
                        referencedTable: $$FeedAcceptancesTableReferences
                            ._feedIDTable(db),
                        referencedColumn: $$FeedAcceptancesTableReferences
                            ._feedIDTable(db)
                            .feedID,
                      ) as T;
                    }
                    if (catID) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.catID,
                        referencedTable: $$FeedAcceptancesTableReferences
                            ._catIDTable(db),
                        referencedColumn: $$FeedAcceptancesTableReferences
                            ._catIDTable(db)
                            .catID,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$FeedAcceptancesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FeedAcceptancesTable,
      FeedAcceptance,
      $$FeedAcceptancesTableFilterComposer,
      $$FeedAcceptancesTableOrderingComposer,
      $$FeedAcceptancesTableAnnotationComposer,
      $$FeedAcceptancesTableCreateCompanionBuilder,
      $$FeedAcceptancesTableUpdateCompanionBuilder,
      (FeedAcceptance, $$FeedAcceptancesTableReferences),
      FeedAcceptance,
      PrefetchHooks Function({bool feedID, bool catID})
    >;
typedef $$SymptomRecordsTableCreateCompanionBuilder =
    SymptomRecordsCompanion Function({
      Value<int> symRecID,
      required int catID,
      required DateTime eventDate,
      required SymptomType symptomType,
      Value<String?> note,
    });
typedef $$SymptomRecordsTableUpdateCompanionBuilder =
    SymptomRecordsCompanion Function({
      Value<int> symRecID,
      Value<int> catID,
      Value<DateTime> eventDate,
      Value<SymptomType> symptomType,
      Value<String?> note,
    });

final class $$SymptomRecordsTableReferences
    extends BaseReferences<_$AppDatabase, $SymptomRecordsTable, SymptomRecord> {
  $$SymptomRecordsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $CatsTable _catIDTable(_$AppDatabase db) =>
      db.cats.createAlias('symptomRecords__catID__cats__catID');

  $$CatsTableProcessedTableManager get catID {
    final $_column = $_itemColumn<int>('catID')!;

    final manager = $$CatsTableTableManager(
      $_db,
      $_db.cats,
    ).filter((f) => f.catID.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_catIDTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SymptomRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $SymptomRecordsTable> {
  $$SymptomRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get symRecID => $composableBuilder(
    column: $table.symRecID,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, String> get eventDate =>
      $composableBuilder(
        column: $table.eventDate,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<SymptomType, SymptomType, String>
  get symptomType => $composableBuilder(
    column: $table.symptomType,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  $$CatsTableFilterComposer get catID {
    final $$CatsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catID,
      referencedTable: $db.cats,
      getReferencedColumn: (t) => t.catID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatsTableFilterComposer(
            $db: $db,
            $table: $db.cats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SymptomRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $SymptomRecordsTable> {
  $$SymptomRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get symRecID => $composableBuilder(
    column: $table.symRecID,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get eventDate => $composableBuilder(
    column: $table.eventDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get symptomType => $composableBuilder(
    column: $table.symptomType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  $$CatsTableOrderingComposer get catID {
    final $$CatsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catID,
      referencedTable: $db.cats,
      getReferencedColumn: (t) => t.catID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatsTableOrderingComposer(
            $db: $db,
            $table: $db.cats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SymptomRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SymptomRecordsTable> {
  $$SymptomRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get symRecID =>
      $composableBuilder(column: $table.symRecID, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, String> get eventDate =>
      $composableBuilder(column: $table.eventDate, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SymptomType, String> get symptomType =>
      $composableBuilder(
        column: $table.symptomType,
        builder: (column) => column,
      );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  $$CatsTableAnnotationComposer get catID {
    final $$CatsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catID,
      referencedTable: $db.cats,
      getReferencedColumn: (t) => t.catID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatsTableAnnotationComposer(
            $db: $db,
            $table: $db.cats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SymptomRecordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SymptomRecordsTable,
          SymptomRecord,
          $$SymptomRecordsTableFilterComposer,
          $$SymptomRecordsTableOrderingComposer,
          $$SymptomRecordsTableAnnotationComposer,
          $$SymptomRecordsTableCreateCompanionBuilder,
          $$SymptomRecordsTableUpdateCompanionBuilder,
          (SymptomRecord, $$SymptomRecordsTableReferences),
          SymptomRecord,
          PrefetchHooks Function({bool catID})
        > {
  $$SymptomRecordsTableTableManager(
    _$AppDatabase db,
    $SymptomRecordsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SymptomRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SymptomRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SymptomRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> symRecID = const Value.absent(),
                Value<int> catID = const Value.absent(),
                Value<DateTime> eventDate = const Value.absent(),
                Value<SymptomType> symptomType = const Value.absent(),
                Value<String?> note = const Value.absent(),
              }) => SymptomRecordsCompanion(
                symRecID: symRecID,
                catID: catID,
                eventDate: eventDate,
                symptomType: symptomType,
                note: note,
              ),
          createCompanionCallback:
              ({
                Value<int> symRecID = const Value.absent(),
                required int catID,
                required DateTime eventDate,
                required SymptomType symptomType,
                Value<String?> note = const Value.absent(),
              }) => SymptomRecordsCompanion.insert(
                symRecID: symRecID,
                catID: catID,
                eventDate: eventDate,
                symptomType: symptomType,
                note: note,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SymptomRecordsTable, SymptomRecord>(table),
                  $$SymptomRecordsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({catID = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (catID) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.catID,
                        referencedTable: $$SymptomRecordsTableReferences
                            ._catIDTable(db),
                        referencedColumn: $$SymptomRecordsTableReferences
                            ._catIDTable(db)
                            .catID,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SymptomRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SymptomRecordsTable,
      SymptomRecord,
      $$SymptomRecordsTableFilterComposer,
      $$SymptomRecordsTableOrderingComposer,
      $$SymptomRecordsTableAnnotationComposer,
      $$SymptomRecordsTableCreateCompanionBuilder,
      $$SymptomRecordsTableUpdateCompanionBuilder,
      (SymptomRecord, $$SymptomRecordsTableReferences),
      SymptomRecord,
      PrefetchHooks Function({bool catID})
    >;
typedef $$WaterObservationsTableCreateCompanionBuilder =
    WaterObservationsCompanion Function({
      Value<int> waterObsID,
      required int catID,
      required DateTime eventDate,
      required String waterLevelOptText,
      Value<String?> note,
    });
typedef $$WaterObservationsTableUpdateCompanionBuilder =
    WaterObservationsCompanion Function({
      Value<int> waterObsID,
      Value<int> catID,
      Value<DateTime> eventDate,
      Value<String> waterLevelOptText,
      Value<String?> note,
    });

final class $$WaterObservationsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $WaterObservationsTable,
          WaterObservation
        > {
  $$WaterObservationsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $CatsTable _catIDTable(_$AppDatabase db) =>
      db.cats.createAlias('waterObservations__catID__cats__catID');

  $$CatsTableProcessedTableManager get catID {
    final $_column = $_itemColumn<int>('catID')!;

    final manager = $$CatsTableTableManager(
      $_db,
      $_db.cats,
    ).filter((f) => f.catID.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_catIDTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$WaterObservationsTableFilterComposer
    extends Composer<_$AppDatabase, $WaterObservationsTable> {
  $$WaterObservationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get waterObsID => $composableBuilder(
    column: $table.waterObsID,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, String> get eventDate =>
      $composableBuilder(
        column: $table.eventDate,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get waterLevelOptText => $composableBuilder(
    column: $table.waterLevelOptText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  $$CatsTableFilterComposer get catID {
    final $$CatsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catID,
      referencedTable: $db.cats,
      getReferencedColumn: (t) => t.catID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatsTableFilterComposer(
            $db: $db,
            $table: $db.cats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WaterObservationsTableOrderingComposer
    extends Composer<_$AppDatabase, $WaterObservationsTable> {
  $$WaterObservationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get waterObsID => $composableBuilder(
    column: $table.waterObsID,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get eventDate => $composableBuilder(
    column: $table.eventDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get waterLevelOptText => $composableBuilder(
    column: $table.waterLevelOptText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  $$CatsTableOrderingComposer get catID {
    final $$CatsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catID,
      referencedTable: $db.cats,
      getReferencedColumn: (t) => t.catID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatsTableOrderingComposer(
            $db: $db,
            $table: $db.cats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WaterObservationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $WaterObservationsTable> {
  $$WaterObservationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get waterObsID => $composableBuilder(
    column: $table.waterObsID,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<DateTime, String> get eventDate =>
      $composableBuilder(column: $table.eventDate, builder: (column) => column);

  GeneratedColumn<String> get waterLevelOptText => $composableBuilder(
    column: $table.waterLevelOptText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  $$CatsTableAnnotationComposer get catID {
    final $$CatsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catID,
      referencedTable: $db.cats,
      getReferencedColumn: (t) => t.catID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatsTableAnnotationComposer(
            $db: $db,
            $table: $db.cats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WaterObservationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WaterObservationsTable,
          WaterObservation,
          $$WaterObservationsTableFilterComposer,
          $$WaterObservationsTableOrderingComposer,
          $$WaterObservationsTableAnnotationComposer,
          $$WaterObservationsTableCreateCompanionBuilder,
          $$WaterObservationsTableUpdateCompanionBuilder,
          (WaterObservation, $$WaterObservationsTableReferences),
          WaterObservation,
          PrefetchHooks Function({bool catID})
        > {
  $$WaterObservationsTableTableManager(
    _$AppDatabase db,
    $WaterObservationsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WaterObservationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WaterObservationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WaterObservationsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> waterObsID = const Value.absent(),
                Value<int> catID = const Value.absent(),
                Value<DateTime> eventDate = const Value.absent(),
                Value<String> waterLevelOptText = const Value.absent(),
                Value<String?> note = const Value.absent(),
              }) => WaterObservationsCompanion(
                waterObsID: waterObsID,
                catID: catID,
                eventDate: eventDate,
                waterLevelOptText: waterLevelOptText,
                note: note,
              ),
          createCompanionCallback:
              ({
                Value<int> waterObsID = const Value.absent(),
                required int catID,
                required DateTime eventDate,
                required String waterLevelOptText,
                Value<String?> note = const Value.absent(),
              }) => WaterObservationsCompanion.insert(
                waterObsID: waterObsID,
                catID: catID,
                eventDate: eventDate,
                waterLevelOptText: waterLevelOptText,
                note: note,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WaterObservationsTable, WaterObservation>(table),
                  $$WaterObservationsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({catID = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (catID) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.catID,
                        referencedTable: $$WaterObservationsTableReferences
                            ._catIDTable(db),
                        referencedColumn: $$WaterObservationsTableReferences
                            ._catIDTable(db)
                            .catID,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$WaterObservationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WaterObservationsTable,
      WaterObservation,
      $$WaterObservationsTableFilterComposer,
      $$WaterObservationsTableOrderingComposer,
      $$WaterObservationsTableAnnotationComposer,
      $$WaterObservationsTableCreateCompanionBuilder,
      $$WaterObservationsTableUpdateCompanionBuilder,
      (WaterObservation, $$WaterObservationsTableReferences),
      WaterObservation,
      PrefetchHooks Function({bool catID})
    >;
typedef $$WeightRecordsTableCreateCompanionBuilder =
    WeightRecordsCompanion Function({
      Value<int> wgtRecID,
      required int catID,
      required DateTime eventDate,
      required int weightInGrams,
      Value<String?> note,
    });
typedef $$WeightRecordsTableUpdateCompanionBuilder =
    WeightRecordsCompanion Function({
      Value<int> wgtRecID,
      Value<int> catID,
      Value<DateTime> eventDate,
      Value<int> weightInGrams,
      Value<String?> note,
    });

final class $$WeightRecordsTableReferences
    extends BaseReferences<_$AppDatabase, $WeightRecordsTable, WeightRecord> {
  $$WeightRecordsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $CatsTable _catIDTable(_$AppDatabase db) =>
      db.cats.createAlias('weightRecords__catID__cats__catID');

  $$CatsTableProcessedTableManager get catID {
    final $_column = $_itemColumn<int>('catID')!;

    final manager = $$CatsTableTableManager(
      $_db,
      $_db.cats,
    ).filter((f) => f.catID.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_catIDTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$WeightRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $WeightRecordsTable> {
  $$WeightRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get wgtRecID => $composableBuilder(
    column: $table.wgtRecID,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, String> get eventDate =>
      $composableBuilder(
        column: $table.eventDate,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get weightInGrams => $composableBuilder(
    column: $table.weightInGrams,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  $$CatsTableFilterComposer get catID {
    final $$CatsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catID,
      referencedTable: $db.cats,
      getReferencedColumn: (t) => t.catID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatsTableFilterComposer(
            $db: $db,
            $table: $db.cats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WeightRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $WeightRecordsTable> {
  $$WeightRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get wgtRecID => $composableBuilder(
    column: $table.wgtRecID,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get eventDate => $composableBuilder(
    column: $table.eventDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get weightInGrams => $composableBuilder(
    column: $table.weightInGrams,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  $$CatsTableOrderingComposer get catID {
    final $$CatsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catID,
      referencedTable: $db.cats,
      getReferencedColumn: (t) => t.catID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatsTableOrderingComposer(
            $db: $db,
            $table: $db.cats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WeightRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $WeightRecordsTable> {
  $$WeightRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get wgtRecID =>
      $composableBuilder(column: $table.wgtRecID, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, String> get eventDate =>
      $composableBuilder(column: $table.eventDate, builder: (column) => column);

  GeneratedColumn<int> get weightInGrams => $composableBuilder(
    column: $table.weightInGrams,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  $$CatsTableAnnotationComposer get catID {
    final $$CatsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catID,
      referencedTable: $db.cats,
      getReferencedColumn: (t) => t.catID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatsTableAnnotationComposer(
            $db: $db,
            $table: $db.cats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WeightRecordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WeightRecordsTable,
          WeightRecord,
          $$WeightRecordsTableFilterComposer,
          $$WeightRecordsTableOrderingComposer,
          $$WeightRecordsTableAnnotationComposer,
          $$WeightRecordsTableCreateCompanionBuilder,
          $$WeightRecordsTableUpdateCompanionBuilder,
          (WeightRecord, $$WeightRecordsTableReferences),
          WeightRecord,
          PrefetchHooks Function({bool catID})
        > {
  $$WeightRecordsTableTableManager(_$AppDatabase db, $WeightRecordsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WeightRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WeightRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WeightRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> wgtRecID = const Value.absent(),
                Value<int> catID = const Value.absent(),
                Value<DateTime> eventDate = const Value.absent(),
                Value<int> weightInGrams = const Value.absent(),
                Value<String?> note = const Value.absent(),
              }) => WeightRecordsCompanion(
                wgtRecID: wgtRecID,
                catID: catID,
                eventDate: eventDate,
                weightInGrams: weightInGrams,
                note: note,
              ),
          createCompanionCallback:
              ({
                Value<int> wgtRecID = const Value.absent(),
                required int catID,
                required DateTime eventDate,
                required int weightInGrams,
                Value<String?> note = const Value.absent(),
              }) => WeightRecordsCompanion.insert(
                wgtRecID: wgtRecID,
                catID: catID,
                eventDate: eventDate,
                weightInGrams: weightInGrams,
                note: note,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WeightRecordsTable, WeightRecord>(table),
                  $$WeightRecordsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({catID = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (catID) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.catID,
                        referencedTable: $$WeightRecordsTableReferences
                            ._catIDTable(db),
                        referencedColumn: $$WeightRecordsTableReferences
                            ._catIDTable(db)
                            .catID,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$WeightRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WeightRecordsTable,
      WeightRecord,
      $$WeightRecordsTableFilterComposer,
      $$WeightRecordsTableOrderingComposer,
      $$WeightRecordsTableAnnotationComposer,
      $$WeightRecordsTableCreateCompanionBuilder,
      $$WeightRecordsTableUpdateCompanionBuilder,
      (WeightRecord, $$WeightRecordsTableReferences),
      WeightRecord,
      PrefetchHooks Function({bool catID})
    >;
typedef $$MedicalRecordsTableCreateCompanionBuilder =
    MedicalRecordsCompanion Function({
      Value<int> medRecID,
      required int catID,
      required DateTime eventDate,
      required String reason,
      Value<int?> costAmount,
      Value<String?> note,
    });
typedef $$MedicalRecordsTableUpdateCompanionBuilder =
    MedicalRecordsCompanion Function({
      Value<int> medRecID,
      Value<int> catID,
      Value<DateTime> eventDate,
      Value<String> reason,
      Value<int?> costAmount,
      Value<String?> note,
    });

final class $$MedicalRecordsTableReferences
    extends BaseReferences<_$AppDatabase, $MedicalRecordsTable, MedicalRecord> {
  $$MedicalRecordsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $CatsTable _catIDTable(_$AppDatabase db) =>
      db.cats.createAlias('medicalRecords__catID__cats__catID');

  $$CatsTableProcessedTableManager get catID {
    final $_column = $_itemColumn<int>('catID')!;

    final manager = $$CatsTableTableManager(
      $_db,
      $_db.cats,
    ).filter((f) => f.catID.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_catIDTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$MedicalRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $MedicalRecordsTable> {
  $$MedicalRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get medRecID => $composableBuilder(
    column: $table.medRecID,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, String> get eventDate =>
      $composableBuilder(
        column: $table.eventDate,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get costAmount => $composableBuilder(
    column: $table.costAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  $$CatsTableFilterComposer get catID {
    final $$CatsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catID,
      referencedTable: $db.cats,
      getReferencedColumn: (t) => t.catID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatsTableFilterComposer(
            $db: $db,
            $table: $db.cats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MedicalRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $MedicalRecordsTable> {
  $$MedicalRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get medRecID => $composableBuilder(
    column: $table.medRecID,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get eventDate => $composableBuilder(
    column: $table.eventDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get costAmount => $composableBuilder(
    column: $table.costAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  $$CatsTableOrderingComposer get catID {
    final $$CatsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catID,
      referencedTable: $db.cats,
      getReferencedColumn: (t) => t.catID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatsTableOrderingComposer(
            $db: $db,
            $table: $db.cats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MedicalRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MedicalRecordsTable> {
  $$MedicalRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get medRecID =>
      $composableBuilder(column: $table.medRecID, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, String> get eventDate =>
      $composableBuilder(column: $table.eventDate, builder: (column) => column);

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<int> get costAmount => $composableBuilder(
    column: $table.costAmount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  $$CatsTableAnnotationComposer get catID {
    final $$CatsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catID,
      referencedTable: $db.cats,
      getReferencedColumn: (t) => t.catID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatsTableAnnotationComposer(
            $db: $db,
            $table: $db.cats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MedicalRecordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MedicalRecordsTable,
          MedicalRecord,
          $$MedicalRecordsTableFilterComposer,
          $$MedicalRecordsTableOrderingComposer,
          $$MedicalRecordsTableAnnotationComposer,
          $$MedicalRecordsTableCreateCompanionBuilder,
          $$MedicalRecordsTableUpdateCompanionBuilder,
          (MedicalRecord, $$MedicalRecordsTableReferences),
          MedicalRecord,
          PrefetchHooks Function({bool catID})
        > {
  $$MedicalRecordsTableTableManager(
    _$AppDatabase db,
    $MedicalRecordsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MedicalRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MedicalRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MedicalRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> medRecID = const Value.absent(),
                Value<int> catID = const Value.absent(),
                Value<DateTime> eventDate = const Value.absent(),
                Value<String> reason = const Value.absent(),
                Value<int?> costAmount = const Value.absent(),
                Value<String?> note = const Value.absent(),
              }) => MedicalRecordsCompanion(
                medRecID: medRecID,
                catID: catID,
                eventDate: eventDate,
                reason: reason,
                costAmount: costAmount,
                note: note,
              ),
          createCompanionCallback:
              ({
                Value<int> medRecID = const Value.absent(),
                required int catID,
                required DateTime eventDate,
                required String reason,
                Value<int?> costAmount = const Value.absent(),
                Value<String?> note = const Value.absent(),
              }) => MedicalRecordsCompanion.insert(
                medRecID: medRecID,
                catID: catID,
                eventDate: eventDate,
                reason: reason,
                costAmount: costAmount,
                note: note,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MedicalRecordsTable, MedicalRecord>(table),
                  $$MedicalRecordsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({catID = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (catID) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.catID,
                        referencedTable: $$MedicalRecordsTableReferences
                            ._catIDTable(db),
                        referencedColumn: $$MedicalRecordsTableReferences
                            ._catIDTable(db)
                            .catID,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$MedicalRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MedicalRecordsTable,
      MedicalRecord,
      $$MedicalRecordsTableFilterComposer,
      $$MedicalRecordsTableOrderingComposer,
      $$MedicalRecordsTableAnnotationComposer,
      $$MedicalRecordsTableCreateCompanionBuilder,
      $$MedicalRecordsTableUpdateCompanionBuilder,
      (MedicalRecord, $$MedicalRecordsTableReferences),
      MedicalRecord,
      PrefetchHooks Function({bool catID})
    >;
typedef $$ExcretionRecordsTableCreateCompanionBuilder =
    ExcretionRecordsCompanion Function({
      Value<int> excRecID,
      required int catID,
      required DateTime eventDate,
      Value<Duration?> eventTime,
      required ExcretionType excretionType,
      Value<String?> stoolGranuleOptText,
      Value<String?> stoolTexOptText,
      Value<String?> urineCondOptText,
      Value<String?> note,
    });
typedef $$ExcretionRecordsTableUpdateCompanionBuilder =
    ExcretionRecordsCompanion Function({
      Value<int> excRecID,
      Value<int> catID,
      Value<DateTime> eventDate,
      Value<Duration?> eventTime,
      Value<ExcretionType> excretionType,
      Value<String?> stoolGranuleOptText,
      Value<String?> stoolTexOptText,
      Value<String?> urineCondOptText,
      Value<String?> note,
    });

final class $$ExcretionRecordsTableReferences
    extends
        BaseReferences<_$AppDatabase, $ExcretionRecordsTable, ExcretionRecord> {
  $$ExcretionRecordsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $CatsTable _catIDTable(_$AppDatabase db) =>
      db.cats.createAlias('excretionRecords__catID__cats__catID');

  $$CatsTableProcessedTableManager get catID {
    final $_column = $_itemColumn<int>('catID')!;

    final manager = $$CatsTableTableManager(
      $_db,
      $_db.cats,
    ).filter((f) => f.catID.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_catIDTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ExcretionRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $ExcretionRecordsTable> {
  $$ExcretionRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get excRecID => $composableBuilder(
    column: $table.excRecID,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, String> get eventDate =>
      $composableBuilder(
        column: $table.eventDate,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<Duration?, Duration, String> get eventTime =>
      $composableBuilder(
        column: $table.eventTime,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<ExcretionType, ExcretionType, String>
  get excretionType => $composableBuilder(
    column: $table.excretionType,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get stoolGranuleOptText => $composableBuilder(
    column: $table.stoolGranuleOptText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stoolTexOptText => $composableBuilder(
    column: $table.stoolTexOptText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get urineCondOptText => $composableBuilder(
    column: $table.urineCondOptText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  $$CatsTableFilterComposer get catID {
    final $$CatsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catID,
      referencedTable: $db.cats,
      getReferencedColumn: (t) => t.catID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatsTableFilterComposer(
            $db: $db,
            $table: $db.cats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ExcretionRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $ExcretionRecordsTable> {
  $$ExcretionRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get excRecID => $composableBuilder(
    column: $table.excRecID,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get eventDate => $composableBuilder(
    column: $table.eventDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get eventTime => $composableBuilder(
    column: $table.eventTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get excretionType => $composableBuilder(
    column: $table.excretionType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stoolGranuleOptText => $composableBuilder(
    column: $table.stoolGranuleOptText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stoolTexOptText => $composableBuilder(
    column: $table.stoolTexOptText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get urineCondOptText => $composableBuilder(
    column: $table.urineCondOptText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  $$CatsTableOrderingComposer get catID {
    final $$CatsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catID,
      referencedTable: $db.cats,
      getReferencedColumn: (t) => t.catID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatsTableOrderingComposer(
            $db: $db,
            $table: $db.cats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ExcretionRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ExcretionRecordsTable> {
  $$ExcretionRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get excRecID =>
      $composableBuilder(column: $table.excRecID, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, String> get eventDate =>
      $composableBuilder(column: $table.eventDate, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Duration?, String> get eventTime =>
      $composableBuilder(column: $table.eventTime, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ExcretionType, String> get excretionType =>
      $composableBuilder(
        column: $table.excretionType,
        builder: (column) => column,
      );

  GeneratedColumn<String> get stoolGranuleOptText => $composableBuilder(
    column: $table.stoolGranuleOptText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get stoolTexOptText => $composableBuilder(
    column: $table.stoolTexOptText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get urineCondOptText => $composableBuilder(
    column: $table.urineCondOptText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  $$CatsTableAnnotationComposer get catID {
    final $$CatsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catID,
      referencedTable: $db.cats,
      getReferencedColumn: (t) => t.catID,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatsTableAnnotationComposer(
            $db: $db,
            $table: $db.cats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ExcretionRecordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ExcretionRecordsTable,
          ExcretionRecord,
          $$ExcretionRecordsTableFilterComposer,
          $$ExcretionRecordsTableOrderingComposer,
          $$ExcretionRecordsTableAnnotationComposer,
          $$ExcretionRecordsTableCreateCompanionBuilder,
          $$ExcretionRecordsTableUpdateCompanionBuilder,
          (ExcretionRecord, $$ExcretionRecordsTableReferences),
          ExcretionRecord,
          PrefetchHooks Function({bool catID})
        > {
  $$ExcretionRecordsTableTableManager(
    _$AppDatabase db,
    $ExcretionRecordsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ExcretionRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ExcretionRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ExcretionRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> excRecID = const Value.absent(),
                Value<int> catID = const Value.absent(),
                Value<DateTime> eventDate = const Value.absent(),
                Value<Duration?> eventTime = const Value.absent(),
                Value<ExcretionType> excretionType = const Value.absent(),
                Value<String?> stoolGranuleOptText = const Value.absent(),
                Value<String?> stoolTexOptText = const Value.absent(),
                Value<String?> urineCondOptText = const Value.absent(),
                Value<String?> note = const Value.absent(),
              }) => ExcretionRecordsCompanion(
                excRecID: excRecID,
                catID: catID,
                eventDate: eventDate,
                eventTime: eventTime,
                excretionType: excretionType,
                stoolGranuleOptText: stoolGranuleOptText,
                stoolTexOptText: stoolTexOptText,
                urineCondOptText: urineCondOptText,
                note: note,
              ),
          createCompanionCallback:
              ({
                Value<int> excRecID = const Value.absent(),
                required int catID,
                required DateTime eventDate,
                Value<Duration?> eventTime = const Value.absent(),
                required ExcretionType excretionType,
                Value<String?> stoolGranuleOptText = const Value.absent(),
                Value<String?> stoolTexOptText = const Value.absent(),
                Value<String?> urineCondOptText = const Value.absent(),
                Value<String?> note = const Value.absent(),
              }) => ExcretionRecordsCompanion.insert(
                excRecID: excRecID,
                catID: catID,
                eventDate: eventDate,
                eventTime: eventTime,
                excretionType: excretionType,
                stoolGranuleOptText: stoolGranuleOptText,
                stoolTexOptText: stoolTexOptText,
                urineCondOptText: urineCondOptText,
                note: note,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ExcretionRecordsTable, ExcretionRecord>(table),
                  $$ExcretionRecordsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({catID = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (catID) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.catID,
                        referencedTable: $$ExcretionRecordsTableReferences
                            ._catIDTable(db),
                        referencedColumn: $$ExcretionRecordsTableReferences
                            ._catIDTable(db)
                            .catID,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ExcretionRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ExcretionRecordsTable,
      ExcretionRecord,
      $$ExcretionRecordsTableFilterComposer,
      $$ExcretionRecordsTableOrderingComposer,
      $$ExcretionRecordsTableAnnotationComposer,
      $$ExcretionRecordsTableCreateCompanionBuilder,
      $$ExcretionRecordsTableUpdateCompanionBuilder,
      (ExcretionRecord, $$ExcretionRecordsTableReferences),
      ExcretionRecord,
      PrefetchHooks Function({bool catID})
    >;
typedef $$SyncMetasTableCreateCompanionBuilder = SyncMetasCompanion Function({
  Value<int> syncMetaID,
  Value<String?> googleAccountEmail,
  Value<DateTime?> lastSyncedAt,
  Value<DateTime?> localModifiedAt,
  Value<String?> lastBackupID,
});
typedef $$SyncMetasTableUpdateCompanionBuilder = SyncMetasCompanion Function({
  Value<int> syncMetaID,
  Value<String?> googleAccountEmail,
  Value<DateTime?> lastSyncedAt,
  Value<DateTime?> localModifiedAt,
  Value<String?> lastBackupID,
});

class $$SyncMetasTableFilterComposer
    extends Composer<_$AppDatabase, $SyncMetasTable> {
  $$SyncMetasTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get syncMetaID => $composableBuilder(
    column: $table.syncMetaID,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get googleAccountEmail => $composableBuilder(
    column: $table.googleAccountEmail,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get localModifiedAt => $composableBuilder(
    column: $table.localModifiedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastBackupID => $composableBuilder(
    column: $table.lastBackupID,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncMetasTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncMetasTable> {
  $$SyncMetasTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get syncMetaID => $composableBuilder(
    column: $table.syncMetaID,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get googleAccountEmail => $composableBuilder(
    column: $table.googleAccountEmail,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get localModifiedAt => $composableBuilder(
    column: $table.localModifiedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastBackupID => $composableBuilder(
    column: $table.lastBackupID,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncMetasTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncMetasTable> {
  $$SyncMetasTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get syncMetaID => $composableBuilder(
    column: $table.syncMetaID,
    builder: (column) => column,
  );

  GeneratedColumn<String> get googleAccountEmail => $composableBuilder(
    column: $table.googleAccountEmail,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get localModifiedAt => $composableBuilder(
    column: $table.localModifiedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastBackupID => $composableBuilder(
    column: $table.lastBackupID,
    builder: (column) => column,
  );
}

class $$SyncMetasTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncMetasTable,
          SyncMeta,
          $$SyncMetasTableFilterComposer,
          $$SyncMetasTableOrderingComposer,
          $$SyncMetasTableAnnotationComposer,
          $$SyncMetasTableCreateCompanionBuilder,
          $$SyncMetasTableUpdateCompanionBuilder,
          (SyncMeta, BaseReferences<_$AppDatabase, $SyncMetasTable, SyncMeta>),
          SyncMeta,
          PrefetchHooks Function()
        > {
  $$SyncMetasTableTableManager(_$AppDatabase db, $SyncMetasTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncMetasTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncMetasTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncMetasTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> syncMetaID = const Value.absent(),
                Value<String?> googleAccountEmail = const Value.absent(),
                Value<DateTime?> lastSyncedAt = const Value.absent(),
                Value<DateTime?> localModifiedAt = const Value.absent(),
                Value<String?> lastBackupID = const Value.absent(),
              }) => SyncMetasCompanion(
                syncMetaID: syncMetaID,
                googleAccountEmail: googleAccountEmail,
                lastSyncedAt: lastSyncedAt,
                localModifiedAt: localModifiedAt,
                lastBackupID: lastBackupID,
              ),
          createCompanionCallback:
              ({
                Value<int> syncMetaID = const Value.absent(),
                Value<String?> googleAccountEmail = const Value.absent(),
                Value<DateTime?> lastSyncedAt = const Value.absent(),
                Value<DateTime?> localModifiedAt = const Value.absent(),
                Value<String?> lastBackupID = const Value.absent(),
              }) => SyncMetasCompanion.insert(
                syncMetaID: syncMetaID,
                googleAccountEmail: googleAccountEmail,
                lastSyncedAt: lastSyncedAt,
                localModifiedAt: localModifiedAt,
                lastBackupID: lastBackupID,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncMetasTable, SyncMeta>(table),
                  BaseReferences<_$AppDatabase, $SyncMetasTable, SyncMeta>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncMetasTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncMetasTable,
      SyncMeta,
      $$SyncMetasTableFilterComposer,
      $$SyncMetasTableOrderingComposer,
      $$SyncMetasTableAnnotationComposer,
      $$SyncMetasTableCreateCompanionBuilder,
      $$SyncMetasTableUpdateCompanionBuilder,
      (SyncMeta, BaseReferences<_$AppDatabase, $SyncMetasTable, SyncMeta>),
      SyncMeta,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$CatsTableTableManager get cats => $$CatsTableTableManager(_db, _db.cats);
  $$CareDimensionsTableTableManager get careDimensions =>
      $$CareDimensionsTableTableManager(_db, _db.careDimensions);
  $$CareDimensionOptionsTableTableManager get careDimensionOptions =>
      $$CareDimensionOptionsTableTableManager(_db, _db.careDimensionOptions);
  $$FeedsTableTableManager get feeds =>
      $$FeedsTableTableManager(_db, _db.feeds);
  $$FeedAcceptancesTableTableManager get feedAcceptances =>
      $$FeedAcceptancesTableTableManager(_db, _db.feedAcceptances);
  $$SymptomRecordsTableTableManager get symptomRecords =>
      $$SymptomRecordsTableTableManager(_db, _db.symptomRecords);
  $$WaterObservationsTableTableManager get waterObservations =>
      $$WaterObservationsTableTableManager(_db, _db.waterObservations);
  $$WeightRecordsTableTableManager get weightRecords =>
      $$WeightRecordsTableTableManager(_db, _db.weightRecords);
  $$MedicalRecordsTableTableManager get medicalRecords =>
      $$MedicalRecordsTableTableManager(_db, _db.medicalRecords);
  $$ExcretionRecordsTableTableManager get excretionRecords =>
      $$ExcretionRecordsTableTableManager(_db, _db.excretionRecords);
  $$SyncMetasTableTableManager get syncMetas =>
      $$SyncMetasTableTableManager(_db, _db.syncMetas);
}
