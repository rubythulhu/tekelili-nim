## Brain Configuration
##
## Configurable brain factory supporting multiple storage backends

import std/asyncdispatch, std/options
import brain
import pg/pg
import sqlite/sqlite
import ../core/config

proc createBrain*(config: Option[TekeliliConfig] = none(TekeliliConfig)): Future[Brain] {.async.} =
  ## Create brain with configured storage backend
  let tekeliliConfig = if config.isSome: config.get() else: loadConfig()
  
  case tekeliliConfig.storage.storageType:
  of stPostgreSQL:
    let brain = newPgBrain()
    await brain.init()
    return brain
  
  of stSQLite:
    let brain = newSqliteBrain()
    await brain.init()
    return brain
  
  of stGit:
    # For now, fall back to SQLite when git storage is selected for brain
    # TODO: Implement git-based brain storage
    let brain = newSqliteBrain()
    await brain.init()
    return brain