# Fluid-Sim
 
A real-time 2D fluid simulation that runs entirely on the GPU with CUDA and displays through SDL3. Air flows left to right through a "wind tunnel" past a few solid obstacles, with dye streaks showing how the flow bends around them.
 
## How it works
- **Advection:** properties such as velocity and dye color are solved for implicitly with bilinear sampling.
- **Pressure projection:** red-black Gauss-Seidel iterations are used to enforce incompressibility, then the pressure gradient used to correct velocity field after advection.
- **Rendering:** each frame the dye field is converted to pixels on the GPU, copied back to the host, and uploaded to an SDL streaming texture.
