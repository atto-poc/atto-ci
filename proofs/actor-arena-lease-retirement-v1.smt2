; ActorArena two-external-lease retirement/reclamation transition system.
; Exact abstraction of AcquireExternalLease, ExternalLease.Dispose,
; ActorArena.Dispose and FreeNativeMemory under one atomic _gate.
; This does not prove CLR/Monitor/native allocator semantics.
(set-logic QF_LIA)
(declare-const c Int)
(declare-const l1 Bool)
(declare-const l2 Bool)
(declare-const retired Bool)
(declare-const freed Bool)
(declare-const scrubbed Bool)
(declare-const action Int)
(declare-const c1 Int)
(declare-const n1 Bool)
(declare-const n2 Bool)
(declare-const r1 Bool)
(declare-const f1 Bool)
(declare-const z1 Bool)
(define-fun bi ((b Bool)) Int (ite b 1 0))
(define-fun inv () Bool
 (and (<= 0 c) (<= c 2)
      (= c (+ (bi l1) (bi l2)))
      (=> freed retired)
      (=> freed (= c 0))
      (=> freed scrubbed)
      (=> scrubbed freed)))
(assert inv)
; 0/1 acquire; 2/3 release; 4 retire.
; Last release after retirement zeroizes and frees inline.
; Retirement with zero owners zeroizes and frees inline.
(assert (and (<= 0 action) (<= action 4)))
(assert
 (or
  (and (= action 0) (not retired) (not l1)
       (= c1 (+ c 1)) n1 (= n2 l2) (= r1 retired) (= f1 freed) (= z1 scrubbed))
  (and (= action 1) (not retired) (not l2)
       (= c1 (+ c 1)) (= n1 l1) n2 (= r1 retired) (= f1 freed) (= z1 scrubbed))
  (and (= action 2) l1
       (= c1 (- c 1)) (not n1) (= n2 l2) (= r1 retired)
       (= f1 (or freed (and retired (= c1 0))))
       (= z1 (or scrubbed (and retired (= c1 0)))))
  (and (= action 2) (not l1)
       (= c1 c) (= n1 l1) (= n2 l2) (= r1 retired) (= f1 freed) (= z1 scrubbed))
  (and (= action 3) l2
       (= c1 (- c 1)) (= n1 l1) (not n2) (= r1 retired)
       (= f1 (or freed (and retired (= c1 0))))
       (= z1 (or scrubbed (and retired (= c1 0)))))
  (and (= action 3) (not l2)
       (= c1 c) (= n1 l1) (= n2 l2) (= r1 retired) (= f1 freed) (= z1 scrubbed))
  (and (= action 4) (not retired)
       (= c1 c) (= n1 l1) (= n2 l2) r1
       (= f1 (or freed (= c 0))) (= z1 (or scrubbed (= c 0))))))
; I0. The declared state invariant is inductive for every legal single action.
(define-fun inv1 () Bool
 (and (<= 0 c1) (<= c1 2)
      (= c1 (+ (bi n1) (bi n2)))
      (=> f1 r1)
      (=> f1 (= c1 0))
      (=> f1 z1)
      (=> z1 f1)))
(push)
(assert (not inv1))
(check-sat)
(pop)
; I1. Counter remains the exact number of independently live lease tokens.
(push)
(assert (not (= c1 (+ (bi n1) (bi n2)))))
(check-sat)
(pop)
; I2. Counter remains bounded and nonnegative.
(push)
(assert (or (< c1 0) (> c1 2)))
(check-sat)
(pop)
; I3. A freed arena is retired, has zero owners, and has been scrubbed.
(push)
(assert (and f1 (or (not r1) (not (= c1 0)) (not z1))))
(check-sat)
(pop)
; I4. Retirement is monotone; neither acquire transition is legal afterward.
(push)
(assert (and retired (not r1)))
(check-sat)
(pop)
; I5. Any remaining live owner prevents physical free after retirement.
(push)
(assert (and r1 (> c1 0) f1))
(check-sat)
(pop)
; I6. Duplicate token release is a no-op for count, tokens and reclaim state.
(push)
(assert (and (= action 2) (not l1)
 (or (distinct c1 c) (distinct n1 l1) (distinct n2 l2)
     (distinct f1 freed) (distinct z1 scrubbed))))
(check-sat)
(pop)
; I7. Last release after retirement reclaims and zeroizes in the same transition.
(push)
(assert (and (= action 2) retired l1 (= c 1) (or (not f1) (not z1))))
(check-sat)
(pop)
; I8. Retirement with no leases reclaims and zeroizes inline.
(push)
(assert (and (= action 4) (= c 0) (or (not f1) (not z1))))
(check-sat)
(pop)
; I9. Last release before retirement leaves memory allocated for future turns.
(push)
(assert (and (= action 2) (not retired) l1 (= c 1) f1))
(check-sat)
(pop)
; M1. Decrementing again on duplicate Dispose violates token/count conservation.
(push)
(assert (and (not l1) (= c 1)
 (distinct (- c 1) (+ (bi l1) (bi l2)))))
(check-sat)
(pop)
; M2. Faulty mutation: eager retirement frees despite a still-live owner.
(declare-const bad_f2 Bool)
(push)
(assert (and retired (> c 0) bad_f2))
(check-sat)
(pop)
; M3. Faulty mutation: admission increments a lease after retirement.
(declare-const bad_n3 Bool)
(declare-const bad_c3 Int)
(push)
(assert (and retired (not l1) (= c 0) bad_n3 (= bad_c3 (+ c 1))))
(check-sat)
(pop)
; M4. Faulty mutation: last release publishes free before zeroization.
(declare-const bad_f4 Bool)
(declare-const bad_z4 Bool)
(push)
(assert (and retired l1 (= c 1) bad_f4 (not bad_z4)))
(check-sat)
(pop)
; M5. Faulty mutation: last release forgets to perform final reclamation.
(declare-const bad_f5 Bool)
(declare-const bad_z5 Bool)
(push)
(assert (and retired l1 (= c 1) (not bad_f5) (not bad_z5)))
(check-sat)
(pop)
