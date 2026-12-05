add_executable(simt-step-runner
    main.cpp
)

llvm_update_compile_flags(simt-step-runner)

target_link_libraries(simt-step-runner
    PRIVATE
        simt-step
        MLIRIR
        MLIRParser
        MLIRSupport
        MLIRArithDialect
        MLIRFuncDialect
)

mlir_check_link_libraries(simt-step-runner)

install(TARGETS simt-step-runner RUNTIME DESTINATION bin)

find_package(Python3 COMPONENTS Interpreter QUIET)
if (Python3_Interpreter_FOUND)
    add_test(NAME runner_programs
        COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}/test/run_tests.py)
    set_tests_properties(runner_programs PROPERTIES
        ENVIRONMENT "SIMT_STEP_RUNNER=$<TARGET_FILE:simt-step-runner>")
endif()
