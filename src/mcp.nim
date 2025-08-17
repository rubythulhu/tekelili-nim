##[
  Tekelili MCP Interface
  
  Clean interface that bridges to our beautiful ia SDK.
]##

import asyncdispatch
import ../../ia/src/ia
import setup

# Re-export what the commands need
export Transport, McpServer, newStdioTransport, newHttpTransport

proc setup*(transport: Transport): Future[McpServer] {.async.} =
  ## Set up a complete Tekelili MCP server
  return setupTekelili("tekelili", "0.1.0", transport)