##[
  Git Storage Engine - Direct git binary calls for Tekelili storage

  Nim implementation of the TypeScript git storage engine, using direct
  git binary calls via osproc instead of libgit2 bindings.
  
  Features:
  - Dual-file storage (.json + .md for entities with content)
  - Smart commit management (auto-commit, auto-stage, none modes)
  - Directory structure management
  - Support for bare and embedded git repositories
  - Complete CRUD operations for all entity types
]##

import asyncdispatch, json, options, os, osproc, strutils, times, sequtils, math
import db_connector/db_sqlite
import storage_interface

type
  GitMode* = enum
    bare, embedded
    
  GitOnChange* = enum  
    autoCommit, autoStage, none
    
  GitStorageConfig* = object
    mode*: GitMode
    path*: string
    onChange*: GitOnChange
    branch*: Option[string]
    commitMessage*: Option[string]

  GitStorage* = ref object of Storage
    config: Option[GitStorageConfig]
    rootPath: string
    tekeliliPath: string
    initialized: bool
    searchDb: DbConn
    searchDbPath: string

# Git command execution utilities
proc runGit(workDir: string, args: seq[string]): Future[tuple[output: string, exitCode: int]] {.async.} =
  var cmd = "git"
  for arg in args:
    cmd &= " " & quoteShell(arg)
  
  let origDir = getCurrentDir()
  setCurrentDir(workDir)
  let (output, exitCode) = execCmdEx(cmd)
  setCurrentDir(origDir)
  
  result = (output.strip(), exitCode)

proc runGitCheck(workDir: string, args: seq[string]): Future[string] {.async.} =
  let (output, exitCode) = await runGit(workDir, args)
  if exitCode != 0:
    raise newException(IOError, "Git command failed: " & output)
  result = output

# Directory and path utilities
proc ensureDir(path: string) =
  if not dirExists(path):
    createDir(path)

proc getEntityDir(storage: GitStorage, entityType: string): string =
  result = storage.tekeliliPath / entityType & "s"

proc getEntityPath(storage: GitStorage, entityType: string, id: string): string =
  let entityDir = storage.getEntityDir(entityType)
  result = entityDir / (id & ".json")

proc getContentPath(storage: GitStorage, entityType: string, id: string): string =
  let entityDir = storage.getEntityDir(entityType)
  result = entityDir / (id & ".md")

# Search indexing utilities
proc tokenizeText(text: string): seq[string] =
  ## Simple tokenization for entity content
  result = @[]
  var current = ""
  
  for c in text:
    if c.isAlphaNumeric() or c == '_':
      current.add(c)
    else:
      if current.len > 2:  # Only keep terms longer than 2 characters
        result.add(current.toLower())
      current = ""
  
  if current.len > 2:
    result.add(current.toLower())

proc initializeSearchIndex(storage: GitStorage): Future[void] {.async.} =
  ## Initialize SQLite database for entity search
  storage.searchDbPath = storage.tekeliliPath / "search_index.db"
  storage.searchDb = open(storage.searchDbPath, "", "", "")
  
  # Create tables for entity indexing
  storage.searchDb.exec(sql"""
    CREATE TABLE IF NOT EXISTS entities (
      id TEXT PRIMARY KEY,
      entity_type TEXT NOT NULL,
      pack TEXT,
      content_text TEXT NOT NULL,
      indexed_time INTEGER DEFAULT (strftime('%s', 'now'))
    )
  """)
  
  storage.searchDb.exec(sql"""
    CREATE TABLE IF NOT EXISTS search_terms (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      term TEXT UNIQUE NOT NULL,
      document_frequency INTEGER DEFAULT 0
    )
  """)
  
  storage.searchDb.exec(sql"""
    CREATE TABLE IF NOT EXISTS term_frequencies (
      entity_id TEXT REFERENCES entities(id) ON DELETE CASCADE,
      term_id INTEGER REFERENCES search_terms(id) ON DELETE CASCADE,
      frequency INTEGER NOT NULL,
      tf_idf_score REAL DEFAULT 0.0,
      PRIMARY KEY (entity_id, term_id)
    )
  """)
  
  # Create indexes for performance
  storage.searchDb.exec(sql"CREATE INDEX IF NOT EXISTS idx_entities_type ON entities(entity_type)")
  storage.searchDb.exec(sql"CREATE INDEX IF NOT EXISTS idx_entities_pack ON entities(pack)")
  storage.searchDb.exec(sql"CREATE INDEX IF NOT EXISTS idx_terms_term ON search_terms(term)")
  storage.searchDb.exec(sql"CREATE INDEX IF NOT EXISTS idx_tf_score ON term_frequencies(tf_idf_score DESC)")

proc indexEntity(storage: GitStorage, entityType: string, id: string, data: JsonNode, content: Option[string]): Future[void] {.async.} =
  ## Index an entity for search
  var fullText = $data
  if content.isSome:
    fullText &= " " & content.get()
  
  let pack = if data.hasKey("pack"): data["pack"].getStr("") else: ""
  
  # Remove existing index entries
  storage.searchDb.exec(sql"DELETE FROM term_frequencies WHERE entity_id = ?", id)
  storage.searchDb.exec(sql"DELETE FROM entities WHERE id = ?", id)
  
  # Insert entity record  
  storage.searchDb.exec(sql"""
    INSERT INTO entities (id, entity_type, pack, content_text)
    VALUES (?, ?, ?, ?)
  """, id, entityType, pack, fullText)
  
  # Tokenize and index terms
  let tokens = tokenizeText(fullText)
  var termFreq: seq[(string, int)] = @[]
  
  # Count term frequencies
  for token in tokens:
    var found = false
    for i, (term, count) in termFreq:
      if term == token:
        termFreq[i] = (term, count + 1)
        found = true
        break
    if not found:
      termFreq.add((token, 1))
  
  # Insert terms and frequencies
  for (term, freq) in termFreq:
    # Get or create term ID
    var termId = storage.searchDb.getValue(sql"SELECT id FROM search_terms WHERE term = ?", term)
    if termId == "":
      storage.searchDb.exec(sql"INSERT INTO search_terms (term, document_frequency) VALUES (?, 1)", term)
      termId = storage.searchDb.getValue(sql"SELECT last_insert_rowid()")
    else:
      storage.searchDb.exec(sql"UPDATE search_terms SET document_frequency = document_frequency + 1 WHERE id = ?", termId)
    
    # Calculate TF-IDF score (simple version)
    let totalDocs = storage.searchDb.getValue(sql"SELECT COUNT(*) FROM entities WHERE entity_type = ?", entityType).parseInt()
    let docFreq = storage.searchDb.getValue(sql"SELECT document_frequency FROM search_terms WHERE id = ?", termId).parseInt()
    let tf = freq.float / tokens.len.float
    let idf = if docFreq > 0: ln(totalDocs.float / docFreq.float) else: 0.0
    let tfIdf = tf * idf
    
    # Insert term frequency
    storage.searchDb.exec(sql"""
      INSERT INTO term_frequencies (entity_id, term_id, frequency, tf_idf_score)
      VALUES (?, ?, ?, ?)
    """, id, termId, freq, tfIdf)

proc removeEntityIndex(storage: GitStorage, id: string): Future[void] {.async.} =
  ## Remove entity from search index
  storage.searchDb.exec(sql"DELETE FROM entities WHERE id = ?", id)

# Core git operations
proc initializeRepository(storage: GitStorage): Future[void] {.async.} =
  let config = storage.config.get()
  
  case config.mode:
  of bare:
    # For bare mode, db path is {path}/db (could be ~/.config/tekelili/db)
    storage.tekeliliPath = storage.rootPath / "db"
    if not dirExists(storage.rootPath / ".git"):
      discard await runGitCheck(storage.rootPath, @["init", "--bare"])
  of embedded:
    # For embedded mode, db path is {path}/.tekelili/db (not inside .git)  
    storage.tekeliliPath = storage.rootPath / ".tekelili" / "db"
    if not dirExists(storage.rootPath / ".git"):
      discard await runGitCheck(storage.rootPath, @["init"])
  
  # Set up tekelili directory (works for both modes)
  ensureDir(storage.tekeliliPath)
  
  # Create basic directory structure
  let entityTypes = @["human", "character", "scenario", "project", 
                     "shift", "handoff", "accomplishment", "development", 
                     "accolade", "knowledge"]
  for entityType in entityTypes:
    ensureDir(storage.getEntityDir(entityType))
  
  # Initialize search index
  await storage.initializeSearchIndex()

proc stageChanges(storage: GitStorage): Future[void] {.async.} =
  let config = storage.config.get()
  if config.mode == bare:
    # Bare repositories don't support staging
    return
  discard await runGitCheck(storage.rootPath, @["add", "."])

proc commitChanges(storage: GitStorage, message: string = ""): Future[void] {.async.} =
  let config = storage.config.get()
  if config.mode == bare:
    # Bare repositories don't support commits in the traditional sense
    return
    
  let commitMsg = if message != "": message 
                 elif config.commitMessage.isSome: config.commitMessage.get()
                 else: "Tekelili storage update"
  
  try:
    discard await runGitCheck(storage.rootPath, @["commit", "-m", commitMsg])
  except IOError:
    # Ignore "nothing to commit" errors
    discard

proc handleChange(storage: GitStorage): Future[void] {.async.} =
  let config = storage.config.get()
  case config.onChange:
  of autoCommit:
    await storage.stageChanges()
    await storage.commitChanges()
  of autoStage:
    await storage.stageChanges()
  of none:
    discard

# File I/O operations
proc writeEntity(storage: GitStorage, filePath: string, entity: StoredEntity, content: Option[string] = none(string)): Future[void] {.async.} =
  # Write JSON entity file
  let jsonData = %*{
    "id": entity.id,
    "entityType": entity.entityType,
    "createdAt": entity.createdAt.format("yyyy-MM-dd'T'HH:mm:ss'Z'"),
    "updatedAt": entity.updatedAt.format("yyyy-MM-dd'T'HH:mm:ss'Z'"),
    "data": entity.data
  }
  
  if entity.pack.isSome:
    jsonData["pack"] = %entity.pack.get()
  
  writeFile(filePath, $jsonData)
  
  # Write markdown content file if provided
  if content.isSome:
    let contentPath = filePath.replace(".json", ".md")
    writeFile(contentPath, content.get())
  
  await storage.handleChange()

proc readEntity(storage: GitStorage, filePath: string): Future[tuple[entity: StoredEntity, content: Option[string]]] {.async.} =
  if not fileExists(filePath):
    raise newException(IOError, "Entity file not found: " & filePath)
  
  let jsonData = parseJson(readFile(filePath))
  
  var entity = StoredEntity()
  entity.id = jsonData["id"].getStr()
  entity.entityType = jsonData["entityType"].getStr()
  entity.data = jsonData["data"]
  
  if jsonData.hasKey("pack"):
    entity.pack = some(jsonData["pack"].getStr())
  
  try:
    entity.createdAt = parse(jsonData["createdAt"].getStr(), "yyyy-MM-dd'T'HH:mm:ss'Z'")
    entity.updatedAt = parse(jsonData["updatedAt"].getStr(), "yyyy-MM-dd'T'HH:mm:ss'Z'")
  except TimeParseError:
    entity.createdAt = now()
    entity.updatedAt = now()
  
  # Check for markdown content
  let contentPath = filePath.replace(".json", ".md")
  var content: Option[string] = none(string)
  if fileExists(contentPath):
    content = some(readFile(contentPath))
  
  result = (entity, content)

# Public API
proc newGitStorage*(): GitStorage =
  result = GitStorage()
  result.initialized = false

# Helper to parse git config from JSON
proc parseGitConfig(configJson: JsonNode): GitStorageConfig =
  result.path = configJson["path"].getStr()
  
  let modeStr = configJson.getOrDefault("mode").getStr("embedded")
  result.mode = if modeStr == "bare": bare else: embedded
  
  let onChangeStr = configJson.getOrDefault("onChange").getStr("autoCommit")
  case onChangeStr:
  of "autoStage": result.onChange = autoStage
  of "none": result.onChange = none
  else: result.onChange = autoCommit
  
  if configJson.hasKey("branch"):
    result.branch = some(configJson["branch"].getStr())
  if configJson.hasKey("commitMessage"):
    result.commitMessage = some(configJson["commitMessage"].getStr())

method initialize*(storage: GitStorage, config: JsonNode): Future[void] {.async.} =
  let gitConfig = parseGitConfig(config)
  storage.config = some(gitConfig)
  storage.rootPath = gitConfig.path
  
  # Ensure root directory exists
  ensureDir(storage.rootPath)
  
  await storage.initializeRepository()
  storage.initialized = true

method create*(storage: GitStorage, entityType: string, id: string, data: JsonNode, 
              content: Option[string] = none(string), pack: Option[string] = none(string)): Future[void] {.async.} =
  if not storage.initialized:
    raise newException(IOError, "Storage not initialized")
  
  let now = now()
  let entity = StoredEntity(
    id: id,
    entityType: entityType,
    pack: pack,
    createdAt: now,
    updatedAt: now,
    data: data
  )
  
  let filePath = storage.getEntityPath(entityType, id)
  await storage.writeEntity(filePath, entity, content)
  
  # Index entity for search
  await storage.indexEntity(entityType, id, data, content)

method read*(storage: GitStorage, entityType: string, id: string): Future[tuple[entity: StoredEntity, content: Option[string]]] {.async.} =
  if not storage.initialized:
    raise newException(IOError, "Storage not initialized")
  
  let filePath = storage.getEntityPath(entityType, id)
  result = await storage.readEntity(filePath)

method update*(storage: GitStorage, entityType: string, id: string, data: JsonNode, 
              content: Option[string] = none(string)): Future[void] {.async.} =
  if not storage.initialized:
    raise newException(IOError, "Storage not initialized")
  
  # Read existing entity to preserve creation time
  let (existingEntity, _) = await storage.read(entityType, id)
  
  let entity = StoredEntity(
    id: id,
    entityType: entityType,
    pack: existingEntity.pack,
    createdAt: existingEntity.createdAt,
    updatedAt: now(),
    data: data
  )
  
  let filePath = storage.getEntityPath(entityType, id)
  await storage.writeEntity(filePath, entity, content)
  
  # Update search index
  await storage.indexEntity(entityType, id, data, content)

method delete*(storage: GitStorage, entityType: string, id: string): Future[void] {.async.} =
  if not storage.initialized:
    raise newException(IOError, "Storage not initialized")
  
  let filePath = storage.getEntityPath(entityType, id)
  let contentPath = storage.getContentPath(entityType, id)
  
  if fileExists(filePath):
    removeFile(filePath)
  if fileExists(contentPath):
    removeFile(contentPath)
  
  # Remove from search index
  await storage.removeEntityIndex(id)
  
  await storage.handleChange()

method list*(storage: GitStorage, entityType: string): Future[seq[string]] {.async.} =
  if not storage.initialized:
    raise newException(IOError, "Storage not initialized")
  
  let entityDir = storage.getEntityDir(entityType)
  result = @[]
  
  if dirExists(entityDir):
    for kind, path in walkDir(entityDir):
      if kind == pcFile and path.endsWith(".json"):
        let filename = extractFilename(path)
        let id = filename[0..^6] # Remove .json extension
        result.add(id)

method search*(storage: GitStorage, entityType: string, query: string): Future[seq[tuple[entity: StoredEntity, content: Option[string]]]] {.async.} =
  if not storage.initialized:
    raise newException(IOError, "Storage not initialized")
  
  result = @[]
  let queryTerms = tokenizeText(query)
  
  if queryTerms.len == 0:
    return result
  
  # Build TF-IDF search query
  var sqlQuery = """
    SELECT e.id, SUM(tf.tf_idf_score) as relevance_score
    FROM entities e
    JOIN term_frequencies tf ON e.id = tf.entity_id
    JOIN search_terms st ON tf.term_id = st.id
    WHERE e.entity_type = ? AND st.term IN (""" & queryTerms.map(proc(t: string): string = "?").join(",") & """)
    GROUP BY e.id
    ORDER BY relevance_score DESC
    LIMIT 50
  """
  
  var params: seq[string] = @[entityType]
  params.add(queryTerms)
  
  let rows = storage.searchDb.getAllRows(sql(sqlQuery), params)
  
  for row in rows:
    let entityId = row[0]
    let score = parseFloat(row[1])
    
    try:
      let (entity, content) = await storage.read(entityType, entityId)
      result.add((entity, content))
    except:
      # Skip entities that can't be read
      continue

method exists*(storage: GitStorage, entityType: string, id: string): Future[bool] {.async.} =
  if not storage.initialized:
    return false
  
  let filePath = storage.getEntityPath(entityType, id)
  result = fileExists(filePath)

method close*(storage: GitStorage): Future[void] {.async.} =
  # Perform final commit if needed
  if storage.initialized and storage.config.isSome:
    let config = storage.config.get()
    if config.onChange == autoCommit:
      await storage.stageChanges()
      await storage.commitChanges("Final storage commit")
  
  # Close search database
  if storage.searchDb != nil:
    storage.searchDb.close()
  
  storage.initialized = false