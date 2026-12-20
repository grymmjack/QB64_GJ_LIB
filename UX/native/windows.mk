# windows.mk - the UX native library with QB64-PE's own compiler, for build.bat (no bash
# needed). Run by QB64-PE's mingw32-make from this folder; the same sources, flags, objects
# and archive as build.sh, so either can follow the other.
#
#   CXX, AR    QB64-PE's g++ / ar (build.bat passes them)

SHELL := cmd.exe
OBJ   := build/Windows
LIB   := ux_link.a
FLAGS := -std=gnu++20 -O2 -fno-strict-aliasing -w -DRMLUI_STATIC_LIB -DRMLUI_VERSION=\"6.3\" \
         -Irmlui/Include -Irmlui/Source

# every .cpp below a folder
below = $(foreach d,$(wildcard $(1)/*),$(call below,$(d))) $(filter %.cpp,$(wildcard $(1)/*.cpp))
SRCS := $(sort $(foreach s,$(call below,rmlui/Source/Core),$(if $(findstring /FontEngineDefault/,$(s)),,$(s))) \
               $(call below,rmlui/Source/Debugger) $(wildcard *.cpp))
obj   = $(OBJ)/$(subst /,_,$(1:.cpp=.o))
OBJS := $(foreach s,$(SRCS),$(call obj,$(s)))

$(LIB): $(OBJS)
	$(file >$(OBJ)/objects.txt,$(OBJS))
	@if exist $(LIB) del $(LIB)
	"$(AR)" rcs $(LIB) @$(OBJ)/objects.txt

# one rule per source; the wrapper's own sources also follow its headers
define rule
$(call obj,$(1)): $(1) $(if $(filter rmlui/%,$(1)),,$(wildcard *.h))
	@echo $(1)
	@"$(CXX)" $(FLAGS) -c $(1) -o $$@
endef
$(foreach s,$(SRCS),$(eval $(call rule,$(s))))
