##[
  Tekelili Configuration System
  
  Loads and parses TOML and JSON configuration files with validation,
  supporting configurable storage backends (PostgreSQL, SQLite, Git).
  
  TOML is the preferred format, with JSON as fallback.
]##

import json, options, os, strutils
import relaxed_json
when not defined(js):
  import parsetoml

type
  StorageType* = enum
    stPostgreSQL = "pg"
    stSQLite = "sqlite" 
    stGit = "git"

  PostgreSQLConfig* = object
    database*: string
    host*: string
    port*: int
    username*: Option[string]
    password*: Option[string]

  SQLiteConfig* = object
    path*: string
    busyTimeout*: int
    enableWAL*: bool

  GitConfig* = object
    mode*: string  # "bare" or "embedded"
    path*: string
    onChange*: Option[string]  # "auto-commit", "auto-stage", "none"

  StorageConfig* = object
    storageType*: StorageType
    pg*: Option[PostgreSQLConfig]
    sqlite*: Option[SQLiteConfig]
    git*: Option[GitConfig]

  SearchConfig* = object
    enabled*: bool
    batchSize*: int
    tfIdfPersistence*: bool

  TekeliliConfig* = object
    rootDir*: Option[string]
    storage*: StorageConfig
    search*: SearchConfig
    tmpdir*: Option[string]

proc getDefaultStorageDirectory*(): string =
  ## Get default storage directory based on OS
  let home = getHomeDir()
  when defined(windows):
    result = getEnv("APPDATA", home / "AppData" / "Roaming") / "tekelili"
  else:
    result = home / ".config" / "tekelili"

proc parseStorageType(typeStr: string): StorageType =
  case typeStr:
  of "pg": stPostgreSQL
  of "sqlite": stSQLite
  of "git": stGit
  else:
    raise newException(ValueError, "Unknown storage type: " & typeStr)

proc parseStorageConfig(storageNode: JsonNode): StorageConfig =
  if not storageNode.hasKey("type"):
    raise newException(ValueError, "Storage config missing 'type' field")
  
  let typeStr = storageNode["type"].getStr()
  result.storageType = parseStorageType(typeStr)
  
  case result.storageType:
  of stPostgreSQL:
    if storageNode.hasKey("pg"):
      let pgNode = storageNode["pg"]
      result.pg = some(PostgreSQLConfig(
        database: pgNode.getOrDefault("database").getStr("tekelili-dev"),
        host: pgNode.getOrDefault("host").getStr("localhost"),
        port: pgNode.getOrDefault("port").getInt(5432),
        username: if pgNode.hasKey("username"): some(pgNode["username"].getStr()) else: none(string),
        password: if pgNode.hasKey("password"): some(pgNode["password"].getStr()) else: none(string)
      ))
    else:
      # Default PostgreSQL config
      result.pg = some(PostgreSQLConfig(
        database: "tekelili-dev",
        host: "localhost", 
        port: 5432,
        username: none(string),
        password: none(string)
      ))
  
  of stSQLite:
    if storageNode.hasKey("sqlite"):
      let sqliteNode = storageNode["sqlite"]
      result.sqlite = some(SQLiteConfig(
        path: sqliteNode.getOrDefault("path").getStr(getDefaultStorageDirectory() / "db.sqlite"),
        busyTimeout: sqliteNode.getOrDefault("busyTimeout").getInt(5000),
        enableWAL: sqliteNode.getOrDefault("enableWAL").getBool(true)
      ))
    else:
      # Default SQLite config
      result.sqlite = some(SQLiteConfig(
        path: getDefaultStorageDirectory() / "db.sqlite",
        busyTimeout: 5000,
        enableWAL: true
      ))
  
  of stGit:
    if storageNode.hasKey("git"):
      let gitNode = storageNode["git"]
      result.git = some(GitConfig(
        mode: gitNode.getOrDefault("mode").getStr("embedded"),
        path: gitNode.getOrDefault("path").getStr("."),
        onChange: if gitNode.hasKey("on_change"): some(gitNode["on_change"].getStr()) else: none(string)
      ))
    else:
      # Default Git config
      result.git = some(GitConfig(
        mode: "embedded",
        path: ".",
        onChange: none(string)
      ))

proc parseSearchConfig(searchNode: JsonNode): SearchConfig =
  result.enabled = searchNode.getOrDefault("enabled").getBool(true)
  result.batchSize = searchNode.getOrDefault("batch_size").getInt(100)
  result.tfIdfPersistence = searchNode.getOrDefault("tfidf_persistence").getBool(true)

proc getDefaultConfig*(): TekeliliConfig =
  ## Get default configuration
  TekeliliConfig(
    rootDir: none(string),
    storage: StorageConfig(
      storageType: stSQLite,
      sqlite: some(SQLiteConfig(
        path: getDefaultStorageDirectory() / "db.sqlite",
        busyTimeout: 5000,
        enableWAL: true
      ))
    ),
    search: SearchConfig(
      enabled: true,
      batchSize: 100,
      tfIdfPersistence: true
    ),
    tmpdir: none(string)
  )

proc findConfigFile*(providedPath: Option[string] = none(string)): Option[string] =
  ## Find configuration file by scanning up the filesystem tree
  if providedPath.isSome:
    let path = providedPath.get()
    if fileExists(path):
      return some(path)
    else:
      raise newException(IOError, "Provided config file not found: " & path)
  
  # Start from current directory and scan upward
  var currentDir = getCurrentDir()
  let homeDir = getHomeDir()
  
  while true:
    # Check for .tekelili/tekelili.toml in current directory (preferred)
    let tekeliliToml = currentDir / ".tekelili" / "tekelili.toml"
    if fileExists(tekeliliToml):
      return some(tekeliliToml)
    
    # Check for tekelili.toml in current directory (preferred)
    let rootToml = currentDir / "tekelili.toml"
    if fileExists(rootToml):
      return some(rootToml)
    
    # Check for .tekelili/tekelili.json in current directory (fallback)
    let tekeliliJson = currentDir / ".tekelili" / "tekelili.json"
    if fileExists(tekeliliJson):
      return some(tekeliliJson)
    
    # Check for tekelili.json in current directory (fallback)
    let rootJson = currentDir / "tekelili.json"
    if fileExists(rootJson):
      return some(rootJson)
    
    # Stop if we've reached the home directory
    if currentDir == homeDir:
      break
    
    # Move up one directory
    let parentDir = parentDir(currentDir)
    if parentDir == currentDir:
      break  # Reached filesystem root
    currentDir = parentDir
  
  # Check user config directory (prefer TOML)
  let userToml = getDefaultStorageDirectory() / "tekelili.toml"
  if fileExists(userToml):
    return some(userToml)
  
  let userJson = getDefaultStorageDirectory() / "tekelili.json"
  if fileExists(userJson):
    return some(userJson)
  
  return none(string)

when not defined(js):
  proc tomlToJson(value: parsetoml.TomlValueRef): JsonNode =
    ## Convert TOML value to JsonNode
    case value.kind:
    of parsetoml.TomlValueKind.String:
      return newJString(value.stringVal)
    of parsetoml.TomlValueKind.Int:
      return newJInt(value.intVal)
    of parsetoml.TomlValueKind.Float:
      return newJFloat(value.floatVal)
    of parsetoml.TomlValueKind.Bool:
      return newJBool(value.boolVal)
    of parsetoml.TomlValueKind.Table:
      let obj = newJObject()
      for key, val in value.tableVal:
        obj[key] = tomlToJson(val)
      return obj
    of parsetoml.TomlValueKind.Array:
      let arr = newJArray()
      for item in value.arrayVal:
        arr.add(tomlToJson(item))
      return arr
    else:
      return newJNull()

proc parseTomlConfig(content: string): JsonNode =
  ## Parse TOML content and convert to JsonNode for unified processing
  when not defined(js):
    let tomlTable = parsetoml.parseString(content)
    return tomlToJson(tomlTable)
  else:
    raise newException(ValueError, "TOML parsing not supported in JS mode")

proc loadConfig*(configPath: Option[string] = none(string)): TekeliliConfig =
  ## Load and validate configuration from TOML or JSON
  let foundConfigPath = findConfigFile(configPath)
  
  if foundConfigPath.isNone:
    return getDefaultConfig()  # Use defaults if no config found
  
  let configFile = foundConfigPath.get()
  let content = readFile(configFile)
  
  # Determine format by file extension
  let parsed = if configFile.endsWith(".toml"):
    parseTomlConfig(content)
  else:
    parseRelaxedJson(content)
  
  # Parse storage config (required)
  if not parsed.hasKey("storage"):
    raise newException(ValueError, "Config missing required 'storage' section")
  
  result.storage = parseStorageConfig(parsed["storage"])
  
  # Parse search config (optional)
  if parsed.hasKey("search"):
    result.search = parseSearchConfig(parsed["search"])
  else:
    result.search = SearchConfig(enabled: true, batchSize: 100, tfIdfPersistence: true)
  
  # Parse other optional fields
  if parsed.hasKey("root_dir"):
    result.rootDir = some(parsed["root_dir"].getStr())
  
  if parsed.hasKey("tmpdir"):
    result.tmpdir = some(parsed["tmpdir"].getStr())

proc createExampleConfig*(): string =
  ## Create example TOML config file content
  let defaultPath = getDefaultStorageDirectory() / "db.sqlite"
  result = """# Tekelili Configuration
# Storage backend settings
[storage]
type = "sqlite"

[storage.sqlite]
path = """ & "\"" & defaultPath & "\"" & """
busyTimeout = 5000
enableWAL = true

# Or use Git storage (embedded in current repo):
# [storage]
# type = "git"
# [storage.git]
# mode = "embedded"
# path = "."
# on_change = "auto-stage"

# Or use PostgreSQL:
# [storage]
# type = "pg" 
# [storage.pg]
# database = "tekelili-dev"
# host = "localhost"
# port = 5432
# username = "your_user"
# password = "your_password"

# Search configuration (optional - defaults to enabled)
[search]
enabled = true
batch_size = 100
tfidf_persistence = true
"""

proc createExampleJsonConfig*(): string =
  ## Create example JSON config file content (relaxed format with comments)
  let defaultPath = getDefaultStorageDirectory() / "db.sqlite"
  result = """{
  // Tekelili Configuration - JSON format with comments and trailing commas!
  // TOML is still preferred, but this works great too
  "storage": {
    "type": "sqlite", // or "pg" or "git"
    "sqlite": {
      "path": """ & "\"" & defaultPath.replace("\\", "\\\\") & "\"" & """,
      "busyTimeout": 5000,
      "enableWAL": true, // trailing comma is fine!
    }
  },
  "search": {
    "enabled": true,
    "batch_size": 100,
    "tfidf_persistence": true, // another trailing comma
  }, // and another one at the object level
}"""