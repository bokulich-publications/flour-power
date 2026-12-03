# PICRUSt2 compatibility and diagnostic files

This directory retains local PICRUSt2 compatibility work used by selected tutorial wrappers. It is not a standalone PICRUSt2 installation or a replacement for a versioned environment.

| File | Retained purpose |
| --- | --- |
| [picrust2/wrap_hsp.py](picrust2/wrap_hsp.py) | PICRUSt2-derived HSP wrapper using `numpy.asarray(known_tips).tofile(...)` to handle array-like tip IDs. |
| [picrust2/util.py](picrust2/util.py) | PICRUSt2-derived utilities with a `TemporaryDirectory` implementation that can retain diagnostics when `PICRUST2_KEEP_TMP=1`. |
| [sitecustomize.py](sitecustomize.py) | Python startup hook that, when `PICRUST2_KEEP_TMP=1`, attempts to disable cleanup on the imported `picrust2.util.TemporaryDirectory`. |

Selected wrappers prepend this directory to `PYTHONPATH` and set `PICRUST2_KEEP_TMP=1`. The startup hook can then affect the imported PICRUSt2 package for that process and child processes. The nested `picrust2/` directory has no `__init__.py`; prepending the patch path alone does **not** establish that these copied modules override an installed regular `picrust2` package. The startup hook may act on the installed module instead. Check the loaded module paths and record any changes made directly to the conda environment when reproducing a run.

These files do not include `picrust2_pipeline_singleRef.py`, which is called by the prediction jobs. The exact source and version of that entrypoint, the installed PICRUSt2 modules, and any environment-level edits must be recorded separately. The repository does not identify the upstream commit from which the copied modules were taken.

Temporary-directory retention is intended for HSP diagnosis and can leave substantial files outside the repository. Locations differ among wrappers; the failure-detection helper uses a fixed historical home-directory path. Preserve needed diagnostics with the corresponding prediction variant and clean them only after review.

## Upstream attribution

The `picrust2/` files are derived from [PICRUSt2](https://github.com/picrust/picrust2) and retain its GNU GPL v3 terms, supplied in [picrust2/LICENSE](picrust2/LICENSE). They are excluded from the database builder's BSD 3-Clause grant. The local array-conversion and temporary-directory modifications were present when these copies were added to the original `Custom-PICRUSt2-DB` repository in commit `ed2c47a` on 20 February 2026; the exact upstream source revision is not recorded. See [third-party notices](../../../THIRD_PARTY_NOTICES.md) for the licensing scope and modification notice. No executable patch files were changed during integration into `flour-power`.
