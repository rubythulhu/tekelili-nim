## Brain Backend Factory - Simple Runtime Selection
##
## Creates appropriate Brain instance with graceful fallback

import std/[asyncdispatch, strutils, sequtils]
import brain, sqlite/sqlite

# Always compile with PostgreSQL support - runtime errors will be handled gracefully
import pg/pg
const hasPostgreSQL* = true

proc createPostgreSQLBrain*(): Future[Brain] {.async.} =
  ## Create PostgreSQL brain - may throw if libpq not available
  let brain = newPgBrain()
  await brain.init()
  return brain

type
  BrainBackend* = enum
    bbSqlite = "sqlite"
    bbPostgreSQL = "postgresql"

proc availableBackends*(): seq[BrainBackend] =
  ## Get list of available brain backends
  result = @[bbSqlite]  # SQLite always available
  when hasPostgreSQL:
    result.add(bbPostgreSQL)

proc createBrain*(backend: BrainBackend = bbSqlite, sqlitePath: string = "tekelili-brain.db"): Future[Brain] {.async.} =
  ## Create brain with specified backend, fallback to SQLite on failure
  case backend:
    of bbSqlite:
      echo "🗄️ Using SQLite brain backend"
      result = await createSqliteBrain(sqlitePath)
    
    of bbPostgreSQL:
      when hasPostgreSQL:
        try:
          echo "🐘 Using PostgreSQL brain backend"
          result = await createPostgreSQLBrain()
        except:
          echo "📱 Falling back to SQLite backend"
          result = await createSqliteBrain(sqlitePath)
      else:
        echo "⚠️  PostgreSQL not compiled in, using SQLite"
        result = await createSqliteBrain(sqlitePath)

proc createBrainAuto*(preferPostgreSQL: bool = true, sqlitePath: string = "tekelili-brain.db"): Future[Brain] {.async.} =
  ## Automatically select best available backend
  let backends = availableBackends()
  echo "🧠 Available backends: ", backends.mapIt($it).join(", ")
  
  # Try PostgreSQL first if preferred and available
  if preferPostgreSQL and bbPostgreSQL in backends:
    try:
      result = await createBrain(bbPostgreSQL, sqlitePath)
      return
    except:
      discard  # Fall through to SQLite
  
  # Use SQLite as fallback
  result = await createBrain(bbSqlite, sqlitePath)