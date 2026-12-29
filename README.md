# estsamp 1.0.0

Audit which observations move between estimation samples. Requires Stata 16.0 or later and uses official commands only.

## Install

### From SSC (recommended)

`estsamp` is published on the Boston College Statistical Software Components (SSC) archive:

```stata
ssc install estsamp, replace
help estsamp
```

To also copy the example script (`estsamp_example.do`) into your current working directory:

```stata
ssc install estsamp, all replace
do estsamp_example.do
```

### From GitHub (development / pinned release)

Install directly from GitHub (`main` or tag `v1.0.0`):

```stata
net install estsamp, from("https://raw.githubusercontent.com/lichenzhao060507/estsamp/main") replace
net get estsamp, from("https://raw.githubusercontent.com/lichenzhao060507/estsamp/main")
```

For offline installation from a cloned local directory, replace the URL with the local folder path containing `stata.toc`.

## Compare samples

```stata
sysuse auto, clear
quietly regress price weight
estimates store short
quietly regress price weight i.rep78
estimates store full
estsamp short full, cause balance(mpg) common(shared) generate(membership)
matrix list r(transitions)
```

For binary flags already in the data, use `estsamp if eligible, flags(s1 s2 s3) panel(id) pairs(all)`. Flags must be observed and binary throughout the selection. ID variables must be observed. Each ID counts once per sample even when dates differ.

The default report follows the supplied order. Turnover adds exits and entries. Jaccard and the share of the union are percentages. For two samples the scalar `r(jaccard_pct)` equals `r(jaccard)[1,2]`. Stata gives each returned name one type. Copy matrices before running another r-class command.

## Interpretation

- Use unchanged estimation data. The count check detects disagreements with e(N), including frequency-weight sums. Edits preserving these totals may escape detection. Reported sizes and balance use unweighted rows.
- Each directional difference is split into sole missing, multiple missing, FE singleton and other complete exclusions. Marginal counts can overlap. The singleton calculation holds the target sample fixed and iteratively removes complete candidates unique in a recovered FE dimension. This pool can differ from the estimator's original restricted sample. Missing metadata and unrecorded filters limit attribution.
- Balance compares each group to adjacent common rows. Cluster inference defaults to the panel ID. Without clustering, inference uses Welch's test. See `help estsamp` for small groups and stored results.

## Certification and compatibility

Requires Stata 16.0 or later (official commands only; pure in-memory implementation with no OS-specific calls). To reproduce the certification suite in a fresh Stata session, install the command, change to the repository root, and run `do tests/cscript_estsamp.do`. The script clears data and stored estimates, runs twice with variable abbreviation off and on, and executes the optional `reghdfe` check when installed. Release `v1.0.0` passed all 62 assertions on StataNow 19.5 MP (Windows) under `version 16.0` syntax. Reports from other Stata versions or operating systems are welcome via GitHub Issues.

Chenzhao Li, Zhejiang University of Technology · MIT license
