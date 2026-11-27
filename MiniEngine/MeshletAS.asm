;
; Note: shader requires additional functionality:
;       Wave level operations
;
;
; Input signature:
;
; Name                 Index   Mask Register SysValue  Format   Used
; -------------------- ----- ------ -------- -------- ------- ------
; no parameters
;
; Output signature:
;
; Name                 Index   Mask Register SysValue  Format   Used
; -------------------- ----- ------ -------- -------- ------- ------
; no parameters
; shader hash: 0309dc9721ddf74a32e738a534927c94
;
; Pipeline Runtime Information: 
;
;PSVRuntimeInfo:
; Amplification Shader
; NumThreads=(32,1,1)
; MinimumExpectedWaveLaneCount: 0
; MaximumExpectedWaveLaneCount: 4294967295
; UsesViewID: false
; SigInputElements: 0
; SigOutputElements: 0
; SigPatchConstOrPrimElements: 0
; SigInputVectors: 0
; SigOutputVectors[0]: 0
; SigOutputVectors[1]: 0
; SigOutputVectors[2]: 0
; SigOutputVectors[3]: 0
; EntryFunctionName: main
;
;
; Buffer Definitions:
;
; cbuffer MeshletConstants
; {
;
;   struct MeshletConstants
;   {
;
;       uint descriptorOffset;                        ; Offset:    0
;       uint meshletVertexIndicesOffset;              ; Offset:    4
;       uint meshletTriangleIndicesOffset;            ; Offset:    8
;       uint meshletBoundsOffset;                     ; Offset:   12
;       uint vertexBufferOffset;                      ; Offset:   16
;       uint vertexStride;                            ; Offset:   20
;       uint meshletCount;                            ; Offset:   24
;   
;   } MeshletConstants;                               ; Offset:    0 Size:    28
;
; }
;
; cbuffer GlobalConstants
; {
;
;   struct hostlayout.GlobalConstants
;   {
;
;       column_major float4x4 ViewProjMatrix;         ; Offset:  208
;       column_major float4x4 SunShadowMatrix;        ; Offset:  272
;       float3 CameraPos;                             ; Offset:  336
;       float3 SunDirection;                          ; Offset:  352
;       float3 SunIntensity;                          ; Offset:  368
;       float IBLRange;                               ; Offset:  380
;       float IBLBias;                                ; Offset:  384
;       float3 CullingCameraPos;                      ; Offset:  192
;   
;   } GlobalConstants;                                ; Offset:    0 Size:   388
;
; }
;
;
; Resource Bindings:
;
; Name                                 Type  Format         Dim      ID      HLSL Bind  Count
; ------------------------------ ---------- ------- ----------- ------- -------------- ------
; MeshletConstants                  cbuffer      NA          NA     CB0           cb22     1
; GlobalConstants                   cbuffer      NA          NA     CB1            cb1     1
;
target datalayout = "e-m:e-p:32:32-i1:32-i8:32-i16:32-i32:32-i64:64-f16:32-f32:32-f64:64-n8:16:32:64"
target triple = "dxil-ms-dx"

%struct.ASPayload = type { [32 x i32] }
%dx.types.Handle = type { i8* }
%dx.types.CBufRet.i32 = type { i32, i32, i32, i32 }
%dx.types.CBufRet.f32 = type { float, float, float, float }
%MeshletConstants = type { i32, i32, i32, i32, i32, i32, i32 }
%hostlayout.GlobalConstants = type { [4 x <4 x float>], [4 x <4 x float>], <3 x float>, <3 x float>, <3 x float>, float, float, <3 x float> }

@"\01?payload@@3UASPayload@@A" = external addrspace(3) global %struct.ASPayload, align 4

define void @main() {
  %1 = call %dx.types.Handle @dx.op.createHandle(i32 57, i8 2, i32 1, i32 1, i1 false)  ; CreateHandle(resourceClass,rangeId,index,nonUniformIndex)
  %2 = call %dx.types.Handle @dx.op.createHandle(i32 57, i8 2, i32 0, i32 22, i1 false)  ; CreateHandle(resourceClass,rangeId,index,nonUniformIndex)
  %3 = call i32 @dx.op.threadIdInGroup.i32(i32 95, i32 0)  ; ThreadIdInGroup(component)
  %4 = call i32 @dx.op.groupId.i32(i32 94, i32 0)  ; GroupId(component)
  %5 = shl i32 %4, 5
  %6 = add i32 %5, %3
  %7 = call %dx.types.CBufRet.i32 @dx.op.cbufferLoadLegacy.i32(i32 59, %dx.types.Handle %2, i32 1)  ; CBufferLoadLegacy(handle,regIndex)
  %8 = extractvalue %dx.types.CBufRet.i32 %7, 2
  %9 = icmp ult i32 %6, %8
  br i1 %9, label %10, label %14

; <label>:10                                      ; preds = %0
  %11 = call %dx.types.CBufRet.f32 @dx.op.cbufferLoadLegacy.f32(i32 59, %dx.types.Handle %1, i32 12)  ; CBufferLoadLegacy(handle,regIndex)
  %12 = extractvalue %dx.types.CBufRet.f32 %11, 0
  %13 = fcmp fast ogt float %12, 0.000000e+00
  br label %14

; <label>:14                                      ; preds = %10, %0
  %15 = phi i1 [ false, %0 ], [ %13, %10 ]
  %16 = call i32 @dx.op.wavePrefixOp(i32 136, i1 %15)  ; WavePrefixBitCount(value)
  br i1 %15, label %17, label %19

; <label>:17                                      ; preds = %14
  %18 = getelementptr %struct.ASPayload, %struct.ASPayload addrspace(3)* @"\01?payload@@3UASPayload@@A", i32 0, i32 0, i32 %16
  store i32 %6, i32 addrspace(3)* %18, align 4, !tbaa !12
  br label %19

; <label>:19                                      ; preds = %17, %14
  %20 = call i32 @dx.op.waveAllOp(i32 135, i1 %15)  ; WaveAllBitCount(value)
  call void @dx.op.dispatchMesh.struct.ASPayload(i32 173, i32 %20, i32 1, i32 1, %struct.ASPayload addrspace(3)* nonnull @"\01?payload@@3UASPayload@@A")  ; DispatchMesh(threadGroupCountX,threadGroupCountY,threadGroupCountZ,payload)
  ret void
}

; Function Attrs: nounwind readnone
declare i32 @dx.op.groupId.i32(i32, i32) #0

; Function Attrs: nounwind readnone
declare i32 @dx.op.threadIdInGroup.i32(i32, i32) #0

; Function Attrs: nounwind
declare i32 @dx.op.waveAllOp(i32, i1) #1

; Function Attrs: nounwind
declare i32 @dx.op.wavePrefixOp(i32, i1) #1

; Function Attrs: nounwind readonly
declare %dx.types.CBufRet.i32 @dx.op.cbufferLoadLegacy.i32(i32, %dx.types.Handle, i32) #2

; Function Attrs: nounwind readonly
declare %dx.types.CBufRet.f32 @dx.op.cbufferLoadLegacy.f32(i32, %dx.types.Handle, i32) #2

; Function Attrs: nounwind
declare void @dx.op.dispatchMesh.struct.ASPayload(i32, i32, i32, i32, %struct.ASPayload addrspace(3)*) #1

; Function Attrs: nounwind readonly
declare %dx.types.Handle @dx.op.createHandle(i32, i8, i32, i32, i1) #2

attributes #0 = { nounwind readnone }
attributes #1 = { nounwind }
attributes #2 = { nounwind readonly }

!llvm.ident = !{!0}
!dx.version = !{!1}
!dx.valver = !{!2}
!dx.shaderModel = !{!3}
!dx.resources = !{!4}
!dx.entryPoints = !{!8}

!0 = !{!"dxc(private) 1.9.0.5399 (a107ba613)"}
!1 = !{i32 1, i32 5}
!2 = !{i32 1, i32 9}
!3 = !{!"as", i32 6, i32 5}
!4 = !{null, null, !5, null}
!5 = !{!6, !7}
!6 = !{i32 0, %MeshletConstants* undef, !"", i32 0, i32 22, i32 1, i32 28, null}
!7 = !{i32 1, %hostlayout.GlobalConstants* undef, !"", i32 0, i32 1, i32 1, i32 388, null}
!8 = !{void ()* @main, !"main", null, !4, !9}
!9 = !{i32 0, i64 524288, i32 10, !10}
!10 = !{!11, i32 128}
!11 = !{i32 32, i32 1, i32 1}
!12 = !{!13, !13, i64 0}
!13 = !{!"int", !14, i64 0}
!14 = !{!"omnipotent char", !15, i64 0}
!15 = !{!"Simple C/C++ TBAA"}
