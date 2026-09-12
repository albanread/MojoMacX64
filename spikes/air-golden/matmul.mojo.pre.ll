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
  %25 = getelementptr i8, ptr addrspace(3) %24, i64 4
  %gep.1 = getelementptr i8, ptr addrspace(3) %invariant.gep, i64 64
  %26 = getelementptr i8, ptr addrspace(3) %24, i64 8
  %gep.2 = getelementptr i8, ptr addrspace(3) %invariant.gep, i64 128
  %27 = getelementptr i8, ptr addrspace(3) %24, i64 12
  %gep.3 = getelementptr i8, ptr addrspace(3) %invariant.gep, i64 192
  %28 = getelementptr i8, ptr addrspace(3) %24, i64 16
  %gep.4 = getelementptr i8, ptr addrspace(3) %invariant.gep, i64 256
  %29 = getelementptr i8, ptr addrspace(3) %24, i64 20
  %gep.5 = getelementptr i8, ptr addrspace(3) %invariant.gep, i64 320
  %30 = getelementptr i8, ptr addrspace(3) %24, i64 24
  %gep.6 = getelementptr i8, ptr addrspace(3) %invariant.gep, i64 384
  %31 = getelementptr i8, ptr addrspace(3) %24, i64 28
  %gep.7 = getelementptr i8, ptr addrspace(3) %invariant.gep, i64 448
  %32 = getelementptr i8, ptr addrspace(3) %24, i64 32
  %gep.8 = getelementptr i8, ptr addrspace(3) %invariant.gep, i64 512
  %33 = getelementptr i8, ptr addrspace(3) %24, i64 36
  %gep.9 = getelementptr i8, ptr addrspace(3) %invariant.gep, i64 576
  %34 = getelementptr i8, ptr addrspace(3) %24, i64 40
  %gep.10 = getelementptr i8, ptr addrspace(3) %invariant.gep, i64 640
  %35 = getelementptr i8, ptr addrspace(3) %24, i64 44
  %gep.11 = getelementptr i8, ptr addrspace(3) %invariant.gep, i64 704
  %36 = getelementptr i8, ptr addrspace(3) %24, i64 48
  %gep.12 = getelementptr i8, ptr addrspace(3) %invariant.gep, i64 768
  %37 = getelementptr i8, ptr addrspace(3) %24, i64 52
  %gep.13 = getelementptr i8, ptr addrspace(3) %invariant.gep, i64 832
  %38 = getelementptr i8, ptr addrspace(3) %24, i64 56
  %gep.14 = getelementptr i8, ptr addrspace(3) %invariant.gep, i64 896
  %39 = getelementptr i8, ptr addrspace(3) %24, i64 60
  %gep.15 = getelementptr i8, ptr addrspace(3) %invariant.gep, i64 960
  br label %40

40:                                               ; preds = %5, %40
  %41 = phi i64 [ 1, %5 ], [ %112, %40 ]
  %42 = phi i64 [ 0, %5 ], [ %41, %40 ]
  %43 = phi float [ 0.000000e+00, %5 ], [ %111, %40 ]
  %44 = shl i64 %42, 4
  %gep4 = getelementptr [4 x i8], ptr addrspace(1) %invariant.gep3, i64 %44
  %45 = load float, ptr addrspace(1) %gep4, align 4
  store float %45, ptr addrspace(3) %21, align 4
  %46 = add i64 %44, %9
  %.idx = shl i64 %46, 12
  %gep6 = getelementptr i8, ptr addrspace(1) %invariant.gep5, i64 %.idx
  %47 = load float, ptr addrspace(1) %gep6, align 4
  store float %47, ptr addrspace(3) %22, align 4
  tail call void @air.wg.barrier(i32 2, i32 1)
  %48 = load float, ptr addrspace(3) %24, align 4
  %49 = load float, ptr addrspace(3) %invariant.gep, align 4
  %50 = fmul contract float %48, %49
  %51 = fadd contract float %43, %50
  %52 = load float, ptr addrspace(3) %25, align 4
  %53 = load float, ptr addrspace(3) %gep.1, align 4
  %54 = fmul contract float %52, %53
  %55 = fadd contract float %51, %54
  %56 = load float, ptr addrspace(3) %26, align 4
  %57 = load float, ptr addrspace(3) %gep.2, align 4
  %58 = fmul contract float %56, %57
  %59 = fadd contract float %55, %58
  %60 = load float, ptr addrspace(3) %27, align 4
  %61 = load float, ptr addrspace(3) %gep.3, align 4
  %62 = fmul contract float %60, %61
  %63 = fadd contract float %59, %62
  %64 = load float, ptr addrspace(3) %28, align 4
  %65 = load float, ptr addrspace(3) %gep.4, align 4
  %66 = fmul contract float %64, %65
  %67 = fadd contract float %63, %66
  %68 = load float, ptr addrspace(3) %29, align 4
  %69 = load float, ptr addrspace(3) %gep.5, align 4
  %70 = fmul contract float %68, %69
  %71 = fadd contract float %67, %70
  %72 = load float, ptr addrspace(3) %30, align 4
  %73 = load float, ptr addrspace(3) %gep.6, align 4
  %74 = fmul contract float %72, %73
  %75 = fadd contract float %71, %74
  %76 = load float, ptr addrspace(3) %31, align 4
  %77 = load float, ptr addrspace(3) %gep.7, align 4
  %78 = fmul contract float %76, %77
  %79 = fadd contract float %75, %78
  %80 = load float, ptr addrspace(3) %32, align 4
  %81 = load float, ptr addrspace(3) %gep.8, align 4
  %82 = fmul contract float %80, %81
  %83 = fadd contract float %79, %82
  %84 = load float, ptr addrspace(3) %33, align 4
  %85 = load float, ptr addrspace(3) %gep.9, align 4
  %86 = fmul contract float %84, %85
  %87 = fadd contract float %83, %86
  %88 = load float, ptr addrspace(3) %34, align 4
  %89 = load float, ptr addrspace(3) %gep.10, align 4
  %90 = fmul contract float %88, %89
  %91 = fadd contract float %87, %90
  %92 = load float, ptr addrspace(3) %35, align 4
  %93 = load float, ptr addrspace(3) %gep.11, align 4
  %94 = fmul contract float %92, %93
  %95 = fadd contract float %91, %94
  %96 = load float, ptr addrspace(3) %36, align 4
  %97 = load float, ptr addrspace(3) %gep.12, align 4
  %98 = fmul contract float %96, %97
  %99 = fadd contract float %95, %98
  %100 = load float, ptr addrspace(3) %37, align 4
  %101 = load float, ptr addrspace(3) %gep.13, align 4
  %102 = fmul contract float %100, %101
  %103 = fadd contract float %99, %102
  %104 = load float, ptr addrspace(3) %38, align 4
  %105 = load float, ptr addrspace(3) %gep.14, align 4
  %106 = fmul contract float %104, %105
  %107 = fadd contract float %103, %106
  %108 = load float, ptr addrspace(3) %39, align 4
  %109 = load float, ptr addrspace(3) %gep.15, align 4
  %110 = fmul contract float %108, %109
  %111 = fadd contract float %107, %110
  tail call void @air.wg.barrier(i32 2, i32 1)
  %112 = add i64 %41, 1
  %113 = icmp eq i64 %41, 64
  br i1 %113, label %114, label %40

114:                                              ; preds = %40
  %115 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %0, i64 %20
  %116 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %115, i64 %15
  store float %111, ptr addrspace(1) %116, align 4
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
