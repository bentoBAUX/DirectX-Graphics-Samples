#include "pch.h"
#include "HiZ.h"
#include "CommandContext.h"
#include "BufferManager.h"
#include "CompiledShaders/CopyDepthCS.h"
#include "CompiledShaders/DepthMipmapCS.h"
#include <algorithm>

using namespace Graphics;

namespace {
	RootSignature s_CopyDepthRootSignature;
	RootSignature s_DepthMipmapRootSignature;
	ComputePSO s_CopyDepthPSO(L"Hi-Z: Copy Depth");
	ComputePSO s_DepthMipmapPSO(L"Hi-Z: Depth Mipmap");
}

void HiZ::Initialize() {
	// Copy Depth Root Signature setup
	s_CopyDepthRootSignature.Reset(2, 0);
	s_CopyDepthRootSignature[0].InitAsDescriptorRange(D3D12_DESCRIPTOR_RANGE_TYPE_SRV, 0, 1);
	s_CopyDepthRootSignature[1].InitAsDescriptorRange(D3D12_DESCRIPTOR_RANGE_TYPE_UAV, 0, 1);
	s_CopyDepthRootSignature.Finalize(L"Hi-Z Depth Copy Root Signature");

	s_CopyDepthPSO.SetRootSignature(s_CopyDepthRootSignature);
	s_CopyDepthPSO.SetComputeShader(g_pCopyDepthCS, sizeof(g_pCopyDepthCS));
	s_CopyDepthPSO.Finalize();

	// Mipmap Depth Root Signature setup
	s_DepthMipmapRootSignature.Reset(2, 0);
	s_DepthMipmapRootSignature[0].InitAsDescriptorRange(D3D12_DESCRIPTOR_RANGE_TYPE_UAV, 0, 1);
	s_DepthMipmapRootSignature[1].InitAsDescriptorRange(D3D12_DESCRIPTOR_RANGE_TYPE_UAV, 1, 1);
	s_DepthMipmapRootSignature.Finalize(L"Hi-Z Depth Mipmap Root Signature");

	s_DepthMipmapPSO.SetRootSignature(s_DepthMipmapRootSignature);
	s_DepthMipmapPSO.SetComputeShader(g_pDepthMipmapCS, sizeof(g_pDepthMipmapCS));
	s_DepthMipmapPSO.Finalize();
}

void HiZ::Generate(ComputeContext& context) {
	// Copying Depth Texture into Mipmap 0
	context.SetRootSignature(s_CopyDepthRootSignature);
	context.TransitionResource(g_SceneDepthBuffer, D3D12_RESOURCE_STATE_NON_PIXEL_SHADER_RESOURCE);
	context.TransitionResource(g_HiZBuffer, D3D12_RESOURCE_STATE_UNORDERED_ACCESS);
	context.SetDynamicDescriptor(0, 0, g_SceneDepthBuffer.GetDepthSRV());
	context.SetDynamicDescriptor(1, 0, g_HiZBuffer.GetUAV());
	context.SetPipelineState(s_CopyDepthPSO);
	context.Dispatch2D(g_HiZBuffer.GetWidth(), g_HiZBuffer.GetHeight(), 16, 16);

	// MSP TODO: We can clear depth buffer to solve black silhouttes but thats not a problem.

	// Generate successive mip levels starting from mip 0,
	// using each level as the input for the next reduction.
	context.SetRootSignature(s_DepthMipmapRootSignature);
	context.TransitionResource(g_HiZBuffer, D3D12_RESOURCE_STATE_UNORDERED_ACCESS);
	context.SetPipelineState(s_DepthMipmapPSO);
	uint32_t mipCount = g_HiZBuffer.GetResource()->GetDesc().MipLevels;
	for (int mip = 1; mip < mipCount; mip++) {
		context.InsertUAVBarrier(g_HiZBuffer); // Ensure complete writing each iteration.
		context.SetDynamicDescriptor(0, 0, g_HiZBuffer.GetUAV(mip - 1));
		context.SetDynamicDescriptor(1, 0, g_HiZBuffer.GetUAV(mip));

		uint32_t width = std::max(1u, g_HiZBuffer.GetWidth() >> mip);
		uint32_t height = std::max(1u, g_HiZBuffer.GetHeight() >> mip);

		context.Dispatch2D(width, height, 16, 16);
	}
	// Prepare it for AS reading
	context.TransitionResource(g_HiZBuffer, D3D12_RESOURCE_STATE_NON_PIXEL_SHADER_RESOURCE);
}