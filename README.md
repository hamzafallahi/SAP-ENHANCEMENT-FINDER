# SAP Enhancement & Exit Finder (`ZREP_ENHANCEMENT_FINDER`)

An ABAP report for discovering SAP enhancements and exits associated with a target transaction code (`TSTC` / `TSTCP`) and its development package hierarchy (`TADIR` / `TDEVC`), with granular filtering and interactive ALV (`CL_SALV_TABLE`) navigation[cite: 3].

## Key Features
- **Transaction & Package Resolution:** Resolves standard and parameter transactions (`RS_PARAM_TRANSACTION` / `/*...`) to their main program and package (`DEVCLASS`), optionally expanding child packages via `TDEVC`[cite: 3].
- **Multi-Type Enhancement Discovery:**
  - **Customer Exits (`SMOD` / `CMOD`):** Function module exits (`E`), screen exits (`S`), menu exits (`M`), and table exits (`T`) via `TADIR`, `MODSAP`, `MODSAPT`, `MODACT`, and `TFTIT`[cite: 3, 4].
  - **Classic BAdIs (`SE18`):** Retrieved via `TADIR` (`SXSD`), `SXS_INTER`, and `SXS_ATTRT`[cite: 3].
  - **New BAdIs & Enhancement Spots:** Retrieved via `TADIR` (`ENHS`), `BADI_SPOT`, and `ENHTEXT`[cite: 3].
- **Targeted Technical & DDIC Search:**
  - Resolves explicit `STRUCTURE-FIELD` inputs (e.g., `KUAGV-KUNNR`, `MARA-MEINS`) via `DD03L` to `ROLLNAME` without flooding bare field-name searches with false positives[cite: 1, 3].
  - Checks function module parameter references (`FUPARAREF`) and scans linked `ZX...` includes (`TFDIR` + `READ REPORT`)[cite: 3].
- **Interactive ALV Output:** Displays parent and component/BAdI descriptions side by side with hotspot navigation to `SMOD`, `SE37`, and `SE18`[cite: 3, 4].
- **Compatibility:** Written for NetWeaver 7.00+ (pre-7.40 ABAP syntax)[cite: 3].

## Architecture Flow

```mermaid
flowchart TD
    A["Selection Screen<br/>(p_tcode, p_subp, p_search, p_smod, p_fm, p_scr, p_menu, p_cbadi, p_nbadi)"] --> B["AT SELECTION-SCREEN OUTPUT<br/>Toggles MODIF ID 'SMD' based on p_smod"]
    B --> C["get_package<br/>TSTC / TSTCP -> Program -> TADIR (DEVCLASS)"]
    C --> D{"Package<br/>found?"}
    D -- "No" --> E["Error Message & Exit"]
    D -- "Yes" --> F["get_subpackages<br/>Builds gt_packages (optionally via TDEVC)"]
    F --> G["Collect SMOD / Classic BAdI / New BAdI<br/>from TADIR & related metadata tables into gt_results"]
    G --> H{"p_search<br/>entered?"}
    H -- "Yes" --> I["filter_by_search<br/>DD03L (on STRUCT-FIELD), FUPARAREF & ZX include scan"]
    H -- "No" --> J["display_salv<br/>CL_SALV_TABLE grid + SMOD/SE37/SE18 hotspots"]
    I --> J