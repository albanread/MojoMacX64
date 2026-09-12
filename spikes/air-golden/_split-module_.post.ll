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
  %8 = bitcast ptr addrspace(2) %2 to ptr addrspace(2)
  %.val = load i32, ptr addrspace(2) %8, align 4
  %9 = sext i32 %.val to i64
  %10 = add nsw i64 %9, -1
  %11 = extractelement <3 x i32> %3, i32 0
  %12 = zext i32 %11 to i64
  %13 = extractelement <3 x i32> %4, i32 0
  %14 = zext i32 %13 to i64
  %15 = extractelement <3 x i32> %5, i32 0
  %16 = sext i32 %15 to i64
  %17 = mul nsw i64 %16, %14
  %18 = add nsw i64 %17, %12
  %19 = bitcast ptr addrspace(1) %0 to ptr addrspace(1)
  %20 = getelementptr inbounds [8 x i8], ptr addrspace(1) %19, i64 %18
  %21 = bitcast ptr addrspace(1) %20 to ptr addrspace(1)
  %22 = tail call i64 @llvm.smin.i64(i64 %18, i64 %10)
  %23 = icmp slt i32 %.val, 1
  %24 = select i1 %23, i64 0, i64 %22
  %25 = bitcast ptr addrspace(1) %1 to ptr addrspace(1)
  %26 = getelementptr inbounds [8 x i8], ptr addrspace(1) %25, i64 %24
  %27 = bitcast ptr addrspace(1) %26 to ptr addrspace(1)
  %28 = bitcast ptr addrspace(1) %27 to ptr addrspace(1)
  %29 = load i64, ptr addrspace(1) %28, align 8
  %30 = lshr i64 %12, 6
  %31 = bitcast ptr addrspace(3) @test_prefix_sum_block_prefix_su6A6A_cc33cdcf094d1773._global_alloc_0._gpu_shared_mem to ptr addrspace(3)
  %32 = bitcast ptr addrspace(3) %31 to ptr addrspace(3)
  %33 = getelementptr [8 x i8], ptr addrspace(3) %32, i64 %30
  %34 = bitcast ptr addrspace(3) %33 to ptr addrspace(3)
  %35 = bitcast ptr addrspace(3) %34 to ptr addrspace(3)
  %36 = getelementptr i8, ptr addrspace(3) %35, i64 -8
  %37 = bitcast ptr addrspace(3) %36 to ptr addrspace(3)
  %38 = sext i32 %6 to i64
  %39 = icmp slt i32 %6, 13
  %40 = bitcast ptr addrspace(3) @test_prefix_sum_block_prefix_su6A6A_cc33cdcf094d1773._global_alloc_0._gpu_shared_mem to ptr addrspace(3)
  %41 = bitcast ptr addrspace(3) %40 to ptr addrspace(3)
  %42 = getelementptr inbounds [8 x i8], ptr addrspace(3) %41, i64 %38
  %43 = bitcast ptr addrspace(3) %42 to ptr addrspace(3)
  %44 = bitcast i64 %29 to <2 x i32>
  %45 = extractelement <2 x i32> %44, i64 0
  %46 = extractelement <2 x i32> %44, i64 1
  %47 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %45, i16 1)
  %48 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %46, i16 1)
  %49 = insertelement <2 x i32> undef, i32 %47, i64 0
  %50 = insertelement <2 x i32> %49, i32 %48, i64 1
  %51 = bitcast <2 x i32> %50 to i64
  %52 = icmp sgt i32 %6, 0
  %53 = select i1 %52, i64 %51, i64 0
  %54 = add i64 %53, %29
  %55 = bitcast i64 %54 to <2 x i32>
  %56 = extractelement <2 x i32> %55, i64 0
  %57 = extractelement <2 x i32> %55, i64 1
  %58 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %56, i16 2)
  %59 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %57, i16 2)
  %60 = insertelement <2 x i32> undef, i32 %58, i64 0
  %61 = insertelement <2 x i32> %60, i32 %59, i64 1
  %62 = bitcast <2 x i32> %61 to i64
  %63 = icmp sgt i32 %6, 1
  %64 = select i1 %63, i64 %62, i64 0
  %65 = add i64 %64, %54
  %66 = bitcast i64 %65 to <2 x i32>
  %67 = extractelement <2 x i32> %66, i64 0
  %68 = extractelement <2 x i32> %66, i64 1
  %69 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %67, i16 4)
  %70 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %68, i16 4)
  %71 = insertelement <2 x i32> undef, i32 %69, i64 0
  %72 = insertelement <2 x i32> %71, i32 %70, i64 1
  %73 = bitcast <2 x i32> %72 to i64
  %74 = icmp sgt i32 %6, 3
  %75 = select i1 %74, i64 %73, i64 0
  %76 = add i64 %75, %65
  %77 = bitcast i64 %76 to <2 x i32>
  %78 = extractelement <2 x i32> %77, i64 0
  %79 = extractelement <2 x i32> %77, i64 1
  %80 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %78, i16 8)
  %81 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %79, i16 8)
  %82 = insertelement <2 x i32> undef, i32 %80, i64 0
  %83 = insertelement <2 x i32> %82, i32 %81, i64 1
  %84 = bitcast <2 x i32> %83 to i64
  %85 = icmp sgt i32 %6, 7
  %86 = select i1 %85, i64 %84, i64 0
  %87 = add i64 %86, %76
  %88 = bitcast i64 %87 to <2 x i32>
  %89 = extractelement <2 x i32> %88, i64 0
  %90 = extractelement <2 x i32> %88, i64 1
  %91 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %89, i16 16)
  %92 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %90, i16 16)
  %93 = insertelement <2 x i32> undef, i32 %91, i64 0
  %94 = insertelement <2 x i32> %93, i32 %92, i64 1
  %95 = bitcast <2 x i32> %94 to i64
  %96 = icmp sgt i32 %6, 15
  %97 = select i1 %96, i64 %95, i64 0
  %98 = add i64 %97, %87
  %99 = bitcast i64 %98 to <2 x i32>
  %100 = extractelement <2 x i32> %99, i64 0
  %101 = extractelement <2 x i32> %99, i64 1
  %102 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %100, i16 32)
  %103 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %101, i16 32)
  %104 = insertelement <2 x i32> undef, i32 %102, i64 0
  %105 = insertelement <2 x i32> %104, i32 %103, i64 1
  %106 = bitcast <2 x i32> %105 to i64
  %107 = icmp sgt i32 %6, 31
  %108 = select i1 %107, i64 %106, i64 0
  %109 = add i64 %108, %98
  %110 = bitcast i64 %109 to <2 x i32>
  %111 = extractelement <2 x i32> %110, i64 0
  %112 = extractelement <2 x i32> %110, i64 1
  %113 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %111, i16 1)
  %114 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %112, i16 1)
  %115 = insertelement <2 x i32> undef, i32 %113, i64 0
  %116 = insertelement <2 x i32> %115, i32 %114, i64 1
  %117 = bitcast <2 x i32> %116 to i64
  %118 = icmp eq i32 %6, 0
  %119 = select i1 %118, i64 0, i64 %117
  %120 = icmp eq i32 %6, 63
  br i1 %120, label %121, label %124

121:                                              ; preds = %7
  %122 = add i64 %29, %117
  %123 = bitcast ptr addrspace(3) %34 to ptr addrspace(3)
  store i64 %122, ptr addrspace(3) %123, align 8
  br label %124

124:                                              ; preds = %7, %121
  tail call void @air.wg.barrier(i32 2, i32 1)
  %125 = icmp eq i64 %30, 0
  br i1 %125, label %126, label %186

126:                                              ; preds = %124
  %127 = bitcast ptr addrspace(3) %43 to ptr addrspace(3)
  %128 = load i64, ptr addrspace(3) %127, align 8
  %129 = bitcast i64 %128 to <2 x i32>
  %130 = extractelement <2 x i32> %129, i64 0
  %131 = extractelement <2 x i32> %129, i64 1
  %132 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %130, i16 1)
  %133 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %131, i16 1)
  %134 = insertelement <2 x i32> undef, i32 %132, i64 0
  %135 = insertelement <2 x i32> %134, i32 %133, i64 1
  %136 = bitcast <2 x i32> %135 to i64
  %137 = select i1 %52, i64 %136, i64 0
  %138 = add i64 %137, %128
  %139 = bitcast i64 %138 to <2 x i32>
  %140 = extractelement <2 x i32> %139, i64 0
  %141 = extractelement <2 x i32> %139, i64 1
  %142 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %140, i16 2)
  %143 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %141, i16 2)
  %144 = insertelement <2 x i32> undef, i32 %142, i64 0
  %145 = insertelement <2 x i32> %144, i32 %143, i64 1
  %146 = bitcast <2 x i32> %145 to i64
  %147 = select i1 %63, i64 %146, i64 0
  %148 = add i64 %147, %138
  %149 = bitcast i64 %148 to <2 x i32>
  %150 = extractelement <2 x i32> %149, i64 0
  %151 = extractelement <2 x i32> %149, i64 1
  %152 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %150, i16 4)
  %153 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %151, i16 4)
  %154 = insertelement <2 x i32> undef, i32 %152, i64 0
  %155 = insertelement <2 x i32> %154, i32 %153, i64 1
  %156 = bitcast <2 x i32> %155 to i64
  %157 = select i1 %74, i64 %156, i64 0
  %158 = add i64 %157, %148
  %159 = bitcast i64 %158 to <2 x i32>
  %160 = extractelement <2 x i32> %159, i64 0
  %161 = extractelement <2 x i32> %159, i64 1
  %162 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %160, i16 8)
  %163 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %161, i16 8)
  %164 = insertelement <2 x i32> undef, i32 %162, i64 0
  %165 = insertelement <2 x i32> %164, i32 %163, i64 1
  %166 = bitcast <2 x i32> %165 to i64
  %167 = select i1 %85, i64 %166, i64 0
  %168 = add i64 %167, %158
  %169 = bitcast i64 %168 to <2 x i32>
  %170 = extractelement <2 x i32> %169, i64 0
  %171 = extractelement <2 x i32> %169, i64 1
  %172 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %170, i16 16)
  %173 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %171, i16 16)
  %174 = insertelement <2 x i32> undef, i32 %172, i64 0
  %175 = insertelement <2 x i32> %174, i32 %173, i64 1
  %176 = bitcast <2 x i32> %175 to i64
  %177 = select i1 %96, i64 %176, i64 0
  %178 = add i64 %177, %168
  %179 = bitcast i64 %178 to <2 x i32>
  %180 = extractelement <2 x i32> %179, i64 0
  %181 = extractelement <2 x i32> %179, i64 1
  %182 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %180, i16 32)
  %183 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %181, i16 32)
  br i1 %39, label %184, label %186

184:                                              ; preds = %126
  %185 = bitcast ptr addrspace(3) %43 to ptr addrspace(3)
  store i64 %178, ptr addrspace(3) %185, align 8
  br label %186

186:                                              ; preds = %124, %184, %126
  tail call void @air.wg.barrier(i32 2, i32 1)
  br i1 %125, label %191, label %187

187:                                              ; preds = %186
  %188 = bitcast ptr addrspace(3) %37 to ptr addrspace(3)
  %189 = load i64, ptr addrspace(3) %188, align 8
  %190 = add i64 %189, %119
  br label %191

191:                                              ; preds = %186, %187
  %192 = phi i64 [ %190, %187 ], [ %119, %186 ]
  %193 = icmp slt i64 %18, %9
  br i1 %193, label %194, label %196

194:                                              ; preds = %191
  %195 = bitcast ptr addrspace(1) %21 to ptr addrspace(1)
  store i64 %192, ptr addrspace(1) %195, align 8
  br label %196

196:                                              ; preds = %191, %194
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
