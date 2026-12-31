include_guard(GLOBAL)

function(_build_chatterino_impl _build_mode)
  if(NOT chatterino-embed_DIR)
    set(_is_fresh --fresh)
  endif()

  if(OS_WINDOWS)
    set(
      _cmake_extra
      "-DCMAKE_C_COMPILER=clang-cl;-DCMAKE_CXX_COMPILER=clang-cl;-DCMAKE_TOOLCHAIN_FILE=conan_toolchain.cmake"
    )
  elseif(OS_MACOS)
    set(_cmake_extra "-DCMAKE_OSX_DEPLOYMENT_TARGET=${CMAKE_OSX_DEPLOYMENT_TARGET}")
  endif()

  if(_build_mode STREQUAL "Debug")
    set(_c2_dir_suffix "debug")
  elseif(_build_mode STREQUAL "Release")
    set(_c2_dir_suffix "rel")
  else()
    message(FATAL_ERROR "invalid build mode (Debug/Release)")
  endif()

  set(_c2_dir "${CMAKE_CURRENT_LIST_DIR}/../../lib/chatterino2")
  set(_c2_build_dir "${_c2_dir}/build-${_c2_dir_suffix}")

  if(OS_WINDOWS)
    file(MAKE_DIRECTORY "${_c2_build_dir}")
    find_program(CONAN_COMMAND conan REQUIRED)
    # gersemi: off
    execute_process(
      COMMAND
        "${CONAN_COMMAND}" install ..
          -b missing
          --output-folder=.
          -s build_type=${_build_mode}
          -c tools.cmake.cmaketoolchain:generator=Ninja
          -c "user.openssl:windows_use_jom=True"
          ${CHATTERINO_CONAN_EXTRA}
      COMMAND_ERROR_IS_FATAL ANY
      OUTPUT_QUIET
      COMMAND_ECHO STDOUT
      WORKING_DIRECTORY "${_c2_build_dir}"
    )
    # gersemi: on
  endif()

  message(STATUS "Configure Chatterino (${_build_mode})")
  set(_spacer "========================================================")
  message(STATUS "${_spacer}")
  # gersemi: off
  execute_process(
    COMMAND
      "${CMAKE_COMMAND}"
        ..
        -G Ninja
        -DBUILD_APP=Off
        -DBUILD_EMBED=On
        -DCHATTERINO_SPELLCHECK=On
        -DCHATTERINO_NIGHTLY_BUILD=On
        -DSKIP_LUA_DEFINITIONS_GENERATION=On
        -DSKIP_JSON_GENERATION=On
        "-DCMAKE_PREFIX_PATH=${CMAKE_PREFIX_PATH}"
        -DCMAKE_BUILD_TYPE=${_build_mode}
        -DCHATTERINO_FORCE_LTO=On
        ${_is_fresh}
        ${_cmake_extra}
        ${CHATTERINO_CMAKE_EXTRA}
    WORKING_DIRECTORY "${_c2_build_dir}"
    RESULT_VARIABLE _process_result
    COMMAND_ECHO STDOUT
    COMMAND_ERROR_IS_FATAL ANY
  )
  # gersemi: on
  message(STATUS "${_spacer}")
  message(STATUS "Configure ${_build_mode} - done")

  message(STATUS "Build Chatterino (${_build_mode})")
  message(STATUS "${_spacer}")
  execute_process(
    COMMAND "${CMAKE_COMMAND}" --build . --target chatterino-embed --parallel
    WORKING_DIRECTORY "${_c2_build_dir}"
    COMMAND_ERROR_IS_FATAL ANY
    COMMAND_ECHO STDOUT
  )
  message(STATUS "${_spacer}")
  message(STATUS "Build Chatterino (${_build_mode}) - done")

  message(STATUS "Install Chatterino (${_build_mode})")
  execute_process(
    COMMAND "${CMAKE_COMMAND}" --install . --component chatterino-embed --prefix "${dependencies_dir}"
    WORKING_DIRECTORY "${_c2_build_dir}"
    COMMAND_ERROR_IS_FATAL ANY
    COMMAND_ECHO STDOUT
  )
  message(STATUS "Install Chatterino (${_build_mode}) - done")
endfunction()

function(_build_chatterino)
  _build_chatterino_impl(Debug)
  _build_chatterino_impl(Release)
endfunction()
