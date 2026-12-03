// In MiniEngine/
// dxc -T cs_6_5 -E main -Fh "Build\x64\Debug\Output\Core\CompiledShaders\DepthMipmapCS.h" -Vn g_pDepthMipmapCS "Core\Shaders\DepthMipmapCS.hlsl"

// Input resources
Texture2D<float> Input : register(t0);

// Output resources
RWTexture2D<float> Output : register(u0);

[numthreads(16, 16, 1)]
void main(uint3 dispatchThreadID : SV_DispatchThreadID)
{
    // Obtain output texture dimensions.
    uint width, height;
    Output.GetDimensions(width, height);

    // Prevent out-of-bounds access.
    if (dispatchThreadID.x >= width ||
        dispatchThreadID.y >= height)
        return;

    // Perform computation.
    // TODO

    // Write result to output resource.
    // TODO
}