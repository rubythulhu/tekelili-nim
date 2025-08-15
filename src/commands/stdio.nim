##[
  Stdio Command - Pure MCP over stdio
  
  Slim wrapper that starts stdio transport and serves MCP.
]##

import asyncdispatch
import ../mcp
import mcp/transport

proc stdioCommand*(srcidxMode: string = "embedded", verbose: bool = false): Future[void] {.async.} =
  echo "🎭 Starting Tekelili Stdio MCP Server..."
  
  let transport = newStdioTransport()
  let server = await setup transport
  
  # Now that handle* is exported, we can serve properly
  await server.serve()