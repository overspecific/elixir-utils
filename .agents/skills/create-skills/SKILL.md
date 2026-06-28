---
name: create-skills
description: Use when the user asks to create a new skill, add a skill, write a skill, or modify existing skills in the codebase.
---

# Rules for creating skills

- Create skills at `.agents/skills/<skill-name>/SKILL.md`.
- Use kebab-case for the directory name. Keep it short.
- **Always include front-matter** so the skill can be auto-invoked:
  ```yaml
  ---
  name: skill-name
  description: Short description of skill. Use when the user asks about X or needs to do Y.
  ---
  ```
- Start with a clear `# Title` in sentence case.
- Short and punchy beats comprehensive.
- Write rules as imperative commands, not essays.
- Focus on *what the agent should do*, not background theory.
- Use bullet lists for rules, code blocks for examples.
