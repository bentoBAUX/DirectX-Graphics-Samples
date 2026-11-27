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

bool IsVisible(uint id)
{
    meshopt_Bounds bounds = LoadMeshletBounds(id);
    
    // Frustum Culling
    if (dot(normalize(bounds.cone_apex - CullingCameraPos), bounds.cone_axis) >= bounds.cone_cutoff)
        return false;
   
    return true;
}

// https://github.com/microsoft/DirectX-Graphics-Samples/blob/master/Samples/Desktop/D3D12MeshShaders/src/MeshletCull/MeshletAS.hlsl
[numthreads(MESHLET_BATCH_SIZE, 1, 1)]
void main(uint3 groupID: SV_GroupID, uint3 threadID:SV_GroupThreadID)
{
    uint meshletID = groupID.x * MESHLET_BATCH_SIZE + threadID.x;
    bool visible = meshletID < meshletCount && IsVisible(meshletID);
    
    uint slot = WavePrefixCountBits(visible);
    
    if (visible)
        payload.meshletIDs[slot] = groupID.x * MESHLET_BATCH_SIZE + threadID.x;

        
    uint count = WaveActiveCountBits(visible);
    
    DispatchMesh(count, 1, 1, payload);
}