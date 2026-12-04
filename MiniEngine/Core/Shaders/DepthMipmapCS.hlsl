// In MiniEngine/
// dxc -T cs_6_5 -E main -Fh "Build\x64\Debug\Output\Core\CompiledShaders\DepthMipmapCS.h" -Vn g_pDepthMipmapCS "Core\Shaders\DepthMipmapCS.hlsl"
// Notes: Texture sizes are already taken care of by D3D12 in PixelBuffer::CreateTextureResource(), we just need to read from / write to them here.

// Input resources
RWTexture2D<float> Input : register(u0);

// Output resources
RWTexture2D<float> Output : register(u1);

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

    // Sampling window depends on the input's dimensions
    // Even width, even height:	2 × 2
    // Odd width, even height:	3 × 2
    // Even width, odd height:	2 × 3
    // Odd width, odd height:	3 × 3
    // For convenience, the origin of the window is the left corner.
    
    uint inputWidth, inputHeight;
    Input.GetDimensions(inputWidth, inputHeight);
    uint2 window = uint2(min(inputWidth, inputWidth % 2 == 0 ? 2u : 3u), min(inputHeight, inputHeight % 2 == 0 ? 2u : 3u));
    uint2 windowOrigin = dispatchThreadID.xy * 2;
    uint2 coord = int2(dispatchThreadID.xy) * 2;
    float minDepth = 1.0f;
    
    for (int column = 0; column < window.x; column++)
    {
        for (int row = 0; row < window.y; row++)
        {
            float candidate = Input[coord + int2(column, row)];
            if (candidate <= minDepth)
            {
                minDepth = candidate;
            }
        }
    }

    // Standard mipmap generation averages the four neighbouring texel values.
    // Averaging depth values can introduce artificial depths that do not
    // correspond to actual surfaces, potentially causing incorrect occlusion.
    // Since MiniEngine uses reversed-Z, we take the minimum depth value instead,
    // preserving the furthest depth within the region for conservative occlusion culling.
    Output[dispatchThreadID.xy] = minDepth;
}