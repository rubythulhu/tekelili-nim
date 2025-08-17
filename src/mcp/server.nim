##[
  MCP Server Implementation - Idiomatic Nim API
  
  Clean, idiomatic Nim implementation of MCP protocol with Event-based
  registration and automatic envelope handling.
]##

import asyncdispatch, json, options, tables, strutils, logging, macros
import types, transport

# Export asyncdispatch for template users
export asyncdispatch

type
  Handler* = proc(args: JsonNode): Future[JsonNode] {.async, gcsafe.}
  
  EventKind* = enum 
    toolEvent, promptEvent, resourceEvent, completion, notification,
    listTools, listPrompts, listResources
    
  Event* = ref object
    case kind*: EventKind
    of toolEvent: discard 
    of promptEvent: discard
    of resourceEvent: 
      uri*: string
    else: discard
    name*: string
    description*: string 
    input*: JsonNode      # Input schema
    output*: JsonNode     # Output schema  
    handler*: Handler
  
  McpServer* = ref object
    transport*: Transport
    info*: ServerInfo
    events*: Table[string, Event]
    initialized*: bool
    running*: bool
    instructions*: Option[string]

# Envelope handling templates
template withEnvelope(payload: JsonNode, requestId: JsonNode = nil): JsonNode =
  let envelope = newJObject()
  envelope["jsonrpc"] = %"2.0"
  if not requestId.isNil:
    envelope["id"] = requestId
  envelope["result"] = payload
  envelope

template withErrorEnvelope(code: int, message: string, requestId: JsonNode = nil): JsonNode =
  let envelope = newJObject()
  envelope["jsonrpc"] = %"2.0"
  if not requestId.isNil:
    envelope["id"] = requestId
  let error = newJObject()
  error["code"] = %code
  error["message"] = %message
  envelope["error"] = error
  envelope

proc parseEnvelope(msg: JsonNode): tuple[kind: string, requestId: JsonNode, name: string, payload: JsonNode] =
  let methodName = msg{"method"}.getStr()
  let requestId = msg{"id"}
  let params = msg{"params"}
  
  # Extract event name from method and params
  var name = ""
  var payload = newJObject()
  
  case methodName:
  of "tools/call":
    name = params{"name"}.getStr()
    payload = if params.hasKey("arguments"): params["arguments"] else: newJObject()
  of "prompts/get":
    name = params{"name"}.getStr() 
    payload = if params.hasKey("arguments"): params["arguments"] else: newJObject()
  of "resources/read":
    name = params{"uri"}.getStr()
    payload = params
  of "completion/complete":
    let refInfo = params{"ref"}
    name = refInfo{"name"}.getStr()
    payload = params
  else:
    name = methodName
    payload = if not params.isNil: params else: newJObject()
  
  result = (methodName, requestId, name, payload)

# Core McpServer constructor
proc newMcpServer*(name: string, version: string, transport: Transport, instructions: string = ""): McpServer =
  result = McpServer()
  result.transport = transport
  result.info = ServerInfo(name: name, version: version)
  result.events = initTable[string, Event]()
  result.initialized = false
  result.running = false
  result.instructions = if instructions == "": none(string) else: some(instructions)

# Event registration
method register*(server: McpServer, event: Event): McpServer {.base.} =
  server.events[event.name] = event
  server

method registerTool*(server: McpServer, name: string, description: string, 
                     inputSchema: JsonNode, handler: Handler): McpServer {.base.} =
  let event = Event(
    kind: toolEvent,
    name: name,
    description: description,
    input: inputSchema,
    handler: handler
  )
  server.register(event)

method registerPrompt*(server: McpServer, name: string, description: string,
                       arguments: JsonNode, handler: Handler): McpServer {.base.} =
  let event = Event(
    kind: promptEvent,
    name: name,
    description: description,
    input: arguments,
    handler: handler
  )
  server.register(event)

method registerResource*(server: McpServer, uri: string, name: string, description: string,
                         handler: Handler): McpServer {.base.} =
  let event = Event(
    kind: resourceEvent,
    name: name,
    description: description,
    uri: uri,
    handler: handler
  )
  # For resources, store by URI since that's how they're looked up
  server.events[uri] = event
  server

# Core message handling
method handle*(server: McpServer, request: JsonNode): Future[JsonNode] {.async, base, gcsafe.} =
  try:
    let (methodKind, requestId, name, payload) = parseEnvelope(request)
    
    case methodKind:
    of "initialize":
      server.initialized = true
      let initResult = %*{
        "protocolVersion": "2024-11-05",
        "capabilities": {
          "tools": {},
          "resources": {},
          "prompts": {}
        },
        "serverInfo": {
          "name": server.info.name,
          "version": server.info.version
        }
      }
      if server.instructions.isSome:
        initResult["instructions"] = %server.instructions.get
      return withEnvelope(initResult, requestId)
    
    of "tools/list":
      var toolsList = newJArray()
      for eventName, event in server.events.pairs:
        if event.kind == toolEvent:
          toolsList.add(%*{
            "name": event.name,
            "description": event.description,
            "inputSchema": event.input
          })
      return withEnvelope(%*{"tools": toolsList}, requestId)
    
    of "prompts/list":
      var promptsList = newJArray()
      for eventName, event in server.events.pairs:
        if event.kind == promptEvent:
          promptsList.add(%*{
            "name": event.name,
            "description": event.description,
            "arguments": event.input
          })
      return withEnvelope(%*{"prompts": promptsList}, requestId)
    
    of "resources/list":
      var resourcesList = newJArray()
      for eventName, event in server.events.pairs:
        if event.kind == resourceEvent:
          resourcesList.add(%*{
            "uri": event.uri,
            "name": event.name,
            "description": event.description
          })
      return withEnvelope(%*{"resources": resourcesList}, requestId)
    
    of "tools/call", "prompts/get", "resources/read":
      # Look up the specific event handler
      if server.events.hasKey(name):
        let event = server.events[name]
        let result = await event.handler(payload)
        return withEnvelope(result, requestId)
      else:
        return withErrorEnvelope(-32601, "Event not found: " & name, requestId)
    
    of "completion/complete":
      # Handle completion requests - for now return empty
      return withEnvelope(%*{
        "completion": {
          "values": [],
          "total": 0,
          "hasMore": false
        }
      }, requestId)
    
    else:
      return withErrorEnvelope(-32601, "Method not found: " & methodKind, requestId)
      
  except Exception as e:
    return withErrorEnvelope(-32603, "Internal error: " & e.msg, request{"id"})

# Main serve loop
method serve*(server: McpServer): Future[void] {.async, base, gcsafe.} =
  server.running = true
  info("Starting MCP Server: " & server.info.name)
  
  try:
    while server.running and not server.transport.closed:
      try:
        let message = await server.transport.receive()
        let response = await server.handle(message)
        
        # Only send response if message had an ID (not a notification)
        if message.hasKey("id"):
          await server.transport.send(response)
          
      except TransportError as e:
        if "closed" in e.msg.toLower():
          info("Transport closed, shutting down server")
          break
        else:
          logging.error("Transport error: " & e.msg)
          break
      except Exception as e:
        logging.error("Unexpected error: " & e.msg)
        break
        
  finally:
    server.running = false
    await server.transport.close()
    info("MCP Server stopped")

# Beautiful API Extension
# Note: Context type should be available when using these templates
template tool*(server: McpServer, toolName: string, toolDescription: string, body: untyped): untyped =
  ## Beautiful tool registration with clean syntax
  ##
  ## Usage:
  ## sv.tool "ping", "Test connectivity":
  ##   proc(ctx: Context, params: PingParams): PingResponse =
  ##     PingResponse(reply: "pong: " & params.message)
  
  block:
    # The body should be the proc directly
    let userProc = body
    
    # Wrap the user's proc in MCP JsonNode handling  
    proc handler(args: JsonNode): Future[JsonNode] {.async, gcsafe.} =
      # TODO: Add proper JSON <-> type conversion using `userProc`
      # For now, just return a placeholder
      return %*{"todo": "implement type conversion for user proc"}
    
    # Register with the basic Event system
    let event = Event(
      kind: toolEvent,
      name: toolName,
      description: toolDescription,
      input: newJObject(),
      output: newJObject(),
      handler: handler
    )
    
    discard server.register(event)

template resource*(server: McpServer, resourceUri: string, resourceDescription: string, body: untyped): untyped =
  ## Beautiful resource registration with clean syntax
  ##
  ## Usage:
  ## sv.resource "ia://config", "Configuration data":
  ##   proc(ctx: Context): string =
  ##     "config data"
  
  block:
    # The body should be the proc directly
    let userProc = body
    
    # Wrap the user's proc in MCP JsonNode handling
    proc handler(args: JsonNode): Future[JsonNode] {.async, gcsafe.} =
      # TODO: Add proper JSON <-> type conversion using `userProc`
      # For now, just return a placeholder
      return %*{"todo": "implement type conversion for user proc"}
    
    # Register with the basic Event system
    let event = Event(
      kind: resourceEvent,
      name: resourceUri,
      description: resourceDescription,
      uri: resourceUri,
      input: newJObject(),
      output: newJObject(),
      handler: handler
    )
    
    discard server.register(event)

template prompt*(server: McpServer, promptName: string, promptDescription: string, body: untyped): untyped =
  ## Beautiful prompt registration with clean syntax
  ##
  ## Usage:
  ## sv.prompt "summarize", "Summarize text content":
  ##   proc(ctx: Context, params: JsonNode): string =
  ##     "summary text"
  
  block:
    # The body should be the proc directly
    let userProc = body
    
    # Wrap the user's proc in MCP JsonNode handling
    proc handler(args: JsonNode): Future[JsonNode] {.async, gcsafe.} =
      # TODO: Add proper JSON <-> type conversion using `userProc`
      # For now, just return a placeholder  
      return %*{"todo": "implement type conversion for user proc"}
    
    # Register with the basic Event system
    let event = Event(
      kind: promptEvent,
      name: promptName,
      description: promptDescription,
      input: newJObject(),
      output: newJObject(),
      handler: handler
    )
    
    discard server.register(event)

method stop*(server: McpServer): Future[void] {.async, base.} =
  server.running = false
  await server.transport.close()

# Legacy compatibility stubs (will be removed)
type
  ServerBuilder* = ref object
    server*: McpServer

proc newServerBuilder*(name: string, version: string): ServerBuilder =
  result = ServerBuilder()
  result.server = newMcpServer(name, version, nil)

proc build*(builder: ServerBuilder, transport: Transport): McpServer =
  builder.server.transport = transport
  builder.server