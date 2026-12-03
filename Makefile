# Thin wrapper around dune. Run `make help` for the list of targets.

.PHONY: all build test run utop fmt deps clean help

all: build

build: ## Compile everything
	dune build

test: ## Run the test suite (unfinished stubs show as TODO)
	dune test --force

run: build ## Run the demo on data/toy.csv
	dune exec bin/main.exe -- data/toy.csv

utop: ## Open utop with the library loaded
	dune utop src

fmt: ## Format code (needs ocamlformat)
	dune fmt

deps: ## Install dependencies with opam
	opam install . --deps-only --with-test

clean: ## Remove build output
	dune clean

help:
	@grep -E '^[a-z]+:.*## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*## "}; {printf "  %-8s %s\n", $$1, $$2}'
