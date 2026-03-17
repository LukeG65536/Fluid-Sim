#include <iostream>
#include "grid_utils.cuh"

__global__ void init_grid_properties(
    int width, 
    int height, 
    unsigned char *d_img, 
    float *pressure, 
    bool *solid,
    float *temp, 
    float *u, 
    float *v, 
    float *dye);


__global__ void write_next_frame(
    int width, 
    int height, 
    unsigned char *d_img,
    float *dye,
    float *u,
    float *v,
    float *pressure,
    bool *solid);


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

CudaRenderer::CudaRenderer(int w, int h) : width(w), height(h) {
    num_pixels = width * height;

    cudaMalloc(&d_img, num_pixels * 3 * sizeof(unsigned char));

    cudaMalloc(&pressure, num_pixels * sizeof(float));

    cudaMalloc(&solid, num_pixels * sizeof(bool));

    cudaMalloc(&temp, num_pixels * sizeof(float));
    cudaMalloc(&temp_prev, num_pixels * sizeof(float));

    cudaMalloc(&u, (width + 1)*(height)*sizeof(float));
    cudaMalloc(&u_prev, (width + 1)*(height)*sizeof(float));
    
    cudaMalloc(&v, (width)*(height + 1)*sizeof(float));
    cudaMalloc(&v_prev, (width)*(height + 1)*sizeof(float));
    
    cudaMalloc(&dye, num_pixels * 3 * sizeof(float));
    cudaMalloc(&dye_prev, num_pixels * 3 * sizeof(float));

    cudaMemcpy(dye_prev, dye, num_pixels * 3 * sizeof(float), cudaMemcpyDeviceToDevice);
    cudaMemcpy(temp_prev, temp, num_pixels * sizeof(float), cudaMemcpyDeviceToDevice);

    cudaMemset(v_prev, 0, (width) * (height + 1) * sizeof(float));
    cudaMemset(u_prev, 0, (width + 1) * (height) * sizeof(float));

    threads_per_block = 256;
    num_blocks = (num_pixels + threads_per_block - 1) / threads_per_block;

    init_grid_properties<<<num_blocks, threads_per_block>>>(width, height, d_img, pressure, solid, temp, u, v, dye);

    cudaDeviceSynchronize();
}

CudaRenderer::~CudaRenderer() {
    cudaFree(d_img);
}

__global__ void write_next_frame(
    int width, 
    int height, 
    unsigned char *d_img, 
    float *dye,
    float *u,
    float *v,
    float *pressure,
    bool *solid)
{
    int idx = blockIdx.x * blockDim.x + threadIdx.x;
    int num_pixels = width * height;
    if(idx >= width * height) return;

    int x = idx%width;
    int y = idx/width;



    if (solid[idx]) return;


    d_img[idx * 3 + 0] = dye[idx + num_pixels * 2] * 255;
    d_img[idx * 3 + 1] = dye[idx + num_pixels * 2] * 255;
    d_img[idx * 3 + 2] = dye[idx + num_pixels * 2] * 255;

    
    // d_img[idx * 3 + 1] = fminf(pressure[idx] * 1, 255);
    // d_img[idx * 3 + 0] = fminf(pressure[idx] * -1, 255);

    if (x == 0 || x >= width || y == 0 || y >= height) return;

    float v_l = u[idx_at(x, y, width + 1)];
    float v_r = u[idx_at(x + 1, y, width + 1)];
    float v_t = v[idx_at(x, y, width)];
    float v_b = v[idx_at(x, y + 1, width)];
    // d_img[idx * 3 + 1] = fminf((v_r - v_l + v_b - v_t)*10, 255.0f);
}

__global__ void init_grid_properties(
    int width, //width and height of cell grid
    int height, 
    unsigned char *d_img, 
    float *pressure, 
    bool *solid,
    float *temp, 
    float *u, 
    float *v, 
    float *dye)
{
    int idx = blockIdx.x * blockDim.x + threadIdx.x;
    int num_pixels = width * height;
    if(idx >= num_pixels) return;

    int x = idx%width; //cel x and y
    int y = idx/width;

    float x_norm = (2*(float)x/(float)width) - 1.0f;
    float y_norm = (2*(float)y/(float)height) - 1.0f;

    pressure[idx_at(x, y, width)] = 0;


    // solid[idx_at(x, y, width)] = (x == 0 || x == width - 1 || y == 0 || y==height - 1);
    // solid[idx_at(x, y, width)] = false;
    
    // solid[idx_at(x, y, width)] = (y == 0 || y == height - 1);

    x_norm += .5;

    // if ((x_norm * x_norm + y_norm * y_norm) < .07) solid[idx] = true;

    if(is_in_rect(x, y, width/4, height/2 + 50, 150, 30)) solid[idx] = true;
    if(is_in_rect(x, y, width/4, height/2 - 50, 150, 30)) solid[idx] = true;
    // if(is_in_rect(x, y, 3*width/4, height/2, 30, 100)) solid[idx] = true;
    if(is_in_circle(x, y, width/2, height/2, 40.f)) solid[idx] = true;


    temp[idx_at(x, y, width)] = 0;

    float WIND = 20.0f;
    u[idx_at(x + 0, y, width+1)] = WIND;
    u[idx_at(x + 1, y, width+1)] = WIND;
    v[idx_at(x, y + 0, width)] = 0;
    v[idx_at(x, y + 1, width)] = 0;

    // Horizontal streaklines for visualization
    float stripe = (float)(y % (height/2)) / (height/2);
    dye[idx + num_pixels*0] = 0;
    dye[idx + num_pixels*1] = 0;
    dye[idx + num_pixels*2] = 1.0f - stripe;
    // dye[idx + num_pixels*0] = 0;
    // dye[idx + num_pixels*1] = 0;
    // dye[idx + num_pixels*2] = 0;
}

__global__ void enforce_wind_tunnel_bc(
    int width, int height,
    float *u, float *v, float *dye, bool *solid,
    float wind_speed)
{
    int idx = blockIdx.x * blockDim.x + threadIdx.x;
    if (idx >= width * height) return;
    int num_pixels = width * height;

    int x = idx % width;
    int y = idx / width;

    // Inlet: left column — fix velocity and reinject dye
    if (x == 1) {
        u[idx_at(0, y, width+1)] = wind_speed;
        u[idx_at(1, y, width+1)] = wind_speed;
        float stripe = (float)(y % (height/2)) / (height/2);
        dye[idx + num_pixels*0] = 1.0f - stripe;
        dye[idx + num_pixels*1] = 1.0f - stripe;
        dye[idx + num_pixels*2] = 1.0f - stripe;
    }

    // Outlet: right column — zero-gradient (copy neighbor inward)
    if (x == width - 1) {
        int left = idx_at(width-2, y, width);
        u[idx_at(width,   y, width+1)] = u[idx_at(width-1, y, width+1)];
        dye[idx + num_pixels*0] = dye[left + num_pixels*0];
        dye[idx + num_pixels*1] = dye[left + num_pixels*1];
        dye[idx + num_pixels*2] = dye[left + num_pixels*2];
    }
}

__global__ void avect_property(
    int width, 
    int height, 
    float *property_cur, 
    float *property_prev, 
    float *u, 
    float *v, 
    float dt)
{
    int idx = blockIdx.x * blockDim.x + threadIdx.x;
    int num_pixels = width * height;
    if(idx >= num_pixels) return;

    // property_prev[idx] = property_cur[idx];

    int x_pos = idx%width;
    int y_pos = idx/width;

    float x = x_pos;
    float y = y_pos;
    //at cell 0,0 you want to sample the horizontal grid at (0.5,0) and same logic for vertical grid
    float point_horizontal_vel = sample_grid(u, width + 1, height, x + 0.5f, y);
    float point_vertical_vel = sample_grid(v, width, height + 1, x, y + 0.5f);

    float x_sample = x - dt * (point_horizontal_vel);
    float y_sample = y - dt * (point_vertical_vel);

    x_sample = fmaxf(0.0f, fminf(x_sample, (float)width - 1.0f));
    y_sample = fmaxf(0.0f, fminf(y_sample, (float)height - 1.0f));

    property_cur[idx_at(x_pos, y_pos, width)] = sample_grid(property_prev, width, height, x_sample, y_sample);
}

__global__ void avect_v(
    int width, 
    int height, 
    float *v_cur, 
    float *v_prev, 
    float *u,
    float dt)
{
    int idx = blockIdx.x * blockDim.x + threadIdx.x;
    int num_pixels = width * height;
    if(idx >= num_pixels) return;

    int x_pos = idx%width;
    int y_pos = idx/width;

    float x = x_pos;
    float y = y_pos;

    float v_local = v_prev[idx];
    //the point at 0,0 in v grid space is at (0.5,-0.5) in u grid space
    float u_local = sample_grid(u, width + 1, height - 1, x + 0.5f, y - 0.5f);

    float x_sample = x - dt * (u_local);
    float y_sample = y - dt * (v_local);

    v_cur[idx] = sample_grid(v_prev, width, height, x_sample, y_sample);
}

__global__ void avect_u(
    int width, 
    int height, 
    float *u_cur, 
    float *u_prev, 
    float *v,
    float dt)
{
    int idx = blockIdx.x * blockDim.x + threadIdx.x;
    int num_pixels = width * height;
    if(idx >= num_pixels) return;
    
    int x_pos = idx%width;
    int y_pos = idx/width;
    
    float x = x_pos;
    float y = y_pos;
    //the point at (0,0) in u space is at (-0.5,0.5) in v grid space
    float v_local = sample_grid(v, width - 1, height + 1, x - 0.5f, y + 0.5f);
    float u_local = u_prev[idx];
    
    float x_sample = x - dt * (u_local);
    float y_sample = y - dt * (v_local);
    
    u_cur[idx] = sample_grid(u_prev, width, height, x_sample, y_sample);
}


void CudaRenderer::avect(float dt){
    
    int num_u = (width + 1) * height;
    int num_v = (height + 1) * width;
    
    int num_u_blocks = (num_u + threads_per_block - 1) / threads_per_block;
    int num_v_blocks = (num_v + threads_per_block - 1) / threads_per_block;
    
    
    std::swap(u,u_prev);
    std::swap(v,v_prev);
    std::swap(dye, dye_prev);
    std::swap(temp, temp_prev);
    
    avect_u<<<num_u_blocks, threads_per_block>>>(width + 1, height, u, u_prev, v_prev, dt);
    avect_v<<<num_v_blocks, threads_per_block>>>(width, height + 1, v, v_prev, u_prev, dt);
    
    avect_property<<<num_blocks, threads_per_block>>>(width, height, temp, temp_prev, v_prev, u_prev, dt);
    
    //storing dyes as (all reds)(all greens)(all blues) to use one method for avection of dye and temp
    float *red_dye = &dye[num_pixels * 0];
    float *red_dye_prev = &dye_prev[num_pixels * 0];
    
    float *green_dye = &dye[num_pixels * 1];
    float *green_dye_prev = &dye_prev[num_pixels * 1];
    
    float *blue_dye = &dye[num_pixels * 2];
    float *blue_dye_prev = &dye_prev[num_pixels * 2];
    
    avect_property<<<num_blocks, threads_per_block>>>(width, height, red_dye, red_dye_prev, u_prev, v_prev, dt);
    avect_property<<<num_blocks, threads_per_block>>>(width, height, green_dye, green_dye_prev, u_prev, v_prev, dt);
    avect_property<<<num_blocks, threads_per_block>>>(width, height, blue_dye, blue_dye_prev, u_prev, v_prev, dt);

    cudaDeviceSynchronize();
}


__global__ void solve_pressure(
    int width, int height,
    float *u,
    float *v,
    float *pressure,
    bool *solid,
    bool red,
    float dt)
{
    int idx = blockIdx.x * blockDim.x + threadIdx.x;
    int n = width * height;
    if (idx >= n) return;

    int x = idx % width;
    int y = idx / width;


    if (((x + y) & 1) != (red ? 1 : 0)) return;

    float u_l = u[y * (width + 1) + x];
    float u_r = u[y * (width + 1) + (x + 1)];
    float v_t = v[y * width + x];
    float v_b = v[(y + 1) * width + x];

    float p_l = 0.0f, p_r = 0.0f, p_t = 0.0f, p_b = 0.0f;
    int num_fluid = 0;
    if(x == 0){
        p_l = 0;
        num_fluid++;
    } else if (x > 0 && !solid[y * width + (x - 1)]) { 
        p_l = pressure[y * width + (x - 1)]; 
        num_fluid++; 
    } else u_l = 0.0f;

    if(x == width -1){
        p_r = 0;
        num_fluid++;
    } else if (x < width - 1 && !solid[y * width + (x + 1)]) { 
        p_r = pressure[y * width + (x + 1)];
        num_fluid++; 
    } else u_r = 0.0f;

    if (y > 0 && !solid[(y - 1) * width + x]) { 
        p_t = pressure[(y - 1) * width + x]; 
        num_fluid++; 
    } else v_t = 0.0f;

    if (y < height - 1 && !solid[(y + 1) * width + x]) { 
        p_b = pressure[(y + 1) * width + x]; 
        num_fluid++; 
    } else v_b = 0.0f;

    if (num_fluid == 0) { pressure[y * width + x] = 0.0f; return; }

    float avgP = (p_l + p_r + p_t + p_b) / (float)num_fluid;
    float div = (u_r - u_l) + (v_b - v_t);

    pressure[y * width + x] = avgP - div / ((float)num_fluid * dt);
}

__global__ void subtract_gradient_u(int width, int height, float *u, float *pressure, float dt){
    int idx = blockIdx.x * blockDim.x + threadIdx.x;
    int num = width * height;
    if (idx >= num) return;

    int x = idx % width;
    int y = idx / width;

    if (x >= width - 1) return;

    float p_l = pressure[idx_at(x, y, width)];
    float p_r = pressure[idx_at(x + 1, y, width)];

    float grad = (p_r - p_l);
    // grad = 0;

    u[idx_at(x + 1, y, width + 1)] -= grad * dt;
}


__global__ void subtract_gradient_v(int width, int height, float *v, float *pressure, float dt){
    int idx = blockIdx.x * blockDim.x + threadIdx.x;
    int num = width * height;
    if (idx >= num) return;

    int x = idx % (width + 1);
    int y = idx / (width + 1);

    if (y >= height - 1) return;

    float p_t = pressure[idx_at(x, y, width)];
    float p_b = pressure[idx_at(x, y + 1, width)];

    float grad = (p_b - p_t);
    // grad = 0;

    v[idx_at(x, y + 1, width)] -= grad * dt;
}


void CudaRenderer::project(float dt, int pressure_solve_itr){
    
    for(int i = 0; i < pressure_solve_itr; i++){
        solve_pressure<<<num_blocks,threads_per_block>>>(width, height, u, v, pressure, solid, false, dt);
        cudaDeviceSynchronize();
        solve_pressure<<<num_blocks,threads_per_block>>>(width, height, u, v, pressure, solid, true, dt);
        cudaDeviceSynchronize();
    }

    subtract_gradient_u<<<num_blocks, threads_per_block>>>(width, height, u, pressure, dt);
    subtract_gradient_v<<<num_blocks, threads_per_block>>>(width, height, v, pressure, dt);
    cudaDeviceSynchronize();
}


void CudaRenderer::update_next_frame(unsigned char* h_img, float dt, int physics_itr)
{

    // std::cout << dt <<std::endl;

    for(int i = 0; i < physics_itr; i++){
        enforce_wind_tunnel_bc<<<num_blocks, threads_per_block>>>(width, height, u, v, dye, solid, 20.0f);
        cudaDeviceSynchronize();
        avect(dt);
        cudaDeviceSynchronize();
        project(dt, 10);
    }
    
    write_next_frame<<<num_blocks, threads_per_block>>>(width, height, d_img, dye, u, v, pressure, solid);

    cudaMemcpy(h_img, d_img, num_pixels * 3, cudaMemcpyDeviceToHost);
}
