##[
  MCP Setup - All Tools, Resources, and Prompts
  
  Central registry organized by MCP categories.
]##

import asyncdispatch, json
import ia
import tools/agents, tools/codebase_search
import tools/brain, tools/content, tools/knowledge, tools/development, tools/search
import resources/resource_tools

proc setupAllMcp*(sv: McpServer) =
  ## Set up all MCP components organized by category
  
  echo "🎭 Registering MCP components..."
  
  # Initialize brain first
  echo "🧠 Initializing brain..."
  waitFor setupBrainTools(sv)
  
  # MCP Tools
  echo "🔧 Setting up tools..."
  setupAgents(sv)
  setupCodebaseSearchTools(sv, ".")
  
  # Brain-backed tools
  waitFor setupContentTools(sv)
  waitFor setupKnowledgeTools(sv)
  waitFor setupDevelopmentTools(sv)
  waitFor setupSearchTools(sv)
  
  # MCP Resources
  echo "📦 Setting up resources..."
  setupResourceTools(sv)
  
  # TODO: MCP Prompts
  echo "💬 Setting up prompts..."
  # setupPrompts(sv)
  
  echo "✨ All MCP components registered!"