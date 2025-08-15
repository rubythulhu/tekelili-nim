##[
  Core MCP Server Wrapper
  
  Thin wrapper around McpServer that sets up all Tekelili tools,
  resources, and prompts using the clean Event-based API.
]##

import asyncdispatch, json, tables, options
import mcp/protocol/src/mcp/server, mcp/protocol/src/mcp/transport, mcp/protocol/src/mcp/types
import tools, ../brain/agent_tools, ../brain/resource_tools

export McpServer, Handler, Event, EventKind

# Create a fully configured Tekelili MCP server
proc createTekeliliMcpServer*(transport: Transport, srcidxMode: string = "embedded", 
                              workDir: string = ".", verbose: bool = false): Future[McpServer] {.async.} =
  
  let server = newMcpServer("tekelili", "0.1.0", transport, 
                            "Tekelili Unified Agent Platform - Nim Implementation with streaming sessions")
  
  if verbose:
    echo "🎭 Setting up Tekelili MCP Server"
  
  # Register core tools
  server.registerTool("ping", "Test connectivity with optional message", %*{
    "type": "object",
    "properties": {
      "message": {
        "type": "string",
        "description": "Optional message to echo back",
        "default": "pong"
      }
    }
  }, proc(args: JsonNode): Future[JsonNode] {.async, gcsafe.} =
    let message = args{"message"}.getStr("pong")
    return %*{
      "content": [{
        "type": "text",
        "text": "🏓 " & message & " (from Tekelili MCP Server)"
      }]
    })
  
  server.registerTool("version", "Get Tekelili version information", %*{
    "type": "object",
    "properties": {},
    "additionalProperties": false
  }, proc(args: JsonNode): Future[JsonNode] {.async, gcsafe.} =
    return %*{
      "content": [{
        "type": "text", 
        "text": "Tekelili v0.1.0 (Nim MCP Server)"
      }]
    })
  
  # Register sample prompts
  let samplePrompts = getSamplePrompts()
  for name, promptData in samplePrompts.pairs:
    server.registerPrompt(name, promptData["description"].getStr(), 
                          promptData["arguments"], 
                          proc(args: JsonNode): Future[JsonNode] {.async, gcsafe.} =
                            return await promptHandler(name, args))
  
  # Register brain tools (agent management, etc.)
  if verbose:
    echo "🧠 Adding brain tools (agents, resources, etc.)"
  
  # TODO: Add brain agent tools, resource tools, etc. here
  # This is where we'd integrate the existing agent_tools.nim functionality
  
  if verbose:
    echo "✅ Tekelili MCP Server configured successfully"
  
  return server