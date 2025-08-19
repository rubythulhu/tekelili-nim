##[
  Hello System MCP Prompts
  
  Integrates the sophisticated hello.nim system with MCP prompts.
]##

import asyncdispatch, json, options, times
import ia
from mcp/types import Content, TextContent, PromptMessage, PromptResponse, PromptRequest
import ../tools/hello
import ../../brain/brain

proc setupHelloPrompts*(sv: McpServer, brain: Brain) =
  ## Register hello and sign-in prompts with MCP server
  
  sv.prompt "hello", "Generate a friendly greeting with agent personality":
    proc(ctx: Context, req: PromptRequest): PromptResponse =
      # Use the simple hello from core/tools for now, but could be enhanced
      let greetings = [
        "Greetings and salutations, my dear digital companion!",
        "Well hello there, you magnificent carbon-based life form!",
        "Ahoy matey! Ready to sail the seas of code together?",
        "Howdy partner, let's wrangle some bugs today!",
        "Bonjour mon ami! Shall we create some beautiful code poetry?",
        "Hello hello hello, you absolute legend of programming!"
      ]
      
      # Simple randomization based on current time
      let currentTime = now().toTime().toUnix()
      let randomIndex = int(currentTime mod int64(greetings.len))
      let selectedGreeting = greetings[randomIndex]
      
      return PromptResponse(
        messages: @[
          PromptMessage(
            role: "user",
            content: Content(
              `type`: TextContent,
              text: selectedGreeting & "\n\nI'm here and ready to help with whatever coding challenge you'd like to tackle. What shall we work on together?"
            )
          )
        ],
        content: @[]
      )

  sv.prompt "sign-in", "Sign in as an agent with rich personality":
    proc(ctx: Context, req: PromptRequest): PromptResponse =
      # For now, redirect to the proper agent_sign_in tool until we can make this async
      let agentQuery = if req.arguments.isSome and req.arguments.get.hasKey("agent_query"):
        req.arguments.get["agent_query"].getStr()
      else:
        ""
      
      let promptText = if agentQuery == "":
        "🎭 **AGENT SIGN-IN** - Use the agent_sign_in MCP tool for full personality sign-in. This will load agent personalities from the brain database and provide rich character embodiment."
      else:
        "🎭 **AGENT SIGN-IN** - Searching for agent: '" & agentQuery & "' - Use the agent_sign_in MCP tool for full personality-driven sign-in with this agent."
      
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