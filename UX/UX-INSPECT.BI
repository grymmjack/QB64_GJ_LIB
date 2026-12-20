$INCLUDEONCE
' ============================================================================
' UX-INSPECT: devtools for a form - a form of its own that lists another form's elements
' (the tree), the picked element's box and styles (its own, a style sheet's, the
' defaults), and sets a style on it live. Include after UX.BI; UX-INSPECT.BM after UX.BM.
'
'   UXI_open target         inspect form target (makes the inspector's form: UXI.frm)
'   UXI_tick                each frame: the inspector's events, a rebuild when needed
'   UXI_pick x, y           pick the element at target point x, y (form px)
'   UXI_at&(x, y)           the element there, not picked (for a hover outline)
'   UXI_box n, x, y, w, h   element n's box in target px (FALSE = none)
'   UXI_key%(k)             Enter in the NAME / VALUE fields = SET (call before the form's key)
'   UXI_close               free the inspector's form
'
' The host draws both forms (UXI.target where it is, UXI.frm beside it), routes the mouse
' and keys to them, and outlines UXI_box of UXI.sel / the hovered element over the target.
' Nothing in it knows the host.
'
' (c) 2026 grymmjack — MIT License
' ============================================================================



TYPE UXI_OBJ
    target AS LONG    ' the form inspected (0 = none)
    frm AS LONG       ' the inspector's own form (0 = none)
    sel AS LONG       ' the element picked (its number in UX_tree$, 0 = none)
    every AS INTEGER  ' list the default styles too
    tree AS STRING    ' the target's UX_tree$ the list was made from
    props AS STRING   ' the picked element's UX_el_props$ the list was made from
    want AS INTEGER   ' make the inspector's form again (next UXI_tick)
    status AS STRING  ' the last SET's result
END TYPE
DIM SHARED UXI AS UXI_OBJ
