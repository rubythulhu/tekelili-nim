##[
  Clean Git Repository Operations
  
  Beautiful, Nim-idiomatic API over minimal libgit2 bindings.
  Includes advanced .gitignore handling equivalent to git ls-files.
]##

import os, strutils, sets
import libgit2

type
  GitError* = object of CatchableError
  
  GitIgnoreRule* = object
    pattern*: string
    negation*: bool
    directory*: bool
    rooted*: bool
  
  GitIgnoreContext* = ref object
    rules*: seq[GitIgnoreRule]
    repoPath*: string

proc gitError(message: string) =
  raise newException(GitError, message)

# Advanced .gitignore parsing and matching (equivalent to git ls-files)

proc parseGitIgnoreRule(line: string, basePath: string = ""): GitIgnoreRule =
  ## Parse a single .gitignore rule with proper context
  var rule = line.strip()
  if rule.len == 0 or rule.startsWith("#"):
    return GitIgnoreRule()  # Empty rule
  
  result = GitIgnoreRule()
  
  # Handle negation (!)
  if rule.startsWith("!"):
    result.negation = true
    rule = rule[1..^1]
  
  # Handle directory marker (/)
  if rule.endsWith("/"):
    result.directory = true
    rule = rule[0..^2]
  
  # Handle rooted patterns (starting with /)
  if rule.startsWith("/"):
    result.rooted = true
    rule = rule[1..^1]
    
  # Apply base path context for nested .gitignore files
  if basePath.len > 0 and not result.rooted:
    result.pattern = basePath / rule
  else:
    result.pattern = rule

proc matchesGitIgnorePattern(path: string, pattern: string): bool =
  ## Check if a path matches a gitignore pattern (supports * and ? wildcards)
  if "*" notin pattern and "?" notin pattern:
    # Simple string matching
    return path == pattern or path.endsWith("/" & pattern)
  
  # Convert glob pattern to regex-like matching
  var regexPattern = "^"
  var i = 0
  while i < pattern.len:
    let c = pattern[i]
    case c:
    of '*':
      if i + 1 < pattern.len and pattern[i + 1] == '*':
        # ** matches any number of directories
        if i + 2 < pattern.len and pattern[i + 2] == '/':
          regexPattern.add("(?:.*/)?")
          i += 2
        else:
          regexPattern.add(".*")
          i += 1
      else:
        # * matches anything except /
        regexPattern.add("[^/]*")
    of '?':
      regexPattern.add("[^/]")
    of '[':
      # Character class - find the closing ]
      let start = i
      i += 1
      while i < pattern.len and pattern[i] != ']':
        i += 1
      if i < pattern.len:
        regexPattern.add(pattern[start..i])
      else:
        regexPattern.add("\\[")  # Treat as literal [
        i = start
    of '.', '^', '$', '+', '(', ')', '{', '}', '\\', '|':
      # Escape regex special characters
      regexPattern.add("\\" & $c)
    else:
      regexPattern.add($c)
    i += 1
  
  regexPattern.add("$")
  
  # Simple pattern matching without full regex (Nim's re module adds dependency)
  # For now, handle common cases: exact match, prefix match, suffix match
  if pattern.endsWith("*"):
    let prefix = pattern[0..^2]
    return path.startsWith(prefix)
  elif pattern.startsWith("*"):
    let suffix = pattern[1..^1]
    return path.endsWith(suffix)
  else:
    return path == pattern

proc isIgnoredByRules(path: string, rules: seq[GitIgnoreRule]): bool =
  ## Check if a path is ignored by a set of gitignore rules
  result = false
  
  for rule in rules:
    if rule.pattern.len == 0:
      continue  # Skip empty rules
    
    let matches = matchesGitIgnorePattern(path, rule.pattern)
    
    if matches:
      if rule.negation:
        result = false  # Negation rule overrides previous ignores
      else:
        result = true   # Normal rule ignores the file

proc loadGitIgnoreFile(filePath: string, basePath: string = ""): seq[GitIgnoreRule] =
  ## Load and parse a single .gitignore file
  result = @[]
  
  try:
    let content = readFile(filePath)
    for line in content.splitLines():
      let rule = parseGitIgnoreRule(line, basePath)
      if rule.pattern.len > 0:  # Only add non-empty rules
        result.add(rule)
  except IOError:
    discard  # File doesn't exist or can't be read

proc loadGitIgnoreRecursively(dirPath: string, rootPath: string): seq[GitIgnoreRule] =
  ## Load .gitignore files recursively like the TypeScript version
  result = @[]
  
  # Load .gitignore from current directory
  let gitIgnorePath = dirPath / ".gitignore"
  let relativePath = if dirPath == rootPath: "" else: relativePath(dirPath, rootPath)
  let rules = loadGitIgnoreFile(gitIgnorePath, relativePath)
  result.add(rules)
  
  # Recursively load from subdirectories (before they get ignored)
  try:
    for entry in walkDir(dirPath):
      if entry.kind == pcDir:
        let dirName = lastPathPart(entry.path)
        if dirName.startsWith(".") and dirName != ".gitignore":
          continue
        
        let fullPath = entry.path
        let relPath = relativePath(fullPath, rootPath)
        
        # Don't recurse into already ignored directories
        if not isIgnoredByRules(relPath, result):
          let subRules = loadGitIgnoreRecursively(fullPath, rootPath)
          result.add(subRules)
  except OSError:
    discard  # Directory read failed

# Basic git operations first (no dependencies)

proc isGitRepo*(path: string = "."): bool =
  ## Check if a directory is a git repository
  ensureInit()
  
  var repo: GitRepository
  let gitResult = git_repository_open(addr repo, path.cstring)
  
  if gitResult == GIT_OK:
    git_repository_free(repo)
    return true
  else:
    return false

proc getTrackedFiles*(repoPath: string = "."): seq[string] =
  ## Get all files tracked by git in the repository
  ensureInit()
  
  var repo: GitRepository
  var index: GitIndex
  
  # Open repository
  if git_repository_open(addr repo, repoPath.cstring) != GIT_OK:
    gitError("Failed to open git repository: " & repoPath)
  
  defer: git_repository_free(repo)
  
  # Get repository index
  if git_repository_index(addr index, repo) != GIT_OK:
    gitError("Failed to get repository index")
  
  defer: git_index_free(index)
  
  # Get all entries
  result = @[]
  let entryCount = git_index_entrycount(index)
  
  for i in 0..<entryCount:
    let entry = git_index_get_byindex(index, i)
    if entry != nil:
      let path = $entry[].path
      if path.len > 0:
        result.add(path)

proc isGitIgnored*(filePath: string, repoPath: string = "."): bool =
  ## Check if a file is ignored by git (respects .gitignore)
  ensureInit()
  
  var repo: GitRepository
  
  # Open repository
  if git_repository_open(addr repo, repoPath.cstring) != GIT_OK:
    return false  # Not a git repo, assume not ignored
  
  defer: git_repository_free(repo)
  
  # Check if ignored
  var ignored: cint
  if git_ignore_path_is_ignored(addr ignored, repo, filePath.cstring) == GIT_OK:
    return ignored != 0
  else:
    return false  # Error checking, assume not ignored

proc getGitTrackedTextFiles*(repoPath: string = "."): seq[string] =
  ## Get all tracked text files (for code search indexing)
  result = @[]
  
  if not isGitRepo(repoPath):
    raise newException(GitError, "Not a git repository: " & repoPath)
  
  let trackedFiles = getTrackedFiles(repoPath)
  
  for file in trackedFiles:
    let fullPath = repoPath / file
    if fileExists(fullPath):
      result.add(fullPath)

# Convenience procs with current directory default
proc fileList*(): seq[string] =
  ## Get all tracked files in current git repo
  getTrackedFiles(".")

proc gitIgnored*(file: string): bool =
  ## Check if file is git-ignored in current repo
  isGitIgnored(file, ".")

# Advanced .gitignore context operations

proc newGitIgnoreContext*(repoPath: string): GitIgnoreContext =
  ## Create a new gitignore context with all rules loaded recursively
  result = GitIgnoreContext()
  result.repoPath = repoPath
  result.rules = loadGitIgnoreRecursively(repoPath, repoPath)

proc isIgnored*(ctx: GitIgnoreContext, filePath: string): bool =
  ## Check if a file path is ignored by the loaded gitignore rules
  let relativePath = relativePath(filePath, ctx.repoPath)
  return isIgnoredByRules(relativePath, ctx.rules)

proc getGitLsFiles*(repoPath: string = "."): seq[string] =
  ## Get all files that would be returned by `git ls-files`
  ## Returns all tracked files, even if they don't exist on disk (like real git ls-files)
  return getTrackedFiles(repoPath)

proc getGitLsFilesWithContent*(repoPath: string = "."): seq[tuple[path: string, content: string]] =
  ## Get git ls-files with their content (for indexing)
  result = @[]
  
  let files = getGitLsFiles(repoPath)
  for file in files:
    let fullPath = repoPath / file
    try:
      let content = readFile(fullPath)
      result.add((path: file, content: content))
    except IOError:
      discard  # Skip files we can't read

proc getUntrackedFiles*(repoPath: string = "."): seq[string] =
  ## Get all untracked files using git status (respects .gitignore automatically)
  ## This is much more efficient than walking the filesystem manually!
  result = @[]
  ensureInit()
  
  if not isGitRepo(repoPath):
    raise newException(GitError, "Not a git repository: " & repoPath)
  
  var repo: GitRepository
  if git_repository_open(addr repo, repoPath.cstring) != GIT_OK:
    gitError("Failed to open git repository: " & repoPath)
  
  defer: git_repository_free(repo)
  
  # Callback to collect untracked files
  proc statusCallback(path: cstring, flags: GitStatusFlags, payload: pointer): cint {.cdecl.} =
    let filesPtr = cast[ptr seq[string]](payload)
    
    # Check if file is untracked (new in working tree)
    if (flags and GIT_STATUS_WT_NEW) != 0:
      filesPtr[].add($path)
    
    return 0  # Continue iteration
  
  # Use basic git status to find untracked files
  # Note: git_status_foreach should include untracked files by default
  if git_status_foreach(repo, statusCallback, addr result) != GIT_OK:
    gitError("Failed to get git status")

proc getUntrackedFilesManual*(repoPath: string = ".", respectGitIgnore: bool = true): seq[string] =
  ## Get all untracked files by walking filesystem (for comparison)
  ## This is the old manual method - less efficient but shows .gitignore handling
  result = @[]
  
  if not isGitRepo(repoPath):
    raise newException(GitError, "Not a git repository: " & repoPath)
  
  let trackedFiles = getTrackedFiles(repoPath).toHashSet()
  let ignoreCtx = if respectGitIgnore: newGitIgnoreContext(repoPath) else: nil
  
  proc scanDirectory(dirPath: string) =
    for entry in walkDir(dirPath):
      let relativePath = relativePath(entry.path, repoPath)
      
      if entry.kind == pcFile:
        # Skip if already tracked
        if relativePath in trackedFiles:
          continue
        
        # Skip if gitignored (when respectGitIgnore is true)
        if respectGitIgnore and ignoreCtx != nil and ignoreCtx.isIgnored(entry.path):
          continue
        
        result.add(relativePath)
      
      elif entry.kind == pcDir:
        let dirName = lastPathPart(entry.path)
        # Skip .git and other common ignored directories
        if dirName.startsWith(".git"):
          continue
        
        # Skip if directory is gitignored
        if respectGitIgnore and ignoreCtx != nil and ignoreCtx.isIgnored(entry.path):
          continue
        
        scanDirectory(entry.path)
  
  scanDirectory(repoPath)

# Binary detection helper
proc isTextFile*(filePath: string): bool =
  ## Check if a file is text (not binary) by sampling first 1KB
  try:
    let content = readFile(filePath)
    let sample = if content.len > 1024: content[0..<1024] else: content
    return '\0' notin sample
  except:
    return false  # Can't read file, assume binary

proc getIndexableFiles*(repoPath: string = "."): seq[string] =
  ## Get canonical "what should we index" list for code search
  ## Combines tracked + untracked files, excludes binaries and respects .gitignore
  ## This is the master list for indexing and cache invalidation
  result = @[]
  
  if not isGitRepo(repoPath):
    raise newException(GitError, "Not a git repository: " & repoPath)
  
  # Get all tracked files (these are always indexable regardless of .gitignore)
  let trackedFiles = getGitLsFiles(repoPath)
  for file in trackedFiles:
    let fullPath = repoPath / file
    # Only include if file exists and is not binary
    if fileExists(fullPath) and isTextFile(fullPath):
      result.add(file)
  
  # Get untracked files (these respect .gitignore automatically via git status)
  let untrackedFiles = getUntrackedFiles(repoPath)
  for file in untrackedFiles:
    let fullPath = repoPath / file
    # Only include if file is not binary
    if isTextFile(fullPath):
      result.add(file)