# Changelog

All notable changes to this repository's skills are documented here.
Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/);
versioning: [SemVer](https://semver.org) on the plugin manifest
(breaking skill-interface change → major, new skill → minor, fix → patch).

## [Unreleased]

## [0.3.0] - 2026-12-23

### Security
- Report page: a value containing `--->` (a watermark, a title, an owner) closed the provenance
  comment and became live markup, script included. It is now escaped. Re-generate report skills and
  re-render any report built from data you do not control.
- Report page: ECharts now loads with an integrity hash, so a changed file on the CDN does not run.
  It moved from 6.0.0 to 6.1.0, the version AppKit ships. That release also fixes CVE-2026-45249, in
  a chart type the report does not use.
- `governed-report-contract`: the check for viewer-dependent SQL in a shared cache missed
  `current_user` and `session_user` written without parentheses, `user()` and
  `user_identity_attribute_values()`. The catalog allowlist missed tables after a comma.
- `report-to-databricks-app`: materializing into an app with its own SQL deleted those files without
  asking. The first run now stops and lists them; `--prune` replaces them. A symlinked
  `config/queries` is refused; before, the cleanup deleted files in the folder it pointed to.
- The result envelope and the report are written readable by you only.

### Fixed
- Report page: a KPI block dropped its AI summary, its `Partial` flag and every row after the first
  without a word. The summary and the flags now sit under the stat cards.
- Report page: large `DOUBLE` values showed as `1.604847408E9`; `SMALLINT` and `TINYINT` were
  treated as text; one `NaN` in a series blanked every chart; text that looked like `{{BLOCKS}}` was
  expanded.
- Report page: bar charts start at zero. A cut axis made 2.7M look like half of 3.5M.
- Report page: tooltips and SVG output never worked, because the ECharts build in use did not include
  them. Charts now also have screen-reader labels, and a legend when they show several measures.
- Report page: the month bar was off by one (data to June lit up May) and showed one month as two.
  The "older than the contract's limit" line was grey, and nothing said when freshness could not be
  checked at all.
- `governed-report-contract`: valid SQL no longer fails: `EXTRACT(YEAR FROM d)`, `IS DISTINCT FROM`,
  measures named like `Call Count`, catalogs with a hyphen, described `-- @param` lines.
- `governed-report-contract`: these now fail, because they break later: an `ORDER BY` that sits only
  in a window or subquery, `t.*`, a parameter missing from `report.yaml`, a row limit whose `max` is
  above `max_rows`, a `max_lag` nobody can read, a metric key AppKit rejects.
- `governed-report-contract`: the command that records who the queries ran as used an endpoint that
  does not exist.
- `report-skill-builder`: regenerating with `--force` overwrote evals and descriptions you had tuned.
  They are kept.
- `report-skill-builder`: summaries go in single quotes. In double quotes the shell turned `$65M`
  into `5M`. Parameter defaults in the generated command are quoted too.
- `report-skill-builder`: a date without quotes in `report.yaml` crashed the runner after every query
  had run, and a `.DS_Store` in the contract stopped it from starting.
- `report-to-databricks-app`: the app manifest recorded an absolute path from your machine.
- The worked example: the bundle now creates its schema, and the README no longer names a stylesheet
  that is not there.

### Changed
- `report-to-databricks-app`: apps with `identity: user` blocks are scaffolded with the warehouse
  auth mode and `sql` user scope that `.obo.sql` queries need.
- Checked against AppKit 0.117.0. Its query route returns JS numbers since 0.94.1, so the advice about
  `DECIMAL` and `BIGINT` is new: cast to `STRING` when every digit counts. Metric views still return
  strings.
- A chart that cannot load its library shows its rows as a table.
- Two notes about errors in Databricks' own skills are gone, because Databricks fixed them.
- README rewritten around what you get.
- skillskit 0.4 tooling: live evals against a real agent and stricter checks.

### Added
- Graded quality cases for all three skills.
- `make check` and CI run the bundled scripts' self-tests and check that the worked example is what
  the skills generate.

## [0.2.0] - 2026-08-31

### Added
- Adopted the current skillskit gate: executed trigger evals scoring every trigger
  prompt against every skill description (rank-1 routing accuracy 87.2%), a security
  scan over skill content and bundled scripts, ruff lint and format, README-shape
  validation, pre-commit hooks and a write-time lint hook.

### Fixed
- Findings the new lint gate surfaced in this repo's own scripts, fixed at the source;
  where a rule was wrong for a line it is suppressed there with its reason, never by
  dropping the rule.

## [0.1.1] - 2026-08-16

### Added
- `license: MIT` frontmatter on every distributed skill, so the listing carries it.

## [0.1.0] - 2026-08-16

First public release.

### Added
- `governed-report-contract` — authors and validates a versioned report contract (`report.yaml`,
  parametric `queries/*.sql`, metric-view bindings) with a deterministic validator
  (`validate_contract.py`, 30-case self-test) covering parameter parity, total ordering, catalog
  allowlisting, read-only enforcement and identity/cache safety.
- `report-skill-builder` — generates a self-contained report skill from a contract: materialized
  contract copy plus SHA-256 manifest, a Statement Execution runner (polling, chunk pagination,
  principal attestation, parameter bounds), a single-file HTML renderer with a shadcn-style design
  system, and generated evals.
- `report-to-databricks-app` — materializes a contract into an AppKit app (`config/queries/`,
  `config/metric-views/definitions.json`) preserving `.obo.sql` execution identity, with a
  `--check` drift gate for CI.
- `docs/setup-prompt.md` — paste-ready `/goal` running contract → skill → app end to end.
- `examples/monthly-pnl/` — worked example built and run against a real workspace: synthetic P&L
  fact table, a Unity Catalog metric view owning the ratios, the contract, the generated report
  skill, the materialized app config, and a DAB (`bundle validate --strict` passes) that recreates
  it. Includes the real rendered report and result envelope.
- `docs/assets/report-sample.png`, `app-sample.png` and `omnigent-skill-run.png` — 1920x1080
  captures of the rendered report, the running AppKit app, and an agent invoking the generated
  skill end to end, all from a live workspace.

### Changed
- Report engine rebuilt on shadcn/ui tokens and Apache ECharts — the library `@databricks/appkit-ui`
  itself depends on. `assets/report-charts.js` builds plain ECharts `option` objects, so the same
  object renders via `<ReactECharts>` in an AppKit app. ECharts needs no framework, cutting the
  runtime from four scripts (~657 KB) to one (493 KB). Blocks now render as shadcn
  stat cards, chart cards and tables. Chart type follows the data (>= 7 rows area, else bars), the
  axis domain is padded, rounded and labelled "not zero-based" when it is, and every series sets
  `isAnimationActive: false` so static captures are not blank.
- Chart data is embedded as JSON in a `<script>` block, which is a second injection surface: it is
  escaped separately (`<`, `>`, `&` as `\u` escapes) and the self-test asserts nothing can break
  out of the tag.
- The report now needs the network for plots only. Figures, tables, states and provenance render
  without it, and each chart slot carries a visible fallback rather than a blank box.
- Report design reworked into an editorial sheet: cards, chips, badges, small-caps kickers and the
  provenance footer are gone; structure now comes from type and hairlines. Provenance travels with
  the file as an HTML comment instead of a footer table.
- Narrow-range series render as deviation lollipops against the period average — the baseline is
  printed, every point keeps its actual value and a signed difference — instead of zero-based bars
  where every bar looks the same length.
- Period and freshness render as a segmented header rail (one segment per month, covered run
  filled) rather than a row of `key: value` text.
- AI summaries are set as a serif-italic lede with one small `AI` mark, not a bordered card with
  pill chips.
- `render_report.py` gained `--extra-css` so a deployment can layer layout tweaks without forking
  the shipped stylesheet; the watermark block is no longer rendered twice.
- README leads with a 1920x1080 screenshot of the rendered report, plus one of the AppKit app
  showing the same figures. The terminal recording and the composed walkthrough video were dropped
  as noise.
- The app half was verified end to end against a real workspace: `databricks apps init`,
  `materialize_app.py` (which stripped the scaffold's template queries as ungoverned), typegen
  describing all four contract queries against the warehouse, and the app serving the same figures
  the report shows.

### Fixed
- Chart labels were rendering at roughly 12.7px instead of the declared 11px-and-up because the
  SVG carried a `viewBox` but no fixed width, so its text scaled with the geometry. The chart is
  now authored 1:1 (`width`/`height` in real px) and its type raised to 15-16px, which puts it
  above the desk-viewing legibility floor. This is the usual reason charts in generated HTML
  reports come out unreadable.
- Documented the correct Statement Execution path `POST /api/2.0/sql/statements/`; the `/execute`
  form used by the official `databricks-metric-views` skill returns `No API found` (verified
  against a live workspace).
- Recorded that `databricks-apps`' SQL reference is stale in listing `sql.int()` / `sql.float()` as
  non-existent — both are documented in the shipped AppKit docs.

### Removed
- Repository scaffolding placeholder from the skills catalog.
