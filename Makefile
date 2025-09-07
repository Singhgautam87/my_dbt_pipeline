.PHONY: deps seed snapshot run test build docs docs-serve clean ci nightly all

deps:
	dbt deps

seed:
	dbt seed --full-refresh

snapshot:
	dbt snapshot

run:
	dbt run --select tag:ci state:modified+

test:
	dbt test

build:
	dbt build

docs:
	dbt docs generate

docs-serve:
	dbt docs serve

clean:
	dbt clean

ci: deps seed snapshot
	dbt run --select tag:ci state:modified+ --fail-fast
	dbt test --select tag:ci state:modified+ --fail-fast

nightly: deps seed snapshot
	dbt build --select tag:nightly path:models/marts/** --fail-fast
	python3 scripts/collect_results.py

all: deps
	dbt build


