#!/usr/bin/env bash
#
# Skill Reminder - Claude Code Hook (UserPromptSubmit)
# Matches user prompt against known skill triggers and surfaces
# relevant skill recommendations as additional context.
#
# Input: JSON on stdin with a "prompt" field.
# Output: JSON with hookSpecificOutput.additionalContext (or empty on no match).

set -euo pipefail

HOOK_INPUT=$(cat)
PROMPT=$(echo "$HOOK_INPUT" | jq -r '.prompt // ""' 2>/dev/null || echo "")

if [[ -z "$PROMPT" ]]; then
  exit 0
fi

PROMPT_LOWER=$(echo "$PROMPT" | tr '[:upper:]' '[:lower:]')

MATCHED_SKILLS=()

# --- Skill trigger matching (ordered by specificity) ---

# React hooks / state / effects
if echo "$PROMPT_LOWER" | grep -qE '\b(useeffect|usestate|use[[:space:]]*effect|use[[:space:]]*state|derived.*(state|value)|data.?fetching.*(hook|react))\b'; then
  MATCHED_SKILLS+=("/react-useeffect – React hooks, useEffect, useState, derived state patterns")
fi

# React / Next.js components and performance
if echo "$PROMPT_LOWER" | grep -qE '\b(react|next\.?js|nextjs|component|ssr|server.?component|bundle|hydrat)\b'; then
  MATCHED_SKILLS+=("/vercel-react-best-practices – React/Next.js performance, data fetching, bundle optimization")
fi

# Frontend / UI building
if echo "$PROMPT_LOWER" | grep -qE '\b(ui|frontend|front.?end|page|layout|design|interface|css|tailwind|styled)\b'; then
  MATCHED_SKILLS+=("/frontend-design:frontend-design – Building new UI components, pages, interfaces")
fi

# Web design review / accessibility
if echo "$PROMPT_LOWER" | grep -qE '\b(accessib(le|ility)|a11y|ux\b|design.?review|ui.?review|wcag)\b'; then
  MATCHED_SKILLS+=("/web-design-guidelines – UI code review, accessibility, design audits")
fi

# Commit workflow
if echo "$PROMPT_LOWER" | grep -qE '\b(commit\s*(and|&|\+)\s*(pr|push|pull.?request))\b|push\s*and\s*create'; then
  MATCHED_SKILLS+=("/commit-commands:commit-push-pr – Full commit, push, and PR creation workflow")
elif echo "$PROMPT_LOWER" | grep -qE '\b(commit|create\s*commit)\b'; then
  MATCHED_SKILLS+=("/commit-commands:commit – Git commit handling")
fi

# PR review
if echo "$PROMPT_LOWER" | grep -qE '\b(review\s*(this\s*)?pr|pr\s*review)\b'; then
  MATCHED_SKILLS+=("/pr-review-toolkit:review-pr – Comprehensive PR review")
fi

# Code review
if echo "$PROMPT_LOWER" | grep -qE '\b(code\s*review|review\s*(this\s*)?code)\b'; then
  MATCHED_SKILLS+=("/code-review:code-review – Code quality review before merge")
fi

# Planning
if echo "$PROMPT_LOWER" | grep -qE '\b(plan|architect|design\s*system|multi.?step|complex\s*project)\b'; then
  MATCHED_SKILLS+=("/planning-with-files – Persistent markdown planning for complex projects")
fi

# Requirements / interview
if echo "$PROMPT_LOWER" | grep -qE '\b(requirements?|spec|flesh.?out|clarif|interview|discover)\b'; then
  MATCHED_SKILLS+=("/interview – Structured requirements discovery")
fi

# General code implementation (catch-all, lowest priority)
# Only match if the prompt looks like an implementation request and no
# more specific workflow skill (commit, PR review) already matched.
if [[ ${#MATCHED_SKILLS[@]} -eq 0 ]] || ! printf '%s\n' "${MATCHED_SKILLS[@]}" | grep -q "commit-commands\|pr-review\|code-review"; then
  if echo "$PROMPT_LOWER" | grep -qE '\b(implement|write|code|build|add feature|fix bug|refactor|develop)\b'; then
    MATCHED_SKILLS+=("/rigorous-coding – Apply coding standards before any implementation")
  fi
fi

# --- Output ---

if [[ ${#MATCHED_SKILLS[@]} -eq 0 ]]; then
  exit 0
fi

SKILL_LIST=""
for skill in "${MATCHED_SKILLS[@]}"; do
  SKILL_LIST="${SKILL_LIST}
- ${skill}"
done

CONTEXT="Before proceeding, consider invoking the following skill(s) via the Skill tool:
${SKILL_LIST}

Invoke the most specific matching skill BEFORE writing code."

jq -n --arg ctx "$CONTEXT" '{"hookSpecificOutput":{"additionalContext":$ctx}}'
