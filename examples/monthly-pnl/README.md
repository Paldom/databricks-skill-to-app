# Worked example: Monthly P&L

One governed contract, two consumers, the same numbers. The queries were built and run against a
real workspace: the result envelope is actual output, and the sample report is rendered from it.

```
examples/monthly-pnl/
├── databricks.yml                  # Declarative Automation Bundle: the semantic layer + the app
├── setup/                          # schema, synthetic P&L fact table, metric view
├── reports/monthly-pnl/            # THE CONTRACT - the single definition of the numbers
│   ├── report.yaml
│   ├── queries/*.sql               # parametric, -- @param annotated, read-only
│   └── metric-views/definitions.json
├── generated-skill/monthly-pnl/    # consumer 1: produced by report-skill-builder
├── app/config/                     # consumer 2: produced by report-to-databricks-app
├── report-sample.html              # the rendered report
└── run-sample.json                 # the result envelope it was rendered from
```

## Recreate it

Pick your own profile — nothing here selects one for you. You need a Unity Catalog catalog named
`demo` in which you may create a schema.

```bash
PROFILE=<your-profile>
WAREHOUSE=<your-warehouse-id>
```

**1. The semantic layer.** Either run the deploy script directly:

```bash
python3 examples/monthly-pnl/setup/deploy_semantic_layer.py --profile "$PROFILE" --warehouse "$WAREHOUSE"
```

or deploy the bundle, which creates the same objects as a job plus the app resource:

```bash
cd examples/monthly-pnl
databricks bundle validate --strict --target dev --profile "$PROFILE" --var="warehouse_id=$WAREHOUSE"
databricks bundle deploy --target dev --profile "$PROFILE" --var="warehouse_id=$WAREHOUSE"
databricks bundle run build_semantic_layer --target dev --profile "$PROFILE" --var="warehouse_id=$WAREHOUSE"
```

This creates `demo.pnl_demo.pnl_fact` (12 months × 3 entities × 3 cost centres × 4 accounts) and
the `demo.pnl_demo.pnl_metrics` metric view that owns every ratio.

**2. Validate the contract.** This gate runs before anything consumes it:

```bash
python3 skills/governed-report-contract/scripts/validate_contract.py examples/monthly-pnl/reports/monthly-pnl
```

**3. Consumer one — the report skill:**

```bash
python3 skills/report-skill-builder/scripts/new_report_skill.py \
  --contract examples/monthly-pnl/reports/monthly-pnl \
  --out examples/monthly-pnl/generated-skill/monthly-pnl --force

python3 examples/monthly-pnl/generated-skill/monthly-pnl/scripts/run_report.py \
  --contract examples/monthly-pnl/generated-skill/monthly-pnl/contract \
  --profile "$PROFILE" --warehouse "$WAREHOUSE" --out /tmp/pnl.json

python3 examples/monthly-pnl/generated-skill/monthly-pnl/scripts/render_report.py \
  --envelope /tmp/pnl.json --out /tmp/pnl.html \
  --summary 'margin_trend=Margin held inside a 4.8 point band all year, bottoming in January before seven straight months of recovery.' \
  --summary 'pnl_by_entity=AMER books the most revenue on the thinnest margin; APAC earns the widest margin on the smallest book.'
```

No workspace at hand? Pass `examples/monthly-pnl/run-sample.json` as the `--envelope` and skip the
runner: rendering needs no warehouse.

**4. Consumer two — the app.** `app/config/` is what this command writes. For an app you scaffolded
yourself, point `--app` at its folder and add `--prune` to clear the template's sample queries:

```bash
python3 skills/report-to-databricks-app/scripts/materialize_app.py \
  --contract examples/monthly-pnl/reports/monthly-pnl --app examples/monthly-pnl/app
```

Only the contract's files are here, so the bundle's app resource has nothing to run yet. Scaffold the
AppKit project itself with the `databricks-apps` skill (`databricks apps manifest` → `databricks apps
init --features analytics`), point `source_code_path` at it, then run
`npx @databricks/appkit generate-types --wait` in that folder and build the screens with
`databricks-app-design`.

## What the example is actually demonstrating

- **The ratio lives in the metric view.** `Gross Margin Pct` is defined once, so the grand total
  (43.8%) is computed from summed components rather than averaging twelve monthly percentages.
- **Rounding is the query's job.** The renderer never rounds — it would be changing the numbers.
  The contract's SQL rounds explicitly, so every consumer shows identical digits.
- **`ORDER BY` names the SELECT alias.** `ORDER BY MEASURE(...)` fails with
  `METRIC_VIEW_INVALID_MEASURE_FUNCTION_INPUT`; the tie-breaker column is what makes `LIMIT`
  deterministic rather than an arbitrary sample.
- **A cut axis is declared.** Twelve months of margin between 41.9 and 46.7 look flat from zero, so
  the area chart runs from 40 to 50 and says so under the plot. Bars always start at zero.
- **Freshness is a rail, not a field.** The header spine shows one segment per month with the
  covered run filled, so a source that stopped loading halfway is visible at a glance. Full
  provenance (contract version, principal, per-block status) rides along as an HTML comment.
- **The catalog is not a bundle variable.** Repointing a report at different data is a contract
  change, not a deploy flag — `semantic_layer.allowed_catalogs` bounds it and the validator enforces it.
- **Ungoverned SQL fails the build.** Drop any `.sql` into the app's `config/queries/` and
  `materialize_app.py --check` exits non-zero: it compares what the app can *run* against the
  contract, not just what its manifest lists.

## Caveats

- The data is synthetic and deterministic. It is not a real P&L and the entity names are invented.
- It ends in August 2026 and the contract allows 45 days of lag, so a report you run today is marked
  stale. That is the freshness check working. The committed sample shows the report as of 14 August.
- `report-sample.html` and `run-sample.json` are committed as illustration. Real report output is a
  data extract — keep it out of version control.
- The example deploys into the `demo` catalog. Change it and you must change the contract's
  `allowed_catalogs` too; that is the design working, not fighting you.
