# Personalized report generation

This folder documents generation of personalized HealthFerm sourdough microbiome reports for citizen-science participants. The workflow combines sample metadata, 16S bacterial profiles, ITS fungal profiles, sourdough community classes, static visual assets, translated report text, and batch conversion steps to produce participant-specific HTML reports and PDFs in seven languages.

## Notebook flow

1. `1_reports_with_all_visuals_html_english_update.ipynb`, `2_reports_with_all_visuals_html_german_update.ipynb`, `3_reports_with_all_visuals_html_dutch_update.ipynb`, `4_reports_with_all_visuals_html_romanian_update.ipynb`, `5_reports_with_all_visuals_html_finnish_update.ipynb`, `6_reports_with_all_visuals_html_french_update.ipynb`, and `7_reports_with_all_visuals_html_italian_update.ipynb` generate one language-specific HTML report for the selected `identifier`.
2. `1_reports_batch_pdf_english.ipynb`, `2_reports_batch_pdf_german.ipynb`, `3_reports_batch_pdf_dutch.ipynb`, `4_reports_batch_pdf_romanian.ipynb`, `5_reports_batch_pdf_finnish.ipynb`, `6_reports_batch_pdf_french.ipynb`, and `7_reports_batch_pdf_italian.ipynb` batch-run the matching HTML notebook with `papermill`, organize samples by hub and language, check missing outputs, and document HTML-to-PDF conversion.
3. `8_metadata_overview_distribution_plots_HF_feedback_survey.ipynb` creates distribution plots from the feedback survey, including report reception, participant experience, and Dough-Pro use.

## Other files

- `input_data/` contains report-generation inputs, including metadata, language assignments, 16S and ITS relative abundance tables, combined feature tables, community cluster assignments, and positive/negative indicator taxa by cluster.
- `assets/` contains static report assets such as HealthFerm/ETH logos, report graphics, the learn-more graphic, and the Dough-Pro QR code.
- `Dough-pro-system-prompt.rtf` stores the system prompt used for the Dough-Pro assistant that helps participants interpret their sourdough reports.

## Requirements

The notebooks were authored with the `qiime2-amplicon-2024.10` Jupyter kernel. Core dependencies include `qiime2`, `pandas`, `numpy`, `scipy`, `matplotlib`, `seaborn`, `geopandas`, `shapely`, `contextily`, `folium`, `jinja2`, `papermill`, and `openpyxl`. PDF conversion is documented with headless Google Chrome or Node.js/Puppeteer.

## Notes for reuse

Notebook outputs are included as examples of expected report formats, tables, and rendered figures. Several steps depend on absolute LP5/LP7 integration paths, report assets being present in expected output folders, taxonomy mapping pickles, translated text embedded in each language notebook, manual rerun notes, and manually curated sample rerun lists. Before publishing participant-facing reports, verify sample IDs, language assignments, rendered layout, assets, generated PDFs, and the intended Dough-Pro prompt version.
