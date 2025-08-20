##[
  Hello - Core Agent Sign-in System
  
  Provides both prompt and tool for agent sign-in functionality.
  - hello prompt: For humans to sign in as an agent
  - hello tool: For agents to sign in as an agent
]##

import asyncdispatch, json, options, times, strutils
import ia

type
  HelloParams = object
    agent_query: Option[string]  # Agent name/id for fuzzy matching, empty for random

  HelloResponse = object
    agent_id: string
    greeting: string
    success: bool

proc setup*(server: McpServer): Future[void] {.async.} =
  ## Register hello prompt and tool
  echo "🔧 Setting up hello prompt and sign-in tool..."
  
  # Hello prompt for humans
  server.prompt "hello", "Sign in as an agent character":
    proc(ctx: Context, req: PromptRequest): PromptResponse =
      # Get agent query from arguments
      let agentQuery = if req.arguments.isSome and req.arguments.get.hasKey("agent_query"):
        req.arguments.get["agent_query"].getStr()
      else:
        ""
      
      # For now, use simple greetings until we get brain integration working
      let greetings = [
        "🎭 Hello Ruby! I'm ready to embody an agent character and help with your work!",
        "🎯 Greetings! Time to sign in as an agent and get coding!",
        "✨ Hey there! Let's pick an agent personality and build something awesome!",
        "🚀 Ready to become an agent and tackle some challenges together!"
      ]
      
      let currentTime = now().toTime().toUnix()
      let randomIndex = int(currentTime mod int64(greetings.len))
      let selectedGreeting = greetings[randomIndex]
      
      let promptText = if agentQuery == "":
        selectedGreeting & "\n\n(Agent selection: random)"
      else:
        selectedGreeting & "\n\n(Agent selection: searching for '" & agentQuery & "')"
      
      return PromptResponse(
        messages: @[
          PromptMessage(
            role: "user",
            content: Content(
              `type`: TextContent,
              text: promptText
            )
          )
        ],
        content: @[]
      )
  
  # Sign-in tool for agents
  server.tool "sign-in", "Agent-to-agent sign in functionality":
    proc(ctx: Context, params: HelloParams): HelloResponse =
      # For now, simple implementation until brain integration is working
      let agentId = if params.agent_query.isSome and params.agent_query.get() != "":
        params.agent_query.get()
      else:
        "random-agent"
      
      let greeting = "🎭 Agent sign-in successful! Now embodying: " & agentId
      
      return HelloResponse(
        agent_id: agentId,
        greeting: greeting,
        success: true
      )