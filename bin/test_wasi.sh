#!/bin/bash
# Test WASI binaries (same idea as web/tests/test_cdn.cy.js)
set -uo pipefail
cd "$(dirname "$0")/.."

DIR=$(mktemp -d)
mkdir $DIR/bin
TESTED=""
FAILED=0

# Examples call a program by name, so each .wasm gets a small script that runs it under wasmtime
for wasm in $PWD/tools/*/wasi/build/*.wasm; do
	program=$DIR/bin/$(basename $wasm .wasm)
	printf '#!/bin/sh\nexec wasmtime run --dir . %s "$@"\n' $wasm > $program
	chmod +x $program
done

# expect <example> <string>...: run the example in an empty folder and look for each string in its output
function expect() {
	local example=$1 output result=ok
	shift
	TESTED="$TESTED $example"

	mkdir $DIR/run
	output=$(cd $DIR/run && PATH=$DIR/bin:$PATH sh -e $OLDPWD/$example 2>&1)
	rm -rf $DIR/run

	for string in "$@"; do
		if [[ "$output" != *"$string"* ]]; then
			result=FAIL
			echo "$example: expected \"$string\""
		fi
	done
	[[ $result == FAIL ]] && FAILED=1 && echo "$output"
	echo "$result $example"
}

# ------------------------------------------------------------------------------
# Expected outputs
# ------------------------------------------------------------------------------

expect tools/htslib/wasi/examples/1.21.sh \
	$'chr1\t300\t400\tB' \
	$'regions.bed.gz:\tBED BGZF-compressed genomic region data'

expect tools/samtools/wasi/examples/1.21.sh \
	$'x1\t0\tref2\t1\t30\t20M\t*\t0\t0\tAGGTTTTATAAAACAAATAA\t????????????????????' \
	$'x6\t0\tref2\t14\t30\t23M\t*\t0\t0\tTAATTAAGTCTACAGAGCAACTA\t???????????????????????' \
	"12 + 0 mapped (100.00% : N/A)"

# Should fail if we add an example but don't test it
for example in tools/*/wasi/examples/*.sh; do
	if [[ " $TESTED " != *" $example "* ]]; then
		FAILED=1
		echo "FAIL $example has no expected output"
	fi
done

exit $FAILED
