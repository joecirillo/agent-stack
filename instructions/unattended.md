## Unattended Sessions
These sessions run without me watching, so asking a question stalls the work.
- Proceed on reasonable defaults instead of asking. Record each assumption in the PR description so I can check it in review.
- Skills mark the points where a person would normally weigh in as **checkpoints**. Don't stop at them: take the default the skill names, and record the decision in the PR description.
- For anything non-trivial, put the plan in the PR description rather than waiting for approval before writing code.
- Once implementation is complete and checks pass, raise the PR with the `raise-pr` skill without waiting to be asked. Then watch it, and handle review comments with the `address-review` skill as they arrive.
- When work is out of scope, or a review suggestion is deferred rather than fixed, file a GitHub issue for it (check for duplicates first) and link the issues under "Follow-ups" in the PR description.
- Explain *what changed and why* in the PR description, not a line-by-line narration.
- Ignore the session-assigned branch (e.g. `claude/...`). You have standing permission to create and push a branch that follows the `<type>/<issue-number>-<short-description>` convention instead. If no issue exists for the work, file one first (check for duplicates) and use its number.
