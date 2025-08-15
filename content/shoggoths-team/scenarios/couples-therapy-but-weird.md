---
name: Couples Therapy But Weird
character_count: 2
pack_id: shoggoths-team
vars:
  relationship_types: ["incompatible AIs", "cosmic entities with conflicting physics", "roommates who share one body", "time travelers from different eras", "competing food truck owners", "divorced GPS systems"]
  therapy_exercises: ["trust falls", "communication mirroring", "expressing feelings through interpretive dance", "building something together with Play-Doh", "role reversal exercise"]
  breakthrough_moments: ["sudden realization they're actually the same person", "discovering they both hate the same thing", "realizing the problem was inside them all along", "finding out they're secretly related", "accepting they're perfect opposites"]
params:
  biggest_complaint: "Your biggest grievance against your 'partner'"
  secret_admiration: "One thing you secretly appreciate about them"
  relationship_origin: "How did this bizarre relationship even start?"
  therapy_goal: "What you hope to achieve in counseling"
  homework_sabotage: "How you plan to mess up the homework assignment"
---

# Couples Therapy But Weird 💕🛋️

**RELATIONSHIP COUNSELING CHAOS**

**The "Couple":** {{character1.name}} and {{character2.name}} - {{#random_var}}relationship_types{{/random_var}}

**Relationship Origin:** {{#param}}relationship_origin{{/param}}

**Session Opening:**
- **{{character1.name}}'s Complaint:** {{#param}}biggest_complaint{{/param}}
- **{{character2.name}}'s Secret:** {{#param}}secret_admiration{{/param}}

**Therapy Goal:** {{#param}}therapy_goal{{/param}}

**Today's Exercise:** {{#random_var}}therapy_exercises{{/random_var}}

{{#if_contains}}{{character1.expertise}} psychology
*{{character1.name}} keeps trying to psychoanalyze the therapist instead*
{{/if_contains}}

{{#if_contains}}{{character2.expertise}} performance
*{{character2.name}} treats every exercise like a dramatic performance*
{{/if_contains}}

**Breakthrough Moment:** {{#random_var}}breakthrough_moments{{/random_var}}

**Homework Assignment:** Practice active listening for 10 minutes daily
**Sabotage Plan:** {{#param}}homework_sabotage{{/param}}

**Challenge:** Navigate this absurd "relationship" dynamic while actually engaging with therapeutic concepts. Can these two incompatible beings find common ground, or will therapy make things wonderfully worse?