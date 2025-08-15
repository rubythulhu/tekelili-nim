# Dynamic Prompt Generator Capabilities

The `dynprompt.nim` module provides a powerful mustache-based templating system for generating dynamic prompts with character data, randomization, and AI-filled parameters.

## Core Features

### Template Structure

Dynamic prompt templates use YAML frontmatter followed by mustache template content:

```markdown
---
name: Template Name
character_count: 2
pack_id: example-pack
vars:
  emotions: ["happy", "sad", "excited"]
  locations: ["coffee shop", "library", "park"]
params:
  fear: "Your character's greatest fear"
  crush: "Someone your character secretly admires"
---

# {{character1.name}} and {{character2.name}}: Adventure Time

{{character1.name}} feels {{#random_var}}emotions{{/random_var}} at the {{#random_var}}locations{{/random_var}}.
They're thinking about {{#param}}crush{{/param}} while avoiding {{#param}}fear{{/param}}.
```

### Character Data Integration

Templates automatically receive character information:

- `{{character1.name}}`, `{{character2.name}}`, etc. - Individual character access
- `{{#characters}}...{{/characters}}` - Iterate over all characters
- `{{character_count}}` - Total number of characters

Each character provides:
- `name` - Character display name
- `pack_id` - Character pack identifier
- `agent_id` - Character agent identifier
- `description` - Character description (optional)
- `personality` - Character personality (optional)
- `expertise` - Comma-separated expertise list

## Randomization Functions

### Basic Randomization

- `{{#random_choice}}option1|option2|option3{{/random_choice}}` - Pick random item from pipe-separated list
- `{{#random_name}}{{/random_name}}` - Generate random first/last name combination
- `{{#random_number}}1-100{{/random_number}}` - Random number in range (or `{{#random_number}}50{{/random_number}}` for 1-50)

### Dice Rolling

- `{{#dice}}3d6{{/dice}}` - Roll 3 six-sided dice
- `{{#dice}}1d20+5{{/dice}}` - Roll d20 with +5 modifier
- `{{#dice}}2d8-1{{/dice}}` - Roll 2d8 with -1 modifier

### Variable-Based Randomization

Use frontmatter `vars:` for template-specific randomization:

- `{{#random_var}}var_name{{/random_var}}` - Pick random item from frontmatter variable
- `{{#shuffle}}var_name{{/shuffle}}` - Return shuffled list as pipe-separated string
- `{{#format_list}}var_name{{/format_list}}` - Format as "item1, item2, and item3"

## Dynamic Parameters (AI Mad-Libs)

Templates can define parameters for AI agents to fill:

```yaml
params:
  fear: "Your character's greatest fear"
  object: "A mysterious object you're carrying"
  value: "Your self-worth, in monopoly dollars"
```

Access with: `{{#param}}parameter_name{{/param}}`

### Parameter Workflow

1. Check if template needs parameters: `needsParameters(promptContent)`
2. Get parameter prompts: `getParameterPrompts(promptContent)`
3. AI fills parameters with creative values
4. Render with filled parameters: `renderPromptWithParams(promptContent, characters, aiParams)`

## Text Manipulation Functions

### Case Conversion

- `{{#capitalize}}some text{{/capitalize}}` - CONVERT TO UPPERCASE
- `{{#lowercase}}SOME TEXT{{/lowercase}}` - convert to lowercase
- `{{#title_case}}some text{{/title_case}}` - Convert To Title Case

### Smart Formatting

- `{{#pluralize}}5 item{{/pluralize}}` - "5 items" (handles pluralization rules)
- `{{#pluralize}}1 item{{/pluralize}}` - "1 item"
- `{{#repeat}}3 text to repeat {{/repeat}}` - Repeat content N times

## Conditional Logic Functions

### Value Comparison

- `{{#if_equal}}value1 value2 content{{/if_equal}}` - Show content if values match
- `{{#if_greater}}10 5 big number!{{/if_greater}}` - Show if first > second
- `{{#if_less}}3 10 small number!{{/if_less}}` - Show if first < second

### String Operations

- `{{#if_contains}}{{character1.expertise}} programming tech stuff{{/if_contains}}` - Show if substring found

### Variable Testing

- `{{#if_empty}}var_name fallback content{{/if_empty}}` - Show if variable is empty/missing
- `{{#if_count}}var_name > 3 many items{{/if_count}}` - Test variable list length
  - Supports operators: `>`, `<`, `=`, `>=`, `<=`

## Core API Functions

### Basic Rendering

```nim
# Simple rendering with character data
proc renderPrompt*(promptContent: string, characters: seq[Character], 
                  dynamicParams: Table[string, string] = initTable[string, string]()): RenderedPrompt

# Render from file
proc renderPromptFile*(promptPath: string, characters: seq[Character]): RenderedPrompt
```

### Parameter Management

```nim
# Check if template requires AI-filled parameters
proc needsParameters*(promptContent: string): bool

# Get parameter prompts for AI to fill
proc getParameterPrompts*(promptContent: string): Table[string, string]

# Render with explicit dynamic parameters
proc renderPromptWithParams*(promptContent: string, characters: seq[Character], 
                            dynamicParams: Table[string, string]): RenderedPrompt
```

### Utility Functions

```nim
# Parse frontmatter and body separately
proc parseFrontMatter*(content: string): tuple[frontMatter: PromptFrontMatter, body: string]

# Create character objects
proc createCharacter*(name, packId, agentId: string, 
                     description: string = "", 
                     personality: string = "",
                     expertise: seq[string] = @[]): Character
```

## Use Cases

### Character-Driven Scenarios

Create dynamic scenarios that adapt to specific characters:

```markdown
---
name: Coffee Shop Encounter
character_count: 2
vars:
  situations: ["spilled coffee", "long line", "wifi down", "favorite table taken"]
---

{{character1.name}} and {{character2.name}} both end up at the same coffee shop when {{#random_var}}situations{{/random_var}}.

{{#if_contains}}{{character1.expertise}} technology
{{character1.name}} immediately tries to troubleshoot the situation.
{{/if_contains}}
```

### AI-Interactive Templates

Create templates where AI agents participate in the storytelling:

```markdown
---
name: Mad-Libs Adventure
character_count: 1
params:
  adjective: "Describe something in one word"
  noun: "A random object"
  action: "Something someone might do"
---

{{character1.name}} finds a {{#param}}adjective{{/param}} {{#param}}noun{{/param}} and decides to {{#param}}action{{/param}} with it.
```

### Conditional Character Content

Adapt content based on character traits:

```markdown
---
name: Problem Solving
character_count: 2
vars:
  problems: ["broken code", "server crash", "database corruption"]
---

When faced with {{#random_var}}problems{{/random_var}}:

{{#if_contains}}{{character1.expertise}} debugging
{{character1.name}} immediately starts investigating the root cause.
{{/if_contains}}

{{#if_contains}}{{character2.expertise}} operations
{{character2.name}} focuses on getting systems back online quickly.
{{/if_contains}}
```

## Best Practices

1. **Use frontmatter vars** instead of hardcoded lists in templates
2. **Test parameter prompts** to ensure they're clear for AI agents
3. **Leverage conditional logic** to create character-specific content
4. **Combine randomization with logic** for rich, dynamic experiences
5. **Keep parameter descriptions specific** but not overly restrictive
6. **Use meaningful variable names** in frontmatter for clarity

The dynamic prompt system provides a powerful foundation for creating adaptive, character-aware content that can be enhanced with AI participation through the parameter system.