// Run from MiniEngine/: 
// dxc -T as_6_5 -E main -Fh "Build\x64\Debug\Output\Model\CompiledShaders\MeshletAS.h" -Vn g_pMeshletAS "Model\Shaders\MeshletAS.hlsl"

#include "MeshletCommon.hlsli"
#include "../MeshletConfig.h"


groupshared ASPayload payload;

bool IsVisible(uint id)
{
    return true;
}

// https://github.com/microsoft/DirectX-Graphics-Samples/blob/master/Samples/Desktop/D3D12MeshShaders/src/MeshletCull/MeshletAS.hlsl
[numthreads(MESHLET_BATCH_SIZE, 1, 1)]
void main(uint3 groupID: SV_GroupID, uint3 threadID:SV_GroupThreadID)
{
    uint meshletID = groupID.x * MESHLET_BATCH_SIZE + threadID.x;
    bool visible = meshletID < meshletCount && IsVisible(meshletID);
    
    uint slot = WavePrefixCountBits(visible);
    
    if(visible)
        payload.meshletIDs[slot] = groupID.x * MESHLET_BATCH_SIZE  + threadID.x;

    uint count = WaveActiveCountBits(visible);
    
    // Launches count mesh shaders for count visible meshlets
    DispatchMesh(count, 1, 1, payload);
}