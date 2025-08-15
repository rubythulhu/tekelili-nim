##[
  Serve Command - HTTP MCP Server

  Slim wrapper that starts HTTP transport and serves MCP.
]##

import asyncdispatch, json
import ../mcp
import mcp/transport

proc serveCommand*(port: int = 24680): Future[void] {.async.} =
  echo "🎭 Starting Tekelili HTTP MCP Server on port ", port

  let transport = newHttpTransport("127.0.0.1", port)
  let server = await setup transport

  # Start the MCP server
  await server.serve()
