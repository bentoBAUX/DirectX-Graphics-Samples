// In MiniEngine/
// dxc -T cs_6_5 -E main -Fh "Build\x64\Debug\Output\Core\CompiledShaders\CopyDepthCS.h" -Vn g_pCopyDepthCS "Core\Shaders\CopyDepthCS.hlsl"

// Read the scene depth buffer through its R32_FLOAT SRV.
Texture2D<float> SceneDepth : register(t0);

// Unlike hardware-managed Hi-Z, our custom depth hierarchy uses R32_FLOAT
// to support shader read/write access through SRVs and UAVs.
RWTexture2D<float> HiZ : register(u0);

[numthreads(16, 16, 1)]
void main(uint3 id : SV_DispatchThreadID)
{
    uint width, height;
    HiZ.GetDimensions(width, height);

    if (id.x >= width || id.y >= height)
        return;

    HiZ[id.xy] = SceneDepth.Load(int3(id.xy, 0));
}