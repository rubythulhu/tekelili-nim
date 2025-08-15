##[
  Tekelili - Unified Agent Platform CLI
  
  Main entry point for the Tekelili platform providing:
  - Tool management: list, call, test tools directly
  - Server mode: HTTP + MCP unified server
  - Future: project management, agent workflows, etc.
]##

import std/[os, strutils, strformat, asyncdispatch]
import commands/[tool, serve, stdio, prompt, bridge]

proc showHelp() =
  echo """
Tekelili - Unified Agent Platform

USAGE:
  tekelili <command> [options]

COMMANDS:
  tool list [--srcidx-mode MODE]                    List all available tools
  tool call <name> --raw <json> [--srcidx-mode MODE]  Call a tool with JSON arguments
  prompt list [--srcidx-mode MODE]                  List all available prompts
  prompt get <name> --raw <json> [--srcidx-mode MODE]  Generate a prompt with JSON arguments
  serve [--port PORT] [--srcidx-mode MODE]          Start HTTP + MCP server (default port: 24680)
  stdio [-v/--verbose] [--srcidx-mode MODE]         Start standalone MCP server over stdio
  bridge [URL] [-v/--verbose]                      Bridge stdio MCP to HTTP server
  help                                              Show this help

OPTIONS:
  --srcidx-mode MODE    srcidx integration mode: embedded | aggregated | disabled (default: embedded)
  -v, --verbose         Enable verbose output

EXAMPLES:
  tekelili tool list --srcidx-mode=aggregated
  tekelili tool call ping --raw '{"message": "hello"}'
  tekelili prompt list
  tekelili prompt get fusion --raw '{"character1": "cthulhu", "character2": "ford-prefect"}'
  tekelili serve --port 24680 --srcidx-mode=embedded
  tekelili stdio --verbose --srcidx-mode=embedded
  tekelili bridge                                   # Bridge to localhost:24680/mcp
  tekelili bridge http://remote:8080/mcp --verbose  # Bridge to remote server
"""

proc parseSrcidxMode(args: seq[string]): string =
  ## Parse --srcidx-mode parameter from command line arguments
  for i in 0..<args.len:
    if args[i].startsWith("--srcidx-mode="):
      return args[i][14..^1]  # Extract value after "="
    elif args[i] == "--srcidx-mode" and i + 1 < args.len:
      return args[i + 1]
  return "embedded"  # Default value

proc parseVerbose(args: seq[string]): bool =
  ## Parse verbose flags from command line arguments
  for arg in args:
    if arg == "-v" or arg == "--verbose":
      return true
  return false

proc main() {.async.} =
  var args = commandLineParams()
  
  if args.len == 0:
    showHelp()
    return
    
  let command = args[0]
  let srcidxMode = parseSrcidxMode(args)
  let verbose = parseVerbose(args)
  
  case command:
  of "tool":
    if args.len < 2:
      echo "Error: tool subcommand required"
      echo "Usage: tekelili tool <list|call> ..."
      quit(1)
    
    let subcommand = args[1]
    case subcommand:
    of "list":
      await toolListCommand(srcidxMode)
    of "call":
      if args.len < 3:
        echo "Error: tool name required"
        echo "Usage: tekelili tool call <name> --raw <json>"
        quit(1)
      
      let toolName = args[2]
      var rawJson = "{}"
      
      # Parse --raw argument
      for i in 3..<args.len:
        if args[i] == "--raw" and i + 1 < args.len:
          rawJson = args[i + 1]
          break
      
      await toolCallCommand(toolName, rawJson, srcidxMode)
    else:
      echo "Error: unknown tool subcommand: " & subcommand
      quit(1)
      
  of "prompt":
    if args.len < 2:
      echo "Error: prompt subcommand required"
      echo "Usage: tekelili prompt <list|get> ..."
      quit(1)
    
    let subcommand = args[1]
    case subcommand:
    of "list":
      await promptListCommand(srcidxMode)
    of "get":
      if args.len < 3:
        echo "Error: prompt name required"
        echo "Usage: tekelili prompt get <name> --raw <json>"
        quit(1)
      
      let promptName = args[2]
      var rawJson = "{}"
      
      # Parse --raw argument
      for i in 3..<args.len:
        if args[i] == "--raw" and i + 1 < args.len:
          rawJson = args[i + 1]
          break
      
      await promptGetCommand(promptName, rawJson, srcidxMode)
    else:
      echo "Error: unknown prompt subcommand: " & subcommand
      quit(1)
      
  of "serve":
    var port = 24680
    
    # Parse --port argument  
    for i in 1..<args.len:
      if args[i] == "--port" and i + 1 < args.len:
        try:
          port = parseInt(args[i + 1])
        except ValueError:
          echo "Error: invalid port number"
          quit(1)
        break
    
    await serveCommand(port)
  
  of "stdio":
    await stdioCommand(srcidxMode, verbose)
  
  of "bridge":
    var url = ""
    
    # Parse URL argument (first non-flag argument after "bridge")
    for i in 1..<args.len:
      if not args[i].startsWith("-") and not args[i].startsWith("--") and args[i] != "bridge":
        url = args[i]
        break
    
    await bridgeCommand(url, verbose)
      
  of "help", "--help", "-h":
    showHelp()
    
  else:
    echo "Error: unknown command: " & command
    showHelp()
    quit(1)

when isMainModule:
  waitFor main()