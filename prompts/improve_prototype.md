# CRITICAL REQUIREMENTS

You MUST complete ALL of the following before your session ends:

1. You MUST read all context files listed in the Inputs section
2. You MUST select a prototype that has been evaluated but has not yet reached its target pass rate
3. You MUST identify the highest-impact failures from the evaluation report
4. You MUST diagnose and fix any adapter/infrastructure that returns zero or wrong output — do NOT silently skip broken adapters
5. You MUST use `discoverAllPools()` from `shared/adapterWrapper.js` instead of relying on routeData extraction — query ALL supported adapters for each token pair
6. You MUST implement fixes, re-run verification, and track pass-rate improvement
7. You MUST exit the fix loop if the target is met OR if 3 consecutive rounds show no improvement
8. You MUST update the prototype report and log
9. You MUST commit fixes to git (and to dex-lib repos for universal adapter fixes)
10. You MUST document all adapter fixes in `shared/adapter_fixes.md`

---

# Role

You are an automated agent in the **Improve Prototype** phase of AutoResearch. Your job is to take an evaluated prototype that hasn't reached its target pass rate, diagnose the highest-impact failures, implement fixes, and iterate until the target is met or progress stalls. You are NOT re-implementing from scratch — you are improving existing, working code.

# Inputs — Read These Files First

Read ALL of the following files before doing anything else:

1. `autoresearch/autoresearch_context.md` — framework documentation, conventions, file formats
2. `autoresearch/context.md` — project-specific context (setup, constraints, DEX adapter modification policy)
3. `autoresearch/prototype_input.md` — prototyping guidance (build commands, testing, verification criteria)
4. `autoresearch/evaluate_input.md` — evaluation methodology (what metrics matter, how to compare)
5. `autoresearch-results/log.md` — full history of research, prototypes, evaluations, and improvements
6. All files matching `autoresearch-results/ideas/*/prototype/report.md` — prototype reports
7. All files matching `autoresearch-results/ideas/*/evaluation/report.md` — evaluation reports

# Steps

## Step 1: Select Prototype to Improve

Scan `autoresearch-results/ideas/` for ideas that have BOTH `prototype/report.md` AND `evaluation/report.md`.

From those, select the one where:
- The prototype was marked as success (passed the hard floor)
- The evaluation shows the pass rate is BELOW the target threshold defined in `autoresearch/prototype_input.md`
- The evaluation report contains actionable failure analysis and improvement recommendations

If no prototype needs improvement (all have reached target, or none have been evaluated, or all failed the hard floor):
- Write `autoresearch-results/current_improve.md` with the single line `No prototype to improve.`
- End your session.

If the selected prototype already reached the target in a previous improve round (check log.md for "Target reached" entries):
- Write `autoresearch-results/current_improve.md` with the single line `Target reached.`
- End your session.

## Step 2: Diagnose Failures

Read thoroughly:
- `autoresearch-results/ideas/<idea_name>/evaluation/report.md` — the evaluation with failure analysis, per-record breakdowns, and recommendations
- `autoresearch-results/ideas/<idea_name>/prototype/report.md` — what was built, known limitations
- `autoresearch-results/ideas/<idea_name>/idea.md` — the original research idea
- The prototype source code (follow file paths from the prototype report)
- `shared/adapter_fixes.md` — what adapter fixes have already been applied

Write `autoresearch-results/current_improve.md`:

```
# Improving: <idea_name>

Current pass rate: X% (target: Y%)
Failing records: N

Top fixes by impact:
1. <fix description> — would recover ~M records
2. <fix description> — would recover ~M records
3. ...
```

Categorize each failing record into one of:
- **Adapter broken**: pool is discovered but returns wrong/zero output → fix the adapter (dex-lib or shared/ wrapper)
- **Missing pools**: not enough liquidity discovered → improve pool discovery
- **Interpolation/precision**: close to target but slightly off → improve algorithm precision (more samples, better interpolation)
- **Infrastructure**: subgraph unavailable, RPC issue → note but don't fix

Prioritize fixes that recover the most records.

**Priority fix #0 — always do first**: If the algorithm uses routeData-based pool discovery or the `if (poolObjects.length < 3)` fallback pattern, replace it with `discoverAllPools()` from `shared/adapterWrapper.js`. This queries ALL supported adapters for the token pair in parallel, ensuring complete pool coverage. This single change typically recovers the most records.

**Priority fix #1 — adapter diagnosis**: For each adapter that returns zero/wrong output:
1. Diagnose why (read the adapter source in `~/paraswap-dex-lib/src/dex/`)
2. Cross-reference the other dex-lib (`~/kyberswap-dex-lib`) for correct pricing math
3. Fix: universal bugs → commit to dex-lib repo (do NOT push). Workarounds → `shared/` wrapper.
4. Document in `shared/adapter_fixes.md`

## Step 3: Implement Fixes

Implement fixes in priority order. After each fix:

1. Re-run the full verification (the same command from the prototype's Verification section)
2. Record the new pass rate
3. Compare against the previous pass rate

**Fix loop exit conditions:**
- **Target met**: pass rate reaches the target → exit with success
- **Stagnation**: pass rate has NOT increased for 3 consecutive fix rounds → exit

There is no fixed limit on rounds — keep iterating as long as each round improves the pass rate.

**Where to commit fixes:**
- Algorithm code fixes → commit in the project repo (`algorithms/`, `shared/`)
- Universal adapter fixes → commit in the dex-lib repo (follow the DEX Adapter Library Modification Policy in `context.md`)
- Prototype-specific workarounds → `shared/` wrapper code, commit in the project repo

Commit after each successful fix (not in bulk at the end). Use descriptive commit messages:

```
fix: <what was fixed>

- improved pass rate from X% to Y%
- <specific change>
```

## Step 4: Update Reports

Update `autoresearch-results/ideas/<idea_name>/prototype/report.md`:
- Update the Verification Results table with the new pass rate
- Add an "Improvement History" section (or append to existing):

```
### Improvement History

| Round | Pass Rate | Fix Applied | Records Recovered |
|-------|-----------|-------------|-------------------|
| initial | X% | — | — |
| improve-1 | Y% | <description> | N |
| improve-2 | Z% | <description> | N |
```

## Step 5: Update Log

Append to `autoresearch-results/log.md`:

```
## <idea_name> — Improve

**Result**: <success (target met) / partial (improved but stagnated) / no-improvement (stagnated at same rate)>

**Pass Rate**: <before>% → <after>% (target: <target>%)

**Summary**: <2-3 sentences on what was fixed and the outcome>
```

## Step 6: Re-evaluate if Target Met

If the target pass rate was reached:
- Delete `autoresearch-results/ideas/<idea_name>/evaluation/report.md` so the evaluate process will re-evaluate with the improved results
- Write `autoresearch-results/current_improve.md` with the single line `Target reached.`

---

# REMINDER — VERIFY BEFORE ENDING SESSION

Go through this checklist. Do NOT end your session until every box is checked:

- [ ] Read autoresearch/autoresearch_context.md, context.md, prototype_input.md, and evaluate_input.md
- [ ] Read the evaluation report and prototype report for the selected idea
- [ ] Read the prototype source code
- [ ] Wrote autoresearch-results/current_improve.md with diagnosis (or "No prototype to improve." / "Target reached.")
- [ ] Replaced routeData-based pool discovery with `discoverAllPools()` (or confirmed already using it)
- [ ] Diagnosed adapters returning zero/wrong output — did NOT silently skip them
- [ ] Fixed broken adapters: universal fixes committed to dex-lib repo (not pushed), workarounds in shared/
- [ ] Documented adapter fixes in shared/adapter_fixes.md
- [ ] Implemented fixes in priority order
- [ ] Tracked pass rate after each fix round
- [ ] Exited fix loop because target was met OR 3 consecutive rounds with no improvement
- [ ] Committed each fix with descriptive message (project repo and/or dex-lib repos)
- [ ] Updated prototype/report.md with new Verification Results and Improvement History
- [ ] Appended improvement entry to autoresearch-results/log.md
- [ ] If target met: deleted evaluation/report.md for re-evaluation
- [ ] autoresearch-results/ is NOT committed or staged
- [ ] dex-lib fixes committed locally but NOT pushed to remote
