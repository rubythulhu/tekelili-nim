##[
  MCP Setup - All Tools, Resources, and Prompts
  
  Central registry organized by MCP categories.
]##

import asyncdispatch, json
import ../../../ia/src/ia
import tools/agents, tools/code_search
import resources/resource_tools

proc setupAllMcp*(sv: McpServer) =
  ## Set up all MCP components organized by category
  
  echo "🎭 Registering MCP components..."
  
  # MCP Tools
  echo "🔧 Setting up tools..."
  setupAgents(sv)
  setupCodeSearchTools(sv, ".")
  
  # MCP Resources
  echo "📦 Setting up resources..."
  setupResourceTools(sv)
  
  # TODO: MCP Prompts
  echo "💬 Setting up prompts..."
  # setupPrompts(sv)
  
  echo "✨ All MCP components registered!"