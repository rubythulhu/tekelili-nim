##[
  Clean Tekelili MCP Setup
  
  Sets up MCP server using the beautiful ia SDK and our clean tools.
]##

import asyncdispatch
import ia
import mcp/setup

proc setupTekelili*(name: string = "tekelili", version: string = "0.1.0", 
                   transport: Transport): Future[McpServer] {.async.} =
  ## Create and configure a complete MCP server with all Tekelili capabilities
  
  let server = newMcpServer(name, version, transport)
  
  # Register all our MCP components
  await setupAllMcp(server)
  
  return server