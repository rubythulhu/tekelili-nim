##[
  Storage Interface - Common interface for all storage backends
  
  Defines the standard storage interface that all backends must implement.
]##

import asyncdispatch, json, options, times

type
  StoredEntity* = object
    id*: string
    entityType*: string
    pack*: Option[string]
    createdAt*: DateTime
    updatedAt*: DateTime
    data*: JsonNode

  Storage* = ref object of RootObj
    ## Base storage interface

# Core CRUD operations
method initialize*(storage: Storage, config: JsonNode): Future[void] {.async, base.} =
  raise newException(CatchableError, "initialize not implemented")

method create*(storage: Storage, entityType: string, id: string, data: JsonNode, 
              content: Option[string] = none(string), pack: Option[string] = none(string)): Future[void] {.async, base.} =
  raise newException(CatchableError, "create not implemented")

method read*(storage: Storage, entityType: string, id: string): Future[tuple[entity: StoredEntity, content: Option[string]]] {.async, base.} =
  raise newException(CatchableError, "read not implemented")

method update*(storage: Storage, entityType: string, id: string, data: JsonNode, 
              content: Option[string] = none(string)): Future[void] {.async, base.} =
  raise newException(CatchableError, "update not implemented")

method delete*(storage: Storage, entityType: string, id: string): Future[void] {.async, base.} =
  raise newException(CatchableError, "delete not implemented")

method list*(storage: Storage, entityType: string): Future[seq[string]] {.async, base.} =
  raise newException(CatchableError, "list not implemented")

method search*(storage: Storage, entityType: string, query: string): Future[seq[tuple[entity: StoredEntity, content: Option[string]]]] {.async, base.} =
  raise newException(CatchableError, "search not implemented")

method exists*(storage: Storage, entityType: string, id: string): Future[bool] {.async, base.} =
  raise newException(CatchableError, "exists not implemented")

method close*(storage: Storage): Future[void] {.async, base.} =
  raise newException(CatchableError, "close not implemented")