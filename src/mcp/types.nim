##[
  Model Context Protocol (MCP) Types
  
  Core type definitions for MCP protocol implementation.
  Based on specification: https://spec.modelcontextprotocol.io/specification/2024-11-05/
]##

import json, options

type
  # JSON-RPC 2.0 base types
  JsonRpcId* = object
    case kind*: JsonNodeKind
    of JString: strVal*: string
    of JInt: intVal*: int
    of JNull: discard
    else: discard

  JsonRpcRequest* = object
    jsonrpc*: string  # Always "2.0"
    id*: Option[JsonRpcId]
    `method`*: string
    params*: Option[JsonNode]

  JsonRpcResponse* = object
    jsonrpc*: string  # Always "2.0"
    id*: JsonRpcId
    result*: Option[JsonNode]
    error*: Option[JsonRpcError]

  JsonRpcError* = object
    code*: int
    message*: string
    data*: Option[JsonNode]

  JsonRpcNotification* = object
    jsonrpc*: string  # Always "2.0"
    `method`*: string
    params*: Option[JsonNode]

  # MCP Protocol Version
  ProtocolVersion* = enum
    V_2024_11_05 = "2024-11-05"

  # MCP Content types
  ContentType* = enum
    TextContent = "text"
    ImageContent = "image"
    ResourceContent = "resource"

  Content* = object
    case `type`*: ContentType
    of TextContent:
      text*: string
    of ImageContent:
      data*: string
      mimeType*: string
    of ResourceContent:
      resource*: ResourceReference

  ResourceReference* = object
    uri*: string
    `type`*: Option[string]

  # MCP Protocol Tool definitions (for protocol messages)
  McpTool* = object
    name*: string
    description*: Option[string]
    inputSchema*: JsonNode  # JSON Schema

  CallToolRequest* = object
    name*: string
    arguments*: Option[JsonNode]

  CallToolResult* = object
    content*: seq[Content]
    isError*: Option[bool]

  # Resource definitions
  Resource* = object
    uri*: string
    name*: string
    description*: Option[string]
    mimeType*: Option[string]

  ReadResourceRequest* = object
    uri*: string

  ReadResourceResult* = object
    contents*: seq[ResourceContents]

  ResourceContents* = object
    uri*: string
    mimeType*: Option[string]
    case `type`*: ContentType
    of TextContent:
      text*: string
    of ImageContent:
      data*: string
    else:
      discard

  # Server capabilities
  ServerCapabilities* = object
    experimental*: Option[JsonNode]
    logging*: Option[LoggingCapability]
    prompts*: Option[PromptsCapability]
    resources*: Option[ResourcesCapability]
    tools*: Option[ToolsCapability]

  LoggingCapability* = object
  PromptsCapability* = object
    listChanged*: Option[bool]
  ResourcesCapability* = object
    subscribe*: Option[bool] 
    listChanged*: Option[bool]
  ToolsCapability* = object
    listChanged*: Option[bool]

  # Initialize request/response
  ClientInfo* = object
    name*: string
    version*: string

  InitializeRequest* = object
    protocolVersion*: string
    capabilities*: ClientCapabilities
    clientInfo*: ClientInfo

  ClientCapabilities* = object
    experimental*: Option[JsonNode]
    roots*: Option[RootsCapability]
    sampling*: Option[SamplingCapability]

  RootsCapability* = object
    listChanged*: Option[bool]
  SamplingCapability* = object

  ServerInfo* = object
    name*: string
    version*: string

  InitializeResult* = object
    protocolVersion*: string
    capabilities*: ServerCapabilities
    serverInfo*: ServerInfo
    instructions*: Option[string]

  # List operations
  ListToolsResult* = object
    tools*: seq[McpTool]
    nextCursor*: Option[string]

  ListResourcesResult* = object
    resources*: seq[Resource]
    nextCursor*: Option[string]

  # Error codes (JSON-RPC and MCP specific)
  ErrorCode* = enum
    # In ascending numerical order (most negative first)
    ParseError = -32700
    InternalError = -32603
    InvalidParams = -32602
    MethodNotFound = -32601
    InvalidRequest = -32600
    # MCP-specific errors
    ToolNotFound = -32002
    ResourceNotFound = -32001

# Utility constructors
proc newTextContent*(text: string): Content =
  Content(`type`: TextContent, text: text)

proc newImageContent*(data: string, mimeType: string): Content =
  Content(`type`: ImageContent, data: data, mimeType: mimeType)

proc newJsonRpcError*(code: ErrorCode, message: string, data: Option[JsonNode] = none(JsonNode)): JsonRpcError =
  JsonRpcError(code: ord(code), message: message, data: data)

proc newCallToolResult*(content: seq[Content], isError: bool = false): CallToolResult =
  CallToolResult(content: content, isError: if isError: some(true) else: none(bool))

proc newServerCapabilities*(tools: bool = true, resources: bool = false, prompts: bool = false): ServerCapabilities =
  result = ServerCapabilities()
  if tools: result.tools = some(ToolsCapability())
  if resources: result.resources = some(ResourcesCapability())
  if prompts: result.prompts = some(PromptsCapability())