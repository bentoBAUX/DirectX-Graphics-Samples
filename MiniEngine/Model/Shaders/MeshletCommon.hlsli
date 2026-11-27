#ifndef MESHLET_COMMON_HLSLI
#define MESHLET_COMMON_HLSLI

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

cbuffer MeshConstants : register(b2)
{
    float4x4 WorldMatrix;
    float3x3 WorldIT;
};

cbuffer GlobalConstants : register(b1)
{
    float4x4 ViewProjMatrix;
    float4x4 SunShadowMatrix;
    float3 ViewerPos;
    float3 SunDirection;
    float3 SunIntensity;
};

ByteAddressBuffer Geometry : register(t21);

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