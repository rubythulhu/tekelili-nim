##[
  MCP Transport Layer
  
  Provides stdio and HTTP transport implementations for MCP protocol.
  Based on Rust RMCP transport architecture.
]##

import asyncdispatch, json, strutils, options, streams
import types

type
  TransportError* = object of CatchableError

  Transport* = ref object of RootObj
    closed*: bool

  StdioTransport* = ref object of Transport
    input*: FileStream
    output*: FileStream

  # HTTP transport types (for future implementation)
  HttpTransport* = ref object of Transport
    port*: int
    host*: string

method send*(transport: Transport, message: JsonNode): Future[void] {.base, async, gcsafe.} =
  raise newException(TransportError, "send not implemented")

method receive*(transport: Transport): Future[JsonNode] {.base, async, gcsafe.} =
  raise newException(TransportError, "receive not implemented") 

method close*(transport: Transport): Future[void] {.base, async, gcsafe.} =
  transport.closed = true

# Stdio Transport Implementation
proc newStdioTransport*(): StdioTransport =
  result = StdioTransport()
  result.input = newFileStream(stdin)
  result.output = newFileStream(stdout)
  result.closed = false

method send*(transport: StdioTransport, message: JsonNode): Future[void] {.async.} =
  if transport.closed:
    raise newException(TransportError, "Transport is closed")
    
  let line = $message & "\n"
  transport.output.write(line)
  transport.output.flush()

method receive*(transport: StdioTransport): Future[JsonNode] {.async.} =
  if transport.closed:
    raise newException(TransportError, "Transport is closed")
    
  # Read line from stdin
  var line = ""
  try:
    line = transport.input.readLine()
  except IOError:
    # EOF or pipe closed
    transport.closed = true
    raise newException(TransportError, "Connection closed")
    
  if line.len == 0:
    transport.closed = true 
    raise newException(TransportError, "Connection closed")
    
  # Parse JSON
  try:
    result = parseJson(line)
  except JsonParsingError as e:
    raise newException(TransportError, "Invalid JSON: " & e.msg)

method close*(transport: StdioTransport): Future[void] {.async.} =
  if not transport.closed:
    transport.closed = true
    if not transport.input.isNil:
      transport.input.close()
    if not transport.output.isNil:
      transport.output.close()

# HTTP Transport (placeholder for future implementation)
proc newHttpTransport*(host: string = "127.0.0.1", port: int = 8080): HttpTransport =
  result = HttpTransport(host: host, port: port)
  result.closed = false

method send*(transport: HttpTransport, message: JsonNode): Future[void] {.async.} =
  # TODO: Implement HTTP streaming/SSE transport
  raise newException(TransportError, "HTTP transport not yet implemented")

method receive*(transport: HttpTransport): Future[JsonNode] {.async.} =
  # TODO: Implement HTTP streaming/SSE transport
  raise newException(TransportError, "HTTP transport not yet implemented")

# Utility functions
proc createJsonRpcRequest*(id: Option[JsonRpcId], `method`: string, params: Option[JsonNode] = none(JsonNode)): JsonNode =
  result = newJObject()
  result["jsonrpc"] = %"2.0"
  
  if id.isSome:
    case id.get.kind:
    of JString: result["id"] = %id.get.strVal
    of JInt: result["id"] = %id.get.intVal  
    of JNull: result["id"] = newJNull()
    else: discard
  
  result["method"] = %`method`
  
  if params.isSome:
    result["params"] = params.get

proc createJsonRpcResponse*(id: JsonRpcId, result_data: Option[JsonNode] = none(JsonNode), error: Option[JsonRpcError] = none(JsonRpcError)): JsonNode =
  result = newJObject()
  result["jsonrpc"] = %"2.0"
  
  case id.kind:
  of JString: result["id"] = %id.strVal
  of JInt: result["id"] = %id.intVal
  of JNull: result["id"] = newJNull()
  else: discard
  
  if result_data.isSome:
    result["result"] = result_data.get
  
  if error.isSome:
    let errorObj = newJObject()
    errorObj["code"] = %error.get.code
    errorObj["message"] = %error.get.message
    if error.get.data.isSome:
      errorObj["data"] = error.get.data.get
    result["error"] = errorObj

proc createJsonRpcNotification*(`method`: string, params: Option[JsonNode] = none(JsonNode)): JsonNode =
  result = newJObject()
  result["jsonrpc"] = %"2.0"
  result["method"] = %`method`
  
  if params.isSome:
    result["params"] = params.get