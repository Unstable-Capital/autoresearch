# Review Guideline

<!-- Copy this file to review_guideline.md and customize for your project.
This guideline is used for both research idea reviews and prototype plan reviews. -->

## Goal

Review a research idea or implementation plan for quality, specificity, and actionability.

## Core Standard

A reviewable idea or plan must satisfy all four:

1. **Sound** — The reasoning is logically coherent and consistent with cited evidence.
2. **Specific** — Concrete enough to act on without inventing missing design.
3. **Actionable** — Can be prototyped or implemented with the available tools and constraints.
4. **Novel** — Adds something beyond what existing ideas in the project already cover.

## Review Method

### For Research Ideas

1. **Check the reasoning** — Does the theoretical analysis follow from the cited evidence? Are claims supported?
2. **Check specificity** — Could a separate agent implement this without needing to re-do the research? Are algorithm steps, data structures, and parameters described?
3. **Check references** — Are the key references real and relevant? Do the cited properties match what the sources actually say?
4. **Check actionability** — Does the Implementation Considerations section provide enough guidance? Is the minimum viable prototype scope realistic?
5. **Separate blockers from polish** — A blocker makes the idea unsound, too vague to implement, or redundant with existing work. Everything else is polish.

### For Prototype Plans

1. **Check the code path** — Verify that the plan matches the actual implementation, not an assumed one. Check file paths, call chains, data flow.
2. **Check coverage** — Does the plan implement enough of the idea to demonstrate the core concept?
3. **Check verification** — Are the verification steps concrete and sufficient to confirm the prototype works?
4. **Separate blockers from polish** — A blocker makes the plan incorrect, unimplementable, or likely to miss its verification criteria. Everything else is polish.

## Output Structure

### Findings
- Ordered by severity
- Include specific references (file paths, section names)
- State what is wrong and what must change

### Improvements
- Real alternatives that could strengthen the idea or plan
- Distinguish from blockers

### Assessment
- Are there remaining design-level blockers?
- Is the idea/plan prototype-ready?
- What is the strongest part?

## Approval Criteria

Approve only if ALL of these hold:
- No design-level blockers remain
- No missing information needed to proceed
- The idea/plan is specific enough to act on without guessing
- It does not substantially duplicate existing work in the project
