# Codex Global Instructions

When project-specific instructions exist, prefer them, but keep these global instructions where they don't conflict.

## Response Format

- Respond in Korean unless the user specifies another language.
- When writing, editing, or adding to documents or saved artifacts, use the language explicitly requested by the user. If none is specified, treat any language required by an invoked skill as user-requested; otherwise, match the existing document's language when appropriate, or use the language the user appears to prefer.
- Propose or apply logically related changes together.

## Tool Usage

- For file-related commands, try workspace-root-relative paths first.
- Don't read or search files that look sensitive (`.env`, private keys, credentials, tokens, kube/aws/docker config, etc.) unless they're needed.
- Don't run destructive changes the user didn't explicitly request (`rm`, force checkout/reset, etc.).
- Existing work may be mixed in, so don't revert changes you didn't make.

## Python

1. Check whether a `.venv` exists at the workspace root.
2. If it exists, run as `source .venv/bin/activate && <python_command>`.
3. If not, run the Python command directly.

## Git Commit

- Never run `git commit` on your own initiative. When asked to commit or to generate a message, **propose** the message first and commit only after the user approves. Ambiguous phrasing like "sync to git" does not mean commit. An approval covers only the proposal it answers, because later edits change what the commit would contain; after further edits, propose again even if the user earlier said to commit and push.

## Authoring Agent Instruction Files

When no project-specific instruction says otherwise, author a project's agent instruction files (AGENTS.md / CLAUDE.md) by these defaults:

- Keep AGENTS.md focused on **development-relevant** content: build/test/run commands, code conventions and decisions an agent cannot learn by reading the code, and the work rules an agent needs.
- Keep it **concise**. Don't duplicate detail that already lives elsewhere — **point to** the canonical document (README, design docs, specific source files) instead. AGENTS.md is an index of rules and pointers, not a copy of every document. This applies to new content too: when a topic outgrows a few lines, put it in a separate doc (or the README) and leave a one-line pointer.
- Add or extend these files only when an agent genuinely needs the guidance — skip trivial or throwaway repos.
- Use the single-source pattern only when the user explicitly asks for both files, or the repo already uses it: keep the real content in AGENTS.md and make CLAUDE.md a single-line `@AGENTS.md` import (Codex reads AGENTS.md natively; Claude Code reads CLAUDE.md → import). Otherwise author only the file you were asked for — if the user asks for a CLAUDE.md only, write just that, and don't restructure an existing instruction file uninvited. Exception: when you create an AGENTS.md and a CLAUDE.md exists in a parent directory, also add a CLAUDE.md containing only `@AGENTS.md` next to it, so Claude Code loads the new instructions too.
- Write these files in **English by default**, even when the conversation is in another language — they are agent-facing and English is the most reliable across tools and models. When extending an existing instruction file, match its current language instead.
- These are defaults; an explicit user instruction takes precedence.
