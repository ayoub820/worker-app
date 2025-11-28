class DocumentModel {
  final int id;
  final String title;
  final String description;
  final String category;
  final String? fileUrl; // remote PDF / video URL
  final String? thumbnailUrl; // remote preview image
  final String? content; // plain-text or base64

  /* NEW local-asset fields */
  final String? icon; // emoji string
  final String? file; // local asset path  e.g. "assets/docs/x.pdf"

  const DocumentModel({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    this.fileUrl,
    this.thumbnailUrl,
    this.content,
    this.icon,
    this.file,
  });

  /* remote JSON (old) */
  factory DocumentModel.fromJson(Map<String, dynamic> json) {
    return DocumentModel(
      id: json['id'] as int,
      title: json['title'] as String,
      description: json['description'] as String,
      category: json['category'] as String,
      fileUrl: json['file_url'] as String?,
      thumbnailUrl: json['thumbnail_url'] as String?,
      content: json['content'] as String?,
    );
  }

  /* local JSON (new) */
  factory DocumentModel.fromLocalJson(Map<String, dynamic> json) {
    return DocumentModel(
      id: int.parse(json['id'].toString()),
      title: json['title'] as String,
      description: json['description'] as String,
      category: json['category'] as String,
      icon: json['icon'] as String?,
      file: json['file'] as String?,
    );
  }

  /* SQLite map */
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'category': category,
      'file_url': fileUrl,
      'thumbnail_url': thumbnailUrl,
      'content': content,
    };
  }

  Map<String, dynamic> toJson() => toMap();
}
