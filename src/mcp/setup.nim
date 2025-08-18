##[
  MCP Setup - All Tools, Resources, and Prompts
  
  Central registry organized by MCP categories.
]##

import asyncdispatch, json
import ia
import tools/agents, tools/codebase_search
import tools/content, tools/knowledge, tools/development
import resources/resource_tools

proc setupAllMcp*(sv: McpServer): Future[void] {.async.} =
  ## Set up all MCP components organized by category
  
  echo "🎭 Registering MCP components..."
  
  # TODO: Initialize brain when tools are converted
  # echo "🧠 Initializing brain..."
  # await setupBrainTools(sv)
  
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
  setupResourceTools(sv)
  
  # TODO: MCP Prompts
  echo "💬 Setting up prompts..."
  # setupPrompts(sv)
  
  echo "✨ All MCP components registered!"