##[
  Context - Beautiful MCP Request Context
  
  Provides clean access to MCP envelope metadata, session info,
  and response helpers without JsonNode hell.
]##

import json, options, tables

type
  Context* = ref object
    sessionId*: Option[string]
    requestId*: Option[JsonNode]
    warnings*: seq[string]
    debugs*: seq[string]
    metadata*: Table[string, JsonNode]

proc newContext*(sessionId: string = "", requestId: JsonNode = nil): Context =
  result = Context()
  result.sessionId = if sessionId == "": none(string) else: some(sessionId)
  result.requestId = if requestId.isNil: none(JsonNode) else: some(requestId)
  result.warnings = @[]
  result.debugs = @[]
  result.metadata = initTable[string, JsonNode]()

proc warn*(ctx: Context, message: string) =
  ## Add a warning to be included in the response
  ctx.warnings.add(message)

proc debug*(ctx: Context, message: string) =
  ## Add debug info to be included in the response
  ctx.debugs.add(message)

proc setMeta*(ctx: Context, key: string, value: JsonNode) =
  ## Set metadata for the response
  ctx.metadata[key] = value

proc getMeta*(ctx: Context, key: string): Option[JsonNode] =
  ## Get metadata from the context
  if ctx.metadata.hasKey(key):
    some(ctx.metadata[key])
  else:
    none(JsonNode)