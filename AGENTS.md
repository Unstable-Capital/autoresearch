# Agent Guide for AutoResearch

This file provides context for AI agents working in this codebase.
Read the [README.md](README.md).

## What This Repo Is

AutoResearch is a harness, not an application. It contains prompts and bash scripts that orchestrate other Claude sessions to conduct research, build prototypes, and evaluate results on external projects. The code you're looking at is the framework itself — the actual research and prototyping work happens in whatever project AutoResearch is symlinked into.

## Repository Structure

- `_common.sh` — Shared configuration and the `run_step` function used by all process scripts. Keep this minimal.
- `run.sh` — Launcher that starts one or more processes in parallel.
- `run_research.sh`, `run_prototype.sh`, `run_evaluate.sh` — Per-process loop scripts. Each sources `_common.sh` and runs its phase(s) in a loop.
- `autoresearch_context.md` — Read by every agent session. Describes framework conventions (file formats, naming, pipeline flow). Must stay project-agnostic.
- `prompts/` — The four phase prompts. These are the most critical files. They control agent behavior.
- `*_template.md` — Templates users copy and customize. Keep generic.
- `context.md`, `research_input.md`, `prototype_input.md`, `evaluate_input.md`, `review_guideline.md` — Project-specific, gitignored. Not part of this repo's source.

## Editing Prompts

The prompts in `prompts/` are the most sensitive files in this repo. When editing them:

- **Critical instructions go at the top AND bottom.** Agents are more likely to follow instructions at the beginning and end of a prompt (primacy/recency effect).
- **Use MUST, not "should" or "please".** Soft language gets ignored in autonomous runs.
- **Be explicit about file paths.** Don't say "save the results" — say "write to `autoresearch-results/ideas/<idea_name>/evaluation/results/<metric_name>.log`".
- **Include a checklist at the end.** The closing checklist is the last thing the agent sees before deciding whether to stop.
- **Keep the phases independent.** Each phase runs as a separate Claude session with no shared memory. All communication happens through files in `autoresearch-results/`. Never assume one phase knows what another did — only what it can read from disk.

## Key Design Decisions

1. **Three independent processes, not one pipeline.** Research, Prototype, and Evaluate run as separate process loops. Each can run alone, and multiple instances can run concurrently. This allows the user to generate ideas first, then prototype in batch, or run everything concurrently.

2. **Prototype uses two phases per iteration.** Plan Prototype and Do Prototype run as separate sessions within the prototype loop, mirroring autoopt's Generate & Plan / Do Task split. This prevents context window degradation during implementation.

3. **File-based communication.** `autoresearch-results/ideas/<idea_name>/idea.md` is the contract between Research and Prototype. `prototype/report.md` is the contract between Prototype and Evaluate. If you change the expected format of these files, update all prompts that read them.

4. **Work queue via filesystem.** Each process discovers available work by scanning the `ideas/` directory:
   - Research: always generates new ideas
   - Prototype: looks for `idea.md` without `prototype/report.md`
   - Evaluate: looks for `prototype/report.md` without `evaluation/report.md`

5. **Commit then revert on failure.** Failed prototypes are committed before being reverted. This preserves the work in git history so it can be recovered or learned from, while keeping the branch clean.

6. **Review loops in Research and Plan Prototype.** Both phases spawn sub-agents to review their output (ideas and plans respectively). The review iterates until the reviewer reports no design-level blockers.

7. **Research uses web tools.** The Research prompt explicitly instructs agents to use web search and web fetch for literature review, code analysis, and reference gathering. This is the key differentiator from autoopt/autodolist where agents only work with local code.

## Testing Changes

There are no automated tests. To verify changes to the framework:

1. Symlink into a project with a working `context.md`, `research_input.md`, `prototype_input.md`, and `evaluate_input.md`
2. Run `bash autoresearch/run_research.sh 1` for a single research iteration
3. Check that `autoresearch-results/ideas/` contains a directory with `idea.md`
4. Run `bash autoresearch/run_prototype.sh 1` for a single prototype iteration
5. Check that the idea directory now has `prototype/plan.md` and `prototype/report.md`
6. Run `bash autoresearch/run_evaluate.sh 1` for a single evaluate iteration
7. Check that the idea directory now has `evaluation/report.md`
8. Check that `log.md` has entries for all three phases
9. Check that prototype code was committed to git (and reverted if verification failed)
10. Check that nothing under `autoresearch-results/` was committed

## Common Pitfalls

- **Don't add project-specific content to `autoresearch_context.md` or the prompts.** These are shared across all projects. Project-specific details go in `context.md`, `research_input.md`, `prototype_input.md`, and `evaluate_input.md`.
- **Don't assume the agent will read files it wasn't told to read.** If a prompt needs information from a file, it must explicitly say "Read file X".
- **Don't merge the Plan Prototype and Do Prototype phases.** The two-phase split is load-bearing. Implementation generates too much output to share a session with planning.
- **`autoresearch-results/` lives in the target project, not here.** This repo is the framework. Results are created in whatever project the user symlinks this into.
- **The Research agent has web access.** Unlike autoopt/autodolist agents that only work with local code, the Research agent uses web search and web fetch. The prompts must explicitly instruct this behavior since it's not the default assumption.
