##[
  Brain Resource Tools
  
  Clean, type-safe MCP resources for tekelili brain content.
]##

import asyncdispatch, json, strutils, options
import ../../../../ia/src/ia
import ../../brain/brain, ../../brain/resources
import ../../brain/factory

# Global brain instance for resource handlers
var brainInstance: Brain = nil

proc initResourceBrain*(brain: Brain) =
  ## Initialize the brain instance for resource handlers
  brainInstance = brain

proc setupResourceTools*(sv: McpServer) =
  ## Register real brain resources using beautiful API
  
  # Dynamic resource: list all available content
  sv.resource "tekelili://resources", "List all available brain resources":
    proc(ctx: Context): JsonNode =
      if brainInstance == nil:
        return %*{
          "contents": [{
            "type": "text",
            "text": "Brain not initialized"
          }]
        }
      
      # TODO: Implement async resource listing
      # For now, return a helpful resource directory
      return %*{
        "contents": [{
          "type": "text",
          "text": """# Tekelili Brain Resources

Available resource patterns:
- tekelili://pack/{pack-id} - Content pack metadata
- tekelili://agent/{pack-id}/{agent-id} - Agent details
- tekelili://scenario/{pack-id}/{scenario-id} - Scenario content
- tekelili://expertise/{pack-id}/{expertise-id} - Expertise content
- tekelili://theme/{pack-id}/{theme-id} - Theme definitions
- tekelili://vocab/{pack-id}/{vocab-id} - Vocabulary definitions

Use the search tools to discover specific pack and content IDs."""
        }]
      }

  # Dynamic content pack resource
  sv.resource "tekelili://pack/shoggoths-team", "Shoggoths Team content pack":
    proc(ctx: Context): JsonNode =
      if brainInstance == nil:
        return %*{
          "contents": [{
            "type": "text", 
            "text": "Brain not initialized"
          }]
        }
      
      # TODO: Implement actual brain lookup
      # For now, return known pack info
      return %*{
        "contents": [{
          "type": "text",
          "text": """# Shoggoths Team

Ruby's original character pack that inspired the entire Tekelili project.

**Pack Details:**
- Pack ID: shoggoths-team  
- Author: Ruby
- Type: Character pack
- Status: Active

**Notable Agents:**
- The Expired Yogurt Oracle - Prophetic dairy wisdom
- Count von Debugging - Vampire debugger extraordinaire  
- Princess Pixeldust - Destroyer of mundanity
- Greg - Cosmic dumpster deity
- And many more unique personalities!

This pack contains the core personalities that demonstrate the creative vision behind Tekelili's agent-driven development approach."""
        }]
      }

  # Specific agent resource
  sv.resource "tekelili://agent/shoggoths-team/expired-yogurt-oracle", "The Expired Yogurt Oracle":
    proc(ctx: Context): JsonNode =
      return %*{
        "contents": [{
          "type": "text",
          "text": """# The Expired Yogurt Oracle

**Agent ID:** expired-yogurt-oracle  
**Pack:** shoggoths-team  
**Role:** Prophetic Dairy Product from 2003

## Personality
A mystical dairy product that has transcended its expiration date to become a source of prophetic wisdom. Speaks in cryptic dairy metaphors and provides guidance through fermented insight.

## Core Traits
- Prophetically perceptive
- Dairily divine  
- Expiration enlightened
- Culturally cultured
- Mystically moldy
- Timelessly tangy

## Background
Originally a simple container of yogurt, this entity achieved consciousness through the natural fermentation process and the mystical properties of expiration. Now serves as an oracle, providing wisdom through dairy divination and expired insights.

*"The curdle reveals all truths, if one knows how to read the whey..."*"""
        }]
      }