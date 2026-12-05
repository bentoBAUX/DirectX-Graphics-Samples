#ifndef MESHLET_COMMON_HLSLI
#define MESHLET_COMMON_HLSLI

// Specifying where to find each attributes by packing their offsets cuz HLSL auto-fills empty slots.
// c0 : |   c0.x   |   c0.y   |   c0.z   |   c0.w   |  -> c? is 16B, each cell is 4B
// c1 : |   c1.x   |   c1.y   |   c1.z   |   c1.w   |  
// c2 : |   c2.x   |   c2.y   |   c2.z   |   c2.w   |  
// c3 : |   c3.x   |   c3.y   |   c3.z   |   c3.w   |  
cbuffer GlobalConstants : register(b1)
{
    float4x4 ViewProjMatrix : packoffset(c0);
    float4x4 SunShadowMatrix : packoffset(c4);
    float3 CameraPos : packoffset(c8);
    float3 SunDirection : packoffset(c9);
    float3 SunIntensity : packoffset(c10);
    
    float IBLRange : packoffset(c11.x);
    float IBLBias : packoffset(c11.y);
    
    float3 CullingCameraPos : packoffset(c12);
    float4x4 CullingCameraViewMatrix : packoffset(c13);
    float4x4 CullingCameraProjMatrix : packoffset(c17);
};

cbuffer MeshConstants : register(b2)
{
    float4x4 WorldMatrix;
    float3x3 WorldIT;
};

ByteAddressBuffer Geometry : register(t21);

Texture2D<float> HiZ : register(t22);

cbuffer MeshletConstants : register(b22)
{
    uint descriptorOffset;
    uint meshletVertexIndicesOffset;
    uint meshletTriangleIndicesOffset;
    uint meshletBoundsOffset;
    uint vertexBufferOffset;
    uint vertexStride;
    uint meshletCount;
};

struct ASPayload
{
    uint meshletIDs[32];
};

struct MSOutput
{
    float4 positionCS : SV_POSITION;
    float3 normal : NORMAL;
#ifndef NO_TANGENT_FRAME
    float4 tangent : TANGENT;
#endif
    float2 uv0 : TEXCOORD0;
#ifndef NO_SECOND_UV
    float2 uv1 : TEXCOORD1;
#endif
    float3 positionWS : TEXCOORD2;
    float3 sunShadowCoord : TEXCOORD3;
    nointerpolation uint id : TEXCOORD4;
};
#endif