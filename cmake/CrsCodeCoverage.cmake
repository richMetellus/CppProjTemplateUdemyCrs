# Copyright (c) 2012 - 2017, Lars Bilke All rights reserved.
# Edited by Jan Schaffranek (2024).
#
# Redistribution and use in source and binary forms, with or without
# modification, are permitted provided that the following conditions are met:
#
# 1. Redistributions of source code must retain the above copyright notice, this
#   list of conditions and the following disclaimer.
#
# 1. Redistributions in binary form must reproduce the above copyright notice,
#   this list of conditions and the following disclaimer in the documentation
#   and/or other materials provided with the distribution.
#
# 1. Neither the name of the copyright holder nor the names of its contributors
#   may be used to endorse or promote products derived from this software
#   without specific prior written permission.
#
# THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
# AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
# IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
# DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE
# FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
# DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR
# SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER
# CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY,
# OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
# OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
#

include(CMakeParseArguments)

if(CMAKE_C_COMPILER_ID MATCHES "Clang" OR CMAKE_CXX_COMPILER_ID MATCHES "Clang")
    set(CRS_IS_CLANG TRUE)
else()
    set(CRS_IS_CLANG FALSE)
endif()
if(CMAKE_C_COMPILER_ID MATCHES "GNU" OR CMAKE_CXX_COMPILER_ID MATCHES "GNU")
    set(CRS_IS_GCC TRUE)
else()
    set(CRS_IS_GCC FALSE)
endif()

if(NOT ${CRS_IS_CLANG} AND NOT ${CRS_IS_GCC})
    message(FATAL_ERROR "Compiler is not gcc/clang! Aborting...")
endif()

find_program(CRS_GCOVR_PATH gcovr)

set(CRS_COVERAGE_COMPILER_FLAGS "-g3 -O0 --coverage") # compile in debug mode without optimization
set(CMAKE_CXX_FLAGS_COVERAGE ${CRS_COVERAGE_COMPILER_FLAGS} FORCE)
set(CMAKE_C_FLAGS_COVERAGE ${CRS_COVERAGE_COMPILER_FLAGS} FORCE)
set(CMAKE_EXE_LINKER_FLAGS_COVERAGE "-lgcov" FORCE)
set(CMAKE_SHARED_LINKER_FLAGS_COVERAGE "" FORCE)
mark_as_advanced(
    CMAKE_CXX_FLAGS_COVERAGE
    CMAKE_C_FLAGS_COVERAGE
    CMAKE_EXE_LINKER_FLAGS_COVERAGE
    CMAKE_SHARED_LINKER_FLAGS_COVERAGE)

if(NOT
   CMAKE_BUILD_TYPE
   STREQUAL
   "Debug")
    message(WARNING "Cov results with non-Debug build may be misleading")
endif()

if(${CRS_IS_GCC})
    link_libraries(gcov)
endif()

# Defines a target for running and collection code coverage information Builds
# dependencies, runs the given executable and outputs reports. NOTE! The
# executable should always have a ZERO as exit code otherwise the coverage
# generation will not complete.
function(crs_setup_target_for_coverage_gcovr_html)
    if(NOT CRS_GCOVR_PATH)
        message(FATAL_ERROR "gcovr not found! Aborting...")
    endif() # NOT CRS_GCOVR_PATH

    set(options NONE)
    set(oneValueArgs BASE_DIRECTORY NAME)
    set(multiValueArgs
        EXCLUDE
        EXECUTABLE
        EXECUTABLE_ARGS
        DEPENDENCIES)
    cmake_parse_arguments(
        CrsCoverage
        "${options}"
        "${oneValueArgs}"
        "${multiValueArgs}"
        ${ARGN})

    # Set base directory (as absolute path), or default to PROJECT_SOURCE_DIR
    if(DEFINED CrsCoverage_BASE_DIRECTORY)
        get_filename_component(CRS_BASEDIR ${CrsCoverage_BASE_DIRECTORY} ABSOLUTE)
    else()
        set(CRS_BASEDIR ${PROJECT_SOURCE_DIR})
    endif()

    # Collect excludes (CMake 3.4+: Also compute absolute paths)
    set(CRS_GCOVR_EXCLUDES "")
    foreach(CRS_EXCLUDE ${CrsCoverage_EXCLUDE} ${CRS_COVERAGE_EXCLUDES}
                    ${COVERAGE_GCOVR_EXCLUDES})
        if(CMAKE_VERSION VERSION_GREATER 3.4)
            get_filename_component(
                EXCLUDE
                ${CRS_EXCLUDE}
                ABSOLUTE
                BASE_DIR
                ${CRS_BASEDIR})
        endif()
        list(APPEND CRS_GCOVR_EXCLUDES "${CRS_EXCLUDE}")
    endforeach()
    list(REMOVE_DUPLICATES CRS_GCOVR_EXCLUDES)

    # Combine excludes to several -e arguments
    set(CRS_GCOVR_EXCLUDE_ARGS "")
    foreach(CRS_EXCLUDE ${CRS_GCOVR_EXCLUDES})
        list(APPEND CRS_GCOVR_EXCLUDE_ARGS "-e")
        list(APPEND CRS_GCOVR_EXCLUDE_ARGS "${CRS_EXCLUDE}")
    endforeach()

    # Set up commands which will be run to generate coverage data Run tests
    set(CRS_GCOVR_HTML_EXEC_TESTS_CMD ${CrsCoverage_EXECUTABLE}
                                  ${CrsCoverage_EXECUTABLE_ARGS})
    # Create folder
    set(CRS_GCOVR_HTML_FOLDER_CMD
        ${CMAKE_COMMAND}
        -E
        make_directory
        ${PROJECT_BINARY_DIR}/${CrsCoverage_NAME})
    # Running gcovr
    set(CRS_GCOVR_EXTRA_FLAGS
        --json-summary
        --json-summary-pretty
        --html-theme
        github.dark-green)
    set(CRS_GCOVR_HTML_CMD
        ${CRS_GCOVR_PATH}
        ${CRS_GCOVR_EXTRA_FLAGS}
        --html
        ${CrsCoverage_NAME}/index.html
        --html-details
        --json-summary
        ${CrsCoverage_NAME}/summary.json
        --json-summary-pretty
        --cobertura
        ${CrsCoverage_NAME}/coverage.cobertura.xml
        --cobertura-pretty
        --decisions
        -r
        ${CRS_BASEDIR}
        ${CRS_GCOVR_ADDITIONAL_ARGS}
        ${CRS_GCOVR_EXCLUDE_ARGS}
        --object-directory=${PROJECT_BINARY_DIR})

    add_custom_target(
        ${CrsCoverage_NAME}
        COMMAND ${CRS_GCOVR_HTML_EXEC_TESTS_CMD}
        COMMAND ${CRS_GCOVR_HTML_FOLDER_CMD}
        COMMAND ${CRS_GCOVR_HTML_CMD}
        BYPRODUCTS ${PROJECT_BINARY_DIR}/${CrsCoverage_NAME}/index.html # report
                                                                     # directory
        WORKING_DIRECTORY ${PROJECT_BINARY_DIR}
        DEPENDS ${CrsCoverage_DEPENDENCIES}
        VERBATIM # Protect arguments to commands
        COMMENT "Running gcovr to produce HTML code coverage report.")

    # Show info where to find the report
    add_custom_command(
        TARGET ${CrsCoverage_NAME}
        POST_BUILD
        COMMAND ;
        COMMENT
            "Open ./${CrsCoverage_NAME}/index.html in your browser to view the coverage report."
    )
endfunction() # crs_setup_target_for_coverage_gcovr_html

function(crs_append_coverage_compiler_flags)
    set(CMAKE_C_FLAGS
        "${CMAKE_C_FLAGS} ${CRS_COVERAGE_COMPILER_FLAGS}"
        PARENT_SCOPE)
    set(CMAKE_CXX_FLAGS
        "${CMAKE_CXX_FLAGS} ${CRS_COVERAGE_COMPILER_FLAGS}"
        PARENT_SCOPE)
    message(
        STATUS
            "Appending code coverage compiler flags: ${CRS_COVERAGE_COMPILER_FLAGS}"
    )
endfunction()
