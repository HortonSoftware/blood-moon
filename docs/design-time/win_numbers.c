// Development only, never shipped. Prints the numbers that Blood can't read from C headers, as Blood source:
//   win_numbers capture > win\capture\numbers.blood
//   win_numbers encode  > win\encode\numbers.blood
//   win_numbers input   > win\input\numbers.blood
// Run it with win_numbers.cmd on the AI PC. NVIDIA's header is not kept here: see THIRD-PARTY-NOTICES.md.
#define COBJMACROS
#define CINTERFACE
#define INITGUID
#include <windows.h>
#include <stddef.h>
#include <stdio.h>
#include <string.h>
#include <d3d11.h>
#include <dxgi1_2.h>
#include "nvEncodeAPI.h"
#define HEAD(ns, from) printf("/// Made by docs/design-time/win_numbers.c from " from ". Don't edit.\nnamespace " ns "\n\n")
#define SIZE(N, T) printf("priv const " N "_SIZE: u64 = %zu\n", sizeof(T))
#define OFF(N, T, f) printf("priv const " N ": u64 = %zu\n", offsetof(T, f))
#define SLOT(N, I, m) printf("priv const " N ": u64 = %zu\n", offsetof(I##Vtbl, m) / 8)
#define NUM(N, x) printf("priv const " N ": u32 = 0x%x\n", (unsigned)(x))
// The bit of a one-bit field, and the offset of the 32-bit word that holds it.
#define BIT(N, T, f, v) do { static T t; unsigned *w = (unsigned *)&t; memset(&t, 0, sizeof t); t.f = v; \
    for (size_t i = 0; i < sizeof t / 4; i++) if (w[i]) printf("priv const " N "_AT: u64 = %zu\npriv const " N ": u32 = 0x%x\n", i * 4, w[i]); } while (0)
static const char *home = "";
static void guid(const char *n, const GUID *g) {
    const unsigned long long *p = (const void *)g;
    printf("priv const %s: %sGuid = %sGuid { low: 0x%016llx, high: 0x%016llx }\n", n, home, home, p[0], p[1]);
}
static void capture(void) {
    HEAD("bloodmoon.win.capture", "the Windows SDK's headers");
    guid("IID_FACTORY1", &IID_IDXGIFactory1); guid("IID_OUTPUT1", &IID_IDXGIOutput1); guid("IID_TEXTURE2D", &IID_ID3D11Texture2D);
    guid("IID_DXGI_DEVICE", &IID_IDXGIDevice); guid("IID_DXGI_RESOURCE", &IID_IDXGIResource); guid("IID_KEYED_MUTEX", &IID_IDXGIKeyedMutex);
    SLOT("QUERY_INTERFACE", IUnknown, QueryInterface); SLOT("ADD_REF", IUnknown, AddRef); SLOT("RELEASE", IUnknown, Release);
    SLOT("FACTORY_ENUM_ADAPTERS1", IDXGIFactory1, EnumAdapters1); SLOT("ADAPTER_ENUM_OUTPUTS", IDXGIAdapter1, EnumOutputs);
    SLOT("OUTPUT_GET_DESC", IDXGIOutput, GetDesc); SIZE("OUTPUT_DESC", DXGI_OUTPUT_DESC); OFF("OUTPUT_DESC_PLACE", DXGI_OUTPUT_DESC, DesktopCoordinates);
    OFF("OUTPUT_DESC_ATTACHED", DXGI_OUTPUT_DESC, AttachedToDesktop); OFF("OUTPUT_DESC_ROTATION", DXGI_OUTPUT_DESC, Rotation);
    SLOT("ADAPTER_GET_DESC1", IDXGIAdapter1, GetDesc1); SLOT("OUTPUT_DUPLICATE", IDXGIOutput1, DuplicateOutput);
    SLOT("DUPL_GET_DESC", IDXGIOutputDuplication, GetDesc); SLOT("DUPL_ACQUIRE", IDXGIOutputDuplication, AcquireNextFrame);
    SLOT("DUPL_SHAPE", IDXGIOutputDuplication, GetFramePointerShape); SLOT("DUPL_RELEASE_FRAME", IDXGIOutputDuplication, ReleaseFrame);
    SLOT("DEVICE_CREATE_TEXTURE2D", ID3D11Device, CreateTexture2D); SLOT("CONTEXT_COPY", ID3D11DeviceContext, CopyResource);
    SLOT("CONTEXT_COPY_REGION", ID3D11DeviceContext, CopySubresourceRegion);
    SLOT("DEVICE_OPEN_SHARED", ID3D11Device, OpenSharedResource); SLOT("RESOURCE_SHARED_HANDLE", IDXGIResource, GetSharedHandle);
    SLOT("MUTEX_ACQUIRE", IDXGIKeyedMutex, AcquireSync); SLOT("MUTEX_RELEASE", IDXGIKeyedMutex, ReleaseSync);
    SLOT("DXGI_DEVICE_PRIORITY", IDXGIDevice, SetGPUThreadPriority);
    SIZE("DUPL_DESC", DXGI_OUTDUPL_DESC); OFF("DUPL_DESC_WIDTH", DXGI_OUTDUPL_DESC, ModeDesc.Width); OFF("DUPL_DESC_HEIGHT", DXGI_OUTDUPL_DESC, ModeDesc.Height);
    OFF("DUPL_DESC_RATE_NUM", DXGI_OUTDUPL_DESC, ModeDesc.RefreshRate.Numerator); OFF("DUPL_DESC_RATE_DEN", DXGI_OUTDUPL_DESC, ModeDesc.RefreshRate.Denominator);
    OFF("DUPL_DESC_FORMAT", DXGI_OUTDUPL_DESC, ModeDesc.Format); OFF("DUPL_DESC_ROTATION", DXGI_OUTDUPL_DESC, Rotation);
    SIZE("FRAME_INFO", DXGI_OUTDUPL_FRAME_INFO); OFF("FRAME_INFO_PRESENT", DXGI_OUTDUPL_FRAME_INFO, LastPresentTime);
    OFF("FRAME_INFO_MOUSE", DXGI_OUTDUPL_FRAME_INFO, LastMouseUpdateTime); OFF("FRAME_INFO_COUNT", DXGI_OUTDUPL_FRAME_INFO, AccumulatedFrames);
    OFF("FRAME_INFO_X", DXGI_OUTDUPL_FRAME_INFO, PointerPosition.Position.x); OFF("FRAME_INFO_Y", DXGI_OUTDUPL_FRAME_INFO, PointerPosition.Position.y);
    OFF("FRAME_INFO_VISIBLE", DXGI_OUTDUPL_FRAME_INFO, PointerPosition.Visible); OFF("FRAME_INFO_SHAPE_LEN", DXGI_OUTDUPL_FRAME_INFO, PointerShapeBufferSize);
    SIZE("SHAPE_INFO", DXGI_OUTDUPL_POINTER_SHAPE_INFO); OFF("SHAPE_INFO_TYPE", DXGI_OUTDUPL_POINTER_SHAPE_INFO, Type);
    OFF("SHAPE_INFO_WIDTH", DXGI_OUTDUPL_POINTER_SHAPE_INFO, Width); OFF("SHAPE_INFO_HEIGHT", DXGI_OUTDUPL_POINTER_SHAPE_INFO, Height);
    OFF("SHAPE_INFO_PITCH", DXGI_OUTDUPL_POINTER_SHAPE_INFO, Pitch); OFF("SHAPE_INFO_HOT_X", DXGI_OUTDUPL_POINTER_SHAPE_INFO, HotSpot.x);
    OFF("SHAPE_INFO_HOT_Y", DXGI_OUTDUPL_POINTER_SHAPE_INFO, HotSpot.y);
    SIZE("ADAPTER_DESC1", DXGI_ADAPTER_DESC1); OFF("ADAPTER_LUID", DXGI_ADAPTER_DESC1, AdapterLuid);
    SLOT("TEXTURE_GET_DESC", ID3D11Texture2D, GetDesc); SIZE("TEXTURE_DESC", D3D11_TEXTURE2D_DESC); OFF("TEXTURE_WIDTH", D3D11_TEXTURE2D_DESC, Width); OFF("TEXTURE_HEIGHT", D3D11_TEXTURE2D_DESC, Height);
    OFF("TEXTURE_MIPS", D3D11_TEXTURE2D_DESC, MipLevels); OFF("TEXTURE_ARRAY", D3D11_TEXTURE2D_DESC, ArraySize); OFF("TEXTURE_FORMAT", D3D11_TEXTURE2D_DESC, Format);
    OFF("TEXTURE_SAMPLES", D3D11_TEXTURE2D_DESC, SampleDesc.Count); OFF("TEXTURE_BIND", D3D11_TEXTURE2D_DESC, BindFlags); OFF("TEXTURE_MISC", D3D11_TEXTURE2D_DESC, MiscFlags);
    NUM("MISC_KEYED_MUTEX", D3D11_RESOURCE_MISC_SHARED_KEYEDMUTEX);
    SIZE("TEXTURE_DATA", D3D11_SUBRESOURCE_DATA); OFF("TEXTURE_DATA_FROM", D3D11_SUBRESOURCE_DATA, pSysMem); OFF("TEXTURE_DATA_PITCH", D3D11_SUBRESOURCE_DATA, SysMemPitch);
    SIZE("BOX", D3D11_BOX);
    NUM("WAIT_TIMEOUT_CODE", DXGI_ERROR_WAIT_TIMEOUT); NUM("ACCESS_LOST", DXGI_ERROR_ACCESS_LOST); NUM("NOT_FOUND", DXGI_ERROR_NOT_FOUND);
    NUM("SDK_VERSION", D3D11_SDK_VERSION); NUM("BGRA_SUPPORT", D3D11_CREATE_DEVICE_BGRA_SUPPORT);
    NUM("BIND_RENDER_TARGET", D3D11_BIND_RENDER_TARGET); NUM("FORMAT_BGRA8", DXGI_FORMAT_B8G8R8A8_UNORM);
    NUM("BIND_SHADER_RESOURCE", D3D11_BIND_SHADER_RESOURCE); NUM("TRIANGLES", D3D11_PRIMITIVE_TOPOLOGY_TRIANGLELIST);
    SLOT("DEVICE_SHADER_VIEW", ID3D11Device, CreateShaderResourceView); SLOT("DEVICE_TARGET_VIEW", ID3D11Device, CreateRenderTargetView);
    SLOT("DEVICE_VERTEX_SHADER", ID3D11Device, CreateVertexShader); SLOT("DEVICE_PIXEL_SHADER", ID3D11Device, CreatePixelShader);
    SLOT("CONTEXT_PIXEL_VIEWS", ID3D11DeviceContext, PSSetShaderResources); SLOT("CONTEXT_PIXEL_SHADER", ID3D11DeviceContext, PSSetShader);
    SLOT("CONTEXT_VERTEX_SHADER", ID3D11DeviceContext, VSSetShader); SLOT("CONTEXT_DRAW", ID3D11DeviceContext, Draw);
    SLOT("CONTEXT_TOPOLOGY", ID3D11DeviceContext, IASetPrimitiveTopology); SLOT("CONTEXT_TARGETS", ID3D11DeviceContext, OMSetRenderTargets);
    SLOT("CONTEXT_VIEWPORTS", ID3D11DeviceContext, RSSetViewports);
    SLOT("BLOB_POINTER", ID3D10Blob, GetBufferPointer); SLOT("BLOB_SIZE", ID3D10Blob, GetBufferSize);
}
static void encode(void) {
    home = "bloodmoon.win.capture.";
    HEAD("bloodmoon.win.encode", "NVIDIA's nvEncodeAPI.h, 13.0.19.0");
#define FN(N, m) OFF(N, NV_ENCODE_API_FUNCTION_LIST, m)
    SIZE("API", NV_ENCODE_API_FUNCTION_LIST); NUM("API_VER", NV_ENCODE_API_FUNCTION_LIST_VER); NUM("NVENC_VERSION", NVENCAPI_VERSION);
    FN("FN_GET_CAPS", nvEncGetEncodeCaps); FN("FN_PRESET", nvEncGetEncodePresetConfigEx); FN("FN_INIT", nvEncInitializeEncoder);
    FN("FN_CREATE_BITS", nvEncCreateBitstreamBuffer); FN("FN_DESTROY_BITS", nvEncDestroyBitstreamBuffer); FN("FN_ENCODE", nvEncEncodePicture);
    FN("FN_LOCK", nvEncLockBitstream); FN("FN_UNLOCK", nvEncUnlockBitstream); FN("FN_MAP", nvEncMapInputResource); FN("FN_UNMAP", nvEncUnmapInputResource);
    FN("FN_DESTROY", nvEncDestroyEncoder); FN("FN_OPEN", nvEncOpenEncodeSessionEx); FN("FN_REGISTER", nvEncRegisterResource);
    FN("FN_UNREGISTER", nvEncUnregisterResource); FN("FN_RECONFIGURE", nvEncReconfigureEncoder);
    FN("FN_INVALIDATE", nvEncInvalidateRefFrames);
    guid("CODEC_H264", &NV_ENC_CODEC_H264_GUID); guid("CODEC_HEVC", &NV_ENC_CODEC_HEVC_GUID); guid("PRESET_P1", &NV_ENC_PRESET_P1_GUID);
    guid("PROFILE_H264_HIGH", &NV_ENC_H264_PROFILE_HIGH_GUID); guid("PROFILE_HEVC_MAIN", &NV_ENC_HEVC_PROFILE_MAIN_GUID);
    guid("PROFILE_HEVC_444", &NV_ENC_HEVC_PROFILE_FREXT_GUID);
#define T NV_ENC_OPEN_ENCODE_SESSION_EX_PARAMS
    SIZE("OPEN", T); NUM("OPEN_VER", NV_ENC_OPEN_ENCODE_SESSION_EX_PARAMS_VER); OFF("OPEN_DEVICE", T, device); OFF("OPEN_API", T, apiVersion);
#undef T
#define T NV_ENC_CAPS_PARAM
    SIZE("CAPS", T); NUM("CAPS_VER", NV_ENC_CAPS_PARAM_VER); OFF("CAPS_QUERY", T, capsToQuery);
    NUM("CAP_444", NV_ENC_CAPS_SUPPORT_YUV444_ENCODE); NUM("CAP_INVALIDATE", NV_ENC_CAPS_SUPPORT_REF_PIC_INVALIDATION);
#undef T
    SIZE("PRESET", NV_ENC_PRESET_CONFIG); NUM("PRESET_VER", NV_ENC_PRESET_CONFIG_VER); OFF("PRESET_CONFIG", NV_ENC_PRESET_CONFIG, presetCfg);
#define T NV_ENC_CONFIG
    NUM("CONFIG_VER", NV_ENC_CONFIG_VER); OFF("CONFIG_PROFILE", T, profileGUID); OFF("CONFIG_GOP", T, gopLength); OFF("CONFIG_P_INTERVAL", T, frameIntervalP);
    OFF("CONFIG_RC_MODE", T, rcParams.rateControlMode); OFF("CONFIG_RATE", T, rcParams.averageBitRate); OFF("CONFIG_RATE_MAX", T, rcParams.maxBitRate);
    BIT("CONFIG_MIN_QP_ON", T, rcParams.enableMinQP, 1); OFF("CONFIG_MIN_QP", T, rcParams.minQP);
    OFF("CONFIG_VBV", T, rcParams.vbvBufferSize); OFF("CONFIG_VBV_DELAY", T, rcParams.vbvInitialDelay);
    OFF("H264_IDR", T, encodeCodecConfig.h264Config.idrPeriod); BIT("H264_REPEAT", T, encodeCodecConfig.h264Config.repeatSPSPPS, 1);
    OFF("H264_CHROMA", T, encodeCodecConfig.h264Config.chromaFormatIDC); OFF("H264_VUI", T, encodeCodecConfig.h264Config.h264VUIParameters);
    OFF("HEVC_IDR", T, encodeCodecConfig.hevcConfig.idrPeriod); BIT("HEVC_REPEAT", T, encodeCodecConfig.hevcConfig.repeatSPSPPS, 1);
    BIT("HEVC_CHROMA_420", T, encodeCodecConfig.hevcConfig.chromaFormatIDC, 1); BIT("HEVC_CHROMA_444", T, encodeCodecConfig.hevcConfig.chromaFormatIDC, 3);
    OFF("HEVC_VUI", T, encodeCodecConfig.hevcConfig.hevcVUIParameters);
    OFF("HEVC_LEVEL", T, encodeCodecConfig.hevcConfig.level); NUM("HEVC_LEVEL_62", NV_ENC_LEVEL_HEVC_62);
    OFF("HEVC_REFS", T, encodeCodecConfig.hevcConfig.maxNumRefFramesInDPB); OFF("H264_REFS", T, encodeCodecConfig.h264Config.maxNumRefFrames);
#undef T
#define T NV_ENC_CONFIG_H264_VUI_PARAMETERS
    OFF("VUI_SIGNAL", T, videoSignalTypePresentFlag); OFF("VUI_FORMAT", T, videoFormat); OFF("VUI_FULL_RANGE", T, videoFullRangeFlag);
    OFF("VUI_DESCRIBED", T, colourDescriptionPresentFlag); OFF("VUI_PRIMARIES", T, colourPrimaries); OFF("VUI_TRANSFER", T, transferCharacteristics);
    OFF("VUI_MATRIX", T, colourMatrix); OFF("VUI_RESTRICTED", T, bitstreamRestrictionFlag);
#undef T
#define T NV_ENC_INITIALIZE_PARAMS
    SIZE("INIT", T); NUM("INIT_VER", NV_ENC_INITIALIZE_PARAMS_VER); OFF("INIT_CODEC", T, encodeGUID); OFF("INIT_PRESET", T, presetGUID);
    OFF("INIT_WIDTH", T, encodeWidth); OFF("INIT_HEIGHT", T, encodeHeight); OFF("INIT_DAR_WIDTH", T, darWidth); OFF("INIT_DAR_HEIGHT", T, darHeight);
    OFF("INIT_RATE_NUM", T, frameRateNum); OFF("INIT_RATE_DEN", T, frameRateDen); OFF("INIT_PTD", T, enablePTD); OFF("INIT_CONFIG", T, encodeConfig);
    OFF("INIT_TUNING", T, tuningInfo); NUM("TUNING_ULTRA_LOW_LATENCY", NV_ENC_TUNING_INFO_ULTRA_LOW_LATENCY);
#undef T
#define T NV_ENC_RECONFIGURE_PARAMS
    SIZE("RECONFIG", T); NUM("RECONFIG_VER", NV_ENC_RECONFIGURE_PARAMS_VER); OFF("RECONFIG_INIT", T, reInitEncodeParams);
#undef T
#define T NV_ENC_CREATE_BITSTREAM_BUFFER
    SIZE("BITS", T); NUM("BITS_VER", NV_ENC_CREATE_BITSTREAM_BUFFER_VER); OFF("BITS_BUFFER", T, bitstreamBuffer);
#undef T
#define T NV_ENC_REGISTER_RESOURCE
    SIZE("REG", T); NUM("REG_VER", NV_ENC_REGISTER_RESOURCE_VER); OFF("REG_WIDTH", T, width); OFF("REG_HEIGHT", T, height); OFF("REG_RESOURCE", T, resourceToRegister);
    OFF("REG_REGISTERED", T, registeredResource); OFF("REG_FORMAT", T, bufferFormat); NUM("FORMAT_ARGB", NV_ENC_BUFFER_FORMAT_ARGB);
#undef T
#define T NV_ENC_MAP_INPUT_RESOURCE
    SIZE("MAP", T); NUM("MAP_VER", NV_ENC_MAP_INPUT_RESOURCE_VER); OFF("MAP_REGISTERED", T, registeredResource); OFF("MAP_MAPPED", T, mappedResource); OFF("MAP_FORMAT", T, mappedBufferFmt);
#undef T
#define T NV_ENC_PIC_PARAMS
    SIZE("PIC", T); NUM("PIC_VER", NV_ENC_PIC_PARAMS_VER); OFF("PIC_WIDTH", T, inputWidth); OFF("PIC_HEIGHT", T, inputHeight); OFF("PIC_PITCH", T, inputPitch);
    OFF("PIC_FLAGS", T, encodePicFlags); OFF("PIC_INDEX", T, frameIdx); OFF("PIC_TIME", T, inputTimeStamp); OFF("PIC_INPUT", T, inputBuffer);
    OFF("PIC_OUTPUT", T, outputBitstream); OFF("PIC_FORMAT", T, bufferFmt); OFF("PIC_STRUCT", T, pictureStruct);
    NUM("FLAG_IDR", NV_ENC_PIC_FLAG_FORCEIDR); NUM("FLAG_HEADERS", NV_ENC_PIC_FLAG_OUTPUT_SPSPPS); NUM("FLAG_EOS", NV_ENC_PIC_FLAG_EOS);
    NUM("STRUCT_FRAME", NV_ENC_PIC_STRUCT_FRAME);
#undef T
#define T NV_ENC_LOCK_BITSTREAM
    SIZE("LOCK", T); NUM("LOCK_VER", NV_ENC_LOCK_BITSTREAM_VER); OFF("LOCK_OUTPUT", T, outputBitstream); OFF("LOCK_LEN", T, bitstreamSizeInBytes);
    OFF("LOCK_DATA", T, bitstreamBufferPtr); OFF("LOCK_TYPE", T, pictureType); OFF("LOCK_QP", T, frameAvgQP);
    NUM("TYPE_IDR", NV_ENC_PIC_TYPE_IDR); NUM("RC_CBR", NV_ENC_PARAMS_RC_CBR); NUM("INFINITE", NVENC_INFINITE_GOPLENGTH);
}
// An INPUT as Windows' own compiler lays it out, in 8-byte words. The tests compare ours with it.
static void sample(const char *n, const INPUT *in) {
    const unsigned long long *w = (const void *)in;
    printf("priv const %s: [u64; %zu] = [", n, sizeof *in / 8);
    for (size_t i = 0; i < sizeof *in / 8; i++) printf("%s0x%016llx", i ? ", " : "", w[i]);
    printf("]\n");
}
static void input(void) {
    static INPUT key, mouse;
    HEAD("bloodmoon.win.input", "the Windows SDK's headers");
    SIZE("INPUT", INPUT); OFF("INPUT_KIND", INPUT, type); NUM("KIND_MOUSE", INPUT_MOUSE); NUM("KIND_KEY", INPUT_KEYBOARD);
    OFF("KEY_VIRTUAL", INPUT, ki.wVk); OFF("KEY_SCAN", INPUT, ki.wScan); OFF("KEY_FLAGS", INPUT, ki.dwFlags);
    OFF("MOUSE_X", INPUT, mi.dx); OFF("MOUSE_Y", INPUT, mi.dy); OFF("MOUSE_DATA", INPUT, mi.mouseData); OFF("MOUSE_FLAGS", INPUT, mi.dwFlags);
    NUM("EXTENDED", KEYEVENTF_EXTENDEDKEY); NUM("UP", KEYEVENTF_KEYUP); NUM("UNICODE", KEYEVENTF_UNICODE); NUM("SCANCODE", KEYEVENTF_SCANCODE);
    NUM("MOVE", MOUSEEVENTF_MOVE); NUM("ABSOLUTE", MOUSEEVENTF_ABSOLUTE); NUM("VIRTUAL_DESK", MOUSEEVENTF_VIRTUALDESK);
    NUM("LEFT_DOWN", MOUSEEVENTF_LEFTDOWN); NUM("LEFT_UP", MOUSEEVENTF_LEFTUP); NUM("RIGHT_DOWN", MOUSEEVENTF_RIGHTDOWN); NUM("RIGHT_UP", MOUSEEVENTF_RIGHTUP);
    NUM("MIDDLE_DOWN", MOUSEEVENTF_MIDDLEDOWN); NUM("MIDDLE_UP", MOUSEEVENTF_MIDDLEUP); NUM("X_DOWN", MOUSEEVENTF_XDOWN); NUM("X_UP", MOUSEEVENTF_XUP);
    NUM("X_BACK", XBUTTON1); NUM("X_FORWARD", XBUTTON2); NUM("WHEEL", MOUSEEVENTF_WHEEL); NUM("WHEEL_SIDEWAYS", MOUSEEVENTF_HWHEEL);
    NUM("VK_CAPS", VK_CAPITAL); NUM("SCREEN_WIDE", SM_CXSCREEN); NUM("SCREEN_HIGH", SM_CYSCREEN); NUM("SWAPPED", SM_SWAPBUTTON);
    NUM("DESK_LEFT", SM_XVIRTUALSCREEN); NUM("DESK_TOP", SM_YVIRTUALSCREEN); NUM("DESK_WIDE", SM_CXVIRTUALSCREEN); NUM("DESK_HIGH", SM_CYVIRTUALSCREEN);
    key.type = INPUT_KEYBOARD; key.ki.wVk = 0x1122; key.ki.wScan = 0x3344; key.ki.dwFlags = 0x55667788;
    mouse.type = INPUT_MOUSE; mouse.mi.dx = 0x11223344; mouse.mi.dy = -2; mouse.mi.mouseData = (DWORD)-120; mouse.mi.dwFlags = 0x55667788;
    sample("SAMPLE_KEY", &key); sample("SAMPLE_MOUSE", &mouse);
}
int main(int n, char **a) { if (n == 2 && !strcmp(a[1], "capture")) capture(); else if (n == 2 && !strcmp(a[1], "encode")) encode(); else if (n == 2 && !strcmp(a[1], "input")) input(); else return 2; return 0; }
