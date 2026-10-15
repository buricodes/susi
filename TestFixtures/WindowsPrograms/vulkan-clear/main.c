#define VK_NO_PROTOTYPES
#define VK_USE_PLATFORM_WIN32_KHR
#include <stdio.h>
#include <string.h>
#include <vulkan/vulkan.h>

#include "fixture.h"

#define WIDTH 640
#define HEIGHT 480
#define MAX_IMAGES 8

struct functions {
    PFN_vkGetInstanceProcAddr GetInstanceProcAddr;
    PFN_vkCreateInstance CreateInstance;
    PFN_vkDestroyInstance DestroyInstance;
    PFN_vkEnumeratePhysicalDevices EnumeratePhysicalDevices;
    PFN_vkGetPhysicalDeviceProperties GetPhysicalDeviceProperties;
    PFN_vkGetPhysicalDeviceQueueFamilyProperties
        GetPhysicalDeviceQueueFamilyProperties;
    PFN_vkGetPhysicalDeviceSurfaceSupportKHR GetPhysicalDeviceSurfaceSupportKHR;
    PFN_vkGetPhysicalDeviceSurfaceCapabilitiesKHR
        GetPhysicalDeviceSurfaceCapabilitiesKHR;
    PFN_vkGetPhysicalDeviceSurfaceFormatsKHR GetPhysicalDeviceSurfaceFormatsKHR;
    PFN_vkCreateWin32SurfaceKHR CreateWin32SurfaceKHR;
    PFN_vkDestroySurfaceKHR DestroySurfaceKHR;
    PFN_vkCreateDevice CreateDevice;
    PFN_vkGetDeviceProcAddr GetDeviceProcAddr;
    PFN_vkDestroyDevice DestroyDevice;
    PFN_vkGetDeviceQueue GetDeviceQueue;
    PFN_vkCreateSwapchainKHR CreateSwapchainKHR;
    PFN_vkDestroySwapchainKHR DestroySwapchainKHR;
    PFN_vkGetSwapchainImagesKHR GetSwapchainImagesKHR;
    PFN_vkAcquireNextImageKHR AcquireNextImageKHR;
    PFN_vkQueuePresentKHR QueuePresentKHR;
    PFN_vkCreateCommandPool CreateCommandPool;
    PFN_vkDestroyCommandPool DestroyCommandPool;
    PFN_vkAllocateCommandBuffers AllocateCommandBuffers;
    PFN_vkBeginCommandBuffer BeginCommandBuffer;
    PFN_vkEndCommandBuffer EndCommandBuffer;
    PFN_vkCmdPipelineBarrier CmdPipelineBarrier;
    PFN_vkCmdClearColorImage CmdClearColorImage;
    PFN_vkQueueSubmit QueueSubmit;
    PFN_vkQueueWaitIdle QueueWaitIdle;
    PFN_vkDeviceWaitIdle DeviceWaitIdle;
    PFN_vkCreateSemaphore CreateSemaphore;
    PFN_vkDestroySemaphore DestroySemaphore;
};

struct renderer {
    struct functions vk;
    VkInstance instance;
    VkPhysicalDevice physical_device;
    VkSurfaceKHR surface;
    uint32_t queue_family;
    VkDevice device;
    VkQueue queue;
    VkSwapchainKHR swapchain;
    VkImage images[MAX_IMAGES];
    uint32_t image_count;
    VkCommandPool command_pool;
    VkCommandBuffer command_buffer;
    VkSemaphore image_ready;
    VkSemaphore frame_done;
    char device_name[VK_MAX_PHYSICAL_DEVICE_NAME_SIZE];
};

#define LOAD_INSTANCE(r, name)                                                 \
    ((r)->vk.name = (PFN_vk##name)(r)->vk.GetInstanceProcAddr(                 \
         (r)->instance, "vk" #name))
#define LOAD_DEVICE(r, name)                                                   \
    ((r)->vk.name =                                                            \
         (PFN_vk##name)(r)->vk.GetDeviceProcAddr((r)->device, "vk" #name))

static BOOL load_loader(struct renderer *r) {
    HMODULE loader = LoadLibraryA("vulkan-1.dll");
    if (loader == NULL) {
        return FALSE;
    }
    r->vk.GetInstanceProcAddr =
        (PFN_vkGetInstanceProcAddr)(void (*)(void))GetProcAddress(
            loader, "vkGetInstanceProcAddr");
    return r->vk.GetInstanceProcAddr != NULL &&
           LOAD_INSTANCE(r, CreateInstance) != NULL;
}

static BOOL load_instance_functions(struct renderer *r) {
    return LOAD_INSTANCE(r, DestroyInstance) &&
           LOAD_INSTANCE(r, EnumeratePhysicalDevices) &&
           LOAD_INSTANCE(r, GetPhysicalDeviceProperties) &&
           LOAD_INSTANCE(r, GetPhysicalDeviceQueueFamilyProperties) &&
           LOAD_INSTANCE(r, GetPhysicalDeviceSurfaceSupportKHR) &&
           LOAD_INSTANCE(r, GetPhysicalDeviceSurfaceCapabilitiesKHR) &&
           LOAD_INSTANCE(r, GetPhysicalDeviceSurfaceFormatsKHR) &&
           LOAD_INSTANCE(r, CreateWin32SurfaceKHR) &&
           LOAD_INSTANCE(r, DestroySurfaceKHR) &&
           LOAD_INSTANCE(r, CreateDevice) &&
           LOAD_INSTANCE(r, GetDeviceProcAddr);
}

static BOOL load_device_functions(struct renderer *r) {
    return LOAD_DEVICE(r, DestroyDevice) && LOAD_DEVICE(r, GetDeviceQueue) &&
           LOAD_DEVICE(r, CreateSwapchainKHR) &&
           LOAD_DEVICE(r, DestroySwapchainKHR) &&
           LOAD_DEVICE(r, GetSwapchainImagesKHR) &&
           LOAD_DEVICE(r, AcquireNextImageKHR) &&
           LOAD_DEVICE(r, QueuePresentKHR) &&
           LOAD_DEVICE(r, CreateCommandPool) &&
           LOAD_DEVICE(r, DestroyCommandPool) &&
           LOAD_DEVICE(r, AllocateCommandBuffers) &&
           LOAD_DEVICE(r, BeginCommandBuffer) &&
           LOAD_DEVICE(r, EndCommandBuffer) &&
           LOAD_DEVICE(r, CmdPipelineBarrier) &&
           LOAD_DEVICE(r, CmdClearColorImage) && LOAD_DEVICE(r, QueueSubmit) &&
           LOAD_DEVICE(r, QueueWaitIdle) && LOAD_DEVICE(r, DeviceWaitIdle) &&
           LOAD_DEVICE(r, CreateSemaphore) && LOAD_DEVICE(r, DestroySemaphore);
}

static BOOL create_instance(struct renderer *r) {
    static const char *const extensions[] = {
        VK_KHR_SURFACE_EXTENSION_NAME, VK_KHR_WIN32_SURFACE_EXTENSION_NAME};
    const VkApplicationInfo application = {
        .sType = VK_STRUCTURE_TYPE_APPLICATION_INFO,
        .pApplicationName = "vulkan-clear",
        .apiVersion = VK_API_VERSION_1_1,
    };
    const VkInstanceCreateInfo info = {
        .sType = VK_STRUCTURE_TYPE_INSTANCE_CREATE_INFO,
        .pApplicationInfo = &application,
        .enabledExtensionCount = 2,
        .ppEnabledExtensionNames = extensions,
    };
    return r->vk.CreateInstance(&info, NULL, &r->instance) == VK_SUCCESS &&
           load_instance_functions(r);
}

static BOOL create_surface(struct renderer *r, HINSTANCE instance,
                           HWND window) {
    const VkWin32SurfaceCreateInfoKHR info = {
        .sType = VK_STRUCTURE_TYPE_WIN32_SURFACE_CREATE_INFO_KHR,
        .hinstance = instance,
        .hwnd = window,
    };
    return r->vk.CreateWin32SurfaceKHR(r->instance, &info, NULL,
                                       &r->surface) == VK_SUCCESS;
}

static BOOL find_presenting_queue(struct renderer *r) {
    VkQueueFamilyProperties families[16];
    uint32_t count = 16;
    r->vk.GetPhysicalDeviceQueueFamilyProperties(r->physical_device, &count,
                                                 families);
    for (uint32_t index = 0; index < count; index++) {
        VkBool32 presents = VK_FALSE;
        r->vk.GetPhysicalDeviceSurfaceSupportKHR(r->physical_device, index,
                                                 r->surface, &presents);
        if ((families[index].queueFlags & VK_QUEUE_GRAPHICS_BIT) && presents) {
            r->queue_family = index;
            return TRUE;
        }
    }
    return FALSE;
}

static BOOL choose_physical_device(struct renderer *r) {
    uint32_t count = 1;
    const VkResult result =
        r->vk.EnumeratePhysicalDevices(r->instance, &count, &r->physical_device);
    if ((result != VK_SUCCESS && result != VK_INCOMPLETE) || count == 0) {
        return FALSE;
    }
    VkPhysicalDeviceProperties properties;
    r->vk.GetPhysicalDeviceProperties(r->physical_device, &properties);
    memcpy(r->device_name, properties.deviceName, sizeof r->device_name);
    return find_presenting_queue(r);
}

static BOOL create_device(struct renderer *r) {
    static const char *const extensions[] = {VK_KHR_SWAPCHAIN_EXTENSION_NAME};
    const float priority = 1.0f;
    const VkDeviceQueueCreateInfo queue = {
        .sType = VK_STRUCTURE_TYPE_DEVICE_QUEUE_CREATE_INFO,
        .queueFamilyIndex = r->queue_family,
        .queueCount = 1,
        .pQueuePriorities = &priority,
    };
    const VkDeviceCreateInfo info = {
        .sType = VK_STRUCTURE_TYPE_DEVICE_CREATE_INFO,
        .queueCreateInfoCount = 1,
        .pQueueCreateInfos = &queue,
        .enabledExtensionCount = 1,
        .ppEnabledExtensionNames = extensions,
    };
    if (r->vk.CreateDevice(r->physical_device, &info, NULL, &r->device) !=
            VK_SUCCESS ||
        !load_device_functions(r)) {
        return FALSE;
    }
    r->vk.GetDeviceQueue(r->device, r->queue_family, 0, &r->queue);
    return TRUE;
}

static BOOL create_swapchain(struct renderer *r) {
    VkSurfaceCapabilitiesKHR capabilities;
    VkSurfaceFormatKHR format;
    uint32_t format_count = 1;
    if (r->vk.GetPhysicalDeviceSurfaceCapabilitiesKHR(
            r->physical_device, r->surface, &capabilities) != VK_SUCCESS ||
        !(capabilities.supportedUsageFlags & VK_IMAGE_USAGE_TRANSFER_DST_BIT)) {
        return FALSE;
    }
    const VkResult formats = r->vk.GetPhysicalDeviceSurfaceFormatsKHR(
        r->physical_device, r->surface, &format_count, &format);
    if ((formats != VK_SUCCESS && formats != VK_INCOMPLETE) ||
        format_count == 0) {
        return FALSE;
    }
    const VkSwapchainCreateInfoKHR info = {
        .sType = VK_STRUCTURE_TYPE_SWAPCHAIN_CREATE_INFO_KHR,
        .surface = r->surface,
        .minImageCount = capabilities.minImageCount,
        .imageFormat = format.format,
        .imageColorSpace = format.colorSpace,
        .imageExtent = capabilities.currentExtent.width == UINT32_MAX
                           ? (VkExtent2D){WIDTH, HEIGHT}
                           : capabilities.currentExtent,
        .imageArrayLayers = 1,
        .imageUsage = VK_IMAGE_USAGE_TRANSFER_DST_BIT,
        .preTransform = capabilities.currentTransform,
        .compositeAlpha = VK_COMPOSITE_ALPHA_OPAQUE_BIT_KHR,
        .presentMode = VK_PRESENT_MODE_FIFO_KHR,
        .clipped = VK_TRUE,
    };
    r->image_count = MAX_IMAGES;
    return r->vk.CreateSwapchainKHR(r->device, &info, NULL, &r->swapchain) ==
               VK_SUCCESS &&
           r->vk.GetSwapchainImagesKHR(r->device, r->swapchain, &r->image_count,
                                       r->images) == VK_SUCCESS;
}

static BOOL create_frame_objects(struct renderer *r) {
    const VkCommandPoolCreateInfo pool = {
        .sType = VK_STRUCTURE_TYPE_COMMAND_POOL_CREATE_INFO,
        .flags = VK_COMMAND_POOL_CREATE_RESET_COMMAND_BUFFER_BIT,
        .queueFamilyIndex = r->queue_family,
    };
    const VkSemaphoreCreateInfo semaphore = {
        .sType = VK_STRUCTURE_TYPE_SEMAPHORE_CREATE_INFO};
    if (r->vk.CreateCommandPool(r->device, &pool, NULL, &r->command_pool) !=
        VK_SUCCESS) {
        return FALSE;
    }
    const VkCommandBufferAllocateInfo buffer = {
        .sType = VK_STRUCTURE_TYPE_COMMAND_BUFFER_ALLOCATE_INFO,
        .commandPool = r->command_pool,
        .level = VK_COMMAND_BUFFER_LEVEL_PRIMARY,
        .commandBufferCount = 1,
    };
    return r->vk.AllocateCommandBuffers(r->device, &buffer,
                                        &r->command_buffer) == VK_SUCCESS &&
           r->vk.CreateSemaphore(r->device, &semaphore, NULL,
                                 &r->image_ready) == VK_SUCCESS &&
           r->vk.CreateSemaphore(r->device, &semaphore, NULL,
                                 &r->frame_done) == VK_SUCCESS;
}

static void transition(const struct renderer *r, VkImage image,
                       VkImageLayout from, VkImageLayout to) {
    const VkImageMemoryBarrier barrier = {
        .sType = VK_STRUCTURE_TYPE_IMAGE_MEMORY_BARRIER,
        .dstAccessMask = VK_ACCESS_TRANSFER_WRITE_BIT,
        .oldLayout = from,
        .newLayout = to,
        .srcQueueFamilyIndex = VK_QUEUE_FAMILY_IGNORED,
        .dstQueueFamilyIndex = VK_QUEUE_FAMILY_IGNORED,
        .image = image,
        .subresourceRange = {VK_IMAGE_ASPECT_COLOR_BIT, 0, 1, 0, 1},
    };
    r->vk.CmdPipelineBarrier(r->command_buffer,
                             VK_PIPELINE_STAGE_TRANSFER_BIT,
                             VK_PIPELINE_STAGE_TRANSFER_BIT, 0, 0, NULL, 0,
                             NULL, 1, &barrier);
}

static BOOL record_clear(const struct renderer *r, VkImage image,
                         unsigned long frame) {
    const float shade = (float)(frame % 120) / 120.0f;
    const VkClearColorValue colour = {.float32 = {shade, 0.3f, 1.0f - shade, 1}};
    const VkImageSubresourceRange range = {VK_IMAGE_ASPECT_COLOR_BIT, 0, 1, 0,
                                           1};
    const VkCommandBufferBeginInfo begin = {
        .sType = VK_STRUCTURE_TYPE_COMMAND_BUFFER_BEGIN_INFO,
        .flags = VK_COMMAND_BUFFER_USAGE_ONE_TIME_SUBMIT_BIT,
    };
    if (r->vk.BeginCommandBuffer(r->command_buffer, &begin) != VK_SUCCESS) {
        return FALSE;
    }
    transition(r, image, VK_IMAGE_LAYOUT_UNDEFINED,
               VK_IMAGE_LAYOUT_TRANSFER_DST_OPTIMAL);
    r->vk.CmdClearColorImage(r->command_buffer, image,
                             VK_IMAGE_LAYOUT_TRANSFER_DST_OPTIMAL, &colour, 1,
                             &range);
    transition(r, image, VK_IMAGE_LAYOUT_TRANSFER_DST_OPTIMAL,
               VK_IMAGE_LAYOUT_PRESENT_SRC_KHR);
    return r->vk.EndCommandBuffer(r->command_buffer) == VK_SUCCESS;
}

static BOOL draw_frame(const struct renderer *r, unsigned long frame) {
    uint32_t index = 0;
    const VkPipelineStageFlags wait_stage = VK_PIPELINE_STAGE_TRANSFER_BIT;
    if (r->vk.AcquireNextImageKHR(r->device, r->swapchain, UINT64_MAX,
                                  r->image_ready, VK_NULL_HANDLE,
                                  &index) != VK_SUCCESS ||
        !record_clear(r, r->images[index], frame)) {
        return FALSE;
    }
    const VkSubmitInfo submit = {
        .sType = VK_STRUCTURE_TYPE_SUBMIT_INFO,
        .waitSemaphoreCount = 1,
        .pWaitSemaphores = &r->image_ready,
        .pWaitDstStageMask = &wait_stage,
        .commandBufferCount = 1,
        .pCommandBuffers = &r->command_buffer,
        .signalSemaphoreCount = 1,
        .pSignalSemaphores = &r->frame_done,
    };
    const VkPresentInfoKHR present = {
        .sType = VK_STRUCTURE_TYPE_PRESENT_INFO_KHR,
        .waitSemaphoreCount = 1,
        .pWaitSemaphores = &r->frame_done,
        .swapchainCount = 1,
        .pSwapchains = &r->swapchain,
        .pImageIndices = &index,
    };
    return r->vk.QueueSubmit(r->queue, 1, &submit, VK_NULL_HANDLE) ==
               VK_SUCCESS &&
           r->vk.QueuePresentKHR(r->queue, &present) == VK_SUCCESS &&
           r->vk.QueueWaitIdle(r->queue) == VK_SUCCESS;
}

static enum fixture_exit_code create_renderer(struct renderer *r,
                                              HINSTANCE instance, HWND window) {
    if (!load_loader(r) || !create_instance(r) ||
        !create_surface(r, instance, window) || !choose_physical_device(r) ||
        !create_device(r)) {
        return FIXTURE_EXIT_VULKAN_FAILED;
    }
    if (!create_swapchain(r) || !create_frame_objects(r)) {
        return FIXTURE_EXIT_RESOURCE_FAILED;
    }
    return FIXTURE_EXIT_OK;
}

static void release_renderer(struct renderer *r) {
    if (r->device != VK_NULL_HANDLE) {
        r->vk.DeviceWaitIdle(r->device);
        r->vk.DestroySemaphore(r->device, r->frame_done, NULL);
        r->vk.DestroySemaphore(r->device, r->image_ready, NULL);
        r->vk.DestroyCommandPool(r->device, r->command_pool, NULL);
        r->vk.DestroySwapchainKHR(r->device, r->swapchain, NULL);
        r->vk.DestroyDevice(r->device, NULL);
    }
    if (r->instance != VK_NULL_HANDLE) {
        if (r->surface != VK_NULL_HANDLE) {
            r->vk.DestroySurfaceKHR(r->instance, r->surface, NULL);
        }
        r->vk.DestroyInstance(r->instance, NULL);
    }
}

int main(void) {
    HINSTANCE instance = GetModuleHandleA(NULL);
    HWND window = fixture_create_window(instance, "vulkan-clear",
                                        fixture_window_procedure, WIDTH,
                                        HEIGHT);
    if (window == NULL) {
        return FIXTURE_EXIT_WINDOW_FAILED;
    }

    struct renderer renderer = {0};
    enum fixture_exit_code result =
        create_renderer(&renderer, instance, window);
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
        !fixture_report("FIXTURE vulkan-clear OK, device: %s, frames: %lu\n",
                        renderer.device_name, frames_presented)) {
        result = FIXTURE_EXIT_OUTPUT_FAILED;
    }
    return result;
}
