enum EntryType { text, image, video, audio, voiceNote }

enum EvidenceStatus { recorded, aiInterpretation, verified }

enum UploadStatus { synced, pending, uploading, failed }

enum InferenceSource { onDevice, cloud, none }

enum ConnectionType {
  sameLocation,
  sameEvent,
  samePerson,
  sameTopic,
  supports,
  contradicts,
}

enum StoryFormat { documentaryOutline, researchDossier, fieldReport }

class GeoLocation {
  const GeoLocation({
    required this.latitude,
    required this.longitude,
    this.label,
  });

  final double latitude;
  final double longitude;
  final String? label;

  Map<String, dynamic> toJson() => {
        'latitude': latitude,
        'longitude': longitude,
        if (label != null) 'label': label,
      };

  factory GeoLocation.fromJson(Map<String, dynamic> json) => GeoLocation(
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
        label: json['label'] as String?,
      );
}

class Project {
  const Project({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.description,
    this.locationLabel,
    required this.createdAt,
    required this.updatedAt,
    this.isSample = false,
    this.syncToCloud = false,
  });

  final String id;
  final String ownerId;
  final String title;
  final String description;
  final String? locationLabel;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isSample;
  final bool syncToCloud;

  Project copyWith({
    String? title,
    String? description,
    String? locationLabel,
    DateTime? updatedAt,
    bool? syncToCloud,
  }) =>
      Project(
        id: id,
        ownerId: ownerId,
        title: title ?? this.title,
        description: description ?? this.description,
        locationLabel: locationLabel ?? this.locationLabel,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        isSample: isSample,
        syncToCloud: syncToCloud ?? this.syncToCloud,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'ownerId': ownerId,
        'title': title,
        'description': description,
        if (locationLabel != null) 'locationLabel': locationLabel,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'isSample': isSample,
        'syncToCloud': syncToCloud,
      };

  factory Project.fromJson(Map<String, dynamic> json) => Project(
        id: json['id'] as String,
        ownerId: json['ownerId'] as String,
        title: json['title'] as String,
        description: json['description'] as String? ?? '',
        locationLabel: json['locationLabel'] as String?,
        createdAt: DateTime.parse(json['createdAt'] as String),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
        isSample: json['isSample'] as bool? ?? false,
        syncToCloud: json['syncToCloud'] as bool? ?? false,
      );
}

class FieldEntry {
  const FieldEntry({
    required this.id,
    required this.projectId,
    required this.ownerId,
    required this.type,
    required this.title,
    required this.content,
    this.mediaUrl,
    this.localMediaPath,
    this.storagePath,
    this.mediaMimeType,
    required this.capturedAt,
    required this.createdAt,
    required this.updatedAt,
    this.location,
    this.tags = const [],
    this.category,
    this.evidenceStatus = EvidenceStatus.recorded,
    this.uploadStatus = UploadStatus.synced,
    this.aiSummary,
    this.aiSuggestedTitle,
    this.aiTranscript,
    this.aiNeedsVerification = false,
    this.aiStatus = 'idle',
    this.aiInferenceSource = InferenceSource.none,
    this.aiModelUsed,
    this.posX = 40.0,
    this.posY = 40.0,
    this.orderIndex = 0,
    this.cardTint = 'paper',
  });

  final String id;
  final String projectId;
  final String ownerId;
  final EntryType type;
  final String title;
  final String content;
  final String? mediaUrl;
  final String? localMediaPath;
  final String? storagePath;
  final String? mediaMimeType;
  final DateTime capturedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final GeoLocation? location;
  final List<String> tags;
  final String? category;
  final EvidenceStatus evidenceStatus;
  final UploadStatus uploadStatus;
  final String? aiSummary;
  final String? aiSuggestedTitle;
  final String? aiTranscript;
  final bool aiNeedsVerification;
  final String aiStatus;
  final InferenceSource aiInferenceSource;
  final String? aiModelUsed;
  final double posX;
  final double posY;
  final int orderIndex;
  final String cardTint;

  FieldEntry copyWith({
    String? title,
    String? content,
    String? mediaUrl,
    String? localMediaPath,
    String? storagePath,
    List<String>? tags,
    String? category,
    EvidenceStatus? evidenceStatus,
    UploadStatus? uploadStatus,
    String? aiSummary,
    String? aiSuggestedTitle,
    String? aiTranscript,
    bool? aiNeedsVerification,
    String? aiStatus,
    InferenceSource? aiInferenceSource,
    String? aiModelUsed,
    DateTime? updatedAt,
    double? posX,
    double? posY,
    int? orderIndex,
    String? cardTint,
  }) =>
      FieldEntry(
        id: id,
        projectId: projectId,
        ownerId: ownerId,
        type: type,
        title: title ?? this.title,
        content: content ?? this.content,
        mediaUrl: mediaUrl ?? this.mediaUrl,
        localMediaPath: localMediaPath ?? this.localMediaPath,
        storagePath: storagePath ?? this.storagePath,
        mediaMimeType: mediaMimeType,
        capturedAt: capturedAt,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        location: location,
        tags: tags ?? this.tags,
        category: category ?? this.category,
        evidenceStatus: evidenceStatus ?? this.evidenceStatus,
        uploadStatus: uploadStatus ?? this.uploadStatus,
        aiSummary: aiSummary ?? this.aiSummary,
        aiSuggestedTitle: aiSuggestedTitle ?? this.aiSuggestedTitle,
        aiTranscript: aiTranscript ?? this.aiTranscript,
        aiNeedsVerification: aiNeedsVerification ?? this.aiNeedsVerification,
        aiStatus: aiStatus ?? this.aiStatus,
        aiInferenceSource: aiInferenceSource ?? this.aiInferenceSource,
        aiModelUsed: aiModelUsed ?? this.aiModelUsed,
        posX: posX ?? this.posX,
        posY: posY ?? this.posY,
        orderIndex: orderIndex ?? this.orderIndex,
        cardTint: cardTint ?? this.cardTint,
      );

  static String _entryTypeToWire(EntryType t) => switch (t) {
        EntryType.text => 'text',
        EntryType.image => 'image',
        EntryType.video => 'video',
        EntryType.audio => 'audio',
        EntryType.voiceNote => 'voice_note',
      };

  static EntryType _entryTypeFromWire(String? s) => switch (s) {
        'image' => EntryType.image,
        'video' => EntryType.video,
        'audio' => EntryType.audio,
        'voice_note' => EntryType.voiceNote,
        _ => EntryType.text,
      };

  static String _evidenceStatusToWire(EvidenceStatus s) => switch (s) {
        EvidenceStatus.recorded => 'recorded',
        EvidenceStatus.aiInterpretation => 'ai_interpretation',
        EvidenceStatus.verified => 'verified',
      };

  static EvidenceStatus _evidenceStatusFromWire(String? s) => switch (s) {
        'ai_interpretation' => EvidenceStatus.aiInterpretation,
        'verified' => EvidenceStatus.verified,
        _ => EvidenceStatus.recorded,
      };

  static String _inferenceSourceToWire(InferenceSource s) => switch (s) {
        InferenceSource.onDevice => 'on_device',
        InferenceSource.cloud => 'cloud',
        InferenceSource.none => 'none',
      };

  static InferenceSource _inferenceSourceFromWire(String? s) => switch (s) {
        'on_device' => InferenceSource.onDevice,
        'cloud' => InferenceSource.cloud,
        _ => InferenceSource.none,
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'projectId': projectId,
        'ownerId': ownerId,
        'type': _entryTypeToWire(type),
        'title': title,
        'content': content,
        if (mediaUrl != null) 'mediaUrl': mediaUrl,
        if (localMediaPath != null) 'localMediaPath': localMediaPath,
        if (storagePath != null) 'storagePath': storagePath,
        if (mediaMimeType != null) 'mediaMimeType': mediaMimeType,
        'capturedAt': capturedAt.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        if (location != null) 'location': location!.toJson(),
        'tags': tags,
        if (category != null) 'category': category,
        'evidenceStatus': _evidenceStatusToWire(evidenceStatus),
        'uploadStatus': uploadStatus.name,
        if (aiSummary != null) 'aiSummary': aiSummary,
        if (aiSuggestedTitle != null) 'aiSuggestedTitle': aiSuggestedTitle,
        if (aiTranscript != null) 'aiTranscript': aiTranscript,
        'aiNeedsVerification': aiNeedsVerification,
        'aiStatus': aiStatus,
        'aiInferenceSource': _inferenceSourceToWire(aiInferenceSource),
        if (aiModelUsed != null) 'aiModelUsed': aiModelUsed,
        'posX': posX,
        'posY': posY,
        'orderIndex': orderIndex,
        'cardTint': cardTint,
      };

  factory FieldEntry.fromJson(Map<String, dynamic> json) => FieldEntry(
        id: json['id'] as String,
        projectId: json['projectId'] as String,
        ownerId: json['ownerId'] as String,
        type: _entryTypeFromWire(json['type'] as String?),
        title: json['title'] as String? ?? 'Untitled',
        content: json['content'] as String? ?? '',
        mediaUrl: json['mediaUrl'] as String?,
        localMediaPath: json['localMediaPath'] as String?,
        storagePath: json['storagePath'] as String?,
        mediaMimeType: json['mediaMimeType'] as String?,
        capturedAt: DateTime.parse(json['capturedAt'] as String),
        createdAt: DateTime.parse(json['createdAt'] as String),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
        location: json['location'] != null
            ? GeoLocation.fromJson(
                Map<String, dynamic>.from(json['location'] as Map))
            : null,
        tags: (json['tags'] as List?)?.cast<String>() ?? const [],
        category: json['category'] as String?,
        evidenceStatus:
            _evidenceStatusFromWire(json['evidenceStatus'] as String?),
        uploadStatus: UploadStatus.values.firstWhere(
          (e) => e.name == json['uploadStatus'],
          orElse: () => UploadStatus.synced,
        ),
        aiSummary: json['aiSummary'] as String?,
        aiSuggestedTitle: json['aiSuggestedTitle'] as String?,
        aiTranscript: json['aiTranscript'] as String?,
        aiNeedsVerification: json['aiNeedsVerification'] as bool? ?? false,
        aiStatus: json['aiStatus'] as String? ?? 'idle',
        aiInferenceSource:
            _inferenceSourceFromWire(json['aiInferenceSource'] as String?),
        aiModelUsed: json['aiModelUsed'] as String?,
        posX: (json['posX'] as num?)?.toDouble() ?? 40.0,
        posY: (json['posY'] as num?)?.toDouble() ?? 40.0,
        orderIndex: (json['orderIndex'] as num?)?.toInt() ?? 0,
        cardTint: json['cardTint'] as String? ?? 'paper',
      );
}

class EvidenceConnection {
  const EvidenceConnection({
    required this.id,
    required this.projectId,
    required this.ownerId,
    required this.sourceEntryId,
    required this.targetEntryId,
    required this.relationship,
    required this.rationale,
    required this.status,
    required this.createdBy,
    this.inferenceSource,
    required this.createdAt,
  });

  final String id;
  final String projectId;
  final String ownerId;
  final String sourceEntryId;
  final String targetEntryId;
  final ConnectionType relationship;
  final String rationale;
  final String status; // 'suggested' | 'approved'
  final String createdBy; // 'user' | 'ai'
  final InferenceSource? inferenceSource;
  final DateTime createdAt;

  EvidenceConnection copyWith({String? status}) => EvidenceConnection(
        id: id,
        projectId: projectId,
        ownerId: ownerId,
        sourceEntryId: sourceEntryId,
        targetEntryId: targetEntryId,
        relationship: relationship,
        rationale: rationale,
        status: status ?? this.status,
        createdBy: createdBy,
        inferenceSource: inferenceSource,
        createdAt: createdAt,
      );

  static String relationshipToWire(ConnectionType c) => switch (c) {
        ConnectionType.sameLocation => 'same_location',
        ConnectionType.sameEvent => 'same_event',
        ConnectionType.samePerson => 'same_person',
        ConnectionType.sameTopic => 'same_topic',
        ConnectionType.supports => 'supports',
        ConnectionType.contradicts => 'contradicts',
      };

  static ConnectionType relationshipFromWire(String? s) => switch (s) {
        'same_location' => ConnectionType.sameLocation,
        'same_event' => ConnectionType.sameEvent,
        'same_person' => ConnectionType.samePerson,
        'supports' => ConnectionType.supports,
        'contradicts' => ConnectionType.contradicts,
        _ => ConnectionType.sameTopic,
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'projectId': projectId,
        'ownerId': ownerId,
        'sourceEntryId': sourceEntryId,
        'targetEntryId': targetEntryId,
        'relationship': relationshipToWire(relationship),
        'rationale': rationale,
        'status': status,
        'createdBy': createdBy,
        if (inferenceSource != null)
          'inferenceSource': switch (inferenceSource!) {
            InferenceSource.onDevice => 'on_device',
            InferenceSource.cloud => 'cloud',
            InferenceSource.none => 'none',
          },
        'createdAt': createdAt.toIso8601String(),
      };

  factory EvidenceConnection.fromJson(Map<String, dynamic> json) =>
      EvidenceConnection(
        id: json['id'] as String,
        projectId: json['projectId'] as String,
        ownerId: json['ownerId'] as String,
        sourceEntryId: json['sourceEntryId'] as String,
        targetEntryId: json['targetEntryId'] as String,
        relationship: relationshipFromWire(json['relationship'] as String?),
        rationale: json['rationale'] as String? ?? '',
        status: json['status'] as String? ?? 'approved',
        createdBy: json['createdBy'] as String? ?? 'user',
        inferenceSource: switch (json['inferenceSource'] as String?) {
          'on_device' => InferenceSource.onDevice,
          'cloud' => InferenceSource.cloud,
          _ => null,
        },
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}

class StorySection {
  const StorySection({
    required this.id,
    required this.heading,
    required this.content,
    this.citedEntryIds = const [],
    this.evidenceStatus = EvidenceStatus.aiInterpretation,
  });

  final String id;
  final String heading;
  final String content;
  final List<String> citedEntryIds;
  final EvidenceStatus evidenceStatus;

  StorySection copyWith({String? content}) => StorySection(
        id: id,
        heading: heading,
        content: content ?? this.content,
        citedEntryIds: citedEntryIds,
        evidenceStatus: evidenceStatus,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'heading': heading,
        'content': content,
        'citedEntryIds': citedEntryIds,
        'evidenceStatus': switch (evidenceStatus) {
          EvidenceStatus.recorded => 'recorded',
          EvidenceStatus.verified => 'verified',
          EvidenceStatus.aiInterpretation => 'ai_interpretation',
        },
      };

  factory StorySection.fromJson(Map<String, dynamic> json) => StorySection(
        id: json['id'] as String? ?? 'sec',
        heading: json['heading'] as String? ?? 'Section',
        content: json['content'] as String? ?? '',
        citedEntryIds:
            (json['citedEntryIds'] as List?)?.cast<String>() ?? const [],
        evidenceStatus: switch (json['evidenceStatus'] as String?) {
          'recorded' => EvidenceStatus.recorded,
          'verified' => EvidenceStatus.verified,
          _ => EvidenceStatus.aiInterpretation,
        },
      );
}

class StoryDocument {
  const StoryDocument({
    required this.id,
    required this.projectId,
    required this.ownerId,
    required this.title,
    required this.format,
    required this.sections,
    required this.inferenceSource,
    this.modelUsed,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String projectId;
  final String ownerId;
  final String title;
  final StoryFormat format;
  final List<StorySection> sections;
  final InferenceSource inferenceSource;
  final String? modelUsed;
  final DateTime createdAt;
  final DateTime updatedAt;

  StoryDocument copyWith({
    List<StorySection>? sections,
    DateTime? updatedAt,
  }) =>
      StoryDocument(
        id: id,
        projectId: projectId,
        ownerId: ownerId,
        title: title,
        format: format,
        sections: sections ?? this.sections,
        inferenceSource: inferenceSource,
        modelUsed: modelUsed,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'projectId': projectId,
        'ownerId': ownerId,
        'title': title,
        'format': switch (format) {
          StoryFormat.documentaryOutline => 'documentary_outline',
          StoryFormat.researchDossier => 'research_dossier',
          StoryFormat.fieldReport => 'field_report',
        },
        'sections': sections.map((s) => s.toJson()).toList(),
        'inferenceSource':
            inferenceSource == InferenceSource.onDevice ? 'on_device' : 'cloud',
        if (modelUsed != null) 'modelUsed': modelUsed,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory StoryDocument.fromJson(Map<String, dynamic> json) => StoryDocument(
        id: json['id'] as String,
        projectId: json['projectId'] as String,
        ownerId: json['ownerId'] as String,
        title: json['title'] as String,
        format: switch (json['format'] as String?) {
          'research_dossier' => StoryFormat.researchDossier,
          'field_report' => StoryFormat.fieldReport,
          _ => StoryFormat.documentaryOutline,
        },
        sections: (json['sections'] as List? ?? [])
            .map((e) => StorySection.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        inferenceSource: json['inferenceSource'] == 'on_device'
            ? InferenceSource.onDevice
            : InferenceSource.cloud,
        modelUsed: json['modelUsed'] as String?,
        createdAt: DateTime.parse(json['createdAt'] as String),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
      );
}

class AIJobLog {
  const AIJobLog({
    required this.id,
    required this.projectId,
    required this.task,
    required this.inferenceSource,
    this.modelUsed,
    required this.status,
    this.latencyMs,
    this.error,
    required this.createdAt,
  });

  final String id;
  final String projectId;
  final String task;
  final InferenceSource inferenceSource;
  final String? modelUsed;
  final String status;
  final int? latencyMs;
  final String? error;
  final DateTime createdAt;
}

class ResearchMessage {
  const ResearchMessage({
    required this.id,
    required this.isUser,
    required this.content,
    this.citedEntryIds = const [],
    this.inferenceSource,
    this.modelUsed,
    required this.createdAt,
  });

  final String id;
  final bool isUser;
  final String content;
  final List<String> citedEntryIds;
  final InferenceSource? inferenceSource;
  final String? modelUsed;
  final DateTime createdAt;
}

class StructuredNoteAnalysis {
  const StructuredNoteAnalysis({
    required this.title,
    required this.summary,
    required this.tags,
    required this.category,
    required this.relatedTopics,
    required this.needsVerification,
  });

  final String title;
  final String summary;
  final List<String> tags;
  final String category;
  final List<String> relatedTopics;
  final bool needsVerification;
}
