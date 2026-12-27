#define COBJMACROS
#include <stddef.h>
#include <stdio.h>

#include <d3d11.h>
#include <d3dcompiler.h>

#include "fixture.h"

#define WIDTH 640
#define HEIGHT 480

static const char shader_source[] =
    "struct VertexInput { float2 position : POSITION; float3 colour : COLOR; };\n"
    "struct PixelInput { float4 position : SV_POSITION; float3 colour : COLOR; };\n"
    "PixelInput vertex_main(VertexInput input) {\n"
    "    PixelInput output;\n"
    "    output.position = float4(input.position, 0.0, 1.0);\n"
    "    output.colour = input.colour;\n"
    "    return output;\n"
    "}\n"
    "float4 pixel_main(PixelInput input) : SV_TARGET {\n"
    "    return float4(input.colour, 1.0);\n"
    "}\n";

struct vertex {
    float position[2];
    float colour[3];
};

static const struct vertex triangle[] = {
    {{0.0f, 0.5f}, {1.0f, 0.0f, 0.0f}},
    {{0.5f, -0.5f}, {0.0f, 1.0f, 0.0f}},
    {{-0.5f, -0.5f}, {0.0f, 0.0f, 1.0f}},
};

struct renderer {
    ID3D11Device *device;
    ID3D11DeviceContext *context;
    IDXGISwapChain *swap_chain;
    ID3D11RenderTargetView *render_target;
    ID3D11VertexShader *vertex_shader;
    ID3D11PixelShader *pixel_shader;
    ID3D11InputLayout *input_layout;
    ID3D11Buffer *vertex_buffer;
};

static void release(void *object) {
    if (object != NULL) {
        IUnknown_Release((IUnknown *)object);
    }
}

static HRESULT compile_shader(const char *entry_point, const char *target,
                              ID3DBlob **bytecode) {
    ID3DBlob *errors = NULL;
    const HRESULT result =
        D3DCompile(shader_source, sizeof shader_source - 1, "triangle.hlsl",
                   NULL, NULL, entry_point, target, 0, 0, bytecode, &errors);
    if (FAILED(result) && errors != NULL) {
        fprintf(stderr, "Shader %s failed to compile: %s\n", entry_point,
                (const char *)ID3D10Blob_GetBufferPointer(errors));
    }
    release(errors);
    return result;
}

static enum fixture_exit_code create_device(struct renderer *renderer,
                                            HWND window) {
    DXGI_SWAP_CHAIN_DESC swap_chain_description = {0};
    swap_chain_description.BufferDesc.Width = WIDTH;
    swap_chain_description.BufferDesc.Height = HEIGHT;
    swap_chain_description.BufferDesc.Format = DXGI_FORMAT_R8G8B8A8_UNORM;
    swap_chain_description.SampleDesc.Count = 1;
    swap_chain_description.BufferUsage = DXGI_USAGE_RENDER_TARGET_OUTPUT;
    swap_chain_description.BufferCount = 1;
    swap_chain_description.OutputWindow = window;
    swap_chain_description.Windowed = TRUE;
    swap_chain_description.SwapEffect = DXGI_SWAP_EFFECT_DISCARD;

    const D3D_FEATURE_LEVEL feature_level = D3D_FEATURE_LEVEL_11_0;
    if (FAILED(D3D11CreateDeviceAndSwapChain(
            NULL, D3D_DRIVER_TYPE_HARDWARE, NULL, 0, &feature_level, 1,
            D3D11_SDK_VERSION, &swap_chain_description, &renderer->swap_chain,
            &renderer->device, NULL, &renderer->context))) {
        return FIXTURE_EXIT_DEVICE_FAILED;
    }

    ID3D11Texture2D *back_buffer = NULL;
    if (FAILED(IDXGISwapChain_GetBuffer(renderer->swap_chain, 0,
                                        &IID_ID3D11Texture2D,
                                        (void **)&back_buffer))) {
        return FIXTURE_EXIT_RESOURCE_FAILED;
    }
    const HRESULT result = ID3D11Device_CreateRenderTargetView(
        renderer->device, (ID3D11Resource *)back_buffer, NULL,
        &renderer->render_target);
    release(back_buffer);
    return FAILED(result) ? FIXTURE_EXIT_RESOURCE_FAILED : FIXTURE_EXIT_OK;
}

static enum fixture_exit_code create_shaders(struct renderer *renderer) {
    ID3DBlob *vertex_bytecode = NULL;
    ID3DBlob *pixel_bytecode = NULL;
    HRESULT result = compile_shader("vertex_main", "vs_4_0", &vertex_bytecode);
    if (SUCCEEDED(result)) {
        result = compile_shader("pixel_main", "ps_4_0", &pixel_bytecode);
    }
    if (SUCCEEDED(result)) {
        result = ID3D11Device_CreateVertexShader(
            renderer->device, ID3D10Blob_GetBufferPointer(vertex_bytecode),
            ID3D10Blob_GetBufferSize(vertex_bytecode), NULL,
            &renderer->vertex_shader);
    }
    if (SUCCEEDED(result)) {
        result = ID3D11Device_CreatePixelShader(
            renderer->device, ID3D10Blob_GetBufferPointer(pixel_bytecode),
            ID3D10Blob_GetBufferSize(pixel_bytecode), NULL,
            &renderer->pixel_shader);
    }
    if (SUCCEEDED(result)) {
        const D3D11_INPUT_ELEMENT_DESC elements[] = {
            {"POSITION", 0, DXGI_FORMAT_R32G32_FLOAT, 0,
             offsetof(struct vertex, position), D3D11_INPUT_PER_VERTEX_DATA,
             0},
            {"COLOR", 0, DXGI_FORMAT_R32G32B32_FLOAT, 0,
             offsetof(struct vertex, colour), D3D11_INPUT_PER_VERTEX_DATA, 0},
        };
        result = ID3D11Device_CreateInputLayout(
            renderer->device, elements, sizeof elements / sizeof elements[0],
            ID3D10Blob_GetBufferPointer(vertex_bytecode),
            ID3D10Blob_GetBufferSize(vertex_bytecode), &renderer->input_layout);
    }
    release(pixel_bytecode);
    release(vertex_bytecode);
    return FAILED(result) ? FIXTURE_EXIT_SHADER_FAILED : FIXTURE_EXIT_OK;
}

static enum fixture_exit_code create_vertex_buffer(struct renderer *renderer) {
    const D3D11_BUFFER_DESC description = {
        .ByteWidth = sizeof triangle,
        .Usage = D3D11_USAGE_IMMUTABLE,
        .BindFlags = D3D11_BIND_VERTEX_BUFFER,
    };
    const D3D11_SUBRESOURCE_DATA data = {.pSysMem = triangle};
    if (FAILED(ID3D11Device_CreateBuffer(renderer->device, &description,
                                         &data, &renderer->vertex_buffer))) {
        return FIXTURE_EXIT_RESOURCE_FAILED;
    }
    return FIXTURE_EXIT_OK;
}

static enum fixture_exit_code create_renderer(struct renderer *renderer,
                                              HWND window) {
    enum fixture_exit_code result = create_device(renderer, window);
    if (result == FIXTURE_EXIT_OK) {
        result = create_shaders(renderer);
    }
    if (result == FIXTURE_EXIT_OK) {
        result = create_vertex_buffer(renderer);
    }
    return result;
}

static HRESULT draw_frame(const struct renderer *renderer) {
    static const float background[4] = {0.1f, 0.1f, 0.1f, 1.0f};
    const UINT stride = sizeof(struct vertex);
    const UINT offset = 0;
    const D3D11_VIEWPORT viewport = {
        .Width = WIDTH,
        .Height = HEIGHT,
        .MaxDepth = 1.0f,
    };
    ID3D11DeviceContext *context = renderer->context;

    ID3D11DeviceContext_OMSetRenderTargets(context, 1,
                                           &renderer->render_target, NULL);
    ID3D11DeviceContext_RSSetViewports(context, 1, &viewport);
    ID3D11DeviceContext_ClearRenderTargetView(context, renderer->render_target,
                                              background);
    ID3D11DeviceContext_IASetInputLayout(context, renderer->input_layout);
    ID3D11DeviceContext_IASetPrimitiveTopology(
        context, D3D11_PRIMITIVE_TOPOLOGY_TRIANGLELIST);
    ID3D11DeviceContext_IASetVertexBuffers(context, 0, 1,
                                           &renderer->vertex_buffer, &stride,
                                           &offset);
    ID3D11DeviceContext_VSSetShader(context, renderer->vertex_shader, NULL, 0);
    ID3D11DeviceContext_PSSetShader(context, renderer->pixel_shader, NULL, 0);
    ID3D11DeviceContext_Draw(context, 3, 0);
    return IDXGISwapChain_Present(renderer->swap_chain, 1, 0);
}

static void release_renderer(struct renderer *renderer) {
    release(renderer->vertex_buffer);
    release(renderer->input_layout);
    release(renderer->pixel_shader);
    release(renderer->vertex_shader);
    release(renderer->render_target);
    release(renderer->swap_chain);
    release(renderer->context);
    release(renderer->device);
}

int WINAPI WinMain(HINSTANCE instance, HINSTANCE previous_instance,
                   LPSTR command_line, int show_command) {
    (void)previous_instance;
    (void)command_line;
    (void)show_command;

    HWND window = fixture_create_window(instance, "d3d11-triangle",
                                        fixture_window_procedure, WIDTH,
                                        HEIGHT);
    if (window == NULL) {
        return FIXTURE_EXIT_WINDOW_FAILED;
    }

    struct renderer renderer = {0};
    enum fixture_exit_code result = create_renderer(&renderer, window);
    unsigned long frames_presented = 0;
    const ULONGLONG deadline = fixture_deadline();
    while (result == FIXTURE_EXIT_OK && fixture_keep_running(deadline)) {
        if (FAILED(draw_frame(&renderer))) {
            result = FIXTURE_EXIT_PRESENT_FAILED;
        } else {
            frames_presented++;
        }
    }
    if (result == FIXTURE_EXIT_OK && frames_presented == 0) {
        result = FIXTURE_EXIT_PRESENT_FAILED;
    }

    release_renderer(&renderer);
    return result;
}
