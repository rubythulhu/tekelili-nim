##[
  Tool Commands - Direct tool execution via MCP
  
  Implements:
  - tekelili tool list: Show all available tools 
  - tekelili tool call: Execute a tool directly with JSON args
]##

import asyncdispatch, json, strutils
import ia
import ../mcp/setup

proc toolListCommand*(srcidxMode: string = "embedded") {.async.} =
  ## List all available MCP tools
  echo "🔧 Available Tekelili MCP Tools:\n"
  
  # Create a minimal MCP server to get tool list
  let transport = newStdioTransport()
  let server = newMcpServer("tekelili", "1.0.0", transport)
  
  # Initialize server first
  let initRequest = %*{
    "jsonrpc": "2.0",
    "id": 0,
    "method": "initialize",
    "params": {
      "protocolVersion": "2024-11-05",
      "capabilities": {}
    }
  }
  
  let initResponse = await server.handle(initRequest)
  if initResponse.hasKey("error"):
    echo "❌ Failed to initialize server: " & initResponse["error"]["message"].getStr()
    return
  
  # Set up tools
  await setupAllMcp(server)
  
  # List tools by calling the MCP tools/list method directly
  try:
    let toolsListRequest = %*{
      "jsonrpc": "2.0",
      "id": 1,
      "method": "tools/list"
    }
    
    let response = await server.handle(toolsListRequest)
    
    if response.hasKey("result") and response["result"].hasKey("tools"):
      let tools = response["result"]["tools"]
      
      if tools.len == 0:
        echo "No tools registered."
        return
      
      for tool in tools:
        echo "📦 " & tool["name"].getStr()
        echo "   " & tool["description"].getStr()
        if tool.hasKey("inputSchema"):
          echo "   Input:  " & $tool["inputSchema"]
        echo ""
    else:
      echo "❌ Failed to get tools list: " & $response
  except Exception as e:
    echo "❌ Error listing tools: " & e.msg

proc toolCallCommand*(toolName: string, rawJson: string, srcidxMode: string = "embedded") {.async.} =
  ## Execute an MCP tool directly
  echo "🚀 Calling tool: " & toolName
  echo "📝 Arguments: " & rawJson
  echo ""
  
  # Create a minimal MCP server
  let transport = newStdioTransport()
  let server = newMcpServer("tekelili", "1.0.0", transport)
  
  # Initialize server first
  let initRequest = %*{
    "jsonrpc": "2.0",
    "id": 0,
    "method": "initialize",
    "params": {
      "protocolVersion": "2024-11-05",
      "capabilities": {}
    }
  }
  
  let initResponse = await server.handle(initRequest)
  if initResponse.hasKey("error"):
    echo "❌ Failed to initialize server: " & initResponse["error"]["message"].getStr()
    return
  
  # Set up tools
  await setupAllMcp(server)
  
  try:
    let args = parseJson(rawJson)
    
    # Create MCP tools/call request
    let toolCallRequest = %*{
      "jsonrpc": "2.0",
      "id": 1,
      "method": "tools/call",
      "params": {
        "name": toolName,
        "arguments": args
      }
    }
    
    let response = await server.handle(toolCallRequest)
    
    if response.hasKey("result"):
      echo "✅ Result:"
      echo response["result"].pretty()
    elif response.hasKey("error"):
      echo "❌ Tool Error: " & response["error"]["message"].getStr()
      quit(1)
    else:
      echo "❌ Unexpected response: " & $response
      quit(1)
    
  except JsonParsingError as e:
    echo "❌ JSON Error: " & e.msg
    quit(1)
  except Exception as e:
    echo "❌ Tool Error: " & e.msg
    quit(1)