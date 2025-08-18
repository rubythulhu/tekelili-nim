##[
  Tekelili MCP Interface
  
  Clean interface that bridges to our beautiful ia SDK.
]##

import asyncdispatch, json
import ia
import setup
import mcp/setup as mcpsetup

# Re-export what the commands need
export Transport, McpServer, newStdioTransport, newHttpTransport

proc setup*(transport: Transport): Future[McpServer] {.async.} =
  ## Set up a complete Tekelili MCP server
  return await setupTekelili("tekelili", "0.1.0", transport)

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
      let server = newMcpServer("tekelili", "0.1.0", nil)
      await mcpsetup.setupAllMcp(server)
      await transport.serve proc(msg: JsonNode): Future[JsonNode] {.async, gcsafe.} =
        try:
          return await server.handle(msg)
        except Exception as e:
          echo "Error handling message: ", e.msg
          return %*{"error": "Internal server error"}
    else:
      echo "Unknown command: ", args[0]
      echo "Usage: tekelili [serve|stdio] [--port <port>]"
      quit(1)
  
  waitFor main()