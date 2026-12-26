class ExportRecord {
  final String id;
  final String projectId;
  final String projectName;
  final String filePath;
  final String? galleryUri;
  final String format; // mp4 | gif | png
  final int width;
  final int height;
  final double durationSec;
  final int fileSizeBytes;
  final DateTime createdAt;

  const ExportRecord({
    required this.id,
    required this.projectId,
    required this.projectName,
    required this.filePath,
    this.galleryUri,
    required this.format,
    required this.width,
    required this.height,
    required this.durationSec,
    required this.fileSizeBytes,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'project_id': projectId,
        'project_name': projectName,
        'file_path': filePath,
        'gallery_uri': galleryUri,
        'format': format,
        'width': width,
        'height': height,
        'duration_sec': durationSec,
        'file_size_bytes': fileSizeBytes,
        'created_at': createdAt.toIso8601String(),
      };

  factory ExportRecord.fromMap(Map<String, dynamic> map) {
    return ExportRecord(
      id: map['id'] as String,
      projectId: map['project_id'] as String,
      projectName: map['project_name'] as String,
      filePath: map['file_path'] as String,
      galleryUri: map['gallery_uri'] as String?,
      format: map['format'] as String,
      width: (map['width'] as num).toInt(),
      height: (map['height'] as num).toInt(),
      durationSec: (map['duration_sec'] as num).toDouble(),
      fileSizeBytes: (map['file_size_bytes'] as num).toInt(),
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
