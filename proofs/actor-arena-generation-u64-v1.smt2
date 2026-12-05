; Finite-width ActorArena generation allocator and stale-token ABA fence.
; Generation is a nonzero u64. Never wrap or reuse a generation.
(set-logic QF_BV)
(declare-const oldGen (_ BitVec 64))
(declare-const nextGen (_ BitVec 64))
(declare-const leaseGen (_ BitVec 64))
(declare-const newLeaseGen (_ BitVec 64))
(define-fun ZERO () (_ BitVec 64) #x0000000000000000)
(define-fun ONE () (_ BitVec 64) #x0000000000000001)
(define-fun MAX () (_ BitVec 64) #xffffffffffffffff)
(declare-const mutantNextGen (_ BitVec 64))
(define-fun allocated () Bool (and (distinct oldGen ZERO) (distinct oldGen MAX)))
(assert (and (distinct oldGen ZERO) (= leaseGen oldGen)))
(define-fun safeNext () (_ BitVec 64) (bvadd oldGen ONE))
(assert (= nextGen safeNext))
(define-fun nextAllowed () Bool (and allocated (bvugt safeNext oldGen)))
(define-fun releaseMatchesNew () Bool (= leaseGen nextGen))
; 1. Safe allocated generation strictly advances.
(push)
(assert (and nextAllowed (not (bvugt safeNext oldGen))))
(check-sat)
(pop)
; 2. The next generation is never the captured old lease generation.
(push)
(assert (and nextAllowed (= safeNext leaseGen)))
(check-sat)
(pop)
; 3. A stale old lease cannot match the newly allocated generation.
(push)
(assert (and nextAllowed (= leaseGen safeNext)))
(check-sat)
(pop)
; 4. Allocation is denied at u64 exhaustion.
(push)
(assert (and (= oldGen MAX) nextAllowed))
(check-sat)
(pop)
; 5. Allocation is denied for reserved generation zero.
(push)
(assert (and (= oldGen ZERO) nextAllowed))
(check-sat)
(pop)
; 6. Safe increment does not wrap into zero.
(push)
(assert (and nextAllowed (= safeNext ZERO)))
(check-sat)
(pop)
; 7. Safe next generation remains nonzero.
(push)
(assert (and nextAllowed (= safeNext ZERO)))
(check-sat)
(pop)
; 8. Distinct incarnations cannot share a generation.
(push)
(assert (and nextAllowed (= safeNext oldGen)))
(check-sat)
(pop)
; 9. Release lookup scoped to old generation cannot target new generation.
(push)
(assert (and nextAllowed releaseMatchesNew))
(check-sat)
(pop)
; 10. Exhausted allocator cannot issue another token.
(push)
(assert (and (= oldGen MAX) nextAllowed (distinct newLeaseGen ZERO)))
(check-sat)
(pop)
; Mutation witnesses.
; M1: unchecked increment wraps MAX to zero.
(push)
(assert (and (= oldGen MAX) (= (bvadd oldGen ONE) ZERO)))
(check-sat)
(pop)
; M2: allocator that reuses old generation aliases stale tokens.
(push)
(assert (and (distinct oldGen ZERO) (= mutantNextGen oldGen)))
(check-sat)
(pop)
; M3: removing exhaustion guard permits allocation at MAX.
(push)
(assert (and (= oldGen MAX) (= mutantNextGen (bvadd oldGen ONE))))
(check-sat)
(pop)
; M4: a stale lease can match when generations are reused.
(push)
(assert (and (= leaseGen oldGen) (= mutantNextGen oldGen) (= leaseGen mutantNextGen)))
(check-sat)
(pop)
; M5: if generation equality is omitted, a stale release can be misrouted.
(declare-const routedGeneration (_ BitVec 64))
(push)
(assert (and (= leaseGen oldGen) (distinct nextGen oldGen) (= routedGeneration nextGen)))
(check-sat)
(pop)
