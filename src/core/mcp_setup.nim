##[
  Centralized MCP Setup
  
  Provides unified configuration for all MCP server instances across
  different transports (stdio, HTTP). Handles tools, resources, and prompts
  registration in one place.
]##

import asyncdispatch, tables, json
import mcp/protocol/mcp
import tools
import ../brain/resource_tools, ../brain/factory

proc setupTekeliliMcp*(srcidxMode: string = "embedded", workDir: string = ".", verbose: bool = false): Future[ServerBuilder] {.async.} =
  ## Create and configure a complete MCP ServerBuilder with all Tekelili capabilities
  
  # Create full tool registry (includes srcidx integration)
  let registry = await createFullToolRegistry(srcidxMode, workDir, verbose)
  
  # Initialize brain for resources
  let brain = await createBrainAuto(preferPostgreSQL = true)
  initResourceBrain(brain)
  
  # Get sample prompts
  let samplePrompts = getSamplePrompts()
  var promptsTable = initTable[string, JsonNode]()
  for name, data in samplePrompts.pairs:
    promptsTable[name] = data
  
  # Create server builder with tools and prompts
  var serverBuilder = newServerBuilder("tekelili", "0.1.0")
    .withInstructions("Tekelili Unified Agent Platform")
    .fromToolRegistry(registry)
    .withPrompts(promptsTable, promptHandler)
  
  # Add tekelili:// resources
  serverBuilder = await setupTekeliliResources(serverBuilder)
  
  return serverBuilder