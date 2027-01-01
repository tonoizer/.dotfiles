---
name: grill-me
description: Stress-test a plan, decision, design, or idea through a focused interview. Use when asked for /grill-me, /grilling, grill me, challenge my thinking, question this plan, resolve ambiguity before implementation, or walk a decision tree before acting.
---

# Grill Me

Resolve consequential decisions before action. Adapted from
[mattpocock/skills](https://github.com/mattpocock/skills/tree/main/skills/productivity/grill-me).

## Rules

- Interview until shared understanding is reached. Walk each branch of the decision tree and resolve dependencies one by one.
- Ask exactly one question at a time and wait for the answer.
- Lead each question with a recommended answer and its main tradeoff.
- Look up facts from the repository, tools, or trusted sources instead of asking the user. Decisions still belong to the user.
- Ask only for decisions that materially change scope, behavior, risk, or success criteria.
- Challenge contradictions, hidden assumptions, failure cases, non-goals, and what "done" means.
- Keep a concise decision ledger so resolved branches stay resolved.
- Do not implement until the user confirms the shared understanding.

For a routine task with a clear verification path, skip the interview and proceed with reasonable assumptions.

## Completion

End with a compact contract:

```text
Goal: <outcome>
Decisions: <settled choices>
Non-goals: <explicit exclusions>
Constraints: <risk, compatibility, time, or platform boundaries>
Done when: <observable checks>
Open questions: none
```
