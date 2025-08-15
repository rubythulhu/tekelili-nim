##[
  Tekelili MCP - Pure Nim Model Context Protocol Implementation
  
  A lightweight, pure Nim implementation of the Model Context Protocol (MCP)
  with support for stdio and HTTP transports.
  
  Based on the official MCP specification: https://spec.modelcontextprotocol.io/specification/2024-11-05/
  
  Example usage:
  
  ```nim
  import mcp/protocol
  
  proc myTool(args: JsonNode): Future[CallToolResult] {.async.} =
    let message = args{"message"}.getStr("Hello, World!")
    return newCallToolResult(@[newTextContent(message)])
  
  let server = newServerBuilder("my-server", "1.0.0")
    .withInstructions("A simple example MCP server")
    .withTool("say_hello", "Says hello with optional message", %*{
      "type": "object",
      "properties": {
        "message": {"type": "string", "description": "Optional message"}
      }
    }, myTool)
    .build(newStdioTransport())
  
  waitFor server.serve()
  ```
]##

import asyncdispatch, json, options, logging

# Re-export public API
import mcp/types
export types
import mcp/transport  
export transport
import mcp/server
export server
import mcp/tools
export tools

# Convenience re-exports for common types
export JsonNode, JsonRpcId, JsonRpcRequest, JsonRpcResponse, JsonRpcError
export Content, McpTool, CallToolResult, Resource
export ServerCapabilities, ServerInfo, InitializeResult
export Transport, StdioTransport, HttpTransport
export McpServer, Handler, Event, EventKind
export Tool, ToolRegistry  # Our new tool system
export newTextContent, newImageContent, newJsonRpcError, newCallToolResult, newServerCapabilities
export newStdioTransport, newHttpTransport
export newServerBuilder, newMcpServer
export newToolRegistry, newTool  # Our new tool constructors

# Utility functions for JSON schemas
proc simpleTextSchema*(): JsonNode =
  ## Creates a simple JSON schema for text input
  %*{
    "type": "object",
    "properties": {
      "text": {
        "type": "string",
        "description": "Text input"
      }
    },
    "required": ["text"]
  }

proc noArgsSchema*(): JsonNode =
  ## Creates an empty JSON schema for tools that take no arguments
  %*{
    "type": "object",
    "properties": {},
    "additionalProperties": false
  }

# When run directly, show example usage
when isMainModule:
  
  proc exampleTool(args: JsonNode): Future[CallToolResult] {.async.} =
    let message = args{"message"}.getStr("Hello from Tekelili MCP!")
    return newCallToolResult(@[newTextContent(message)])
  
  proc exampleResource(uri: string): Future[ReadResourceResult] {.async.} =
    case uri:
    of "tekelili://info":
      result = ReadResourceResult(
        contents: @[ResourceContents(
          uri: uri,
          `type`: TextContent,
          text: "Tekelili MCP Server - Pure Nim implementation"
        )]
      )
    else:
      raise newException(CatchableError, "Resource not found: " & uri)
  
  proc main() {.async.} =
    # Set up logging
    let logger = newConsoleLogger(levelThreshold = lvlInfo)
    addHandler(logger)
    
    info("Starting Tekelili MCP example server")
    
    let server = newServerBuilder("tekelili-mcp-example", "0.1.0")
      .withInstructions("An example MCP server built with Tekelili MCP (Pure Nim)")
      .withTool("say_hello", "Says hello with optional custom message", %*{
        "type": "object",
        "properties": {
          "message": {
            "type": "string",
            "description": "Optional custom message to display"
          }
        }
      }, exampleTool)
      .withResource("tekelili://info", "server-info", 
                   some("Information about this MCP server"), exampleResource)
      .build(newStdioTransport())
    
    await server.serve()
  
  waitFor main()