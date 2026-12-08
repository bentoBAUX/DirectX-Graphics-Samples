// Run from MiniEngine/: 
// dxc -T as_6_5 -E main -Fh "Build\x64\Debug\Output\Model\CompiledShaders\MeshletAS.h" -Vn g_pMeshletAS "Model\Shaders\MeshletAS.hlsl"

#include "MeshletCommon.hlsli"
#include "../MeshletConfig.h"

groupshared ASPayload payload;

struct meshopt_Bounds
{
    float3 center;
    float radius;
    
    float3 cone_apex;
    float3 cone_axis;
    float cone_cutoff;
    
    uint packed_cone;
};


meshopt_Bounds LoadMeshletBounds(uint id)
{
    uint location = meshletBoundsOffset + id * 48;
    float4 center = asfloat(Geometry.Load4(location));
    float4 cone_apex_and_axis_x = asfloat(Geometry.Load4(location + 16));
    uint4 cone_axis_xy_and_cutoff_packed = Geometry.Load4(location + 32);
    
    meshopt_Bounds bounds;
    bounds.center = center.xyz;
    bounds.radius = center.w;
    bounds.cone_apex = cone_apex_and_axis_x.xyz;
    bounds.cone_axis = float3(cone_apex_and_axis_x.w, asfloat(cone_axis_xy_and_cutoff_packed.xy));
    bounds.cone_cutoff = asfloat(cone_axis_xy_and_cutoff_packed.z);
    bounds.packed_cone = cone_axis_xy_and_cutoff_packed.w;

    return bounds;
}

// =================
// Occlusion Culling
// =================
// We use the meshlet's bounding sphere to decide if it gets culled or not.
// Before we transform the bounding sphere into screen space, we transform it into view space:
//                              C_view = V * M * C_object
// Where V and M are the World-View and Object-World matrices.
// MiniEngine looks along the negative Z-axis, the closest point to the camera is hence:
//              p_nearest = (C_view.x, C_view.y, C_view.z + bounds.radius, 1)
// We can then transform p_nearest into clip space using the projection matrix P:
//                              p_clip = P * p_nearest
// Then obtain the normalised device coordinates:
//      p_NDC = (p_clip.x / p_clip.w, p_clip.y / p_clip.w, p_clip.z / p_clip.w)
// p_NDC.z is the value we use to compare depth
//
// To determine the Hi-Z's mip level easily, we construct a cube around the sphere of sides 2r and project every corner.
// We then find min(x), max(x), min(y), max(y) to estimate how big the projected meshlet is and choose an appropriate mip level.
bool OcclusionCulling(meshopt_Bounds bounds)
{
    float4 C_view = mul(CullingCameraViewMatrix, mul(WorldMatrix, float4(bounds.center, 1)));
    float scale = length(mul(WorldMatrix, float4(1, 0, 0, 0)).xyz);
    float radius = bounds.radius * scale;
    float4 p_nearest = float4(C_view.xy, C_view.z + radius, 1);
    
    float4 p_clip = mul(CullingCameraProjMatrix, p_nearest);
   
    // Skip occlusion culling if the sphere intersects the near plane.
    if (p_clip.w <= 0.0f || p_clip.z >= p_clip.w)
        return true;
    
    float3 p_NDC = p_clip.xyz / p_clip.w;
    float nearestDepth = p_NDC.z;
    
    float2 ndcMin = float2(1e30f, 1e30f);
    float2 ndcMax = float2(-1e30f, -1e30f);

    // Generate corners of the bounding cube and find the extrema x and y
    for (int x = -1; x <= 1; x += 2)
    {
        for (int y = -1; y <= 1; y += 2)
        {
            for (int z = -1; z <= 1; z += 2)
            {
                float3 corner = C_view.xyz
                          + radius * float3(x, y, z);

                float4 cornerCS = mul(CullingCameraProjMatrix,
                                  float4(corner, 1.0f));

                float2 cornerNDC = cornerCS.xy / cornerCS.w;

                ndcMin = min(ndcMin, cornerNDC);
                ndcMax = max(ndcMax, cornerNDC);
            }
        }
    }
    
    // Turn NDC into UV for resolution-independent value access
    float2 uvMin = float2((ndcMin.x + 1.0f) * 0.5f,(1.0f - ndcMax.y) * 0.5f);

    float2 uvMax = float2((ndcMax.x + 1.0f) * 0.5f,(1.0f - ndcMin.y) * 0.5f);

    // Meshlet lies entirely outside the Hi-Z camera's viewport.
    if (any(uvMax <= 0.0f) || any(uvMin >= 1.0f))
            return true;

    // Restrict the rectangle to the viewport.
    uvMin = saturate(uvMin);
    uvMax = saturate(uvMax);
    
    // Get mip level
    uint W, H, mipCount;
    HiZ.GetDimensions(0, W, H, mipCount);

    float2 sizeInPixels = (uvMax - uvMin) * float2(W, H);
    float maxDimension = max(sizeInPixels.x, sizeInPixels.y);

    uint mip = (uint) floor(log2(max(1.0f, maxDimension))); // floor() chooses a finer mip than what we need
    mip = min(mip, mipCount - 1);
    
    // Compare
    float minDepth = 1.0f;
    const float epsilon = 1e-5f;
    uint mipWidth, mipHeight;
    HiZ.GetDimensions(mip, mipWidth, mipHeight, mipCount);
    int2 texelMin = int2(floor(uvMin * float2(mipWidth, mipHeight)));
    int2 texelMax = int2(floor(uvMax * float2(mipWidth, mipHeight)));
    int2 lastTexel = int2(mipWidth, mipHeight) - 1;
    texelMin = clamp(texelMin, int2(0, 0), lastTexel);
    texelMax = clamp(texelMax, int2(0, 0), lastTexel);
    
    for (int y = texelMin.y; y <= texelMax.y; y++)
    {
        for (int x = texelMin.x; x <= texelMax.x; x++)
        {
            float depth = HiZ.Load(int3(x, y, mip));
            minDepth = min(minDepth, depth);
        }
    }

    // Reversed-Z occlusion test.
    if (nearestDepth < minDepth)
        return false;
    
    return true;
}

bool NormalConeCulling(meshopt_Bounds bounds)
{
    float3 apexWS = mul(WorldMatrix, float4(bounds.cone_apex, 1.0f)).xyz;

    float3 axisWS = normalize(mul(WorldMatrix, float4(bounds.cone_axis, 0.0f)).xyz);

    if (dot(normalize(apexWS - CullingCameraPos), axisWS) >= bounds.cone_cutoff)
        return false;
    return true;
}

bool IsVisible(uint id)
{
    meshopt_Bounds bounds = LoadMeshletBounds(id);

    // Normal Cone Culling
    if (!NormalConeCulling(bounds))
       return false;
    
    if(!OcclusionCulling(bounds))
        return false;
    return true;
}

// https://github.com/microsoft/DirectX-Graphics-Samples/blob/master/Samples/Desktop/D3D12MeshShaders/src/MeshletCull/MeshletAS.hlsl
[numthreads(MESHLET_BATCH_SIZE, 1, 1)]
void main(uint3 groupID : SV_GroupID, uint3 threadID : SV_GroupThreadID)
{
    uint meshletID = groupID.x * MESHLET_BATCH_SIZE + threadID.x;
    bool visible = meshletID < meshletCount && IsVisible(meshletID);
    
    uint slot = WavePrefixCountBits(visible);
    
    if (visible)
        payload.meshletIDs[slot] = groupID.x * MESHLET_BATCH_SIZE + threadID.x;

        
    uint count = WaveActiveCountBits(visible);
    
    DispatchMesh(count, 1, 1, payload);
}