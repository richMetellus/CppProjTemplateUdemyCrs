set(CRS_LIBRARY_SOURCES "${CMAKE_CURRENT_SOURCE_DIR}/bar.cc")
set(CRS_LIBRARY_HEADERS "${CMAKE_CURRENT_SOURCE_DIR}/bar.h")
set(CRS_LIBRARY_INCLUDES "./" "${CMAKE_BINARY_DIR}/configured_files/include")

add_library("LibBar" STATIC ${CRS_LIBRARY_SOURCES} ${CRS_LIBRARY_HEADERS})
target_include_directories("LibBar" PUBLIC ${CRS_LIBRARY_INCLUDES})
target_link_libraries(
    "LibBar"
    PRIVATE nlohmann_json::nlohmann_json
            fmt::fmt
            spdlog::spdlog
            cxxopts::cxxopts)

if(${CRS_ENABLE_WARNINGS})
    crs_target_set_warnings(
        TARGET
        "LibBar"
        ENABLE
        ${CRS_ENABLE_WARNINGS}
        AS_ERRORS
        ${CRS_ENABLE_WARNINGS_AS_ERRORS})
endif()

if(${CRS_ENABLE_LTO})
    crs_target_enable_lto(
        TARGET
        "LibBar"
        ENABLE
        ON)
endif()

if(${CRS_ENABLE_CLANG_TIDY})
    crs_add_clang_tidy_to_target("LibBar")
endif()
