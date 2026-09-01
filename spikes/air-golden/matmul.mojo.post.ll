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
  %21 = bitcast ptr addrspace(3) @matmul_matmul_kernel_Pointer6A6AoA6A6AcB_ea3dbc306a272fdb._global_alloc_0._gpu_shared_mem to ptr addrspace(3)
  %22 = bitcast ptr addrspace(3) %21 to ptr addrspace(3)
  %23 = getelementptr inbounds [4 x i8], ptr addrspace(3) %22, i64 %11
  %24 = bitcast ptr addrspace(3) %23 to ptr addrspace(3)
  %25 = bitcast ptr addrspace(3) @matmul_matmul_kernel_Pointer6A6AoA6A6AcB_ea3dbc306a272fdb._global_alloc_1._gpu_shared_mem to ptr addrspace(3)
  %26 = bitcast ptr addrspace(3) %25 to ptr addrspace(3)
  %27 = getelementptr inbounds [4 x i8], ptr addrspace(3) %26, i64 %11
  %28 = bitcast ptr addrspace(3) %27 to ptr addrspace(3)
  %29 = bitcast ptr addrspace(1) %1 to ptr addrspace(1)
  %30 = getelementptr [4 x i8], ptr addrspace(1) %29, i64 %20
  %31 = bitcast ptr addrspace(1) %30 to ptr addrspace(1)
  %32 = bitcast ptr addrspace(1) %31 to ptr addrspace(1)
  %invariant.gep3 = getelementptr [4 x i8], ptr addrspace(1) %32, i64 %7
  %33 = bitcast ptr addrspace(1) %invariant.gep3 to ptr addrspace(1)
  %34 = bitcast ptr addrspace(1) %2 to ptr addrspace(1)
  %invariant.gep5 = getelementptr [4 x i8], ptr addrspace(1) %34, i64 %15
  %35 = bitcast ptr addrspace(1) %invariant.gep5 to ptr addrspace(1)
  %36 = bitcast ptr addrspace(3) @matmul_matmul_kernel_Pointer6A6AoA6A6AcB_ea3dbc306a272fdb._global_alloc_0._gpu_shared_mem to ptr addrspace(3)
  %37 = bitcast ptr addrspace(3) %36 to ptr addrspace(3)
  %38 = getelementptr [4 x i8], ptr addrspace(3) %37, i64 %10
  %39 = bitcast ptr addrspace(3) %38 to ptr addrspace(3)
  %40 = bitcast ptr addrspace(3) @matmul_matmul_kernel_Pointer6A6AoA6A6AcB_ea3dbc306a272fdb._global_alloc_1._gpu_shared_mem to ptr addrspace(3)
  %41 = bitcast ptr addrspace(3) %40 to ptr addrspace(3)
  %invariant.gep = getelementptr [4 x i8], ptr addrspace(3) %41, i64 %7
  %42 = bitcast ptr addrspace(3) %invariant.gep to ptr addrspace(3)
  br label %43

43:                                               ; preds = %5, %75
  %44 = phi i64 [ 1, %5 ], [ %76, %75 ]
  %45 = phi i64 [ 0, %5 ], [ %44, %75 ]
  %46 = phi float [ 0.000000e+00, %5 ], [ %73, %75 ]
  %47 = shl i64 %45, 4
  %48 = bitcast ptr addrspace(1) %33 to ptr addrspace(1)
  %gep4 = getelementptr [4 x i8], ptr addrspace(1) %48, i64 %47
  %49 = bitcast ptr addrspace(1) %gep4 to ptr addrspace(1)
  %50 = bitcast ptr addrspace(1) %49 to ptr addrspace(1)
  %51 = load float, ptr addrspace(1) %50, align 4
  %52 = bitcast ptr addrspace(3) %24 to ptr addrspace(3)
  store float %51, ptr addrspace(3) %52, align 4
  %53 = add i64 %47, %9
  %.idx = shl i64 %53, 12
  %54 = bitcast ptr addrspace(1) %35 to ptr addrspace(1)
  %gep6 = getelementptr i8, ptr addrspace(1) %54, i64 %.idx
  %55 = bitcast ptr addrspace(1) %gep6 to ptr addrspace(1)
  %56 = bitcast ptr addrspace(1) %55 to ptr addrspace(1)
  %57 = load float, ptr addrspace(1) %56, align 4
  %58 = bitcast ptr addrspace(3) %28 to ptr addrspace(3)
  store float %57, ptr addrspace(3) %58, align 4
  tail call void @air.wg.barrier(i32 2, i32 1)
  br label %59

59:                                               ; preds = %43, %59
  %60 = phi i64 [ 0, %43 ], [ %62, %59 ]
  %61 = phi float [ %46, %43 ], [ %73, %59 ]
  %62 = add nuw nsw i64 %60, 1
  %63 = bitcast ptr addrspace(3) %39 to ptr addrspace(3)
  %64 = getelementptr [4 x i8], ptr addrspace(3) %63, i64 %60
  %65 = bitcast ptr addrspace(3) %64 to ptr addrspace(3)
  %.idx1 = shl nuw nsw i64 %60, 6
  %66 = bitcast ptr addrspace(3) %42 to ptr addrspace(3)
  %gep = getelementptr i8, ptr addrspace(3) %66, i64 %.idx1
  %67 = bitcast ptr addrspace(3) %gep to ptr addrspace(3)
  %68 = bitcast ptr addrspace(3) %65 to ptr addrspace(3)
  %69 = load float, ptr addrspace(3) %68, align 4
  %70 = bitcast ptr addrspace(3) %67 to ptr addrspace(3)
  %71 = load float, ptr addrspace(3) %70, align 4
  %72 = fmul contract float %69, %71
  %73 = fadd contract float %61, %72
  %74 = icmp eq i64 %62, 16
  br i1 %74, label %75, label %59

75:                                               ; preds = %59
  tail call void @air.wg.barrier(i32 2, i32 1)
  %76 = add i64 %44, 1
  %77 = icmp eq i64 %44, 64
  br i1 %77, label %78, label %43

78:                                               ; preds = %75
  %79 = bitcast ptr addrspace(1) %0 to ptr addrspace(1)
  %80 = getelementptr inbounds [4 x i8], ptr addrspace(1) %79, i64 %20
  %81 = bitcast ptr addrspace(1) %80 to ptr addrspace(1)
  %82 = bitcast ptr addrspace(1) %81 to ptr addrspace(1)
  %83 = getelementptr inbounds [4 x i8], ptr addrspace(1) %82, i64 %15
  %84 = bitcast ptr addrspace(1) %83 to ptr addrspace(1)
  %85 = bitcast ptr addrspace(1) %84 to ptr addrspace(1)
  store float %73, ptr addrspace(1) %85, align 4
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
