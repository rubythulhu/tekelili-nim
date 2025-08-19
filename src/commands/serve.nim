##[
  Serve Command - HTTP MCP Server

  Slim wrapper that starts HTTP transport and serves MCP using core/mcp_setup.
]##

import asyncdispatch, json, strutils
import ia
import ../server

proc serveCommand*(args: seq[string]): Future[void] {.async.} =
  # Parse serve-specific arguments
  var port = 24680  # default port
  var i = 1
  while i < args.len:
    if args[i] == "--port" and i + 1 < args.len:
      try:
        port = parseInt(args[i + 1])
        i += 2
      except ValueError:
        echo "❌ Invalid port number: ", args[i + 1]
        quit(1)
    else:
      i += 1
  echo "🎭 Starting Tekelili HTTP MCP Server on port ", port

  let transport = newAsyncHttpTransport(port = port)

  # Use singleton server but reset initialization state per HTTP session
  let server = mcpServer

  # HTTP transport serves by calling our message processor
  await transport.serve proc(msg: JsonNode): Future[JsonNode] {.async, gcsafe.} =
    try:
      # For HTTP transport, allow re-initialization per session
      # by temporarily resetting the server state for initialize requests
      let wasInitialized = server.initialized
      if msg.hasKey("method") and msg["method"].getStr() == "initialize":
        server.initialized = false
      
      let response = await server.handle(msg)
      
      # If initialize failed, restore the previous state
      if msg.hasKey("method") and msg["method"].getStr() == "initialize":
        if response.hasKey("error"):
          server.initialized = wasInitialized
          
      return response
    except Exception as e:
      echo "Error handling message: ", e.msg
      return %*{"error": "Internal server error"}
