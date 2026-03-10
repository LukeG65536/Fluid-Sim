#pragma once
#include <cuda_runtime.h>

class CudaRenderer {
    public:
        CudaRenderer(int width, int height);
        ~CudaRenderer();
        
        void update_next_frame(unsigned char* h_img, float dt, int physics_itr);
        
    private:
        void avect(float dt);
        void project(float dt, int pressure_solve_itr);
        unsigned char* d_img = nullptr;
        float *pressure = nullptr;
        bool *solid = nullptr;
        float *temp = nullptr;
        float *temp_prev = nullptr;
        float *u = nullptr;
        float *u_prev = nullptr;
        float *v = nullptr;
        float *v_prev = nullptr;
        float *dye = nullptr;
        float *dye_prev = nullptr;

        int width;
        int height;
        int num_pixels;
        int threads_per_block;
        int num_blocks;
};