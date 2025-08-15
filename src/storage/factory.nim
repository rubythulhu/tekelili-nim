##[
  Storage Factory - Creates storage backends from configuration
  
  Supports different storage backends:
  - git: Git-based storage with dual-file system
  - memory: In-memory storage for testing
  - sqlite: SQLite-based storage (future)
  - postgres: PostgreSQL-based storage (future)
]##

import asyncdispatch, json, options, strutils
import storage_interface, git

type
  StorageType* = enum
    stGit, stMemory, stSqlite, stPostgres

  StorageConfig* = object
    storageType*: StorageType
    config*: JsonNode

proc parseStorageType*(typeStr: string): StorageType =
  case typeStr.toLower():
  of "git": stGit
  of "memory": stMemory  
  of "sqlite": stSqlite
  of "postgres": stPostgres
  else:
    raise newException(ValueError, "Unknown storage type: " & typeStr)

proc createStorage*(storageType: StorageType): Storage =
  case storageType:
  of stGit:
    result = cast[Storage](newGitStorage())
  of stMemory:
    raise newException(CatchableError, "Memory storage not implemented yet")
  of stSqlite:
    raise newException(CatchableError, "SQLite storage not implemented yet") 
  of stPostgres:
    raise newException(CatchableError, "PostgreSQL storage not implemented yet")

proc createStorage*(config: StorageConfig): Future[Storage] {.async.} =
  result = createStorage(config.storageType)
  await result.initialize(config.config)