; ModuleID = '<split-module>'
source_filename = "test_prefix_sum.mojo"
target datalayout = "e-p:64:64:64-i1:8:8-i8:8:8-i16:16:16-i32:32:32-i64:64:64-f32:32:32-f64:64:64-v16:16:16-v24:32:32-v32:32:32-v48:64:64-v64:64:64-v96:128:128-v128:128:128-v192:256:256-v256:256:256-v512:512:512-v1024:1024:1024-n8:16:32"
target triple = "air64-apple-macosx14.2.0"

@test_prefix_sum_block_prefix_su6A6A_cc33cdcf094d1773._global_alloc_0._gpu_shared_mem = internal addrspace(3) global [64 x i64] undef, align 8

; Function Attrs: convergent mustprogress nounwind willreturn
declare void @air.wg.barrier(i32, i32) #0

; Function Attrs: convergent mustprogress nounwind willreturn
declare i32 @air.simd_shuffle_up.u.i32(i32, i16) #0

; Function Attrs: mustprogress nocallback nocreateundeforpoison nofree nosync nounwind speculatable willreturn memory(none)
declare i64 @llvm.smin.i64(i64, i64) #1

define void @test_prefix_sum_block_prefix_su6A6A_cc33cdcf094d1773(ptr addrspace(1) nofree noundef writeonly "air-buffer-no-alias" %0, ptr addrspace(1) nofree noundef readonly "air-buffer-no-alias" %1, ptr addrspace(2) noundef %2, <3 x i32> %3, <3 x i32> %4, <3 x i32> %5, i32 %6) {
  %.val = load i32, ptr addrspace(2) %2, align 4
  %8 = sext i32 %.val to i64
  %9 = add nsw i64 %8, -1
  %10 = extractelement <3 x i32> %3, i32 0
  %11 = zext i32 %10 to i64
  %12 = extractelement <3 x i32> %4, i32 0
  %13 = zext i32 %12 to i64
  %14 = extractelement <3 x i32> %5, i32 0
  %15 = sext i32 %14 to i64
  %16 = mul nsw i64 %15, %13
  %17 = add nsw i64 %16, %11
  %18 = getelementptr inbounds [8 x i8], ptr addrspace(1) %0, i64 %17
  %19 = tail call i64 @llvm.smin.i64(i64 %17, i64 %9)
  %20 = icmp slt i32 %.val, 1
  %21 = select i1 %20, i64 0, i64 %19
  %22 = getelementptr inbounds [8 x i8], ptr addrspace(1) %1, i64 %21
  %23 = load i64, ptr addrspace(1) %22, align 8
  %24 = lshr i64 %11, 6
  %25 = getelementptr [8 x i8], ptr addrspace(3) @test_prefix_sum_block_prefix_su6A6A_cc33cdcf094d1773._global_alloc_0._gpu_shared_mem, i64 %24
  %26 = getelementptr i8, ptr addrspace(3) %25, i64 -8
  %27 = sext i32 %6 to i64
  %28 = icmp slt i32 %6, 13
  %29 = getelementptr inbounds [8 x i8], ptr addrspace(3) @test_prefix_sum_block_prefix_su6A6A_cc33cdcf094d1773._global_alloc_0._gpu_shared_mem, i64 %27
  %30 = bitcast i64 %23 to <2 x i32>
  %31 = extractelement <2 x i32> %30, i64 0
  %32 = extractelement <2 x i32> %30, i64 1
  %33 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %31, i16 1)
  %34 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %32, i16 1)
  %35 = insertelement <2 x i32> poison, i32 %33, i64 0
  %36 = insertelement <2 x i32> %35, i32 %34, i64 1
  %37 = bitcast <2 x i32> %36 to i64
  %38 = icmp sgt i32 %6, 0
  %39 = select i1 %38, i64 %37, i64 0
  %40 = add i64 %39, %23
  %41 = bitcast i64 %40 to <2 x i32>
  %42 = extractelement <2 x i32> %41, i64 0
  %43 = extractelement <2 x i32> %41, i64 1
  %44 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %42, i16 2)
  %45 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %43, i16 2)
  %46 = insertelement <2 x i32> poison, i32 %44, i64 0
  %47 = insertelement <2 x i32> %46, i32 %45, i64 1
  %48 = bitcast <2 x i32> %47 to i64
  %49 = icmp sgt i32 %6, 1
  %50 = select i1 %49, i64 %48, i64 0
  %51 = add i64 %50, %40
  %52 = bitcast i64 %51 to <2 x i32>
  %53 = extractelement <2 x i32> %52, i64 0
  %54 = extractelement <2 x i32> %52, i64 1
  %55 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %53, i16 4)
  %56 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %54, i16 4)
  %57 = insertelement <2 x i32> poison, i32 %55, i64 0
  %58 = insertelement <2 x i32> %57, i32 %56, i64 1
  %59 = bitcast <2 x i32> %58 to i64
  %60 = icmp sgt i32 %6, 3
  %61 = select i1 %60, i64 %59, i64 0
  %62 = add i64 %61, %51
  %63 = bitcast i64 %62 to <2 x i32>
  %64 = extractelement <2 x i32> %63, i64 0
  %65 = extractelement <2 x i32> %63, i64 1
  %66 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %64, i16 8)
  %67 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %65, i16 8)
  %68 = insertelement <2 x i32> poison, i32 %66, i64 0
  %69 = insertelement <2 x i32> %68, i32 %67, i64 1
  %70 = bitcast <2 x i32> %69 to i64
  %71 = icmp sgt i32 %6, 7
  %72 = select i1 %71, i64 %70, i64 0
  %73 = add i64 %72, %62
  %74 = bitcast i64 %73 to <2 x i32>
  %75 = extractelement <2 x i32> %74, i64 0
  %76 = extractelement <2 x i32> %74, i64 1
  %77 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %75, i16 16)
  %78 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %76, i16 16)
  %79 = insertelement <2 x i32> poison, i32 %77, i64 0
  %80 = insertelement <2 x i32> %79, i32 %78, i64 1
  %81 = bitcast <2 x i32> %80 to i64
  %82 = icmp sgt i32 %6, 15
  %83 = select i1 %82, i64 %81, i64 0
  %84 = add i64 %83, %73
  %85 = bitcast i64 %84 to <2 x i32>
  %86 = extractelement <2 x i32> %85, i64 0
  %87 = extractelement <2 x i32> %85, i64 1
  %88 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %86, i16 32)
  %89 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %87, i16 32)
  %90 = insertelement <2 x i32> poison, i32 %88, i64 0
  %91 = insertelement <2 x i32> %90, i32 %89, i64 1
  %92 = bitcast <2 x i32> %91 to i64
  %93 = icmp sgt i32 %6, 31
  %94 = select i1 %93, i64 %92, i64 0
  %95 = add i64 %94, %84
  %96 = bitcast i64 %95 to <2 x i32>
  %97 = extractelement <2 x i32> %96, i64 0
  %98 = extractelement <2 x i32> %96, i64 1
  %99 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %97, i16 1)
  %100 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %98, i16 1)
  %101 = insertelement <2 x i32> poison, i32 %99, i64 0
  %102 = insertelement <2 x i32> %101, i32 %100, i64 1
  %103 = bitcast <2 x i32> %102 to i64
  %104 = icmp eq i32 %6, 0
  %105 = select i1 %104, i64 0, i64 %103
  %106 = icmp eq i32 %6, 63
  br i1 %106, label %107, label %109

107:                                              ; preds = %7
  %108 = add i64 %23, %103
  store i64 %108, ptr addrspace(3) %25, align 8
  br label %109

109:                                              ; preds = %7, %107
  tail call void @air.wg.barrier(i32 2, i32 1)
  %110 = icmp eq i64 %24, 0
  br i1 %110, label %111, label %169

111:                                              ; preds = %109
  %112 = load i64, ptr addrspace(3) %29, align 8
  %113 = bitcast i64 %112 to <2 x i32>
  %114 = extractelement <2 x i32> %113, i64 0
  %115 = extractelement <2 x i32> %113, i64 1
  %116 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %114, i16 1)
  %117 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %115, i16 1)
  %118 = insertelement <2 x i32> poison, i32 %116, i64 0
  %119 = insertelement <2 x i32> %118, i32 %117, i64 1
  %120 = bitcast <2 x i32> %119 to i64
  %121 = select i1 %38, i64 %120, i64 0
  %122 = add i64 %121, %112
  %123 = bitcast i64 %122 to <2 x i32>
  %124 = extractelement <2 x i32> %123, i64 0
  %125 = extractelement <2 x i32> %123, i64 1
  %126 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %124, i16 2)
  %127 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %125, i16 2)
  %128 = insertelement <2 x i32> poison, i32 %126, i64 0
  %129 = insertelement <2 x i32> %128, i32 %127, i64 1
  %130 = bitcast <2 x i32> %129 to i64
  %131 = select i1 %49, i64 %130, i64 0
  %132 = add i64 %131, %122
  %133 = bitcast i64 %132 to <2 x i32>
  %134 = extractelement <2 x i32> %133, i64 0
  %135 = extractelement <2 x i32> %133, i64 1
  %136 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %134, i16 4)
  %137 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %135, i16 4)
  %138 = insertelement <2 x i32> poison, i32 %136, i64 0
  %139 = insertelement <2 x i32> %138, i32 %137, i64 1
  %140 = bitcast <2 x i32> %139 to i64
  %141 = select i1 %60, i64 %140, i64 0
  %142 = add i64 %141, %132
  %143 = bitcast i64 %142 to <2 x i32>
  %144 = extractelement <2 x i32> %143, i64 0
  %145 = extractelement <2 x i32> %143, i64 1
  %146 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %144, i16 8)
  %147 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %145, i16 8)
  %148 = insertelement <2 x i32> poison, i32 %146, i64 0
  %149 = insertelement <2 x i32> %148, i32 %147, i64 1
  %150 = bitcast <2 x i32> %149 to i64
  %151 = select i1 %71, i64 %150, i64 0
  %152 = add i64 %151, %142
  %153 = bitcast i64 %152 to <2 x i32>
  %154 = extractelement <2 x i32> %153, i64 0
  %155 = extractelement <2 x i32> %153, i64 1
  %156 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %154, i16 16)
  %157 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %155, i16 16)
  %158 = insertelement <2 x i32> poison, i32 %156, i64 0
  %159 = insertelement <2 x i32> %158, i32 %157, i64 1
  %160 = bitcast <2 x i32> %159 to i64
  %161 = select i1 %82, i64 %160, i64 0
  %162 = add i64 %161, %152
  %163 = bitcast i64 %162 to <2 x i32>
  %164 = extractelement <2 x i32> %163, i64 0
  %165 = extractelement <2 x i32> %163, i64 1
  %166 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %164, i16 32)
  %167 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %165, i16 32)
  br i1 %28, label %168, label %169

168:                                              ; preds = %111
  store i64 %162, ptr addrspace(3) %29, align 8
  br label %169

169:                                              ; preds = %109, %168, %111
  tail call void @air.wg.barrier(i32 2, i32 1)
  br i1 %110, label %173, label %170

170:                                              ; preds = %169
  %171 = load i64, ptr addrspace(3) %26, align 8
  %172 = add i64 %171, %105
  br label %173

173:                                              ; preds = %169, %170
  %174 = phi i64 [ %172, %170 ], [ %105, %169 ]
  %175 = icmp slt i64 %17, %8
  br i1 %175, label %176, label %177

176:                                              ; preds = %173
  store i64 %174, ptr addrspace(1) %18, align 8
  br label %177

177:                                              ; preds = %173, %176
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
!10 = !{ptr @test_prefix_sum_block_prefix_su6A6A_cc33cdcf094d1773, !11, !12}
!11 = !{}
!12 = !{!13, !14, !15, !16, !17, !18, !19}
!13 = !{i32 0, !"air.buffer", !"air.location_index", i32 0, i32 1, !"air.read_write", !"air.address_space", i32 1, !"air.arg_type_size", i32 4, !"air.arg_type_align_size", i32 4, !"air.arg_type_name", !"void", !"air.arg_name", !""}
!14 = !{i32 1, !"air.buffer", !"air.location_index", i32 1, i32 1, !"air.read_write", !"air.address_space", i32 1, !"air.arg_type_size", i32 4, !"air.arg_type_align_size", i32 4, !"air.arg_type_name", !"void", !"air.arg_name", !""}
!15 = !{i32 2, !"air.buffer", !"air.location_index", i32 2, i32 1, !"air.read", !"air.address_space", i32 2, !"air.arg_type_size", i32 4, !"air.arg_type_align_size", i32 4, !"air.arg_type_name", !"uint", !"air.arg_name", !""}
!16 = !{i32 3, !"air.thread_position_in_threadgroup", !"air.arg_type_name", !"uint3", !"air.arg_name", !"thread_position_in_threadgroup"}
!17 = !{i32 4, !"air.threadgroup_position_in_grid", !"air.arg_type_name", !"uint3", !"air.arg_name", !"threadgroup_position_in_grid"}
!18 = !{i32 5, !"air.threads_per_threadgroup", !"air.arg_type_name", !"uint3", !"air.arg_name", !"threads_per_threadgroup"}
!19 = !{i32 6, !"air.thread_index_in_simdgroup", !"air.arg_type_name", !"uint", !"air.arg_name", !"thread_index_in_simdgroup"}
!20 = !{i32 2, i32 6, i32 0}
!21 = !{!"Metal", i32 3, i32 1, i32 0}
!22 = !{!"air.compile.denorms_disable"}
!23 = !{!"mojo-kernel"}
!24 = !{!"MacVegaFork AIR backend (KGEN)"}
