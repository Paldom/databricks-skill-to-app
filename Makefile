.PHONY: check validate lint evals test selftest hooks live release-check

## check: run every quality gate (what CI runs)
check: validate lint evals test

## validate: validate SKILL.md files, evals, security rules, and plugin manifests
validate:
	python3 scripts/validate_skills.py

## lint: ruff over the Python in this repo (config: ruff.toml)
#  uvx runs the pinned version with no local install; a PATH ruff is the fallback
#  and refuses to run if it is the wrong version (required-version in ruff.toml).
lint:
	@if command -v uvx >/dev/null 2>&1; then \
		uvx --from 'ruff==0.17.6' ruff check . && uvx --from 'ruff==0.17.6' ruff format --check .; \
	else \
		ruff check . && ruff format --check .; \
	fi

## evals: score every trigger case against every description (routing + ratchet)
#  --min-rank1 is the checked-in ratchet floor: raise it deliberately as the
#  number improves, never lower it to get green. Add the flag once the repo has
#  a few skills and a number worth defending.
evals:
	python3 scripts/run_evals.py

## test: self-checks for the scorer, the security rules and the bundled scripts
test: selftest
	python3 scripts/test_run_evals.py
	python3 scripts/test_validate_skills.py
	python3 scripts/test_live_evals.py

## selftest: the scripts the skills ship still work, and the worked example is their output
#  Needs PyYAML, as the skills do; requirements-dev.txt brings it. The ERROR and DRIFT
#  lines are refusals the self-tests provoke on purpose: the exit code is the verdict.
ASSETS = skills/report-skill-builder/assets
EXAMPLE = examples/monthly-pnl
SAMPLE_SKILL = $(EXAMPLE)/generated-skill/monthly-pnl
selftest:
	python3 skills/governed-report-contract/scripts/validate_contract.py --selftest
	python3 skills/report-skill-builder/scripts/new_report_skill.py --selftest
	python3 $(ASSETS)/run_report.py --selftest
	python3 $(ASSETS)/render_report.py --selftest
	python3 skills/report-to-databricks-app/scripts/materialize_app.py --selftest
	python3 skills/governed-report-contract/scripts/validate_contract.py $(EXAMPLE)/reports/monthly-pnl
	python3 skills/report-to-databricks-app/scripts/materialize_app.py --contract $(EXAMPLE)/reports/monthly-pnl --app $(EXAMPLE)/app --check
	cmp $(ASSETS)/run_report.py $(SAMPLE_SKILL)/scripts/run_report.py
	cmp $(ASSETS)/render_report.py $(SAMPLE_SKILL)/scripts/render_report.py
	cmp $(ASSETS)/report.css $(SAMPLE_SKILL)/assets/report.css
	cmp $(ASSETS)/report-template.html $(SAMPLE_SKILL)/assets/report-template.html
	cmp $(ASSETS)/report-charts.js $(SAMPLE_SKILL)/assets/report-charts.js

## live: measure every skill against a real agent — routing, then outcome
#  Needs a logged-in `claude` CLI and spends quota, so it is never part of `check`
#  and never runs in CI. Appends to skills/<name>/evals/evidence.jsonl.
live:
	@python3 scripts/live_evals.py route; r=$$?; \
	python3 scripts/live_evals.py lift; l=$$?; \
	exit $$(( r > l ? r : l ))

## release-check: the gate, plus current and passing live evidence for every skill
release-check: check
	python3 scripts/live_evals.py status --require

## hooks: install the commit-time layer (pre-commit + pre-push)
hooks:
	pre-commit install --install-hooks
