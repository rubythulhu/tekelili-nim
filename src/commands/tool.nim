##[
  Tool Commands - Direct tool execution without HTTP/MCP protocol
  
  Implements:
  - tekelili tool list: Show all available tools with schemas
  - tekelili tool call: Execute a tool directly with JSON args
]##

import asyncdispatch, json, strutils, os
import ../core/tools
import mcp/protocol/mcp

proc toolListCommand*(srcidxMode: string = "embedded") {.async.} =
  ## Implements `tekelili tool list` command
  echo "🔧 Available Tekelili Tools:\n"
  
  let registry = await createFullToolRegistry(srcidxMode, ".", verbose = true)
  let tools = registry.listTools()
  
  if tools.len == 0:
    echo "No tools registered."
    return
  
  for tool in tools:
    echo "📦 " & tool.name
    echo "   " & tool.description
    echo "   Input:  " & $tool.input
    echo "   Output: " & $tool.output
    echo ""

proc toolCallCommand*(toolName: string, rawJson: string, srcidxMode: string = "embedded") {.async.} =
  ## Implements `tekelili tool call <name> --raw <json>` command
  echo "🚀 Calling tool: " & toolName
  echo "📝 Arguments: " & rawJson
  echo ""
  
  let registry = await createFullToolRegistry(srcidxMode, ".", verbose = true)
  
  if not registry.hasTool(toolName):
    echo "❌ Error: Tool '" & toolName & "' not found"
    echo ""
    echo "Available tools:"
    let names = registry.getToolNames()
    for name in names:
      echo "  - " & name
    quit(1)
  
  try:
    let args = parseJson(rawJson)
    let result = waitFor registry.callTool(toolName, args)
    
    echo "✅ Result:"
    echo result.pretty()
    
  except JsonParsingError as e:
    echo "❌ JSON Error: " & e.msg
    quit(1)
  except Exception as e:
    echo "❌ Tool Error: " & e.msg
    quit(1)