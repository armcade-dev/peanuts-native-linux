# Cross build from x86_64 with clang and an arm64 multiarch sysroot (Debian / Ubuntu: /usr/lib/aarch64-linux-gnu)
set(CMAKE_SYSTEM_NAME Linux)
set(CMAKE_SYSTEM_PROCESSOR aarch64)
set(CMAKE_C_COMPILER clang)
set(CMAKE_ASM_COMPILER clang)
set(CMAKE_C_COMPILER_TARGET aarch64-linux-gnu)
set(CMAKE_ASM_COMPILER_TARGET aarch64-linux-gnu)
set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_CXX_COMPILER clang++)   # PEANUTS(linux): the companion runtime (engine/peanuts/rt) is C++
set(CMAKE_CXX_COMPILER_TARGET aarch64-linux-gnu)   # PEANUTS(linux)
# The CPU the host and the importer are compiled for: ARMv8.2-A, which every handheld able to run these games has (Snapdragon 865 and later), so atomics are
# single instructions and not calls that choose one. Here and not in CMAKE_C_FLAGS_INIT, which a build folder made before does not read again
add_compile_options(-march=armv8.2-a+rcpc+dotprod+fp16)
