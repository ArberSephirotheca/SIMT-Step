add_executable(simt-step-fuzz
    main.cpp
    SimtParticipantPatterns.cpp
    SimtProgramGenerator.cpp
)

llvm_update_compile_flags(simt-step-fuzz)

target_link_libraries(simt-step-fuzz
    PRIVATE
        simt-step
        simt-step-raise-lib
        MLIRIR
        MLIRParser
        MLIRSupport
        MLIRArithDialect
        MLIRFuncDialect
)

mlir_check_link_libraries(simt-step-fuzz)

install(TARGETS simt-step-fuzz RUNTIME DESTINATION bin)

find_package(Python3 COMPONENTS Interpreter QUIET)
if (Python3_Interpreter_FOUND)
    add_test(NAME fuzz_exit_patterns
        COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/test_exit_patterns.py)
    set_tests_properties(fuzz_exit_patterns PROPERTIES
        ENVIRONMENT "SIMT_FUZZ_BUILD_DIR=${CMAKE_BINARY_DIR}")
endif()
