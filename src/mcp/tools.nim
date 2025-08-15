##[
  Tool Registry System
  
  Protocol-agnostic tool definition and registry system that can be used
  directly for CLI tools or wrapped in MCP protocol for server usage.
]##

import asyncdispatch, json, tables, options

type
  Tool* = ref object
    name*: string
    description*: string 
    input*: JsonNode      # Input schema
    output*: JsonNode     # Output schema  
    handler*: proc(args: JsonNode): Future[JsonNode] {.async, gcsafe.}

  ToolRegistry* = ref object
    tools*: Table[string, Tool]

proc newToolRegistry*(): ToolRegistry =
  ## Creates a new empty tool registry
  ToolRegistry(tools: initTable[string, Tool]())

proc newTool*(name: string, description: string, input: JsonNode, output: JsonNode,
             handler: proc(args: JsonNode): Future[JsonNode] {.async, gcsafe.}): Tool =
  ## Creates a new tool with the given parameters
  Tool(
    name: name,
    description: description,
    input: input,
    output: output,
    handler: handler
  )

proc registerTool*(registry: ToolRegistry, tool: Tool) =
  ## Registers a tool in the registry
  registry.tools[tool.name] = tool

proc hasTool*(registry: ToolRegistry, name: string): bool =
  ## Checks if a tool exists in the registry
  registry.tools.hasKey(name)

proc getTool*(registry: ToolRegistry, name: string): Option[Tool] =
  ## Gets a tool by name, returns none if not found
  if registry.tools.hasKey(name):
    some(registry.tools[name])
  else:
    none(Tool)

proc callTool*(registry: ToolRegistry, name: string, args: JsonNode): Future[JsonNode] {.async, gcsafe.} =
  ## Calls a tool by name with the given arguments
  if not registry.tools.hasKey(name):
    raise newException(CatchableError, "Tool not found: " & name)
  
  let tool = registry.tools[name]
  return await tool.handler(args)

proc listTools*(registry: ToolRegistry): seq[Tool] =
  ## Returns a list of all registered tools
  result = @[]
  for tool in registry.tools.values:
    result.add(tool)

proc getToolNames*(registry: ToolRegistry): seq[string] =
  ## Returns a list of all tool names
  result = @[]
  for name in registry.tools.keys:
    result.add(name)

proc mergeRegistry*(registry: ToolRegistry, other: ToolRegistry, prefix: string = "") =
  ## Merges another registry into this one, optionally with a namespace prefix
  for name, tool in other.tools.pairs:
    let mergedName = if prefix == "": name else: prefix & "__" & name
    
    # Create a new tool with the prefixed name but same functionality
    let mergedTool = Tool(
      name: mergedName,
      description: tool.description,
      input: tool.input,
      output: tool.output,
      handler: tool.handler
    )
    
    registry.tools[mergedName] = mergedTool

proc cloneRegistry*(registry: ToolRegistry): ToolRegistry =
  ## Creates a deep copy of a tool registry
  let clone = newToolRegistry()
  for name, tool in registry.tools.pairs:
    clone.tools[name] = tool
  return clone