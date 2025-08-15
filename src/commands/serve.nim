##[
  Serve Command - HTTP MCP Server

  Slim wrapper that starts HTTP transport and serves MCP.
]##

import asyncdispatch, json
import ../mcp, ../mcp/http
import mcp/protocol/src/mcp/server

proc serveCommand*(port: int = 24680): Future[void] {.async.} =
  echo "🎭 Starting Tekelili HTTP MCP Server on port ", port

  let transport = newTekeliliHttpTransport port
  let server = await setup transport

  # HTTP transport serves by calling our message processor
  await transport.serve proc(msg: JsonNode): Future[JsonNode] {.async, gcsafe.} =
    try:
      # Process the message directly using server's handle method
      return await server.handleMessage(msg)
    except Exception as e:
      echo "Error handling message: ", e.msg
      return %*{"error": "Internal server error"}
