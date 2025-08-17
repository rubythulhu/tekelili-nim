##[
  Tekelili MCP Interface
  
  Clean interface that bridges to our beautiful ia SDK.
]##

import asyncdispatch
import ia
import setup
import mcp/server as mcpserver

# Re-export what the commands need
export Transport, McpServer, newStdioTransport, newHttpTransport

proc setup*(transport: Transport): Future[McpServer] {.async.} =
  ## Set up a complete Tekelili MCP server
  return setupTekelili("tekelili", "0.1.0", transport)

# Main CLI entry point
when isMainModule:
  import os
  
  proc main() {.async.} =
    let args = commandLineParams()
    
    if args.len == 0:
      echo "Usage: tekelili [serve|stdio]"
      quit(1)
    
    case args[0]:
    of "serve":
      echo "🎭 Starting Tekelili HTTP server..."
      let transport = newHttpTransport("0.0.0.0", 24608)
      let server = await setup(transport)
      await mcpserver.serve(server)
    of "stdio":
      echo "🎭 Starting Tekelili STDIO mode..." 
      let transport = newStdioTransport()
      let server = await setup(transport)
      await mcpserver.serve(server)
    else:
      echo "Unknown command: ", args[0]
      echo "Usage: tekelili [serve|stdio]"
      quit(1)
  
  waitFor main()