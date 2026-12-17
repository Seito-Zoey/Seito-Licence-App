import 'package:equatable/equatable.dart';

/// 相片类别（P15）：機器/維修後 为必需（紅色 *必須輸入）。
/// 第四类是 P17 的「備註」相片。
enum PhotoCategory { machine, before, after, note }

/// 草稿内一张相片：本地文件路径 + 已上传的远端 photoId（同步用）。
class DraftPhoto extends Equatable {
  const DraftPhoto({
    required this.photoId,
    required this.localPath,
    this.remoteId,
  });

  /// 本地生成 id（uuid）。
  final String photoId;
  final String localPath;

  /// 上传成功后由服务端下发的 photoId；null = 待上传。
  final String? remoteId;

  DraftPhoto copyWith({String? remoteId}) => DraftPhoto(
    photoId: photoId,
    localPath: localPath,
    remoteId: remoteId ?? this.remoteId,
  );

  @override
  List<Object?> get props => [photoId];
}
