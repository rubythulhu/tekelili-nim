##[
  Prompt Commands - Direct prompt execution without HTTP/MCP protocol
  
  Implements:
  - tekelili prompt list: Show all available prompts with schemas
  - tekelili prompt get: Generate a prompt directly with JSON args
]##

import asyncdispatch, json, strutils, os
import ../core/tools
import mcp/protocol/mcp

proc promptListCommand*(srcidxMode: string = "embedded") {.async.} =
  ## Implements `tekelili prompt list` command
  echo "🎭 Available Tekelili Prompts:\n"
  
  let prompts = getSamplePrompts()
  
  if prompts.len == 0:
    echo "No prompts registered."
    return
  
  for promptName, promptData in prompts.pairs:
    echo "🎪 " & promptName
    echo "   " & promptData{"description"}.getStr("")
    echo "   Arguments:"
    let args = promptData{"arguments"}
    if args.kind == JArray and args.len > 0:
      for arg in args:
        let argName = arg{"name"}.getStr("")
        let argDesc = arg{"description"}.getStr("")
        let required = arg{"required"}.getBool(false)
        let defaultVal = if arg.hasKey("default"): arg{"default"}.getStr("") else: ""
        
        let requiredText = if required: " (required)" else: " (optional)"
        let defaultText = if defaultVal != "": " [default: " & defaultVal & "]" else: ""
        echo "     - " & argName & requiredText & defaultText & ": " & argDesc
    else:
      echo "     (no arguments)"
    echo ""

proc promptGetCommand*(promptName: string, rawJson: string, srcidxMode: string = "embedded") {.async.} =
  ## Implements `tekelili prompt get <name> --raw <json>` command
  echo "🎭 Generating prompt: " & promptName
  echo "📝 Arguments: " & rawJson
  echo ""
  
  let prompts = getSamplePrompts()
  
  if not prompts.hasKey(promptName):
    echo "❌ Error: Prompt '" & promptName & "' not found"
    echo ""
    echo "Available prompts:"
    for name, _ in prompts.pairs:
      echo "  - " & name
    quit(1)
  
  try:
    let args = parseJson(rawJson)
    let result = await promptHandler(promptName, args)
    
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