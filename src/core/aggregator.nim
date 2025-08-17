##[
  MCP Aggregator - External MCP server orchestration
  
  Manages external MCP servers as subprocesses and aggregates their tools
  into the main tool registry with proper namespacing.
]##

import asyncdispatch, json, osproc, streams, strutils, tables, times
# import mcp/protocol  # TODO: Update aggregator to use new MCP architecture

type
  # Temporary types to make aggregator compile - TODO: Update to new MCP architecture
  Tool* = object
    name*: string
    description*: string
  
  ToolRegistry* = object
    tools*: Table[string, Tool]
  
  ExternalServer* = ref object
    name: string
    command: string
    args: seq[string]
    process: Process
    input: Stream
    output: Stream
    running: bool
    tools: seq[Tool]  # Cached tool definitions

  McpAggregator* = ref object
    servers: Table[string, ExternalServer]
    registry: ToolRegistry

# Temporary constructors
proc newToolRegistry*(): ToolRegistry =
  result.tools = initTable[string, Tool]()

proc newMcpAggregator*(): McpAggregator =
  result = McpAggregator()
  result.servers = initTable[string, ExternalServer]()
  result.registry = newToolRegistry()

proc startExternalServer(server: ExternalServer, verbose: bool = true): Future[bool] {.async.} =
  ## Start an external MCP server subprocess
  try:
    if verbose:
      echo "🚀 Starting external MCP server: ", server.name
    
    server.process = startProcess(
      server.command,
      args = server.args,
      options = {poUsePath}  # Don't redirect stderr to stdout to avoid JSON parsing issues
    )
    
    server.input = server.process.inputStream
    server.output = server.process.outputStream
    server.running = true
    
    # Send initialize request
    let initRequest = %*{
      "jsonrpc": "2.0",
      "id": "init",
      "method": "initialize", 
      "params": {
        "protocolVersion": "2024-11-05",
        "capabilities": {},
        "clientInfo": {
          "name": "tekelili-aggregator",
          "version": "0.1.0"
        }
      }
    }
    
    server.input.writeLine($initRequest)
    server.input.flush()
    
    # Read initialize response (try multiple lines until we get valid JSON)
    var response: JsonNode
    var attempts = 0
    while attempts < 10:  # Max 10 attempts to avoid infinite loop
      let responseLine = server.output.readLine()
      try:
        response = parseJson(responseLine)
        break  # Successfully parsed JSON, exit loop
      except JsonParsingError:
        attempts += 1
        if attempts >= 10:
          if verbose:
            echo "❌ Failed to parse JSON from ", server.name, " after 10 attempts"
          return false
        continue  # Try next line
    
    if response.hasKey("result"):
      if verbose:
        echo "✅ ", server.name, " initialized successfully"
      return true
    else:
      if verbose:
        echo "❌ ", server.name, " initialization failed: ", response
      return false
      
  except Exception as e:
    if verbose:
      echo "❌ Failed to start ", server.name, ": ", e.msg
    server.running = false
    return false

proc loadServerTools(server: ExternalServer, verbose: bool = true): Future[void] {.async.} =
  ## Load tool definitions from external server
  try:
    let listRequest = %*{
      "jsonrpc": "2.0",
      "id": "list_tools",
      "method": "tools/list"
    }
    
    server.input.writeLine($listRequest)
    server.input.flush()
    
    # Read tool list response (try multiple lines until we get valid JSON)
    var response: JsonNode
    var attempts = 0
    while attempts < 10:  # Max 10 attempts to avoid infinite loop
      let responseLine = server.output.readLine()
      try:
        response = parseJson(responseLine)
        break  # Successfully parsed JSON, exit loop
      except JsonParsingError:
        attempts += 1
        if attempts >= 10:
          if verbose:
            echo "❌ Failed to parse tool list JSON from ", server.name, " after 10 attempts"
          return
        continue  # Try next line
    
    if response.hasKey("result") and response["result"].hasKey("tools"):
      server.tools = @[]
      let toolsArray = response["result"]["tools"]
      
      for toolDef in toolsArray:
        # Create proxy tool that forwards to external server
        let toolName = toolDef{"name"}.getStr()
        let toolDesc = toolDef{"description"}.getStr("")
        let inputSchema = toolDef{"inputSchema"}
        
        proc handler(args: JsonNode): Future[JsonNode] {.async, gcsafe.} =
          # Forward tool call to external server
          let callRequest = %*{
            "jsonrpc": "2.0",
            "id": "call_" & toolName,
            "method": "tools/call",
            "params": {
              "name": toolName,
              "arguments": args
            }
          }
          
          server.input.writeLine($callRequest)
          server.input.flush()
          
          let callResponseLine = server.output.readLine()
          let callResponse = parseJson(callResponseLine)
          
          if callResponse.hasKey("result"):
            return callResponse["result"]
          elif callResponse.hasKey("error"):
            raise newException(CatchableError, callResponse["error"]["message"].getStr())
          else:
            raise newException(CatchableError, "Invalid response from external server")
        
        let tool = newTool(
          name = toolName,
          description = toolDesc,
          input = inputSchema,
          output = %*{"type": "object", "description": "External tool response"},
          handler = handler
        )
        
        server.tools.add(tool)
      
      if verbose:
        echo "📦 Loaded ", server.tools.len, " tools from ", server.name
      
  except Exception as e:
    if verbose:
      echo "❌ Failed to load tools from ", server.name, ": ", e.msg

proc addExternalServer*(aggregator: McpAggregator, name: string, command: string, 
                       args: seq[string] = @[], verbose: bool = true): Future[bool] {.async.} =
  ## Add and start an external MCP server
  let server = ExternalServer(
    name: name,
    command: command,
    args: args,
    running: false,
    tools: @[]
  )
  
  if await server.startExternalServer(verbose):
    await server.loadServerTools(verbose)
    
    # Add tools to aggregator registry with namespace prefix
    for tool in server.tools:
      let namespacedTool = Tool(
        name: name & "__" & tool.name,
        description: "[" & name & "] " & tool.description,
        input: tool.input,
        output: tool.output,
        handler: tool.handler
      )
      aggregator.registry.registerTool(namespacedTool)
    
    aggregator.servers[name] = server
    if verbose:
      echo "🔗 ", name, " aggregated with ", server.tools.len, " tools"
    return true
  else:
    return false

proc getAggregatedRegistry*(aggregator: McpAggregator): ToolRegistry =
  ## Get the aggregated tool registry containing all external tools
  return aggregator.registry

proc stopAllServers*(aggregator: McpAggregator): Future[void] {.async.} =
  ## Stop all external servers
  for name, server in aggregator.servers.pairs:
    if server.running:
      echo "🛑 Stopping ", name
      server.process.kill()
      server.running = false