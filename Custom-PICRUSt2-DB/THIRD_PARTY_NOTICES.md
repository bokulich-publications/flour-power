# Licensing scope and third-party notices

The database-builder [LICENSE](LICENSE) uses the same BSD 3-Clause terms as `flour-power`, retaining attribution to the original `Custom-PICRUSt2-DB` contributors. It covers the database builder's original code and documentation. It does not relicense third-party source code, external software, reference databases, or downloaded genomes.

## PICRUSt2-derived modules

The following retained source files are derived from [PICRUSt2](https://github.com/picrust/picrust2), whose authors and contributors retain their copyright:

- `pipelines/tutorial_based/patches/picrust2/util.py`
- `pipelines/tutorial_based/patches/picrust2/wrap_hsp.py`

These files and their local modifications remain under the GNU General Public License, version 3, with the full text supplied in [pipelines/tutorial_based/patches/picrust2/LICENSE](pipelines/tutorial_based/patches/picrust2/LICENSE). The BSD grant for original repository material does not apply to these files. The license text was obtained from the [upstream license](https://github.com/picrust/picrust2/blob/master/LICENSE) on 3 December 2026; this retrieval date does not identify the source revision of the copied modules.

Modification notice: local changes include array conversion of HSP tip IDs in `wrap_hsp.py` and temporary-directory retention controlled by `PICRUST2_KEEP_TMP` in `util.py`. These modified copies were added to the original `Custom-PICRUSt2-DB` repository in commit `ed2c47a` on 20 February 2026, before its files were included in `flour-power`. They are locally modified versions, not an unmodified upstream PICRUSt2 release. The exact upstream source commit is not recorded. This integration changes no executable source files.

The surrounding workflow scripts call separately installed tools. Their inclusion in dependency lists does not distribute or relicense those tools or their databases. Preserve the applicable notices and terms when distributing third-party components or modified versions of them.
