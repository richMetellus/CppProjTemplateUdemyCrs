include(Catch)

add_executable("UnitTestFoo" "test_foo.cc")
target_link_libraries("UnitTestFoo" PUBLIC "LibFoo")
target_link_libraries("UnitTestFoo" PRIVATE Catch2::Catch2WithMain)

add_executable("UnitTestBar" "test_bar.cc")
target_link_libraries("UnitTestBar" PUBLIC "LibBar")
target_link_libraries("UnitTestBar" PRIVATE Catch2::Catch2WithMain)

if(${CRS_ENABLE_WARNINGS})
    crs_target_set_warnings(
        TARGET
        "UnitTestFoo"
        ENABLE
        ${CRS_ENABLE_WARNINGS}
        AS_ERRORS
        ${CRS_ENABLE_WARNINGS_AS_ERRORS})

    crs_target_set_warnings(
        TARGET
        "UnitTestBar"
        ENABLE
        ${CRS_ENABLE_WARNINGS}
        AS_ERRORS
        ${CRS_ENABLE_WARNINGS_AS_ERRORS})
endif()

# Adding the line below indicate to CTest the executable is not a regular one,
# but an executable for test units. catch_discover_tests function is provided by
# Catch.cmake module
catch_discover_tests("UnitTestFoo")
catch_discover_tests("UnitTestBar")
