##[
  Tekelili MCP Setup
  
  Central setup point for all MCP server functionality.
  Registers all tools, resources, and prompts in one place.
]##

import asyncdispatch, json
import mcp/server, mcp/transport
import brain/resource_tools, core/tools

export McpServer, Transport, Handler, serve

# Now that handle is exported, we can call it properly
proc handleMessage*(server: McpServer, msg: JsonNode): Future[JsonNode] {.async, gcsafe.} =
  return await server.handle(msg)

# Forward declarations
proc registerAgentTools(server: McpServer): Future[void] {.async.}
proc registerKnowledgeTools(server: McpServer): Future[void] {.async.}
proc registerResourceTools(server: McpServer): Future[void] {.async.}

proc registerTools(server: McpServer): Future[void] {.async.} =
  # Core tools
  discard server.registerTool("ping", "Test connectivity", %*{
    "type": "object",
    "properties": {
      "message": {"type": "string", "description": "Message to echo"}
    }
  }, proc(args: JsonNode): Future[JsonNode] {.async, gcsafe.} =
    let msg = args{"message"}.getStr("pong")
    return %*{
      "content": [{"type": "text", "text": "🏓 " & msg}]
    })
  
  discard server.registerTool("version", "Get version info", %*{
    "type": "object", "properties": {}
  }, proc(args: JsonNode): Future[JsonNode] {.async, gcsafe.} =
    return %*{
      "content": [{"type": "text", "text": "Tekelili v0.1.0"}]
    })
  
  # Register prompts
  let prompts = getSamplePrompts()
  for name, data in prompts.pairs:
    discard server.registerPrompt(name, data["description"].getStr(), 
                                  data["arguments"],
                                  proc(args: JsonNode): Future[JsonNode] {.async, gcsafe.} =
                                    return await promptHandler(name, args))
  
  # Register specialized tool groups
  await registerAgentTools(server)
  await registerKnowledgeTools(server) 
  await registerResourceTools(server)

proc setup*(transport: Transport): Future[McpServer] {.async.} =
  let server = newMcpServer("tekelili", "0.1.0", transport, 
                           "Tekelili Unified Agent Platform")
  
  await registerTools(server)
  return server

# Implement forward declarations
proc registerResourceTools(server: McpServer): Future[void] {.async.} =
  # TODO: Add tekelili:// resource handlers
  await setupTekeliliResources(server)

proc registerAgentTools(server: McpServer): Future[void] {.async.} =
  # TODO: Add brain agent management tools
  discard

proc registerKnowledgeTools(server: McpServer): Future[void] {.async.} =
  # TODO: Add knowledge/search tools 
  discard