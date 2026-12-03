*&---------------------------------------------------------------------*
*& Report  ZREP_ENHANCEMENT_FINDER
*&---------------------------------------------------------------------*
*& Description: Enhancement & Exit Finder for Transaction Codes.       *
*& Features: Finds Customer Exits (SMOD/CMOD), Classic BAdIs (SE18),   *
*&           and New BAdIs / Enhancement Spots with granular filters.  *
*& Upgraded: Safe DD03L lookup on STRUCTURE-FIELD input, individual    *
*&           component/BAdI descriptions, and 7.00 syntax compliance.  *
*& Compatibility: NetWeaver 7.00+ (Pre-7.40 ABAP Syntax Compliant)     *
*&---------------------------------------------------------------------*
REPORT zrep_enhancement_finder.

*----------------------------------------------------------------------*
* TYPE DEFINITIONS
*----------------------------------------------------------------------*
TYPES: BEGIN OF ty_result,
         enh_type  TYPE char25,         " Exit/BAdI Category
         enh_name  TYPE trobj_name,     " Enhancement / Spot / BAdI Name
         member    TYPE char40,         " Component (FM, Subscreen, Function Code, BAdI)
         devclass  TYPE tadir-devclass, " Package
         cmod_prj  TYPE modact-name,    " Assigned CMOD Project (if any)
         text      TYPE char80,         " Parent Enhancement / Spot / Classic BAdI Desc.
         comp_text TYPE char80,         " Individual Component / New BAdI Desc.
       END OF ty_result.

TYPES: ty_result_tab TYPE STANDARD TABLE OF ty_result.

TYPES: BEGIN OF ty_pkg,
         devclass TYPE tadir-devclass,
       END OF ty_pkg.
TYPES: ty_pkg_tab TYPE STANDARD TABLE OF ty_pkg.

TYPES: BEGIN OF ty_tadir,
         obj_name TYPE tadir-obj_name,
         devclass TYPE tadir-devclass,
       END OF ty_tadir.

TYPES: BEGIN OF ty_smod_key,
         obj_name TYPE modsap-name,
       END OF ty_smod_key.

TYPES: BEGIN OF ty_modact_key,
         member TYPE modact-member,
       END OF ty_modact_key.

TYPES: BEGIN OF ty_badi_key,
         obj_name TYPE sxs_attrt-exit_name,
       END OF ty_badi_key.

TYPES: BEGIN OF ty_enh_key,
         obj_name TYPE enhtext-enhname,
       END OF ty_enh_key.

TYPES: BEGIN OF ty_fm_key,
         funcname TYPE tftit-funcname,
       END OF ty_fm_key.

TYPES: BEGIN OF ty_modsap,
         name   TYPE modsap-name,
         typ    TYPE modsap-typ,
         member TYPE modsap-member,
       END OF ty_modsap.

TYPES: BEGIN OF ty_modsapt,
         name    TYPE modsapt-name,
         modtext TYPE modsapt-modtext,
       END OF ty_modsapt.

TYPES: BEGIN OF ty_tftit,
         funcname TYPE tftit-funcname,
         stext    TYPE tftit-stext,
       END OF ty_tftit.

TYPES: BEGIN OF ty_modact,
         name   TYPE modact-name,
         member TYPE modact-member,
       END OF ty_modact.

TYPES: BEGIN OF ty_sxs_attrt,
         exit_name TYPE sxs_attrt-exit_name,
         text      TYPE sxs_attrt-text,
       END OF ty_sxs_attrt.

TYPES: BEGIN OF ty_sxs_inter,
         exit_name  TYPE sxs_inter-exit_name,
         inter_name TYPE sxs_inter-inter_name,
       END OF ty_sxs_inter.

TYPES: BEGIN OF ty_badi_spot,
         enhspotname TYPE badi_spot-enhspotname,
         badi_name   TYPE badi_spot-badi_name,
       END OF ty_badi_spot.

TYPES: BEGIN OF ty_enhtext,
         enhname TYPE enhtext-enhname,
         text    TYPE enhtext-text,
       END OF ty_enhtext.

TYPES: BEGIN OF ty_fupararef,
         funcname  TYPE fupararef-funcname,
         structure TYPE fupararef-structure,
       END OF ty_fupararef.

*----------------------------------------------------------------------*
* GLOBAL DATA
*----------------------------------------------------------------------*
DATA: gt_results  TYPE ty_result_tab,
      gt_packages TYPE ty_pkg_tab,
      gv_pgmna    TYPE tstc-pgmna,
      gv_devclass TYPE tadir-devclass.

* SALV References
DATA: gr_table     TYPE REF TO cl_salv_table,
      gr_functions TYPE REF TO cl_salv_functions,
      gr_columns   TYPE REF TO cl_salv_columns_table,
      gr_column    TYPE REF TO cl_salv_column_table,
      gr_display   TYPE REF TO cl_salv_display_settings,
      gr_events    TYPE REF TO cl_salv_events_table.

*----------------------------------------------------------------------*
* LOCAL CLASS FOR SALV EVENT HANDLING
*----------------------------------------------------------------------*
CLASS lcl_event_handler DEFINITION.
  PUBLIC SECTION.
    METHODS:
      on_link_click FOR EVENT link_click OF cl_salv_events_table
        IMPORTING row column,
      on_double_click FOR EVENT double_click OF cl_salv_events_table
        IMPORTING row column.
  PRIVATE SECTION.
    METHODS:
      navigate IMPORTING is_row TYPE ty_result
                         iv_col TYPE lvc_fname.
ENDCLASS.

CLASS lcl_event_handler IMPLEMENTATION.
  METHOD on_link_click.
    DATA: ls_selected TYPE ty_result.
    READ TABLE gt_results INTO ls_selected INDEX row.
    IF sy-subrc = 0.
      me->navigate( is_row = ls_selected iv_col = column ).
    ENDIF.
  ENDMETHOD.

  METHOD on_double_click.
    DATA: ls_selected TYPE ty_result.
    READ TABLE gt_results INTO ls_selected INDEX row.
    IF sy-subrc = 0.
      me->navigate( is_row = ls_selected iv_col = column ).
    ENDIF.
  ENDMETHOD.

  METHOD navigate.
    DATA: lv_obj TYPE char30.

    CASE is_row-enh_type.
      WHEN 'Customer Exit' OR 'Screen Exit' OR 'Menu Exit' OR 'Table Exit'.
        lv_obj = is_row-enh_name.
        SET PARAMETER ID 'MON' FIELD lv_obj.
        CALL TRANSACTION 'SMOD' AND SKIP FIRST SCREEN.

      WHEN 'FM Exit'.
        IF iv_col = 'MEMBER' AND is_row-member IS NOT INITIAL.
          lv_obj = is_row-member.
          SET PARAMETER ID 'LIB' FIELD lv_obj.
          CALL TRANSACTION 'SE37' AND SKIP FIRST SCREEN.
        ELSE.
          lv_obj = is_row-enh_name.
          SET PARAMETER ID 'MON' FIELD lv_obj.
          CALL TRANSACTION 'SMOD' AND SKIP FIRST SCREEN.
        ENDIF.

      WHEN 'Classic BAdI'.
        lv_obj = is_row-enh_name.
        SET PARAMETER ID 'EXN' FIELD lv_obj.
        CALL TRANSACTION 'SE18' AND SKIP FIRST SCREEN.

      WHEN 'Enhancement Spot' OR 'New BAdI / Spot'.
        lv_obj = is_row-enh_name.
        SET PARAMETER ID 'ENHSPOT' FIELD lv_obj.
        CALL TRANSACTION 'SE18' AND SKIP FIRST SCREEN.

      WHEN OTHERS.
        MESSAGE 'No navigation mapped for this item' TYPE 'S' DISPLAY LIKE 'I'.
    ENDCASE.
  ENDMETHOD.
ENDCLASS.

DATA: gr_event_handler TYPE REF TO lcl_event_handler.

*----------------------------------------------------------------------*
* SELECTION SCREEN
*----------------------------------------------------------------------*
SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE title_b1.
  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(28) text_tc FOR FIELD p_tcode.
    PARAMETERS: p_tcode TYPE tstc-tcode OBLIGATORY DEFAULT 'VA01'.
  SELECTION-SCREEN END OF LINE.

  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(28) text_sub FOR FIELD p_subp.
    PARAMETERS: p_subp AS CHECKBOX DEFAULT 'X'.
  SELECTION-SCREEN END OF LINE.

  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(28) text_src FOR FIELD p_search.
    PARAMETERS: p_search TYPE char40.
  SELECTION-SCREEN END OF LINE.
SELECTION-SCREEN END OF BLOCK b1.

SELECTION-SCREEN BEGIN OF BLOCK b2 WITH FRAME TITLE title_b2.
  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(28) text_smd FOR FIELD p_smod.
    PARAMETERS: p_smod AS CHECKBOX DEFAULT 'X' USER-COMMAND ucomm_smod.
  SELECTION-SCREEN END OF LINE.

  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 5(24) text_fm FOR FIELD p_fm.
    PARAMETERS: p_fm AS CHECKBOX DEFAULT 'X' MODIF ID smd.
  SELECTION-SCREEN END OF LINE.

  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 5(24) text_scr FOR FIELD p_scr.
    PARAMETERS: p_scr AS CHECKBOX DEFAULT 'X' MODIF ID smd.
  SELECTION-SCREEN END OF LINE.

  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 5(24) text_mnu FOR FIELD p_menu.
    PARAMETERS: p_menu AS CHECKBOX DEFAULT 'X' MODIF ID smd.
  SELECTION-SCREEN END OF LINE.

  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(28) text_cbd FOR FIELD p_cbadi.
    PARAMETERS: p_cbadi AS CHECKBOX DEFAULT 'X'.
  SELECTION-SCREEN END OF LINE.

  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(28) text_nbd FOR FIELD p_nbadi.
    PARAMETERS: p_nbadi AS CHECKBOX DEFAULT 'X'.
  SELECTION-SCREEN END OF LINE.
SELECTION-SCREEN END OF BLOCK b2.

*----------------------------------------------------------------------*
* INITIALIZATION
*----------------------------------------------------------------------*
INITIALIZATION.
  title_b1 = 'Target Transaction & Search Filter'.
  title_b2 = 'Enhancement Scope & Exit Types'.
  text_tc  = 'Transaction Code'.
  text_sub = 'Include Sub-Packages'.
  text_src = 'Tech / Struct-Field / DDIC'.
  text_smd = 'Customer Exits (SMOD/CMOD)'.
  text_fm  = '  -> Function Modules (FM)'.
  text_scr = '  -> Subscreens / Dynpros'.
  text_mnu = '  -> Menu Exits / F-Codes'.
  text_cbd = 'Classic BAdIs (SE18)'.
  text_nbd = 'New BAdIs / Enh. Spots'.

*----------------------------------------------------------------------*
* AT SELECTION-SCREEN OUTPUT
*----------------------------------------------------------------------*
AT SELECTION-SCREEN OUTPUT.
  LOOP AT SCREEN.
    IF screen-group1 = 'SMD'.
      IF p_smod = 'X'.
        screen-active = '1'.
      ELSE.
        screen-active = '0'.
      ENDIF.
      MODIFY SCREEN.
    ENDIF.
  ENDLOOP.

*----------------------------------------------------------------------*
* START-OF-SELECTION
*----------------------------------------------------------------------*
START-OF-SELECTION.
  PERFORM get_package USING p_tcode CHANGING gv_pgmna gv_devclass.

  IF gv_devclass IS INITIAL.
    MESSAGE 'Main development package could not be found for this transaction.' TYPE 'E'.
    RETURN.
  ENDIF.

  PERFORM get_subpackages USING gv_devclass CHANGING gt_packages.

  IF p_smod = 'X'.
    PERFORM find_customer_exits USING gt_packages.
  ENDIF.

  IF p_cbadi = 'X'.
    PERFORM find_classic_badis USING gt_packages.
  ENDIF.

  IF p_nbadi = 'X'.
    PERFORM find_new_badis USING gt_packages.
  ENDIF.

  IF p_search IS NOT INITIAL.
    PERFORM filter_by_search USING p_search CHANGING gt_results.
  ENDIF.

  PERFORM display_salv.

*----------------------------------------------------------------------*
* SUBROUTINES
*----------------------------------------------------------------------*

*&---------------------------------------------------------------------*
*& Form GET_PACKAGE
*&---------------------------------------------------------------------*
FORM get_package USING    pv_tcode    TYPE tstc-tcode
                 CHANGING cv_pgmna    TYPE tstc-pgmna
                          cv_devclass TYPE tadir-devclass.

  DATA: lv_param TYPE tstcp-param,
        lv_tcode TYPE tstc-tcode.

  CLEAR: cv_pgmna, cv_devclass, lv_param, lv_tcode.

  SELECT SINGLE pgmna FROM tstc INTO cv_pgmna WHERE tcode = pv_tcode.

  IF cv_pgmna = 'RS_PARAM_TRANSACTION' OR cv_pgmna IS INITIAL.
    SELECT SINGLE param FROM tstcp INTO lv_param WHERE tcode = pv_tcode.
    IF lv_param IS NOT INITIAL.
      IF lv_param(2) = '/*'.
        lv_tcode = lv_param+2.
        SPLIT lv_tcode AT space INTO lv_tcode lv_param.
        TRANSLATE lv_tcode TO UPPER CASE.
        SELECT SINGLE pgmna FROM tstc INTO cv_pgmna WHERE tcode = lv_tcode.
      ENDIF.
    ENDIF.
  ENDIF.

  IF cv_pgmna IS NOT INITIAL AND cv_pgmna <> 'RS_PARAM_TRANSACTION'.
    SELECT SINGLE devclass FROM tadir INTO cv_devclass
      WHERE pgmid    = 'R3TR'
        AND object   = 'PROG'
        AND obj_name = cv_pgmna.
  ENDIF.

  IF cv_devclass IS INITIAL.
    SELECT SINGLE devclass FROM tadir INTO cv_devclass
      WHERE pgmid    = 'R3TR'
        AND object   = 'TRAN'
        AND obj_name = pv_tcode.
  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form GET_SUBPACKAGES
*&---------------------------------------------------------------------*
FORM get_subpackages USING    pv_devclass TYPE tadir-devclass
                     CHANGING ct_packages TYPE ty_pkg_tab.

  DATA: ls_pkg TYPE ty_pkg.

  CLEAR: ct_packages, ls_pkg.
  ls_pkg-devclass = pv_devclass.
  APPEND ls_pkg TO ct_packages.

  IF p_subp = 'X'.
    SELECT devclass FROM tdevc
      APPENDING CORRESPONDING FIELDS OF TABLE ct_packages
      WHERE parentcl = pv_devclass.

    SORT ct_packages BY devclass.
    DELETE ADJACENT DUPLICATES FROM ct_packages COMPARING devclass.
  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form FIND_CUSTOMER_EXITS
*&---------------------------------------------------------------------*
FORM find_customer_exits USING pt_packages TYPE ty_pkg_tab.

  DATA: lt_tadir       TYPE TABLE OF ty_tadir,
        ls_tadir       TYPE ty_tadir,
        lt_smod_keys   TYPE TABLE OF ty_smod_key,
        ls_smod_key    TYPE ty_smod_key,
        lt_modact_keys TYPE TABLE OF ty_modact_key,
        ls_modact_key  TYPE ty_modact_key,
        lt_fm_keys     TYPE TABLE OF ty_fm_key,
        ls_fm_key      TYPE ty_fm_key,
        lt_modsap      TYPE TABLE OF ty_modsap,
        ls_modsap      TYPE ty_modsap,
        lt_modsapt     TYPE TABLE OF ty_modsapt,
        ls_modsapt     TYPE ty_modsapt,
        lt_tftit       TYPE TABLE OF ty_tftit,
        ls_tftit       TYPE ty_tftit,
        lt_modact      TYPE TABLE OF ty_modact,
        ls_modact      TYPE ty_modact,
        ls_result      TYPE ty_result,
        lv_found       TYPE c.

  IF pt_packages IS INITIAL.
    RETURN.
  ENDIF.

  SELECT obj_name devclass FROM tadir
    INTO TABLE lt_tadir
    FOR ALL ENTRIES IN pt_packages
    WHERE pgmid    = 'R3TR'
      AND object   = 'SMOD'
      AND devclass = pt_packages-devclass.

  IF lt_tadir IS INITIAL.
    RETURN.
  ENDIF.

  LOOP AT lt_tadir INTO ls_tadir.
    ls_smod_key-obj_name = ls_tadir-obj_name.
    APPEND ls_smod_key TO lt_smod_keys.
  ENDLOOP.
  SORT lt_smod_keys BY obj_name.
  DELETE ADJACENT DUPLICATES FROM lt_smod_keys COMPARING obj_name.

  LOOP AT lt_tadir INTO ls_tadir.
    ls_modact_key-member = ls_tadir-obj_name.
    APPEND ls_modact_key TO lt_modact_keys.
  ENDLOOP.
  SORT lt_modact_keys BY member.
  DELETE ADJACENT DUPLICATES FROM lt_modact_keys COMPARING member.

  SELECT name typ member FROM modsap
    INTO TABLE lt_modsap
    FOR ALL ENTRIES IN lt_smod_keys
    WHERE name = lt_smod_keys-obj_name.

  SELECT name modtext FROM modsapt
    INTO TABLE lt_modsapt
    FOR ALL ENTRIES IN lt_smod_keys
    WHERE sprsl = sy-langu
      AND name  = lt_smod_keys-obj_name.

  SELECT name member FROM modact
    INTO TABLE lt_modact
    FOR ALL ENTRIES IN lt_modact_keys
    WHERE member = lt_modact_keys-member.

  " Collect FM exit names (TYP = 'E') to fetch individual short texts from TFTIT
  LOOP AT lt_modsap INTO ls_modsap WHERE typ = 'E' AND member IS NOT INITIAL.
    ls_fm_key-funcname = ls_modsap-member.
    APPEND ls_fm_key TO lt_fm_keys.
  ENDLOOP.
  SORT lt_fm_keys BY funcname.
  DELETE ADJACENT DUPLICATES FROM lt_fm_keys COMPARING funcname.

  IF lt_fm_keys IS NOT INITIAL.
    SELECT funcname stext FROM tftit
      INTO TABLE lt_tftit
      FOR ALL ENTRIES IN lt_fm_keys
      WHERE spras    = sy-langu
        AND funcname = lt_fm_keys-funcname.
  ENDIF.

  LOOP AT lt_tadir INTO ls_tadir.
    CLEAR: ls_modsapt, ls_modact, lv_found.
    READ TABLE lt_modsapt INTO ls_modsapt WITH KEY name = ls_tadir-obj_name.
    READ TABLE lt_modact INTO ls_modact WITH KEY member = ls_tadir-obj_name.

    LOOP AT lt_modsap INTO ls_modsap WHERE name = ls_tadir-obj_name.
      CLEAR: ls_result, ls_tftit.

      CASE ls_modsap-typ.
        WHEN 'E'.
          IF p_fm <> 'X'.
            CONTINUE.
          ENDIF.
          ls_result-enh_type = 'FM Exit'.
          READ TABLE lt_tftit INTO ls_tftit WITH KEY funcname = ls_modsap-member.
          ls_result-comp_text = ls_tftit-stext.

        WHEN 'S'.
          IF p_scr <> 'X'.
            CONTINUE.
          ENDIF.
          ls_result-enh_type = 'Screen Exit'.
          ls_result-comp_text = 'Subscreen Component'.

        WHEN 'M'.
          IF p_menu <> 'X'.
            CONTINUE.
          ENDIF.
          ls_result-enh_type = 'Menu Exit'.
          ls_result-comp_text = 'Menu / Function Code'.

        WHEN 'T'.
          ls_result-enh_type = 'Table Exit'.

        WHEN OTHERS.
          ls_result-enh_type = 'Customer Exit'.
      ENDCASE.

      lv_found = 'X'.
      ls_result-enh_name = ls_tadir-obj_name.
      ls_result-member   = ls_modsap-member.
      ls_result-devclass = ls_tadir-devclass.
      ls_result-cmod_prj = ls_modact-name.
      ls_result-text     = ls_modsapt-modtext.
      APPEND ls_result TO gt_results.
    ENDLOOP.

    IF lv_found = ' ' AND p_fm = 'X' AND p_scr = 'X' AND p_menu = 'X'.
      CLEAR ls_result.
      ls_result-enh_type = 'Customer Exit'.
      ls_result-enh_name = ls_tadir-obj_name.
      ls_result-devclass = ls_tadir-devclass.
      ls_result-cmod_prj = ls_modact-name.
      ls_result-text     = ls_modsapt-modtext.
      APPEND ls_result TO gt_results.
    ENDIF.
  ENDLOOP.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form FIND_CLASSIC_BADIS
*&---------------------------------------------------------------------*
FORM find_classic_badis USING pt_packages TYPE ty_pkg_tab.

  DATA: lt_tadir     TYPE TABLE OF ty_tadir,
        ls_tadir     TYPE ty_tadir,
        lt_badi_keys TYPE TABLE OF ty_badi_key,
        ls_badi_key  TYPE ty_badi_key,
        lt_sxs_attrt TYPE TABLE OF ty_sxs_attrt,
        ls_sxs_attrt TYPE ty_sxs_attrt,
        lt_sxs_inter TYPE TABLE OF ty_sxs_inter,
        ls_sxs_inter TYPE ty_sxs_inter,
        ls_result    TYPE ty_result.

  IF pt_packages IS INITIAL.
    RETURN.
  ENDIF.

  SELECT obj_name devclass FROM tadir
    INTO TABLE lt_tadir
    FOR ALL ENTRIES IN pt_packages
    WHERE pgmid    = 'R3TR'
      AND object   = 'SXSD'
      AND devclass = pt_packages-devclass.

  IF lt_tadir IS INITIAL.
    RETURN.
  ENDIF.

  LOOP AT lt_tadir INTO ls_tadir.
    ls_badi_key-obj_name = ls_tadir-obj_name.
    APPEND ls_badi_key TO lt_badi_keys.
  ENDLOOP.
  SORT lt_badi_keys BY obj_name.
  DELETE ADJACENT DUPLICATES FROM lt_badi_keys COMPARING obj_name.

  SELECT exit_name text FROM sxs_attrt
    INTO TABLE lt_sxs_attrt
    FOR ALL ENTRIES IN lt_badi_keys
    WHERE sprsl     = sy-langu
      AND exit_name = lt_badi_keys-obj_name.

  SELECT exit_name inter_name FROM sxs_inter
    INTO TABLE lt_sxs_inter
    FOR ALL ENTRIES IN lt_badi_keys
    WHERE exit_name = lt_badi_keys-obj_name.

  LOOP AT lt_tadir INTO ls_tadir.
    CLEAR: ls_sxs_attrt, ls_sxs_inter, ls_result.
    READ TABLE lt_sxs_attrt INTO ls_sxs_attrt WITH KEY exit_name = ls_tadir-obj_name.
    READ TABLE lt_sxs_inter INTO ls_sxs_inter WITH KEY exit_name = ls_tadir-obj_name.

    ls_result-enh_type  = 'Classic BAdI'.
    ls_result-enh_name  = ls_tadir-obj_name.
    ls_result-member    = ls_sxs_inter-inter_name.
    ls_result-devclass  = ls_tadir-devclass.
    ls_result-text      = ls_sxs_attrt-text.
    ls_result-comp_text = ls_sxs_attrt-text.
    APPEND ls_result TO gt_results.
  ENDLOOP.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form FIND_NEW_BADIS
*&---------------------------------------------------------------------*
FORM find_new_badis USING pt_packages TYPE ty_pkg_tab.

  DATA: lt_tadir     TYPE TABLE OF ty_tadir,
        ls_tadir     TYPE ty_tadir,
        lt_enh_keys  TYPE TABLE OF ty_enh_key,
        ls_enh_key   TYPE ty_enh_key,
        lt_badi_spot TYPE TABLE OF ty_badi_spot,
        ls_badi_spot TYPE ty_badi_spot,
        lt_enhtext   TYPE TABLE OF ty_enhtext,
        ls_enhtext   TYPE ty_enhtext,
        ls_badi_txt  TYPE ty_enhtext,
        ls_result    TYPE ty_result,
        lv_found     TYPE c.

  IF pt_packages IS INITIAL.
    RETURN.
  ENDIF.

  SELECT obj_name devclass FROM tadir
    INTO TABLE lt_tadir
    FOR ALL ENTRIES IN pt_packages
    WHERE pgmid    = 'R3TR'
      AND object   = 'ENHS'
      AND devclass = pt_packages-devclass.

  IF lt_tadir IS INITIAL.
    RETURN.
  ENDIF.

  LOOP AT lt_tadir INTO ls_tadir.
    ls_enh_key-obj_name = ls_tadir-obj_name.
    APPEND ls_enh_key TO lt_enh_keys.
  ENDLOOP.
  SORT lt_enh_keys BY obj_name.
  DELETE ADJACENT DUPLICATES FROM lt_enh_keys COMPARING obj_name.

  SELECT enhspotname badi_name FROM badi_spot
    INTO TABLE lt_badi_spot
    FOR ALL ENTRIES IN lt_enh_keys
    WHERE enhspotname = lt_enh_keys-obj_name.

  " Collect both Enhancement Spot names and BAdI definition names for ENHTEXT lookup
  LOOP AT lt_badi_spot INTO ls_badi_spot WHERE badi_name IS NOT INITIAL.
    ls_enh_key-obj_name = ls_badi_spot-badi_name.
    APPEND ls_enh_key TO lt_enh_keys.
  ENDLOOP.
  SORT lt_enh_keys BY obj_name.
  DELETE ADJACENT DUPLICATES FROM lt_enh_keys COMPARING obj_name.

  IF lt_enh_keys IS NOT INITIAL.
    SELECT enhname text FROM enhtext
      INTO TABLE lt_enhtext
      FOR ALL ENTRIES IN lt_enh_keys
      WHERE language = sy-langu
        AND enhname  = lt_enh_keys-obj_name.
  ENDIF.

  LOOP AT lt_tadir INTO ls_tadir.
    CLEAR: ls_enhtext, lv_found.
    READ TABLE lt_enhtext INTO ls_enhtext WITH KEY enhname = ls_tadir-obj_name.

    LOOP AT lt_badi_spot INTO ls_badi_spot WHERE enhspotname = ls_tadir-obj_name.
      lv_found = 'X'.
      CLEAR: ls_result, ls_badi_txt.
      READ TABLE lt_enhtext INTO ls_badi_txt WITH KEY enhname = ls_badi_spot-badi_name.

      ls_result-enh_type = 'New BAdI / Spot'.
      ls_result-enh_name = ls_tadir-obj_name.
      ls_result-member   = ls_badi_spot-badi_name.
      ls_result-devclass = ls_tadir-devclass.

      IF ls_enhtext-text IS NOT INITIAL.
        ls_result-text = ls_enhtext-text.
      ELSE.
        ls_result-text = ls_badi_txt-text.
      ENDIF.

      IF ls_badi_txt-text IS NOT INITIAL.
        ls_result-comp_text = ls_badi_txt-text.
      ELSE.
        ls_result-comp_text = ls_enhtext-text.
      ENDIF.

      APPEND ls_result TO gt_results.
    ENDLOOP.

    IF lv_found = ' '.
      CLEAR ls_result.
      ls_result-enh_type  = 'Enhancement Spot'.
      ls_result-enh_name  = ls_tadir-obj_name.
      ls_result-devclass  = ls_tadir-devclass.
      ls_result-text      = ls_enhtext-text.
      ls_result-comp_text = ls_enhtext-text.
      APPEND ls_result TO gt_results.
    ENDIF.
  ENDLOOP.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form FILTER_BY_SEARCH (Safe DD03L on STRUCTURE-FIELD & FUPARAREF)
*&---------------------------------------------------------------------*
FORM filter_by_search USING    pv_search  TYPE char40
                      CHANGING ct_results TYPE ty_result_tab.

  DATA: lv_search    TYPE string,
        lv_struct    TYPE string,
        lv_field     TYPE string,
        lv_rollname  TYPE string,
        lv_tabname   TYPE dd03l-tabname,
        lv_fieldname TYPE dd03l-fieldname,
        lv_pattern   TYPE string,
        ls_result    TYPE ty_result,
        lt_fpar      TYPE TABLE OF ty_fupararef,
        ls_fpar      TYPE ty_fupararef,
        lt_matched_fm TYPE TABLE OF rs38l_fnam,
        lv_matched   TYPE c,
        lv_enh       TYPE string,
        lv_mem       TYPE string,
        lv_txt       TYPE string,
        lv_ctxt      TYPE string,
        lv_prj       TYPE string,
        lt_code      TYPE TABLE OF string,
        lv_line      TYPE string,
        lv_p_include TYPE program.

  IF pv_search IS INITIAL.
    RETURN.
  ENDIF.

  lv_search = pv_search.
  TRANSLATE lv_search TO UPPER CASE.

  " 1. Only resolve DD03L when STRUCTURE-FIELD notation ('-') is explicitly given
  "    so bare field names like KUNNR, MATNR, or BUKRS do not cause false positives.
  IF lv_search CS '-'.
    SPLIT lv_search AT '-' INTO lv_struct lv_field.

    IF lv_struct IS NOT INITIAL AND lv_field IS NOT INITIAL.
      lv_tabname   = lv_struct.
      lv_fieldname = lv_field.

      SELECT SINGLE rollname FROM dd03l INTO lv_rollname
        WHERE tabname   = lv_tabname
          AND fieldname = lv_fieldname
          AND as4local  = 'A'.

      SELECT funcname structure FROM fupararef INTO TABLE lt_fpar
        WHERE structure = lv_struct.

      IF lv_rollname IS NOT INITIAL.
        SELECT funcname structure FROM fupararef APPENDING TABLE lt_fpar
          WHERE structure = lv_rollname.
      ENDIF.
    ENDIF.
  ELSE.
    " Single token without '-': treat as structure / data element / keyword
    SELECT funcname structure FROM fupararef INTO TABLE lt_fpar
      WHERE structure = lv_search.
  ENDIF.

  LOOP AT lt_fpar INTO ls_fpar.
    APPEND ls_fpar-funcname TO lt_matched_fm.
  ENDLOOP.
  SORT lt_matched_fm.
  DELETE ADJACENT DUPLICATES FROM lt_matched_fm.

  " 2. Build Wildcard Pattern
  IF lv_search CA '*+'.
    lv_pattern = lv_search.
  ELSE.
    CONCATENATE '*' lv_search '*' INTO lv_pattern.
  ENDIF.

  " 3. Filter Results
  LOOP AT ct_results INTO ls_result.
    lv_matched = ' '.

    lv_enh  = ls_result-enh_name.  TRANSLATE lv_enh  TO UPPER CASE.
    lv_mem  = ls_result-member.    TRANSLATE lv_mem  TO UPPER CASE.
    lv_txt  = ls_result-text.      TRANSLATE lv_txt  TO UPPER CASE.
    lv_ctxt = ls_result-comp_text. TRANSLATE lv_ctxt TO UPPER CASE.
    lv_prj  = ls_result-cmod_prj.  TRANSLATE lv_prj  TO UPPER CASE.

    IF lv_enh  CP lv_pattern OR
       lv_mem  CP lv_pattern OR
       lv_txt  CP lv_pattern OR
       lv_ctxt CP lv_pattern OR
       lv_prj  CP lv_pattern.
      lv_matched = 'X'.
    ENDIF.

    IF lv_matched = ' ' AND lv_rollname IS NOT INITIAL.
      IF lv_txt CP '*' && lv_rollname && '*' OR lv_ctxt CP '*' && lv_rollname && '*'.
        lv_matched = 'X'.
      ENDIF.
    ENDIF.

    IF lv_matched = ' ' AND ls_result-member IS NOT INITIAL.
      READ TABLE lt_matched_fm WITH KEY table_line = ls_result-member TRANSPORTING NO FIELDS.
      IF sy-subrc = 0.
        lv_matched = 'X'.
      ENDIF.
    ENDIF.

    IF lv_matched = ' ' AND ls_result-enh_type = 'FM Exit' AND ls_result-member IS NOT INITIAL.
      SELECT SINGLE include FROM tfdir INTO lv_p_include
        WHERE funcname = ls_result-member.

      IF sy-subrc = 0 AND lv_p_include IS NOT INITIAL.
        CONCATENATE 'ZX' lv_p_include+3 INTO lv_p_include.
        CLEAR lt_code.
        READ REPORT lv_p_include INTO lt_code.
        IF sy-subrc = 0.
          LOOP AT lt_code INTO lv_line.
            TRANSLATE lv_line TO UPPER CASE.
            IF lv_line CS lv_search OR
               ( lv_rollname IS NOT INITIAL AND lv_line CS lv_rollname ).
              lv_matched = 'X'.
              EXIT.
            ENDIF.
          ENDLOOP.
        ENDIF.
      ENDIF.
    ENDIF.

    IF lv_matched = ' '.
      DELETE ct_results.
    ENDIF.
  ENDLOOP.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form DISPLAY_SALV
*&---------------------------------------------------------------------*
FORM display_salv.

  DATA: lx_msg   TYPE REF TO cx_salv_msg,
        lv_title TYPE lvc_title,
        lv_short_s TYPE scrtext_s,
        lv_short_m TYPE scrtext_m,
        lv_short_l TYPE scrtext_l.

  IF gt_results IS INITIAL.
    MESSAGE 'No enhancements found matching the specified criteria.' TYPE 'S' DISPLAY LIKE 'E'.
    RETURN.
  ENDIF.

  TRY.
      cl_salv_table=>factory(
        IMPORTING
          r_salv_table = gr_table
        CHANGING
          t_table      = gt_results ).
    CATCH cx_salv_msg INTO lx_msg.
      MESSAGE 'SALV initialization failed.' TYPE 'E'.
  ENDTRY.

  gr_functions = gr_table->get_functions( ).
  gr_functions->set_all( abap_true ).

  gr_display = gr_table->get_display_settings( ).
  gr_display->set_striped_pattern( abap_true ).
  CONCATENATE 'Enhancements & Exits for Transaction:' p_tcode INTO lv_title SEPARATED BY space.
  gr_display->set_list_header( lv_title ).

  gr_columns = gr_table->get_columns( ).
  gr_columns->set_optimize( abap_true ).

TRY.
      lv_short_s = 'Type'.
      lv_short_m = 'Enhancement Type'.
      lv_short_l = 'Enhancement Type'.
      gr_column ?= gr_columns->get_column( 'ENH_TYPE' ).
      gr_column->set_short_text( lv_short_s ).
      gr_column->set_medium_text( lv_short_m ).
      gr_column->set_long_text( lv_short_l ).

      lv_short_s = 'Enh. Name'.
      lv_short_m = 'Enhancement Name'.
      lv_short_l = 'Enhancement Name'.
      gr_column ?= gr_columns->get_column( 'ENH_NAME' ).
      gr_column->set_short_text( lv_short_s ).
      gr_column->set_medium_text( lv_short_m ).
      gr_column->set_long_text( lv_short_l ).
      gr_column->set_cell_type( if_salv_c_cell_type=>hotspot ).

      lv_short_s = 'Component'.
      lv_short_m = 'Component / Member'.
      lv_short_l = 'Component / FM / Subscreen'.
      gr_column ?= gr_columns->get_column( 'MEMBER' ).
      gr_column->set_short_text( lv_short_s ).
      gr_column->set_medium_text( lv_short_m ).
      gr_column->set_long_text( lv_short_l ).
      gr_column->set_cell_type( if_salv_c_cell_type=>hotspot ).

      lv_short_s = 'Package'.
      lv_short_m = 'Dev. Package'.
      lv_short_l = 'Development Package'.
      gr_column ?= gr_columns->get_column( 'DEVCLASS' ).
      gr_column->set_short_text( lv_short_s ).
      gr_column->set_medium_text( lv_short_m ).
      gr_column->set_long_text( lv_short_l ).

      lv_short_s = 'CMOD Prj'.
      lv_short_m = 'CMOD Project'.
      lv_short_l = 'CMOD Project Name'.
      gr_column ?= gr_columns->get_column( 'CMOD_PRJ' ).
      gr_column->set_short_text( lv_short_s ).
      gr_column->set_medium_text( lv_short_m ).
      gr_column->set_long_text( lv_short_l ).

      lv_short_s = 'Enh. Text'.
      lv_short_m = 'Enh. Description'.
      lv_short_l = 'Enhancement Description'.
      gr_column ?= gr_columns->get_column( 'TEXT' ).
      gr_column->set_short_text( lv_short_s ).
      gr_column->set_medium_text( lv_short_m ).
      gr_column->set_long_text( lv_short_l ).

      lv_short_s = 'Comp. Text'.
      lv_short_m = 'Comp. / BAdI Desc.'.
      lv_short_l = 'Component / BAdI Desc.'.
      gr_column ?= gr_columns->get_column( 'COMP_TEXT' ).
      gr_column->set_short_text( lv_short_s ).
      gr_column->set_medium_text( lv_short_m ).
      gr_column->set_long_text( lv_short_l ).

    CATCH cx_salv_not_found.
  ENDTRY.

  gr_events = gr_table->get_event( ).
  CREATE OBJECT gr_event_handler.
  SET HANDLER gr_event_handler->on_link_click   FOR gr_events.
  SET HANDLER gr_event_handler->on_double_click FOR gr_events.

  gr_table->display( ).

ENDFORM.