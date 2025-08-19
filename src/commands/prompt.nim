##[
  Prompt Commands - Direct prompt execution without HTTP/MCP protocol
  
  Implements:
  - tekelili prompt list: Show all available prompts with schemas
  - tekelili prompt get: Generate a prompt directly with JSON args
]##

import asyncdispatch, json, strutils, tables
import ia
import ../server

proc promptListCommand*(srcidxMode: string = "embedded") {.async.} =
  ## Implements `tekelili prompt list` command
  echo "🎭 Available Tekelili Prompts:\n"
  
  # Use singleton server
  let server = mcpServer
  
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
  
  # Get prompts list via MCP
  let promptsListRequest = %*{
    "jsonrpc": "2.0",
    "id": 1,
    "method": "prompts/list"
  }
  
  let response = await server.handle(promptsListRequest)
  if response.hasKey("error"):
    echo "❌ Failed to get prompts: " & response["error"]["message"].getStr()
    return
  
  let prompts = response["result"]["prompts"]
  if prompts.len == 0:
    echo "No prompts registered."
    return
  
  # The MCP prompts/list returns an array of prompt objects
  for prompt in prompts:
    let name = prompt["name"].getStr("")
    let description = prompt["description"].getStr("")
    
    echo "🎪 " & name
    echo "   " & description
    echo "   Arguments:"
    
    if prompt.hasKey("arguments") and prompt["arguments"].len > 0:
      let args = prompt["arguments"]
      for argName, argSchema in args.pairs:
        let required = if prompt.hasKey("required") and argName in prompt["required"]: " (required)" else: " (optional)"
        let argType = argSchema{"type"}.getStr("string")
        let argDesc = argSchema{"description"}.getStr("")
        echo "     - " & argName & required & " (" & argType & "): " & argDesc
    else:
      echo "     (no arguments)"
    echo ""

proc promptGetCommand*(promptName: string, rawJson: string, srcidxMode: string = "embedded") {.async.} =
  ## Implements `tekelili prompt get <name> --raw <json>` command
  echo "🎭 Generating prompt: " & promptName
  echo "📝 Arguments: " & rawJson
  echo ""
  
  # Use singleton server
  let server = mcpServer
  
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
  
  try:
    let args = parseJson(rawJson)
    
    # Create MCP prompts/get request
    let promptGetRequest = %*{
      "jsonrpc": "2.0",
      "id": 1,
      "method": "prompts/get",
      "params": {
        "name": promptName,
        "arguments": args
      }
    }
    
    let response = await server.handle(promptGetRequest)
    
    if response.hasKey("error"):
      echo "❌ Failed to get prompt: " & response["error"]["message"].getStr()
      return
    
    let result = response["result"]
    
    echo "✅ Generated Prompt:"
    echo ""
    echo "Description: " & result{"description"}.getStr("")
    echo ""
    echo "Messages:"
    let messages = result{"messages"}
    if messages.kind == JArray:
      for idx in 0..<messages.len():
        let message = messages[idx]
        let role = message{"role"}.getStr("")
        let content = message{"content"}{"text"}.getStr("")
        echo "  [" & role & "] " & content
        if idx < messages.len() - 1:
          echo ""
    
  except JsonParsingError as e:
    echo "❌ JSON Error: " & e.msg
    quit(1)
  except Exception as e:
    echo "❌ Prompt Error: " & e.msg
    quit(1)