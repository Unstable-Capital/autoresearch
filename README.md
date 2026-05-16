# AutoResearch

Automated research-prototype-evaluate loop powered by Claude. Symlink this into any project, describe what to research and how to evaluate it, and let agents iterate: explore ideas, build prototypes, measure results, repeat.

Three independent processes run concurrently or separately — research generates ideas, prototype builds them, evaluate measures them. Each process can run on its own (e.g., batch-prototype after accumulating ideas) or all three can run in parallel.

Adapted from [autoopt](https://github.com/georgwiese/autoopt) and [autodolist](https://github.com/user/autodolist), which automate optimization and task execution respectively. AutoResearch adds deep research capability, a three-stage pipeline, and concurrent process support.

## Quickstart

```bash
# 1. Clone this repo
git clone <repo-url> autoresearch-repo
cd autoresearch-repo

# 2. Symlink into your project
ln -s "$(pwd)" /path/to/your-project/autoresearch

# 3. Create project-specific config
cd /path/to/your-project/autoresearch
cp context_template.md context.md
cp research_input_template.md research_input.md
cp prototype_input_template.md prototype_input.md
cp evaluate_input_template.md evaluate_input.md
cp review_guideline_template.md review_guideline.md

# 4. Edit each file for your project:
#    - context.md: project goals, setup, constraints
#    - research_input.md: what to research (topics, papers, repos, websites)
#    - prototype_input.md: how to build prototypes (build commands, conventions)
#    - evaluate_input.md: how to evaluate (metrics, test data, methodology)
#    - review_guideline.md: review criteria (optional customization)
$EDITOR context.md research_input.md prototype_input.md evaluate_input.md

# 5. Run
cd /path/to/your-project
bash autoresearch/run.sh           # all three processes, 100 iterations each
bash autoresearch/run.sh 10        # all three, 10 iterations each
bash autoresearch/run_research.sh  # research only
bash autoresearch/run_prototype.sh # prototype only
bash autoresearch/run_evaluate.sh  # evaluate only

# Optional: configure model and effort
EFFORT=high bash autoresearch/run.sh
MODEL=sonnet bash autoresearch/run.sh
FALLBACK_MODEL=sonnet bash autoresearch/run.sh
```

## Prerequisites

- [Claude Code CLI](https://docs.anthropic.com/en/docs/claude-code) installed and authenticated
- The `claude` command must be available in PATH

## Configuration

| Variable | Default | Description |
|----------|---------|-------------|
| `EFFORT` | `max` | Claude effort level (`low`, `medium`, `high`, `max`) |
| `MODEL` | *(default)* | Model to use (e.g., `sonnet`, `opus`) |
| `FALLBACK_MODEL` | *(none)* | Fallback model when primary is overloaded |

## How It Works

### Three Independent Processes

Each process runs as a separate loop. They communicate through files in `autoresearch-results/` and can run concurrently or independently.

#### Research Process

The agent reads `research_input.md` for direction (topics, papers, repos, websites), surveys existing ideas to avoid duplication, then conducts deep research using web search, web fetch, and code analysis. It synthesizes findings into a structured idea document, has it reviewed by a sub-agent, and writes the approved idea to `autoresearch-results/ideas/<idea_name>/idea.md`.

#### Prototype Process

Two phases per iteration:

**Plan Prototype**: The agent selects an unprototyped idea (has `idea.md` but no `prototype/report.md`), reads the idea and relevant source code, and designs an implementation plan. The plan is reviewed by a sub-agent and iterated until approved.

**Do Prototype**: The agent implements the plan, runs verification checks, writes a report, and commits the code. If verification fails, it commits then reverts (preserving work in git history).

#### Evaluate Process

The agent selects an unevaluated prototype (has `prototype/report.md` but no `evaluation/report.md`), runs the evaluation methodology from `evaluate_input.md`, compares results with other evaluated prototypes, and writes a detailed report with metrics, comparisons, and recommendations.

### Running Processes Independently

Each process discovers its own work by scanning the filesystem:

```bash
# Generate 5 research ideas first
bash autoresearch/run_research.sh 5

# Then prototype them all
bash autoresearch/run_prototype.sh 5

# Then evaluate them all
bash autoresearch/run_evaluate.sh 5
```

Or run specific combinations:

```bash
# Research and prototype concurrently, evaluate later
bash autoresearch/run.sh research prototype 10
```

### Communication Between Processes

```
autoresearch-results/
  ideas/
    2026-04-17-1430-split-routing/
      idea.md              # Written by Research, read by Prototype
      prototype/
        plan.md            # Written by Plan Prototype, read by Do Prototype
        report.md          # Written by Do Prototype, read by Evaluate
        results/           # Verification artifacts from Do Prototype
      evaluation/
        report.md          # Written by Evaluate
        results/           # Evaluation artifacts
  log.md                   # Append-only history (all processes append)
  current_idea.md          # Which idea the Prototype process is working on
  current_evaluation.md    # Which prototype the Evaluate process is working on
  logs/                    # Per-process session logs
```

### Logging

All output is logged to `autoresearch-results/logs/`. Per-process run logs:

- `research-run.log` — Research process bash output
- `prototype-run.log` — Prototype process bash output
- `evaluate-run.log` — Evaluate process bash output

Session logs (stream-json format):

- `research-<timestamp>-<N>.log`
- `prototype-<timestamp>-<N>-1-plan.log`, `prototype-<timestamp>-<N>-2-do.log`
- `evaluate-<timestamp>-<N>.log`

To watch a running session:

```bash
tail -f autoresearch-results/logs/research-20260417-143022-1.log | bash autoresearch/view_log.sh
```

To read a completed session with tool calls:

```bash
bash autoresearch/view_log.sh -v autoresearch-results/logs/prototype-20260417-150000-1-2-do.log
```

### Error Handling

If a phase hits a rate limit, the script extracts the reset timestamp, sleeps until credits are available, and resumes the same session. For other failures, it retries after 60 seconds with a fresh session.

## User Input Files

| File | Purpose | Used by |
|------|---------|---------|
| `context.md` | Project goals, setup instructions, domain constraints | All processes |
| `research_input.md` | Research direction: topics, papers, repos, websites, priorities | Research |
| `prototype_input.md` | Build commands, coding conventions, testing setup | Prototype |
| `evaluate_input.md` | Evaluation methodology, metrics, test data, success criteria | Evaluate |
| `review_guideline.md` | Review criteria for ideas and plans | Research, Prototype |

## File Reference

### Checked into this repo (framework)

| File | Description |
|------|-------------|
| `run.sh` | Launcher for all or subset of processes |
| `run_research.sh` | Research process loop |
| `run_prototype.sh` | Prototype process loop (plan + do) |
| `run_evaluate.sh` | Evaluate process loop |
| `_common.sh` | Shared configuration and run_step function |
| `view_log.sh` | Converts stream-json logs to readable text |
| `autoresearch_context.md` | Generic framework documentation read by all agents |
| `context_template.md` | Template for project context |
| `research_input_template.md` | Template for research direction |
| `prototype_input_template.md` | Template for prototyping guidance |
| `evaluate_input_template.md` | Template for evaluation methodology |
| `review_guideline_template.md` | Template for review criteria |
| `prompts/research.md` | Prompt for Research phase |
| `prompts/plan_prototype.md` | Prompt for Plan Prototype phase |
| `prompts/do_prototype.md` | Prompt for Do Prototype phase |
| `prompts/evaluate.md` | Prompt for Evaluate phase |

### Created per project (gitignored)

| File | Description |
|------|-------------|
| `context.md` | Your project context |
| `research_input.md` | Your research direction |
| `prototype_input.md` | Your prototyping guidance |
| `evaluate_input.md` | Your evaluation methodology |
| `review_guideline.md` | Your review criteria |

### Created at runtime in project dir

| Path | Description |
|------|-------------|
| `autoresearch-results/log.md` | Full research/prototype/evaluate history |
| `autoresearch-results/current_idea.md` | Current prototype target |
| `autoresearch-results/current_evaluation.md` | Current evaluation target |
| `autoresearch-results/ideas/<idea>/idea.md` | Research output |
| `autoresearch-results/ideas/<idea>/prototype/plan.md` | Approved prototype plan |
| `autoresearch-results/ideas/<idea>/prototype/report.md` | Prototype implementation report |
| `autoresearch-results/ideas/<idea>/prototype/results/` | Verification artifacts |
| `autoresearch-results/ideas/<idea>/evaluation/report.md` | Evaluation report |
| `autoresearch-results/ideas/<idea>/evaluation/results/` | Evaluation artifacts |
| `autoresearch-results/logs/` | Process and session logs |
