# A sound written in Tell in a plugin of the GSDF SDK. From a CMakeLists.txt:
#   include(/some/where/tell/plugin/tell.cmake)
#   gsdf_add_standalone(MyApp ...)  gsdf_add_plugin(My ...)
#   tell_add_sound(My FILE src/sound.tell SETTINGS src/settings.txt [PARTS parts ...] TARGETS MyApp ...)
# It makes the C++ of the sound whenever one of its files is newer, before anything is compiled. A mistake in the sound
# stops the build at its line. PARTS: folders with words made of C++ (make.lua). TARGETS: what compiles the plugin's source
# besides its formats: the app, a test, AUv3, AAX.
# A private core (`gsdf_core`, "The private core" in the SDK's GsdfSDKHelpers.cmake) may bring such a folder too, in its
# property TELL_PARTS. It comes after the plugin's own, so its words are added, and its headers go first.
# With GSDF_TUNING_CONTROLS on, the sound's file is read again after each save, and the plugin's window has it in it
# (window.h). That build has Lua and paths of this computer in it, and is never given away.
# The source begins with #include <tell/sound.h> and ends with <tell/formats.h> (sound.h and formats.h beside this). Tell's licence notice gets into all of them by itself.
include("${CMAKE_CURRENT_LIST_DIR}/lua.cmake")
include("${CMAKE_CURRENT_LIST_DIR}/notice.cmake")

function(_tell_write PATH TEXT)                    # only if it is another one: whatever needs it would be built again
  set(was "")
  if(EXISTS "${PATH}")
    file(READ "${PATH}" was)
  endif()
  if(NOT was STREQUAL TEXT OR NOT EXISTS "${PATH}")
    file(WRITE "${PATH}" "${TEXT}")
  endif()
endfunction()

# The notice as a file, those of the SDK beside it, and as C++: a list of bytes, since MSVC takes no text that long
function(_tell_licences FOLDER)
  tell_notice(text)
  _tell_write("${FOLDER}/licences/TELL-LICENSE.txt" "${text}")
  foreach(name LICENSE NOTICE THIRD_PARTY_NOTICES.md)              # its Apache licence asks for them (4.)
    foreach(from "${GSDF_SDK_DIR}" "${GSDF_SDK_DIR}/..")
      if(EXISTS "${from}/${name}")
        configure_file("${from}/${name}" "${FOLDER}/licences/${name}" COPYONLY)
        break()
      endif()
    endforeach()
    if(NOT EXISTS "${FOLDER}/licences/${name}")
      message(FATAL_ERROR "The GSDF SDK has no ${name} beside ${GSDF_SDK_DIR}, and it has to go along with a plugin.")
    endif()
  endforeach()
  string(HEX "${text}" bytes)
  string(REGEX REPLACE "(..)" "0x\\1," bytes "${bytes}")
  string(REGEX REPLACE "(0x0a,)" "\\1\n" bytes "${bytes}")
  _tell_write("${FOLDER}/notice.cpp" "// made by tell.cmake: the text of licences/TELL-LICENSE.txt, which stays in what is built
#if defined(_MSC_VER) && defined(_M_IX86)
#pragma comment(linker, \"/INCLUDE:_tell_notice\")
#elif defined(_MSC_VER)
#pragma comment(linker, \"/INCLUDE:tell_notice\")
#endif
#if defined(__has_attribute)
#if __has_attribute(retain)
#define KEPT __attribute__((used, retain))
#else
#define KEPT __attribute__((used))
#endif
#else
#define KEPT
#endif
extern \"C\" {
extern const unsigned char tell_notice[];
KEPT const unsigned char tell_notice[] = {
${bytes}0};
}
")
endfunction()

# Into one thing that is built. FOLDER: where the files go if it isn't a bundle of a Mac
function(_tell_notice_in TARGET MADE FOLDER)
  file(GLOB files "${MADE}/licences/*")
  target_sources(${TARGET} PRIVATE "${MADE}/notice.cpp")
  get_target_property(bundle ${TARGET} BUNDLE)
  if(APPLE AND bundle)                             # in the target itself, so they are there before it is signed
    target_sources(${TARGET} PRIVATE ${files})
    set_source_files_properties(${files} PROPERTIES MACOSX_PACKAGE_LOCATION Resources/licences)
    set(at "$<TARGET_BUNDLE_CONTENT_DIR:${TARGET}>/Resources/licences")
  else()
    set(at "${FOLDER}/licences")
    # gsdf_add_vst3 puts the same VST3 together a second time, as .vst3.bundle
    string(REPLACE "/vst3/${TARGET}.vst3/" "/${TARGET}.vst3.bundle/" also "${at}")
    foreach(folder IN LISTS at also)
      add_custom_command(TARGET ${TARGET} POST_BUILD COMMAND ${CMAKE_COMMAND} -E make_directory "${folder}"
                         COMMAND ${CMAKE_COMMAND} -E copy_if_different ${files} "${folder}" VERBATIM)
    endforeach()
  endif()
  set(times 1)
  get_target_property(kinds ${TARGET} OSX_ARCHITECTURES)
  if(APPLE AND kinds)
    list(LENGTH kinds times)
  endif()
  add_custom_command(TARGET ${TARGET} POST_BUILD
    COMMAND ${CMAKE_COMMAND} "-DBINARY=$<TARGET_FILE:${TARGET}>" "-DFILE=${at}/TELL-LICENSE.txt" -DTIMES=${times}
            -P "${CMAKE_CURRENT_FUNCTION_LIST_DIR}/notice.cmake" VERBATIM)
endfunction()

# What gsdf_add_plugin made of NAME: `target|folder` for each
function(_tell_bundles OUT NAME)
  set(r "")
  get_property(products GLOBAL PROPERTY GSDF_PRODUCT_BUNDLES)
  foreach(one IN LISTS products)                   # plugin|target|format|path, _gsdf_record_product in the SDK
    string(REPLACE "|" ";" one "${one}")
    list(GET one 0 plugin)
    list(GET one 1 target)
    list(GET one 2 format)
    list(GET one 3 path)
    if(plugin STREQUAL NAME)
      if(format STREQUAL "clap")
        set(path "$<TARGET_FILE_DIR:${target}>")
      elseif(NOT format STREQUAL "lv2")
        string(APPEND path "/Contents/Resources")
      endif()
      list(APPEND r "${target}|${path}")
    endif()
  endforeach()
  set(${OUT} "${r}" PARENT_SCOPE)
endfunction()

# What plays the sound while it is tuned (tune.h), as a library of its own. MADE: where parts.cpp is. The rest: the folders
# with the headers of words made of C++
function(_tell_tune NAME MADE)
  if(WIN32)
    message(FATAL_ERROR "A tuning build is for a Mac so far. For Windows: -DGSDF_TUNING_CONTROLS=OFF")
  endif()
  tell_lua_library()
  set(live "${CMAKE_CURRENT_FUNCTION_LIST_DIR}/../apps/sound/mac")
  add_library(${NAME}_tune STATIC EXCLUDE_FROM_ALL "${CMAKE_CURRENT_FUNCTION_LIST_DIR}/tune.cpp" "${live}/live.cpp" "${MADE}/parts.cpp")
  set_source_files_properties("${MADE}/parts.cpp" PROPERTIES GENERATED ON)
  add_dependencies(${NAME}_tune ${NAME}_tell)
  target_include_directories(${NAME}_tune PRIVATE ${ARGN})
  target_link_libraries(${NAME}_tune PRIVATE tell_lua_inside gsdf_sdk)  # a part may use the SDK
  if(TARGET gsdf_core)                                               # or a core of one's own
    target_link_libraries(${NAME}_tune PRIVATE gsdf_core)
  endif()
  target_compile_features(${NAME}_tune PRIVATE cxx_std_20)
  # `a * b + c` in two steps, as in the C++ that is shipped (to_cpp.lua), or the bits would be others
  target_compile_options(${NAME}_tune PRIVATE -ffp-contract=off)
  # What could wait or take memory on an audio thread is told, in live.cpp, tune.cpp and the parts
  include(CheckCXXCompilerFlag)
  check_cxx_compiler_flag(-Wfunction-effects TELL_SEES_WAITING)
  if(TELL_SEES_WAITING)
    target_compile_options(${NAME}_tune PRIVATE -Wfunction-effects)
  endif()
  set_target_properties(${NAME}_tune PROPERTIES POSITION_INDEPENDENT_CODE ON CXX_VISIBILITY_PRESET hidden VISIBILITY_INLINES_HIDDEN ON)
endfunction()

function(tell_add_sound NAME)
  cmake_parse_arguments(ARG "" "FILE;SETTINGS" "PARTS;TARGETS" ${ARGN})
  if(NOT ARG_FILE OR NOT ARG_SETTINGS OR ARG_UNPARSED_ARGUMENTS)
    message(FATAL_ERROR "tell_add_sound(${NAME} FILE sound.tell SETTINGS settings.txt [PARTS folder ...] [TARGETS ...])")
  endif()
  if(TARGET gsdf_core)
    get_target_property(theirs gsdf_core TELL_PARTS)
    if(theirs)
      list(APPEND ARG_PARTS ${theirs})
    endif()
  endif()
  _tell_bundles(bundles ${NAME})
  if(NOT bundles)
    message(FATAL_ERROR "tell_add_sound(${NAME}): there is no plugin ${NAME}. It comes after gsdf_add_plugin(${NAME} ...)")
  endif()
  get_filename_component(plugin "${CMAKE_CURRENT_FUNCTION_LIST_DIR}" ABSOLUTE)
  get_filename_component(tell "${plugin}/.." ABSOLUTE)
  get_filename_component(sound "${ARG_FILE}" ABSOLUTE)
  get_filename_component(settings "${ARG_SETTINGS}" ABSOLUTE)
  get_filename_component(folder "${sound}" DIRECTORY)
  set(made "${CMAKE_CURRENT_BINARY_DIR}/${NAME}-tell")

  # the headers, anew whenever something they are made of is newer
  file(GLOB needs CONFIGURE_DEPENDS "${tell}/*.lua" "${tell}/kit/*.lua" "${tell}/compiler/*.lua" "${tell}/compiler/*/*.lua"
       "${tell}/apps/sound/words.lua" "${tell}/apps/library/*.lua" "${tell}/apps/library/words/*.lua" "${folder}/*.tell")
  set(more "")
  set(headers "")
  foreach(part IN LISTS ARG_PARTS)
    get_filename_component(part "${part}" ABSOLUTE)
    file(GLOB_RECURSE inside CONFIGURE_DEPENDS "${part}/*")
    list(APPEND needs ${inside})
    list(APPEND more --parts "${part}")
    list(PREPEND headers "${part}")                                # a header of the last folder goes first
  endforeach()
  if(EXISTS "${settings}")
    list(APPEND needs "${settings}")
  endif()
  set(tuned "")
  if(GSDF_TUNING_CONTROLS)
    list(APPEND more --add)
    set(tuned "${made}/tell_made/parts.cpp")
  endif()
  file(MAKE_DIRECTORY "${made}/tell_made")
  add_custom_command(OUTPUT "${made}/made" BYPRODUCTS "${made}/tell_made/sound.h" "${made}/tell_made/settings.h" ${tuned}
    COMMAND "${TELL_LUA_RUN}" "${plugin}/make.lua" "${sound}" "${settings}" "${made}/tell_made" ${more}
    COMMAND ${CMAKE_COMMAND} -E touch "${made}/made"
    DEPENDS "${sound}" "${plugin}/make.lua" "${plugin}/take.lua" ${needs} ${TELL_LUA_NEEDS} COMMENT "The C++ of ${ARG_FILE}" VERBATIM)
  add_custom_target(${NAME}_tell DEPENDS "${made}/made")
  foreach(name sound window formats)
    _tell_write("${made}/tell/${name}.h" "#include \"${plugin}/${name}.h\"\n")
  endforeach()

  if(GSDF_TUNING_CONTROLS)
    _tell_tune(${NAME} "${made}/tell_made" ${headers})
  endif()
  set(compiles ${ARG_TARGETS})
  if(TARGET ${NAME}_objects)
    list(APPEND compiles ${NAME}_objects)
  endif()
  foreach(target IN LISTS compiles)
    if(NOT TARGET ${target})
      message(FATAL_ERROR "tell_add_sound(${NAME}): there is no target ${target}")
    endif()
    add_dependencies(${target} ${NAME}_tell)
    target_include_directories(${target} PRIVATE "${made}" ${headers})
    target_compile_definitions(${target} PRIVATE TELL_ADD_SOUND=1)
    target_compile_features(${target} PRIVATE cxx_std_17)
  endforeach()
  if(GSDF_TUNING_CONTROLS)                         # into each thing that is linked, and nothing in a release
    set(linked ${ARG_TARGETS})
    foreach(one IN LISTS bundles)
      string(REGEX REPLACE "\\|.*" "" one "${one}")
      list(APPEND linked ${one})
    endforeach()
    list(REMOVE_DUPLICATES linked)
    foreach(target IN LISTS linked)
      target_link_libraries(${target} PRIVATE ${NAME}_tune)
    endforeach()
  endif()

  # the notice
  set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${tell}/LICENSE" "${tell}/compiler/sound/sums.lua")
  _tell_licences("${made}")
  set(done "")
  foreach(target IN LISTS ARG_TARGETS)
    list(APPEND bundles "${target}|$<TARGET_FILE_DIR:${target}>")
  endforeach()
  foreach(one IN LISTS bundles)
    string(REPLACE "|" ";" one "${one}")
    list(GET one 0 target)
    list(GET one 1 path)
    if(NOT target IN_LIST done)
      list(APPEND done ${target})
      _tell_notice_in(${target} "${made}" "${path}")
      # the names of functions and values in it are nobody's business
      if(APPLE)
        target_link_options(${target} PRIVATE "$<$<CONFIG:Release,MinSizeRel>:LINKER:-x>")
      elseif(NOT MSVC)
        target_link_options(${target} PRIVATE "$<$<CONFIG:Release,MinSizeRel>:-s>")
      endif()
    endif()
  endforeach()
endfunction()
