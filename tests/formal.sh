#!/bin/sh
set -eu

script_dir=$(CDPATH= cd "$(dirname "$0")" && pwd)
project_dir=$(CDPATH= cd "$script_dir/.." && pwd)
bio_apps_dir=$(CDPATH= cd "$project_dir/../../../.." && pwd)
rnaseq_root=$(CDPATH= cd "$project_dir/../.." && pwd)
default_data_root=$(CDPATH= cd "$rnaseq_root/test-data/yeast/data/03_results" 2>/dev/null && pwd || printf '%s\n' "$rnaseq_root/test-data/yeast/data/03_results")
data_root=${TAFFISH_RNASEQ_TESTDATA:-$default_data_root}

for target_dir in \
    "$bio_apps_dir/tools/bioconductor-rnaseq/target"
do
    if [ -d "$target_dir" ]; then
        PATH="$target_dir:$PATH"
    fi
done
export PATH

TAFFISH_CONTAINER_BACKEND=${TAFFISH_CONTAINER_BACKEND:-podman}
export TAFFISH_CONTAINER_BACKEND
TAF_HISTORY_MODE=${TAF_HISTORY_MODE:-off}
export TAF_HISTORY_MODE

skip_formal() {
    echo "formal: skipped: $*" >&2
    exit 0
}

if [ ! -d "$data_root" ]; then
    skip_formal "RNA-seq formal data root not found: $data_root"
fi

counts="$data_root/yeast-snf2-counts-medium-v1/counts/gene_counts_12v12.tsv"
selected="$data_root/yeast-snf2-counts-medium-v1/source/selected_count_files.tsv"

[ -s "$counts" ] || skip_formal "missing yeast count matrix: $counts"
[ -s "$selected" ] || skip_formal "missing yeast selected count-file map: $selected"

if ! command -v taf >/dev/null 2>&1; then
    echo "formal: taf command not found in PATH." >&2
    exit 127
fi

if ! command -v taf-bioconductor-rnaseq-v3.23-r1 >/dev/null 2>&1; then
    echo "formal: dependency wrapper not found in PATH: taf-bioconductor-rnaseq-v3.23-r1" >&2
    exit 127
fi

tmpdir=$(mktemp -d "$project_dir/.taf-formal.XXXXXX")
cleanup() {
    cd "$project_dir" 2>/dev/null || :
    rm -rf "$tmpdir"
}
trap cleanup EXIT INT TERM HUP

cd "$project_dir"

echo "[FORMAL] taf check"
taf check

echo "[FORMAL] taf build"
taf build

flow_cmd="$project_dir/target/taf-rnaseq-de-flow-v0.2.0-r1"
if [ ! -x "$flow_cmd" ]; then
    echo "formal: built flow command is missing or not executable: $flow_cmd" >&2
    exit 1
fi

run_dir="$tmpdir/run"
mkdir -p "$run_dir"

metadata="$run_dir/metadata.tsv"
awk -F '\t' -v OFS='\t' '
    NR == 1 {
        for (i = 1; i <= NF; i++) col[$i] = i
        if (!("sample_id" in col) || !("condition" in col)) {
            print "formal: selected_count_files.tsv must contain sample_id and condition" > "/dev/stderr"
            exit 2
        }
        print "sample", "condition"
        next
    }
    $0 == "" { next }
    {
        print $(col["sample_id"]), $(col["condition"])
    }
' "$selected" > "$metadata"

echo "[FORMAL] rnaseq-de-flow yeast 12v12 count matrix"
(
    cd "$run_dir"
    "$flow_cmd" \
        --counts "$counts" \
        --metadata "$metadata" \
        --design '~ condition' \
        --contrast condition:snf2_KO:WT \
        --outdir de-out \
        --fit-type local \
        --min-count 10 \
        --min-samples 4 \
        --padj-cutoff 0.05 \
        --lfc-cutoff 1 \
        --top-var 500 \
        --top-heatmap 50
)

out="$run_dir/de-out"
test -s "$out/03_results/de/results.tsv"
test -s "$out/03_results/de/results_shrunken.tsv"
test -s "$out/03_results/de/normalized_counts.tsv"
test -s "$out/03_results/de/vst_matrix.tsv"
test -s "$out/03_results/plots/pca_plot.pdf"
test -s "$out/03_results/plots/pca_plot.png"
test -s "$out/03_results/plots/ma_plot.pdf"
test -s "$out/03_results/plots/ma_plot.png"
test -s "$out/03_results/plots/volcano_plot.pdf"
test -s "$out/03_results/plots/volcano_plot.png"
test -s "$out/03_results/plots/deg_counts_barplot.pdf"
test -s "$out/03_results/plots/deg_counts_barplot.png"
test -s "$out/03_results/plots/heatmap.pdf"
test -s "$out/03_results/plots/heatmap.png"
test -s "$out/03_results/plots/sample_correlation_heatmap.pdf"
test -s "$out/03_results/plots/sample_correlation_heatmap.png"
test -s "$out/03_results/plots/expression_distribution.pdf"
test -s "$out/03_results/plots/expression_distribution.png"
test -s "$out/03_results/plots/normalized_count_distribution.pdf"
test -s "$out/03_results/plots/normalized_count_distribution.png"
test -s "$out/03_results/plots/top_genes_expression.pdf"
test -s "$out/03_results/plots/top_genes_expression.png"
test -s "$out/03_results/plots/plot_summary.tsv"
test -s "$out/03_results/gene_lists/significant_genes.tsv"
test -s "$out/03_results/gene_lists/ranked_genes.tsv"
test -s "$out/04_reports/de_summary.tsv"
test -s "$out/04_reports/contrasts.tsv"
test -s "$out/04_reports/commands.sh"
test -s "$out/04_reports/versions.tsv"
test -s "$out/04_reports/methods.txt"
test -s "$out/04_reports/flow_summary.tsv"
test -s "$out/run.manifest.json"

grep -F 'samples	24' "$out/04_reports/de_summary.tsv" >/dev/null
grep -F 'plot_renderer	rnaseq-de-flow' "$out/03_results/plots/plot_summary.tsv" >/dev/null
grep -F 'plot_style	r2-unified' "$out/03_results/plots/plot_summary.tsv" >/dev/null
grep -F 'plotted_heatmap_genes	50' "$out/03_results/plots/plot_summary.tsv" >/dev/null
grep -F 'sample_correlation_samples	24' "$out/03_results/plots/plot_summary.tsv" >/dev/null
grep -F 'condition:snf2_KO:WT' "$out/04_reports/contrasts.tsv" >/dev/null
grep -F 'taf-bioconductor-rnaseq-v3.23-r1' "$out/04_reports/commands.sh" >/dev/null
grep -F '"flow": "rnaseq-de-flow"' "$out/run.manifest.json" >/dev/null
if command -v python3 >/dev/null 2>&1; then
    python3 -m json.tool "$out/run.manifest.json" >/dev/null
fi

echo "[FORMAL] ok"
