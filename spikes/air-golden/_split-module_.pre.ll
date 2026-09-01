; ModuleID = '<split-module>'
source_filename = "test_prefix_sum.mojo"
target datalayout = "e-p:64:64:64-i1:8:8-i8:8:8-i16:16:16-i32:32:32-i64:64:64-f32:32:32-f64:64:64-v16:16:16-v24:32:32-v32:32:32-v48:64:64-v64:64:64-v96:128:128-v128:128:128-v192:256:256-v256:256:256-v512:512:512-v1024:1024:1024-n8:16:32"
target triple = "air64-apple-macosx14.2.0"

; Function Attrs: convergent mustprogress nounwind willreturn
declare i32 @air.simd_shuffle_up.u.i32(i32, i16) #0

define void @test_prefix_sum_warp_prefix_sum6A6A_a43f49a3f095182d(ptr addrspace(1) nofree noundef writeonly "air-buffer-no-alias" %0, ptr addrspace(1) nofree noundef readonly "air-buffer-no-alias" %1, ptr addrspace(2) noundef %2, i32 %3, <3 x i32> %4, <3 x i32> %5, <3 x i32> %6) {
  %.val = load i32, ptr addrspace(2) %2, align 4
  %8 = sext i32 %.val to i64
  %9 = extractelement <3 x i32> %4, i32 0
  %10 = zext i32 %9 to i64
  %11 = extractelement <3 x i32> %5, i32 0
  %12 = zext i32 %11 to i64
  %13 = extractelement <3 x i32> %6, i32 0
  %14 = sext i32 %13 to i64
  %15 = mul nsw i64 %14, %12
  %16 = add nsw i64 %15, %10
  %.not = icmp slt i64 %16, %8
  br i1 %.not, label %17, label %97

17:                                               ; preds = %7
  %18 = getelementptr inbounds [8 x i8], ptr addrspace(1) %0, i64 %16
  %19 = getelementptr inbounds [8 x i8], ptr addrspace(1) %1, i64 %16
  %20 = icmp sgt i32 %3, 0
  %21 = icmp sgt i32 %3, 1
  %22 = icmp sgt i32 %3, 3
  %23 = icmp sgt i32 %3, 7
  %24 = icmp sgt i32 %3, 15
  %25 = icmp sgt i32 %3, 31
  %26 = icmp eq i32 %3, 0
  %27 = load i64, ptr addrspace(1) %19, align 8
  %28 = bitcast i64 %27 to <2 x i32>
  %29 = extractelement <2 x i32> %28, i64 0
  %30 = extractelement <2 x i32> %28, i64 1
  %31 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %29, i16 1)
  %32 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %30, i16 1)
  %33 = insertelement <2 x i32> poison, i32 %31, i64 0
  %34 = insertelement <2 x i32> %33, i32 %32, i64 1
  %35 = bitcast <2 x i32> %34 to i64
  %36 = select i1 %20, i64 %35, i64 0
  %37 = add i64 %36, %27
  %38 = bitcast i64 %37 to <2 x i32>
  %39 = extractelement <2 x i32> %38, i64 0
  %40 = extractelement <2 x i32> %38, i64 1
  %41 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %39, i16 2)
  %42 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %40, i16 2)
  %43 = insertelement <2 x i32> poison, i32 %41, i64 0
  %44 = insertelement <2 x i32> %43, i32 %42, i64 1
  %45 = bitcast <2 x i32> %44 to i64
  %46 = select i1 %21, i64 %45, i64 0
  %47 = add i64 %46, %37
  %48 = bitcast i64 %47 to <2 x i32>
  %49 = extractelement <2 x i32> %48, i64 0
  %50 = extractelement <2 x i32> %48, i64 1
  %51 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %49, i16 4)
  %52 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %50, i16 4)
  %53 = insertelement <2 x i32> poison, i32 %51, i64 0
  %54 = insertelement <2 x i32> %53, i32 %52, i64 1
  %55 = bitcast <2 x i32> %54 to i64
  %56 = select i1 %22, i64 %55, i64 0
  %57 = add i64 %56, %47
  %58 = bitcast i64 %57 to <2 x i32>
  %59 = extractelement <2 x i32> %58, i64 0
  %60 = extractelement <2 x i32> %58, i64 1
  %61 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %59, i16 8)
  %62 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %60, i16 8)
  %63 = insertelement <2 x i32> poison, i32 %61, i64 0
  %64 = insertelement <2 x i32> %63, i32 %62, i64 1
  %65 = bitcast <2 x i32> %64 to i64
  %66 = select i1 %23, i64 %65, i64 0
  %67 = add i64 %66, %57
  %68 = bitcast i64 %67 to <2 x i32>
  %69 = extractelement <2 x i32> %68, i64 0
  %70 = extractelement <2 x i32> %68, i64 1
  %71 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %69, i16 16)
  %72 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %70, i16 16)
  %73 = insertelement <2 x i32> poison, i32 %71, i64 0
  %74 = insertelement <2 x i32> %73, i32 %72, i64 1
  %75 = bitcast <2 x i32> %74 to i64
  %76 = select i1 %24, i64 %75, i64 0
  %77 = add i64 %76, %67
  %78 = bitcast i64 %77 to <2 x i32>
  %79 = extractelement <2 x i32> %78, i64 0
  %80 = extractelement <2 x i32> %78, i64 1
  %81 = tail call i32 @air.simd_shuffle_up.u.i32(i32 call i32 @air.simd_shuffle_up.u.i32(i32 %79, i16 32)
  %82 = insertelement <2 x i32> poison, i32 %80, i64 0
  %83 = insertelement <2 x i32> %82, i32 %81, i64 1
  %84 = bitcast <2 x i32> %83 to i64
  %85 = select i1 %25, i64 %84, i64 0
  %86 = add i64 %85, %76
  store i64 %86, ptr addrspace(1) %18, align 8
  br label %87

87:                                               ; preds = %7, %17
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
!10 = !{ptr @test_prefix_sum_warp_prefix_sum6A6A_fc72ec577d46b907, !11, !12}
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
ead_position_in_threadgroup"}
!18 = !{i32 5, !"air.threadgroup_position_in_grid", !"air.arg_type_name", !"uint3", !"air.arg_name", !"threadgroup_position_in_grid"}
!19 = !{i32 6, !"air.threads_per_threadgroup", !"air.arg_type_name", !"uint3", !"air.arg_name", !"threads_per_threadgroup"}
!20 = !{i32 2, i32 6, i32 0}
!21 = !{!"Metal", i32 3, i32 1, i32 0}
!22 = !{!"air.compile.denorms_disable"}
!23 = !{!"mojo-kernel"}
!24 = !{!"MacVegaFork AIR backend (KGEN)"}
 insertelement <2 x i32> poison, i32 %132, i64 0
  %135 = insertelement <2 x i32> %134, i32 %133, i64 1
  %136 = bitcast <2 x i32> %135 to i64
  %137 = select i1 %9, i64 %136, i64 0
  %138 = add i64 %137, %128
  %139 = bitcast i64 %138 to <2 x i32>
  %140 = extractelement <2 x i32> %139, i64 0
  %141 = extractelement <2 x i32> %139, i64 1
  %142 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %140, i16 16)
  %143 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %141, i16 16)
  %144 = insertelement <2 x i32> poison, i32 %142, i64 0
  %145 = insertelement <2 x i32> %144, i32 %143, i64 1
  %146 = bitcast <2 x i32> %145 to i64
  %147 = select i1 %8, i64 %146, i64 0
  %148 = add i64 %147, %138
  %149 = bitcast i64 %148 to <2 x i32>
  %150 = extractelement <2 x i32> %149, i64 0
  %151 = extractelement <2 x i32> %149, i64 1
  %152 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %150, i16 32)
  %153 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %151, ihuffle_up.u.i32(i32 %152, i16 16)
  %155 = insertelement <2 x i32> poison, i32 %153, i64 0
  %156 = insertelement <2 x i32> %155, i32 %154, i64 1
  %157 = bitcast <2 x i32> %156 to i64
  %158 = select i1 %8, i64 %157, i64 0
  %159 = add i64 %158, %149
  %160 = bitcast i64 %159 to <2 x i32>
  %161 = extractelement <2 x i32> %160, i64 0
  %162 = extractelement <2 x i32> %160, i64 1
  %163 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %161, i16 32)
  %164 = tail call i32 @air.simd_shuffle_up.u.i32(i32 %162, i16 32)
  br i1 %13, label %165, label %166

165:                                              ; preds = %108
  store i64 %159, ptr addrspace(3) %34, align 8
  br label %166

166:                                              ; preds = %106, %165, %108
  tail call void @air.wg.barrier(i32 2, i32 1)
  br i1 %107, label %170, label %167

167:                                              ; preds = %166
  %168 = load i64, ptr addrspace(3) %33, align 8
  %169 = add i64 %168, %103
  br label %170

170:                                              ; preds = %166, %167
  %171 = phi i64 [ %169, %167 ], [ %103, %166 ]
  store i64 %171, ptr addrspace(1) %23, align 8
  br label %172

172:                                              ; preds = %7, %170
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
