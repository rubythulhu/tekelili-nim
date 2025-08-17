##[
  Core Tekelili Tools
  
  Registry of all built-in Tekelili tools including test tools
  and core platform functionality.
]##

import asyncdispatch, json, tables, times, strutils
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
    },
    "debug": {
      "name": "debug",
      "title": "Debug Assistant", 
      "description": "Get debugging help for your code",
      "arguments": [
        {
          "name": "language",
          "type": "string",
          "description": "Programming language",
          "required": false,
          "enum": ["nim", "rust", "typescript", "python", "javascript", "go", "java", "cpp", "c"]
        },
        {
          "name": "urgency",
          "type": "string", 
          "description": "How urgent is this bug?",
          "required": false,
          "enum": ["low", "medium", "high", "critical"]
        }
      ]
    },
    "review": {
      "name": "review",
      "title": "Code Review",
      "description": "Get a thorough code review with suggestions",
      "arguments": [
        {
          "name": "code",
          "type": "string",
          "description": "The code to review",
          "required": true
        },
        {
          "name": "focus_area",
          "type": "string",
          "description": "What aspect to focus on",
          "required": false,
          "enum": ["performance", "readability", "security", "maintainability", "general"]
        }
      ]
    },
    "plan-vacation": {
      "name": "plan-vacation",
      "title": "Plan a vacation",
      "description": "Guide through vacation planning process",
      "arguments": [
        { "name": "destination", "type": "string", "required": true },
        { "name": "duration", "type": "number", "description": "days" },
        { "name": "budget", "type": "number", "required": false },
        { "name": "interests", "type": "array", "items": { "type": "string" } }
      ]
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
  of "debug":
    # MCP prompt args come as named object: {"language": "...", "urgency": "..."}
    let language = if args.hasKey("language"): args["language"].getStr() else: "your preferred language"
    let urgency = if args.hasKey("urgency"): args["urgency"].getStr() else: "medium"
    promptContent = "🐛 Debug Assistant ready! I'm here to help you debug " & language & " code with " & urgency & " priority.\n\nWhat's the issue you're facing? Please describe:\n- The expected behavior\n- The actual behavior\n- Any error messages\n- Relevant code snippets\n\nLet's solve this systematically!"
    
  of "review":
    # MCP prompt args come as named object: {"code": "...", "focus_area": "..."}
    let code = if args.hasKey("code"): args["code"].getStr() else: "[No code provided]"
    let focusArea = if args.hasKey("focus_area"): args["focus_area"].getStr() else: "general"
    promptContent = "📋 Code Review focusing on " & focusArea & ":\n\n```\n" & code & "\n```\n\nI'll analyze this code and provide specific suggestions for improvement. Here's what I'm looking for:\n\n✅ Best practices\n✅ Potential issues\n✅ Optimization opportunities\n✅ Readability improvements\n\nLet me give you detailed feedback..."
    
  of "plan-vacation":
    # MCP prompt args come as named object: {"destination": "...", "duration": "..."}
    let destination = if args.hasKey("destination"): args["destination"].getStr() else: "[destination needed]"
    let duration = if args.hasKey("duration"): args["duration"].getStr() else: "unknown"
    let budget = if args.hasKey("budget"): "$" & args["budget"].getStr() else: "flexible budget"
    let interestsList = if args.hasKey("interests"): args["interests"].getStr() else: "general sightseeing"
    
    promptContent = "🌴 Vacation Planning Assistant\n\n📍 **Destination:** " & destination & "\n⏰ **Duration:** " & duration & " days\n💰 **Budget:** " & budget & "\n🎯 **Interests:** " & interestsList & "\n\nLet me help you plan an amazing trip! I'll provide:\n\n✈️ Travel logistics and timing\n🏨 Accommodation recommendations\n🗺️ Must-see attractions and activities\n🍽️ Local dining suggestions\n💡 Insider tips and cultural notes\n📱 Practical travel information\n\nLet's create your perfect vacation itinerary!"
    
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
  
  return newTool(
    name = "ping",
    description = "Test connectivity with optional message",
    input = %*{
      "type": "object",
      "properties": {
        "message": {
          "type": "string",
          "description": "Optional message to echo back",
          "default": "pong"
        }
      }
    },
    output = %*{
      "type": "object",
      "properties": {
        "content": {
          "type": "array",
          "description": "MCP content response"
        }
      }
    },
    handler = handler
  )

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
  
  return newTool(
    name = "version",
    description = "Get version information for Tekelili platform",
    input = %*{
      "type": "object",
      "properties": {},
      "additionalProperties": false
    },
    output = %*{
      "type": "object",
      "properties": {
        "content": {
          "type": "array",
          "description": "MCP content response"
        }
      }
    },
    handler = handler
  )

proc createListToolsTool(registry: ToolRegistry): Tool =
  ## Meta-tool that lists all available tools
  proc handler(args: JsonNode): Future[JsonNode] {.async, gcsafe.} =
    let tools = registry.listTools()
    let includeSchemas = args{"include_schemas"}.getBool(false)
    
    var toolsArray = newJArray()
    for tool in tools:
      let toolObj = %*{
        "name": tool.name,
        "description": tool.description
      }
      
      if includeSchemas:
        toolObj["input"] = tool.input
        toolObj["output"] = tool.output
      
      toolsArray.add(toolObj)
    
    return %*{
      "tools": toolsArray,
      "count": tools.len(),
      "includes_schemas": includeSchemas
    }
  
  return newTool(
    name = "list_tools",
    description = "List all available tools with optional schema details", 
    input = %*{
      "type": "object",
      "properties": {
        "include_schemas": {
          "type": "boolean",
          "description": "Include input/output schemas in response",
          "default": false
        }
      }
    },
    output = %*{
      "type": "object",
      "properties": {
        "tools": {
          "type": "array",
          "items": {"type": "object"}
        },
        "count": {"type": "integer"},
        "includes_schemas": {"type": "boolean"}
      }
    },
    handler = handler
  )

# =============================================================================
# REGISTRY CREATION
# =============================================================================

proc createCoreToolRegistry*(srcidxMode: string = "embedded", indexPath: string = ".", verbose: bool = true): ToolRegistry =
  ## Creates and populates the core tool registry with all built-in tools
  let registry = newToolRegistry()
  
  # Register core tools (removed echo - was just for testing)
  registry.registerTool(createPingTool())
  registry.registerTool(createVersionTool())
  registry.registerTool(createListToolsTool(registry))
  
  # Register agent management tools
  if verbose:
    echo "🎭 Adding agent management tools"
  registerAgentTools(registry)
  
  # Add code search tools (always embedded, SQLite-based)
  case srcidxMode:
  of "embedded":
    if verbose:
      echo "🔍 Adding code search tools (SQLite-based)"
    let codeSearchRegistry = createCodeSearchRegistry(indexPath)
    registry.mergeRegistry(codeSearchRegistry, "")
  of "aggregated":
    if verbose:
      echo "📡 Code search in aggregated mode - using @modelcontextprotocol/server-everything for testing"
    # Note: For testing aggregation, we'll use server-everything, not our own code search
  of "disabled":
    if verbose:
      echo "⚠️  Code search tools disabled"
  else:
    if verbose:
      echo "❌ Unknown mode: ", srcidxMode, " (using embedded code search)"
    let codeSearchRegistry = createCodeSearchRegistry(indexPath)
    registry.mergeRegistry(codeSearchRegistry, "")
  
  return registry

proc createFullToolRegistry*(srcidxMode: string = "embedded", indexPath: string = ".", verbose: bool = true): Future[ToolRegistry] {.async.} =
  ## Creates a complete tool registry including external aggregation if needed
  let registry = createCoreToolRegistry(srcidxMode, indexPath, verbose)
  
  if srcidxMode == "aggregated":
    # Start external aggregator for testing with @modelcontextprotocol/server-everything
    let aggregator = newMcpAggregator()
    
    # Note: In aggregated mode, we test tekelili's aggregation capabilities
    # by connecting to @modelcontextprotocol/server-everything
    # Local code search is not included in aggregated mode
    if verbose:
      echo "🎯 Aggregated mode: ready to test with @modelcontextprotocol/server-everything"
  
  return registry