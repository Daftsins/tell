# The Lua that runs make.lua while something is built. Nothing of it gets into a release. A tuning build has one inside,
# to play the sound with: tell_lua_library().
#   include(lua.cmake)     from a CMakeLists.txt, not from a function: it may turn C on
# Gives TELL_LUA_RUN, the program, and TELL_LUA_NEEDS, what has to be built before it can run.
# TELL_LUA: another one to take, any from 5.1 on. If it isn't given: for this computer, one from lua.org is built. For
# another system it is one that is installed here, since what is built then doesn't run here.
set(TELL_LUA "" CACHE FILEPATH "The Lua that runs Tell's make.lua, any from 5.1 on. Empty: Tell finds or builds one")
if(NOT DEFINED TELL_LUA_NAMES)
  set(TELL_LUA_NAMES lua5.4 lua luajit)
endif()
# Where its source is kept once it is here. Several builds may have the same folder
set(TELL_LUA_AT "${CMAKE_BINARY_DIR}/tell-lua" CACHE PATH "The folder for the source of Lua, from lua.org")
# For the test (plugin/tests/make.sh): where it comes from, and after how many seconds in which nothing comes it is
# asked again. It takes less than one as a rule (2026-12-25), and without an end a dead line held a build for ever
if(NOT DEFINED TELL_LUA_FROM)
  set(TELL_LUA_FROM "https://www.lua.org/ftp")
endif()
if(NOT DEFINED TELL_LUA_PATIENCE)
  set(TELL_LUA_PATIENCE 20)
endif()

function(_tell_lua_fetch FILE SUM)                                   # three times at most
  get_filename_component(_tell_name "${FILE}" NAME)
  math(EXPR _tell_most "${TELL_LUA_PATIENCE} * 6")                   # for one try, also if a little comes now and then
  foreach(_tell_try 1 2 3)
    file(DOWNLOAD "${TELL_LUA_FROM}/${_tell_name}" "${FILE}" STATUS _tell_got
         INACTIVITY_TIMEOUT ${TELL_LUA_PATIENCE} TIMEOUT ${_tell_most})
    list(GET _tell_got 0 _tell_code)
    if(_tell_code EQUAL 0)
      file(SHA256 "${FILE}" _tell_is)
      if(_tell_is STREQUAL SUM)
        return()
      endif()
      set(_tell_got "what came is not the file we expected, its sum is ${_tell_is}")
    endif()
    file(REMOVE "${FILE}")
  endforeach()
  message(FATAL_ERROR "Lua can't be fetched from ${TELL_LUA_FROM}: ${_tell_got}. "
                      "Look at your connection and try again. To run make.lua, one that is here already will do: -DTELL_LUA=/some/where/lua")
endfunction()
function(_tell_lua_source OUT)                                       # the C files of Lua, without its two programs
  # tests/get-luas.sh has the same version and sum, and plugin/tests/make.sh compares them
  set(_tell_lua lua-5.4.9)
  set(_tell_sum 2335b6c582a52654f94612bf10d2f4672805d05329aa6568b1d8cd9e5c6fb8e6)
  file(LOCK "${TELL_LUA_AT}/lock" GUARD FUNCTION)
  if(NOT EXISTS "${TELL_LUA_AT}/${_tell_lua}/src/lua.c")
    _tell_lua_fetch("${TELL_LUA_AT}/${_tell_lua}.tar.gz" ${_tell_sum})
    file(ARCHIVE_EXTRACT INPUT "${TELL_LUA_AT}/${_tell_lua}.tar.gz" DESTINATION "${TELL_LUA_AT}")
  endif()
  file(GLOB _tell_c "${TELL_LUA_AT}/${_tell_lua}/src/*.c")
  list(FILTER _tell_c EXCLUDE REGEX "/luac?\\.c$")
  set(${OUT} "${_tell_c}" PARENT_SCOPE)
endfunction()

# Lua as a library, `tell_lua_inside`, for a tuning build only. From a function too: C is on since this file was read
function(tell_lua_library)
  if(TARGET tell_lua_inside)
    return()
  endif()
  _tell_lua_source(_tell_c)
  add_library(tell_lua_inside STATIC EXCLUDE_FROM_ALL ${_tell_c})
  list(GET _tell_c 0 _tell_at)
  get_filename_component(_tell_at "${_tell_at}" DIRECTORY)
  target_include_directories(tell_lua_inside SYSTEM PUBLIC "${_tell_at}")
  # With it a call of Lua's own uses _setjmp. The usual one of a Mac asks the system each time, which an audio thread
  # may not (tests/get-luas.sh)
  target_compile_definitions(tell_lua_inside PRIVATE LUA_USE_POSIX)
  set_target_properties(tell_lua_inside PROPERTIES POSITION_INDEPENDENT_CODE ON C_VISIBILITY_PRESET hidden)
endfunction()

set(TELL_LUA_NEEDS "")
if(GSDF_TUNING_CONTROLS)
  enable_language(C)
endif()
if(TELL_LUA)
  set(TELL_LUA_RUN "${TELL_LUA}")
elseif(CMAKE_CROSSCOMPILING)
  find_program(TELL_LUA_FOUND NAMES ${TELL_LUA_NAMES} NO_CMAKE_FIND_ROOT_PATH)
  if(NOT TELL_LUA_FOUND)
    message(FATAL_ERROR "Tell needs a Lua of this computer, since it builds for another system. "
                        "Install one, or say where it is: -DTELL_LUA=/some/where/lua")
  endif()
  set(TELL_LUA_RUN "${TELL_LUA_FOUND}")
else()
  if(NOT TARGET tell_lua)
    enable_language(C)
    _tell_lua_source(_tell_c)
    list(GET _tell_c 0 _tell_at)
    get_filename_component(_tell_at "${_tell_at}" DIRECTORY)
    add_executable(tell_lua EXCLUDE_FROM_ALL ${_tell_c} "${_tell_at}/lua.c")
    if(UNIX)
      target_link_libraries(tell_lua PRIVATE m ${CMAKE_DL_LIBS})
    endif()
    if(APPLE)                                    # it runs here, whatever the plugin is built for
      set_target_properties(tell_lua PROPERTIES OSX_ARCHITECTURES "${CMAKE_HOST_SYSTEM_PROCESSOR}")
    endif()
  endif()
  set(TELL_LUA_RUN "$<TARGET_FILE:tell_lua>")
  set(TELL_LUA_NEEDS tell_lua)
endif()
