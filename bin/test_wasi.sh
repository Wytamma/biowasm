#!/bin/bash
# Test WASI binaries (same idea as web/tests/test_cdn.cy.js)
set -uo pipefail
cd "$(dirname "$0")/.."

DIR=$(mktemp -d)
mkdir $DIR/bin
TESTED=""
FAILED=0

# Create script for each tool (need HOME=/ for Go tools like SeqKit)
for wasm in $PWD/tools/*/wasi/build/*.wasm; do
	program=$DIR/bin/$(basename $wasm .wasm)
	printf '#!/bin/sh\nexec wasmtime run --dir .::/ --dir /tmp::/tmp --env HOME=/ %s "$@"\n' $wasm > $program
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

expect tools/seqtk/wasi/examples/v1.4.sh \
	$'>r1\nTGCAACGT' \
	$'r2\t8\t2\t0\t3\t3'

expect tools/wgsim/wasi/examples/a12da3375ff3b51a5594d4b6fa35591173ecc229.sh \
	"@chr1_358_828_1:0:0_0:0:0_0/1" \
	"GTAGCTAGCTAGGCTCCGATCGATTAGCAC"

expect tools/fasttree/wasi/examples/v2.2.0.sh \
	"(c:0.000000005,d:0.138210825,(a:0.065619418,b:0.000000005)0.954:0.138210329);"

expect tools/gfatools/wasi/examples/30ea19b3d513e7bf77b2e8d9a185b88f17eb2a2b.sh \
	"Number of segments: 2" \
	"Total segment length: 8" \
	"GGCC"

expect tools/bcftools/wasi/examples/1.21.sh \
	$'chr1:200\tC\tT' \
	$'number of records:\t3'

expect tools/bwa/wasi/examples/v0.7.19.sh \
	$'read1\t0\tchr1\t31\t60\t100M' \
	$'read2\t16\tchr1\t201\t60\t100M'

expect tools/minimap2/wasi/examples/v2.22.sh \
	$'read1\t0\tchr1\t31\t60\t100M' \
	$'read3\t0\tchr1\t381\t60\t100M'

expect tools/perbase/wasi/examples/v1.4.1.sh \
	$'chrT\t25\tA\t2\t1\t0\t0\t0\t0\t1' \
	$'chrT\t21\t27\t3'

expect tools/rammap/wasi/examples/v1.2.0.sh \
	$'pair1\t99\tchr1\t151\t60\t100M\t=\t401\t350' \
	$'transcript1\t0\tchr1\t101\t60\t150M200N150M200N150M'

expect tools/seqkit/wasi/examples/v2.14.0.sh \
	"seqs.fa  FASTA   DNA          2       10        4        5        6" \
	$'>a\nNNACGT'

expect tools/kentutils/wasi/examples/v437_base.sh \
	"itemCount: 48" \
	"mean: 3.325000" \
	$'chr5\t1411027\t1411047\thDATA34401R\t0\t.\t1411027\t1411047\t221,55,118\t1\t20\t0\tagggggataaagggaaaggt' \
	$'variableStep chrom=chr2 span=5\n11\t7\n201\t9.25'

expect tools/lastz/wasi/examples/1.04.52.sh \
	$'target\t100\t300\tquery\t-\t60\t260\t197/201\t98.0%\t18371' \
	$'target\t100\t300\tquery\t-\t1.890000e+02'

expect tools/seq-align/wasi/examples/dc419887c246e6da4f21847cbd6c48edab446e14.sh \
	"hit 0.0 score: 6" \
	$'AC---GT\nACCCCGT' \
	"TACGA [3,13]"

expect tools/ssw/wasi/examples/ad452ea8b3fff0d8abe085d2ccb20e866260721c.sh \
	$'read1\t0\tchr1\t1\t4\t32=\t*\t0\t0\tACGTACGTACGTACGTGGCCTTAAGGCCTTAA\t*\tAS:i:64\tNM:i:0\tZS:i:56'

expect tools/vcfanno/wasi/examples/v0.3.10.sh \
	$'chr1\t100\t.\tA\tG\t50.0\tPASS\tknown_id=rs1;known_ac=12;known_af_percent=12.5' \
	$'chr1\t250\t.\tT\tC\t50.0\tPASS\t.'

# Should fail if we add an example but don't test it
for example in tools/*/wasi/examples/*.sh; do
	if [[ " $TESTED " != *" $example "* ]]; then
		FAILED=1
		echo "FAIL $example has no expected output"
	fi
done

exit $FAILED
