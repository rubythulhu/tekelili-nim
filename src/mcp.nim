##[
  Tekelili MCP Interface
  
  Clean interface that bridges to our beautiful ia SDK.
]##

import asyncdispatch, json
import ia
import server
import mcp/content

# Re-export what the commands need from ia
export McpServer, newStdioTransport

proc setup*(transport: ia.Transport): Future[McpServer] {.async.} =
  ## Set up a complete Tekelili MCP server using singleton
  mcpServer.transport = transport
  
  # Set up all namespaces with type-safe tools
  await content.setup(mcpServer)
  
  return mcpServer

# Main CLI entry point
when isMainModule:
  import os, strutils
  import commands/serve
  
  proc main() {.async.} =
    let args = commandLineParams()
    
    if args.len == 0:
      echo "Usage: tekelili [serve|stdio] [--port <port>]"
      quit(1)
    
    case args[0]:
    of "serve":
      await serveCommand(args)
    of "stdio":
      echo "🎭 Starting Tekelili STDIO mode..." 
      let transport = newStdioTransport()
      mcpServer.transport = transport
      await transport.serve proc(msg: JsonNode): Future[JsonNode] {.async, gcsafe.} =
        try:
          return await mcpServer.handle(msg)
        except Exception as e:
          echo "Error handling message: ", e.msg
          return %*{"error": "Internal server error"}
    else:
      echo "Unknown command: ", args[0]
      echo "Usage: tekelili [serve|stdio] [--port <port>]"
      quit(1)
  
  waitFor main()