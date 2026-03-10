cmake_minimum_required(VERSION 3.10)

project(Fluid-Sim LANGUAGES C CXX CUDA)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CUDA_STANDARD 17)
set(CMAKE_CUDA_STANDARD_REQUIRED ON)

set(CMAKE_CUDA_ARCHITECTURES 61)


add_executable(sim src/main.cpp src/fluid_sim.cu src/CudaRenderer.hpp src/grid_utils.cuh)

find_package(CUDAToolkit REQUIRED)
find_package(SDL3 REQUIRED CONFIG REQUIRED COMPONENTS SDL3-shared)

target_link_libraries(sim PRIVATE 
    CUDA::cudart
    SDL3::SDL3
)

set(CMAKE_CUDA_ARCHITECTURES 61)
