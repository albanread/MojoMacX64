; ModuleID = 'matmul.mojo'
source_filename = "matmul.mojo"
target datalayout = "e-p:64:64:64-i1:8:8-i8:8:8-i16:16:16-i32:32:32-i64:64:64-f32:32:32-f64:64:64-v16:16:16-v24:32:32-v32:32:32-v48:64:64-v64:64:64-v96:128:128-v128:128:128-v192:256:256-v256:256:256-v512:512:512-v1024:1024:1024-n8:16:32"
target triple = "air64-apple-macosx14.2.0"

@matmul_matmul_kernel_Pointer6A6AoA6A6AcB_ea3dbc306a272fdb._global_alloc_0._gpu_shared_mem = internal addrspace(3) global [256 x float] undef, align 4
@matmul_matmul_kernel_Pointer6A6AoA6A6AcB_ea3dbc306a272fdb._global_alloc_1._gpu_shared_mem = internal addrspace(3) global [256 x float] undef, align 4

; Function Attrs: convergent mustprogress nounwind willreturn
declare void @air.wg.barrier(i32, i32) #0

define void @matmul_matmul_kernel_Pointer6A6AoA6A6AcB_ea3dbc306a272fdb(ptr addrspace(1) nofree noundef writeonly "air-buffer-no-alias" %0, ptr addrspace(1) nofree noundef readonly "air-buffer-no-alias" %1, ptr addrspace(1) nofree noundef readonly "air-buffer-no-alias" %2, <3 x i32> %3, <3 x i32> %4) {
  %6 = extractelement <3 x i32> %3, i32 0
  %7 = zext i32 %6 to i64
  %8 = extractelement <3 x i32> %3, i32 1
  %9 = zext i32 %8 to i64
  %10 = shl nuw nsw i64 %9, 4
  %11 = add nuw nsw i64 %10, %7
  %12 = extractelement <3 x i32> %4, i32 0
  %13 = zext i32 %12 to i64
  %14 = shl nuw nsw i64 %13, 4
  %15 = add nuw nsw i64 %14, %7
  %16 = extractelement <3 x i32> %4, i32 1
  %17 = zext i32 %16 to i64
  %18 = shl nuw nsw i64 %17, 14
  %19 = shl nuw nsw i64 %9, 10
  %20 = add nuw nsw i64 %18, %19
  %21 = getelementptr inbounds nuw [4 x i8], ptr addrspace(3) @matmul_matmul_kernel_Pointer6A6AoA6A6AcB_ea3dbc306a272fdb._global_alloc_0._gpu_shared_mem, i64 %11
  %22 = getelementptr inbounds nuw [4 x i8], ptr addrspace(3) @matmul_matmul_kernel_Pointer6A6AoA6A6AcB_ea3dbc306a272fdb._global_alloc_1._gpu_shared_mem, i64 %11
  %23 = getelementptr [4 x i8], ptr addrspace(1) %1, i64 %20
  %invariant.gep3 = getelementptr [4 x i8], ptr addrspace(1) %23, i64 %7
  %invariant.gep5 = getelementptr [4 x i8], ptr addrspace(1) %2, i64 %15
  %24 = getelementptr [4 x i8], ptr addrspace(3) @matmul_matmul_kernel_Pointer6A6AoA6A6AcB_ea3dbc306a272fdb._global_alloc_0._gpu_shared_mem, i64 %10
  %invariant.gep = getelementptr [4 x i8], ptr addrspace(3) @matmul_matmul_kernel_Pointer6A6AoA6A6AcB_ea3dbc306a272fdb._global_alloc_1._gpu_shared_mem, i64 %7
  br label %25

25:                                               ; preds = %5, %43
  %26 = phi i64 [ 1, %5 ], [ %44, %43 ]
  %27 = phi i64 [ 0, %5 ], [ %26, %43 ]
  %28 = phi float [ 0.000000e+00, %5 ], [ %41, %43 ]
  %29 = shl i64 %27, 4
  %gep4 = getelementptr [4 x i8], ptr addrspace(1) %invariant.gep3, i64 %29
  %30 = load float, ptr addrspace(1) %gep4, align 4
  store float %30, ptr addrspace(3) %21, align 4
  %31 = add i64 %29, %9
  %.idx = shl i64 %31, 12
  %gep6 = getelementptr i8, ptr addrspace(1) %invariant.gep5, i64 %.idx
  %32 = load float, ptr addrspace(1) %gep6, align 4
  store float %32, ptr addrspace(3) %22, align 4
  tail call void @air.wg.barrier(i32 2, i32 1)
  br label %33

33:                                               ; preds = %25, %33
  %34 = phi i64 [ 0, %25 ], [ %36, %33 ]
  %35 = phi float [ %28, %25 ], [ %41, %33 ]
  %36 = add nuw nsw i64 %34, 1
  %37 = getelementptr [4 x i8], ptr addrspace(3) %24, i64 %34
  %.idx1 = shl nuw nsw i64 %34, 6
  %gep = getelementptr i8, ptr addrspace(3) %invariant.gep, i64 %.idx1
  %38 = load float, ptr addrspace(3) %37, align 4
  %39 = load float, ptr addrspace(3) %gep, align 4
  %40 = fmul contract float %38, %39
  %41 = fadd contract float %35, %40
  %42 = icmp eq i64 %36, 16
  br i1 %42, label %43, label %33

43:                                               ; preds = %33
  tail call void @air.wg.barrier(i32 2, i32 1)
  %44 = add i64 %26, 1
  %45 = icmp eq i64 %26, 64
  br i1 %45, label %46, label %25

46:                                               ; preds = %43
  %47 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %0, i64 %20
  %48 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %47, i64 %15
  store float %41, ptr addrspace(1) %48, align 4
  ret void
}

attributes #0 = { convergent mustprogress nounwind willreturn }

!llvm.module.flags = !{!0, !1, !2, !3, !4, !5, !6, !7, !8, !9}
!air.kernel = !{!10}
!air.version = !{!18}
!air.language_version = !{!19}
!air.compile_options = !{!20}
!air.source_file_name = !{!21}
!llvm.ident = !{!22}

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
!10 = !{ptr @matmul_matmul_kernel_Pointer6A6AoA6A6AcB_ea3dbc306a272fdb, !11, !12}
!11 = !{}
!12 = !{!13, !14, !15, !16, !17}
!13 = !{i32 0, !"air.buffer", !"air.location_index", i32 0, i32 1, !"air.read_write", !"air.address_space", i32 1, !"air.arg_type_size", i32 4, !"air.arg_type_align_size", i32 4, !"air.arg_type_name", !"void", !"air.arg_name", !""}
!14 = !{i32 1, !"air.buffer", !"air.location_index", i32 1, i32 1, !"air.read_write", !"air.address_space", i32 1, !"air.arg_type_size", i32 4, !"air.arg_type_align_size", i32 4, !"air.arg_type_name", !"void", !"air.arg_name", !""}
!15 = !{i32 2, !"air.buffer", !"air.location_index", i32 2, i32 1, !"air.read_write", !"air.address_space", i32 1, !"air.arg_type_size", i32 4, !"air.arg_type_align_size", i32 4, !"air.arg_type_name", !"void", !"air.arg_name", !""}
!16 = !{i32 3, !"air.thread_position_in_threadgroup", !"air.arg_type_name", !"uint3", !"air.arg_name", !"thread_position_in_threadgroup"}
!17 = !{i32 4, !"air.threadgroup_position_in_grid", !"air.arg_type_name", !"uint3", !"air.arg_name", !"threadgroup_position_in_grid"}
!18 = !{i32 2, i32 6, i32 0}
!19 = !{!"Metal", i32 3, i32 1, i32 0}
!20 = !{!"air.compile.denorms_disable"}
!21 = !{!"mojo-kernel"}
!22 = !{!"MacVegaFork AIR backend (KGEN)"}
