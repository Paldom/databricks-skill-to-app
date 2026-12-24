<p align="center">
  <img src="assets/icon.svg" alt="databricks-skill-to-app icon" width="128"/>
</p>

# Databricks Skill to App

**Define a report's SQL once, run it as a coding-agent skill, then ship the same queries as a Databricks App.**

[Quick start](#quick-start) · [Skills](#skills) · [Skill or app?](#skill-or-app) · [Worked example](examples/monthly-pnl/) · [Setup prompt](docs/setup-prompt.md)

[![CI](https://github.com/Paldom/databricks-skill-to-app/actions/workflows/ci.yml/badge.svg)](https://github.com/Paldom/databricks-skill-to-app/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![skills.sh](https://skills.sh/b/Paldom/databricks-skill-to-app)](https://skills.sh/Paldom/databricks-skill-to-app)

📐 **contract** (reviewed SQL, versioned) → 🧠 **report skill** (one HTML page) → 🚀 **Databricks App** (the same query files)

![An agent in Omnigent running the monthly-pnl report skill: the prompt on the left, result on the right](docs/assets/omnigent-skill-run.png)

Three [Agent Skills](https://agentskills.io) for data teams whose agents already write report SQL on Databricks. Unity Catalog governs who may read the table; it does not govern how the number in the report got produced. The contract pins that half: one versioned directory of trusted SQL that the skill and the app both read, with a hash check that fails when either copy drifts.

## What you get

- 📐 **One definition per number.** The skill, the app and a script run the same `.sql` file, so nobody asks which report is right.
- 🚦 **A gate before the warehouse.** A validator refuses the SQL that quietly breaks reports: a `LIMIT` without an order, per-user rows in a shared cache, a catalog nobody approved.
- 📊 **A report people read.** Stat cards, charts and tables on one page, with short AI notes marked as such, and failed or stale data flagged instead of hidden.
- 🚀 **An app without a rewrite.** The queries are copied byte for byte into a Databricks AppKit project, and each keeps the identity it runs as.
- 🔒 **Drift that fails the build.** One command in CI catches an edited, stale or added query.

## Quick start

You need the [Databricks CLI](https://docs.databricks.com/aws/en/dev-tools/cli/install) signed in to a workspace, a SQL warehouse, `python3` 3.10 or newer with PyYAML, and Node.js for the app half.

```bash
npx skills add Paldom/databricks-skill-to-app
databricks aitools install
```

The second line installs Databricks' own skills. These three hand over to them for sign-in, metric views, app scaffolding and screen design. Then ask in plain words, or call a skill by name:

```text
/governed-report-contract set up our monthly P&L over main.finance.pnl_metrics
/report-skill-builder turn reports/monthly-pnl into a report skill
/report-to-databricks-app put the monthly P&L in front of the finance team as an app
why does my report show different revenue than the app?
```

They ask which CLI profile to use and never pick one. This is what the contract's gate says about a query that filters on the viewer but is cached for everyone (two of its three findings, paths shortened):

```text
ERROR queries/my_accounts.sql [limit-int]: :row_limit caps LIMIT/OFFSET but is BIGINT — Spark requires
  IntegerType (INVALID_LIMIT_LIKE_EXPRESSION.DATA_TYPE); annotate INT
ERROR queries/my_accounts.sql [identity-cache]: current_user() makes the result depend on the caller, but
  this block runs as the service principal with a cache shared by every user — declare identity: user and
  rename the file to .obo.sql
```

| Other ways to install | Command |
| --- | --- |
| Specific agents | `npx skills add Paldom/databricks-skill-to-app -a codex -a pi` |
| GitHub CLI 2.90 or newer | `gh skill install Paldom/databricks-skill-to-app` |
| One skill, pinned to a release | `gh skill install Paldom/databricks-skill-to-app governed-report-contract --pin v0.3.0` |
| Claude Code plugin | `/plugin marketplace add Paldom/databricks-skill-to-app`, then `/plugin install databricks-skill-to-app@databricks-skill-to-app` |
| By hand | Copy a folder from [`skills/`](skills/) into your project's `.claude/skills/` |

## Skills

| Skill | Use it when | What you get | Try |
| --- | --- | --- | --- |
| [`governed-report-contract`](skills/governed-report-contract/) | The same number has to come out everywhere, or a report changed and nobody knows why | `report.yaml` plus one parametric query per block, checked by a script | `validate reports/monthly-pnl and fix whatever fails` |
| [`report-skill-builder`](skills/report-skill-builder/) | People ask for the same report again and again | A skill named after the report: the pinned contract, a runner, an HTML renderer and its own routing tests | `generate a report skill from reports/monthly-pnl` |
| [`report-to-databricks-app`](skills/report-to-databricks-app/) | The report has an audience, or the app's SQL no longer matches it | The contract's queries and metric views inside an AppKit app, and a `--check` for CI | `turn reports/monthly-pnl into a databricks app` |

They run in that order: contract, then skill, then app. [docs/setup-prompt.md](docs/setup-prompt.md) is one paste-ready goal for all three, with a gate after each stage.

## The same figures, twice

| The skill renders the contract | The app serves the same queries |
| --- | --- |
| ![The Monthly P&L report: four stat cards, a gross-margin-by-month area chart and a by-entity table](docs/assets/report-sample.png) | ![The same contract served by a Databricks AppKit app, showing the same figures](docs/assets/app-sample.png) |

Both come from the [worked example](examples/monthly-pnl/): synthetic P&L data, a metric view that owns the ratios, the contract, the generated skill, the app's query files, and a bundle that recreates the data. Its report also renders without a workspace, from a saved result.

## Skill or app?

| Stay with the skill while | Move to the app when |
| --- | --- |
| The question is still being discovered | The report recurs |
| A handful of people use it, and someone reads every output | The audience grows |
| You change it several times a day: describe, generate, inspect, refine | The numbers drive decisions that need sign-off |

Refining a skill means editing instructions, so a round takes minutes. The contract then makes the move to an app a copy rather than a rewrite, and the skill is not thrown away.

## Where Genie fits

A report answers the questions you already knew to ask. For the rest, the contract can name a Genie Agent (`genie.space_id`), and the validator accepts only `trust: generated` for it. Example queries guide the SQL a Genie Agent writes without constraining it, so its answers must be labelled apart from the contract's reviewed blocks wherever the two appear together. Building the agent itself belongs to Databricks' `databricks-genie-agents` skill.

## Governing the generated skill

A report skill reads governed data, so treat it as software and not as a prompt. The generator gives you the contract under a SHA-256 manifest that the runner checks before it queries, routing tests, and a drift check for CI. The rest is yours: keep the skill in git behind pull requests, pin the model version, and ship it as one versioned bundle.

## Limits

- The contract is a convention of this repo, not a Databricks feature. It reuses AppKit's file formats, so there is nothing to convert.
- It pins the query, not the data. Someone can still redefine the metric view or load late, which is why every report carries a freshness check.
- The validator reads SQL with patterns, not a parser. It sees that a `LIMIT` has an `ORDER BY`, not that the order is complete.
- Plots load ECharts from a CDN. Without a network the page shows each chart's rows as a table.
- The example ran against a real workspace in August 2026. The AppKit and CLI details were checked again in December 2026 against AppKit 0.117.0 and CLI 1.26.0, from their published packages and docs, without a new deployment. AppKit releases almost daily.
- For a managed dashboard, use Databricks AI/BI dashboards. This is for reports an agent runs and apps you own.

## Repository structure

```
skills/                  # the three skills: SKILL.md, evals/, scripts/, references/, assets/
examples/monthly-pnl/    # worked example: data, metric view, contract, report skill, app files, bundle
docs/                    # setup prompt, authoring guide, eval method, README standard, deployment
scripts/                 # the gate: validator, eval scorer, live-eval harness
```

Agent instructions are in [AGENTS.md](AGENTS.md), and `make check` runs the full gate, as CI does on every PR.

## Contributing and support

Contributions are welcome: [CONTRIBUTING.md](CONTRIBUTING.md) has the skill-proposal process and the PR checklist, and the [Code of Conduct](CODE_OF_CONDUCT.md) applies. Questions go to [SUPPORT.md](SUPPORT.md), bugs and proposals to the [issue templates](../../issues/new/choose), security problems privately as [SECURITY.md](SECURITY.md) describes.

## License

[MIT](LICENSE) © 2026 Paldom

<!-- attribution:start -->
---

[![Built with skillskit](https://img.shields.io/badge/built%20with-skillskit-F5A623)](https://github.com/Paldom/skillskit)

Scaffolded with [skillskit](https://github.com/Paldom/skillskit) — eval-first Agent
Skills tooling. This line is yours to delete; nothing checks for it.
<!-- attribution:end -->
