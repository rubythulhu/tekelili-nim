## Tekelili Brain - Unified Content Storage
##
## Unified architecture for content packs and future knowledge system
## Content packs: agents, scenarios, expertises, themes, vocabs
## Future: dynamic knowledge with permissions

import std/[asyncdispatch, options, times, json, strutils]

type
  # Core identifiers
  PackId* = distinct string
  ContentId* = distinct string  # pack_id:type:item_id format
  AgentId* = distinct string
  ScenarioId* = distinct string
  ExpertiseId* = distinct string
  ThemeId* = distinct string
  VocabId* = distinct string
  DevelopmentId* = distinct string
  KnowledgePackId* = distinct string
  KnowledgeId* = distinct string
  ShiftId* = distinct string
  HumanId* = distinct string

  # Content pack metadata
  ContentPack* = object
    packId*: PackId
    name*: string
    version*: string
    description*: string
    packType*: string      # "agents", "scenarios", "expertises", "themes", "vocabs"
    author*: string
    created*: DateTime
    updated*: DateTime
    metadata*: JsonNode    # flexible pack-level data

  # Unified content storage
  Content* = object
    contentId*: ContentId     # Primary key: pack_id:type:item_id
    packId*: PackId          # Foreign key to content_packs
    contentType*: string     # "agent", "scenario", "expertise", "theme", "vocab"
    itemId*: string          # item id within pack
    title*: string           # display name
    contentText*: string     # markdown content (for agents, scenarios, expertises)
    contentJson*: JsonNode   # structured data (for themes, vocabs)
    metadata*: JsonNode      # flexible item-level metadata
    status*: string          # "employed", "available" for agents; "active", "inactive" for others
    searchVector*: string    # PostgreSQL tsvector for full-text search
    createdAt*: DateTime
    updatedAt*: DateTime

  # Convenience views for type-specific access
  Agent* = object
    contentId*: ContentId
    agentId*: AgentId
    packId*: PackId
    name*: string
    shortName*: Option[string]
    content*: string
    status*: string  # "employed", "available", "retired"

  Scenario* = object
    contentId*: ContentId
    scenarioId*: ScenarioId
    packId*: PackId
    name*: string
    characterCount*: string
    content*: string
    status*: string  # "active", "inactive"

  Expertise* = object
    contentId*: ContentId
    expertiseId*: ExpertiseId
    packId*: PackId
    name*: string
    skillLevel*: string
    expertiseType*: string
    content*: string
    status*: string  # "active", "inactive"

  Theme* = object
    contentId*: ContentId
    themeId*: ThemeId
    packId*: PackId
    name*: string
    description*: string
    colors*: JsonNode
    fonts*: JsonNode
    features*: JsonNode
    status*: string  # "active", "inactive"

  Vocab* = object
    contentId*: ContentId
    vocabId*: VocabId
    packId*: PackId
    name*: string
    description*: string
    substitutions*: JsonNode
    agentStatus*: JsonNode
    status*: string  # "active", "inactive"

  # Agent Development System
  DevelopmentType* = enum
    dtTrait = "trait"
    dtGrowth = "growth" 
    dtAccomplishment = "accomplishment"
    dtAccolade = "accolade"
    dtAward = "award"
    dtMilestone = "milestone"
    dtSkill = "skill"
    dtReflection = "reflection"

  Development* = object
    developmentId*: DevelopmentId
    agentId*: AgentId              # agent this development is about
    developmentType*: DevelopmentType
    authorHuman*: Option[string]   # human who wrote/granted this
    authorAgent*: Option[AgentId]  # agent who wrote this
    title*: string
    description*: string
    contentMarkdown*: string       # markdown content
    contentJson*: JsonNode         # structured data
    metadata*: JsonNode            # flexible development-specific data
    shiftId*: Option[ShiftId]      # which shift created this development
    searchVector*: string          # PostgreSQL tsvector for search
    createdAt*: DateTime
    updatedAt*: DateTime

  # Universal Knowledge System
  PrivacyLevel* = enum
    plPublic = "public"
    plPrivate = "private" 
    plCustom = "custom"

  KnowledgeStatus* = enum
    ksActive = "active"
    ksArchived = "archived"
    ksOutdated = "outdated"
    ksDeleted = "deleted"

  # Continuation Token System
  ContinuationToken* = object
    token*: string               # Primary key - 16 char random string
    contentId*: string          # pack:item format
    contentType*: string        # "agent" or "scenario"
    paramPrompts*: JsonNode     # parameter prompts for AI to fill
    createdAt*: DateTime
    expiresAt*: DateTime
    humanId*: Option[string]    # human who initiated the sign-in
    metadata*: JsonNode         # flexible continuation data

  KnowledgePack* = object
    packId*: KnowledgePackId
    name*: string
    description*: string
    packType*: string             # "project", "feed", "personal", "company"
    privacy*: PrivacyLevel
    permissions*: JsonNode        # custom permissions for privacy = custom
    metadata*: JsonNode           # flexible pack-level metadata
    createdBy*: AgentId          # agent that created this pack
    createdAt*: DateTime
    updatedAt*: DateTime

  Knowledge* = object
    knowledgeId*: KnowledgeId
    packId*: KnowledgePackId
    knowledgeType*: string        # "note", "handoff", "post", "doc", etc.
    itemId*: Option[string]       # optional specific id within pack
    title*: string
    contentMarkdown*: string      # markdown/text content
    contentJson*: JsonNode        # structured data
    metadata*: JsonNode           # flexible item-level metadata
    
    # Generic indexed fields for performance
    indexedField1*: Option[string]    # project_id, agent_id, etc.
    indexedField2*: Option[string]    # status, priority, etc.
    indexedField3*: Option[string]    # assigned_to, parent_id, etc. (UUID as string)
    indexedField4*: Option[DateTime]  # due_date, published_at, etc.
    
    # Permissions and privacy
    privacy*: PrivacyLevel
    permissions*: JsonNode        # custom permissions for privacy = custom
    
    # Status and lifecycle
    status*: KnowledgeStatus
    
    # Shift tracking
    shiftId*: Option[ShiftId]     # which shift created this knowledge
    
    # Search and audit
    searchVector*: string         # PostgreSQL tsvector
    createdBy*: AgentId          # agent that created this
    createdAt*: DateTime
    updatedAt*: DateTime

  # Agent Work Shifts System
  ShiftStatus* = enum
    ssActive = "active"
    ssCompleted = "completed"
    ssAbandoned = "abandoned"

  Shift* = object
    shiftId*: ShiftId
    agentId*: AgentId
    shiftLogId*: Option[KnowledgeId]    # knowledge entry that IS the shift log
    project*: Option[string]            # optional project context
    status*: ShiftStatus
    notes*: Option[string]              # optional shift notes
    startTime*: DateTime
    endTime*: Option[DateTime]
    createdAt*: DateTime
    updatedAt*: DateTime

  # Human Users
  Human* = object
    uuid*: string                  # UUID primary key
    humanId*: HumanId             # unique human identifier  
    name*: string
    role*: Option[string]
    bio*: Option[string]
    preferences*: JsonNode        # user preferences
    metadata*: JsonNode           # flexible metadata
    createdAt*: DateTime
    updatedAt*: DateTime

  # Main brain interface
  Brain* = ref object of RootObj

# JSON serialization for distinct types  
proc `%`*(id: PackId): JsonNode = %(string(id))
proc `%`*(id: ContentId): JsonNode = %(string(id))
proc `%`*(id: AgentId): JsonNode = %(string(id))
proc `%`*(id: ScenarioId): JsonNode = %(string(id))
proc `%`*(id: ExpertiseId): JsonNode = %(string(id))
proc `%`*(id: ThemeId): JsonNode = %(string(id))
proc `%`*(id: VocabId): JsonNode = %(string(id))
proc `%`*(id: DevelopmentId): JsonNode = %(string(id))
proc `%`*(id: KnowledgePackId): JsonNode = %(string(id))
proc `%`*(id: KnowledgeId): JsonNode = %(string(id))
proc `%`*(id: ShiftId): JsonNode = %(string(id))
proc `%`*(id: HumanId): JsonNode = %(string(id))

# DateTime serialization (to ISO string)
proc `%`*(dt: DateTime): JsonNode = %($dt)

# Core brain operations
method init*(brain: Brain): Future[void] {.async, base.} =
  raise newException(CatchableError, "init not implemented")

method close*(brain: Brain): Future[void] {.async, base.} =
  raise newException(CatchableError, "close not implemented")

# Content pack management
method upsertContentPack*(brain: Brain, pack: ContentPack): Future[void] {.async, base, gcsafe.} =
  raise newException(CatchableError, "upsertContentPack not implemented")

method getContentPack*(brain: Brain, packId: PackId): Future[Option[ContentPack]] {.async, base, gcsafe.} =
  raise newException(CatchableError, "getContentPack not implemented")

method listContentPacks*(brain: Brain): Future[seq[ContentPack]] {.async, base, gcsafe.} =
  raise newException(CatchableError, "listContentPacks not implemented")

# Unified content management
method upsertContent*(brain: Brain, content: Content): Future[void] {.async, base, gcsafe.} =
  raise newException(CatchableError, "upsertContent not implemented")

method getContent*(brain: Brain, contentId: ContentId): Future[Option[Content]] {.async, base, gcsafe.} =
  raise newException(CatchableError, "getContent not implemented")

method searchContent*(brain: Brain, query: string, contentTypes: seq[string] = @[], limit: int = 20): Future[seq[Content]] {.async, base, gcsafe.} =
  raise newException(CatchableError, "searchContent not implemented")

# Agent management
method upsertAgent*(brain: Brain, agent: Agent): Future[void] {.async, base, gcsafe.} =
  raise newException(CatchableError, "upsertAgent not implemented")

method getAgent*(brain: Brain, contentId: ContentId): Future[Option[Agent]] {.async, base, gcsafe.} =
  raise newException(CatchableError, "getAgent not implemented")
  
method getAgentByAgentId*(brain: Brain, agentId: AgentId): Future[Option[Agent]] {.async, base, gcsafe.} =
  raise newException(CatchableError, "getAgentByAgentId not implemented")

method listAgents*(brain: Brain, packId: Option[PackId] = none(PackId)): Future[seq[Agent]] {.async, base, gcsafe.} =
  raise newException(CatchableError, "listAgents not implemented")

# Scenario management
method upsertScenario*(brain: Brain, scenario: Scenario): Future[void] {.async, base.} =
  raise newException(CatchableError, "upsertScenario not implemented")

method getScenario*(brain: Brain, contentId: ContentId): Future[Option[Scenario]] {.async, base.} =
  raise newException(CatchableError, "getScenario not implemented")

method listScenarios*(brain: Brain, packId: Option[PackId] = none(PackId)): Future[seq[Scenario]] {.async, base.} =
  raise newException(CatchableError, "listScenarios not implemented")

# Expertise management
method upsertExpertise*(brain: Brain, expertise: Expertise): Future[void] {.async, base.} =
  raise newException(CatchableError, "upsertExpertise not implemented")

method getExpertise*(brain: Brain, expertiseId: ExpertiseId): Future[Option[Expertise]] {.async, base.} =
  raise newException(CatchableError, "getExpertise not implemented")

method listExpertises*(brain: Brain, packId: Option[PackId] = none(PackId)): Future[seq[Expertise]] {.async, base.} =
  raise newException(CatchableError, "listExpertises not implemented")

# Theme management
method upsertTheme*(brain: Brain, theme: Theme): Future[void] {.async, base.} =
  raise newException(CatchableError, "upsertTheme not implemented")

method getTheme*(brain: Brain, themeId: ThemeId): Future[Option[Theme]] {.async, base.} =
  raise newException(CatchableError, "getTheme not implemented")

method listThemes*(brain: Brain, packId: Option[PackId] = none(PackId)): Future[seq[Theme]] {.async, base.} =
  raise newException(CatchableError, "listThemes not implemented")

# Vocab management
method upsertVocab*(brain: Brain, vocab: Vocab): Future[void] {.async, base.} =
  raise newException(CatchableError, "upsertVocab not implemented")

method getVocab*(brain: Brain, vocabId: VocabId): Future[Option[Vocab]] {.async, base.} =
  raise newException(CatchableError, "getVocab not implemented")

method listVocabs*(brain: Brain, packId: Option[PackId] = none(PackId)): Future[seq[Vocab]] {.async, base.} =
  raise newException(CatchableError, "listVocabs not implemented")

# Agent development management
method upsertDevelopment*(brain: Brain, development: Development): Future[void] {.async, base.} =
  raise newException(CatchableError, "upsertDevelopment not implemented")

method getDevelopment*(brain: Brain, developmentId: DevelopmentId): Future[Option[Development]] {.async, base.} =
  raise newException(CatchableError, "getDevelopment not implemented")

method searchDevelopments*(brain: Brain, query: string, agentId: Option[AgentId] = none(AgentId), developmentTypes: seq[DevelopmentType] = @[], limit: int = 20): Future[seq[Development]] {.async, base.} =
  raise newException(CatchableError, "searchDevelopments not implemented")

# Knowledge pack management
method upsertKnowledgePack*(brain: Brain, pack: KnowledgePack): Future[void] {.async, base.} =
  raise newException(CatchableError, "upsertKnowledgePack not implemented")

method getKnowledgePack*(brain: Brain, packId: KnowledgePackId): Future[Option[KnowledgePack]] {.async, base.} =
  raise newException(CatchableError, "getKnowledgePack not implemented")

method listKnowledgePacks*(brain: Brain, createdBy: Option[AgentId] = none(AgentId), packType: Option[string] = none(string)): Future[seq[KnowledgePack]] {.async, base.} =
  raise newException(CatchableError, "listKnowledgePacks not implemented")

# Knowledge management
method upsertKnowledge*(brain: Brain, knowledge: Knowledge): Future[void] {.async, base.} =
  raise newException(CatchableError, "upsertKnowledge not implemented")

method getKnowledge*(brain: Brain, knowledgeId: KnowledgeId): Future[Option[Knowledge]] {.async, base.} =
  raise newException(CatchableError, "getKnowledge not implemented")

method searchKnowledge*(brain: Brain, query: string, agentId: Option[AgentId] = none(AgentId), knowledgeTypes: seq[string] = @[], status: seq[KnowledgeStatus] = @[], limit: int = 20): Future[seq[Knowledge]] {.async, base.} =
  raise newException(CatchableError, "searchKnowledge not implemented")

method listKnowledgeByPack*(brain: Brain, packId: KnowledgePackId, agentId: Option[AgentId] = none(AgentId)): Future[seq[Knowledge]] {.async, base.} =
  raise newException(CatchableError, "listKnowledgeByPack not implemented")

method archiveOutdatedKnowledge*(brain: Brain, olderThanDays: int = 30): Future[int] {.async, base.} =
  raise newException(CatchableError, "archiveOutdatedKnowledge not implemented")

method pruneDeletedKnowledge*(brain: Brain, olderThanDays: int = 7): Future[int] {.async, base.} =
  raise newException(CatchableError, "pruneDeletedKnowledge not implemented")

# Shift management
method createShift*(brain: Brain, agentId: AgentId, project: Option[string] = none(string), notes: Option[string] = none(string)): Future[Shift] {.async, base.} =
  raise newException(CatchableError, "createShift not implemented")

method getShift*(brain: Brain, shiftId: ShiftId): Future[Option[Shift]] {.async, base.} =
  raise newException(CatchableError, "getShift not implemented")

method getActiveShift*(brain: Brain, agentId: AgentId): Future[Option[Shift]] {.async, base.} =
  raise newException(CatchableError, "getActiveShift not implemented")

method endShift*(brain: Brain, shiftId: ShiftId): Future[void] {.async, base.} =
  raise newException(CatchableError, "endShift not implemented")

method listShifts*(brain: Brain, agentId: Option[AgentId] = none(AgentId), limit: int = 50): Future[seq[Shift]] {.async, base.} =
  raise newException(CatchableError, "listShifts not implemented")

method updateShiftLog*(brain: Brain, shiftId: ShiftId, logContent: string): Future[void] {.async, base.} =
  raise newException(CatchableError, "updateShiftLog not implemented")

# Human management
method upsertHuman*(brain: Brain, human: Human): Future[void] {.async, base.} =
  raise newException(CatchableError, "upsertHuman not implemented")

method getHuman*(brain: Brain, humanId: HumanId): Future[Option[Human]] {.async, base.} =
  raise newException(CatchableError, "getHuman not implemented")

method listHumans*(brain: Brain, limit: int = 50): Future[seq[Human]] {.async, base.} =
  raise newException(CatchableError, "listHumans not implemented")

# Continuation Token methods
method createContinuationToken*(brain: Brain, token: ContinuationToken): Future[void] {.async, base, gcsafe.} =
  raise newException(CatchableError, "createContinuationToken not implemented")

method getContinuationToken*(brain: Brain, token: string): Future[Option[ContinuationToken]] {.async, base, gcsafe.} =
  raise newException(CatchableError, "getContinuationToken not implemented")

method deleteContinuationToken*(brain: Brain, token: string): Future[void] {.async, base, gcsafe.} =
  raise newException(CatchableError, "deleteContinuationToken not implemented")

method cleanupExpiredTokens*(brain: Brain): Future[int] {.async, base, gcsafe.} =
  ## Clean up expired continuation tokens, returns count deleted
  raise newException(CatchableError, "cleanupExpiredTokens not implemented")

# Utility converters for distinct types
proc `$`*(id: ContentId): string = string(id)
proc `$`*(id: PackId): string = string(id)
proc `$`*(id: AgentId): string = string(id)
proc `$`*(id: ScenarioId): string = string(id)
proc `$`*(id: ExpertiseId): string = string(id)
proc `$`*(id: ThemeId): string = string(id)
proc `$`*(id: VocabId): string = string(id)
proc `$`*(id: DevelopmentId): string = string(id)
proc `$`*(id: KnowledgePackId): string = string(id)
proc `$`*(id: KnowledgeId): string = string(id)
proc `$`*(id: ShiftId): string = string(id)
proc `$`*(id: HumanId): string = string(id)

proc contentId*(s: string): ContentId = ContentId(s)
proc packId*(s: string): PackId = PackId(s)
proc agentId*(s: string): AgentId = AgentId(s)
proc scenarioId*(s: string): ScenarioId = ScenarioId(s)
proc expertiseId*(s: string): ExpertiseId = ExpertiseId(s)
proc themeId*(s: string): ThemeId = ThemeId(s)
proc vocabId*(s: string): VocabId = VocabId(s)
proc developmentId*(s: string): DevelopmentId = DevelopmentId(s)
proc knowledgePackId*(s: string): KnowledgePackId = KnowledgePackId(s)
proc knowledgeId*(s: string): KnowledgeId = KnowledgeId(s)
proc shiftId*(s: string): ShiftId = ShiftId(s)
proc humanId*(s: string): HumanId = HumanId(s)

# Helper to construct content_id from pack_id, type, and item_id
proc makeContentId*(packId: PackId, contentType: string, itemId: string): ContentId =
  contentId($packId & ":" & contentType & ":" & itemId)

# Parse content_id into components
proc parseContentId*(cid: ContentId): tuple[packId: string, contentType: string, itemId: string] =
  let parts = string(cid).split(":")
  if parts.len == 3:
    result = (packId: parts[0], contentType: parts[1], itemId: parts[2])
  else:
    raise newException(ValueError, "Invalid content_id format: " & $cid)

# Convert unified Content to type-specific views
proc toAgent*(content: Content): Agent =
  let metadata = if content.metadata != nil: content.metadata else: newJObject()
  result = Agent(
    contentId: content.contentId,
    agentId: agentId(content.itemId),
    packId: content.packId,
    name: content.title,
    shortName: if metadata.hasKey("short_name"): some(metadata["short_name"].getStr()) else: none(string),
    content: content.contentText,
    status: content.status
  )

proc toScenario*(content: Content): Scenario =
  let metadata = if content.metadata != nil: content.metadata else: newJObject()
  result = Scenario(
    contentId: content.contentId,
    scenarioId: scenarioId(content.itemId),
    packId: content.packId,
    name: content.title,
    characterCount: if metadata.hasKey("character_count"): metadata["character_count"].getStr() else: "1",
    content: content.contentText,
    status: content.status
  )

proc toExpertise*(content: Content): Expertise =
  let metadata = if content.metadata != nil: content.metadata else: newJObject()
  result = Expertise(
    contentId: content.contentId,
    expertiseId: expertiseId(content.itemId),
    packId: content.packId,
    name: content.title,
    skillLevel: if metadata.hasKey("skill_level"): metadata["skill_level"].getStr() else: "intermediate",
    expertiseType: if metadata.hasKey("expertise_type"): metadata["expertise_type"].getStr() else: "general",
    content: content.contentText,
    status: content.status
  )

proc toTheme*(content: Content): Theme =
  result = Theme(
    contentId: content.contentId,
    themeId: themeId(content.itemId),
    packId: content.packId,
    name: content.title,
    description: if content.contentJson.hasKey("description"): content.contentJson["description"].getStr() else: "",
    colors: if content.contentJson.hasKey("colors"): content.contentJson["colors"] else: newJObject(),
    fonts: if content.contentJson.hasKey("fonts"): content.contentJson["fonts"] else: newJObject(),
    features: if content.contentJson.hasKey("features"): content.contentJson["features"] else: newJArray(),
    status: content.status
  )

proc toVocab*(content: Content): Vocab =
  result = Vocab(
    contentId: content.contentId,
    vocabId: vocabId(content.itemId),
    packId: content.packId,
    name: content.title,
    description: if content.contentJson.hasKey("description"): content.contentJson["description"].getStr() else: "",
    substitutions: if content.contentJson.hasKey("substitutions"): content.contentJson["substitutions"] else: newJObject(),
    agentStatus: if content.contentJson.hasKey("agent_status"): content.contentJson["agent_status"] else: newJObject(),
    status: content.status
  )