.PHONY: deps test tables broken check

deps:
	./scripts/deps.sh

test:
	forge test

# Run the scenarios and rebuild results/ and the tables in README.md
tables:
	forge test --match-path test/Conformance.t.sol --json -vv | go run ./tools/report

# Every security template has to find the flaw in its broken sample
broken:
	rm -rf cache/invariant
	FOUNDRY_PROFILE=broken forge test --match-path test/broken/Broken.t.sol --json | go run ./tools/report -broken

check: test broken tables
	go vet ./...
	go test ./...
	forge fmt --check
	git diff --exit-code results README.md
