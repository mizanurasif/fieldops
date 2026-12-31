class Attachment {
  const Attachment({
    required this.id,
    required this.mimeType,
    required this.sizeBytes,
  });

  factory Attachment.fromJson(Map<String, dynamic> json) => Attachment(
    id: json['id'] as String,
    mimeType: json['mimeType'] as String,
    sizeBytes: json['sizeBytes'] as int,
  );

  final String id;
  final String mimeType;
  final int sizeBytes;
}