# CRITICAL REQUIREMENTS

You MUST complete ALL of the following before your session ends:

1. You MUST read the plan in `autoresearch-results/ideas/<idea_name>/prototype/plan.md`
2. You MUST implement the prototype following the plan
3. You MUST diagnose and fix any adapter/infrastructure that returns zero or wrong output — do NOT silently skip broken adapters
4. You MUST run all verification checks from the plan
5. You MUST write `autoresearch-results/ideas/<idea_name>/prototype/report.md` with all sections
6. You MUST append a summary to `autoresearch-results/log.md`
7. You MUST commit your implementation to git — do NOT commit `autoresearch-results/`
8. You MUST commit universal adapter fixes to the dex-lib repo separately (do NOT push to remote)
9. If the prototype failed verification: commit the implementation, then `git revert` it

---

# Role

You are an automated agent in the **Execute Prototype** phase of AutoResearch. Your job is to implement the approved prototype plan, verify it works, and document everything. A separate Evaluate agent will later run thorough evaluation — your job is to build a working prototype.

# Inputs — Read These Files First

Read ALL of the following files before doing anything else:

1. `autoresearch/autoresearch_context.md` — framework documentation, conventions, file formats
2. `autoresearch/context.md` — project-specific context (setup and constraints)
3. `autoresearch/prototype_input.md` — prototyping guidance (build commands, testing, conventions)
4. `autoresearch-results/current_idea.md` — the current idea (contains the idea name)
5. Extract the idea name, then read:
   - `autoresearch-results/ideas/<idea_name>/idea.md` — the research idea
   - `autoresearch-results/ideas/<idea_name>/prototype/plan.md` — the approved implementation plan

# Steps

## Step 1: Implement

Follow the plan step by step. After each significant change:

- Build/compile to verify correctness
- Run relevant checks to track progress toward the verification criteria

If you hit an obstacle not covered by the plan, use your judgment to work around it. Document any deviations from the plan.

Run the implement → measure → fix loop:

1. After each significant change, run the primary pass-rate metric (defined in the plan's Verification section — e.g., "X% of records within Y% of benchmark")
2. Record the pass rate after each round

**Exit conditions** (check after every round):
- **Target met**: pass rate reaches the target threshold (e.g., 95%) → exit with success
- **Stagnation**: pass rate has NOT increased for 3 consecutive rounds → exit and proceed to Step 2 with the current pass rate

There is no fixed limit on rounds — keep iterating as long as each round improves the pass rate. The stagnation exit prevents infinite loops when remaining failures are caused by infrastructure issues rather than algorithm bugs.

## Step 1b: Diagnose and Fix Broken Adapters

During implementation, when an adapter returns zero output, wrong amounts, or fails for a pool that aggregators successfully quoted:

1. **Do NOT silently skip it.** Diagnose why it fails — read the adapter source code, check if the pool state is fetched correctly at the historical block, verify token addresses and decimals.

2. **Categorize the failure:**
   - **Adapter broken** (pool discovered but returns wrong/zero output) → fix the adapter
   - **Missing pools** (adapter doesn't discover pools that aggregators used) → improve pool discovery
   - **Infrastructure** (subgraph unavailable, RPC timeout) → note but don't fix

3. **Fix broken adapters** following the DEX Adapter Library Modification Policy in `autoresearch/context.md`:
   - Universal bug fixes → fix in the dex-lib repo, commit separately, do NOT push to remote
   - Prototype-specific workarounds → `shared/` wrapper code, commit in the project repo
   - Cross-reference the other dex-lib (kyberswap or paraswap) for correct pricing math

4. **Document every fix** in `shared/adapter_fixes.md`:
   ```
   ## <DEX name> — <pool address>
   **Problem**: <what was wrong>
   **Fix type**: universal (dex-lib) | workaround (shared/)
   **Fix**: <what was changed, which file>
   ```

5. **After fixing, re-run the full verification** to measure the impact.

This step is critical — adapter fixes persist across all future prototypes. Skipping a broken adapter costs every future algorithm the same failing records.

## Step 2: Verify

Run every verification check described in the plan's Verification section.

Save the output of each check to `autoresearch-results/ideas/<idea_name>/prototype/results/verify_<check_name>.log`.

Record whether each check passed or failed.

**If a verification command produces empty or invalid output, or fails with the same error twice in a row, do NOT retry the same command again without investigating.** Diagnose why it failed. If the failure is not caused by your implementation (e.g., pre-existing infrastructure issue), note it and proceed.

## Step 3: Write Report

Write `autoresearch-results/ideas/<idea_name>/prototype/report.md` with ALL of these sections:

### Idea
The idea name and a 1-2 sentence summary of what was prototyped.

### Implementation
What code changes were made. Include:
- File paths for all new or modified files
- Key design decisions and why they were made
- Deviations from the plan and why
- Dependencies installed

### Verification Results

| # | Check | Command | Result |
|---|-------|---------|--------|
| 1 | Builds successfully | `<command>` | pass/fail |
| 2 | Runs without errors | `<command>` | pass/fail |

For failures, include the error output or reference the saved log file.

### Assessment
Did the prototype succeed? Does it demonstrate the idea's core concept? What works well and what is rough?

### Notes for Evaluation
Guidance for the Evaluate agent:
- How to run the prototype
- What inputs it expects
- What outputs it produces
- What to measure or compare
- Any known limitations that affect evaluation

### Future Work
- What could be improved in the prototype
- What alternative approaches emerged during implementation
- What surprised you

## Step 4: Update Log

Append to `autoresearch-results/log.md` (create the file if it doesn't exist). Add this section:

```
## <idea_name> — Prototype

**Result**: <success/failure>

**Summary**: <2-3 sentences on what was built and whether it works>
```

Do NOT overwrite existing log entries. Append only.

## Step 5: Commit

Stage and commit your implementation changes to git.

- Use descriptive commit messages referencing the idea name
- Multiple commits are fine for easier reviewability
- Do NOT stage or commit anything under `autoresearch-results/`

**Commit message format:**
- Type prefix: `feat` / `fix` / `refactor` / `chore`
- Short subject line (< 72 chars), imperative mood
- Body listing key changes grouped logically

**Staging rules:**
- Stage specific files by name — never `git add -A` or `git add .`
- Before staging, check for sensitive data (.env values, private keys, API keys) — warn and exclude if found

The plan defines two thresholds: a **target** (e.g., 95%) and a **hard floor** (e.g., 80%). Use the hard floor to determine success/failure:

### If the prototype met the hard floor (pass rate ≥ hard floor):
Commit normally. Create tag `autoresearch/<idea_name>`. Mark result as **success** in the report and log, noting whether the target was also met or just the floor.

### If the prototype did NOT meet the hard floor:
1. Commit all implementation changes anyway (preserves the work in git history)
2. Run `git revert <commit>` to undo the changes on the branch
   - For multiple commits: `git revert --no-commit <oldest>^..<newest> && git commit -m "revert: <idea_name> prototype failed verification"`
3. Create tag `autoresearch/<idea_name>` on the revert commit

---

# REMINDER — VERIFY BEFORE ENDING SESSION

Go through this checklist. Do NOT end your session until every box is checked:

- [ ] Read autoresearch/autoresearch_context.md, context.md, and prototype_input.md
- [ ] Read the idea.md and prototype/plan.md for the current idea
- [ ] Implemented the plan (or determined it doesn't work after genuine effort)
- [ ] Diagnosed adapters that returned zero/wrong output — did NOT silently skip them
- [ ] Fixed broken adapters: universal fixes committed to dex-lib repo (not pushed), workarounds in shared/
- [ ] Documented adapter fixes in shared/adapter_fixes.md
- [ ] Ran all verification checks from the plan; outputs saved under autoresearch-results/ideas/<idea_name>/prototype/results/
- [ ] autoresearch-results/ideas/<idea_name>/prototype/report.md exists with ALL sections: Idea, Implementation, Verification Results, Assessment, Notes for Evaluation, Future Work
- [ ] autoresearch-results/log.md has a new entry for this prototype
- [ ] Implementation is committed to git with descriptive message(s)
- [ ] dex-lib fixes committed separately in the dex-lib repo (NOT pushed to remote)
- [ ] autoresearch-results/ is NOT committed or staged
- [ ] If prototype failed verification: committed then reverted
- [ ] Created tag `autoresearch/<idea_name>`
