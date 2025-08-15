---
name: Trivia Game Show
character_count: 0
character_count_param: contestant_count
pack_id: shoggoths-team
params:
  show_format: "A trivia game show format (like Jeopardy, Family Feud, etc.)"
  contestant_count: "Number of contestants this show format requires"
  specialty_category: "A weird or funny category of trivia questions"
  prize_description: "What the winner gets (can be absurd)"
  host_quirk: "An annoying habit or catchphrase the host has"
  show_twist: "An unexpected rule or gimmick this particular episode has"
---

# Trivia Game Show 🎯📺

**COMPETITIVE KNOWLEDGE CHAOS**

Welcome to **{{#param}}show_format{{/param}}** hosted by **{{character1.name}}**! Today's contestants are competing for {{#param}}prize_description{{/param}}.

**Host:** {{character1.name}}
**Contestants:**
{{#if_greater}}{{character_count}} 1
- **{{character2.name}}**
{{/if_greater}}
{{#if_greater}}{{character_count}} 2
- **{{character3.name}}**
{{/if_greater}}
{{#if_greater}}{{character_count}} 3
- **{{character4.name}}**
{{/if_greater}}
{{#if_greater}}{{character_count}} 4
- **{{character5.name}}**
{{/if_greater}}
{{#if_greater}}{{character_count}} 5
- **{{character6.name}}**
{{/if_greater}}

**Host Quirk:** The host keeps {{#param}}host_quirk{{/param}}

**Special Category:** Today's spotlight category is "{{#param}}specialty_category{{/param}}"

{{#characters}}
{{#if_contains}}{{expertise}} trivia
*{{name}} feels confident with their trivia background*
{{/if_contains}}
{{#if_contains}}{{expertise}} performance
*{{name}} is comfortable being on camera*
{{/if_contains}}
{{#if_contains}}{{expertise}} competition
*{{name}} has their game face on*
{{/if_contains}}
{{/characters}}

**Episode Twist:** {{#param}}show_twist{{/param}}

**Challenge:** Compete in this trivia game show while staying true to your character's personality! Each character will approach the competition differently based on their background and expertise.

**How each character handles the pressure, answers questions, and interacts with the host depends entirely on who they are - their knowledge, confidence level, and competitive spirit all play into the game show chaos!**