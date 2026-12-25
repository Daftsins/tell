# Small Echo, a plugin whose sound is src/sound.tell. It needs the GSDF SDK beside Tell:
#   cmake -S . -B build && cmake --build build
cmake_minimum_required(VERSION 3.21)
get_property(_multi GLOBAL PROPERTY GENERATOR_IS_MULTI_CONFIG)
if(NOT _multi AND NOT CMAKE_BUILD_TYPE)
  set(CMAKE_BUILD_TYPE Release CACHE STRING "Debug, Release, RelWithDebInfo or MinSizeRel")
endif()
# What is shipped runs on both kinds of Mac, from macOS 13 on. While tuning, this Mac is enough. Other systems look past it
if(NOT GSDF_TUNING_CONTROLS AND (_multi OR CMAKE_BUILD_TYPE STREQUAL "Release"))
  set(CMAKE_OSX_ARCHITECTURES "arm64;x86_64" CACHE STRING "For which kinds of Mac")
  set(CMAKE_OSX_DEPLOYMENT_TARGET "13.0" CACHE STRING "From which macOS on")
endif()
project(SmallEcho VERSION 1.0.0 LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
# With Visual Studio: what a plugin needs of its C++ goes into it (/MT), since it isn't on every Windows
set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")

set(TELL_PLUGIN "${CMAKE_CURRENT_SOURCE_DIR}/.." CACHE PATH "The folder `plugin` of Tell")
set(GSDF_SDK_SOURCE "${TELL_PLUGIN}/../../gsdf-sdk/framework/sdk" CACHE PATH "The folder framework/sdk of the GSDF SDK")
if(NOT EXISTS "${GSDF_SDK_SOURCE}/CMakeLists.txt")
  message(FATAL_ERROR "The GSDF SDK isn't at ${GSDF_SDK_SOURCE}. Clone https://github.com/Daftsins/gsdf-sdk beside Tell, "
                      "or say where it is: -DGSDF_SDK_SOURCE=/some/where/gsdf-sdk/framework/sdk")
endif()
option(GSDF_GUI "A window made of a web page. This one is drawn by the SDK and doesn't need it" OFF)
add_subdirectory("${GSDF_SDK_SOURCE}" gsdf-sdk EXCLUDE_FROM_ALL)

gsdf_add_standalone(SmallEchoApp SOURCES src/plugin.cpp
  NAME "Small Echo"  BUNDLE_ID dev.tell.example.smallecho  VERSION ${PROJECT_VERSION})
# AU_SUBTYPE and AU_MANUFACTURER are how a Mac finds the AU, for ever
gsdf_add_plugin(SmallEcho SOURCES src/plugin.cpp
  CLAP SmallEcho  VST3 SmallEchoVST3  AU SmallEchoAU
  AU_TYPE aufx  AU_SUBTYPE Smec  AU_MANUFACTURER Tell
  AU_VENDOR "Tell Examples"  AU_NAME "Small Echo"  AU_BUNDLE_ID dev.tell.example.smallecho
  VERSION ${PROJECT_VERSION})
gsdf_add_rt_test(SmallEchoRt SOURCES src/plugin.cpp)   # does anything take memory or wait where the sound plays?
set_target_properties(SmallEchoRt PROPERTIES EXCLUDE_FROM_ALL ON)

include("${TELL_PLUGIN}/tell.cmake")
tell_add_sound(SmallEcho FILE src/sound.tell SETTINGS src/settings.txt PARTS parts TARGETS SmallEchoApp SmallEchoRt)
