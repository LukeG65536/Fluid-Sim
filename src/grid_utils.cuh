__device__ __forceinline__ int idx_at(int x, int y, int width)
{
    return y * width + x;
}


__device__ __forceinline__ float sample_grid(float *grid, int width, int height, float x, float y){
    x = fmaxf(0.0f, fminf(x, width  - 1.001f));
    y = fmaxf(0.0f, fminf(y, height - 1.001f));

    int x0 = (int)floorf(x);
    int y0 = (int)floorf(y);
    int x1 = min(x0 + 1, width - 1);
    int y1 = min(y0 + 1, height - 1);

    float x0_weight = (float)x1 - x;
    float y0_weight = (float)y1 - y;
    float x1_weight = 1.0f - x0_weight;
    float y1_weight = 1.0f - y0_weight;

    float s00 = grid[y0 * width + x0];
    float s10 = grid[y0 * width + x1];
    float s01 = grid[y1 * width + x0];
    float s11 = grid[y1 * width + x1];

    float top    = s00 * x0_weight + s10 * x1_weight;
    float bottom = s01 * x0_weight + s11 * x1_weight;

    return top * y0_weight + bottom * y1_weight;
}



// __device__ __forceinline__ float sample_grid_offset(float *grid, int width, int height, float x, float y){
//     x = fmaxf(0.0f, fminf(x, width  - 1.001f));
//     y = fmaxf(0.0f, fminf(y, height - 1.001f));

//     int x0 = (int)floorf(x);
//     int y0 = (int)floorf(y);
//     int x1 = min(x0 + 1, width - 1);
//     int y1 = min(y0 + 1, height - 1);

//     float x0_weight = (float)x1 - x;
//     float y0_weight = (float)y1 - y;
//     float x1_weight = 1.0f - x0_weight;
//     float y1_weight = 1.0f - y0_weight;

//     float s00 = grid[y0 * width + x0];
//     float s10 = grid[y0 * width + x1];
//     float s01 = grid[y1 * width + x0];
//     float s11 = grid[y1 * width + x1];

//     float top    = s00 * x0_weight + s10 * x1_weight;
//     float bottom = s01 * x0_weight + s11 * x1_weight;

//     return top * y0_weight + bottom * y1_weight;
// }
