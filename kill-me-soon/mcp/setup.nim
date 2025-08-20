##[
  MCP Setup - All Tools, Resources, and Prompts
  
  Central registry organized by MCP categories.
]##

import asyncdispatch, times
import ia
import tools/agents, tools/codebase_search
import tools/content, tools/knowledge, tools/development
import resources/resource_tools
# import ../brain/brain, ../brain/config

proc setupAllMcp*(sv: McpServer): Future[void] {.async.} =
  ## Set up all MCP components organized by category
  
  echo "🎭 Registering MCP components..."
  
  # TODO: Initialize brain for tools that need it
  # echo "🧠 Initializing brain..."
  # let brain = await createBrain()
  
  # MCP Tools
  echo "🔧 Setting up tools..."
  setupAgents(sv)
  setupCodebaseSearchTools(sv, ".")
  
  # Brain-backed tools (using new typed system with CRUD+search templates)
  await setupContentTools(sv)
  await setupKnowledgeTools(sv)
  await setupDevelopmentTools(sv)
  
  # MCP Resources
  echo "📦 Setting up resources..."
  setupResourceTools(sv, nil)
  
  # MCP Prompts
  echo "💬 Setting up prompts..."
  # Note: Legacy prompts from core/tools.nim are automatically registered
  # TODO: Re-enable sophisticated hello prompts with brain integration when type conflicts are resolved
  
  echo "✨ All MCP components registered!"