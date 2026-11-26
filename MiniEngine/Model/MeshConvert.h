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
// Author:  James Stanard
//

#pragma once
#include <meshoptimizer.h>
#include "glTF.h"
#include "../Core/Math/BoundingSphere.h"
#include "../Core/Math/BoundingBox.h"

#include <cstdint>
#include <string>

namespace Renderer
{
    using namespace Math;

    struct MeshletsData {
        std::vector<meshopt_Meshlet> meshlets;
        std::vector<unsigned int> vertices;
        std::vector<unsigned char> triangles;
        std::vector<meshopt_Bounds> bounds;
    };

    struct Primitive
    {
        BoundingSphere m_BoundsLS;  // local space bounds
        BoundingSphere m_BoundsOS;  // object space bounds
        AxisAlignedBox m_BBoxLS;       // local space AABB
        AxisAlignedBox m_BBoxOS;       // object space AABB
        Utility::ByteArray VB;
        Utility::ByteArray IB;  // IB is a shared pointer to a vector of unsigned chars. Each element is 1B
        Utility::ByteArray DepthVB;
        uint32_t primCount; // Indices count
        union
        {
            uint32_t hash;
            struct {
                uint32_t psoFlags : 16;
                uint32_t index32 : 1;
                uint32_t materialIdx : 15;
            };
        };
        uint16_t vertexStride;
        MeshletsData meshletsData;
    };
}

void OptimizeMesh( Renderer::Primitive& outPrim, const glTF::Primitive& inPrim, const Math::Matrix4& localToObject );