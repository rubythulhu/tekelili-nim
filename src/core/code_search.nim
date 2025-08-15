##[
  Code Search - Integrated source code indexing and search
  
  SQLite-based code indexing with TF-IDF search, designed for local use only.
  Replaces the separate srcidx MCP server with embedded functionality.
]##

import asyncdispatch, json, strutils, os, times, sequtils
import db_connector/db_sqlite
import mcp/protocol/mcp

type
  CodeSearchIndex* = ref object
    db: DbConn
    indexPath: string
    initialized: bool

# =============================================================================
# CORE INDEX MANAGEMENT
# =============================================================================

proc newCodeSearchIndex*(indexPath: string = "."): CodeSearchIndex =
  result = CodeSearchIndex()
  result.indexPath = indexPath
  result.initialized = false

proc initializeIndex*(index: CodeSearchIndex): Future[void] {.async, gcsafe.} =
  ## Initialize SQLite database for code search
  if index.initialized:
    return
  
  let dbPath = index.indexPath / ".tekelili" / "code_search.db"
  createDir(parentDir(dbPath))
  
  index.db = open(dbPath, "", "", "")
  
  # Create tables for code indexing
  index.db.exec(sql"""
    CREATE TABLE IF NOT EXISTS files (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      path TEXT UNIQUE NOT NULL,
      content TEXT NOT NULL,
      language TEXT,
      size INTEGER,
      modified_time INTEGER,
      indexed_time INTEGER DEFAULT (strftime('%s', 'now'))
    )
  """)
  
  index.db.exec(sql"""
    CREATE TABLE IF NOT EXISTS search_terms (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      term TEXT UNIQUE NOT NULL,
      document_frequency INTEGER DEFAULT 0
    )
  """)
  
  index.db.exec(sql"""
    CREATE TABLE IF NOT EXISTS term_frequencies (
      file_id INTEGER REFERENCES files(id) ON DELETE CASCADE,
      term_id INTEGER REFERENCES search_terms(id) ON DELETE CASCADE,
      frequency INTEGER NOT NULL,
      tf_idf_score REAL DEFAULT 0.0,
      PRIMARY KEY (file_id, term_id)
    )
  """)
  
  # Create indexes for performance
  index.db.exec(sql"CREATE INDEX IF NOT EXISTS idx_files_path ON files(path)")
  index.db.exec(sql"CREATE INDEX IF NOT EXISTS idx_files_modified ON files(modified_time)")
  index.db.exec(sql"CREATE INDEX IF NOT EXISTS idx_terms_term ON search_terms(term)")
  index.db.exec(sql"CREATE INDEX IF NOT EXISTS idx_tf_score ON term_frequencies(tf_idf_score DESC)")
  
  index.initialized = true

proc close*(index: CodeSearchIndex) =
  ## Close the database connection
  if index.db != nil:
    index.db.close()

proc detectLanguage(filePath: string): string =
  ## Simple language detection based on file extension
  let ext = splitFile(filePath).ext.toLower()
  case ext:
  of ".nim": "nim"
  of ".js", ".mjs": "javascript"
  of ".ts": "typescript"
  of ".py": "python"
  of ".rs": "rust"
  of ".go": "go"
  of ".java": "java"
  of ".cpp", ".cc", ".cxx": "cpp"
  of ".c": "c"
  of ".h", ".hpp": "header"
  of ".md": "markdown"
  of ".json": "json"
  of ".yaml", ".yml": "yaml"
  of ".toml": "toml"
  of ".txt": "text"
  else: "unknown"

proc shouldIndexFile(filePath: string): bool =
  ## Determine if a file should be indexed
  let ext = splitFile(filePath).ext.toLower()
  let name = splitFile(filePath).name
  
  # Skip hidden files and directories
  if name.startsWith("."):
    return false
  
  # Skip build/cache directories
  if "/build/" in filePath or "/cache/" in filePath or "/node_modules/" in filePath:
    return false
  
  # Only index text-based source files
  return ext in [".nim", ".js", ".mjs", ".ts", ".py", ".rs", ".go", ".java", 
                 ".cpp", ".cc", ".cxx", ".c", ".h", ".hpp", ".md", ".json", 
                 ".yaml", ".yml", ".toml", ".txt"]

proc tokenizeCode(content: string): seq[string] =
  ## Simple tokenization for code content
  result = @[]
  var current = ""
  
  for c in content:
    if c.isAlphaNumeric() or c == '_':
      current.add(c)
    else:
      if current.len > 2:  # Only keep terms longer than 2 characters
        result.add(current.toLower())
      current = ""
  
  if current.len > 2:
    result.add(current.toLower())

proc indexFile*(index: CodeSearchIndex, filePath: string): Future[void] {.async, gcsafe.} =
  ## Index a single file
  if not shouldIndexFile(filePath):
    return
  
  let fullPath = absolutePath(filePath)
  let modTime = getLastModificationTime(fullPath).toUnix()
  
  # Check if file is already indexed and up to date
  let existingRow = index.db.getRow(sql"SELECT id, modified_time FROM files WHERE path = ?", fullPath)
  if existingRow[0] != "" and parseInt(existingRow[1]) >= modTime:
    return  # File is already up to date
  
  try:
    let content = readFile(fullPath)
    let language = detectLanguage(fullPath)
    let size = content.len
    
    # Remove existing entry if it exists
    if existingRow[0] != "":
      index.db.exec(sql"DELETE FROM files WHERE id = ?", existingRow[0])
    
    # Insert file record
    index.db.exec(sql"""
      INSERT INTO files (path, content, language, size, modified_time)
      VALUES (?, ?, ?, ?, ?)
    """, fullPath, content, language, size, modTime)
    
    let fileId = index.db.insertID(sql"SELECT last_insert_rowid()")
    
    # Tokenize and index terms
    let tokens = tokenizeCode(content)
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
      var termId = index.db.getValue(sql"SELECT id FROM search_terms WHERE term = ?", term)
      if termId == "":
        index.db.exec(sql"INSERT INTO search_terms (term, document_frequency) VALUES (?, 1)", term)
        termId = $index.db.insertID(sql"SELECT last_insert_rowid()")
      else:
        index.db.exec(sql"UPDATE search_terms SET document_frequency = document_frequency + 1 WHERE id = ?", termId)
      
      # Insert term frequency
      index.db.exec(sql"""
        INSERT INTO term_frequencies (file_id, term_id, frequency)
        VALUES (?, ?, ?)
      """, fileId, termId, freq)
    
  except IOError:
    # Skip files we can't read
    discard

proc rebuildIndex*(index: CodeSearchIndex): Future[void] {.async, gcsafe.} =
  ## Rebuild the entire search index
  await index.initializeIndex()
  
  # Clear existing data
  index.db.exec(sql"DELETE FROM term_frequencies")
  index.db.exec(sql"DELETE FROM search_terms")
  index.db.exec(sql"DELETE FROM files")
  
  # Index all files in the directory tree
  proc walkDirRecursive(dir: string) {.async, gcsafe.} =
    for kind, path in walkDir(dir):
      if kind == pcFile:
        await index.indexFile(path)
      elif kind == pcDir and shouldIndexFile(path):
        await walkDirRecursive(path)
  
  await walkDirRecursive(index.indexPath)

proc searchCode*(index: CodeSearchIndex, query: string, limit: int = 10): Future[JsonNode] {.async, gcsafe.} =
  ## Search for code using TF-IDF scoring
  await index.initializeIndex()
  
  let queryTerms = tokenizeCode(query)
  if queryTerms.len == 0:
    return %*{
      "query": query,
      "results": [],
      "total": 0,
      "backend": "embedded-sqlite"
    }
  
  # Build search query for TF-IDF scoring
  var sqlQuery = """
    SELECT f.path, f.language, f.content,
           SUM(tf.tf_idf_score) as relevance_score
    FROM files f
    JOIN term_frequencies tf ON f.id = tf.file_id
    JOIN search_terms st ON tf.term_id = st.id
    WHERE st.term IN (""" & queryTerms.map(proc(t: string): string = "?").join(",") & """)
    GROUP BY f.id
    ORDER BY relevance_score DESC
    LIMIT ?
  """
  
  var params: seq[string] = queryTerms
  params.add($limit)
  
  let rows = index.db.getAllRows(sql(sqlQuery), params)
  
  var results = newJArray()
  for row in rows:
    let path = row[0]
    let language = row[1] 
    let content = row[2]
    let score = parseFloat(row[3])
    
    # Extract relevant snippet
    var snippet = ""
    let lines = content.split('\n')
    for i, line in lines:
      if queryTerms.anyIt(line.toLower().contains(it)):
        let start = max(0, i - 2)
        let ending = min(lines.len - 1, i + 2)
        snippet = lines[start..ending].join("\n")
        break
    
    if snippet == "" and lines.len > 0:
      snippet = lines[0..min(4, lines.len - 1)].join("\n")
    
    results.add(%*{
      "path": path,
      "language": language,
      "score": score,
      "snippet": snippet
    })
  
  return %*{
    "query": query,
    "results": results,
    "total": results.len,
    "backend": "embedded-sqlite"
  }

# =============================================================================
# MCP TOOL INTEGRATION
# =============================================================================

proc createSearchCodeTool*(indexPath: string = "."): Tool =
  let index = newCodeSearchIndex(indexPath)
  
  proc handler(args: JsonNode): Future[JsonNode] {.async, gcsafe.} =
    let query = args{"query"}.getStr("")
    let limit = args{"limit"}.getInt(10)
    
    return await index.searchCode(query, limit)
  
  return newTool(
    name = "search_code",
    description = "Search for code using embedded SQLite TF-IDF search",
    input = %*{
      "type": "object",
      "properties": {
        "query": {
          "type": "string",
          "description": "Search query for code"
        },
        "limit": {
          "type": "integer", 
          "description": "Maximum number of results",
          "default": 10
        }
      },
      "required": ["query"]
    },
    output = %*{
      "type": "object",
      "properties": {
        "query": {"type": "string"},
        "results": {
          "type": "array",
          "items": {
            "type": "object",
            "properties": {
              "path": {"type": "string"},
              "language": {"type": "string"},
              "score": {"type": "number"},
              "snippet": {"type": "string"}
            }
          }
        },
        "total": {"type": "integer"},
        "backend": {"type": "string"}
      }
    },
    handler = handler
  )

proc createRebuildIndexTool*(indexPath: string = "."): Tool =
  let index = newCodeSearchIndex(indexPath)
  
  proc handler(args: JsonNode): Future[JsonNode] {.async, gcsafe.} =
    await index.rebuildIndex()
    
    return %*{
      "status": "completed",
      "message": "Code search index rebuilt successfully",
      "indexPath": indexPath
    }
  
  return newTool(
    name = "rebuild_code_index",
    description = "Rebuild the code search index for the current directory",
    input = %*{
      "type": "object",
      "properties": {},
      "additionalProperties": false
    },
    output = %*{
      "type": "object",
      "properties": {
        "status": {"type": "string"},
        "message": {"type": "string"},
        "indexPath": {"type": "string"}
      }
    },
    handler = handler
  )

proc createCodeSearchRegistry*(indexPath: string = "."): ToolRegistry =
  ## Create a tool registry with code search functionality
  let registry = newToolRegistry()
  
  registry.registerTool(createSearchCodeTool(indexPath))
  registry.registerTool(createRebuildIndexTool(indexPath))
  
  return registry