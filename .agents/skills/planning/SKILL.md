---
name: planning
description: Use when the user explicitly asks for a plan or wants to plan a coding task.
---

# Generating a plan for a coding task

- Only create a plan when the user explicitly asks for one.
- **Never** make code changes while planning.
- Use tools to read code, explore the codebase, or search for context that informs the plan.
- Write the plan to `.agents/plans/<YYYYMMDD>-<plan_name>.md`.
- Get the current date with `date +%Y%m%d`.
- Use kebab-case for `<plan_name>`. Keep it short and descriptive.
- Wait for explicit user approval (e.g., "approved", "go ahead", "LGTM") before executing the plan.
- If the user modifies the plan request, update the existing plan file in place.

## Plan format

Every plan file must have:

1. **Front-matter with status**
2. **Objective**: One sentence describing the goal.
3. **Context**: What was discovered during exploration. Files, modules, or APIs involved.
   - Omit anything that would be known to the agent at build time - e.g. AGENTS.md rules
   - Link to, rather than repeat, interesting files that help the build agent avoid re-discovery
4. **Steps**: Numbered, actionable items. Each step should be small enough to verify independently.
   - Include expected file changes per step.
   - Note any tests to add or run.
5. **Definition of Done**: Clear criteria for success.

### Example plan file

```markdown
---
status: draft
created: 2026-04-25
---

# Add pagination to user index

## Objective

Add cursor-based pagination to the `/users` endpoint.

## Context

- `UserController.index/2` currently returns all users.
- The `Accounts` context has `Accounts.list_users/0` but no query limit.
- Route is defined in `router.ex` as `get "/users", UserController, :index`.

## Steps

1. Add `Accounts.list_users/1` accepting a `limit` and `cursor`.
2. Update `UserController.index/2` to read `limit` and `cursor` params.
3. Add pagination metadata to the JSON response.
4. Update existing tests in `user_controller_test.exs`.
5. Run the full test suite to confirm nothing else breaks.

## Definition of Done

- `/users?limit=10` returns at most 10 users.
- `/users?limit=10&cursor=<cursor>` returns the next page.
- All tests pass.
- API response includes `next_cursor` when more pages exist.
```

## Status values

- `draft`: Just written, awaiting user review.
- `approved`: User has given explicit go-ahead.
- `in_progress`: Agent is currently executing steps.
- `completed`: All steps done and verified.
- `abandoned`: User rejected or superseded the plan.

## Approval workflow

1. Write the plan file.
2. Present the plan path and a brief summary to the user.
3. Ask for approval explicitly.
4. On approval: update status to `approved`, then execute steps.
5. On rejection: update status to `abandoned` and stop.
