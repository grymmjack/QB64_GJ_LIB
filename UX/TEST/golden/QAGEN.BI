' QAGEN.BI - the form QAGEN's values (ux-gen --bi gen.html).
' Generated: do not edit - run ux-gen again when the form changes. QAGEN.BM (ux-gen --bm)
' has QAGEN_get / QAGEN_put (the current form <-> a QAGEN_VALUES).
$INCLUDEONCE
CONST QAGEN_FORM_ID = "QAGEN"
CONST QAGEN_COLOR_V = "COLOR"
CONST QAGEN_MODE    = "MODE"
CONST QAGEN_NOTE    = "NOTE"
CONST QAGEN_SPEED   = "SPEED"
CONST QAGEN_MY_NAME = "my_name"
CONST QAGEN_V2X     = "v2X"
CONST QAGEN_WIDTH_V = "width"
TYPE QAGEN_VALUES
    COLOR_V AS STRING ' #FF8800
    MODE    AS STRING ' ERASE
    NOTE    AS STRING ' 123
    SPEED   AS DOUBLE ' 40
    MY_NAME AS STRING ' SKY 2
    V2X     AS DOUBLE ' -1
    WIDTH_V AS DOUBLE ' 320
END TYPE
