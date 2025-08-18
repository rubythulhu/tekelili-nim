## PostgreSQL Brain Implementation - Unified Architecture
##
## Unified content storage with search support

import std/[asyncdispatch, options, times, strutils, json, sequtils, os]
import static  # Static linking configuration
import pkg/db_connector/db_postgres
import ../brain

# Helper function to parse PostgreSQL timestamps that may include microseconds
proc parseTimestamp(s: string): DateTime =
  let cleaned = s.split('.')[0]  # Remove microseconds
  times.parse(cleaned, "yyyy-MM-dd HH:mm:ss")

type
  PgBrain* = ref object of Brain
    db*: DbConn

# Constructor with hardcoded localhost connection
proc newPgBrain*(): PgBrain =
  result = PgBrain()

# Core operations
method init*(brain: PgBrain): Future[void] {.async.} =
  ## Initialize database connection and create schema
  try:
    brain.db = open("localhost", "", "", "tekelili-nimdev")
    echo "PostgreSQL brain initialized successfully"
  except DbError as e:
    echo "Failed to connect to database: ", e.msg
    raise

method close*(brain: PgBrain): Future[void] {.async.} =
  ## Close database connection
  if brain.db != nil:
    brain.db.close()

# Content pack management
method upsertContentPack*(brain: PgBrain, pack: ContentPack): Future[void] {.async.} =
  let metadataJson = if pack.metadata != nil: $pack.metadata else: "{}"
  brain.db.exec(sql"""
    INSERT INTO content_packs (pack_id, name, version, description, pack_type, author, metadata)
    VALUES (?, ?, ?, ?, ?, ?, ?::jsonb)
    ON CONFLICT (pack_id) DO UPDATE SET
      name = EXCLUDED.name,
      version = EXCLUDED.version,
      description = EXCLUDED.description,
      pack_type = EXCLUDED.pack_type,
      author = EXCLUDED.author,
      metadata = EXCLUDED.metadata,
      updated_at = NOW()
  """, 
  $pack.packId, 
  pack.name, 
  pack.version,
  pack.description,
  pack.packType,
  pack.author,
  metadataJson)

method getContentPack*(brain: PgBrain, packId: PackId): Future[Option[ContentPack]] {.async.} =
  let rows = brain.db.getAllRows(sql"""
    SELECT pack_id, name, version, description, pack_type, author, metadata, created_at, updated_at
    FROM content_packs WHERE pack_id = ?
  """, $packId)
  
  if rows.len == 0:
    return none(ContentPack)
  
  let row = rows[0]
  let metadata = if row[6] != "": parseJson(row[6]) else: newJObject()
  result = some(ContentPack(
    packId: packId($row[0]),
    name: row[1],
    version: row[2], 
    description: row[3],
    packType: row[4],
    author: row[5],
    metadata: metadata,
    created: parseTimestamp(row[7]),
    updated: parseTimestamp(row[8])
  ))

method listContentPacks*(brain: PgBrain): Future[seq[ContentPack]] {.async.} =
  let rows = brain.db.getAllRows(sql"""
    SELECT pack_id, name, version, description, pack_type, author, metadata, created_at, updated_at
    FROM content_packs ORDER BY name
  """)
  
  result = @[]
  for row in rows:
    let metadata = if row[6] != "": parseJson(row[6]) else: newJObject()
    result.add(ContentPack(
      packId: packId($row[0]),
      name: row[1],
      version: row[2],
      description: row[3], 
      packType: row[4],
      author: row[5],
      metadata: metadata,
      created: parseTimestamp(row[7]),
      updated: parseTimestamp(row[8])
    ))

# Unified content management
method upsertContent*(brain: PgBrain, content: Content): Future[void] {.async.} =
  let metadataJson = if content.metadata != nil: $content.metadata else: "{}"
  let contentJsonStr = if content.contentJson != nil: $content.contentJson else: "null"
  
  brain.db.exec(sql"""
    INSERT INTO content (content_id, pack_id, content_type, item_id, title, 
                        content_text, content_json, metadata, status)
    VALUES (?, ?, ?, ?, ?, ?, ?::jsonb, ?::jsonb, ?)
    ON CONFLICT (content_id) DO UPDATE SET
      pack_id = EXCLUDED.pack_id,
      content_type = EXCLUDED.content_type,
      item_id = EXCLUDED.item_id,
      title = EXCLUDED.title,
      content_text = EXCLUDED.content_text,
      content_json = EXCLUDED.content_json,
      metadata = EXCLUDED.metadata,
      status = EXCLUDED.status,
      updated_at = NOW()
  """, 
  $content.contentId,
  $content.packId,
  content.contentType,
  content.itemId,
  content.title,
  content.contentText,
  contentJsonStr,
  metadataJson,
  content.status)

method getContent*(brain: PgBrain, contentId: ContentId): Future[Option[Content]] {.async.} =
  let rows = brain.db.getAllRows(sql"""
    SELECT content_id, pack_id, content_type, item_id, title, content_text, 
           content_json, metadata, status, created_at, updated_at
    FROM content WHERE content_id = ?
  """, $contentId)
  
  if rows.len == 0:
    return none(Content)
  
  let row = rows[0]
  let contentJson = if row[6] != "": parseJson(row[6]) else: nil
  let metadata = if row[7] != "": parseJson(row[7]) else: newJObject()
  
  result = some(Content(
    contentId: contentId($row[0]),
    packId: packId($row[1]), 
    contentType: row[2],
    itemId: row[3],
    title: row[4],
    contentText: row[5],
    contentJson: contentJson,
    metadata: metadata,
    status: row[8],
    createdAt: parseTimestamp(row[9]),
    updatedAt: parseTimestamp(row[10])
  ))

method searchContent*(brain: PgBrain, query: string, contentTypes: seq[string] = @[], limit: int = 20): Future[seq[Content]] {.async.} =
  var sql_query = """
    SELECT content_id, pack_id, content_type, item_id, title, content_text, 
           content_json, metadata, status, created_at, updated_at,
           ts_rank(search_vector, plainto_tsquery('english', ?)) as rank
    FROM content 
    WHERE search_vector @@ plainto_tsquery('english', ?)
  """
  
  var params = @[query, query]
  
  if contentTypes.len > 0:
    sql_query.add(" AND content_type = ANY(?)")
    params.add("{" & contentTypes.join(",") & "}")
  
  sql_query.add(" ORDER BY rank DESC, updated_at DESC LIMIT ?")
  params.add($limit)
  
  let rows = brain.db.getAllRows(sql(sql_query), params)
  result = @[]
  
  for row in rows:
    let contentJson = if row[6] != "": parseJson(row[6]) else: nil
    let metadata = if row[7] != "": parseJson(row[7]) else: newJObject()
    
    result.add(Content(
      contentId: contentId($row[0]),
      packId: packId($row[1]),
      contentType: row[2], 
      itemId: row[3],
      title: row[4],
      contentText: row[5],
      contentJson: contentJson,
      metadata: metadata,
      status: row[8],
      createdAt: parseTimestamp(row[9]),
      updatedAt: parseTimestamp(row[10])
    ))

# Backwards compatibility - type-specific methods using views
method upsertAgent*(brain: PgBrain, agent: Agent): Future[void] {.async.} =
  # Convert Agent to unified Content and upsert
  let metadata = newJObject()
  if agent.shortName.isSome:
    metadata["short_name"] = %agent.shortName.get()
  
  let content = Content(
    contentId: agent.contentId,
    packId: agent.packId,
    contentType: "agent",
    itemId: $agent.agentId,
    title: agent.name,
    contentText: agent.content,
    contentJson: nil,
    metadata: metadata,
    status: agent.status
  )
  
  await brain.upsertContent(content)

method getAgent*(brain: PgBrain, contentId: ContentId): Future[Option[Agent]] {.async.} =
  let contentResult = await brain.getContent(contentId)
  if contentResult.isNone or contentResult.get().contentType != "agent":
    return none(Agent)
  
  result = some(contentResult.get().toAgent())

method getAgentByAgentId*(brain: PgBrain, agentId: AgentId): Future[Option[Agent]] {.async.} =
  let rows = brain.db.getAllRows(sql"""
    SELECT content_id, pack_id, content_type, item_id, title, content_text, 
           content_json, metadata, status, created_at, updated_at
    FROM content WHERE content_type = 'agent' AND item_id = ?
  """, $agentId)
  
  if rows.len == 0:
    return none(Agent)
  
  let row = rows[0]
  let metadata = if row[7] != "": parseJson(row[7]) else: newJObject()
  
  let content = Content(
    contentId: contentId($row[0]),
    packId: packId($row[1]),
    contentType: row[2],
    itemId: row[3], 
    title: row[4],
    contentText: row[5],
    contentJson: nil,
    metadata: metadata,
    status: row[8],
    createdAt: parseTimestamp(row[9]),
    updatedAt: parseTimestamp(row[10])
  )
  
  result = some(content.toAgent())

method listAgents*(brain: PgBrain, packId: Option[PackId] = none(PackId)): Future[seq[Agent]] {.async.} =
  var sql_query = """
    SELECT content_id, pack_id, content_type, item_id, title, content_text, 
           content_json, metadata, status, created_at, updated_at
    FROM content WHERE content_type = 'agent'
  """
  
  var params: seq[string] = @[]
  if packId.isSome:
    sql_query.add(" AND pack_id = ?")
    params.add($packId.get())
  
  sql_query.add(" ORDER BY title")
  
  let rows = brain.db.getAllRows(sql(sql_query), params)
  result = @[]
  
  for row in rows:
    let metadata = if row[7] != "": parseJson(row[7]) else: newJObject()
    
    let content = Content(
      contentId: contentId($row[0]),
      packId: packId($row[1]),
      contentType: row[2],
      itemId: row[3],
      title: row[4], 
      contentText: row[5],
      contentJson: nil,
      metadata: metadata,
      status: row[8],
      createdAt: parseTimestamp(row[9]),
      updatedAt: parseTimestamp(row[10])
    )
    
    result.add(content.toAgent())

# Similar implementation patterns for other type-specific methods
method upsertScenario*(brain: PgBrain, scenario: Scenario): Future[void] {.async.} =
  let metadata = newJObject()
  metadata["character_count"] = %scenario.characterCount
  
  let content = Content(
    contentId: scenario.contentId,
    packId: scenario.packId,
    contentType: "scenario", 
    itemId: $scenario.scenarioId,
    title: scenario.name,
    contentText: scenario.content,
    contentJson: nil,
    metadata: metadata,
    status: scenario.status
  )
  
  await brain.upsertContent(content)

method upsertExpertise*(brain: PgBrain, expertise: Expertise): Future[void] {.async.} =
  let metadata = newJObject()
  metadata["skill_level"] = %expertise.skillLevel
  metadata["expertise_type"] = %expertise.expertiseType
  
  let content = Content(
    contentId: expertise.contentId,
    packId: expertise.packId,
    contentType: "expertise",
    itemId: $expertise.expertiseId, 
    title: expertise.name,
    contentText: expertise.content,
    contentJson: nil,
    metadata: metadata,
    status: expertise.status
  )
  
  await brain.upsertContent(content)

method upsertTheme*(brain: PgBrain, theme: Theme): Future[void] {.async.} =
  let contentJson = newJObject()
  contentJson["description"] = %theme.description
  contentJson["colors"] = theme.colors
  contentJson["fonts"] = theme.fonts
  contentJson["features"] = theme.features
  
  let content = Content(
    contentId: theme.contentId,
    packId: theme.packId,
    contentType: "theme",
    itemId: $theme.themeId,
    title: theme.name,
    contentText: "",
    contentJson: contentJson, 
    metadata: newJObject(),
    status: theme.status
  )
  
  await brain.upsertContent(content)

method upsertVocab*(brain: PgBrain, vocab: Vocab): Future[void] {.async.} =
  let contentJson = newJObject()
  contentJson["description"] = %vocab.description
  contentJson["substitutions"] = vocab.substitutions
  contentJson["agent_status"] = vocab.agentStatus
  
  let content = Content(
    contentId: vocab.contentId,
    packId: vocab.packId,
    contentType: "vocab",
    itemId: $vocab.vocabId,
    title: vocab.name,
    contentText: "",
    contentJson: contentJson,
    metadata: newJObject(), 
    status: vocab.status
  )
  
  await brain.upsertContent(content)

# Agent development management
method upsertDevelopment*(brain: PgBrain, development: Development): Future[void] {.async.} =
  let metadataJson = if development.metadata != nil: $development.metadata else: "{}"
  let contentJsonStr = if development.contentJson != nil: $development.contentJson else: "null"
  let authorHumanStr = if development.authorHuman.isSome: development.authorHuman.get() else: ""
  let authorAgentStr = if development.authorAgent.isSome: $development.authorAgent.get() else: ""
  
  brain.db.exec(sql"""
    INSERT INTO developments (development_id, agent_id, development_type, author_human, author_agent,
                            title, description, content_markdown, content_json, metadata)
    VALUES (?, ?, ?, NULLIF(?, ''), NULLIF(?, ''), ?, ?, ?, ?::jsonb, ?::jsonb)
    ON CONFLICT (development_id) DO UPDATE SET
      agent_id = EXCLUDED.agent_id,
      development_type = EXCLUDED.development_type,
      author_human = EXCLUDED.author_human,
      author_agent = EXCLUDED.author_agent,
      title = EXCLUDED.title,
      description = EXCLUDED.description,
      content_markdown = EXCLUDED.content_markdown,
      content_json = EXCLUDED.content_json,
      metadata = EXCLUDED.metadata,
      updated_at = NOW()
  """, 
  $development.developmentId,
  $development.agentId,
  $development.developmentType,
  authorHumanStr,
  authorAgentStr,
  development.title,
  development.description,
  development.contentMarkdown,
  contentJsonStr,
  metadataJson)

method getDevelopment*(brain: PgBrain, developmentId: DevelopmentId): Future[Option[Development]] {.async.} =
  let rows = brain.db.getAllRows(sql"""
    SELECT development_id, agent_id, development_type, author_human, author_agent,
           title, description, content_markdown, content_json, metadata, created_at, updated_at
    FROM developments WHERE development_id = ?
  """, $developmentId)
  
  if rows.len == 0:
    return none(Development)
  
  let row = rows[0]
  let contentJson = if row[8] != "" and row[8] != "null": parseJson(row[8]) else: nil
  let metadata = if row[9] != "": parseJson(row[9]) else: newJObject()
  
  result = some(Development(
    developmentId: developmentId($row[0]),
    agentId: agentId($row[1]),
    developmentType: parseEnum[DevelopmentType](row[2]),
    authorHuman: if row[3] != "": some(row[3]) else: none(string),
    authorAgent: if row[4] != "": some(agentId(row[4])) else: none(AgentId),
    title: row[5],
    description: row[6],
    contentMarkdown: row[7],
    contentJson: contentJson,
    metadata: metadata,
    searchVector: "", # Not returned from query
    createdAt: parseTimestamp(row[10]),
    updatedAt: parseTimestamp(row[11])
  ))

method searchDevelopments*(brain: PgBrain, query: string, agentId: Option[AgentId] = none(AgentId), developmentTypes: seq[DevelopmentType] = @[], limit: int = 20): Future[seq[Development]] {.async.} =
  var sql_query = """
    SELECT development_id, agent_id, development_type, author_human, author_agent,
           title, description, content_markdown, content_json, metadata, created_at, updated_at,
           ts_rank(search_vector, plainto_tsquery('english', ?)) as rank
    FROM developments 
    WHERE search_vector @@ plainto_tsquery('english', ?)
  """
  
  var params = @[query, query]
  
  if agentId.isSome:
    sql_query.add(" AND agent_id = ?")
    params.add($agentId.get())
  
  if developmentTypes.len > 0:
    let typeStrs = developmentTypes.mapIt($it)
    sql_query.add(" AND development_type = ANY(?)")
    params.add("{" & typeStrs.join(",") & "}")
  
  sql_query.add(" ORDER BY rank DESC, created_at DESC LIMIT ?")
  params.add($limit)
  
  let rows = brain.db.getAllRows(sql(sql_query), params)
  result = @[]
  
  for row in rows:
    let contentJson = if row[8] != "" and row[8] != "null": parseJson(row[8]) else: nil
    let metadata = if row[9] != "": parseJson(row[9]) else: newJObject()
    
    result.add(Development(
      developmentId: developmentId($row[0]),
      agentId: agentId($row[1]),
      developmentType: parseEnum[DevelopmentType](row[2]),
      authorHuman: if row[3] != "": some(row[3]) else: none(string),
      authorAgent: if row[4] != "": some(agentId(row[4])) else: none(AgentId),
      title: row[5],
      description: row[6],
      contentMarkdown: row[7],
      contentJson: contentJson,
      metadata: metadata,
      searchVector: "",
      createdAt: parseTimestamp(row[10]),
      updatedAt: parseTimestamp(row[11])
    ))

# Continuation Token methods
method createContinuationToken*(brain: PgBrain, token: ContinuationToken): Future[void] {.async, gcsafe.} =
  brain.db.exec(sql"""
    INSERT INTO continuation_tokens 
    (token, content_id, content_type, param_prompts, human_id, metadata, expires_at)
    VALUES ($1, $2, $3, $4, $5, $6, $7)
  """, token.token, token.contentId, token.contentType, $token.paramPrompts,
       token.humanId.get(""), $token.metadata, token.expiresAt)

method getContinuationToken*(brain: PgBrain, tokenStr: string): Future[Option[ContinuationToken]] {.async, gcsafe.} =
  try:
    let rows = brain.db.getAllRows(sql"""
      SELECT token, content_id, content_type, param_prompts, human_id, metadata, created_at, expires_at
      FROM continuation_tokens WHERE token = $1
    """, tokenStr)
    
    if rows.len == 0:
      return none(ContinuationToken)
    
    let row = rows[0]
    let token = ContinuationToken(
      token: row[0],
      contentId: row[1],
      contentType: row[2],
      paramPrompts: parseJson(row[3]),
      humanId: if row[4] != "": some(row[4]) else: none(string),
      metadata: parseJson(row[5]),
      createdAt: parseTimestamp(row[6]),
      expiresAt: parseTimestamp(row[7])
    )
    
    return some(token)
  except DbError:
    return none(ContinuationToken)

method deleteContinuationToken*(brain: PgBrain, tokenStr: string): Future[void] {.async, gcsafe.} =
  brain.db.exec(sql"DELETE FROM continuation_tokens WHERE token = $1", tokenStr)

method cleanupExpiredTokens*(brain: PgBrain): Future[int] {.async, gcsafe.} =
  let deletedCount = brain.db.execAffectedRows(sql"""
    DELETE FROM continuation_tokens WHERE expires_at < NOW()
  """)
  return deletedCount

# Factory function
proc createBrain*(): Future[Brain] {.async.} =
  let brain = newPgBrain()
  await brain.init()
  return brain