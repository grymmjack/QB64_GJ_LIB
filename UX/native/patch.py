#!/usr/bin/env python3
"""patch.py - UX's changes to the vendored RmlUi (native/rmlui), run by vendor.sh after
each copy. Never edit native/rmlui by hand: add a change here. Each change is applied
once (a second run sees it done) and fails loudly when RmlUi's code no longer matches,
so a new release is looked at, not silently left unpatched.

    python3 native/patch.py native/rmlui
"""
import sys, os

PATCHES = [
    # A text field's caret shows on a mouse-down of ANY button, but only the left button
    # focuses: a middle-click (UX: reset to the first value) or a right-click on several
    # fields left each with a caret blinking, none of them focused, never hidden again
    # (no blur comes to a field that never had the focus). Only the left button places
    # the caret now. Upstream RmlUi 6.3 has the same code (not filed yet).
    ("Source/Core/Elements/WidgetTextInput.cpp",
     """	case EventId::Mousedown:
	{
		if (event.GetTargetElement() == parent)
		{""",
     """	case EventId::Mousedown:
	{
		if (event.GetTargetElement() == parent && (event == EventId::Drag || event.GetParameter<int>("button", 0) == 0)) // (UX patch.py: the left button only)
		{"""),
    # RmlUi attaches an element's controllers in the alphabetical order of its attributes,
    # so data-event-change (UX: on-change=) ran BEFORE data-value stored the new value and
    # its statements read the old one (slider, number box, dropdown, text field; not
    # data-checked, which sorts first). The event controllers go last now. Upstream RmlUi
    # 6.3 has the same code (not filed yet). Checks: TEST/UX-EVENTS.BAS, TEST/UX-STATES.BAS.
    ("Source/Core/ElementUtilities.cpp",
     """#include "../../Include/RmlUi/Core/ElementUtilities.h"
""",
     """#include "../../Include/RmlUi/Core/ElementUtilities.h"
#include <algorithm> // (UX patch.py: std::stable_partition)
"""),
    ("Source/Core/ElementUtilities.cpp",
     """	bool result = false;

	// Now, we can safely initialize the data views""",
     """	bool result = false;

	// (UX patch.py: event controllers last, so an event's statements read the value it stored)
	std::stable_partition(initializer_list.begin(), initializer_list.end(),
		[](const ViewControllerInitializer& initializer) { return initializer.type != "event"; });

	// Now, we can safely initialize the data views"""),
]


def main():
    root = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "rmlui")
    bad = 0
    for rel, old, new in PATCHES:
        p = os.path.join(root, rel)
        s = open(p, encoding="utf-8", newline="").read()
        if new in s:
            continue
        if s.count(old) != 1:
            print(f"patch.py: {rel}: the code to patch is not there once ({s.count(old)}x) - look at it again", file=sys.stderr)
            bad += 1
            continue
        open(p, "w", encoding="utf-8", newline="").write(s.replace(old, new))
        print(f"patch.py: patched {rel}")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
