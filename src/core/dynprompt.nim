##[
  Dynamic Prompt Generator
  
  Mustache-based template rendering for dynamic prompts with character data.
  Converts markdown templates with front matter into rendered prompts
  with character information and AI-filled parameters injected.
]##

import mustache, strutils, tables, sequtils, yaml, streams, random

type
  PromptFrontMatter* = object
    name*: string
    character_count*: int  # Can be 0 for dynamic scenarios
    character_count_param*: string  # Optional: param name that determines character count
    pack_id*: string
    vars*: Table[string, seq[string]]
    params*: Table[string, string]  # param_name -> description/prompt
  
  RenderedPrompt* = object
    frontMatter*: PromptFrontMatter
    content*: string
    
  Character* = object
    name*: string
    pack_id*: string
    agent_id*: string
    description*: Option[string]
    personality*: Option[string]
    expertise*: seq[string]

proc parseFrontMatter*(content: string): tuple[frontMatter: PromptFrontMatter, body: string] =
  ## Parse YAML front matter from dynamic prompt template
  let lines = content.splitLines()
  if lines.len < 3 or lines[0] != "---":
    raise newException(ValueError, "Invalid prompt template format: missing front matter")
  
  var frontMatterEnd = -1
  for i in 1 ..< lines.len:
    if lines[i] == "---":
      frontMatterEnd = i
      break
  
  if frontMatterEnd == -1:
    raise newException(ValueError, "Invalid prompt template format: unclosed front matter")
  
  let frontMatterContent = lines[1 ..< frontMatterEnd].join("\n")
  let bodyContent = lines[frontMatterEnd + 1 .. ^1].join("\n")
  
  try:
    var s = newStringStream(frontMatterContent)
    var frontMatter: PromptFrontMatter
    load(s, frontMatter)
    return (frontMatter, bodyContent)
  except Exception as e:
    raise newException(ValueError, "Invalid front matter YAML: " & e.msg)

proc randomChoice(content: string, context: Context): string =
  ## Lambda function: Choose random item from pipe-separated list
  ## Usage: {{#random_choice}}option1|option2|option3{{/random_choice}}
  let options = content.split('|')
  if options.len == 0: return ""
  return options[rand(options.len - 1)]

proc randomName(content: string, context: Context): string =
  ## Lambda function: Generate a random name
  ## Usage: {{#random_name}}{{/random_name}}
  let firstNames = @["Alex", "Jamie", "Morgan", "Casey", "Riley", "Taylor", "Jordan", "Avery", "Quinn", "Sage"]
  let lastNames = @["Smith", "Johnson", "Williams", "Brown", "Jones", "Garcia", "Miller", "Davis", "Rodriguez", "Martinez"]
  return firstNames[rand(firstNames.len - 1)] & " " & lastNames[rand(lastNames.len - 1)]

proc diceRoll(content: string, context: Context): string =
  ## Lambda function: Roll dice with notation like "3d6" or "1d20"
  ## Usage: {{#dice}}2d6{{/dice}} or {{#dice}}1d20+5{{/dice}}
  let diceStr = content.strip()
  if diceStr.len == 0: return "1"
  
  # Parse dice notation (e.g., "3d6", "1d20+2", "2d8-1")
  var numDice = 1
  var diceSize = 6
  var modifier = 0
  
  try:
    let parts = diceStr.split('d')
    if parts.len == 2:
      numDice = parseInt(parts[0])
      
      # Handle modifier (+5, -2, etc.)
      let rightPart = parts[1]
      if '+' in rightPart:
        let modParts = rightPart.split('+')
        diceSize = parseInt(modParts[0])
        if modParts.len > 1:
          modifier = parseInt(modParts[1])
      elif '-' in rightPart:
        let modParts = rightPart.split('-')
        diceSize = parseInt(modParts[0])
        if modParts.len > 1:
          modifier = -parseInt(modParts[1])
      else:
        diceSize = parseInt(rightPart)
    else:
      # Just a number, treat as single die
      diceSize = parseInt(diceStr)
  except:
    return "1" # Fallback for invalid dice notation
  
  # Roll the dice
  var total = 0
  for i in 1..numDice:
    total += rand(1..diceSize)
  total += modifier
  
  return $total

proc randomNumber(content: string, context: Context): string =
  ## Lambda function: Generate random number in range
  ## Usage: {{#random_number}}1-100{{/random_number}} or {{#random_number}}50{{/random_number}}
  let rangeStr = content.strip()
  if rangeStr.len == 0: return "1"
  
  try:
    if '-' in rangeStr:
      let parts = rangeStr.split('-')
      if parts.len == 2:
        let min = parseInt(parts[0])
        let max = parseInt(parts[1])
        return $rand(min..max)
    else:
      # Single number means 1 to that number
      let max = parseInt(rangeStr)
      return $rand(1..max)
  except:
    return "1"

var promptVars: Table[string, seq[string]] # Global to store current prompt template vars
var promptParams: Table[string, string] # Global to store current dynamic params

proc randomVar(content: string, context: Context): string =
  ## Lambda function: Choose random item from a frontmatter variable
  ## Usage: {{#random_var}}var_name{{/random_var}}
  let varName = content.strip()
  if varName.len == 0: return ""
  
  # Get the variable from our global prompt template vars
  if promptVars.hasKey(varName):
    let varList = promptVars[varName]
    if varList.len > 0:
      return varList[rand(varList.len - 1)]
  
  return ""

proc param(content: string, context: Context): string =
  ## Lambda function: Access dynamic parameter value
  ## Usage: {{#param}}param_name{{/param}}
  let paramName = content.strip()
  if paramName.len == 0: return ""
  
  # Get the parameter from our global prompt params
  if promptParams.hasKey(paramName):
    return promptParams[paramName]
  
  return ""

proc capitalize(content: string, context: Context): string =
  ## Lambda function: Capitalize text
  ## Usage: {{#capitalize}}some text{{/capitalize}}
  return content.toUpper()

proc lowercase(content: string, context: Context): string =
  ## Lambda function: Lowercase text  
  ## Usage: {{#lowercase}}SOME TEXT{{/lowercase}}
  return content.toLower()

proc titleCase(content: string, context: Context): string =
  ## Lambda function: Title case text
  ## Usage: {{#title_case}}some text{{/title_case}}
  let words = content.split(' ')
  var titleWords: seq[string] = @[]
  for word in words:
    if word.len > 0:
      let firstChar = $word[0]
      titleWords.add(firstChar.toUpper() & word[1..^1].toLower())
  return titleWords.join(" ")

proc pluralize(content: string, context: Context): string =
  ## Lambda function: Smart pluralization
  ## Usage: {{#pluralize}}5{{/pluralize}} item{{/pluralize}} → "5 items"
  ## Usage: {{#pluralize}}1{{/pluralize}} item{{/pluralize}} → "1 item"
  let parts = content.strip().split(' ', 1)
  if parts.len < 2: return content
  
  let numStr = parts[0].strip()
  let word = parts[1].strip()
  
  try:
    let num = parseInt(numStr)
    if num == 1:
      return numStr & " " & word
    else:
      # Simple pluralization rules
      let pluralWord = if word.endsWith("s") or word.endsWith("x") or word.endsWith("ch") or word.endsWith("sh"):
        word & "es"
      elif word.endsWith("y") and word.len > 1 and word[^2] notin "aeiou":
        word[0..^2] & "ies" 
      else:
        word & "s"
      return numStr & " " & pluralWord
  except:
    return content

proc repeat(content: string, context: Context): string =
  ## Lambda function: Repeat content N times
  ## Usage: {{#repeat}}3{{/repeat}}text to repeat {{/repeat}}
  let parts = content.strip().split(' ', 1)
  if parts.len < 2: return content
  
  let numStr = parts[0].strip()
  let text = parts[1]
  
  try:
    let num = parseInt(numStr)
    var output = ""
    for i in 1..num:
      output.add(text)
    return output
  except:
    return content

proc shuffle(content: string, context: Context): string =
  ## Lambda function: Shuffle list from vars and return pipe-separated
  ## Usage: {{#shuffle}}var_name{{/shuffle}}
  let varName = content.strip()
  if varName.len == 0: return ""
  
  # Get the variable from our global prompt template vars
  if not promptVars.hasKey(varName):
    return ""
  
  var items = promptVars[varName]
  if items.len == 0: return ""
  
  # Shuffle the items
  for i in countdown(items.len - 1, 1):
    let j = rand(i)
    swap(items[i], items[j])
  
  return items.join("|")

proc formatList(content: string, context: Context): string =
  ## Lambda function: Format list from vars with proper "and"
  ## Usage: {{#format_list}}var_name{{/format_list}} → "item1, item2, and item3"
  let varName = content.strip()
  if varName.len == 0: return ""
  
  # Get the variable from our global prompt template vars
  if not promptVars.hasKey(varName):
    return ""
  
  let items = promptVars[varName]
  if items.len == 0: return ""
  if items.len == 1: return items[0]
  if items.len == 2: return items[0] & " and " & items[1]
  
  var output = ""
  for i, item in items:
    if i == items.len - 1:
      output.add("and " & item)
    elif i == items.len - 2:
      output.add(item & ", ")
    else:
      output.add(item & ", ")
  
  return output

proc ifEqual(content: string, context: Context): string =
  ## Lambda function: Conditional content if values are equal
  ## Usage: {{#if_equal}}value1 value2{{/if_equal}}content if equal{{/if_equal}}
  let parts = content.strip().split(' ', 2)
  if parts.len < 3: return ""
  
  let val1 = parts[0].strip()
  let val2 = parts[1].strip()
  let conditionalContent = parts[2]
  
  if val1 == val2:
    return conditionalContent
  else:
    return ""

proc ifContains(content: string, context: Context): string =
  ## Lambda function: Conditional content if string contains substring
  ## Usage: {{#if_contains}}{{character1.expertise}} programming{{/if_contains}}tech stuff{{/if_contains}}
  let parts = content.strip().split(' ', 2)
  if parts.len < 3: return ""
  
  let text = parts[0].strip()
  let substring = parts[1].strip()
  let conditionalContent = parts[2]
  
  if substring in text:
    return conditionalContent
  else:
    return ""

proc ifGreater(content: string, context: Context): string =
  ## Lambda function: Conditional content if first number > second number
  ## Usage: {{#if_greater}}{{dice}}1d20{{/dice}} 15{{/if_greater}}critical success!{{/if_greater}}
  let parts = content.strip().split(' ', 2)
  if parts.len < 3: return ""
  
  try:
    let num1 = parseFloat(parts[0].strip())
    let num2 = parseFloat(parts[1].strip())
    let conditionalContent = parts[2]
    
    if num1 > num2:
      return conditionalContent
    else:
      return ""
  except:
    return ""

proc ifLess(content: string, context: Context): string =
  ## Lambda function: Conditional content if first number < second number  
  ## Usage: {{#if_less}}{{random_number}}1-10{{/random_number}} 5{{/if_less}}low roll!{{/if_less}}
  let parts = content.strip().split(' ', 2)
  if parts.len < 3: return ""
  
  try:
    let num1 = parseFloat(parts[0].strip())
    let num2 = parseFloat(parts[1].strip())
    let conditionalContent = parts[2]
    
    if num1 < num2:
      return conditionalContent
    else:
      return ""
  except:
    return ""

proc ifEmpty(content: string, context: Context): string =
  ## Lambda function: Conditional content if variable is empty
  ## Usage: {{#if_empty}}var_name{{/if_empty}}fallback content{{/if_empty}}
  let parts = content.strip().split(' ', 1)
  if parts.len < 2: return ""
  
  let varName = parts[0].strip()
  let conditionalContent = parts[1]
  
  # Check if var exists and is empty
  if not promptVars.hasKey(varName) or promptVars[varName].len == 0:
    return conditionalContent
  else:
    return ""

proc ifCount(content: string, context: Context): string =
  ## Lambda function: Conditional content based on list count
  ## Usage: {{#if_count}}var_name > 3{{/if_count}}many items{{/if_count}}
  let parts = content.strip().split(' ', 3)
  if parts.len < 4: return ""
  
  let varName = parts[0].strip()
  let operator = parts[1].strip()
  let conditionalContent = parts[3]
  
  try:
    let threshold = parseInt(parts[2].strip())
    
    if not promptVars.hasKey(varName):
      return ""
    
    let count = promptVars[varName].len
    
    case operator:
    of ">":
      if count > threshold: return conditionalContent
    of "<":
      if count < threshold: return conditionalContent  
    of "=", "==":
      if count == threshold: return conditionalContent
    of ">=":
      if count >= threshold: return conditionalContent
    of "<=":
      if count <= threshold: return conditionalContent
    else:
      return ""
      
    return ""
  except:
    return ""

proc buildTemplateContext*(characters: seq[Character]): Context =
  ## Build mustache template context from character data with randomization lambdas
  var c = newContext()
  
  # Initialize random seed
  randomize()
  
  # Add randomization lambda functions
  c["random_choice"] = randomChoice
  c["random_name"] = randomName
  c["dice"] = diceRoll
  c["random_number"] = randomNumber
  c["random_var"] = randomVar
  c["param"] = param
  
  # Add text manipulation lambda functions
  c["capitalize"] = capitalize
  c["lowercase"] = lowercase
  c["title_case"] = titleCase
  c["pluralize"] = pluralize
  c["repeat"] = repeat
  c["shuffle"] = shuffle
  c["format_list"] = formatList
  
  # Add conditional lambda functions
  c["if_equal"] = ifEqual
  c["if_contains"] = ifContains
  c["if_greater"] = ifGreater
  c["if_less"] = ifLess
  c["if_empty"] = ifEmpty
  c["if_count"] = ifCount
  
  # Add individual characters using Table for proper mustache Value conversion
  for i, character in characters:
    let charKey = "character" & $(i + 1)
    var charTable = initTable[string, string]()
    charTable["name"] = character.name
    charTable["pack_id"] = character.pack_id
    charTable["agent_id"] = character.agent_id
    
    if character.description.isSome:
      charTable["description"] = character.description.get()
    
    if character.personality.isSome:
      charTable["personality"] = character.personality.get()
    
    if character.expertise.len > 0:
      charTable["expertise"] = character.expertise.join(", ")
    
    c[charKey] = charTable
  
  # Add characters array for iteration
  var charactersArray: seq[Table[string, string]] = @[]
  for character in characters:
    var charTable = initTable[string, string]()
    charTable["name"] = character.name
    charTable["pack_id"] = character.pack_id
    charTable["agent_id"] = character.agent_id
    
    if character.description.isSome:
      charTable["description"] = character.description.get()
    
    if character.personality.isSome:
      charTable["personality"] = character.personality.get()
    
    if character.expertise.len > 0:
      charTable["expertise"] = character.expertise.join(", ")
    
    charactersArray.add(charTable)
  
  c["characters"] = charactersArray
  c["character_count"] = characters.len
  
  return c

proc getDynamicCharacterCount*(promptContent: string, dynamicParams: Table[string, string]): int =
  ## Get the required character count, either from fixed value or dynamic param
  let (frontMatter, _) = parseFrontMatter(promptContent)
  
  # If character_count_param is specified, get count from dynamic params
  if frontMatter.character_count_param.len > 0:
    if dynamicParams.hasKey(frontMatter.character_count_param):
      try:
        return parseInt(dynamicParams[frontMatter.character_count_param])
      except:
        raise newException(ValueError, "Invalid character count in param '" & 
          frontMatter.character_count_param & "': " & dynamicParams[frontMatter.character_count_param])
    else:
      raise newException(ValueError, "Character count param '" & 
        frontMatter.character_count_param & "' not found in dynamic params")
  else:
    # Use fixed character count
    return frontMatter.character_count

proc renderPrompt*(promptContent: string, characters: seq[Character], 
                    dynamicParams: Table[string, string] = initTable[string, string]()): RenderedPrompt =
  ## Render a prompt template with character data and dynamic params using mustache templating
  let (frontMatter, body) = parseFrontMatter(promptContent)
  
  # Validate character count matches (either fixed or dynamic)
  let expectedCount = getDynamicCharacterCount(promptContent, dynamicParams)
  if characters.len != expectedCount:
    raise newException(ValueError, 
      "Character count mismatch: prompt template expects " & $expectedCount & 
      " but " & $characters.len & " provided")
  
  # Store vars and params in globals for lambda functions to access
  promptVars = frontMatter.vars
  promptParams = dynamicParams
  
  # Build template context
  let context = buildTemplateContext(characters)
  
  # Render the body with mustache
  let renderedContent = body.render(context)
  
  return RenderedPrompt(
    frontMatter: frontMatter,
    content: renderedContent
  )

proc needsParameters*(promptContent: string): bool =
  ## Check if prompt template requires dynamic parameters to be filled
  let (frontMatter, _) = parseFrontMatter(promptContent)
  return frontMatter.params.len > 0

proc getParameterPrompts*(promptContent: string): Table[string, string] =
  ## Get parameter prompts for AI to fill out
  let (frontMatter, _) = parseFrontMatter(promptContent)
  return frontMatter.params

proc renderPromptWithParams*(promptContent: string, characters: seq[Character], 
                              dynamicParams: Table[string, string]): RenderedPrompt =
  ## Convenience function - same as renderPrompt but more explicit about params
  return renderPrompt(promptContent, characters, dynamicParams)

proc renderPromptFile*(promptPath: string, characters: seq[Character]): RenderedPrompt =
  ## Render a prompt template file with character data
  let content = readFile(promptPath)
  return renderPrompt(content, characters)

# Helper procs for common character creation patterns
proc createCharacter*(name, packId, agentId: string, 
                     description: string = "", 
                     personality: string = "",
                     expertise: seq[string] = @[]): Character =
  ## Create a character with optional fields
  Character(
    name: name,
    pack_id: packId,
    agent_id: agentId,
    description: if description.len > 0: some(description) else: none(string),
    personality: if personality.len > 0: some(personality) else: none(string),
    expertise: expertise
  )

when isMainModule:
  # Test the dynamic prompt generator with dynamic parameters
  echo "Testing dynamic prompt generator with dynamic parameters..."
  
  let dynamicPrompt = """---
name: Dynamic Mad-Libs Adventure
character_count: 2
pack_id: test-pack
vars:
  locations: ["coffee shop", "library", "park"]
  emotions: ["nervous", "excited", "confused"]
params:
  fear: "Your character's greatest fear"
  crush: "Someone your character secretly admires"
  value: "Your self-worth, in monopoly dollars"
  object: "A mysterious object you're carrying"
---

# {{character1.name}} and {{character2.name}}: The {{#param}}object{{/param}} Incident

**Characters:** {{character1.name}} ({{character1.pack_id}}) and {{character2.name}} ({{character2.pack_id}})

**The Setup:**
{{character1.name}} is feeling {{#random_var}}emotions{{/random_var}} because they keep thinking about {{#param}}crush{{/param}}.
Meanwhile, {{character2.name}} is at the {{#random_var}}locations{{/random_var}}, clutching {{#param}}object{{/param}} 
and trying not to think about {{#param}}fear{{/param}}.

**Character Reflection:**
"I may only be worth {{#param}}value{{/param}}," thinks {{character1.name}}, "but at least I'm not afraid of {{#param}}fear{{/param}} like some people."

**The Twist:** 
Both characters realize they've been {{#random_var}}emotions{{/random_var}} about the same thing: {{#param}}crush{{/param}}!

Total characters: {{character_count}}
"""

  let characters = @[
    createCharacter("Alice", "wonderland", "alice", "Curious adventurer", "Brave and inquisitive", @["falling down rabbit holes", "tea parties"]),
    createCharacter("Bob", "builders", "bob", "Construction expert", "Can-do attitude", @["building things", "fixing problems"])
  ]
  
  try:
    # Test 1: Check if prompt template needs parameters
    if needsParameters(dynamicPrompt):
      echo "✅ Prompt template requires dynamic parameters!"
      
      let prompts = getParameterPrompts(dynamicPrompt)
      echo "\n📝 Parameter prompts for AI to fill:"
      for key, prompt in prompts:
        echo "  - ", key, ": ", prompt
      
      # Simulate AI filling out the parameters
      var aiFilledParams = initTable[string, string]()
      aiFilledParams["fear"] = "public speaking"
      aiFilledParams["crush"] = "the mysterious barista"
      aiFilledParams["value"] = "$347"
      aiFilledParams["object"] = "a glowing rubber duck"
      
      echo "\n🤖 AI filled parameters:"
      for key, value in aiFilledParams:
        echo "  - ", key, ": ", value
      
      # Render with dynamic parameters
      echo "\n=== Rendered prompt template with AI parameters ==="
      let rendered = renderPromptWithParams(dynamicPrompt, characters, aiFilledParams)
      echo rendered.content
      
      echo "\n✅ Dynamic parameters test completed!"
    else:
      echo "❌ Prompt template detection failed"
    
  except Exception as e:
    echo "❌ Error: ", e.msg