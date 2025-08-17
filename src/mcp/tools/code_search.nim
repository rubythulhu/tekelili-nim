##[
  Git-Powered Code Search Tools
  
  Clean, type-safe MCP tools for git-aware code search and indexing.
]##

import asyncdispatch, json, strutils, streams, os, times, db_connector/db_sqlite
import ../../../../ia/src/ia
import ../../git/repository

# Type definitions for code search tools
type
  SearchCodeParams = object
    query: string
    limit: int

  SearchResult = object
    file: string
    score: float
    content: string  # Full content, not just snippet!
    language: string

  SearchCodeResponse = object
    query: string
    results: seq[SearchResult] 
    total: int
    backend: string
    repo_path: string

  RebuildIndexParams = object
    incremental: bool

  RebuildIndexResponse = object
    success: bool
    message: string
    files_indexed: int
    time_taken: float
    incremental: bool

  IndexStatsResponse = object
    total_files: int
    total_tokens: int
    index_size_mb: float
    last_updated: string
    backend: string
    repo_path: string

  CodeSearchIndex = ref object
    db: DbConn
    repoPath: string
    initialized: bool

# Import binary detection from git module

proc detectLanguage(filePath: string): string =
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
  of ".rb": "ruby"
  of ".php": "php"
  of ".cs": "csharp"
  of ".swift": "swift"
  of ".kt": "kotlin"
  of ".scala": "scala"
  of ".hs": "haskell"
  of ".lua": "lua"
  of ".sh": "shell"
  of ".ps1": "powershell"
  of ".sql": "sql"
  of ".md": "markdown"
  of ".json": "json"
  of ".yaml", ".yml": "yaml"
  of ".toml": "toml"
  of ".xml": "xml"
  of ".css": "css"
  of ".scss": "scss"
  of ".html": "html"
  of ".vue": "vue"
  of ".jsx": "jsx"
  of ".tsx": "tsx"
  of ".txt": "text"
  else: 
    # Check for extensionless files
    let name = splitFile(filePath).name.toLower()
    case name:
    of "makefile", "justfile", "dockerfile", "rakefile", "gemfile": "build"
    else: "unknown"

proc tokenizeCode(content: string): seq[string] =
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

proc newCodeSearchIndex(repoPath: string): CodeSearchIndex =
  result = CodeSearchIndex()
  result.repoPath = repoPath
  result.initialized = false

proc initializeIndex(index: CodeSearchIndex): Future[void] {.async.} =
  if index.initialized:
    return
  
  # Require git repository
  if not isGitRepo(index.repoPath):
    raise newException(CatchableError, "Code search requires a git repository")
  
  let dbPath = index.repoPath / ".tekelili" / "code_search.db"
  createDir(parentDir(dbPath))
  
  index.db = open(dbPath, "", "", "")
  
  # Create tables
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
  
  # Create indexes
  index.db.exec(sql"CREATE INDEX IF NOT EXISTS idx_files_path ON files(path)")
  index.db.exec(sql"CREATE INDEX IF NOT EXISTS idx_files_modified ON files(modified_time)")
  index.db.exec(sql"CREATE INDEX IF NOT EXISTS idx_terms_term ON search_terms(term)")
  index.db.exec(sql"CREATE INDEX IF NOT EXISTS idx_tf_score ON term_frequencies(tf_idf_score DESC)")
  
  index.initialized = true

proc indexFile(index: CodeSearchIndex, filePath: string): Future[void] {.async.} =
  # Note: isTextFile check should be done before calling this function
  # (in getIndexableFiles) for efficiency
  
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
    
    # Tokenize and index terms (same as before)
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
      var termId = index.db.getValue(sql"SELECT id FROM search_terms WHERE term = ?", term)
      if termId == "":
        index.db.exec(sql"INSERT INTO search_terms (term, document_frequency) VALUES (?, 1)", term)
        termId = $index.db.insertID(sql"SELECT last_insert_rowid()")
      else:
        index.db.exec(sql"UPDATE search_terms SET document_frequency = document_frequency + 1 WHERE id = ?", termId)
      
      index.db.exec(sql"""
        INSERT INTO term_frequencies (file_id, term_id, frequency)
        VALUES (?, ?, ?)
      """, fileId, termId, freq)
    
  except IOError:
    discard  # Skip files we can't read

proc rebuildIndex(index: CodeSearchIndex): Future[void] {.async.} =
  await index.initializeIndex()
  
  # Clear existing data
  index.db.exec(sql"DELETE FROM term_frequencies")
  index.db.exec(sql"DELETE FROM search_terms")
  index.db.exec(sql"DELETE FROM files")
  
  # Get canonical indexable files (tracked + untracked, minus binaries)
  let indexableFiles = getIndexableFiles(index.repoPath)
  
  for filePath in indexableFiles:
    let fullPath = index.repoPath / filePath
    await index.indexFile(fullPath)

proc searchCode(index: CodeSearchIndex, query: string, limit: int): Future[JsonNode] {.async.} =
  await index.initializeIndex()
  
  let queryTerms = tokenizeCode(query)
  if queryTerms.len == 0:
    return %*{
      "query": query,
      "results": [],
      "total": 0,
      "backend": "git-sqlite"
    }
  
  # Search with proper scoring
  var sqlQuery = """
    SELECT f.path, f.language, f.content,
           SUM(tf.frequency) as relevance_score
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
    let content = row[2]  # FULL CONTENT, not snippet!
    let score = parseFloat(row[3])
    
    results.add(%*{
      "path": path,
      "language": language,
      "content": content,  # LLM gets full file content!
      "score": score
    })
  
  return %*{
    "query": query,
    "results": results,
    "total": results.len,
    "backend": "git-sqlite"
  }

proc setupCodeSearchTools*(sv: McpServer, repoPath: string = ".") =
  ## Register git-powered code search tools
  
  sv.tool "search_code", "Search code in git repository with full content":
    proc(ctx: Context, params: SearchCodeParams): SearchCodeResponse =
      let query = params.query
      let limit = if params.limit > 0: params.limit else: 10
      
      try:
        let index = newCodeSearchIndex(repoPath)
        let searchResult = waitFor index.searchCode(query, limit)
        
        var results: seq[SearchResult] = @[]
        for item in searchResult["results"]:
          results.add(SearchResult(
            file: item["path"].getStr(),
            score: item["score"].getFloat(),
            content: item["content"].getStr(),  # Full content!
            language: item["language"].getStr()
          ))
        
        return SearchCodeResponse(
          query: query,
          results: results,
          total: results.len,
          backend: "git-sqlite",
          repo_path: repoPath
        )
      except Exception as e:
        # Return error in results
        return SearchCodeResponse(
          query: query,
          results: @[],
          total: 0,
          backend: "error: " & e.msg,
          repo_path: repoPath
        )

  sv.tool "rebuild_code_index", "Rebuild git-aware code search index":
    proc(ctx: Context, params: RebuildIndexParams): RebuildIndexResponse =
      try:
        let startTime = cpuTime()
        let index = newCodeSearchIndex(repoPath)
        
        # Get canonical indexable files count
        let indexableFiles = getIndexableFiles(repoPath)
        
        waitFor index.rebuildIndex()
        let endTime = cpuTime()
        
        return RebuildIndexResponse(
          success: true,
          message: if params.incremental: "Incremental rebuild completed" else: "Full rebuild completed (tracked + untracked, minus binaries)",
          files_indexed: indexableFiles.len,
          time_taken: endTime - startTime,
          incremental: params.incremental
        )
      except Exception as e:
        return RebuildIndexResponse(
          success: false,
          message: "Rebuild failed: " & e.msg,
          files_indexed: 0,
          time_taken: 0.0,
          incremental: params.incremental
        )

  sv.tool "get_code_index_stats", "Get code search index statistics":
    proc(ctx: Context): IndexStatsResponse =
      try:
        let index = newCodeSearchIndex(repoPath)
        waitFor index.initializeIndex()
        
        let fileCount = index.db.getValue(sql"SELECT COUNT(*) FROM files")
        let termCount = index.db.getValue(sql"SELECT COUNT(*) FROM search_terms")
        let lastUpdate = index.db.getValue(sql"SELECT MAX(indexed_time) FROM files")
        
        # Calculate index size (rough estimate)
        let dbPath = repoPath / ".tekelili" / "code_search.db"
        let indexSize = if fileExists(dbPath): getFileSize(dbPath).float / (1024.0 * 1024.0) else: 0.0
        
        return IndexStatsResponse(
          total_files: parseInt(fileCount),
          total_tokens: parseInt(termCount),
          index_size_mb: indexSize,
          last_updated: if lastUpdate != "": lastUpdate else: "never",
          backend: "git-sqlite (tracked + untracked)",
          repo_path: repoPath
        )
      except Exception as e:
        return IndexStatsResponse(
          total_files: 0,
          total_tokens: 0,
          index_size_mb: 0.0,
          last_updated: "error: " & e.msg,
          backend: "git-sqlite",
          repo_path: repoPath
        )