## SQLite Brain Implementation - Default Backend
##
## Embedded SQLite backend requiring no external dependencies

import std/[asyncdispatch, options, times, strutils, json, sequtils, os]
import pkg/db_connector/db_sqlite
import ../brain

type
  SqliteBrain* = ref object of Brain
    db*: DbConn
    dbPath*: string

# Constructor with configurable database path
proc newSqliteBrain*(dbPath: string = "tekelili-brain.db"): SqliteBrain =
  result = SqliteBrain(dbPath: dbPath)

# Core operations
method init*(brain: SqliteBrain): Future[void] {.async.} =
  ## Initialize SQLite database connection and create tables
  brain.db = open(brain.dbPath, "", "", "")
  
  # Enable foreign keys
  brain.db.exec(sql"PRAGMA foreign_keys = ON")
  
  # Load and execute schema from brain.sql
  let schemaPath = currentSourcePath().parentDir() / "brain.sql"
  if not fileExists(schemaPath):
    raise newException(IOError, "Schema file not found: " & schemaPath)
  
  let schemaSQL = readFile(schemaPath)
  for statement in schemaSQL.split(";"):
    let trimmed = statement.strip()
    if trimmed.len > 0:
      brain.db.exec(sql(trimmed))
  
  echo "SQLite brain initialized successfully at: ", brain.dbPath

method close*(brain: SqliteBrain): Future[void] {.async.} =
  ## Close database connection
  if brain.db != nil:
    brain.db.close()

# Content pack management (same as PostgreSQL but simpler)
method upsertContentPack*(brain: SqliteBrain, pack: ContentPack): Future[void] {.async.} =
  let metadataJson = if pack.metadata != nil: $pack.metadata else: "{}"
  brain.db.exec(sql"""
    INSERT OR REPLACE INTO content_packs 
    (pack_id, name, version, description, pack_type, author, metadata, updated_at)
    VALUES (?, ?, ?, ?, ?, ?, ?, CURRENT_TIMESTAMP)
  """, 
  $pack.packId, 
  pack.name, 
  pack.version,
  pack.description,
  pack.packType,
  pack.author,
  metadataJson)

method getContentPack*(brain: SqliteBrain, packId: PackId): Future[Option[ContentPack]] {.async.} =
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
    created: times.parse(row[7], "yyyy-MM-dd HH:mm:ss"),
    updated: times.parse(row[8], "yyyy-MM-dd HH:mm:ss")
  ))

method listContentPacks*(brain: SqliteBrain): Future[seq[ContentPack]] {.async.} =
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
      created: times.parse(row[7], "yyyy-MM-dd HH:mm:ss"),
      updated: times.parse(row[8], "yyyy-MM-dd HH:mm:ss")
    ))

# Unified content management
method upsertContent*(brain: SqliteBrain, content: Content): Future[void] {.async.} =
  let metadataJson = if content.metadata != nil: $content.metadata else: "{}"
  let contentJsonStr = if content.contentJson != nil: $content.contentJson else: "null"
  
  brain.db.exec(sql"""
    INSERT OR REPLACE INTO content 
    (content_id, pack_id, content_type, item_id, title, content_text, content_json, metadata, status, updated_at)
    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, CURRENT_TIMESTAMP)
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

method getContent*(brain: SqliteBrain, contentId: ContentId): Future[Option[Content]] {.async.} =
  let rows = brain.db.getAllRows(sql"""
    SELECT content_id, pack_id, content_type, item_id, title, content_text, 
           content_json, metadata, status, created_at, updated_at
    FROM content WHERE content_id = ?
  """, $contentId)
  
  if rows.len == 0:
    return none(Content)
  
  let row = rows[0]
  let contentJson = if row[6] != "" and row[6] != "null": parseJson(row[6]) else: nil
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
    createdAt: times.parse(row[9], "yyyy-MM-dd HH:mm:ss"),
    updatedAt: times.parse(row[10], "yyyy-MM-dd HH:mm:ss")
  ))

method searchContent*(brain: SqliteBrain, query: string, contentTypes: seq[string] = @[], limit: int = 20): Future[seq[Content]] {.async.} =
  # Use SQLite FTS5 for full-text search
  var sql_query = """
    SELECT c.content_id, c.pack_id, c.content_type, c.item_id, c.title, c.content_text, 
           c.content_json, c.metadata, c.status, c.created_at, c.updated_at
    FROM content c
    JOIN content_fts fts ON c.content_id = fts.content_id
    WHERE content_fts MATCH ?
  """
  
  var params = @[query]
  
  if contentTypes.len > 0:
    sql_query.add(" AND c.content_type IN (" & "?,".repeat(contentTypes.len)[0..^2] & ")")
    params.add(contentTypes)
  
  sql_query.add(" ORDER BY bm25(content_fts) LIMIT ?")
  params.add($limit)
  
  let rows = brain.db.getAllRows(sql(sql_query), params)
  result = @[]
  
  for row in rows:
    let contentJson = if row[6] != "" and row[6] != "null": parseJson(row[6]) else: nil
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
      createdAt: times.parse(row[9], "yyyy-MM-dd HH:mm:ss"),
      updatedAt: times.parse(row[10], "yyyy-MM-dd HH:mm:ss")
    ))

# Type-specific convenience methods (using unified Content storage)
method upsertAgent*(brain: SqliteBrain, agent: Agent): Future[void] {.async.} =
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

method getAgent*(brain: SqliteBrain, contentId: ContentId): Future[Option[Agent]] {.async.} =
  let contentResult = await brain.getContent(contentId)
  if contentResult.isNone or contentResult.get().contentType != "agent":
    return none(Agent)
  
  result = some(contentResult.get().toAgent())

method listAgents*(brain: SqliteBrain, packId: Option[PackId] = none(PackId)): Future[seq[Agent]] {.async.} =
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
      contentJson: if row[6] != "" and row[6] != "null": parseJson(row[6]) else: nil,
      metadata: metadata,
      status: row[8],
      createdAt: times.parse(row[9], "yyyy-MM-dd HH:mm:ss"),
      updatedAt: times.parse(row[10], "yyyy-MM-dd HH:mm:ss")
    )
    
    result.add(content.toAgent())

# Continuation Token methods
method createContinuationToken*(brain: SqliteBrain, token: ContinuationToken): Future[void] {.async, gcsafe.} =
  brain.db.exec(sql"""
    INSERT INTO continuation_tokens 
    (token, content_id, content_type, param_prompts, human_id, metadata, expires_at)
    VALUES (?, ?, ?, ?, ?, ?, ?)
  """, token.token, token.contentId, token.contentType, $token.paramPrompts,
       token.humanId.get(""), $token.metadata, token.expiresAt.format("yyyy-MM-dd HH:mm:ss"))

method getContinuationToken*(brain: SqliteBrain, tokenStr: string): Future[Option[ContinuationToken]] {.async, gcsafe.} =
  try:
    let row = brain.db.getRow(sql"""
      SELECT token, content_id, content_type, param_prompts, human_id, metadata, created_at, expires_at
      FROM continuation_tokens WHERE token = ?
    """, tokenStr)
    
    if row[0] == "":  # No result found
      return none(ContinuationToken)
    
    let token = ContinuationToken(
      token: row[0],
      contentId: row[1],
      contentType: row[2],
      paramPrompts: parseJson(row[3]),
      humanId: if row[4] != "": some(row[4]) else: none(string),
      metadata: parseJson(row[5]),
      createdAt: times.parse(row[6], "yyyy-MM-dd HH:mm:ss"),
      expiresAt: times.parse(row[7], "yyyy-MM-dd HH:mm:ss")
    )
    
    return some(token)
  except DbError:
    return none(ContinuationToken)

method deleteContinuationToken*(brain: SqliteBrain, tokenStr: string): Future[void] {.async, gcsafe.} =
  brain.db.exec(sql"DELETE FROM continuation_tokens WHERE token = ?", tokenStr)

method cleanupExpiredTokens*(brain: SqliteBrain): Future[int] {.async, gcsafe.} =
  let now = times.now().format("yyyy-MM-dd HH:mm:ss")
  let deletedCount = brain.db.execAffectedRows(sql"""
    DELETE FROM continuation_tokens WHERE expires_at < ?
  """, now)
  return deletedCount

# Factory function
proc createSqliteBrain*(dbPath: string = "tekelili-brain.db"): Future[Brain] {.async.} =
  let brain = newSqliteBrain(dbPath)
  await brain.init()
  return brain