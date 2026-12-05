//
// Copyright (c) Microsoft. All rights reserved.
// This code is licensed under the MIT License (MIT).
// THIS CODE IS PROVIDED *AS IS* WITHOUT WARRANTY OF
// ANY KIND, EITHER EXPRESS OR IMPLIED, INCLUDING ANY
// IMPLIED WARRANTIES OF FITNESS FOR A PARTICULAR
// PURPOSE, MERCHANTABILITY, OR NON-INFRINGEMENT.
//
// Developed by Minigraph
//
// Author:   James Stanard
//

#pragma once

#include "../Core/Math/Matrix3.h"
#include "../Core/Math/Matrix4.h"
#include <cstdint>
#include <cstddef>

__declspec(align(256)) struct MeshConstants
{
	Math::Matrix4 World;         // Object to world
	Math::Matrix3 WorldIT;       // Object normal to world normal
};

// The order of textures for PBR materials
enum { kBaseColor, kMetallicRoughness, kOcclusion, kEmissive, kNormal, kNumTextures };

__declspec(align(256)) struct MaterialConstants
{
	float baseColorFactor[4]; // default=[1,1,1,1]
	float emissiveFactor[3]; // default=[0,0,0]
	float normalTextureScale; // default=1
	float metallicFactor; // default=1
	float roughnessFactor; // default=1
	union
	{
		uint32_t flags;
		struct
		{
			// UV0 or UV1 for each texture
			uint32_t baseColorUV : 1;
			uint32_t metallicRoughnessUV : 1;
			uint32_t occlusionUV : 1;
			uint32_t emissiveUV : 1;
			uint32_t normalUV : 1;

			// Three special modes
			uint32_t twoSided : 1;
			uint32_t alphaTest : 1;
			uint32_t alphaBlend : 1;

			uint32_t _pad : 8;

			uint32_t alphaRef : 16; // half float
		};
	};
};

__declspec(align(256)) struct GlobalConstants
{
	Math::Matrix4 ViewProjMatrix;
	Math::Matrix4 SunShadowMatrix;
	Math::Vector3 CameraPos;
	Math::Vector3 SunDirection;
	Math::Vector3 SunIntensity;
	float IBLRange = 0.0f;
	float IBLBias = 0.0f;

	Math::Vector3 CullingCameraPos;
	Math::Matrix4 CullingCameraViewMatrix;
	Math::Matrix4 CullingCameraProjMatrix;
};

// Verify memory layout at compile time.
static_assert(
	sizeof(Math::Vector3) == 16,
	"Vector3 size mismatch"
	);

static_assert(
	offsetof(GlobalConstants, CullingCameraPos) == 192,
	"CullingCameraPos memory offset mismatch"
	);

static_assert(
	offsetof(GlobalConstants, CullingCameraViewMatrix) == 208,"CullingCameraViewMatrix memory offset mismatch");

static_assert(
	offsetof(GlobalConstants, CullingCameraProjMatrix) == 272,"CullingCameraProjMatrix memory offset mismatch");
