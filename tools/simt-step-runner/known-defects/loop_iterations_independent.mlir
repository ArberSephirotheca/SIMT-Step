// Known defect 1 (Design.md): lanes in different iterations of one loop
// instance wait for each other. A generated program, not reduced yet.
//
// simt-step-runner --lanes=4 --subgroup-width=4 --random-schedule
//   --schedule-seed=N [--collective-mem | --sync-mem] <this file>
// deadlocks on 11 (25 with --collective-mem, 23 with --sync-mem) of seeds
// 1-40 at aee5ad186. With --collective-mem and seed 3, lane 0 waits at a wave
// op in iteration 0 of a loop for lane 3, which left that iteration from
// inside an if, while lane 3 waits for lane 0 in iteration 2.
module {
  func.func @main(%buf: !simt_step.resource<Global, i32>) {
    %tid = "simt_step.dispatch_thread_id"() : () -> i32
    %true = arith.constant true
    %false = arith.constant false
    %c0 = arith.constant 0 : i32
    %c1 = arith.constant 1 : i32
    %c2 = arith.constant 2 : i32
    %c3 = arith.constant 3 : i32
    %c4 = arith.constant 4 : i32
    %c5 = arith.constant 5 : i32
    %c7 = arith.constant 7 : i32
    %c10 = arith.constant 10 : i32
    %c11 = arith.constant 11 : i32
    %c12 = arith.constant 12 : i32
    %c13 = arith.constant 13 : i32
    %c20 = arith.constant 20 : i32
    %c21 = arith.constant 21 : i32
    %c22 = arith.constant 22 : i32
    %c23 = arith.constant 23 : i32
    %c30 = arith.constant 30 : i32
    %c31 = arith.constant 31 : i32
    %c32 = arith.constant 32 : i32
    %c33 = arith.constant 33 : i32
    %c100 = arith.constant 100 : i32
    %c101 = arith.constant 101 : i32
    %c102 = arith.constant 102 : i32
    %c103 = arith.constant 103 : i32
    %c110 = arith.constant 110 : i32
    %c111 = arith.constant 111 : i32
    %c112 = arith.constant 112 : i32
    %c113 = arith.constant 113 : i32
    %c120 = arith.constant 120 : i32
    %c121 = arith.constant 121 : i32
    %c122 = arith.constant 122 : i32
    %c123 = arith.constant 123 : i32
    %c130 = arith.constant 130 : i32
    %c131 = arith.constant 131 : i32
    %c132 = arith.constant 132 : i32
    %c133 = arith.constant 133 : i32
    %c200 = arith.constant 200 : i32
    %c201 = arith.constant 201 : i32
    %c202 = arith.constant 202 : i32
    %c210 = arith.constant 210 : i32
    %c211 = arith.constant 211 : i32
    %c212 = arith.constant 212 : i32
    %c213 = arith.constant 213 : i32
    %c220 = arith.constant 220 : i32
    %c221 = arith.constant 221 : i32
    %c222 = arith.constant 222 : i32
    %c223 = arith.constant 223 : i32
    %c230 = arith.constant 230 : i32
    %c231 = arith.constant 231 : i32
    %c232 = arith.constant 232 : i32
    %c233 = arith.constant 233 : i32
    %c300 = arith.constant 300 : i32
    %c301 = arith.constant 301 : i32
    %c302 = arith.constant 302 : i32
    %c303 = arith.constant 303 : i32
    %c310 = arith.constant 310 : i32
    %c311 = arith.constant 311 : i32
    %c312 = arith.constant 312 : i32
    %c313 = arith.constant 313 : i32
    %c320 = arith.constant 320 : i32
    %c321 = arith.constant 321 : i32
    %c322 = arith.constant 322 : i32
    %c323 = arith.constant 323 : i32
    %c330 = arith.constant 330 : i32
    %c331 = arith.constant 331 : i32
    %c332 = arith.constant 332 : i32
    %c333 = arith.constant 333 : i32
    %c1000 = arith.constant 1000 : i32
    %c2000 = arith.constant 2000 : i32
    %c3000 = arith.constant 3000 : i32
    %c4000 = arith.constant 4000 : i32
    %c5000 = arith.constant 5000 : i32
    %c6000 = arith.constant 6000 : i32
    %c7000 = arith.constant 7000 : i32
    %c8000 = arith.constant 8000 : i32
    %c9000 = arith.constant 9000 : i32
    %c10000 = arith.constant 10000 : i32
    %c11000 = arith.constant 11000 : i32
    %c12000 = arith.constant 12000 : i32
    %c13000 = arith.constant 13000 : i32
    %c14000 = arith.constant 14000 : i32
    %c15000 = arith.constant 15000 : i32
    %c16000 = arith.constant 16000 : i32
    %c17000 = arith.constant 17000 : i32
    %c18000 = arith.constant 18000 : i32
    %c19000 = arith.constant 19000 : i32
      %r4 = "simt_step.loop"(%c0) ({
      ^bb0(%p1: i32):
        %cnd5 = arith.cmpi slt, %p1, %c3 : i32
        "simt_step.condition"(%cnd5, %p1) : (i1, i32) -> ()
      }, {
      ^bb0(%i2: i32):
        %nx3 = arith.addi %i2, %c1 : i32
        %m6 = arith.muli %i2, %c10 : i32
        %k7 = arith.addi %tid, %m6 : i32
        %q8 = arith.cmpi eq, %k7, %c0 : i32
        %q9 = arith.cmpi eq, %k7, %c11 : i32
        %o10 = arith.ori %q8, %q9 : i1
        %q11 = arith.cmpi eq, %k7, %c13 : i32
        %o12 = arith.ori %o10, %q11 : i1
        %q13 = arith.cmpi eq, %k7, %c33 : i32
        %o14 = arith.ori %o12, %q13 : i1
        %s15 = arith.select %o14, %c0, %c2 : i32
        %m16 = arith.muli %i2, %c10 : i32
        %k17 = arith.addi %tid, %m16 : i32
        %q18 = arith.cmpi eq, %k17, %c30 : i32
        %q19 = arith.cmpi eq, %k17, %c31 : i32
        %o20 = arith.ori %q18, %q19 : i1
        %q21 = arith.cmpi eq, %k17, %c12 : i32
        %o22 = arith.ori %o20, %q21 : i1
        %q23 = arith.cmpi eq, %k17, %c23 : i32
        %o24 = arith.ori %o22, %q23 : i1
        %s25 = arith.select %o24, %c4, %s15 : i32
        %m26 = arith.muli %i2, %c10 : i32
        %k27 = arith.addi %tid, %m26 : i32
        %q28 = arith.cmpi eq, %k27, %c10 : i32
        %q29 = arith.cmpi eq, %k27, %c2 : i32
        %o30 = arith.ori %q28, %q29 : i1
        %q31 = arith.cmpi eq, %k27, %c22 : i32
        %o32 = arith.ori %o30, %q31 : i1
        %s33 = arith.select %o32, %c7, %s25 : i32
        "simt_step.switch"(%s33) ({
        ^bb0:
          %r37 = "simt_step.loop"(%c0) ({
          ^bb0(%p34: i32):
            %m38 = arith.muli %i2, %c10 : i32
            %k39 = arith.addi %tid, %m38 : i32
            %q40 = arith.cmpi eq, %k39, %c30 : i32
            %q41 = arith.cmpi eq, %k39, %c31 : i32
            %o42 = arith.ori %q40, %q41 : i1
            %q43 = arith.cmpi eq, %k39, %c2 : i32
            %o44 = arith.ori %o42, %q43 : i1
            %q45 = arith.cmpi eq, %k39, %c3 : i32
            %o46 = arith.ori %o44, %q45 : i1
            %q47 = arith.cmpi eq, %k39, %c13 : i32
            %o48 = arith.ori %o46, %q47 : i1
            %q49 = arith.cmpi eq, %k39, %c23 : i32
            %o50 = arith.ori %o48, %q49 : i1
            %s51 = arith.select %o50, %c1, %c2 : i32
            %m52 = arith.muli %i2, %c10 : i32
            %k53 = arith.addi %tid, %m52 : i32
            %q54 = arith.cmpi eq, %k53, %c10 : i32
            %q55 = arith.cmpi eq, %k53, %c20 : i32
            %o56 = arith.ori %q54, %q55 : i1
            %q57 = arith.cmpi eq, %k53, %c11 : i32
            %o58 = arith.ori %o56, %q57 : i1
            %q59 = arith.cmpi eq, %k53, %c33 : i32
            %o60 = arith.ori %o58, %q59 : i1
            %s61 = arith.select %o60, %c3, %s51 : i32
            %cnd62 = arith.cmpi slt, %p34, %s61 : i32
            "simt_step.condition"(%cnd62, %p34) : (i1, i32) -> ()
          }, {
          ^bb0(%i35: i32):
            %nx36 = arith.addi %i35, %c1 : i32
            %m63 = arith.muli %i2, %c10 : i32
            %k64 = arith.addi %tid, %m63 : i32
            %m65 = arith.muli %i35, %c100 : i32
            %k66 = arith.addi %k64, %m65 : i32
            %cb67 = "simt_step.wave_count_bits"(%true) : (i1) -> i32
            %a68 = arith.addi %c1000, %tid : i32
            %m69 = arith.muli %i2, %c100 : i32
            %a70 = arith.addi %a68, %m69 : i32
            %m71 = arith.muli %i35, %c10 : i32
            %a72 = arith.addi %a70, %m71 : i32
            "simt_step.buffer.store"(%buf, %a72, %cb67) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
            "simt_step.yield"(%nx36) : (i32) -> ()
          }) : (i32) -> i32
          "simt_step.yield"() {fallthrough = true} : () -> ()
        ^bb1:
          %m73 = arith.muli %i2, %c10 : i32
          %k74 = arith.addi %tid, %m73 : i32
          %q75 = arith.cmpi eq, %k74, %c0 : i32
          %q76 = arith.cmpi eq, %k74, %c30 : i32
          %o77 = arith.ori %q75, %q76 : i1
          %q78 = arith.cmpi eq, %k74, %c21 : i32
          %o79 = arith.ori %o77, %q78 : i1
          %q80 = arith.cmpi eq, %k74, %c2 : i32
          %o81 = arith.ori %o79, %q80 : i1
          %q82 = arith.cmpi eq, %k74, %c12 : i32
          %o83 = arith.ori %o81, %q82 : i1
          %q84 = arith.cmpi eq, %k74, %c22 : i32
          %o85 = arith.ori %o83, %q84 : i1
          %s86 = arith.select %o85, %c7, %c3 : i32
          %m87 = arith.muli %i2, %c10 : i32
          %k88 = arith.addi %tid, %m87 : i32
          %q89 = arith.cmpi eq, %k88, %c10 : i32
          %q90 = arith.cmpi eq, %k88, %c32 : i32
          %o91 = arith.ori %q89, %q90 : i1
          %q92 = arith.cmpi eq, %k88, %c3 : i32
          %o93 = arith.ori %o91, %q92 : i1
          %s94 = arith.select %o93, %c0, %s86 : i32
          "simt_step.switch"(%s94) ({
          ^bb0:
            %m95 = arith.muli %i2, %c10 : i32
            %k96 = arith.addi %tid, %m95 : i32
            %cb97 = "simt_step.wave_count_bits"(%true) : (i1) -> i32
            %a98 = arith.addi %c2000, %tid : i32
            %m99 = arith.muli %i2, %c100 : i32
            %a100 = arith.addi %a98, %m99 : i32
            "simt_step.buffer.store"(%buf, %a100, %cb97) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
            %r104 = "simt_step.loop"(%c0) ({
            ^bb0(%p101: i32):
              %m105 = arith.muli %i2, %c10 : i32
              %k106 = arith.addi %tid, %m105 : i32
              %q107 = arith.cmpi eq, %k106, %c10 : i32
              %q108 = arith.cmpi eq, %k106, %c22 : i32
              %o109 = arith.ori %q107, %q108 : i1
              %q110 = arith.cmpi eq, %k106, %c32 : i32
              %o111 = arith.ori %o109, %q110 : i1
              %q112 = arith.cmpi eq, %k106, %c3 : i32
              %o113 = arith.ori %o111, %q112 : i1
              %q114 = arith.cmpi eq, %k106, %c13 : i32
              %o115 = arith.ori %o113, %q114 : i1
              %s116 = arith.select %o115, %c1, %c3 : i32
              %m117 = arith.muli %i2, %c10 : i32
              %k118 = arith.addi %tid, %m117 : i32
              %q119 = arith.cmpi eq, %k118, %c1 : i32
              %q120 = arith.cmpi eq, %k118, %c21 : i32
              %o121 = arith.ori %q119, %q120 : i1
              %q122 = arith.cmpi eq, %k118, %c31 : i32
              %o123 = arith.ori %o121, %q122 : i1
              %s124 = arith.select %o123, %c2, %s116 : i32
              %cnd125 = arith.cmpi slt, %p101, %s124 : i32
              "simt_step.condition"(%cnd125, %p101) : (i1, i32) -> ()
            }, {
            ^bb0(%i102: i32):
              %nx103 = arith.addi %i102, %c1 : i32
              %m126 = arith.muli %i2, %c10 : i32
              %k127 = arith.addi %tid, %m126 : i32
              %m128 = arith.muli %i102, %c100 : i32
              %k129 = arith.addi %k127, %m128 : i32
              %q130 = arith.cmpi eq, %k129, %c100 : i32
              %q131 = arith.cmpi eq, %k129, %c300 : i32
              %o132 = arith.ori %q130, %q131 : i1
              %q133 = arith.cmpi eq, %k129, %c10 : i32
              %o134 = arith.ori %o132, %q133 : i1
              %q135 = arith.cmpi eq, %k129, %c110 : i32
              %o136 = arith.ori %o134, %q135 : i1
              %q137 = arith.cmpi eq, %k129, %c220 : i32
              %o138 = arith.ori %o136, %q137 : i1
              %q139 = arith.cmpi eq, %k129, %c320 : i32
              %o140 = arith.ori %o138, %q139 : i1
              %q141 = arith.cmpi eq, %k129, %c330 : i32
              %o142 = arith.ori %o140, %q141 : i1
              %q143 = arith.cmpi eq, %k129, %c201 : i32
              %o144 = arith.ori %o142, %q143 : i1
              %q145 = arith.cmpi eq, %k129, %c11 : i32
              %o146 = arith.ori %o144, %q145 : i1
              %q147 = arith.cmpi eq, %k129, %c231 : i32
              %o148 = arith.ori %o146, %q147 : i1
              %q149 = arith.cmpi eq, %k129, %c2 : i32
              %o150 = arith.ori %o148, %q149 : i1
              %q151 = arith.cmpi eq, %k129, %c302 : i32
              %o152 = arith.ori %o150, %q151 : i1
              %q153 = arith.cmpi eq, %k129, %c222 : i32
              %o154 = arith.ori %o152, %q153 : i1
              %q155 = arith.cmpi eq, %k129, %c132 : i32
              %o156 = arith.ori %o154, %q155 : i1
              %q157 = arith.cmpi eq, %k129, %c3 : i32
              %o158 = arith.ori %o156, %q157 : i1
              %q159 = arith.cmpi eq, %k129, %c103 : i32
              %o160 = arith.ori %o158, %q159 : i1
              %q161 = arith.cmpi eq, %k129, %c13 : i32
              %o162 = arith.ori %o160, %q161 : i1
              %q163 = arith.cmpi eq, %k129, %c213 : i32
              %o164 = arith.ori %o162, %q163 : i1
              %q165 = arith.cmpi eq, %k129, %c23 : i32
              %o166 = arith.ori %o164, %q165 : i1
              "simt_step.if"(%o166) ({
                %m167 = arith.muli %i2, %c10 : i32
                %k168 = arith.addi %tid, %m167 : i32
                %m169 = arith.muli %i102, %c100 : i32
                %k170 = arith.addi %k168, %m169 : i32
                %cb171 = "simt_step.wave_count_bits"(%true) : (i1) -> i32
                %a172 = arith.addi %c3000, %tid : i32
                %m173 = arith.muli %i2, %c100 : i32
                %a174 = arith.addi %a172, %m173 : i32
                %m175 = arith.muli %i102, %c10 : i32
                %a176 = arith.addi %a174, %m175 : i32
                "simt_step.buffer.store"(%buf, %a176, %cb171) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
                "simt_step.continue"(%nx103) : (i32) -> ()
              }, {
                "simt_step.yield"() : () -> ()
              }) : (i1) -> ()
              %m177 = arith.muli %i2, %c10 : i32
              %k178 = arith.addi %tid, %m177 : i32
              %m179 = arith.muli %i102, %c100 : i32
              %k180 = arith.addi %k178, %m179 : i32
              %q181 = arith.cmpi eq, %k180, %c200 : i32
              %q182 = arith.cmpi eq, %k180, %c300 : i32
              %o183 = arith.ori %q181, %q182 : i1
              %q184 = arith.cmpi eq, %k180, %c10 : i32
              %o185 = arith.ori %o183, %q184 : i1
              %q186 = arith.cmpi eq, %k180, %c110 : i32
              %o187 = arith.ori %o185, %q186 : i1
              %q188 = arith.cmpi eq, %k180, %c310 : i32
              %o189 = arith.ori %o187, %q188 : i1
              %q190 = arith.cmpi eq, %k180, %c20 : i32
              %o191 = arith.ori %o189, %q190 : i1
              %q192 = arith.cmpi eq, %k180, %c120 : i32
              %o193 = arith.ori %o191, %q192 : i1
              %q194 = arith.cmpi eq, %k180, %c320 : i32
              %o195 = arith.ori %o193, %q194 : i1
              %q196 = arith.cmpi eq, %k180, %c130 : i32
              %o197 = arith.ori %o195, %q196 : i1
              %q198 = arith.cmpi eq, %k180, %c230 : i32
              %o199 = arith.ori %o197, %q198 : i1
              %q200 = arith.cmpi eq, %k180, %c330 : i32
              %o201 = arith.ori %o199, %q200 : i1
              %q202 = arith.cmpi eq, %k180, %c101 : i32
              %o203 = arith.ori %o201, %q202 : i1
              %q204 = arith.cmpi eq, %k180, %c201 : i32
              %o205 = arith.ori %o203, %q204 : i1
              %q206 = arith.cmpi eq, %k180, %c311 : i32
              %o207 = arith.ori %o205, %q206 : i1
              %q208 = arith.cmpi eq, %k180, %c21 : i32
              %o209 = arith.ori %o207, %q208 : i1
              %q210 = arith.cmpi eq, %k180, %c121 : i32
              %o211 = arith.ori %o209, %q210 : i1
              %q212 = arith.cmpi eq, %k180, %c221 : i32
              %o213 = arith.ori %o211, %q212 : i1
              %q214 = arith.cmpi eq, %k180, %c321 : i32
              %o215 = arith.ori %o213, %q214 : i1
              %q216 = arith.cmpi eq, %k180, %c31 : i32
              %o217 = arith.ori %o215, %q216 : i1
              %q218 = arith.cmpi eq, %k180, %c231 : i32
              %o219 = arith.ori %o217, %q218 : i1
              %q220 = arith.cmpi eq, %k180, %c2 : i32
              %o221 = arith.ori %o219, %q220 : i1
              %q222 = arith.cmpi eq, %k180, %c202 : i32
              %o223 = arith.ori %o221, %q222 : i1
              %q224 = arith.cmpi eq, %k180, %c302 : i32
              %o225 = arith.ori %o223, %q224 : i1
              %q226 = arith.cmpi eq, %k180, %c212 : i32
              %o227 = arith.ori %o225, %q226 : i1
              %q228 = arith.cmpi eq, %k180, %c312 : i32
              %o229 = arith.ori %o227, %q228 : i1
              %q230 = arith.cmpi eq, %k180, %c122 : i32
              %o231 = arith.ori %o229, %q230 : i1
              %q232 = arith.cmpi eq, %k180, %c222 : i32
              %o233 = arith.ori %o231, %q232 : i1
              %q234 = arith.cmpi eq, %k180, %c322 : i32
              %o235 = arith.ori %o233, %q234 : i1
              %q236 = arith.cmpi eq, %k180, %c32 : i32
              %o237 = arith.ori %o235, %q236 : i1
              %q238 = arith.cmpi eq, %k180, %c132 : i32
              %o239 = arith.ori %o237, %q238 : i1
              %q240 = arith.cmpi eq, %k180, %c332 : i32
              %o241 = arith.ori %o239, %q240 : i1
              %q242 = arith.cmpi eq, %k180, %c303 : i32
              %o243 = arith.ori %o241, %q242 : i1
              %q244 = arith.cmpi eq, %k180, %c13 : i32
              %o245 = arith.ori %o243, %q244 : i1
              %q246 = arith.cmpi eq, %k180, %c213 : i32
              %o247 = arith.ori %o245, %q246 : i1
              %q248 = arith.cmpi eq, %k180, %c313 : i32
              %o249 = arith.ori %o247, %q248 : i1
              %q250 = arith.cmpi eq, %k180, %c23 : i32
              %o251 = arith.ori %o249, %q250 : i1
              %q252 = arith.cmpi eq, %k180, %c223 : i32
              %o253 = arith.ori %o251, %q252 : i1
              %q254 = arith.cmpi eq, %k180, %c33 : i32
              %o255 = arith.ori %o253, %q254 : i1
              %q256 = arith.cmpi eq, %k180, %c233 : i32
              %o257 = arith.ori %o255, %q256 : i1
              %q258 = arith.cmpi eq, %k180, %c333 : i32
              %o259 = arith.ori %o257, %q258 : i1
              %cb260 = "simt_step.wave_count_bits"(%o259) : (i1) -> i32
              %a261 = arith.addi %c4000, %tid : i32
              %m262 = arith.muli %i2, %c100 : i32
              %a263 = arith.addi %a261, %m262 : i32
              %m264 = arith.muli %i102, %c10 : i32
              %a265 = arith.addi %a263, %m264 : i32
              "simt_step.buffer.store"(%buf, %a265, %cb260) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
              %m266 = arith.muli %i2, %c10 : i32
              %k267 = arith.addi %tid, %m266 : i32
              %m268 = arith.muli %i102, %c100 : i32
              %k269 = arith.addi %k267, %m268 : i32
              %q270 = arith.cmpi eq, %k269, %c300 : i32
              %q271 = arith.cmpi eq, %k269, %c10 : i32
              %o272 = arith.ori %q270, %q271 : i1
              %q273 = arith.cmpi eq, %k269, %c110 : i32
              %o274 = arith.ori %o272, %q273 : i1
              %q275 = arith.cmpi eq, %k269, %c310 : i32
              %o276 = arith.ori %o274, %q275 : i1
              %q277 = arith.cmpi eq, %k269, %c201 : i32
              %o278 = arith.ori %o276, %q277 : i1
              %q279 = arith.cmpi eq, %k269, %c301 : i32
              %o280 = arith.ori %o278, %q279 : i1
              %q281 = arith.cmpi eq, %k269, %c11 : i32
              %o282 = arith.ori %o280, %q281 : i1
              %q283 = arith.cmpi eq, %k269, %c211 : i32
              %o284 = arith.ori %o282, %q283 : i1
              %q285 = arith.cmpi eq, %k269, %c21 : i32
              %o286 = arith.ori %o284, %q285 : i1
              %q287 = arith.cmpi eq, %k269, %c202 : i32
              %o288 = arith.ori %o286, %q287 : i1
              %q289 = arith.cmpi eq, %k269, %c212 : i32
              %o290 = arith.ori %o288, %q289 : i1
              %q291 = arith.cmpi eq, %k269, %c312 : i32
              %o292 = arith.ori %o290, %q291 : i1
              %q293 = arith.cmpi eq, %k269, %c22 : i32
              %o294 = arith.ori %o292, %q293 : i1
              %q295 = arith.cmpi eq, %k269, %c322 : i32
              %o296 = arith.ori %o294, %q295 : i1
              %q297 = arith.cmpi eq, %k269, %c132 : i32
              %o298 = arith.ori %o296, %q297 : i1
              %q299 = arith.cmpi eq, %k269, %c103 : i32
              %o300 = arith.ori %o298, %q299 : i1
              %q301 = arith.cmpi eq, %k269, %c303 : i32
              %o302 = arith.ori %o300, %q301 : i1
              %q303 = arith.cmpi eq, %k269, %c213 : i32
              %o304 = arith.ori %o302, %q303 : i1
              %s305 = arith.select %o304, %c7, %c5 : i32
              %m306 = arith.muli %i2, %c10 : i32
              %k307 = arith.addi %tid, %m306 : i32
              %m308 = arith.muli %i102, %c100 : i32
              %k309 = arith.addi %k307, %m308 : i32
              %q310 = arith.cmpi eq, %k309, %c200 : i32
              %q311 = arith.cmpi eq, %k309, %c210 : i32
              %o312 = arith.ori %q310, %q311 : i1
              %q313 = arith.cmpi eq, %k309, %c120 : i32
              %o314 = arith.ori %o312, %q313 : i1
              %q315 = arith.cmpi eq, %k309, %c220 : i32
              %o316 = arith.ori %o314, %q315 : i1
              %q317 = arith.cmpi eq, %k309, %c330 : i32
              %o318 = arith.ori %o316, %q317 : i1
              %q319 = arith.cmpi eq, %k309, %c111 : i32
              %o320 = arith.ori %o318, %q319 : i1
              %q321 = arith.cmpi eq, %k309, %c31 : i32
              %o322 = arith.ori %o320, %q321 : i1
              %q323 = arith.cmpi eq, %k309, %c102 : i32
              %o324 = arith.ori %o322, %q323 : i1
              %q325 = arith.cmpi eq, %k309, %c12 : i32
              %o326 = arith.ori %o324, %q325 : i1
              %q327 = arith.cmpi eq, %k309, %c222 : i32
              %o328 = arith.ori %o326, %q327 : i1
              %q329 = arith.cmpi eq, %k309, %c32 : i32
              %o330 = arith.ori %o328, %q329 : i1
              %q331 = arith.cmpi eq, %k309, %c332 : i32
              %o332 = arith.ori %o330, %q331 : i1
              %q333 = arith.cmpi eq, %k309, %c3 : i32
              %o334 = arith.ori %o332, %q333 : i1
              %q335 = arith.cmpi eq, %k309, %c223 : i32
              %o336 = arith.ori %o334, %q335 : i1
              %q337 = arith.cmpi eq, %k309, %c133 : i32
              %o338 = arith.ori %o336, %q337 : i1
              %q339 = arith.cmpi eq, %k309, %c333 : i32
              %o340 = arith.ori %o338, %q339 : i1
              %s341 = arith.select %o340, %c0, %s305 : i32
              %m342 = arith.muli %i2, %c10 : i32
              %k343 = arith.addi %tid, %m342 : i32
              %m344 = arith.muli %i102, %c100 : i32
              %k345 = arith.addi %k343, %m344 : i32
              %q346 = arith.cmpi eq, %k345, %c100 : i32
              %q347 = arith.cmpi eq, %k345, %c20 : i32
              %o348 = arith.ori %q346, %q347 : i1
              %q349 = arith.cmpi eq, %k345, %c101 : i32
              %o350 = arith.ori %o348, %q349 : i1
              %q351 = arith.cmpi eq, %k345, %c311 : i32
              %o352 = arith.ori %o350, %q351 : i1
              %q353 = arith.cmpi eq, %k345, %c121 : i32
              %o354 = arith.ori %o352, %q353 : i1
              %q355 = arith.cmpi eq, %k345, %c131 : i32
              %o356 = arith.ori %o354, %q355 : i1
              %q357 = arith.cmpi eq, %k345, %c112 : i32
              %o358 = arith.ori %o356, %q357 : i1
              %q359 = arith.cmpi eq, %k345, %c122 : i32
              %o360 = arith.ori %o358, %q359 : i1
              %q361 = arith.cmpi eq, %k345, %c13 : i32
              %o362 = arith.ori %o360, %q361 : i1
              %q363 = arith.cmpi eq, %k345, %c23 : i32
              %o364 = arith.ori %o362, %q363 : i1
              %q365 = arith.cmpi eq, %k345, %c123 : i32
              %o366 = arith.ori %o364, %q365 : i1
              %s367 = arith.select %o366, %c1, %s341 : i32
              "simt_step.switch"(%s367) ({
              ^bb0:
                %m368 = arith.muli %i2, %c10 : i32
                %k369 = arith.addi %tid, %m368 : i32
                %m370 = arith.muli %i102, %c100 : i32
                %k371 = arith.addi %k369, %m370 : i32
                %cb372 = "simt_step.wave_count_bits"(%true) : (i1) -> i32
                %a373 = arith.addi %c5000, %tid : i32
                %m374 = arith.muli %i2, %c100 : i32
                %a375 = arith.addi %a373, %m374 : i32
                %m376 = arith.muli %i102, %c10 : i32
                %a377 = arith.addi %a375, %m376 : i32
                "simt_step.buffer.store"(%buf, %a377, %cb372) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
                "simt_step.yield"() {fallthrough = true} : () -> ()
              ^bb1:
                %m378 = arith.muli %i2, %c10 : i32
                %k379 = arith.addi %tid, %m378 : i32
                %m380 = arith.muli %i102, %c100 : i32
                %k381 = arith.addi %k379, %m380 : i32
                %cb382 = "simt_step.wave_count_bits"(%true) : (i1) -> i32
                %a383 = arith.addi %c6000, %tid : i32
                %m384 = arith.muli %i2, %c100 : i32
                %a385 = arith.addi %a383, %m384 : i32
                %m386 = arith.muli %i102, %c10 : i32
                %a387 = arith.addi %a385, %m386 : i32
                "simt_step.buffer.store"(%buf, %a387, %cb382) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
                %m388 = arith.muli %i2, %c10 : i32
                %k389 = arith.addi %tid, %m388 : i32
                %m390 = arith.muli %i102, %c100 : i32
                %k391 = arith.addi %k389, %m390 : i32
                %q392 = arith.cmpi eq, %k391, %c0 : i32
                %q393 = arith.cmpi eq, %k391, %c200 : i32
                %o394 = arith.ori %q392, %q393 : i1
                %q395 = arith.cmpi eq, %k391, %c10 : i32
                %o396 = arith.ori %o394, %q395 : i1
                %q397 = arith.cmpi eq, %k391, %c110 : i32
                %o398 = arith.ori %o396, %q397 : i1
                %q399 = arith.cmpi eq, %k391, %c20 : i32
                %o400 = arith.ori %o398, %q399 : i1
                %q401 = arith.cmpi eq, %k391, %c120 : i32
                %o402 = arith.ori %o400, %q401 : i1
                %q403 = arith.cmpi eq, %k391, %c30 : i32
                %o404 = arith.ori %o402, %q403 : i1
                %q405 = arith.cmpi eq, %k391, %c130 : i32
                %o406 = arith.ori %o404, %q405 : i1
                %q407 = arith.cmpi eq, %k391, %c230 : i32
                %o408 = arith.ori %o406, %q407 : i1
                %q409 = arith.cmpi eq, %k391, %c1 : i32
                %o410 = arith.ori %o408, %q409 : i1
                %q411 = arith.cmpi eq, %k391, %c101 : i32
                %o412 = arith.ori %o410, %q411 : i1
                %q413 = arith.cmpi eq, %k391, %c301 : i32
                %o414 = arith.ori %o412, %q413 : i1
                %q415 = arith.cmpi eq, %k391, %c111 : i32
                %o416 = arith.ori %o414, %q415 : i1
                %q417 = arith.cmpi eq, %k391, %c211 : i32
                %o418 = arith.ori %o416, %q417 : i1
                %q419 = arith.cmpi eq, %k391, %c311 : i32
                %o420 = arith.ori %o418, %q419 : i1
                %q421 = arith.cmpi eq, %k391, %c321 : i32
                %o422 = arith.ori %o420, %q421 : i1
                %q423 = arith.cmpi eq, %k391, %c131 : i32
                %o424 = arith.ori %o422, %q423 : i1
                %q425 = arith.cmpi eq, %k391, %c231 : i32
                %o426 = arith.ori %o424, %q425 : i1
                %q427 = arith.cmpi eq, %k391, %c331 : i32
                %o428 = arith.ori %o426, %q427 : i1
                %q429 = arith.cmpi eq, %k391, %c102 : i32
                %o430 = arith.ori %o428, %q429 : i1
                %q431 = arith.cmpi eq, %k391, %c202 : i32
                %o432 = arith.ori %o430, %q431 : i1
                %q433 = arith.cmpi eq, %k391, %c302 : i32
                %o434 = arith.ori %o432, %q433 : i1
                %q435 = arith.cmpi eq, %k391, %c212 : i32
                %o436 = arith.ori %o434, %q435 : i1
                %q437 = arith.cmpi eq, %k391, %c312 : i32
                %o438 = arith.ori %o436, %q437 : i1
                %q439 = arith.cmpi eq, %k391, %c22 : i32
                %o440 = arith.ori %o438, %q439 : i1
                %q441 = arith.cmpi eq, %k391, %c122 : i32
                %o442 = arith.ori %o440, %q441 : i1
                %q443 = arith.cmpi eq, %k391, %c222 : i32
                %o444 = arith.ori %o442, %q443 : i1
                %q445 = arith.cmpi eq, %k391, %c32 : i32
                %o446 = arith.ori %o444, %q445 : i1
                %q447 = arith.cmpi eq, %k391, %c132 : i32
                %o448 = arith.ori %o446, %q447 : i1
                %q449 = arith.cmpi eq, %k391, %c232 : i32
                %o450 = arith.ori %o448, %q449 : i1
                %q451 = arith.cmpi eq, %k391, %c303 : i32
                %o452 = arith.ori %o450, %q451 : i1
                %q453 = arith.cmpi eq, %k391, %c113 : i32
                %o454 = arith.ori %o452, %q453 : i1
                %q455 = arith.cmpi eq, %k391, %c313 : i32
                %o456 = arith.ori %o454, %q455 : i1
                %q457 = arith.cmpi eq, %k391, %c23 : i32
                %o458 = arith.ori %o456, %q457 : i1
                %q459 = arith.cmpi eq, %k391, %c123 : i32
                %o460 = arith.ori %o458, %q459 : i1
                %q461 = arith.cmpi eq, %k391, %c223 : i32
                %o462 = arith.ori %o460, %q461 : i1
                %q463 = arith.cmpi eq, %k391, %c323 : i32
                %o464 = arith.ori %o462, %q463 : i1
                %q465 = arith.cmpi eq, %k391, %c33 : i32
                %o466 = arith.ori %o464, %q465 : i1
                %q467 = arith.cmpi eq, %k391, %c133 : i32
                %o468 = arith.ori %o466, %q467 : i1
                %q469 = arith.cmpi eq, %k391, %c333 : i32
                %o470 = arith.ori %o468, %q469 : i1
                %cb471 = "simt_step.wave_count_bits"(%o470) : (i1) -> i32
                %a472 = arith.addi %c7000, %tid : i32
                %m473 = arith.muli %i2, %c100 : i32
                %a474 = arith.addi %a472, %m473 : i32
                %m475 = arith.muli %i102, %c10 : i32
                %a476 = arith.addi %a474, %m475 : i32
                "simt_step.buffer.store"(%buf, %a476, %cb471) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
                "simt_step.yield"() {fallthrough = true} : () -> ()
              ^bb2:
                %m477 = arith.muli %i2, %c10 : i32
                %k478 = arith.addi %tid, %m477 : i32
                %m479 = arith.muli %i102, %c100 : i32
                %k480 = arith.addi %k478, %m479 : i32
                %cb481 = "simt_step.wave_count_bits"(%true) : (i1) -> i32
                %a482 = arith.addi %c8000, %tid : i32
                %m483 = arith.muli %i2, %c100 : i32
                %a484 = arith.addi %a482, %m483 : i32
                %m485 = arith.muli %i102, %c10 : i32
                %a486 = arith.addi %a484, %m485 : i32
                "simt_step.buffer.store"(%buf, %a486, %cb481) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
                "simt_step.yield"() {fallthrough = true} : () -> ()
              ^bb3:
                %m487 = arith.muli %i2, %c10 : i32
                %k488 = arith.addi %tid, %m487 : i32
                %m489 = arith.muli %i102, %c100 : i32
                %k490 = arith.addi %k488, %m489 : i32
                %cb491 = "simt_step.wave_count_bits"(%true) : (i1) -> i32
                %a492 = arith.addi %c9000, %tid : i32
                %m493 = arith.muli %i2, %c100 : i32
                %a494 = arith.addi %a492, %m493 : i32
                %m495 = arith.muli %i102, %c10 : i32
                %a496 = arith.addi %a494, %m495 : i32
                "simt_step.buffer.store"(%buf, %a496, %cb491) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
                "simt_step.yield"() {fallthrough = false} : () -> ()
              }) {case_values = array<i64: 5, 1, 0>, default_index = 0 : i64} : (i32) -> ()
              "simt_step.yield"(%nx103) : (i32) -> ()
            }) : (i32) -> i32
            %m497 = arith.muli %i2, %c10 : i32
            %k498 = arith.addi %tid, %m497 : i32
            %q499 = arith.cmpi eq, %k498, %c20 : i32
            %q500 = arith.cmpi eq, %k498, %c30 : i32
            %o501 = arith.ori %q499, %q500 : i1
            %q502 = arith.cmpi eq, %k498, %c1 : i32
            %o503 = arith.ori %o501, %q502 : i1
            %q504 = arith.cmpi eq, %k498, %c11 : i32
            %o505 = arith.ori %o503, %q504 : i1
            %q506 = arith.cmpi eq, %k498, %c2 : i32
            %o507 = arith.ori %o505, %q506 : i1
            %q508 = arith.cmpi eq, %k498, %c12 : i32
            %o509 = arith.ori %o507, %q508 : i1
            %q510 = arith.cmpi eq, %k498, %c3 : i32
            %o511 = arith.ori %o509, %q510 : i1
            "simt_step.if"(%o511) ({
              %m512 = arith.muli %i2, %c10 : i32
              %k513 = arith.addi %tid, %m512 : i32
              %q514 = arith.cmpi eq, %k513, %c31 : i32
              %q515 = arith.cmpi eq, %k513, %c2 : i32
              %o516 = arith.ori %q514, %q515 : i1
              %q517 = arith.cmpi eq, %k513, %c22 : i32
              %o518 = arith.ori %o516, %q517 : i1
              %q519 = arith.cmpi eq, %k513, %c13 : i32
              %o520 = arith.ori %o518, %q519 : i1
              %q521 = arith.cmpi eq, %k513, %c33 : i32
              %o522 = arith.ori %o520, %q521 : i1
              "simt_step.if"(%o522) ({
                %m523 = arith.muli %i2, %c10 : i32
                %k524 = arith.addi %tid, %m523 : i32
                %cb525 = "simt_step.wave_count_bits"(%true) : (i1) -> i32
                %a526 = arith.addi %c10000, %tid : i32
                %m527 = arith.muli %i2, %c100 : i32
                %a528 = arith.addi %a526, %m527 : i32
                "simt_step.buffer.store"(%buf, %a528, %cb525) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
                "simt_step.continue"(%nx3) : (i32) -> ()
              }, {
                %m529 = arith.muli %i2, %c10 : i32
                %k530 = arith.addi %tid, %m529 : i32
                %cb531 = "simt_step.wave_count_bits"(%true) : (i1) -> i32
                %a532 = arith.addi %c11000, %tid : i32
                %m533 = arith.muli %i2, %c100 : i32
                %a534 = arith.addi %a532, %m533 : i32
                "simt_step.buffer.store"(%buf, %a534, %cb531) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
                %m535 = arith.muli %i2, %c10 : i32
                %k536 = arith.addi %tid, %m535 : i32
                %cb537 = "simt_step.wave_count_bits"(%true) : (i1) -> i32
                %a538 = arith.addi %c12000, %tid : i32
                %m539 = arith.muli %i2, %c100 : i32
                %a540 = arith.addi %a538, %m539 : i32
                "simt_step.buffer.store"(%buf, %a540, %cb537) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
                "simt_step.yield"() : () -> ()
              }) : (i1) -> ()
              %r544 = "simt_step.loop"(%c0) ({
              ^bb0(%p541: i32):
                %m545 = arith.muli %i2, %c10 : i32
                %k546 = arith.addi %tid, %m545 : i32
                %q547 = arith.cmpi eq, %k546, %c10 : i32
                %q548 = arith.cmpi eq, %k546, %c20 : i32
                %o549 = arith.ori %q547, %q548 : i1
                %q550 = arith.cmpi eq, %k546, %c30 : i32
                %o551 = arith.ori %o549, %q550 : i1
                %q552 = arith.cmpi eq, %k546, %c1 : i32
                %o553 = arith.ori %o551, %q552 : i1
                %q554 = arith.cmpi eq, %k546, %c3 : i32
                %o555 = arith.ori %o553, %q554 : i1
                %q556 = arith.cmpi eq, %k546, %c23 : i32
                %o557 = arith.ori %o555, %q556 : i1
                %s558 = arith.select %o557, %c3, %c2 : i32
                %m559 = arith.muli %i2, %c10 : i32
                %k560 = arith.addi %tid, %m559 : i32
                %q561 = arith.cmpi eq, %k560, %c11 : i32
                %q562 = arith.cmpi eq, %k560, %c31 : i32
                %o563 = arith.ori %q561, %q562 : i1
                %q564 = arith.cmpi eq, %k560, %c2 : i32
                %o565 = arith.ori %o563, %q564 : i1
                %q566 = arith.cmpi eq, %k560, %c12 : i32
                %o567 = arith.ori %o565, %q566 : i1
                %s568 = arith.select %o567, %c1, %s558 : i32
                %cnd569 = arith.cmpi slt, %p541, %s568 : i32
                "simt_step.condition"(%cnd569, %p541) : (i1, i32) -> ()
              }, {
              ^bb0(%i542: i32):
                %nx543 = arith.addi %i542, %c1 : i32
                %m570 = arith.muli %i2, %c10 : i32
                %k571 = arith.addi %tid, %m570 : i32
                %m572 = arith.muli %i542, %c100 : i32
                %k573 = arith.addi %k571, %m572 : i32
                %cb574 = "simt_step.wave_count_bits"(%true) : (i1) -> i32
                %a575 = arith.addi %c13000, %tid : i32
                %m576 = arith.muli %i2, %c100 : i32
                %a577 = arith.addi %a575, %m576 : i32
                %m578 = arith.muli %i542, %c10 : i32
                %a579 = arith.addi %a577, %m578 : i32
                "simt_step.buffer.store"(%buf, %a579, %cb574) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
                "simt_step.yield"(%nx543) : (i32) -> ()
              }) : (i32) -> i32
              "simt_step.continue"(%nx3) : (i32) -> ()
            }, {
              %m580 = arith.muli %i2, %c10 : i32
              %k581 = arith.addi %tid, %m580 : i32
              %cb582 = "simt_step.wave_count_bits"(%true) : (i1) -> i32
              %a583 = arith.addi %c14000, %tid : i32
              %m584 = arith.muli %i2, %c100 : i32
              %a585 = arith.addi %a583, %m584 : i32
              "simt_step.buffer.store"(%buf, %a585, %cb582) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
              "simt_step.yield"() : () -> ()
            }) : (i1) -> ()
            "simt_step.yield"() {fallthrough = false} : () -> ()
          ^bb1:
            %m586 = arith.muli %i2, %c10 : i32
            %k587 = arith.addi %tid, %m586 : i32
            %cb588 = "simt_step.wave_count_bits"(%true) : (i1) -> i32
            %a589 = arith.addi %c15000, %tid : i32
            %m590 = arith.muli %i2, %c100 : i32
            %a591 = arith.addi %a589, %m590 : i32
            "simt_step.buffer.store"(%buf, %a591, %cb588) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
            "simt_step.yield"() {fallthrough = false} : () -> ()
          ^bb2:
            %m592 = arith.muli %i2, %c10 : i32
            %k593 = arith.addi %tid, %m592 : i32
            %cb594 = "simt_step.wave_count_bits"(%true) : (i1) -> i32
            %a595 = arith.addi %c16000, %tid : i32
            %m596 = arith.muli %i2, %c100 : i32
            %a597 = arith.addi %a595, %m596 : i32
            "simt_step.buffer.store"(%buf, %a597, %cb594) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
            "simt_step.yield"() {fallthrough = false} : () -> ()
          }) {case_values = array<i64: 3, 0>, default_index = 1 : i64} : (i32) -> ()
          "simt_step.yield"() {fallthrough = true} : () -> ()
        ^bb2:
          %m598 = arith.muli %i2, %c10 : i32
          %k599 = arith.addi %tid, %m598 : i32
          %cb600 = "simt_step.wave_count_bits"(%true) : (i1) -> i32
          %a601 = arith.addi %c17000, %tid : i32
          %m602 = arith.muli %i2, %c100 : i32
          %a603 = arith.addi %a601, %m602 : i32
          "simt_step.buffer.store"(%buf, %a603, %cb600) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
          "simt_step.yield"() {fallthrough = false} : () -> ()
        ^bb3:
          %m604 = arith.muli %i2, %c10 : i32
          %k605 = arith.addi %tid, %m604 : i32
          %cb606 = "simt_step.wave_count_bits"(%true) : (i1) -> i32
          %a607 = arith.addi %c18000, %tid : i32
          %m608 = arith.muli %i2, %c100 : i32
          %a609 = arith.addi %a607, %m608 : i32
          "simt_step.buffer.store"(%buf, %a609, %cb606) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
          "simt_step.yield"() {fallthrough = false} : () -> ()
        }) {case_values = array<i64: 2, 4, 0>, default_index = 3 : i64} : (i32) -> ()
        "simt_step.yield"(%nx3) : (i32) -> ()
      }) : (i32) -> i32
      %cb610 = "simt_step.wave_count_bits"(%true) : (i1) -> i32
      %a611 = arith.addi %c19000, %tid : i32
      "simt_step.buffer.store"(%buf, %a611, %cb610) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    return
  }
}
