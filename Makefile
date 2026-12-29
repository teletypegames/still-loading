# still-loading-core: the checks CI runs too (Go, and ACME for the 6502 self-test)

SL = cd tools/sl && go run .

all: check

# the rule book's tests, gen/ is what the generator writes, the self-test on an emulated 6502
# (-count=1: Go's cache does not see a change of core/)
check:
	cd tools/sl && go vet ./... && go test ./...
	$(SL) gen && git diff --exit-code -- ../../core/gen
	cd test && go vet ./... && go test -count=1 ./...

# core/gen/ from the rules in tools/sl (commit the result)
gen:
	$(SL) gen

# the economy over many simulated years
report:
	$(SL) report -n 500

.PHONY: all check gen report
