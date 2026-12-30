# Usage data -> weekly totals. Always `uv run dbt`: a bare `dbt` can be another
# version.

.PHONY: help setup hooks sample build dbt lint format

DBT := mkdir -p database && DBT_PROFILES_DIR=. uv run dbt

help:
	@echo 'make setup    install dependencies'
	@echo 'make hooks    install the pre-commit hook (black on commit)'
	@echo 'make build    build and test everything on made-up data'
	@echo 'make build QUIESCENT_RAW=../quiescent-data-pipelines/data/raw   the same on real rows'
	@echo 'make dbt ARGS="show --select metrics__weekly_totals"   any other dbt command'
	@echo 'make lint     sqlfluff and black, checks only'
	@echo 'make format   the same, fixing in place'

setup:
	uv sync --group lint

hooks:
	uv run --group lint pre-commit install

sample:
	uv run python scripts/sample_data.py

build: $(if $(QUIESCENT_RAW),,sample)
	$(DBT) build $(ARGS)

dbt:
	$(DBT) $(ARGS)

# sqlfluff compiles the models with dbt, so it needs the folder too.
lint:
	mkdir -p database && uv run --group lint sqlfluff lint models tests
	uv run --group lint black --check .

format:
	mkdir -p database && uv run --group lint sqlfluff fix models tests
	uv run --group lint black .
