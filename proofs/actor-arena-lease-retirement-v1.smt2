; ActorArena two-external-lease retirement/reclamation transition system.
; Each operation is atomic under ActorArena._gate. Release is token-idempotent,
; including callback completion on any carrier. This is a protocol abstraction,
; not a proof of C# memory model, Monitor implementation, or NativeMemory API.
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
      (=> scrubbed freed)
      (=> retired (not (and (not freed) (= c 0) scrubbed)))))
(assert inv)
; Legal serialized state transitions (all guarded state and counter writes happen
; in one critical section). action 0/1 acquire token 1/2; 2/3 release token;
; 4 retire; 5 failed reclaim attempt; 6 successful reclaim.
(assert (and (<= 0 action) (<= action 6)))
(assert
 (or
  (and (= action 0) (not retired) (not l1)
       (= c1 (+ c 1)) n1 n2 (= r1 retired) (= f1 freed) (= z1 scrubbed))
  (and (= action 1) (not retired) (not l2)
       (= c1 (+ c 1)) (= n1 l1) n2 (= r1 retired) (= f1 freed) (= z1 scrubbed))
  (and (= action 2) l1
       (= c1 (- c 1)) (not n1) (= n2 l2) (= r1 retired) (= f1 freed) (= z1 scrubbed))
  (and (= action 2) (not l1)
       (= c1 c) (= n1 l1) (= n2 l2) (= r1 retired) (= f1 freed) (= z1 scrubbed))
  (and (= action 3) l2
       (= c1 (- c 1)) (= n1 l1) (not n2) (= r1 retired) (= f1 freed) (= z1 scrubbed))
  (and (= action 3) (not l2)
       (= c1 c) (= n1 l1) (= n2 l2) (= r1 retired) (= f1 freed) (= z1 scrubbed))
  (and (= action 4) (not retired)
       (= c1 c) (= n1 l1) (= n2 l2) r1 (= f1 freed) (= z1 scrubbed))
  (and (= action 5) retired (= c 0) (not freed)
       (= c1 c) (= n1 l1) (= n2 l2) (= r1 retired) (= f1 false) (= z1 false))
  (and (= action 6) retired (= c 0) (not freed)
       (= c1 0) (= n1 l1) (= n2 l2) (= r1 retired) f1 z1)))
; I1. The count remains exactly the number of live lease tokens.
(push)
(assert (not (= c1 (+ (bi n1) (bi n2)))))
(check-sat)
(pop)
; I2. The lease counter never underflows or exceeds the two issued slots.
(push)
(assert (or (< c1 0) (> c1 2)))
(check-sat)
(pop)
; I3. A freed arena is retired, has no owners, and has been scrubbed.
(push)
(assert (and f1 (or (not r1) (not (= c1 0)) (not z1))))
(check-sat)
(pop)
; I4. Retirement is monotone and immediately rejects either new acquisition.
(push)
(assert (and retired (not r1)))
(check-sat)
(pop)
; I5. Retired live leases prevent physical free.
(push)
(assert (and retired (> c 0) f1))
(check-sat)
(pop)
; I6. Duplicate release is an exact no-op for counter, token and reclamation state.
(push)
(assert (and (= action 2) (not l1)
 (or (distinct c1 c) (distinct n1 l1) (distinct n2 l2)
     (distinct f1 freed) (distinct z1 scrubbed))))
(check-sat)
(pop)
; I7. A failed reclaim attempt cannot publish freed/scrubbed state.
(push)
(assert (and (= action 5) (or f1 z1)))
(check-sat)
(pop)
; I8. Successful final reclaim scrubs before publishing physical free.
(push)
(assert (and (= action 6) (not (and f1 z1))))
(check-sat)
(pop)
; I9. A late release from any carrier after retirement frees only the final owner.
(push)
(assert (and (= action 2) retired l1 (= c 1)
 (or (not (= c1 0)) (not f1) (not z1))))
(check-sat)
(pop)
; Counterexample witnesses for common faulty variants.
; M1: decrementing twice for a duplicate Dispose breaks token/count conservation.
(push)
(assert (and (not l1) (= c 1) (= (- c 1) (+ (bi l1) (bi l2)))))
(check-sat)
(pop)
; M2: eagerly freeing at retirement while a lease is live violates quiescence.
(push)
(assert (and retired (> c 0) freed))
(check-sat)
(pop)
; M3: allowing Acquire after retirement creates an owner after authority revocation.
(push)
(assert (and retired (not l1) (= c 0) n1 (= c1 1)))
(check-sat)
(pop)
; M4: failed reclaim publishing freed is an unsafe false-success state.
(push)
(assert (and retired (= c 0) (not freed) (= action 5) f1))
(check-sat)
(pop)
; M5: publishing freed before scrub exposes dirty capacity.
(push)
(assert (and retired (= c 0) (= action 6) f1 (not z1)))
(check-sat)
(pop)
