# RNA-seq · differential expression flow

RNA-seq DE Flow compares groups in a count matrix with DESeq2 and writes differential expression results, sample QC plots and ranked gene lists.

[TAFFISH](https://taffish.com) develops and maintains this workflow.

> If you find TAFFISH useful in your research, please [cite our paper](https://doi.org/10.1093/bioinformatics/btag825).

**TAFFISH Flow** · `rnaseq-de-flow` · `0.2.0-r1`

📖 **Documentation** — Find installation instructions and package help on [TAFFISH Hub](https://taffish.github.io/en/apps/rnaseq-de-flow/0.2.0-r1/).

**[Workflow](#workflow) · [Installation](#installation) · [Input Data](#input-data) · [Quick Start](#quick-start) · [Results](#results) · [Usage](#usage) · [Citation](#license-and-citation)**

## Workflow

```text
Count matrix + metadata → sample and contrast checks → DESeq2 → results, plots and gene lists
```

The other examples use a matrix from `rnaseq-count-flow` or include a batch term. The significant and ranked gene lists are separate outputs for enrichment.

## Installation

New to TAFFISH? [Install TAFFISH](https://github.com/taffish/taffish-docs/blob/main/en/quick-start.en.md#install-taffish) and prepare a supported container backend first.

This workflow uses the packaged dependencies listed in [Technical Details](#technical-details).

```sh
taf update
taf install rnaseq-de-flow 0.2.0-r1
```

## Input Data

Use a table of non-negative counts with `gene_id` first and one column per sample. The `sample` values in the metadata must match those columns exactly. Specify a design and a `factor:numerator:denominator` contrast. Both levels need at least two samples.

### Input Formats

Count matrix:

```text
gene_id	control_1	control_2	control_3	treated_1	treated_2	treated_3
GENE1	10	12	11	40	42	38
GENE2	80	75	78	20	18	22
```

Metadata:

```text
sample	condition
control_1	control
control_2	control
control_3	control
treated_1	treated
treated_2	treated
treated_3	treated
```

Rules:

- Metadata sample IDs must exactly match count matrix sample columns.
- The contrast factor must exist in metadata.
- The numerator and denominator levels must both exist and have at least two
  samples.
- Count values must be numeric and non-negative. Estimated count matrices from
  tximport are accepted; the DESeq2 helper rounds values before constructing
  the DESeq2 dataset.

## Quick Start

Run from the directory containing `expression-out` and `metadata.tsv`. The metadata must include a `condition` column with `treated` and `control` groups. Use a new `de-out` directory.

```sh
taf-rnaseq-de-flow-v0.2.0-r1 \
  --counts expression-out/03_results/matrices/gene_counts.tsv \
  --metadata metadata.tsv \
  --design '~ condition' \
  --contrast condition:treated:control \
  --outdir de-out
```

Confirm the comparison in `de-out/04_reports/contrasts.tsv`, then inspect **`de-out/03_results/de/results.tsv`** for the treated-versus-control results.

## Results

### Output Layout

All flow-created outputs are written under `<outdir>/`:

```text
<outdir>/
  00_inputs/
    counts.tsv
    metadata.tsv
  01_logs/
    flow.log
    steps/
      01_validate_inputs.log
      02_deseq2.log
      02_deseq2_shrink.log
      03_pca.log
      04_plots.log
      04_gene_lists.log
  02_intermediate/
    deseq2/
    pca/
    scripts/
  03_results/
    de/
      results.tsv
      results_shrunken.tsv
      normalized_counts.tsv
      vst_matrix.tsv
    plots/
      pca_plot.pdf
      pca_plot.png
      pca_scores.tsv
      pca_variance.tsv
      ma_plot.pdf
      ma_plot.png
      volcano_plot.pdf
      volcano_plot.png
      deg_counts_barplot.pdf
      deg_counts_barplot.png
      heatmap.pdf
      heatmap.png
      sample_correlation_heatmap.pdf
      sample_correlation_heatmap.png
      expression_distribution.pdf
      expression_distribution.png
      normalized_count_distribution.pdf
      normalized_count_distribution.png
      top_genes_expression.pdf
      top_genes_expression.png
      plot_summary.tsv
    gene_lists/
      up_genes.tsv
      down_genes.tsv
      significant_genes.tsv
      ranked_genes.tsv
  04_reports/
    de_summary.tsv
    contrasts.tsv
    commands.sh
    versions.tsv
    bioconductor_versions.tsv
    sessionInfo.txt
    methods.txt
    flow_summary.tsv
  run.manifest.json
```

Downstream RNA-seq flows should consume:

- `03_results/gene_lists/significant_genes.tsv`
- `03_results/gene_lists/ranked_genes.tsv`
- `03_results/de/results.tsv`
- `03_results/de/normalized_counts.tsv`
- `03_results/de/vst_matrix.tsv`

The plots are report/QC outputs. They are suitable for quick review and
standard-flow reports, while manuscript figures should usually be regenerated
from the same tables with project-specific labels, panels, and typography.

### Data Flow and Contracts

1. Validate input files, count/metadata sample matching, contrast levels, and
   output directory.
2. Copy `counts.tsv` and `metadata.tsv` into `<outdir>/00_inputs/`.
3. Run `rnaseq-deseq2` with unshrunken log2 fold changes.
4. Optionally run a second DESeq2 helper pass for `results_shrunken.tsv` when
   `--lfc-shrink` is not `none`.
5. Run `rnaseq-pca` on the VST matrix.
6. Generate unified DE and sample QC plots with the Bioconductor runtime.
7. Derive significant, up, down, and ranked gene lists.
8. Write summary tables, commands, versions, methods, logs, and manifest.

## Usage

### Flow Position

This app is a reusable subflow in the TAFFISH bulk RNA-seq flow family. It can
be run directly from any compatible gene count matrix and metadata table, and
it is also designed to be called by the `rnaseq-standard-flow` umbrella.
The umbrella should reuse this flow's DE result and gene-list contract rather
than duplicate its statistical-analysis logic.

Run from the output of `rnaseq-expression-flow`:

```sh
taf-rnaseq-de-flow \
  --counts expression-out/03_results/matrices/gene_counts.tsv \
  --metadata metadata.tsv \
  --design '~ condition' \
  --contrast condition:treated:control \
  --outdir de-out
```

Run from a count-flow matrix:

```sh
taf-rnaseq-de-flow \
  --counts count-out/03_results/matrices/gene_counts.tsv \
  --metadata metadata.tsv \
  --design '~ condition' \
  --contrast condition:treated:control \
  --outdir de-out \
  --fit-type local
```

Use a non-default significance threshold:

```sh
taf-rnaseq-de-flow \
  --counts gene_counts.tsv \
  --metadata metadata.tsv \
  --design '~ condition + batch' \
  --contrast condition:treated:control \
  --outdir de-out \
  --padj-cutoff 0.05 \
  --lfc-cutoff 1
```

### Parameters

Required input/output:

- `--counts PATH`: gene count matrix. The first column should be `gene_id` by
  default, and remaining columns must be sample IDs.
- `--metadata PATH`: sample metadata table.
- `--design TEXT`: DESeq2 design formula, for example `~ condition` or
  `~ batch + condition`. Whitespace is normalized before calling the helper,
  while the original text is preserved in reports.
- `--contrast TEXT`: contrast in `factor:numerator:denominator` form, for
  example `condition:treated:control`.
- `--outdir PATH`, `-o PATH`: output directory. The flow refuses to run if it
  already exists unless `--force` is used.

Common controls:

- `--sample-column NAME`: sample ID column in metadata. Default: `sample`.
- `--gene-column NAME`: feature ID column in count matrix. Default: `gene_id`.
- `--padj-cutoff N`: adjusted p-value threshold for gene lists and volcano
  highlighting. Default: `0.05`.
- `--lfc-cutoff N`: absolute log2 fold-change threshold for gene lists and
  volcano highlighting. Default: `1`.
- `--fit-type parametric|local|mean`: DESeq2 fitType. Default: `parametric`.
- `--lfc-shrink none|ashr|apeglm`: optional log2FC shrinkage. Default: `none`.
- `--coef NAME`: DESeq2 coefficient name, mainly for `--lfc-shrink apeglm`.
- `--min-count N`: prefilter count threshold passed to the DESeq2 helper.
  Default: `1`.
- `--min-samples N`: minimum samples meeting `--min-count`. Default: `2`.
- `--top-var N`: top variable genes for PCA helper. Default: `500`.
- `--top-heatmap N`: top variable genes for the expression heatmap. Default:
  `50`. The top-gene expression plot shows up to 12 strongest DE genes.
- `--force`: replace the standard rnaseq-de-flow output files inside an
  existing output directory.

### Advanced Per-Step Passthrough

Most users should rely on the stable parameters above. `0.2.0-r1` also exposes
optional `@step:` slots for native tool parameters that are not modeled by the
flow. They default to empty and only affect the named call site when explicitly
supplied:

```sh
taf-rnaseq-de-flow ... @de-plot-step: --vanilla @:
```

The general syntax is documented in the
[TAFFISH Flow Developer Guide (English)](https://github.com/taffish/taffish-docs/blob/main/en/taf-flow-developer-guide.en.md)
and [TAFFISH Flow 开发者指南（中文）](https://github.com/taffish/taffish-docs/blob/main/zh/taf-flow-developer-guide.cn.md).

| Slot | Native call site |
| --- | --- |
| `@deseq2-step: ... @:` | `rnaseq-deseq2` R wrapper |
| `@deseq2-shrink-step: ... @:` | `rnaseq-deseq2-shrink` R wrapper |
| `@pca-step: ... @:` | `rnaseq-pca` R wrapper |
| `@de-plot-step: ... @:` | `Rscript` invocation for DE plots |

### TAFFISH help

```sh
taf-rnaseq-de-flow-v0.2.0-r1 --help
```

See [this release on TAFFISH Hub](https://taffish.github.io/en/apps/rnaseq-de-flow/0.2.0-r1/) for the original help and, where available, structured guides, parameters and command previews.

## Technical Details

Release: [v0.2.0-r1](https://github.com/taffish/rnaseq-de-flow/tree/v0.2.0-r1) · [Package manifest](https://github.com/taffish/rnaseq-de-flow/blob/b1d03524100dcf85e7b80d08fd2f2f1e6006f255/taffish.toml)

<details>
<summary>Package overview</summary>

`taf-rnaseq-de-flow` runs a compact, reproducible DESeq2 differential expression
analysis from a gene count matrix and sample metadata. It validates sample
matching and contrast settings, writes DESeq2 result tables, normalized and VST
matrices, unified PCA/MA/volcano/heatmap plots, additional sample-level QC
plots, downstream gene lists, logs, commands, versions, methods, and a manifest
under one explicit output directory.

Package identity:

- name: `rnaseq-de-flow`
- command: `taf-rnaseq-de-flow`
- kind: `flow`
- version: `0.2.0-r1`
- license: Apache-2.0
- repository: https://github.com/taffish/rnaseq-de-flow

</details>

<details>
<summary>Scope</summary>

r2 supports:

- gene count matrix input from `rnaseq-expression-flow`, `rnaseq-count-flow`, or
  another compatible source
- sample metadata with an explicit sample column
- DESeq2 design formula and `factor:numerator:denominator` contrast
- DESeq2 normalized counts and VST matrix
- unified PCA, MA, volcano, and top-variable-gene heatmap plots
- differential gene count, sample correlation heatmap, expression distribution,
  normalized count distribution, and top-gene expression plots
- up/down/significant gene lists and ranked genes for enrichment
- fixed output tree under `<outdir>/`
- input snapshots under `<outdir>/00_inputs/`
- provenance files: `commands.sh`, `versions.tsv`, `methods.txt`,
  `flow_summary.tsv`, `de_summary.tsv`, `contrasts.tsv`, and
  `run.manifest.json`

r2 deliberately focuses on the count-matrix path. It does not rerun Salmon,
Kallisto, STAR, HISAT2, featureCounts, or tximport. It does not infer the
experimental design, choose contrasts for the user, download annotation, or
pretend to replace project-specific statistical review.

</details>

<details>
<summary>Dependencies</summary>

The flow depends on one version-pinned TAFFISH tool app for biological work:

| Dependency | Version | Role |
| --- | --- | --- |
| `taf-bioconductor-rnaseq` | `3.23-r1` | DESeq2, PCA helper, R plotting runtime |

The script also uses ordinary shell utilities (`sh`, `awk`, `sed`, `sort`,
`date`, `mkdir`, `cp`, `rm`, `grep`, and related POSIX tools) for validation,
bookkeeping, and provenance. It does not call host-installed R, Rscript, DESeq2,
or plotting packages.

</details>

<details>
<summary>Resource Notes</summary>

For smoke fixtures, `--fit-type local` and a few dozen genes are enough. For
ordinary bulk RNA-seq projects, start with the default DESeq2 settings and use a
metadata/design table that reflects the actual experiment.

Runtime mostly follows gene count and sample count. DESeq2 and VST are usually
the dominant steps. A matrix with tens of thousands of genes and tens of samples
should fit comfortably on a typical workstation, but very large cohorts can need
more memory. The flow has no GPU requirement and performs no runtime downloads.

</details>

<details>
<summary>Boundaries</summary>

This flow writes only under `<outdir>/` and does not modify input count or
metadata files. It is a reproducible DESeq2 route, not an automated statistical
consultant. Users remain responsible for experimental design, covariates,
replicate quality, factor coding, and biological interpretation.

If `--lfc-shrink none` is used, `results_shrunken.tsv` is a contract-preserving
copy of `results.tsv`. If shrinkage is requested, `results.tsv` remains the
unshrunken DESeq2 result and `results_shrunken.tsv` comes from a second helper
run.

Significant gene lists may be empty for small fixtures or weak contrasts. That
is a valid result, not a flow failure.

</details>

<details>
<summary>Testing</summary>

`tests/smoke.sh` builds the flow and runs a tiny 40-gene, six-sample fixture
through validation, DESeq2, PCA, plots, gene-list derivation, output-directory
refusal, `--force`, and provenance checks.

`tests/formal.sh` uses the central yeast SNF2 count matrix under
`repos/apps/bio/flows/rna-seq/test-data/yeast/data/03_results`. It derives a
metadata table from the selected count-file map, runs the full 12 WT versus 12
snf2_KO contrast, and checks the published output contract. If the central count
resources are not present, it prints `formal: skipped` with the missing
resource and exits successfully without downloading anything. The central data
tree can be prepared with
`repos/apps/bio/flows/rna-seq/test-data/yeast/rnaseq-yeast-get-data`; downstream
formal tests read it via `TAFFISH_RNASEQ_TESTDATA` or the default local
`test-data/yeast/data/03_results` path.

</details>

## Troubleshooting

If the flow fails, check `01_logs/flow.log` first and then the matching file
under `01_logs/steps/`. Contrast errors usually mean that the metadata factor or
level names do not match `--contrast`.

If a dependency wrapper such as `taf-bioconductor-rnaseq-v3.23-r1` is missing,
expose or build the dependency app before running this flow. If `<outdir>`
already exists, choose a new output directory or use `--force` after confirming
that it contains only replaceable rnaseq-de-flow outputs.

## License and Citation

TAFFISH workflow: `Apache-2.0`.

TAFFISH app packaging: Apache-2.0.

Upstream tools keep their own license and citation requirements. See the
dependency app records and upstream projects for details.

### Citing TAFFISH

Han K et al. [TAFFISH: shell-native command-level reproducibility for bioinformatics](https://doi.org/10.1093/bioinformatics/btag825). *Bioinformatics*. 2026;42(12):btag825.
