##[
  Stdio Command - Pure MCP over stdio
  
  Slim wrapper that starts stdio transport and serves MCP.
]##

import asyncdispatch, json
import ia
import ../mcp/setup

proc stdioCommand*(srcidxMode: string = "embedded", verbose: bool = false): Future[void] {.async.} =
  echo "🎭 Starting Tekelili Stdio MCP Server..."
  
  let transport = newStdioTransport()
  let server = newMcpServer("tekelili", "0.1.0", nil)
  await setupAllMcp(server)
  
  # Start serving via transport
  await transport.serve proc(msg: JsonNode): Future[JsonNode] {.async, gcsafe.} =
    try:
      return await server.handle(msg)
    except Exception as e:
      echo "Error handling message: ", e.msg
      return %*{"error": "Internal server error"}