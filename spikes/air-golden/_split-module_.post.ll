; ModuleID = '<split-module>'
source_filename = "test_prefix_sum.mojo"
target datalayout = "e-p:64:64:64-i1:8:8-i8:8:8-i16:16:16-i32:32:32-i64:64:64-f32:32:32-f64:64:64-v16:16:16-v24:32:32-v32:32:32-v48:64:64-v64:64:64-v96:128:128-v128:128:128-v192:256:256-v256:256:256-v512:512:512-v1024:1024:1024-n8:16:32"
target triple = "air64-apple-macosx14.2.0"

@test_prefix_sum_block_prefix_su6A6A_cc33cdcf094d1773._global_alloc_0._gpu_shared_mem = internal addrspace(3) global [64 x i64] undef, align 8

; Function Attrs: convergent mustprogress nounwind willreturn
declare void @air.wg.barrier(i32, i32) #0

; Function Attrs: convergent mustprogress nounwind willreturn
declare i32 @air.simd_shuffle_up.u.i32(i32, i16) #0

define void @test_prefix_sum_block_prefix_su6A6A_cc33cdcf094d1773(ptr addrspace(1) nofree noundef writeonly "air-buffer-no-alias" %0, ptr addrspace(1) nofree noundef readonly "air-buffer-no-alias" %1, ptr addrspace(2) noundef %2, i32 %3, <3 x i32> %4, <3 x i32> %5, <3 x i32> %6) {
  %8 = bitcast ptr addrspace(2) %2 to ptr addrspace(2)
  %.val = load i32, ptr addrspace(2) %8, align 4
  %9 = icmp sgt i32 %3, 15
  %10 = icmp sgt i32 %3, 7
  %11 = icmp sgt i32 %3, 3
  %12 = icmp sgt i32 %3, 1
  %13 = icmp sgt i32 %3, 0
  %14 = icmp slt i32 %3, 13
  %15 = sext i32 %.val to i64
  %16 = extractelement <3 x i32> %4, i32 0
  %17 = zext i32 %16 to i64
  %18 = extractelement <3 x i32> %5, i32 0
  %19 = zext i32 %18 to i64
  %20 = extractelement <3 x i32> %6, i32 0
  %21 = sext i32 %20 to i64
  %22 = mul nsw i64 %21, %19
  %23 = add nsw i64 %22, %17
  %24 = bitcast ptr addrspace(1) %0 to ptr addrspace(1)
  %25 = getelementptr inbounds [8 x i8], ptr addrspace(1) %24, i64 %23
  %26 = bitcast ptr addrspace(1) %25 to ptr addrspace(1)
  %.not = icmp slt i64 %23, %15
  br i1 %.not, label %27, label %191

27:                                               ; preds = %7
  %28 = icmp sgt i32 %3, 31
  %29 = bitcast ptr addrspace(1) %1 to ptr addrspace(1)
  %30 = getelementptr inbounds [8 x i8], ptr addrspace(1) %29, i64 %23
  %31 = bitcast ptr addrspace(1) %30 to ptr addrspace(1)
  %32 = sext i32 %3 to i64
  %33 = icmp eq i32 %3, 0
  %34 = icmp eq i32 %3, 63
  %35 = bitcast ptr addrspace(1) %31 to ptr addrspace(1)
  %36 = load i64, ptr addrspace(1) %35, align 8
  %37 = lshr i64 %17, 6
  %38 = bitcast ptr addrspace(3) @test_prefix_sum_block_prefix_su6A6A_cc33cdcf094d1773._global_alloc_0._gpu_shared_mem to ptr addrspace(3)
  %39 = bitcast ptr addrspace(3) %38 to ptr addrspace(3)
  %40 = getelementptr [8 x i8], ptr addrspace(3) %39, i64 %37
  %41 = bitcast ptr addrspace(3) %40 to ptr addrspace(3)
  %42 = bitcast ptr addrspace(3) %41 to ptr addrspace(3)
  %43 = getelementptr i8, ptr addrspace(3) %42, i64 -8
  %44 = bitcast ptr addrspace(3) %43 to ptr addrspace(3)
  %45 = bitcast ptr addrspace(3) @test_prefix_sum_block_prefix_su6A6A_cc33cdcf094d1773._global_alloc_0._gpu_shared_mem to ptr addrspace(3)
  %46 = bitcast ptr addrspace(3) %45 to ptr addrspace(3)
  %47 = getelementptr inbounds [8 x i8], ptr addrspace(3) %46, i64 %32
  %48 = bitcast ptr addrspace(3) %47 to ptr addrspace(3)
  %49 = bitcast i64 %36 to <2 x i32>
  %50 = extractelement <2 x i32> %49, i64 0
  %51 = extractelement <2 x i32> %49, i64 1
  %52 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %50, i16 1)
  %53 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %51, i16 1)
  %54 = insertelement <2 x i32> undef, i32 %52, i64 0
  %55 = insertelement <2 x i32> %54, i32 %53, i64 1
  %56 = bitcast <2 x i32> %55 to i64
  %57 = select i1 %13, i64 %56, i64 0
  %58 = add i64 %57, %36
  %59 = bitcast i64 %58 to <2 x i32>
  %60 = extractelement <2 x i32> %59, i64 0
  %61 = extractelement <2 x i32> %59, i64 1
  %62 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %60, i16 2)
  %63 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %61, i16 2)
  %64 = insertelement <2 x i32> undef, i32 %62, i64 0
  %65 = insertelement <2 x i32> %64, i32 %63, i64 1
  %66 = bitcast <2 x i32> %65 to i64
  %67 = select i1 %12, i64 %66, i64 0
  %68 = add i64 %67, %58
  %69 = bitcast i64 %68 to <2 x i32>
  %70 = extractelement <2 x i32> %69, i64 0
  %71 = extractelement <2 x i32> %69, i64 1
  %72 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %70, i16 4)
  %73 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %71, i16 4)
  %74 = insertelement <2 x i32> undef, i32 %72, i64 0
  %75 = insertelement <2 x i32> %74, i32 %73, i64 1
  %76 = bitcast <2 x i32> %75 to i64
  %77 = select i1 %11, i64 %76, i64 0
  %78 = add i64 %77, %68
  %79 = bitcast i64 %78 to <2 x i32>
  %80 = extractelement <2 x i32> %79, i64 0
  %81 = extractelement <2 x i32> %79, i64 1
  %82 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %80, i16 8)
  %83 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %81, i16 8)
  %84 = insertelement <2 x i32> undef, i32 %82, i64 0
  %85 = insertelement <2 x i32> %84, i32 %83, i64 1
  %86 = bitcast <2 x i32> %85 to i64
  %87 = select i1 %10, i64 %86, i64 0
  %88 = add i64 %87, %78
  %89 = bitcast i64 %88 to <2 x i32>
  %90 = extractelement <2 x i32> %89, i64 0
  %91 = extractelement <2 x i32> %89, i64 1
  %92 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %90, i16 16)
  %93 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %91, i16 16)
  %94 = insertelement <2 x i32> undef, i32 %92, i64 0
  %95 = insertelement <2 x i32> %94, i32 %93, i64 1
  %96 = bitcast <2 x i32> %95 to i64
  %97 = select i1 %9, i64 %96, i64 0
  %98 = add i64 %97, %88
  %99 = bitcast i64 %98 to <2 x i32>
  %100 = extractelement <2 x i32> %99, i64 0
  %101 = extractelement <2 x i32> %99, i64 1
  %102 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %100, i16 32)
  %103 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %101, i16 32)
  %104 = insertelement <2 x i32> undef, i32 %102, i64 0
  %105 = insertelement <2 x i32> %104, i32 %103, i64 1
  %106 = bitcast <2 x i32> %105 to i64
  %107 = select i1 %28, i64 %106, i64 0
  %108 = add i64 %107, %98
  %109 = bitcast i64 %108 to <2 x i32>
  %110 = extractelement <2 x i32> %109, i64 0
  %111 = extractelement <2 x i32> %109, i64 1
  %112 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %110, i16 1)
  %113 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %111, i16 1)
  %114 = insertelement <2 x i32> undef, i32 %112, i64 0
  %115 = insertelement <2 x i32> %114, i32 %113, i64 1
  %116 = bitcast <2 x i32> %115 to i64
  %117 = select i1 %33, i64 0, i64 %116
  br i1 %34, label %118, label %121

118:                                              ; preds = %27
  %119 = add i64 %36, %116
  %120 = bitcast ptr addrspace(3) %41 to ptr addrspace(3)
  store i64 %119, ptr addrspace(3) %120, align 8
  br label %121

121:                                              ; preds = %27, %118
  tail call void @air.wg.barrier(i32 2, i32 1)
  %122 = icmp eq i64 %37, 0
  br i1 %122, label %123, label %183

123:                                              ; preds = %121
  %124 = bitcast ptr addrspace(3) %48 to ptr addrspace(3)
  %125 = load i64, ptr addrspace(3) %124, align 8
  %126 = bitcast i64 %125 to <2 x i32>
  %127 = extractelement <2 x i32> %126, i64 0
  %128 = extractelement <2 x i32> %126, i64 1
  %129 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %127, i16 1)
  %130 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %128, i16 1)
  %131 = insertelement <2 x i32> undef, i32 %129, i64 0
  %132 = insertelement <2 x i32> %131, i32 %130, i64 1
  %133 = bitcast <2 x i32> %132 to i64
  %134 = select i1 %13, i64 %133, i64 0
  %135 = add i64 %134, %125
  %136 = bitcast i64 %135 to <2 x i32>
  %137 = extractelement <2 x i32> %136, i64 0
  %138 = extractelement <2 x i32> %136, i64 1
  %139 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %137, i16 2)
  %140 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %138, i16 2)
  %141 = insertelement <2 x i32> undef, i32 %139, i64 0
  %142 = insertelement <2 x i32> %141, i32 %140, i64 1
  %143 = bitcast <2 x i32> %142 to i64
  %144 = select i1 %12, i64 %143, i64 0
  %145 = add i64 %144, %135
  %146 = bitcast i64 %145 to <2 x i32>
  %147 = extractelement <2 x i32> %146, i64 0
  %148 = extractelement <2 x i32> %146, i64 1
  %149 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %147, i16 4)
  %150 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %148, i16 4)
  %151 = insertelement <2 x i32> undef, i32 %149, i64 0
  %152 = insertelement <2 x i32> %151, i32 %150, i64 1
  %153 = bitcast <2 x i32> %152 to i64
  %154 = select i1 %11, i64 %153, i64 0
  %155 = add i64 %154, %145
  %156 = bitcast i64 %155 to <2 x i32>
  %157 = extractelement <2 x i32> %156, i64 0
  %158 = extractelement <2 x i32> %156, i64 1
  %159 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %157, i16 8)
  %160 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %158, i16 8)
  %161 = insertelement <2 x i32> undef, i32 %159, i64 0
  %162 = insertelement <2 x i32> %161, i32 %160, i64 1
  %163 = bitcast <2 x i32> %162 to i64
  %164 = select i1 %10, i64 %163, i64 0
  %165 = add i64 %164, %155
  %166 = bitcast i64 %165 to <2 x i32>
  %167 = extractelement <2 x i32> %166, i64 0
  %168 = extractelement <2 x i32> %166, i64 1
  %169 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %167, i16 16)
  %170 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %168, i16 16)
  %171 = insertelement <2 x i32> undef, i32 %169, i64 0
  %172 = insertelement <2 x i32> %171, i32 %170, i64 1
  %173 = bitcast <2 x i32> %172 to i64
  %174 = select i1 %9, i64 %173, i64 0
  %175 = add i64 %174, %165
  %176 = bitcast i64 %175 to <2 x i32>
  %177 = extractelement <2 x i32> %176, i64 0
  %178 = extractelement <2 x i32> %176, i64 1
  %179 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %177, i16 32)
  %180 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %178, i16 32)
  br i1 %14, label %181, label %183

181:                                              ; preds = %123
  %182 = bitcast ptr addrspace(3) %48 to ptr addrspace(3)
  store i64 %175, ptr addrspace(3) %182, align 8
  br label %183

183:                                              ; preds = %121, %181, %123
  tail call void @air.wg.barrier(i32 2, i32 1)
  br i1 %122, label %188, label %184

184:                                              ; preds = %183
  %185 = bitcast ptr addrspace(3) %44 to ptr addrspace(3)
  %186 = load i64, ptr addrspace(3) %185, align 8
  %187 = add i64 %186, %117
  br label %188

188:                                              ; preds = %183, %184
  %189 = phi i64 [ %187, %184 ], [ %117, %183 ]
  %190 = bitcast ptr addrspace(1) %26 to ptr addrspace(1)
  store i64 %189, ptr addrspace(1) %190, align 8
  br label %191

191:                                              ; preds = %7, %188
  ret void
}

attributes #0 = { convergent mustprogress nounwind willreturn }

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
!16 = !{i32 3, !"air.thread_index_in_simdgroup", !"air.arg_type_name", !"uint", !"air.arg_name", !"thread_index_in_simdgroup"}
!17 = !{i32 4, !"air.thread_position_in_threadgroup", !"air.arg_type_name", !"uint3", !"air.arg_name", !"thread_position_in_threadgroup"}
!18 = !{i32 5, !"air.threadgroup_position_in_grid", !"air.arg_type_name", !"uint3", !"air.arg_name", !"threadgroup_position_in_grid"}
!19 = !{i32 6, !"air.threads_per_threadgroup", !"air.arg_type_name", !"uint3", !"air.arg_name", !"threads_per_threadgroup"}
!20 = !{i32 2, i32 6, i32 0}
!21 = !{!"Metal", i32 3, i32 1, i32 0}
!22 = !{!"air.compile.denorms_disable"}
!23 = !{!"mojo-kernel"}
!24 = !{!"MacVegaFork AIR backend (KGEN)"}
