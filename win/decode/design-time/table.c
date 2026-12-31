// Design-time only, never shipped: prints win/decode/table.blood from Microsoft's own headers, because Blood doesn't check
// layouts against C. Run it on Windows: win\decode\design-time\table.cmd
#define COBJMACROS
#define CINTERFACE
#define INITGUID
#include <windows.h>
#include <stddef.h>
#include <stdio.h>
#include <d3d11_4.h>
#include <dxgi1_6.h>
#include <dxva.h>
#define SZ(N,T) printf("pub const SIZE_%s: u64 = %zu\n", N, sizeof(T))
#define AT(N,T,f) printf("pub const %s: u64 = %zu\n", N, offsetof(T,f))
#define SLOT(N,I,m) printf("pub const %s: u64 = %zu\n", N, offsetof(I##Vtbl,m)/8)
#define NUM(x) printf("pub const %s: u32 = %u\n", #x, (unsigned)(x))
static void id(const char*n,const GUID*g){const unsigned long long*p=(const void*)g;printf("pub const %s: Guid = Guid { low: 0x%016llx, high: 0x%016llx }\n",n,p[0],p[1]);}
int main(void){
 puts("/// Made by design-time/table.c from Windows SDK headers. Don't edit it: run design-time\\table.cmd again.");
 puts("/// Method numbers of COM objects (`M_`), places of fields in bytes (`P_`), sizes, numbers and IDs.");
 puts("namespace bloodmoon.win.decode\n");
 SLOT("M_QUERY",IUnknown,QueryInterface);SLOT("M_ADD_REF",IUnknown,AddRef);SLOT("M_RELEASE",IUnknown,Release);
 SLOT("M_FACTORY_ADAPTERS",IDXGIFactory1,EnumAdapters1);SLOT("M_FACTORY_WINDOW_CHAIN",IDXGIFactory2,CreateSwapChainForHwnd);
 SLOT("M_FACTORY_ASSOCIATE",IDXGIFactory2,MakeWindowAssociation);SLOT("M_FACTORY_FEATURE",IDXGIFactory5,CheckFeatureSupport);
 SLOT("M_ADAPTER_DESC",IDXGIAdapter1,GetDesc1);
 SLOT("M_CHAIN_PRESENT",IDXGISwapChain1,Present);SLOT("M_CHAIN_BUFFER",IDXGISwapChain1,GetBuffer);SLOT("M_CHAIN_RESIZE",IDXGISwapChain1,ResizeBuffers);
 SLOT("M_DEVICE_LATENCY",IDXGIDevice1,SetMaximumFrameLatency);
 SLOT("M_BUFFER",ID3D11Device,CreateBuffer);SLOT("M_TEXTURE",ID3D11Device,CreateTexture2D);SLOT("M_SHADER_VIEW",ID3D11Device,CreateShaderResourceView);
 SLOT("M_TARGET_VIEW",ID3D11Device,CreateRenderTargetView);SLOT("M_VERTEX_SHADER",ID3D11Device,CreateVertexShader);SLOT("M_PIXEL_SHADER",ID3D11Device,CreatePixelShader);
 SLOT("M_SAMPLER",ID3D11Device,CreateSamplerState);SLOT("M_MAKE_QUERY",ID3D11Device,CreateQuery);SLOT("M_FORMAT_SUPPORT",ID3D11Device,CheckFormatSupport);
 SLOT("M_REMOVED_REASON",ID3D11Device,GetDeviceRemovedReason);
 SLOT("M_PS_VIEWS",ID3D11DeviceContext,PSSetShaderResources);SLOT("M_PS_SET",ID3D11DeviceContext,PSSetShader);SLOT("M_PS_SAMPLERS",ID3D11DeviceContext,PSSetSamplers);
 SLOT("M_VS_SET",ID3D11DeviceContext,VSSetShader);SLOT("M_DRAW",ID3D11DeviceContext,Draw);SLOT("M_MAP",ID3D11DeviceContext,Map);SLOT("M_UNMAP",ID3D11DeviceContext,Unmap);
 SLOT("M_PS_CONSTANTS",ID3D11DeviceContext,PSSetConstantBuffers);SLOT("M_TOPOLOGY",ID3D11DeviceContext,IASetPrimitiveTopology);
 SLOT("M_END",ID3D11DeviceContext,End);SLOT("M_GET_DATA",ID3D11DeviceContext,GetData);SLOT("M_TARGETS",ID3D11DeviceContext,OMSetRenderTargets);
 SLOT("M_VIEWPORTS",ID3D11DeviceContext,RSSetViewports);SLOT("M_COPY_PART",ID3D11DeviceContext,CopySubresourceRegion);SLOT("M_UPDATE",ID3D11DeviceContext,UpdateSubresource);
 SLOT("M_CLEAR_STATE",ID3D11DeviceContext,ClearState);SLOT("M_FLUSH",ID3D11DeviceContext,Flush);SLOT("M_CLEAR_TARGET",ID3D11DeviceContext,ClearRenderTargetView);
 SLOT("M_TEXTURE_DESC",ID3D11Texture2D,GetDesc);SLOT("M_BLOB_POINTER",ID3D10Blob,GetBufferPointer);SLOT("M_BLOB_SIZE",ID3D10Blob,GetBufferSize);
 SLOT("M_MAKE_DECODER",ID3D11VideoDevice,CreateVideoDecoder);SLOT("M_OUTPUT_VIEW",ID3D11VideoDevice,CreateVideoDecoderOutputView);
 SLOT("M_PROFILE_COUNT",ID3D11VideoDevice,GetVideoDecoderProfileCount);SLOT("M_PROFILE",ID3D11VideoDevice,GetVideoDecoderProfile);
 SLOT("M_PROFILE_FORMAT",ID3D11VideoDevice,CheckVideoDecoderFormat);SLOT("M_CONFIG_COUNT",ID3D11VideoDevice,GetVideoDecoderConfigCount);SLOT("M_CONFIG",ID3D11VideoDevice,GetVideoDecoderConfig);
 SLOT("M_GET_BUFFER",ID3D11VideoContext,GetDecoderBuffer);SLOT("M_RELEASE_BUFFER",ID3D11VideoContext,ReleaseDecoderBuffer);
 SLOT("M_BEGIN_FRAME",ID3D11VideoContext,DecoderBeginFrame);SLOT("M_END_FRAME",ID3D11VideoContext,DecoderEndFrame);SLOT("M_SUBMIT",ID3D11VideoContext,SubmitDecoderBuffers);
 puts("");
 SZ("ADAPTER",DXGI_ADAPTER_DESC1);AT("P_ADAPTER_VENDOR",DXGI_ADAPTER_DESC1,VendorId);
#define T(N,f) AT("P_TEX_" N,D3D11_TEXTURE2D_DESC,f)
 SZ("TEX",D3D11_TEXTURE2D_DESC);T("WIDTH",Width);T("HEIGHT",Height);T("MIPS",MipLevels);T("SLICES",ArraySize);T("FORMAT",Format);T("SAMPLES",SampleDesc.Count);T("USAGE",Usage);T("BIND",BindFlags);T("CPU",CPUAccessFlags);
#define B(N,f) AT("P_BUF_" N,D3D11_BUFFER_DESC,f)
 SZ("BUF",D3D11_BUFFER_DESC);B("BYTES",ByteWidth);B("USAGE",Usage);B("BIND",BindFlags);B("CPU",CPUAccessFlags);
#define S(N,f) AT("P_SRV_" N,D3D11_SHADER_RESOURCE_VIEW_DESC,f)
 SZ("SRV",D3D11_SHADER_RESOURCE_VIEW_DESC);S("FORMAT",Format);S("KIND",ViewDimension);S("MIPS",Texture2DArray.MipLevels);S("SLICE",Texture2DArray.FirstArraySlice);S("SLICES",Texture2DArray.ArraySize);
#define M(N,f) AT("P_SAMPLER_" N,D3D11_SAMPLER_DESC,f)
 SZ("SAMPLER",D3D11_SAMPLER_DESC);M("FILTER",Filter);M("U",AddressU);M("V",AddressV);M("W",AddressW);M("COMPARE",ComparisonFunc);M("MAX_LOD",MaxLOD);
 SZ("MAPPED",D3D11_MAPPED_SUBRESOURCE);AT("P_MAPPED_DATA",D3D11_MAPPED_SUBRESOURCE,pData);AT("P_MAPPED_PITCH",D3D11_MAPPED_SUBRESOURCE,RowPitch);
 SZ("VIEWPORT",D3D11_VIEWPORT);AT("P_VIEWPORT_WIDTH",D3D11_VIEWPORT,Width);AT("P_VIEWPORT_HEIGHT",D3D11_VIEWPORT,Height);AT("P_VIEWPORT_FAR",D3D11_VIEWPORT,MaxDepth);
#define H(N,f) AT("P_CHAIN_" N,DXGI_SWAP_CHAIN_DESC1,f)
 SZ("CHAIN",DXGI_SWAP_CHAIN_DESC1);H("FORMAT",Format);H("SAMPLES",SampleDesc.Count);H("USAGE",BufferUsage);H("BUFFERS",BufferCount);H("SCALING",Scaling);H("EFFECT",SwapEffect);H("FLAGS",Flags);
#define D(N,f) AT("P_DECODER_" N,D3D11_VIDEO_DECODER_DESC,f)
 SZ("DECODER",D3D11_VIDEO_DECODER_DESC);D("GUID",Guid);D("WIDTH",SampleWidth);D("HEIGHT",SampleHeight);D("FORMAT",OutputFormat);
 SZ("CONFIG",D3D11_VIDEO_DECODER_CONFIG);AT("P_CONFIG_RAW",D3D11_VIDEO_DECODER_CONFIG,ConfigBitstreamRaw);AT("P_CONFIG_BUFFERS",D3D11_VIDEO_DECODER_CONFIG,ConfigMinRenderTargetBuffCount);
 SZ("OUTPUT",D3D11_VIDEO_DECODER_OUTPUT_VIEW_DESC);AT("P_OUTPUT_GUID",D3D11_VIDEO_DECODER_OUTPUT_VIEW_DESC,DecodeProfile);AT("P_OUTPUT_KIND",D3D11_VIDEO_DECODER_OUTPUT_VIEW_DESC,ViewDimension);AT("P_OUTPUT_SLICE",D3D11_VIDEO_DECODER_OUTPUT_VIEW_DESC,Texture2D.ArraySlice);
 SZ("PART",D3D11_VIDEO_DECODER_BUFFER_DESC);AT("P_PART_TYPE",D3D11_VIDEO_DECODER_BUFFER_DESC,BufferType);AT("P_PART_BYTES",D3D11_VIDEO_DECODER_BUFFER_DESC,DataSize);
 puts("");
#define P(N,f) AT("P_PIC_" N,DXVA_PicParams_HEVC,f)
 SZ("PIC",DXVA_PicParams_HEVC);P("WIDTH",PicWidthInMinCbsY);P("HEIGHT",PicHeightInMinCbsY);P("FORMAT",wFormatAndSequenceInfoFlags);P("CURRENT",CurrPic);
 P("DPB",sps_max_dec_pic_buffering_minus1);P("MIN_CB",log2_min_luma_coding_block_size_minus3);P("DIFF_CB",log2_diff_max_min_luma_coding_block_size);
 P("MIN_TB",log2_min_transform_block_size_minus2);P("DIFF_TB",log2_diff_max_min_transform_block_size);P("DEPTH_INTER",max_transform_hierarchy_depth_inter);P("DEPTH_INTRA",max_transform_hierarchy_depth_intra);
 P("SHORT_SETS",num_short_term_ref_pic_sets);P("LONG_REFS",num_long_term_ref_pics_sps);P("L0",num_ref_idx_l0_default_active_minus1);P("L1",num_ref_idx_l1_default_active_minus1);P("QP",init_qp_minus26);
 P("DELTAS",ucNumDeltaPocsOfRefRpsIdx);P("SET_BITS",wNumBitsForShortTermRPSInSlice);P("TOOLS",dwCodingParamToolFlags);P("SETTINGS",dwCodingSettingPicturePropertyFlags);
 P("CB",pps_cb_qp_offset);P("CR",pps_cr_qp_offset);P("COLUMNS",num_tile_columns_minus1);P("ROWS",num_tile_rows_minus1);P("COLUMN_WIDTHS",column_width_minus1);P("ROW_HEIGHTS",row_height_minus1);
 P("QP_DEPTH",diff_cu_qp_delta_depth);P("BETA",pps_beta_offset_div2);P("TC",pps_tc_offset_div2);P("MERGE",log2_parallel_merge_level_minus2);P("POC",CurrPicOrderCntVal);
 P("REFS",RefPicList);P("REF_POCS",PicOrderCntValList);P("BEFORE",RefPicSetStCurrBefore);P("AFTER",RefPicSetStCurrAfter);P("LONG",RefPicSetLtCurr);P("NUMBER",StatusReportFeedbackNumber);
#define X(N,f) AT("P_EXT_" N,DXVA_PicParams_HEVC_RangeExt,f)
 SZ("PIC_EXT",DXVA_PicParams_HEVC_RangeExt);X("FLAGS",dwRangeExtensionFlags);X("CHROMA_DEPTH",diff_cu_chroma_qp_offset_depth);X("SAO_LUMA",log2_sao_offset_scale_luma);X("SAO_CHROMA",log2_sao_offset_scale_chroma);
 X("SKIP",log2_max_transform_skip_block_size_minus2);X("CB_LIST",cb_qp_offset_list);X("CR_LIST",cr_qp_offset_list);X("LIST_LEN",chroma_qp_offset_list_len_minus1);
 SZ("SLICE",DXVA_Slice_HEVC_Short);AT("P_SLICE_AT",DXVA_Slice_HEVC_Short,BSNALunitDataLocation);AT("P_SLICE_BYTES",DXVA_Slice_HEVC_Short,SliceBytesInBuffer);AT("P_SLICE_CHOP",DXVA_Slice_HEVC_Short,wBadSliceChopping);
 SZ("DATA",D3D11_SUBRESOURCE_DATA);AT("P_DATA_AT",D3D11_SUBRESOURCE_DATA,pSysMem);AT("P_DATA_PITCH",D3D11_SUBRESOURCE_DATA,SysMemPitch);
 SZ("CLASS",WNDCLASSEXW);AT("P_CLASS_STYLE",WNDCLASSEXW,style);AT("P_CLASS_CALL",WNDCLASSEXW,lpfnWndProc);AT("P_CLASS_CURSOR",WNDCLASSEXW,hCursor);AT("P_CLASS_NAME",WNDCLASSEXW,lpszClassName);SZ("MSG",MSG);
 puts("");
 NUM(D3D11_SDK_VERSION);NUM(D3D11_CREATE_DEVICE_BGRA_SUPPORT);NUM(D3D11_CREATE_DEVICE_VIDEO_SUPPORT);NUM(D3D11_BIND_DECODER);NUM(D3D11_BIND_SHADER_RESOURCE);NUM(D3D11_BIND_RENDER_TARGET);NUM(D3D11_BIND_CONSTANT_BUFFER);
 NUM(D3D11_USAGE_STAGING);NUM(D3D11_CPU_ACCESS_READ);NUM(D3D11_MAP_READ);NUM(D3D11_VDOV_DIMENSION_TEXTURE2D);NUM(D3D11_SRV_DIMENSION_TEXTURE2DARRAY);
 NUM(D3D11_FILTER_MIN_MAG_MIP_LINEAR);NUM(D3D11_TEXTURE_ADDRESS_CLAMP);NUM(D3D11_COMPARISON_NEVER);NUM(D3D11_PRIMITIVE_TOPOLOGY_TRIANGLELIST);NUM(D3D11_QUERY_EVENT);
 NUM(D3D11_VIDEO_DECODER_BUFFER_PICTURE_PARAMETERS);NUM(D3D11_VIDEO_DECODER_BUFFER_SLICE_CONTROL);NUM(D3D11_VIDEO_DECODER_BUFFER_BITSTREAM);
 NUM(DXGI_FORMAT_NV12);NUM(DXGI_FORMAT_AYUV);NUM(DXGI_FORMAT_B8G8R8A8_UNORM);NUM(DXGI_FORMAT_R8G8B8A8_UNORM);NUM(DXGI_FORMAT_R8_UNORM);NUM(DXGI_FORMAT_R8G8_UNORM);
 NUM(DXGI_USAGE_RENDER_TARGET_OUTPUT);NUM(DXGI_SWAP_EFFECT_FLIP_DISCARD);NUM(DXGI_SCALING_NONE);NUM(DXGI_SWAP_CHAIN_FLAG_ALLOW_TEARING);NUM(DXGI_PRESENT_ALLOW_TEARING);NUM(DXGI_PRESENT_DO_NOT_WAIT);NUM(DXGI_FEATURE_PRESENT_ALLOW_TEARING);NUM(DXGI_MWA_NO_ALT_ENTER);
 NUM(DXGI_ERROR_WAS_STILL_DRAWING);NUM(DXGI_STATUS_OCCLUDED);NUM(E_PENDING);
 puts("");
 id("ID_FACTORY2",&IID_IDXGIFactory2);id("ID_FACTORY5",&IID_IDXGIFactory5);id("ID_DXGI_DEVICE1",&IID_IDXGIDevice1);id("ID_VIDEO_DEVICE",&IID_ID3D11VideoDevice);id("ID_VIDEO_CONTEXT",&IID_ID3D11VideoContext);id("ID_TEXTURE2D",&IID_ID3D11Texture2D);
 id("PROFILE_HEVC_MAIN",&D3D11_DECODER_PROFILE_HEVC_VLD_MAIN);id("PROFILE_HEVC_MAIN_444",&D3D11_DECODER_PROFILE_HEVC_VLD_MAIN_444);id("PROFILE_HEVC_MAIN10_444",&D3D11_DECODER_PROFILE_HEVC_VLD_MAIN10_444);id("PROFILE_HEVC_MAIN12_444",&D3D11_DECODER_PROFILE_HEVC_VLD_MAIN12_444);
 return 0;}
