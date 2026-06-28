---
name: git-commits
description: Use when creating git commits, reviewing commits, deciding how to structure changes into commits, or discussing version control history.
---

# Rules for git commits

## What belongs in a commit

- A commit should represent one thematic change. Ask: does the commit message describe a single thing?
- Keep related work together. Do not split a cohesive change into multiple commits just to keep commits small.
- If you create utility modules, helpers, or shared infrastructure while building a feature, those are often good candidates for separate commits.
- A commit can touch many files if the change is uniform across all of them (for example, renaming a function everywhere it is used).
- Keep whitespace-only or reformatting changes separate from logic changes.

## Commit message style

- Use the imperative mood in the subject line ("Add feature", not "Added feature" or "Adding feature")
- Start with a capital letter
- Do not end the subject line with a period
- Keep the subject line concise (50 characters or fewer when possible; 72 max)
- Use the body to explain _what_ and _why_, not _how_
- Separate subject from body with a blank line

## Message structure

```
Summarize changes in 50 characters or less

More detailed explanatory text, if necessary. Wrap it to about 72
characters. The blank line separating the summary from the body is
critical.

- Bullet points are okay
- Use a hanging indent if a bullet wraps
```

## Subject examples

- `Add user authentication with tokens`
- `Resolve race condition in stream reset`
- `Extract validation logic into Changeset module`
- `Update LiveView stream usage examples`

## Phoenix / Elixir specifics

- Mention the affected context (for example, `Accounts.create_user/2`) in the body when a public API changes
- For schema or migration changes, briefly note the motivation
- If a commit removes or renames a module, mention it in the body for grep-ability
- Reference PR or issue numbers in the body (not the subject)

## What to avoid

- Vague subjects like `Update`, `Fix bug`, or `WIP`
- Mixing formatting changes with logic changes in the same commit
- Pasting error stack traces or raw diffs into the body
- Non-ASCII or emoji in the subject line
