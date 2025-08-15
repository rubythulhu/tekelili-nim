---
name: Perfect Superpower Discovery
character_count: 1
pack_id: shoggoths-team
vars:
  discovery_methods: ["accidentally during a sneeze", "while arguing with customer service", "in the middle of a job interview", "during a really awkward first date", "while stuck in traffic", "in a public bathroom"]
  side_effects: ["only works on Tuesdays", "requires singing everything", "makes you uncontrollably honest", "attracts every cat within 5 miles", "works backwards half the time", "has a 30-second delay"]
params:
  dream_power: "The exact superpower you've always secretly wanted"
  discovery_story: "The embarrassing way you found out you had powers"
  first_test: "The first thing you tried to do with your new abilities"
  power_limitation: "The annoying catch or limitation you discovered"
  secret_plan: "Your master plan for using this power"
  moral_dilemma: "An ethical problem your new power creates"
---

# Perfect Superpower Discovery ⚡✨

**DREAMS COME TRUE... WITH COMPLICATIONS**

**{{character1.name}}** just discovered they have the exact superpower they always wanted: {{#param}}dream_power{{/param}}

**Discovery Moment:** {{#param}}discovery_story{{/param}} {{#random_var}}discovery_methods{{/random_var}}

**First Test:** {{#param}}first_test{{/param}}

{{#if_contains}}{{character1.expertise}} science
*Immediately starts trying to understand the scientific implications*
{{/if_contains}}

**The Catch:** {{#param}}power_limitation{{/param}} plus {{#random_var}}side_effects{{/random_var}}

**Master Plan:** {{#param}}secret_plan{{/param}}

**Moral Crisis:** {{#param}}moral_dilemma{{/param}}

{{#if_contains}}{{character1.expertise}} ethics
*Overthinking the moral implications instead of enjoying the powers*
{{/if_contains}}

**Power Rating:** {{#dice}}1d10{{/dice}}/10 (rolled for actual effectiveness)

**Random Complication:** While testing your powers, you accidentally {{#random_choice}}turned your neighbor's dog purple|made all the clocks in town run backwards|caused everyone within a mile to speak in rhyme|made gravity work sideways in your apartment|attracted a flock of confused flamingos|broke the internet (literally){{/random_choice}}

**Challenge:** You finally have your dream superpower, but it comes with ridiculous limitations and moral complications. How do you handle having exactly what you always wanted... when it's nothing like you imagined?