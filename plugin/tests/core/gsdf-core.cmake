# A made-up private core, `plumtree`, for core.sh. This is all that one needs: the target gsdf_core, which the GSDF SDK
# links into each plugin. Its include folder may have plugin_core/look.h and plugin_core/licence.h in it, and TELL_PARTS is
# a folder like the example's `parts`. Each of the three may be missing.
add_library(gsdf_core INTERFACE)
target_include_directories(gsdf_core INTERFACE "${CMAKE_CURRENT_LIST_DIR}/include")
set_target_properties(gsdf_core PROPERTIES TELL_PARTS "${CMAKE_CURRENT_LIST_DIR}/tell")
