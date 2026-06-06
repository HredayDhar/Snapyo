import 'package:isar/isar.dart';

part 'photo_metadata.g.dart';

@Collection()
class PhotoMetadata {
  Id id = Isar.autoIncrement;
  late String filePath;
  late DateTime capturedAt;
  String? genre;
  String? poseId;
  double? poseMatchScore;
  double? lightingMean;
  bool isOnThird = false;
  bool isOnGoldenRatio = false;
}
