# Tell's licence notice, which has to stay in everything with Tell in it.
#   include(notice.cmake), tell_notice(TEXT)     gives it: Tell's LICENSE, and the notice of fdlibm, whose sums a sound has
#   cmake -DBINARY=... -DTIMES=1 -DFILE=... -P notice.cmake
#       looks for it in something finished, and changes nothing. TIMES: how often it has to be in BINARY, once for each
#       kind of processor. FILE: where it has to be as a file too. If anything of it is missing this fails
function(tell_notice OUT)
  get_filename_component(top "${CMAKE_CURRENT_FUNCTION_LIST_DIR}/.." ABSOLUTE)
  file(READ "${top}/LICENSE" licence)
  file(READ "${top}/compiler/sound/sums.lua" sums)                  # the one place where it stands
  string(REGEX MATCHALL "\n--   [^\n]*" lines "${sums}")
  string(REPLACE ";" "" lines "${lines}")
  string(REPLACE "\n--   " "\n" fdlibm "${lines}")
  if(NOT licence MATCHES "Copyright" OR NOT fdlibm MATCHES "Copyright.*freely granted.*preserved")
    message(FATAL_ERROR "Tell's licence notice can't be read from ${top}/LICENSE and ${top}/compiler/sound/sums.lua")
  endif()
  set(${OUT} "The sound in here was written in Tell.\n\n${licence}\nIts sums are made after those of fdlibm:\n${fdlibm}\n"
      PARENT_SCOPE)
endfunction()

if(CMAKE_SCRIPT_MODE_FILE STREQUAL CMAKE_CURRENT_LIST_FILE)
  function(missing FROM)
    message(FATAL_ERROR "Tell's licence notice is missing from ${FROM}. It has to stay in everything with Tell in it.")
  endfunction()
  tell_notice(text)
  string(HEX "${text}" text)
  string(LENGTH "${text}" long)
  if(NOT EXISTS "${BINARY}")
    missing("${BINARY}")
  endif()
  file(READ "${BINARY}" all HEX)
  foreach(i RANGE 1 ${TIMES})
    string(FIND "${all}" "${text}" at)
    if(at LESS 0)
      missing("${BINARY}")
    endif()
    math(EXPR at "${at} + ${long}")
    string(SUBSTRING "${all}" ${at} -1 all)
  endforeach()
  set(there "")
  if(EXISTS "${FILE}")
    file(READ "${FILE}" there)                       # as text: on Windows CMake writes a text with other line ends
    string(HEX "${there}" there)
  endif()
  if(NOT there STREQUAL text)
    missing("${FILE}")
  endif()
endif()
