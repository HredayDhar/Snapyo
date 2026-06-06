// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'photo_metadata.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetPhotoMetadataCollection on Isar {
  IsarCollection<PhotoMetadata> get photoMetadatas => this.collection();
}

const PhotoMetadataSchema = CollectionSchema(
  name: r'PhotoMetadata',
  id: -5535312651148055742,
  properties: {
    r'capturedAt': PropertySchema(
      id: 0,
      name: r'capturedAt',
      type: IsarType.dateTime,
    ),
    r'filePath': PropertySchema(
      id: 1,
      name: r'filePath',
      type: IsarType.string,
    ),
    r'genre': PropertySchema(
      id: 2,
      name: r'genre',
      type: IsarType.string,
    ),
    r'isOnGoldenRatio': PropertySchema(
      id: 3,
      name: r'isOnGoldenRatio',
      type: IsarType.bool,
    ),
    r'isOnThird': PropertySchema(
      id: 4,
      name: r'isOnThird',
      type: IsarType.bool,
    ),
    r'lightingMean': PropertySchema(
      id: 5,
      name: r'lightingMean',
      type: IsarType.double,
    ),
    r'poseId': PropertySchema(
      id: 6,
      name: r'poseId',
      type: IsarType.string,
    ),
    r'poseMatchScore': PropertySchema(
      id: 7,
      name: r'poseMatchScore',
      type: IsarType.double,
    )
  },
  estimateSize: _photoMetadataEstimateSize,
  serialize: _photoMetadataSerialize,
  deserialize: _photoMetadataDeserialize,
  deserializeProp: _photoMetadataDeserializeProp,
  idName: r'id',
  indexes: {},
  links: {},
  embeddedSchemas: {},
  getId: _photoMetadataGetId,
  getLinks: _photoMetadataGetLinks,
  attach: _photoMetadataAttach,
  version: '3.1.0+1',
);

int _photoMetadataEstimateSize(
  PhotoMetadata object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  bytesCount += 3 + object.filePath.length * 3;
  {
    final value = object.genre;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  {
    final value = object.poseId;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  return bytesCount;
}

void _photoMetadataSerialize(
  PhotoMetadata object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeDateTime(offsets[0], object.capturedAt);
  writer.writeString(offsets[1], object.filePath);
  writer.writeString(offsets[2], object.genre);
  writer.writeBool(offsets[3], object.isOnGoldenRatio);
  writer.writeBool(offsets[4], object.isOnThird);
  writer.writeDouble(offsets[5], object.lightingMean);
  writer.writeString(offsets[6], object.poseId);
  writer.writeDouble(offsets[7], object.poseMatchScore);
}

PhotoMetadata _photoMetadataDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = PhotoMetadata();
  object.capturedAt = reader.readDateTime(offsets[0]);
  object.filePath = reader.readString(offsets[1]);
  object.genre = reader.readStringOrNull(offsets[2]);
  object.id = id;
  object.isOnGoldenRatio = reader.readBool(offsets[3]);
  object.isOnThird = reader.readBool(offsets[4]);
  object.lightingMean = reader.readDoubleOrNull(offsets[5]);
  object.poseId = reader.readStringOrNull(offsets[6]);
  object.poseMatchScore = reader.readDoubleOrNull(offsets[7]);
  return object;
}

P _photoMetadataDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readDateTime(offset)) as P;
    case 1:
      return (reader.readString(offset)) as P;
    case 2:
      return (reader.readStringOrNull(offset)) as P;
    case 3:
      return (reader.readBool(offset)) as P;
    case 4:
      return (reader.readBool(offset)) as P;
    case 5:
      return (reader.readDoubleOrNull(offset)) as P;
    case 6:
      return (reader.readStringOrNull(offset)) as P;
    case 7:
      return (reader.readDoubleOrNull(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

Id _photoMetadataGetId(PhotoMetadata object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _photoMetadataGetLinks(PhotoMetadata object) {
  return [];
}

void _photoMetadataAttach(
    IsarCollection<dynamic> col, Id id, PhotoMetadata object) {
  object.id = id;
}

extension PhotoMetadataQueryWhereSort
    on QueryBuilder<PhotoMetadata, PhotoMetadata, QWhere> {
  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterWhere> anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }
}

extension PhotoMetadataQueryWhere
    on QueryBuilder<PhotoMetadata, PhotoMetadata, QWhereClause> {
  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterWhereClause> idEqualTo(
      Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(
        lower: id,
        upper: id,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterWhereClause> idNotEqualTo(
      Id id) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IdWhereClause.lessThan(upper: id, includeUpper: false),
            )
            .addWhereClause(
              IdWhereClause.greaterThan(lower: id, includeLower: false),
            );
      } else {
        return query
            .addWhereClause(
              IdWhereClause.greaterThan(lower: id, includeLower: false),
            )
            .addWhereClause(
              IdWhereClause.lessThan(upper: id, includeUpper: false),
            );
      }
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterWhereClause> idGreaterThan(
      Id id,
      {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterWhereClause> idLessThan(
      Id id,
      {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterWhereClause> idBetween(
    Id lowerId,
    Id upperId, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(
        lower: lowerId,
        includeLower: includeLower,
        upper: upperId,
        includeUpper: includeUpper,
      ));
    });
  }
}

extension PhotoMetadataQueryFilter
    on QueryBuilder<PhotoMetadata, PhotoMetadata, QFilterCondition> {
  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      capturedAtEqualTo(DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'capturedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      capturedAtGreaterThan(
    DateTime value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'capturedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      capturedAtLessThan(
    DateTime value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'capturedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      capturedAtBetween(
    DateTime lower,
    DateTime upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'capturedAt',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      filePathEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'filePath',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      filePathGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'filePath',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      filePathLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'filePath',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      filePathBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'filePath',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      filePathStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'filePath',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      filePathEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'filePath',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      filePathContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'filePath',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      filePathMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'filePath',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      filePathIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'filePath',
        value: '',
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      filePathIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'filePath',
        value: '',
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      genreIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'genre',
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      genreIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'genre',
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      genreEqualTo(
    String? value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'genre',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      genreGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'genre',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      genreLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'genre',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      genreBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'genre',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      genreStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'genre',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      genreEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'genre',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      genreContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'genre',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      genreMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'genre',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      genreIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'genre',
        value: '',
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      genreIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'genre',
        value: '',
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition> idEqualTo(
      Id value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      idGreaterThan(
    Id value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition> idLessThan(
    Id value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition> idBetween(
    Id lower,
    Id upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'id',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      isOnGoldenRatioEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'isOnGoldenRatio',
        value: value,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      isOnThirdEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'isOnThird',
        value: value,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      lightingMeanIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'lightingMean',
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      lightingMeanIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'lightingMean',
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      lightingMeanEqualTo(
    double? value, {
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'lightingMean',
        value: value,
        epsilon: epsilon,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      lightingMeanGreaterThan(
    double? value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'lightingMean',
        value: value,
        epsilon: epsilon,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      lightingMeanLessThan(
    double? value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'lightingMean',
        value: value,
        epsilon: epsilon,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      lightingMeanBetween(
    double? lower,
    double? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'lightingMean',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        epsilon: epsilon,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      poseIdIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'poseId',
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      poseIdIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'poseId',
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      poseIdEqualTo(
    String? value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'poseId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      poseIdGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'poseId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      poseIdLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'poseId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      poseIdBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'poseId',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      poseIdStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'poseId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      poseIdEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'poseId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      poseIdContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'poseId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      poseIdMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'poseId',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      poseIdIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'poseId',
        value: '',
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      poseIdIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'poseId',
        value: '',
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      poseMatchScoreIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'poseMatchScore',
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      poseMatchScoreIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'poseMatchScore',
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      poseMatchScoreEqualTo(
    double? value, {
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'poseMatchScore',
        value: value,
        epsilon: epsilon,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      poseMatchScoreGreaterThan(
    double? value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'poseMatchScore',
        value: value,
        epsilon: epsilon,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      poseMatchScoreLessThan(
    double? value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'poseMatchScore',
        value: value,
        epsilon: epsilon,
      ));
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterFilterCondition>
      poseMatchScoreBetween(
    double? lower,
    double? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'poseMatchScore',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        epsilon: epsilon,
      ));
    });
  }
}

extension PhotoMetadataQueryObject
    on QueryBuilder<PhotoMetadata, PhotoMetadata, QFilterCondition> {}

extension PhotoMetadataQueryLinks
    on QueryBuilder<PhotoMetadata, PhotoMetadata, QFilterCondition> {}

extension PhotoMetadataQuerySortBy
    on QueryBuilder<PhotoMetadata, PhotoMetadata, QSortBy> {
  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy> sortByCapturedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'capturedAt', Sort.asc);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy>
      sortByCapturedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'capturedAt', Sort.desc);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy> sortByFilePath() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'filePath', Sort.asc);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy>
      sortByFilePathDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'filePath', Sort.desc);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy> sortByGenre() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'genre', Sort.asc);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy> sortByGenreDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'genre', Sort.desc);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy>
      sortByIsOnGoldenRatio() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isOnGoldenRatio', Sort.asc);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy>
      sortByIsOnGoldenRatioDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isOnGoldenRatio', Sort.desc);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy> sortByIsOnThird() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isOnThird', Sort.asc);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy>
      sortByIsOnThirdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isOnThird', Sort.desc);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy>
      sortByLightingMean() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lightingMean', Sort.asc);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy>
      sortByLightingMeanDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lightingMean', Sort.desc);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy> sortByPoseId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'poseId', Sort.asc);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy> sortByPoseIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'poseId', Sort.desc);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy>
      sortByPoseMatchScore() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'poseMatchScore', Sort.asc);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy>
      sortByPoseMatchScoreDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'poseMatchScore', Sort.desc);
    });
  }
}

extension PhotoMetadataQuerySortThenBy
    on QueryBuilder<PhotoMetadata, PhotoMetadata, QSortThenBy> {
  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy> thenByCapturedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'capturedAt', Sort.asc);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy>
      thenByCapturedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'capturedAt', Sort.desc);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy> thenByFilePath() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'filePath', Sort.asc);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy>
      thenByFilePathDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'filePath', Sort.desc);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy> thenByGenre() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'genre', Sort.asc);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy> thenByGenreDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'genre', Sort.desc);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy> thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy> thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy>
      thenByIsOnGoldenRatio() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isOnGoldenRatio', Sort.asc);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy>
      thenByIsOnGoldenRatioDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isOnGoldenRatio', Sort.desc);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy> thenByIsOnThird() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isOnThird', Sort.asc);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy>
      thenByIsOnThirdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isOnThird', Sort.desc);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy>
      thenByLightingMean() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lightingMean', Sort.asc);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy>
      thenByLightingMeanDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lightingMean', Sort.desc);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy> thenByPoseId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'poseId', Sort.asc);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy> thenByPoseIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'poseId', Sort.desc);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy>
      thenByPoseMatchScore() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'poseMatchScore', Sort.asc);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QAfterSortBy>
      thenByPoseMatchScoreDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'poseMatchScore', Sort.desc);
    });
  }
}

extension PhotoMetadataQueryWhereDistinct
    on QueryBuilder<PhotoMetadata, PhotoMetadata, QDistinct> {
  QueryBuilder<PhotoMetadata, PhotoMetadata, QDistinct> distinctByCapturedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'capturedAt');
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QDistinct> distinctByFilePath(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'filePath', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QDistinct> distinctByGenre(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'genre', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QDistinct>
      distinctByIsOnGoldenRatio() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'isOnGoldenRatio');
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QDistinct> distinctByIsOnThird() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'isOnThird');
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QDistinct>
      distinctByLightingMean() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'lightingMean');
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QDistinct> distinctByPoseId(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'poseId', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<PhotoMetadata, PhotoMetadata, QDistinct>
      distinctByPoseMatchScore() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'poseMatchScore');
    });
  }
}

extension PhotoMetadataQueryProperty
    on QueryBuilder<PhotoMetadata, PhotoMetadata, QQueryProperty> {
  QueryBuilder<PhotoMetadata, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<PhotoMetadata, DateTime, QQueryOperations> capturedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'capturedAt');
    });
  }

  QueryBuilder<PhotoMetadata, String, QQueryOperations> filePathProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'filePath');
    });
  }

  QueryBuilder<PhotoMetadata, String?, QQueryOperations> genreProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'genre');
    });
  }

  QueryBuilder<PhotoMetadata, bool, QQueryOperations>
      isOnGoldenRatioProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'isOnGoldenRatio');
    });
  }

  QueryBuilder<PhotoMetadata, bool, QQueryOperations> isOnThirdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'isOnThird');
    });
  }

  QueryBuilder<PhotoMetadata, double?, QQueryOperations>
      lightingMeanProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'lightingMean');
    });
  }

  QueryBuilder<PhotoMetadata, String?, QQueryOperations> poseIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'poseId');
    });
  }

  QueryBuilder<PhotoMetadata, double?, QQueryOperations>
      poseMatchScoreProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'poseMatchScore');
    });
  }
}
