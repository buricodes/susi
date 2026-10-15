#define COBJMACROS
#define WIDL_C_INLINE_WRAPPERS
#include <stdio.h>

#include <d3d12.h>
#include <dxgi1_4.h>

#include "fixture.h"

#define WIDTH 640
#define HEIGHT 480
#define BUFFER_COUNT 2

struct renderer {
    ID3D12Device *device;
    ID3D12CommandQueue *queue;
    IDXGISwapChain3 *swap_chain;
    ID3D12DescriptorHeap *render_target_heap;
    UINT render_target_size;
    ID3D12Resource *buffers[BUFFER_COUNT];
    ID3D12CommandAllocator *allocator;
    ID3D12GraphicsCommandList *commands;
    ID3D12Fence *fence;
    UINT64 fence_value;
    HANDLE fence_event;
    char adapter_name[128];
};

static void release(void *object) {
    if (object != NULL) {
        IUnknown_Release((IUnknown *)object);
    }
}

static BOOL create_device(struct renderer *r, IDXGIFactory4 *factory) {
    IDXGIAdapter1 *adapter = NULL;
    if (FAILED(IDXGIFactory4_EnumAdapters1(factory, 0, &adapter))) {
        return FALSE;
    }
    DXGI_ADAPTER_DESC1 description;
    if (SUCCEEDED(IDXGIAdapter1_GetDesc1(adapter, &description))) {
        WideCharToMultiByte(CP_UTF8, 0, description.Description, -1,
                            r->adapter_name, sizeof r->adapter_name, NULL,
                            NULL);
    }
    const HRESULT result =
        D3D12CreateDevice((IUnknown *)adapter, D3D_FEATURE_LEVEL_11_0,
                          &IID_ID3D12Device, (void **)&r->device);
    release(adapter);
    return SUCCEEDED(result);
}

static BOOL create_queue(struct renderer *r) {
    const D3D12_COMMAND_QUEUE_DESC description = {
        .Type = D3D12_COMMAND_LIST_TYPE_DIRECT};
    return SUCCEEDED(ID3D12Device_CreateCommandQueue(
        r->device, &description, &IID_ID3D12CommandQueue, (void **)&r->queue));
}

static BOOL create_swap_chain(struct renderer *r, IDXGIFactory4 *factory,
                              HWND window) {
    const DXGI_SWAP_CHAIN_DESC1 description = {
        .Width = WIDTH,
        .Height = HEIGHT,
        .Format = DXGI_FORMAT_R8G8B8A8_UNORM,
        .SampleDesc.Count = 1,
        .BufferUsage = DXGI_USAGE_RENDER_TARGET_OUTPUT,
        .BufferCount = BUFFER_COUNT,
        .SwapEffect = DXGI_SWAP_EFFECT_FLIP_DISCARD,
    };
    IDXGISwapChain1 *swap_chain = NULL;
    if (FAILED(IDXGIFactory4_CreateSwapChainForHwnd(
            factory, (IUnknown *)r->queue, window, &description, NULL, NULL,
            &swap_chain))) {
        return FALSE;
    }
    const HRESULT result = IDXGISwapChain1_QueryInterface(
        swap_chain, &IID_IDXGISwapChain3, (void **)&r->swap_chain);
    release(swap_chain);
    return SUCCEEDED(result);
}

static BOOL create_render_targets(struct renderer *r) {
    const D3D12_DESCRIPTOR_HEAP_DESC description = {
        .Type = D3D12_DESCRIPTOR_HEAP_TYPE_RTV,
        .NumDescriptors = BUFFER_COUNT,
    };
    if (FAILED(ID3D12Device_CreateDescriptorHeap(
            r->device, &description, &IID_ID3D12DescriptorHeap,
            (void **)&r->render_target_heap))) {
        return FALSE;
    }
    r->render_target_size = ID3D12Device_GetDescriptorHandleIncrementSize(
        r->device, D3D12_DESCRIPTOR_HEAP_TYPE_RTV);
    D3D12_CPU_DESCRIPTOR_HANDLE handle =
        ID3D12DescriptorHeap_GetCPUDescriptorHandleForHeapStart(
            r->render_target_heap);
    for (UINT index = 0; index < BUFFER_COUNT; index++) {
        if (FAILED(IDXGISwapChain3_GetBuffer(r->swap_chain, index,
                                             &IID_ID3D12Resource,
                                             (void **)&r->buffers[index]))) {
            return FALSE;
        }
        ID3D12Device_CreateRenderTargetView(r->device, r->buffers[index], NULL,
                                            handle);
        handle.ptr += r->render_target_size;
    }
    return TRUE;
}

static BOOL create_commands(struct renderer *r) {
    if (FAILED(ID3D12Device_CreateCommandAllocator(
            r->device, D3D12_COMMAND_LIST_TYPE_DIRECT,
            &IID_ID3D12CommandAllocator, (void **)&r->allocator)) ||
        FAILED(ID3D12Device_CreateCommandList(
            r->device, 0, D3D12_COMMAND_LIST_TYPE_DIRECT, r->allocator, NULL,
            &IID_ID3D12GraphicsCommandList, (void **)&r->commands)) ||
        FAILED(ID3D12GraphicsCommandList_Close(r->commands)) ||
        FAILED(ID3D12Device_CreateFence(r->device, 0, D3D12_FENCE_FLAG_NONE,
                                        &IID_ID3D12Fence,
                                        (void **)&r->fence))) {
        return FALSE;
    }
    r->fence_event = CreateEventA(NULL, FALSE, FALSE, NULL);
    return r->fence_event != NULL;
}

static enum fixture_exit_code create_renderer(struct renderer *r,
                                              HWND window) {
    IDXGIFactory4 *factory = NULL;
    if (FAILED(CreateDXGIFactory2(0, &IID_IDXGIFactory4, (void **)&factory))) {
        return FIXTURE_EXIT_DEVICE_FAILED;
    }
    enum fixture_exit_code result = FIXTURE_EXIT_OK;
    if (!create_device(r, factory) || !create_queue(r)) {
        result = FIXTURE_EXIT_DEVICE_FAILED;
    } else if (!create_swap_chain(r, factory, window) ||
               !create_render_targets(r) || !create_commands(r)) {
        result = FIXTURE_EXIT_RESOURCE_FAILED;
    }
    release(factory);
    return result;
}

static void transition(const struct renderer *r, ID3D12Resource *buffer,
                       D3D12_RESOURCE_STATES from, D3D12_RESOURCE_STATES to) {
    const D3D12_RESOURCE_BARRIER barrier = {
        .Type = D3D12_RESOURCE_BARRIER_TYPE_TRANSITION,
        .Transition = {buffer, D3D12_RESOURCE_BARRIER_ALL_SUBRESOURCES, from,
                       to},
    };
    ID3D12GraphicsCommandList_ResourceBarrier(r->commands, 1, &barrier);
}

static BOOL wait_for_gpu(struct renderer *r) {
    r->fence_value++;
    if (FAILED(ID3D12CommandQueue_Signal(r->queue, r->fence, r->fence_value))) {
        return FALSE;
    }
    if (ID3D12Fence_GetCompletedValue(r->fence) < r->fence_value) {
        if (FAILED(ID3D12Fence_SetEventOnCompletion(r->fence, r->fence_value,
                                                    r->fence_event))) {
            return FALSE;
        }
        WaitForSingleObject(r->fence_event, INFINITE);
    }
    return TRUE;
}

static BOOL draw_frame(struct renderer *r, unsigned long frame) {
    const UINT index = IDXGISwapChain3_GetCurrentBackBufferIndex(r->swap_chain);
    const float shade = (float)(frame % 120) / 120.0f;
    const float colour[4] = {1.0f - shade, 0.3f, shade, 1.0f};
    D3D12_CPU_DESCRIPTOR_HANDLE handle =
        ID3D12DescriptorHeap_GetCPUDescriptorHandleForHeapStart(
            r->render_target_heap);
    handle.ptr += (SIZE_T)index * r->render_target_size;
    if (FAILED(ID3D12CommandAllocator_Reset(r->allocator)) ||
        FAILED(ID3D12GraphicsCommandList_Reset(r->commands, r->allocator,
                                               NULL))) {
        return FALSE;
    }
    transition(r, r->buffers[index], D3D12_RESOURCE_STATE_PRESENT,
               D3D12_RESOURCE_STATE_RENDER_TARGET);
    ID3D12GraphicsCommandList_ClearRenderTargetView(r->commands, handle,
                                                    colour, 0, NULL);
    transition(r, r->buffers[index], D3D12_RESOURCE_STATE_RENDER_TARGET,
               D3D12_RESOURCE_STATE_PRESENT);
    if (FAILED(ID3D12GraphicsCommandList_Close(r->commands))) {
        return FALSE;
    }
    ID3D12CommandList *lists[] = {(ID3D12CommandList *)r->commands};
    ID3D12CommandQueue_ExecuteCommandLists(r->queue, 1, lists);
    return SUCCEEDED(IDXGISwapChain3_Present(r->swap_chain, 1, 0)) &&
           wait_for_gpu(r);
}

static void release_renderer(struct renderer *r) {
    if (r->queue != NULL && r->fence != NULL) {
        wait_for_gpu(r);
    }
    if (r->fence_event != NULL) {
        CloseHandle(r->fence_event);
    }
    release(r->fence);
    release(r->commands);
    release(r->allocator);
    for (UINT index = 0; index < BUFFER_COUNT; index++) {
        release(r->buffers[index]);
    }
    release(r->render_target_heap);
    release(r->swap_chain);
    release(r->queue);
    release(r->device);
}

int main(void) {
    HWND window = fixture_create_window(GetModuleHandleA(NULL), "d3d12-clear",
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
        if (!draw_frame(&renderer, frames_presented)) {
            result = FIXTURE_EXIT_PRESENT_FAILED;
        } else {
            frames_presented++;
        }
    }
    if (result == FIXTURE_EXIT_OK && frames_presented == 0) {
        result = FIXTURE_EXIT_PRESENT_FAILED;
    }
    release_renderer(&renderer);
    if (result == FIXTURE_EXIT_OK &&
        !fixture_report("FIXTURE d3d12-clear OK, adapter: %s, frames: %lu\n",
                        renderer.adapter_name, frames_presented)) {
        result = FIXTURE_EXIT_OUTPUT_FAILED;
    }
    return result;
}
