import '../../constants/care_category.dart';
import '../../constants/care_dimension_code.dart';

const List<CareDimensionSeed> careDimensionSeeds = [
  CareDimensionSeed(
    category: CareCategory.feed,
    code: CareDimensionCode.feedAcceptance,
    label: '接受度',
    options: ['超級不愛', '不愛', '普通', '喜歡']
  ),
  CareDimensionSeed(
    category: CareCategory.feed,
    code: CareDimensionCode.feedGranuleSize,
    label: '飼料顆粒大小',
    options: ['大', '中', '小']
  ),
  CareDimensionSeed(
    category: CareCategory.excretion,
    code: CareDimensionCode.stoolGranuleSize,
    label: '排便顆粒大小',
    options: ['大', '中', '小']
  ),
  CareDimensionSeed(
    category: CareCategory.excretion,
    code: CareDimensionCode.stoolTexture,
    label: '排便性狀',
    options: ['正常', '軟便', '拉稀']
  ),
  CareDimensionSeed(
    category: CareCategory.excretion,
    code: CareDimensionCode.urineCondition,
    label: '尿液狀況',
    options: ['正常', '血尿', '其他異常']
  ),
  CareDimensionSeed(
    category: CareCategory.water,
    code: CareDimensionCode.waterLevel,
    label: '飲水程度',
    options: ['變多', '正常', '變少']
  )
];


class CareDimensionSeed {
  const CareDimensionSeed({
    required this.category,
    required this.code,
    required this.label,
    required this.options
  });

  final CareCategory category;
  final String code;
  final String label;
  final List<String> options;
}