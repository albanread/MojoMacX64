; ModuleID = 'test_barrier.mojo'
source_filename = "test_barrier.mojo"
target datalayout = "e-p:64:64:64-i1:8:8-i8:8:8-i16:16:16-i32:32:32-i64:64:64-f32:32:32-f64:64:64-v16:16:16-v24:32:32-v32:32:32-v48:64:64-v64:64:64-v96:128:128-v128:128:128-v192:256:256-v256:256:256-v512:512:512-v1024:1024:1024-n8:16:32"
target triple = "air64-apple-macosx14.2.0"

; Function Attrs: convergent mustprogress nounwind willreturn
declare void @air.wg.barrier(i32, i32) #0

; Function Attrs: mustprogress nocallback nocreateundeforpoison nofree nosync nounwind speculatable willreturn memory(none)
declare i64 @llvm.smin.i64(i64, i64) #1

define void @test_barrier_kernel_DType6A6AcB6A6AeBoA6A6A_fda97a3e1af055cc(ptr addrspace(1) nofree noundef readonly "air-buffer-no-alias" %0, ptr addrspace(1) nofree noundef writeonly "air-buffer-no-alias" %1, ptr addrspace(1) nofree noundef "air-buffer-no-alias" %2, ptr addrspace(2) noundef %3, <3 x i32> %4, <3 x i32> %5, <3 x i32> %6) {
  %8 = bitcast ptr addrspace(2) %3 to ptr addrspace(2)
  %.val = load i32, ptr addrspace(2) %8, align 4
  %9 = sext i32 %.val to i64
  %10 = add nsw i64 %9, -1
  %11 = extractelement <3 x i32> %4, i32 0
  %12 = zext i32 %11 to i64
  %13 = extractelement <3 x i32> %5, i32 0
  %14 = zext i32 %13 to i64
  %15 = extractelement <3 x i32> %6, i32 0
  %16 = sext i32 %15 to i64
  %17 = mul nsw i64 %16, %14
  %18 = add nsw i64 %17, %12
  %19 = tail call i64 @llvm.smin.i64(i64 %18, i64 %10)
  %20 = icmp slt i32 %.val, 1
  %21 = select i1 %20, i64 0, i64 %19
  %22 = bitcast ptr addrspace(1) %2 to ptr addrspace(1)
  %23 = getelementptr inbounds [4 x i8], ptr addrspace(1) %22, i64 %18
  %24 = bitcast ptr addrspace(1) %23 to ptr addrspace(1)
  %25 = bitcast ptr addrspace(1) %0 to ptr addrspace(1)
  %26 = getelementptr inbounds [4 x i8], ptr addrspace(1) %25, i64 %21
  %27 = bitcast ptr addrspace(1) %26 to ptr addrspace(1)
  %28 = bitcast ptr addrspace(1) %27 to ptr addrspace(1)
  %29 = load float, ptr addrspace(1) %28, align 4
  %30 = bitcast ptr addrspace(1) %24 to ptr addrspace(1)
  store float %29, ptr addrspace(1) %30, align 4
  tail call void @air.wg.barrier(i32 2, i32 1)
  %31 = icmp slt i64 %18, %9
  br i1 %31, label %32, label %42

32:                                               ; preds = %7
  %33 = bitcast ptr addrspace(1) %24 to ptr addrspace(1)
  %34 = load float, ptr addrspace(1) %33, align 4
  %35 = bitcast ptr addrspace(1) %2 to ptr addrspace(1)
  %36 = load float, ptr addrspace(1) %35, align 4
  %37 = fadd contract float %34, %36
  %38 = bitcast ptr addrspace(1) %1 to ptr addrspace(1)
  %39 = getelementptr inbounds [4 x i8], ptr addrspace(1) %38, i64 %18
  %40 = bitcast ptr addrspace(1) %39 to ptr addrspace(1)
  %41 = bitcast ptr addrspace(1) %40 to ptr addrspace(1)
  store float %37, ptr addrspace(1) %41, align 4
  br label %42

42:                                               ; preds = %7, %32
  ret void
}

attributes #0 = { convergent mustprogress nounwind willreturn }
attributes #1 = { mustprogress nocallback nocreateundeforpoison nofree nosync nounwind speculatable willreturn memory(none) }

!llvm.module.flags = !{!0, !1, !2, !3, !4, !5, !6, !7, !8, !9}
!air.kernel = !{!10}
!air.version = !{!20}
!air.language_version = !{!21}
!air.compile_options = !{!22}
!air.source_file_name = !{!23}
!llvm.ident = !{!24}

!0 = !{i32 2, !"Debug Info Version", i32 3}
!1 = !{i32 1, !"wchar_size", i32 4}
!2 = !{i32 7, !"frame-pointer", i32 2}
!3 = !{i32 7, !"air.max_device_buffers", i32 31}
!4 = !{i32 7, !"air.max_constant_buffers", i32 31}
!5 = !{i32 7, !"air.max_threadgroup_buffers", i32 31}
!6 = !{i32 7, !"air.max_textures", i32 128}
!7 = !{i32 7, !"air.max_read_write_textures", i32 8}
!8 = !{i32 7, !"air.max_samplers", i32 16}
!9 = !{i32 2, !"SDK Version", [2 x i32] [i32 14, i32 2]}
!10 = !{ptr @test_barrier_kernel_DType6A6AcB6A6AeBoA6A6A_fda97a3e1af055cc, !11, !12}
!11 = !{}
!12 = !{!13, !14, !15, !16, !17, !18, !19}
!13 = !{i32 0, !"air.buffer", !"air.location_index", i32 0, i32 1, !"air.read_write", !"air.address_space", i32 1, !"air.arg_type_size", i32 4, !"air.arg_type_align_size", i32 4, !"air.arg_type_name", !"void", !"air.arg_name", !""}
!14 = !{i32 1, !"air.buffer", !"air.location_index", i32 1, i32 1, !"air.read_write", !"air.address_space", i32 1, !"air.arg_type_size", i32 4, !"air.arg_type_align_size", i32 4, !"air.arg_type_name", !"void", !"air.arg_name", !""}
!15 = !{i32 2, !"air.buffer", !"air.location_index", i32 2, i32 1, !"air.read_write", !"air.address_space", i32 1, !"air.arg_type_size", i32 4, !"air.arg_type_align_size", i32 4, !"air.arg_type_name", !"void", !"air.arg_name", !""}
!16 = !{i32 3, !"air.buffer", !"air.location_index", i32 3, i32 1, !"air.read", !"air.address_space", i32 2, !"air.arg_type_size", i32 4, !"air.arg_type_align_size", i32 4, !"air.arg_type_name", !"uint", !"air.arg_name", !""}
!17 = !{i32 4, !"air.thread_position_in_threadgroup", !"air.arg_type_name", !"uint3", !"air.arg_name", !"thread_position_in_threadgroup"}
!18 = !{i32 5, !"air.threadgroup_position_in_grid", !"air.arg_type_name", !"uint3", !"air.arg_name", !"threadgroup_position_in_grid"}
!19 = !{i32 6, !"air.threads_per_threadgroup", !"air.arg_type_name", !"uint3", !"air.arg_name", !"threads_per_threadgroup"}
!20 = !{i32 2, i32 6, i32 0}
!21 = !{!"Metal", i32 3, i32 1, i32 0}
!22 = !{!"air.compile.denorms_disable"}
!23 = !{!"mojo-kernel"}
!24 = !{!"MacVegaFork AIR backend (KGEN)"}
