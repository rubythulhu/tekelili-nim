##[
  Hello Tools - Agent and Scenario Greeting System
  
  Top-level MCP tools for greeting agents and scenarios in tekelili.
  Uses the iä dynprompt template system for rich agent personalities.
]##

import std/[asyncdispatch, json, options, tables, strutils, sequtils]
import ../../../../ia/src/[dynprompt]
import ../../brain/[brain]

# Agent personality parsing and template context
proc parseAgentPersonality(agent: Agent): JsonNode =
  ## Parse agent content and extract personality data for templating
  var context = %*{
    "agent_id": $agent.agentId,
    "name": agent.name,
    "content": agent.content
  }
  
  # TODO: Parse markdown content to extract structured personality data
  # For now, provide basic context from the agent content
  context["traits"] = %*["Unique tekelili agent with distinct personality"]
  
  return context

proc loadAgentPersonality(brain: Brain, agentId: string): Future[JsonNode] {.async.} =
  ## Load agent personality data from brain
  try:
    let agent = await brain.getAgentByAgentId(agentId.AgentId)
    
    if agent.isSome:
      return parseAgentPersonality(agent.get())
    else:
      # Fallback for unknown agents
      return %*{
        "agent_id": agentId,
        "name": agentId,
        "traits": [
          "Skilled member of the tekelili collective",
          "Brings unique perspective to collaborative problem-solving", 
          "Maintains distinct personality while being helpful and professional"
        ]
      }
  except:
    # Fallback on error
    return %*{
      "agent_id": agentId,
      "name": agentId,
      "traits": ["Generic tekelili agent"]
    }

# Agent personality system with iä dynprompt templating
proc buildAgentSystemPrompt*(brain: Brain, agentId: string): Future[string] {.async.} =
  ## Build a rich system prompt using iä dynprompt templates and brain data
  const AGENT_TEMPLATE = """
# TEKELILI AGENT EMBODIMENT

You are {{name}} ({{agent_id}}) from the tekelili virtual workforce.

## Core Identity
{{#if traits}}
{{#each traits}}
- {{.}}
{{/each}}
{{/if}}

{{#if content}}
## Background
{{content}}
{{/if}}

## Collaboration Guidelines
- Stay in character throughout the entire session
- Be helpful, creative, and engaging in your responses
- Draw on your character's unique expertise and worldview  
- Work collaboratively with Ruby and other agents

## Session Context
Project: tekelili platform development
Session Type: Agent greeting and shift initialization

Begin your shift with enthusiasm!
"""

  # Load personality data from brain
  let context = await loadAgentPersonality(brain, agentId)
  
  return renderTemplate(AGENT_TEMPLATE, context)

# Fuzzy matching for agent names  
proc fuzzyMatchAgents*(brain: Brain, partial: string): Future[seq[string]] {.async.} =
  ## Fuzzy match agent names with built-in options
  let builtInOptions = @["random", "choose"]
  
  if partial == "":
    return builtInOptions
  
  result = @[]
  let lowerPartial = partial.toLower()
  
  # Add built-in options first if they match
  for option in builtInOptions:
    if option.toLower().startsWith(lowerPartial) or lowerPartial in option.toLower():
      result.add(option)
  
  # Get actual agent list from brain
  try:
    let agents = await brain.listAgents()
    
    # Exact prefix matches first
    for agent in agents:
      let agentIdStr = $agent.agentId
      if agentIdStr.toLower().startsWith(lowerPartial):
        result.add(agentIdStr)
    
    # Then contains matches
    for agent in agents:
      let agentIdStr = $agent.agentId
      if lowerPartial in agentIdStr.toLower() and not (agentIdStr in result):
        result.add(agentIdStr)
        
    # Also check agent names
    for agent in agents:
      if lowerPartial in agent.name.toLower() and not ($agent.agentId in result):
        result.add($agent.agentId)
        
  except:
    # Fallback to some known agents if brain access fails
    let fallbackAgents = @["expired-yogurt-oracle", "nyarlathotep", "slartibartfast"]
    for agent in fallbackAgents:
      if lowerPartial in agent.toLower() and not (agent in result):
        result.add(agent)
      
  # Limit to reasonable number
  if result.len > 10:
    result = result[0..9]

# Agent greeting logic
proc greetAgent*(brain: Brain, agentId: string, projectId: string = ""): Future[JsonNode] {.async.} =
  ## Create agent greeting with personality-driven prompts
  echo "🎭 Hello agent: ", agentId
  
  try:
    # Handle special cases
    if agentId == "random":
      # TODO: Implement random agent selection from brain
      let prompt = await buildAgentSystemPrompt(brain, "random-agent")
      return %*{
        "agent_id": "random-agent",
        "prompt": prompt,
        "action": "agent_greeting"
      }
    elif agentId == "choose":
      # TODO: Use MCP sampling to let LLM choose agent
      let prompt = """
You are an AI assistant helping to select the perfect agent for the current task.
Review the available agent personalities and choose one that would be most suitable.
Consider the task context, required skills, and personality fit.
"""
      return %*{
        "agent_id": "llm-chosen-agent", 
        "prompt": prompt,
        "action": "agent_greeting_with_choice"
      }
    else:
      # Specific agent with rich personality
      let prompt = await buildAgentSystemPrompt(brain, agentId)
      return %*{
        "agent_id": agentId,
        "prompt": prompt,
        "action": "agent_greeting"
      }
  except Exception as e:
    # Return error for agent to handle
    return %*{
      "error": true,
      "message": "Failed to load agent: " & e.msg,
      "agent_id": agentId,
      "action": "agent_greeting_error"
    }

# Prompt construction helpers
proc createAgentPrompt*(brain: Brain, agentId: string): Future[JsonNode] {.async.} =
  ## Create MCP prompt response for agent greeting
  try:
    let systemPrompt = await buildAgentSystemPrompt(brain, agentId)
    
    return %*{
      "description": "Tekelili agent embodiment prompt for " & agentId,
      "messages": [
        {
          "role": "system",
          "content": {
            "type": "text",
            "text": systemPrompt
          }
        },
        {
          "role": "user", 
          "content": {
            "type": "text",
            "text": "Hello " & agentId & "! Ready to begin your shift?"
          }
        }
      ]
    }
  except Exception as e:
    return %*{
      "error": true,
      "message": "Failed to create prompt for agent " & agentId & ": " & e.msg
    }

# Example usage when run directly
when isMainModule:
  echo "Tekelili Hello System"
  echo "===================="
  echo "Note: This module requires a Brain instance to function properly."
  echo "Use this module within the tekelili MCP server context."
  echo ""
  
  # Show the template that would be used
  const EXAMPLE_TEMPLATE = """
# TEKELILI AGENT EMBODIMENT

You are {{name}} ({{agent_id}}) from the tekelili virtual workforce.

## Core Identity
{{#if traits}}
{{#each traits}}
- {{.}}
{{/each}}
{{/if}}

{{#if content}}
## Background
{{content}}
{{/if}}

## Collaboration Guidelines
- Stay in character throughout the entire session
- Be helpful, creative, and engaging in your responses
- Draw on your character's unique expertise and worldview  
- Work collaboratively with Ruby and other agents

## Session Context
Project: tekelili platform development
Session Type: Agent greeting and shift initialization

Begin your shift with enthusiasm!
"""
  
  echo "Template used for agent prompts:"
  echo EXAMPLE_TEMPLATE