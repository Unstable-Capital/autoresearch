# AutoResearch Framework

AutoResearch is an automated research-prototype-evaluate harness. It uses AI agents to explore a research space, prototype promising ideas, and evaluate prototypes — running as three independent, concurrent processes that communicate through files.

## How It Works

Three processes run independently, each as a loop of agent sessions:

1. **Research** — Explore the research space using web search, code analysis, and literature review. Produce structured, actionable ideas that can be prototyped.
2. **Prototype** — Select an unprototyped idea, plan an implementation, and build a working prototype. Two phases per iteration: Plan Prototype (analysis and planning) and Do Prototype (implementation).
3. **Evaluate** — Select an unevaluated prototype, run the evaluation methodology defined by the user, and produce a structured report with metrics and comparison.

4. **Improve** — Select a prototype that passed the hard floor but hasn't reached the target pass rate. Read the evaluation report's failure analysis, implement fixes in priority order, iterate until the target is met or progress stalls. Single phase per iteration.

The processes communicate through files in `autoresearch-results/`. Each process reads the outputs of upstream processes and writes its own outputs. The processes are independent — each can run on its own, and multiple instances can run concurrently.

## Pipeline Flow

```
Research → writes idea.md → Prototype → writes prototype/ → Evaluate → writes evaluation/
                                                                            ↓
                                                          Improve ← reads evaluation/ → updates prototype/
                                                              ↓
                                                          (re-evaluate when target met)
```

Each process watches for available work:
- **Research**: Always has work (generates new ideas based on research_input.md)
- **Prototype**: Watches for ideas with `idea.md` but no `prototype/report.md`
- **Evaluate**: Watches for ideas with `prototype/report.md` but no `evaluation/report.md`

If a downstream process finds no work, it exits cleanly. Run it again later when upstream has produced new items.

## Directory Structure

### Static files (`autoresearch/`)

These files are part of the framework and do not change during a run:

- `autoresearch_context.md` — This file. Generic framework documentation.
- `context.md` — Project-specific context: goals, domain, constraints.
- `research_input.md` — Research direction: topics, papers, repos, websites, questions.
- `prototype_input.md` — Prototyping guidance: build commands, testing, conventions.
- `evaluate_input.md` — Evaluation methodology: what to measure, how, success criteria.
- `review_guideline.md` — Guidelines for the idea/plan review sub-agents.
- `prompts/` — The four prompt files (research, plan_prototype, do_prototype, evaluate).

### Dynamic files (`autoresearch-results/`)

Created and updated during runs:

- `current_idea.md` — The idea currently being prototyped (overwritten each prototype iteration).
- `current_evaluation.md` — The prototype currently being evaluated (overwritten each evaluate iteration).
- `log.md` — Append-only log of all research, prototype, and evaluation outcomes.
- `ideas/` — One directory per researched idea:
  - `<idea_name>/`
    - `idea.md` — Research output: structured idea with background, approach, references.
    - `prototype/`
      - `plan.md` — Reviewed implementation plan.
      - `report.md` — Prototype implementation report with verification results.
      - `results/` — Verification output artifacts.
    - `evaluation/`
      - `report.md` — Evaluation report with metrics, comparison, and recommendations.
      - `results/` — Raw evaluation output artifacts.
- `logs/` — Per-process session logs and run logs.

## Conventions

### Idea Naming

Format: `YYYY-MM-DD-HHMM-descriptive-name`

Example: `2026-04-17-1430-split-routing-via-convex-optimization`

Use the current date and time when creating the idea. The descriptive name should be kebab-case and indicate the core approach.

### Log Format

`autoresearch-results/log.md` is append-only. Each phase appends one section per idea it processes:

```
## <idea_name> — Research

**Result**: success

**Summary**: <2-3 sentences>
```

```
## <idea_name> — Prototype

**Result**: <success/failure>

**Summary**: <2-3 sentences>
```

```
## <idea_name> — Evaluation

**Result**: <success/failure> — <key metrics>

**Summary**: <2-3 sentences>
```

### Pass Rate Thresholds

Prototype verification uses two thresholds defined in `prototype_input.md`:

- **Target**: The ideal pass rate (e.g., 95% within 0.05%). The implement-fix loop runs until this is met or stagnates.
- **Hard floor**: The minimum acceptable pass rate (e.g., 80% within 0.05%). Above floor → commit as success. Below floor → commit and revert (failure).

The Improve process picks up prototypes that passed the hard floor but not the target, and iterates toward the target.

### Commit Strategy

Only the Prototype process modifies source code and commits to git.

- Prototype implementation changes are committed to the project's git repository.
- `autoresearch-results/` is NEVER committed or staged.
- Commit messages should be descriptive, referencing the idea name.
- If a prototype FAILS verification:
  1. Commit the implementation anyway (preserving it in git history).
  2. Immediately `git revert` the commit(s).
  3. This keeps the branch clean while making the work recoverable.
- After the final commit for each prototype (whether successful or a revert), create a tag: `autoresearch/<idea_name>`.

### Concurrent Execution

The three processes are designed to run concurrently:

- Each process has its own run script (`run_research.sh`, `run_prototype.sh`, `run_evaluate.sh`).
- Each process writes to different files, minimizing conflicts.
- The `run.sh` launcher can start all three or any subset.
- You can also run multiple instances of the same process (e.g., two research agents exploring different directions). Each instance will generate unique idea names (timestamp-based), so there are no naming conflicts.
- For Prototype and Evaluate, concurrent instances may pick up the same work item. The plan.md file serves as a soft claim — if a second instance finds plan.md already exists, it should pick a different idea.
