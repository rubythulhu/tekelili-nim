##[
  Bridge Command - Stdio to HTTP Bridge
  
  Slim wrapper that bridges stdio MCP to HTTP server.
]##

import asyncdispatch
# import ../mcp/bridge

proc bridgeCommand*(url: string = "http://localhost:24680", verbose: bool = false): Future[void] {.async.} =
  echo "🌉 Bridge command temporarily disabled - needs forwardToHttp implementation"