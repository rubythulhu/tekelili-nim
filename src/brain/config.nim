## Brain Configuration
##
## Simple brain factory for content pack storage

import std/asyncdispatch
import brain
import pg/pg

proc createBrain*(): Future[Brain] {.async.} =
  ## Create brain with PostgreSQL backend on localhost
  let brain = newPgBrain()
  await brain.init()
  return brain