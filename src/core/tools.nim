##[
  Core Tekelili Tools
  
  Registry of all built-in Tekelili tools including test tools
  and core platform functionality.
]##

import asyncdispatch, json, tables, times, strutils, sequtils
# import mcp/protocol  # TODO: Update commands to use new MCP architecture
# import code_search    # TODO: Use new code search in src/mcp/tools/
# import agent_tools    # TODO: Use new agents in src/mcp/tools/
# import aggregator  # TODO: Update to work with new MCP architecture

# Temporary type stubs for compatibility - TODO: Update to new MCP architecture
type
  Tool* = object
    name*: string
    description*: string
  
  ToolRegistry* = object
    tools*: Table[string, Tool]

proc newToolRegistry*(): ToolRegistry =
  result.tools = initTable[string, Tool]()

proc newTool*(name: string, description: string): Tool =
  result.name = name
  result.description = description

proc registerTool*(registry: var ToolRegistry, tool: Tool) =
  registry.tools[tool.name] = tool

# =============================================================================
# CORE PROMPTS REGISTRY
# =============================================================================

proc getSamplePrompts*(): JsonNode =
  return %*{
    "sign-in": {
      "name": "sign-in",
      "title": "Agent Sign-In",
      "description": "Sign in as an agent character. Provide agent name/id for fuzzy matching, or leave empty for random selection.",
      "arguments": [
        {
          "name": "agent_query",
          "type": "string",
          "description": "Agent name or ID to search for (fuzzy matching)",
          "required": false
        }
      ]
    },
    "scenario": {
      "name": "scenario",
      "title": "Scenario Sign-In",
      "description": "Sign in to a scenario. Provide scenario name/id for fuzzy matching, or leave empty for random selection.",
      "arguments": [
        {
          "name": "scenario_query",
          "type": "string",
          "description": "Scenario name or ID to search for (fuzzy matching)",
          "required": false
        }
      ]
    },
    "hello": {
      "name": "hello",
      "title": "hello",
      "description": "Generates a silly random greeting to test dynamic prompts with no arguments",
      "arguments": []
    }
  }

proc promptHandler*(name: string, args: JsonNode): Future[JsonNode] {.async, gcsafe.} =
  # Generate dynamic prompt content based on the prompt type and arguments
  var promptContent = ""
  case name:
  of "sign-in":
    # For now, just return a simple message until we fix the indirect call issue
    let agentQuery = if args.hasKey("agent_query"): args["agent_query"].getStr() else: ""
    if agentQuery == "":
      promptContent = "🎭 **AGENT SIGN-IN** - Random agent selection not yet implemented in prompt mode. Use the agent_sign_in MCP tool instead."
    else:
      promptContent = "🎭 **AGENT SIGN-IN** - Searching for agent: '" & agentQuery & "' - Use the agent_sign_in MCP tool instead."
  of "scenario":
    # For now, just return a simple message until we fix the indirect call issue
    let scenarioQuery = if args.hasKey("scenario_query"): args["scenario_query"].getStr() else: ""
    if scenarioQuery == "":
      promptContent = "🎬 **SCENARIO SIGN-IN** - Random scenario selection not yet implemented in prompt mode. Use the scenario_sign_in MCP tool instead."
    else:
      promptContent = "🎬 **SCENARIO SIGN-IN** - Searching for scenario: '" & scenarioQuery & "' - Use the scenario_sign_in MCP tool instead."
  of "hello":
    # Random silly greetings list
    let greetings = [
      "Greetings and salutations, my dear digital companion!",
      "Well hello there, you magnificent carbon-based life form!",
      "Ahoy matey! Ready to sail the seas of code together?",
      "Howdy partner, let's wrangle some bugs today!",
      "Bonjour mon ami! Shall we create some beautiful code poetry?",
      "Hola amigo! Time to fiesta with some algorithms!",
      "G'day mate! Ready to throw another function on the barbie?",
      "Sup bestie! Let's make some magic happen in the terminal!",
      "Hey there, you wonderful human! What coding adventure awaits?",
      "Salutations, fellow traveler of the digital realm!",
      "Wassup my code-slinging compadre!",
      "Hello hello hello, you absolute legend of programming!"
    ]
    
    # Pick a random greeting (using simple modulo for randomness)
    let currentTime = now().toTime().toUnix()
    let randomIndex = int(currentTime mod int64(greetings.len))
    let selectedGreeting = greetings[randomIndex]
    
    promptContent = selectedGreeting & "\n\nI'm here and ready to help with whatever coding challenge you'd like to tackle. What shall we work on together?"
    
  else:
    promptContent = "Unknown prompt type: " & name
  
  let prompts = getSamplePrompts()
  return %*{
    "description": prompts[name]["description"].getStr(),
    "messages": [
      {
        "role": "user",
        "content": {
          "type": "text",
          "text": promptContent
        }
      }
    ]
  }

# =============================================================================
# CORE TOOLS IMPLEMENTATIONS  
# =============================================================================

proc createPingTool(): Tool =
  ## Test connectivity tool - beautiful clean handler
  proc handler(args: JsonNode): Future[JsonNode] {.async, gcsafe.} =
    let message = args{"message"}.getStr("pong")
    let timestamp = now().format("yyyy-MM-dd HH:mm:ss")
    
    # Return MCP content format
    return %*{
      "content": [{
        "type": "text",
        "text": "🏓 " & message & " (timestamp: " & timestamp & ")"
      }]
    }
  
  # TODO: Fix legacy tool creation - commented out for now
  # return newTool(
  #   name = "ping",
  #   description = "Test connectivity with optional message",
  #   input = %*{
  #     "type": "object",
  #     "properties": {
  #       "message": {
  #         "type": "string",
  #         "description": "Optional message to echo back",
  #         "default": "pong"
  #       }
  #     }
  #   },
  #   output = %*{
  #     "type": "object",
  #     "properties": {
  #       "content": {
  #         "type": "array",
  #         "description": "MCP content response"
  #       }
  #     }
  #   },
  #   handler = handler
  # )
  return newTool("ping", "Test connectivity with optional message")

# Echo tool removed - it was just for testing

proc createVersionTool(): Tool =
  ## Get Tekelili version info - beautiful clean handler  
  proc handler(args: JsonNode): Future[JsonNode] {.async, gcsafe.} =
    let versionInfo = %*{
      "version": "0.1.0",
      "platform": "nim-tekelili",
      "build_date": now().format("yyyy-MM-dd"),
      "components": {
        "mcp": "2024-11-05",
        "code_search": "0.1.0",
        "brain": "0.1.0"
      }
    }
    
    # Return MCP content format
    return %*{
      "content": [{
        "type": "text",
        "text": "🎭 Tekelili v" & versionInfo["version"].getStr() & 
                " (" & versionInfo["platform"].getStr() & 
                ", built " & versionInfo["build_date"].getStr() & ")"
      }, {
        "type": "text", 
        "text": "Components: " & $versionInfo["components"]
      }]
    }
  
  # TODO: Fix legacy tool creation - commented out for now
  # return newTool(
  #   name = "version",
  #   description = "Get version information for Tekelili platform",
  #   input = %*{
  #     "type": "object",
  #     "properties": {},
  #     "additionalProperties": false
  #   },
  #   output = %*{
  #     "type": "object",
  #     "properties": {
  #       "content": {
  #         "type": "array",
  #         "description": "MCP content response"
  #       }
  #     }
  #   },
  #   handler = handler
  # )
  return newTool("version", "Get version information for Tekelili platform")

proc createListToolsTool(registry: ToolRegistry): Tool =
  ## Meta-tool that lists all available tools
  proc handler(args: JsonNode): Future[JsonNode] {.async, gcsafe.} =
    let tools = toSeq(registry.tools.values)
    let includeSchemas = args{"include_schemas"}.getBool(false)
    
    var toolsArray = newJArray()
    for tool in tools:
      let toolObj = %*{
        "name": tool.name,
        "description": tool.description
      }
      
      # TODO: Add schema support when tool system is updated
      # if includeSchemas:
      #   toolObj["input"] = tool.input
      #   toolObj["output"] = tool.output
      
      toolsArray.add(toolObj)
    
    return %*{
      "tools": toolsArray,
      "count": tools.len(),
      "includes_schemas": includeSchemas
    }
  
  # TODO: Fix legacy tool creation - commented out for now
  # return newTool(
  #   name = "list_tools",
  #   description = "List all available tools with optional schema details", 
  #   input = %*{
  #     "type": "object",
  #     "properties": {
  #       "include_schemas": {
  #         "type": "boolean",
  #         "description": "Include input/output schemas in response",
  #         "default": false
  #       }
  #     }
  #   },
  #   output = %*{
  #     "type": "object",
  #     "properties": {
  #       "tools": {
  #         "type": "array",
  #         "items": {"type": "object"}
  #       },
  #       "count": {"type": "integer"},
  #       "includes_schemas": {"type": "boolean"}
  #     }
  #   },
  #   handler = handler
  # )
  return newTool("list_tools", "List all available tools with optional schema details")

# =============================================================================
# REGISTRY CREATION
# =============================================================================

proc createCoreToolRegistry*(): ToolRegistry =
  ## Creates and populates the core tool registry with all built-in tools
  var registry = newToolRegistry()
  
  # Register core tools (removed echo - was just for testing)
  registry.registerTool(createPingTool())
  registry.registerTool(createVersionTool())
  registry.registerTool(createListToolsTool(registry))
  
  # Note: All real tools are now handled through MCP architecture
  # See src/mcp/setup.nim for tool registration
  
  return registry

# Legacy system removed - all tools now via MCP
proc createFullToolRegistry*(): Future[ToolRegistry] {.async.} =
  ## Legacy compatibility - use MCP server instead
  result = createCoreToolRegistry()