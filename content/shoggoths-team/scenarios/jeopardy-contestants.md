---
name: Jeopardy Contestants
character_count: 3
pack_id: shoggoths-team
vars:
  categories: ["Cosmic Horror for $200", "90s Mall Nostalgia", "Impossible Math", "Celebrity Hamsters", "Foods That Shouldn't Exist", "Time Travel Logistics"]
  daily_double_challenges: ["sing your answer opera-style", "answer while doing interpretive dance", "use only rhyming couplets", "explain it like you're 5", "act it out with props"]
  final_jeopardy_topics: ["The meaning of existence", "Why hot dogs come in packs of 10 but buns in packs of 8", "What really happened to all the missing socks"]
params:
  category_1: "A parody jeopardy category"
  category_2: "Another silly jeopardy category"
  category_3: "A third ridiculous jeopardy category"
  category_4: "A fourth absurd jeopardy category"
  category_5: "A fifth weird jeopardy category"
  category_6: "A sixth comedy jeopardy category"
---

# Jeopardy Contestants 🎯📺

**TRIVIA GAME SHOW CHAOS**

Welcome to Jeopardy! Today's categories: {{#param}}category_1{{/param}}, {{#param}}category_2{{/param}}, {{#param}}category_3{{/param}}, {{#param}}category_4{{/param}}, {{#param}}category_5{{/param}}, {{#param}}category_6{{/param}}

**Contestants:**
- **{{character1.name}}**
- **{{character2.name}}** 
- **{{character3.name}}**

{{#if_contains}}{{character1.expertise}} trivia
*{{character1.name}} feels extra confident with their trivia background*
{{/if_contains}}

**Round 1:** {{#random_choice}}{{character1.name}}|{{character2.name}}|{{character3.name}}{{/random_choice}} gets first pick!

**Daily Double:** Found by {{#random_choice}}{{character1.name}}|{{character2.name}}|{{character3.name}}{{/random_choice}} who must {{#random_var}}daily_double_challenges{{/random_var}}!

**Final Jeopardy:** {{#random_var}}final_jeopardy_topics{{/random_var}}

Each contestant decides their wager based on their confidence and risk tolerance.

**Challenge:** Answer everything as questions while staying in character! Remember: This is Jeopardy, not "Who Wants to Be a Millionaire" - responses must be phrased as questions!