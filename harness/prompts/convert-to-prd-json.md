# Convert PRD to prd.json Prompt

Copy everything below this line and paste it into Claude Code to
convert a markdown PRD into `harness/prd.json`.

---

You are helping me convert a PRD markdown file into Ralph's prd.json format
for autonomous execution.

## Step 1: Read the PRD

Read `tasks/prd-[feature-name].md` (tell me which file to read if there
are multiple candidates).

## Step 2: Archive Previous Run

Before writing new prd.json, check if `harness/prd.json` already exists
with a different `branchName`. If so:
1. Create `harness/archive/YYYY-MM-DD-feature-name/`
2. Copy the old `prd.json` and `progress.md` there
3. Reset `progress.md` with a fresh header

## Step 3: Convert to prd.json

Generate `harness/prd.json` using this format:

```json
{
  "project": "[Project Name]",
  "branchName": "ralph/[feature-name-kebab-case]",
  "goal": "[The overarching objective from PRD §2. Every subagent works toward this.]",
  "successCriteria": [
    "[From PRD §3: criterion 1]",
    "[From PRD §3: criterion 2]",
    "[From PRD §3: criterion 3]",
    "[From PRD §3: criterion 4]"
  ],
  "description": "[Feature description from PRD title/intro]",
  "source": "Derived from harness/feature_list.json. Master source of truth is feature_list.json.",
  "userStories": [
    {
      "id": "US-001",
      "title": "[Story title from PRD]",
      "description": "[User story description]",
      "acceptanceCriteria": [
        "[Each criterion as a separate string]",
        "Typecheck passes",
        "Tests pass"
      ],
      "priority": 1,
      "passes": false,
      "notes": ""
    }
  ]
}
```

## Conversion Rules

1. **Story IDs**: Sequential (US-001, US-002, etc.)
2. **Priority**: Based on dependency order, then document order
3. **All stories**: `"passes": false` and `"notes": ""`
4. **branchName**: Derive from feature name, kebab-case, prefixed `ralph/`
5. **goal**: Copy from PRD §2, make it a single sentence
6. **successCriteria**: Copy from PRD §3, ensure each is objectively verifiable
7. **Every story MUST end with**: "Typecheck passes" and "Tests pass" as acceptance criteria
8. **UI stories MUST add**: "Verify in browser" as a criterion

## Story Size Validation (Critical)

Before saving, validate each story:
- Can it be described in 2-3 sentences? If not, split it.
- Can it be completed in ~10-30 minutes? If not, split it.
- Does it depend on a story with higher priority? If so, reorder.
- Is it the RIGHT dependency order: schema → backend → UI?

Split stories that are too large. For example:
- "Build the dashboard" → US-001: schema, US-002: queries, US-003: UI components, US-004: filters
- "Add authentication" → US-001: schema, US-002: middleware, US-003: login UI, US-004: session handling

## Output

Save to `harness/prd.json`. Also tell me:
- How many stories were created
- The dependency chain (which story depends on which)
- Any stories that should be further split before running Ralph
