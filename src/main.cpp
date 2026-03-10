#include <iostream>
#include <SDL3/SDL.h>
#include <SDL3/SDL_main.h>
#include "CudaRenderer.hpp"

#define WINDOW_WIDTH 800
#define WINDOW_HEIGHT 400
// #define WINDOW_WIDTH 1920
// #define WINDOW_HEIGHT 1080
const int TARGET_FPS = 30;
const int PHYSICS_UPDATES_PER_FRAME = 6;
const float GAME_SPEED_MULTI = 10.0f;
const int FRAME_DELAY = 1000 / TARGET_FPS;
float dt = GAME_SPEED_MULTI/((float)(TARGET_FPS*PHYSICS_UPDATES_PER_FRAME));

bool init_window();
void destroy_window();
void process_input();
void render_frame();
void init_vars();
// void render_img(unsigned char *img);

int num_pixels = WINDOW_HEIGHT * WINDOW_WIDTH;


int is_running = false;
int num = 0;
SDL_Window *window = NULL;
SDL_Renderer *renderer = NULL; 
SDL_Texture *texture = NULL;
SDL_Surface *surface = NULL;
unsigned char *raw_img;


CudaRenderer *cuda_renderer;


int main(int argc, char *argv[]) {
    // std::cout << "cpp main\n";
    // test_render();

    is_running = init_window();

    init_vars();

    Uint32 frameStart;
    int frameTime;

    while(is_running){
        char num;
        // std::cin >> num;
        frameStart = SDL_GetTicks();
        
        process_input();
        render_frame();
        
        frameTime = SDL_GetTicks() - frameStart;
        if (FRAME_DELAY > frameTime) {
            SDL_Delay(FRAME_DELAY - frameTime);
        } else{
            std::cout << "not max fps\n";
        }
    }

    SDL_RenderClear(renderer);

    return 0;
}

void init_vars(){
    texture = SDL_CreateTexture(
        renderer,
        SDL_PIXELFORMAT_RGB24,
        SDL_TEXTUREACCESS_STREAMING,
        WINDOW_WIDTH, WINDOW_HEIGHT
    );

    raw_img = (unsigned char*) malloc(sizeof(unsigned char) * num_pixels * 3);

    for (int i = 0; i < num_pixels; i++){
        raw_img[3*i] = 255;
        raw_img[3*i+1] = 255;
        raw_img[3*i+2] = 255;
    }

    cuda_renderer = new CudaRenderer (WINDOW_WIDTH, WINDOW_HEIGHT);
}

void render_frame(){
    SDL_RenderClear(renderer);

    SDL_LockTextureToSurface(texture, NULL, &surface);

    cuda_renderer->update_next_frame(raw_img, dt, PHYSICS_UPDATES_PER_FRAME);

    unsigned char* pixel_data = (unsigned char*)surface->pixels;
    unsigned char* src = raw_img;

    for (int i = 0; i < surface->h; ++i) {
        // Copy one row's worth of bytes (width * 3 channels)
        memcpy(pixel_data, src, surface->w * 3);
        
        // Advance pointers
        src += surface->w * 3;
        pixel_data += surface->pitch; // Pitch can be larger than width*3
    }

    SDL_UnlockTexture(texture);

    SDL_RenderTexture(renderer, texture, NULL, NULL);

    SDL_RenderPresent(renderer);
}

void process_input() {
    SDL_Event event;

    // Creating a loop to process user inputs
    while (SDL_PollEvent(&event)) {
       switch (event.type) {
          case SDL_EVENT_QUIT: // Logout action by the user (x button at the top right of the window)
               is_running = false; // Terminates the execution of the program main loop.
               break;

          case SDL_EVENT_KEY_DOWN: // Indicate that a key was pressed.
               if(event.key.key == SDLK_ESCAPE) { // Indicates that the pressed key is the Esc key.
                 is_running = false; // Terminates the execution of the program main loop.
               }
               break;
       }
    }
}

// Create window and renderer
bool init_window() {
    // Initialize the SDL library.
    if(SDL_Init(SDL_INIT_VIDEO) == false) {
       SDL_Log("SDL init error: %s\n", SDL_GetError());
       return false;
    }

    // Create a window with the specified dimensions and flags.
    window = SDL_CreateWindow("SDL3 window", WINDOW_WIDTH, WINDOW_HEIGHT, SDL_WINDOW_OPENGL);

    // Check window
    if(window == NULL) {
       SDL_Log("Window creation error: %s\n", SDL_GetError());
       return false;
    }

    // Create a 2D rendering context for the window.
    renderer = SDL_CreateRenderer(window, NULL);

    // Check renderer
    if(renderer == NULL) {
       SDL_Log("Renderer creation error: %s\n", SDL_GetError());
       return false;
    }

    return true;
}

void destroy_window() {
    SDL_DestroyRenderer(renderer);
    SDL_DestroyWindow(window);
    SDL_Quit();
}