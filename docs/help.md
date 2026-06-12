rnaseq-de-flow 0.2.0-r1

Purpose:
  Run a compact DESeq2 differential expression analysis from a gene count
  matrix and sample metadata. The flow writes DE result tables, normalized and
  VST matrices, unified PCA/MA/volcano/heatmap plots, sample-level QC plots,
  downstream gene lists, logs, commands, versions, methods, and a manifest
  under one explicit output directory.

Usage:
  taf-rnaseq-de-flow \
    --counts expression-out/03_results/matrices/gene_counts.tsv \
    --metadata metadata.tsv \
    --design '~ condition' \
    --contrast condition:treated:control \
    --outdir de-out \
    [options]

Required inputs:
  --counts PATH
      Gene count matrix. Default gene id column is gene_id; remaining columns
      are sample IDs.

  --metadata PATH
      Sample metadata table. Default sample ID column is sample.

  --design TEXT
      DESeq2 design formula, for example '~ condition' or
      '~ batch + condition'. Whitespace is normalized for helper execution,
      and the original text is preserved in reports.

  --contrast TEXT
      Contrast in factor:numerator:denominator form, for example
      condition:treated:control.

Required output:
  --outdir PATH, -o PATH
      Output directory. The flow refuses to run if PATH already exists unless
      --force is used.

Common options:
  --sample-column NAME
      Sample ID column in metadata. Default: sample.

  --gene-column NAME
      Gene/feature ID column in the count matrix. Default: gene_id.

  --padj-cutoff N
      Adjusted p-value threshold for gene lists and volcano highlighting.
      Default: 0.05.

  --lfc-cutoff N
      Absolute log2 fold-change threshold for gene lists and volcano
      highlighting. Default: 1.

  --fit-type parametric|local|mean
      DESeq2 fitType. Default: parametric.

  --lfc-shrink none|ashr|apeglm
      Optional log2FC shrinkage. Default: none.

  --coef NAME
      DESeq2 coefficient name. Required for --lfc-shrink apeglm.

  --min-count N
      Count threshold for DESeq2 prefiltering. Default: 1.

  --min-samples N
      Minimum samples meeting --min-count. Default: 2.

  --top-var N
      Top variable genes for PCA helper. Default: 500.

  --top-heatmap N
      Top variable genes for the expression heatmap. Default: 50. The top-gene
      expression plot shows up to 12 strongest DE genes.

  --force
      Replace the standard rnaseq-de-flow output files inside an existing
      output directory.

Key outputs:
  <outdir>/03_results/de/results.tsv
      DESeq2 differential expression table.

  <outdir>/03_results/de/results_shrunken.tsv
      LFC-shrunken DE table when available.

  <outdir>/03_results/de/normalized_counts.tsv
      Normalized count matrix.

  <outdir>/03_results/de/vst_matrix.tsv
      Variance-stabilized matrix for QC/report plots.

  <outdir>/03_results/gene_lists/significant_genes.tsv
      Significant gene list for ORA.

  <outdir>/03_results/gene_lists/ranked_genes.tsv
      Ranked gene list for GSEA.

  <outdir>/03_results/plots/
      PCA, MA, volcano, heatmap, sample correlation, distribution, DEG count,
      and top-gene expression plots in PDF/PNG.

  <outdir>/04_reports/
      de_summary.tsv, contrasts.tsv, commands.sh, versions.tsv, methods.txt,
      flow_summary.tsv, and provenance.

Upstream/downstream:
  Upstream:
    rnaseq-expression-flow or rnaseq-count-flow provides count matrices.

  Downstream:
    rnaseq-enrichment-flow consumes significant_genes.tsv and ranked_genes.tsv.
    rnaseq-report-flow can collect the DE output directory.

Advanced step passthrough:
  Optional expert slots for native tool parameters. They default to empty
  and are not needed for normal use.

  @deseq2-step: ... @: rnaseq-deseq2 R wrapper.
  @deseq2-shrink-step: ... @: rnaseq-deseq2-shrink R wrapper.
  @pca-step: ... @: rnaseq-pca R wrapper.
  @de-plot-step: ... @: Rscript invocation for DE plots.

Input examples:
  Count matrix:
    gene_id<TAB>control_1<TAB>control_2<TAB>treated_1<TAB>treated_2
    GENE1<TAB>10<TAB>12<TAB>40<TAB>42

  Metadata:
    sample<TAB>condition
    control_1<TAB>control
    control_2<TAB>control
    treated_1<TAB>treated
    treated_2<TAB>treated

Boundaries:
  r2 focuses on the count-matrix path. It does not rerun Salmon, Kallisto,
  STAR, HISAT2, featureCounts, or tximport. It does not infer experimental
  design or download annotation/gene sets. The flow validates and runs a
  reproducible DESeq2 route, but users remain responsible for design,
  covariates, replicate quality, and interpretation. The plots are standardized
  QC/report plots; manuscript figures should usually be regenerated from the
  output tables with project-specific styling.

Detailed documentation:
  https://github.com/taffish/rnaseq-de-flow

Wrapper options:
  -h, --help       Show this help.
  -v, --version    Show package and command version.
  --compile        Print generated shell code instead of running it.
