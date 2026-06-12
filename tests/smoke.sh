#!/bin/sh
set -eu

script_dir=$(CDPATH= cd "$(dirname "$0")" && pwd)
project_dir=$(CDPATH= cd "$script_dir/.." && pwd)
bio_apps_dir=$(CDPATH= cd "$project_dir/../../../.." && pwd)

for target_dir in \
    "$bio_apps_dir/tools/bioconductor-rnaseq/target"
do
    if [ -d "$target_dir" ]; then
        PATH="$target_dir:$PATH"
    fi
done
export PATH

if ! command -v taf >/dev/null 2>&1; then
    echo "smoke: taf command not found in PATH." >&2
    exit 127
fi

if ! command -v taffish >/dev/null 2>&1; then
    echo "smoke: taffish command not found in PATH." >&2
    exit 127
fi

if ! command -v taf-bioconductor-rnaseq-v3.23-r1 >/dev/null 2>&1; then
    echo "smoke: dependency wrapper not found in PATH: taf-bioconductor-rnaseq-v3.23-r1" >&2
    exit 127
fi

TAFFISH_CONTAINER_BACKEND=${TAFFISH_CONTAINER_BACKEND:-podman}
export TAFFISH_CONTAINER_BACKEND
TAF_HISTORY_MODE=${TAF_HISTORY_MODE:-off}
export TAF_HISTORY_MODE

tmpdir=$(mktemp -d "$project_dir/.taf-smoke.XXXXXX")
cleanup() {
    cd "$project_dir" 2>/dev/null || :
    rm -rf "$tmpdir"
}
trap cleanup EXIT INT TERM HUP

cd "$project_dir"

echo "[SMOKE] taf check"
taf check

echo "[SMOKE] taf build"
taf build

flow_cmd="$project_dir/target/taf-rnaseq-de-flow-v0.2.0-r1"
if [ ! -x "$flow_cmd" ]; then
    echo "smoke: built flow command is missing or not executable: $flow_cmd" >&2
    exit 1
fi

echo "[SMOKE] help and version"
"$flow_cmd" --help >/dev/null
"$flow_cmd" --version >/dev/null

run_dir="$tmpdir/run"
mkdir -p "$run_dir"

echo "[SMOKE] rnaseq-de-flow tiny fixture"
(
    cd "$run_dir"
    "$flow_cmd" \
        --counts "$project_dir/testdata/counts.tsv" \
        --metadata "$project_dir/testdata/metadata.tsv" \
        --design '~ condition' \
        --contrast condition:treated:control \
        --outdir de-out \
        --fit-type local \
        --padj-cutoff 0.2 \
        --lfc-cutoff 0.5 \
        --top-var 20 \
        --top-heatmap 10 \
        @de-plot-step: --vanilla @:
)
cd "$project_dir"

out="$run_dir/de-out"

echo "[SMOKE] output checks"
test -s "$out/00_inputs/counts.tsv"
test -s "$out/00_inputs/metadata.tsv"
test -s "$out/01_logs/flow.log"
test -s "$out/01_logs/steps/01_validate_inputs.log"
test -s "$out/01_logs/steps/02_deseq2.log"
test -s "$out/01_logs/steps/03_pca.log"
test -s "$out/01_logs/steps/04_plots.log"
test -s "$out/01_logs/steps/04_gene_lists.log"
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
test -s "$out/03_results/plots/pca_scores.tsv"
test -s "$out/03_results/plots/pca_variance.tsv"
test -s "$out/03_results/plots/plot_summary.tsv"
test -s "$out/03_results/gene_lists/up_genes.tsv"
test -s "$out/03_results/gene_lists/down_genes.tsv"
test -s "$out/03_results/gene_lists/significant_genes.tsv"
test -s "$out/03_results/gene_lists/ranked_genes.tsv"
test -s "$out/04_reports/de_summary.tsv"
test -s "$out/04_reports/contrasts.tsv"
test -s "$out/04_reports/commands.sh"
test -s "$out/04_reports/versions.tsv"
test -s "$out/04_reports/bioconductor_versions.tsv"
test -s "$out/04_reports/sessionInfo.txt"
test -s "$out/04_reports/methods.txt"
test -s "$out/04_reports/flow_summary.tsv"
test -s "$out/run.manifest.json"

grep -F 'gene01' "$out/03_results/de/results.tsv" >/dev/null
grep -F 'gene01' "$out/03_results/gene_lists/ranked_genes.tsv" >/dev/null
grep -F 'condition:treated:control' "$out/04_reports/contrasts.tsv" >/dev/null
grep -F 'taf-bioconductor-rnaseq-v3.23-r1' "$out/04_reports/commands.sh" >/dev/null
grep -F 'Rscript --vanilla' "$out/04_reports/commands.sh" >/dev/null
grep -F 'taf-bioconductor-rnaseq	3.23-r1' "$out/04_reports/versions.tsv" >/dev/null
grep -F 'tested_genes' "$out/04_reports/de_summary.tsv" >/dev/null
grep -F 'plot_renderer	rnaseq-de-flow' "$out/03_results/plots/plot_summary.tsv" >/dev/null
grep -F 'plot_style	r2-unified' "$out/03_results/plots/plot_summary.tsv" >/dev/null
grep -F 'plotted_heatmap_genes	10' "$out/03_results/plots/plot_summary.tsv" >/dev/null
grep -F '"flow": "rnaseq-de-flow"' "$out/run.manifest.json" >/dev/null
if command -v python3 >/dev/null 2>&1; then
    python3 -m json.tool "$out/run.manifest.json" >/dev/null
fi

echo "[SMOKE] existing outdir is refused"
if (
    cd "$run_dir"
    "$flow_cmd" \
        --counts "$project_dir/testdata/counts.tsv" \
        --metadata "$project_dir/testdata/metadata.tsv" \
        --design '~ condition' \
        --contrast condition:treated:control \
        --outdir de-out \
        --fit-type local
) >/dev/null 2>&1; then
    echo "smoke: existing outdir was not refused." >&2
    exit 1
fi

echo "[SMOKE] --force rerun"
(
    cd "$run_dir"
    "$flow_cmd" \
        --counts "$project_dir/testdata/counts.tsv" \
        --metadata "$project_dir/testdata/metadata.tsv" \
        --design '~ condition' \
        --contrast condition:treated:control \
        --outdir de-out \
        --fit-type local \
        --padj-cutoff 1 \
        --lfc-cutoff 0 \
        --force
)
test -s "$out/03_results/de/results.tsv"
grep -F 'padj_cutoff	1' "$out/04_reports/de_summary.tsv" >/dev/null

stray=$(find "$run_dir" -mindepth 1 -maxdepth 1 ! -name de-out -print)
if [ -n "$stray" ]; then
    echo "smoke: flow wrote unexpected files outside outdir:" >&2
    printf '%s\n' "$stray" >&2
    exit 1
fi

echo "[SMOKE] ok"
