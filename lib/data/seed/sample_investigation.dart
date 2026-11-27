import '../../domain/models/memento_models.dart';

const String sampleProjectId = 'proj-soviet-hospital-demo';

({
  Project project,
  List<FieldEntry> entries,
  List<EvidenceConnection> connections,
}) buildSampleInvestigation(String ownerId) {
  final now = DateTime.now();
  DateTime hoursAgo(int h) => now.subtract(Duration(hours: h));

  final project = Project(
    id: sampleProjectId,
    ownerId: ownerId,
    title: 'The Abandoned Hospitals of the Soviet Era',
    description:
        'Field documentary investigation into the 1968 Regional Sanatorium No. 4 — examining architectural decay, conflicting closure dates, and oral histories from former staff and nearby residents.',
    locationLabel: 'Sector 4, Former Regional Sanatorium',
    createdAt: hoursAgo(72),
    updatedAt: hoursAgo(1),
    isSample: true,
  );

  final entries = <FieldEntry>[
    FieldEntry(
      id: 'entry-hosp-01',
      projectId: sampleProjectId,
      ownerId: ownerId,
      type: EntryType.text,
      title: 'Eastern entrance — structural condition',
      content:
          'Arrived at 08:40. The eastern wing facade has twelve broken second-floor windows and dense birch saplings growing directly out of the concrete steps. Heavy steel doors are chained from the inside; interior access from this side is blocked. Faint stenciled lettering above the portico reads "Корпус Б — 1968".',
      capturedAt: hoursAgo(48),
      createdAt: hoursAgo(48),
      updatedAt: hoursAgo(48),
      location: const GeoLocation(
        latitude: 56.8389,
        longitude: 60.6057,
        label: 'Eastern Portico, Building B',
      ),
      tags: const ['entrance', 'building-condition', 'vegetation', '1968'],
      category: 'observation',
      evidenceStatus: EvidenceStatus.recorded,
      uploadStatus: UploadStatus.synced,
      aiSummary:
          'The eastern wing entrance is heavily overgrown and chained from inside, with twelve broken upper-floor windows and a visible 1968 Building B stencil.',
      aiSuggestedTitle: 'Eastern entrance — structural decay & 1968 marker',
      aiNeedsVerification: false,
      aiStatus: 'completed',
      aiInferenceSource: InferenceSource.onDevice,
      aiModelUsed: 'On-Device Demo Seed',
    ),
    FieldEntry(
      id: 'entry-hosp-02',
      projectId: sampleProjectId,
      ownerId: ownerId,
      type: EntryType.audio,
      title: 'Interview: Former nurse Elena K. (gatehouse)',
      content:
          'Recorded 4-minute conversation near the south perimeter fence. Elena worked in the pulmonary ward from 1984 until closure. She insists the hospital closed abruptly in November 1998 after a municipal heating-plant failure burst the radiators across three floors—contradicting the city archive plaque that lists 2001.',
      capturedAt: hoursAgo(36),
      createdAt: hoursAgo(36),
      updatedAt: hoursAgo(36),
      location: const GeoLocation(
        latitude: 56.8382,
        longitude: 60.6051,
        label: 'South Perimeter Gatehouse',
      ),
      tags: const ['interview', 'oral-history', 'closure-date', '1998', 'heating-failure'],
      category: 'interview',
      evidenceStatus: EvidenceStatus.recorded,
      uploadStatus: UploadStatus.synced,
      aiSummary:
          'Former nurse Elena K. states the hospital closed abruptly in November 1998 due to a heating-plant failure that burst radiators, conflicting with the 2001 municipal record.',
      aiNeedsVerification: true,
      aiStatus: 'completed',
      aiInferenceSource: InferenceSource.cloud,
      aiModelUsed: 'Gemini Cloud (Demo Seed)',
    ),
    FieldEntry(
      id: 'entry-hosp-03',
      projectId: sampleProjectId,
      ownerId: ownerId,
      type: EntryType.text,
      title: 'Municipal Archive Extract — Closure Registry',
      content:
          'Photographed registry entry #412 at the Regional Municipal Archive. Official decommissioning of Sanatorium No. 4 is dated 14 March 2001, citing "consolidation of regional medical facilities and planned heritage redevelopment." No mention of heating infrastructure failure or winter pipe bursts.',
      capturedAt: hoursAgo(24),
      createdAt: hoursAgo(24),
      updatedAt: hoursAgo(24),
      location: const GeoLocation(
        latitude: 56.8412,
        longitude: 60.6124,
        label: 'Regional Municipal Archive',
      ),
      tags: const ['archive', 'closure-date', '2001', 'redevelopment'],
      category: 'historical_record',
      evidenceStatus: EvidenceStatus.verified,
      uploadStatus: UploadStatus.synced,
      aiSummary:
          'Official archive registry #412 dates the decommissioning to 14 March 2001 for facility consolidation, omitting any heating-plant failure.',
      aiNeedsVerification: false,
      aiStatus: 'completed',
      aiInferenceSource: InferenceSource.onDevice,
      aiModelUsed: 'On-Device Demo Seed',
    ),
    FieldEntry(
      id: 'entry-hosp-04',
      projectId: sampleProjectId,
      ownerId: ownerId,
      type: EntryType.voiceNote,
      title: 'Field voice memo — South wing radiator inspection',
      content:
          'Quick voice memo after peering through the ground-floor ward windows on the south wing: cast-iron radiators are visibly split vertically along the seams and there is heavy water staining below every sill. This physical damage strongly aligns with a winter freeze event rather than a planned dry shutdown.',
      capturedAt: hoursAgo(12),
      createdAt: hoursAgo(12),
      updatedAt: hoursAgo(12),
      location: const GeoLocation(
        latitude: 56.8385,
        longitude: 60.6054,
        label: 'South Wing Ground Ward',
      ),
      tags: const ['radiators', 'water-damage', 'physical-evidence', 'south-wing'],
      category: 'observation',
      evidenceStatus: EvidenceStatus.recorded,
      uploadStatus: UploadStatus.synced,
      aiNeedsVerification: false,
      aiStatus: 'idle',
      aiInferenceSource: InferenceSource.none,
    ),
    FieldEntry(
      id: 'entry-hosp-05',
      projectId: sampleProjectId,
      ownerId: ownerId,
      type: EntryType.text,
      title: 'Unverified local rumor — Basement medical records',
      content:
          'A passerby walking his dog claimed crates of 1970s patient X-rays were left sealed in the flooded basement boiler room. Could not enter to confirm; requires official site-access permit and safety equipment before including in the documentary.',
      capturedAt: hoursAgo(4),
      createdAt: hoursAgo(4),
      updatedAt: hoursAgo(4),
      tags: const ['unverified', 'basement', 'rumor', 'x-rays'],
      category: 'lead',
      evidenceStatus: EvidenceStatus.aiInterpretation,
      uploadStatus: UploadStatus.synced,
      aiNeedsVerification: true,
      aiStatus: 'idle',
      aiInferenceSource: InferenceSource.none,
    ),
  ];

  final connections = <EvidenceConnection>[
    EvidenceConnection(
      id: 'conn-hosp-01',
      projectId: sampleProjectId,
      ownerId: ownerId,
      sourceEntryId: 'entry-hosp-02',
      targetEntryId: 'entry-hosp-03',
      relationship: ConnectionType.contradicts,
      rationale:
          'Former nurse Elena K. recalls an abrupt Nov 1998 closure after a heating failure, whereas Archive Registry #412 dates official decommissioning to March 2001.',
      status: 'approved',
      createdBy: 'user',
      createdAt: hoursAgo(20),
    ),
    EvidenceConnection(
      id: 'conn-hosp-02',
      projectId: sampleProjectId,
      ownerId: ownerId,
      sourceEntryId: 'entry-hosp-04',
      targetEntryId: 'entry-hosp-02',
      relationship: ConnectionType.supports,
      rationale:
          'Vertically split cast-iron radiators and water stains in the south wing corroborate Elena K.’s account of a winter heating-plant failure.',
      status: 'approved',
      createdBy: 'ai',
      inferenceSource: InferenceSource.cloud,
      createdAt: hoursAgo(10),
    ),
    EvidenceConnection(
      id: 'conn-hosp-03',
      projectId: sampleProjectId,
      ownerId: ownerId,
      sourceEntryId: 'entry-hosp-01',
      targetEntryId: 'entry-hosp-04',
      relationship: ConnectionType.sameLocation,
      rationale:
          'Both field observations document physical deterioration at Building B / South Wing of Sanatorium No. 4.',
      status: 'suggested',
      createdBy: 'ai',
      inferenceSource: InferenceSource.onDevice,
      createdAt: hoursAgo(6),
    ),
  ];

  return (project: project, entries: entries, connections: connections);
}
