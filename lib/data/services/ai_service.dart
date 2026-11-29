import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/memento_models.dart';
import 'edge_ai_service.dart';
import 'firebase_service.dart';

class AITaskResult<T> {
  const AITaskResult({
    required this.data,
    required this.inferenceSource,
    required this.modelUsed,
    required this.latencyMs,
  });

  final T data;
  final InferenceSource inferenceSource;
  final String modelUsed;
  final int latencyMs;
}

/// Hybrid AI Task Router:
/// - Tries On-Device LiteRT-LM (Gemma 4B) first for text improvement, photo
///   categorization, and audio categorization when a local model is loaded.
/// - Seamlessly falls back to Firebase AI Logic (Cloud Gemini) when the local
///   model is not yet installed, and uses Firebase AI Logic for multi-card
///   board synthesis, story dossiers, and image generation.
class MementoAIService {
  MementoAIService({required this.onJobLogged});

  final void Function(AIJobLog job) onJobLogged;
  final _uuid = const Uuid();

  GenerativeModel _buildCloudModel({
    GenerationConfig? generationConfig,
    String? modelOverride,
  }) {
    if (!FirebaseService.instance.isInitialized) {
      throw StateError(
        'Firebase is not initialized. Enable Firebase AI Logic in the Firebase Console or install a local Gemma 4B model in AI Lab.',
      );
    }
    final googleAI = FirebaseAI.googleAI(
      auth: FirebaseAuth.instance.currentUser != null
          ? FirebaseAuth.instance
          : null,
    );
    return googleAI.generativeModel(
      model: modelOverride ?? FirebaseService.instance.cloudModelName,
      generationConfig: generationConfig,
    );
  }

  String _extractJson(String raw) {
    final fenced = RegExp(r'```(?:json)?\s*([\s\S]*?)```').firstMatch(raw);
    if (fenced != null && fenced.group(1) != null) {
      return fenced.group(1)!.trim();
    }
    final start = raw.indexOf('{');
    final end = raw.lastIndexOf('}');
    if (start != -1 && end > start) {
      return raw.substring(start, end + 1);
    }
    return raw.trim();
  }

  /// HYBRID (On-Device Gemma 4B -> Cloud Gemini fallback):
  /// Inline text improvement for sticky notes without inventing facts.
  Future<AITaskResult<String>> improveText({
    required String projectId,
    required String text,
  }) async {
    final sw = Stopwatch()..start();
    final jobId = 'job-${_uuid.v4().substring(0, 8)}';
    final prompt = '''
Improve the clarity, grammar, and field-reporting precision of this sticky note.
Rules:
- Preserve every fact, date, and uncertainty exactly as written.
- NEVER invent new details.
- Return ONLY the improved note text, nothing else.

Note:
"""
$text
"""
''';

    // 1. Try On-Device LiteRT-LM (Gemma 4B)
    if (EdgeAIService.instance.isReady) {
      try {
        final localOut = await EdgeAIService.instance.generateLocal(
          prompt: prompt,
        );
        sw.stop();
        final modelLabel = EdgeAIService.instance.activeModelLabel;
        onJobLogged(AIJobLog(
          id: jobId,
          projectId: projectId,
          task: 'Improve sticky-note text (Edge)',
          inferenceSource: InferenceSource.onDevice,
          modelUsed: modelLabel,
          status: 'completed',
          latencyMs: sw.elapsedMilliseconds,
          createdAt: DateTime.now(),
        ));
        return AITaskResult(
          data: localOut.trim(),
          inferenceSource: InferenceSource.onDevice,
          modelUsed: modelLabel,
          latencyMs: sw.elapsedMilliseconds,
        );
      } catch (e) {
        debugPrint('[Memento Hybrid] Local Gemma improveText fallback: $e');
      }
    }

    // 2. Cloud Fallback via Firebase AI Logic
    try {
      final model = _buildCloudModel();
      final response = await model.generateContent([Content.text(prompt)]);
      final improved = (response.text ?? text).trim();
      final modelName = '${FirebaseService.instance.cloudModelName} (Cloud)';
      sw.stop();
      onJobLogged(AIJobLog(
        id: jobId,
        projectId: projectId,
        task: 'Improve sticky-note text',
        inferenceSource: InferenceSource.cloud,
        modelUsed: modelName,
        status: 'completed',
        latencyMs: sw.elapsedMilliseconds,
        createdAt: DateTime.now(),
      ));
      return AITaskResult(
        data: improved,
        inferenceSource: InferenceSource.cloud,
        modelUsed: modelName,
        latencyMs: sw.elapsedMilliseconds,
      );
    } catch (e) {
      sw.stop();
      onJobLogged(AIJobLog(
        id: jobId,
        projectId: projectId,
        task: 'Improve sticky-note text',
        inferenceSource: InferenceSource.none,
        status: 'failed',
        latencyMs: sw.elapsedMilliseconds,
        error: e.toString(),
        createdAt: DateTime.now(),
      ));
      rethrow;
    }
  }

  /// HYBRID (On-Device Gemma 4B -> Cloud Gemini fallback):
  /// Categorize & summarise a field note.
  Future<AITaskResult<StructuredNoteAnalysis>> organiseNote({
    required String projectId,
    required String noteText,
  }) async {
    final sw = Stopwatch()..start();
    final jobId = 'job-${_uuid.v4().substring(0, 8)}';
    final prompt = '''
You are Memento, an AI research assistant for documentary makers and field reporters.
Analyse the field observation below and return ONLY valid JSON:
{
  "title": "concise 4-8 word title",
  "summary": "1-2 sentence factual summary; NEVER invent facts",
  "tags": ["3 to 5 lowercase hyphenated tags"],
  "category": "observation | interview | historical_record | location | lead",
  "related_topics": ["1 to 3 research themes"],
  "needs_verification": true
}

Field observation:
"""
$noteText
"""
''';

    if (EdgeAIService.instance.isReady) {
      try {
        final raw = await EdgeAIService.instance.generateLocal(prompt: prompt);
        final analysis = _parseNoteAnalysis(raw);
        sw.stop();
        final modelLabel = EdgeAIService.instance.activeModelLabel;
        onJobLogged(AIJobLog(
          id: jobId,
          projectId: projectId,
          task: 'Categorise & summarise note (Edge)',
          inferenceSource: InferenceSource.onDevice,
          modelUsed: modelLabel,
          status: 'completed',
          latencyMs: sw.elapsedMilliseconds,
          createdAt: DateTime.now(),
        ));
        return AITaskResult(
          data: analysis,
          inferenceSource: InferenceSource.onDevice,
          modelUsed: modelLabel,
          latencyMs: sw.elapsedMilliseconds,
        );
      } catch (e) {
        debugPrint('[Memento Hybrid] Local Gemma organiseNote fallback: $e');
      }
    }

    final modelName = '${FirebaseService.instance.cloudModelName} (Cloud)';
    try {
      final model = _buildCloudModel(
        generationConfig: GenerationConfig(
          responseMimeType: 'application/json',
          responseSchema: Schema.object(
            properties: {
              'title': Schema.string(),
              'summary': Schema.string(),
              'tags': Schema.array(items: Schema.string()),
              'category': Schema.string(),
              'related_topics': Schema.array(items: Schema.string()),
              'needs_verification': Schema.boolean(),
            },
          ),
        ),
      );
      final response = await model.generateContent([Content.text(prompt)]);
      final analysis = _parseNoteAnalysis(response.text ?? '{}');
      sw.stop();
      onJobLogged(AIJobLog(
        id: jobId,
        projectId: projectId,
        task: 'Categorise & summarise note',
        inferenceSource: InferenceSource.cloud,
        modelUsed: modelName,
        status: 'completed',
        latencyMs: sw.elapsedMilliseconds,
        createdAt: DateTime.now(),
      ));
      return AITaskResult(
        data: analysis,
        inferenceSource: InferenceSource.cloud,
        modelUsed: modelName,
        latencyMs: sw.elapsedMilliseconds,
      );
    } catch (e) {
      sw.stop();
      onJobLogged(AIJobLog(
        id: jobId,
        projectId: projectId,
        task: 'Categorise & summarise note',
        inferenceSource: InferenceSource.none,
        status: 'failed',
        latencyMs: sw.elapsedMilliseconds,
        error: e.toString(),
        createdAt: DateTime.now(),
      ));
      rethrow;
    }
  }

  StructuredNoteAnalysis _parseNoteAnalysis(String rawText) {
    try {
      final decoded =
          jsonDecode(_extractJson(rawText)) as Map<String, dynamic>;
      return StructuredNoteAnalysis(
        title: (decoded['title'] as String?)?.trim().isNotEmpty == true
            ? decoded['title'] as String
            : 'Field Observation',
        summary: (decoded['summary'] as String?) ?? rawText,
        tags: (decoded['tags'] as List?)?.cast<String>() ?? const ['field-note'],
        category: (decoded['category'] as String?) ?? 'observation',
        relatedTopics:
            (decoded['related_topics'] as List?)?.cast<String>() ?? const [],
        needsVerification: decoded['needs_verification'] as bool? ?? true,
      );
    } catch (_) {
      return StructuredNoteAnalysis(
        title: 'Field Observation',
        summary: rawText.trim(),
        tags: const ['field-note'],
        category: 'observation',
        relatedTopics: const [],
        needsVerification: true,
      );
    }
  }

  /// HYBRID (On-Device Gemma 4B Vision -> Cloud Gemini fallback):
  /// Categorize & describe a case photograph.
  Future<AITaskResult<StructuredNoteAnalysis>> describeImage({
    required String projectId,
    required Uint8List imageBytes,
    required String mimeType,
    String? contextNote,
  }) async {
    final sw = Stopwatch()..start();
    final jobId = 'job-${_uuid.v4().substring(0, 8)}';
    final prompt = '''
Categorise and describe this field photograph objectively. Do not invent dates or names not visible.
${contextNote != null && contextNote.isNotEmpty ? 'Context: $contextNote' : ''}
Return ONLY JSON: {"title":"...","summary":"...","tags":["..."],"category":"evidence_photo|location|document|artifact","related_topics":["..."],"needs_verification":false}
''';

    if (EdgeAIService.instance.supportsVision) {
      try {
        final raw = await EdgeAIService.instance.generateLocal(
          prompt: prompt,
          imageBytes: imageBytes,
        );
        final analysis = _parseNoteAnalysis(raw);
        sw.stop();
        final modelLabel = EdgeAIService.instance.activeModelLabel;
        onJobLogged(AIJobLog(
          id: jobId,
          projectId: projectId,
          task: 'Categorise case photo (Edge)',
          inferenceSource: InferenceSource.onDevice,
          modelUsed: modelLabel,
          status: 'completed',
          latencyMs: sw.elapsedMilliseconds,
          createdAt: DateTime.now(),
        ));
        return AITaskResult(
          data: analysis,
          inferenceSource: InferenceSource.onDevice,
          modelUsed: modelLabel,
          latencyMs: sw.elapsedMilliseconds,
        );
      } catch (e) {
        debugPrint('[Memento Hybrid] Local Gemma describeImage fallback: $e');
      }
    }

    final modelName = '${FirebaseService.instance.cloudModelName} (Cloud)';
    try {
      final model = _buildCloudModel(
        generationConfig: GenerationConfig(
          responseMimeType: 'application/json',
          responseSchema: Schema.object(
            properties: {
              'title': Schema.string(),
              'summary': Schema.string(),
              'tags': Schema.array(items: Schema.string()),
              'category': Schema.string(),
              'related_topics': Schema.array(items: Schema.string()),
              'needs_verification': Schema.boolean(),
            },
          ),
        ),
      );
      final response = await model.generateContent([
        Content.multi([
          TextPart(prompt),
          InlineDataPart(mimeType, imageBytes),
        ]),
      ]);
      final analysis = _parseNoteAnalysis(response.text ?? '{}');
      sw.stop();
      onJobLogged(AIJobLog(
        id: jobId,
        projectId: projectId,
        task: 'Categorise case photo',
        inferenceSource: InferenceSource.cloud,
        modelUsed: modelName,
        status: 'completed',
        latencyMs: sw.elapsedMilliseconds,
        createdAt: DateTime.now(),
      ));
      return AITaskResult(
        data: analysis,
        inferenceSource: InferenceSource.cloud,
        modelUsed: modelName,
        latencyMs: sw.elapsedMilliseconds,
      );
    } catch (e) {
      sw.stop();
      onJobLogged(AIJobLog(
        id: jobId,
        projectId: projectId,
        task: 'Categorise case photo',
        inferenceSource: InferenceSource.none,
        status: 'failed',
        latencyMs: sw.elapsedMilliseconds,
        error: e.toString(),
        createdAt: DateTime.now(),
      ));
      rethrow;
    }
  }

  /// HYBRID (On-Device Gemma 4B Audio -> Cloud Gemini fallback):
  /// Categorize & transcribe an audio recording.
  Future<AITaskResult<StructuredNoteAnalysis>> analyseAudio({
    required String projectId,
    required Uint8List audioBytes,
    required String mimeType,
    String? contextNote,
  }) async {
    final sw = Stopwatch()..start();
    final jobId = 'job-${_uuid.v4().substring(0, 8)}';
    final prompt = '''
Transcribe and categorise this field audio recording without inventing details.
${contextNote != null && contextNote.isNotEmpty ? 'Context: $contextNote' : ''}
Return ONLY JSON: {"title":"...","summary":"concise summary + key quote","tags":["..."],"category":"interview|voice_memo|ambient_audio","related_topics":["..."],"needs_verification":true}
''';

    if (EdgeAIService.instance.supportsAudio) {
      try {
        final raw = await EdgeAIService.instance.generateLocal(
          prompt: prompt,
          audioBytes: audioBytes,
        );
        final analysis = _parseNoteAnalysis(raw);
        sw.stop();
        final modelLabel = EdgeAIService.instance.activeModelLabel;
        onJobLogged(AIJobLog(
          id: jobId,
          projectId: projectId,
          task: 'Categorise field audio (Edge)',
          inferenceSource: InferenceSource.onDevice,
          modelUsed: modelLabel,
          status: 'completed',
          latencyMs: sw.elapsedMilliseconds,
          createdAt: DateTime.now(),
        ));
        return AITaskResult(
          data: analysis,
          inferenceSource: InferenceSource.onDevice,
          modelUsed: modelLabel,
          latencyMs: sw.elapsedMilliseconds,
        );
      } catch (e) {
        debugPrint('[Memento Hybrid] Local Gemma analyseAudio fallback: $e');
      }
    }

    final modelName = '${FirebaseService.instance.cloudModelName} (Cloud)';
    try {
      final model = _buildCloudModel(
        generationConfig: GenerationConfig(
          responseMimeType: 'application/json',
          responseSchema: Schema.object(
            properties: {
              'title': Schema.string(),
              'summary': Schema.string(),
              'tags': Schema.array(items: Schema.string()),
              'category': Schema.string(),
              'related_topics': Schema.array(items: Schema.string()),
              'needs_verification': Schema.boolean(),
            },
          ),
        ),
      );
      final response = await model.generateContent([
        Content.multi([
          TextPart(prompt),
          InlineDataPart(mimeType, audioBytes),
        ]),
      ]);
      final analysis = _parseNoteAnalysis(response.text ?? '{}');
      sw.stop();
      onJobLogged(AIJobLog(
        id: jobId,
        projectId: projectId,
        task: 'Categorise field audio',
        inferenceSource: InferenceSource.cloud,
        modelUsed: modelName,
        status: 'completed',
        latencyMs: sw.elapsedMilliseconds,
        createdAt: DateTime.now(),
      ));
      return AITaskResult(
        data: analysis,
        inferenceSource: InferenceSource.cloud,
        modelUsed: modelName,
        latencyMs: sw.elapsedMilliseconds,
      );
    } catch (e) {
      sw.stop();
      onJobLogged(AIJobLog(
        id: jobId,
        projectId: projectId,
        task: 'Categorise field audio',
        inferenceSource: InferenceSource.none,
        status: 'failed',
        latencyMs: sw.elapsedMilliseconds,
        error: e.toString(),
        createdAt: DateTime.now(),
      ));
      rethrow;
    }
  }

  /// CLOUD (Firebase AI Logic):
  /// Generate an archival documentary scene sketch onto the canvas.
  Future<AITaskResult<Uint8List>> generateSceneSketch({
    required String projectId,
    required String prompt,
  }) async {
    final sw = Stopwatch()..start();
    final jobId = 'job-${_uuid.v4().substring(0, 8)}';
    const imageModel = 'gemini-2.5-flash-image-preview';

    try {
      final model = _buildCloudModel(
        modelOverride: imageModel,
        generationConfig: GenerationConfig(
          responseModalities: [ResponseModalities.text, ResponseModalities.image],
        ),
      );

      final response = await model.generateContent([
        Content.text(
          'Create a minimalist retro documentary field-notebook ink sketch in warm parchment (#F3E4C9), archival navy (#0A2947), and sepia brown (#8B5E3C) illustrating: $prompt',
        ),
      ]);

      final imagePart = response.inlineDataParts.isNotEmpty
          ? response.inlineDataParts.first
          : null;
      if (imagePart == null) {
        throw StateError('No image returned by Firebase AI Logic.');
      }

      sw.stop();
      onJobLogged(AIJobLog(
        id: jobId,
        projectId: projectId,
        task: 'Generate field sketch (Cloud)',
        inferenceSource: InferenceSource.cloud,
        modelUsed: imageModel,
        status: 'completed',
        latencyMs: sw.elapsedMilliseconds,
        createdAt: DateTime.now(),
      ));

      return AITaskResult(
        data: imagePart.bytes,
        inferenceSource: InferenceSource.cloud,
        modelUsed: imageModel,
        latencyMs: sw.elapsedMilliseconds,
      );
    } catch (e) {
      sw.stop();
      onJobLogged(AIJobLog(
        id: jobId,
        projectId: projectId,
        task: 'Generate field sketch',
        inferenceSource: InferenceSource.none,
        status: 'failed',
        latencyMs: sw.elapsedMilliseconds,
        error: e.toString(),
        createdAt: DateTime.now(),
      ));
      rethrow;
    }
  }

  Future<AITaskResult<List<EvidenceConnection>>> suggestConnections({
    required String projectId,
    required String ownerId,
    required List<FieldEntry> entries,
    required List<EvidenceConnection> existing,
  }) async {
    final sw = Stopwatch()..start();
    final jobId = 'job-${_uuid.v4().substring(0, 8)}';
    final modelName = '${FirebaseService.instance.cloudModelName} (Cloud)';

    try {
      final model = _buildCloudModel(
        generationConfig: GenerationConfig(
          responseMimeType: 'application/json',
          responseSchema: Schema.object(
            properties: {
              'connections': Schema.array(
                items: Schema.object(
                  properties: {
                    'sourceEntryId': Schema.string(),
                    'targetEntryId': Schema.string(),
                    'relationship': Schema.string(),
                    'rationale': Schema.string(),
                  },
                ),
              ),
            },
          ),
        ),
      );

      final compactEntries = entries
          .map((e) => {
                'id': e.id,
                'type': e.type.name,
                'title': e.title,
                'content': e.content,
                'tags': e.tags,
                'evidenceStatus': e.evidenceStatus.name,
              })
          .toList();

      final existingText = existing
          .map((c) => '${c.sourceEntryId}<->${c.targetEntryId}')
          .join(', ');

      final prompt = '''
You are Memento's investigative link-analysis assistant.
Find up to 4 non-duplicate relationships between these board cards.
Allowed relationship values: same_location, same_event, same_person, same_topic, supports, contradicts.
Existing links to avoid repeating: ${existingText.isEmpty ? 'none' : existingText}.

Cards:
${jsonEncode(compactEntries)}
''';

      final response = await model.generateContent([Content.text(prompt)]);
      final decoded = jsonDecode(_extractJson(response.text ?? '{}'))
          as Map<String, dynamic>;
      final rawList = (decoded['connections'] as List?) ?? [];
      final validIds = entries.map((e) => e.id).toSet();
      final now = DateTime.now();

      final suggestions = <EvidenceConnection>[];
      for (final item in rawList) {
        final m = Map<String, dynamic>.from(item as Map);
        final src = m['sourceEntryId'] as String? ?? '';
        final tgt = m['targetEntryId'] as String? ?? '';
        if (validIds.contains(src) && validIds.contains(tgt) && src != tgt) {
          suggestions.add(EvidenceConnection(
            id: 'conn-${_uuid.v4().substring(0, 8)}',
            projectId: projectId,
            ownerId: ownerId,
            sourceEntryId: src,
            targetEntryId: tgt,
            relationship: EvidenceConnection.relationshipFromWire(
              m['relationship'] as String?,
            ),
            rationale: m['rationale'] as String? ?? 'Suggested by Gemini.',
            status: 'suggested',
            createdBy: 'ai',
            inferenceSource: InferenceSource.cloud,
            createdAt: now,
          ));
        }
      }

      sw.stop();
      onJobLogged(AIJobLog(
        id: jobId,
        projectId: projectId,
        task: 'Auto-Connect Board Pins',
        inferenceSource: InferenceSource.cloud,
        modelUsed: modelName,
        status: 'completed',
        latencyMs: sw.elapsedMilliseconds,
        createdAt: DateTime.now(),
      ));

      return AITaskResult(
        data: suggestions,
        inferenceSource: InferenceSource.cloud,
        modelUsed: modelName,
        latencyMs: sw.elapsedMilliseconds,
      );
    } catch (e) {
      sw.stop();
      onJobLogged(AIJobLog(
        id: jobId,
        projectId: projectId,
        task: 'Auto-Connect Board Pins',
        inferenceSource: InferenceSource.none,
        status: 'failed',
        latencyMs: sw.elapsedMilliseconds,
        error: e.toString(),
        createdAt: DateTime.now(),
      ));
      rethrow;
    }
  }

  Future<AITaskResult<({String answer, List<String> citedIds})>>
      askResearchAssistant({
    required Project project,
    required String question,
    required List<FieldEntry> entries,
    required List<EvidenceConnection> connections,
    required List<ResearchMessage> history,
  }) async {
    final sw = Stopwatch()..start();
    final jobId = 'job-${_uuid.v4().substring(0, 8)}';
    final modelName = '${FirebaseService.instance.cloudModelName} (Cloud)';

    try {
      final model = _buildCloudModel();
      final evidenceContext = entries
          .map((e) =>
              '[${e.id}] (#${e.orderIndex + 1} ${e.type.name} | ${e.evidenceStatus.name})\nTitle: ${e.title}\nContent: ${e.content}\nTags: ${e.tags.join(", ")}')
          .join('\n\n');

      final connContext = connections
          .map((c) =>
              '- ${c.sourceEntryId} --[${c.relationship.name} (${c.status})]--> ${c.targetEntryId}: ${c.rationale}')
          .join('\n');

      final chat = model.startChat(
        history: [
          Content.text('''
You are Memento's inline board research assistant for "${project.title}".
Cite card IDs in brackets like [entry-123]. Separate Recorded Evidence, Verified Facts, and Unverified Leads. Never invent facts.

BOARD CARDS:
$evidenceContext

PINNED CONNECTIONS:
${connContext.isEmpty ? 'None yet.' : connContext}
'''),
          Content.model([
            TextPart(
              'Understood. I will answer strictly from your pinned board cards and cite card IDs.',
            ),
          ]),
          for (final msg in history.take(6))
            msg.isUser
                ? Content.text(msg.content)
                : Content.model([TextPart(msg.content)]),
        ],
      );

      final response = await chat.sendMessage(Content.text(question));
      final answer = response.text ?? 'No response generated.';
      final cited =
          entries.where((e) => answer.contains(e.id)).map((e) => e.id).toList();

      sw.stop();
      onJobLogged(AIJobLog(
        id: jobId,
        projectId: project.id,
        task: 'Ask Board (Inline AI)',
        inferenceSource: InferenceSource.cloud,
        modelUsed: modelName,
        status: 'completed',
        latencyMs: sw.elapsedMilliseconds,
        createdAt: DateTime.now(),
      ));

      return AITaskResult(
        data: (answer: answer, citedIds: cited),
        inferenceSource: InferenceSource.cloud,
        modelUsed: modelName,
        latencyMs: sw.elapsedMilliseconds,
      );
    } catch (e) {
      sw.stop();
      onJobLogged(AIJobLog(
        id: jobId,
        projectId: project.id,
        task: 'Ask Board (Inline AI)',
        inferenceSource: InferenceSource.none,
        status: 'failed',
        latencyMs: sw.elapsedMilliseconds,
        error: e.toString(),
        createdAt: DateTime.now(),
      ));
      rethrow;
    }
  }

  Future<AITaskResult<StoryDocument>> generateStoryOutline({
    required Project project,
    required String ownerId,
    required List<FieldEntry> entries,
    required List<EvidenceConnection> connections,
    required StoryFormat format,
  }) async {
    final sw = Stopwatch()..start();
    final jobId = 'job-${_uuid.v4().substring(0, 8)}';
    final modelName = '${FirebaseService.instance.cloudModelName} (Cloud)';

    try {
      final model = _buildCloudModel(
        generationConfig: GenerationConfig(
          responseMimeType: 'application/json',
          responseSchema: Schema.object(
            properties: {
              'title': Schema.string(),
              'sections': Schema.array(
                items: Schema.object(
                  properties: {
                    'heading': Schema.string(),
                    'content': Schema.string(),
                    'citedEntryIds': Schema.array(items: Schema.string()),
                    'evidenceStatus': Schema.string(),
                  },
                ),
              ),
            },
          ),
        ),
      );

      final prompt = '''
Create a structured ${format.name} for "${project.title}" from these ordered board cards:
${jsonEncode(entries.map((e) => {'id': e.id, 'order': e.orderIndex + 1, 'title': e.title, 'content': e.content, 'status': e.evidenceStatus.name}).toList())}
Connections:
${jsonEncode(connections.map((c) => {'source': c.sourceEntryId, 'target': c.targetEntryId, 'relationship': c.relationship.name, 'rationale': c.rationale}).toList())}
''';

      final response = await model.generateContent([Content.text(prompt)]);
      final decoded = jsonDecode(_extractJson(response.text ?? '{}'))
          as Map<String, dynamic>;
      final rawSections = (decoded['sections'] as List?) ?? [];
      final now = DateTime.now();

      final sections = <StorySection>[];
      for (var i = 0; i < rawSections.length; i++) {
        final m = Map<String, dynamic>.from(rawSections[i] as Map);
        sections.add(StorySection(
          id: 'sec-${i + 1}-${_uuid.v4().substring(0, 5)}',
          heading: m['heading'] as String? ?? 'Section ${i + 1}',
          content: m['content'] as String? ?? '',
          citedEntryIds:
              (m['citedEntryIds'] as List?)?.cast<String>() ?? const [],
          evidenceStatus: switch (m['evidenceStatus'] as String?) {
            'verified' => EvidenceStatus.verified,
            'recorded' => EvidenceStatus.recorded,
            _ => EvidenceStatus.aiInterpretation,
          },
        ));
      }

      final doc = StoryDocument(
        id: 'story-${_uuid.v4().substring(0, 8)}',
        projectId: project.id,
        ownerId: ownerId,
        title: (decoded['title'] as String?) ?? '${project.title} — Dossier',
        format: format,
        sections: sections,
        inferenceSource: InferenceSource.cloud,
        modelUsed: modelName,
        createdAt: now,
        updatedAt: now,
      );

      sw.stop();
      onJobLogged(AIJobLog(
        id: jobId,
        projectId: project.id,
        task: 'Generate Story Dossier',
        inferenceSource: InferenceSource.cloud,
        modelUsed: modelName,
        status: 'completed',
        latencyMs: sw.elapsedMilliseconds,
        createdAt: DateTime.now(),
      ));

      return AITaskResult(
        data: doc,
        inferenceSource: InferenceSource.cloud,
        modelUsed: modelName,
        latencyMs: sw.elapsedMilliseconds,
      );
    } catch (e) {
      sw.stop();
      onJobLogged(AIJobLog(
        id: jobId,
        projectId: project.id,
        task: 'Generate Story Dossier',
        inferenceSource: InferenceSource.none,
        status: 'failed',
        latencyMs: sw.elapsedMilliseconds,
        error: e.toString(),
        createdAt: DateTime.now(),
      ));
      rethrow;
    }
  }
}
