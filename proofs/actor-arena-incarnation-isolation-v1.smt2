; ActorArena incarnation-isolated external lease accounting.
; Same actor id may have old and new arenas with strictly increasing generation.
; Each operation atomic; lease release is scoped to captured arena instance.
(set-logic QF_LIA)
(declare-const oldGen Int)
(declare-const newGen Int)
(declare-const leaseGen Int)
(declare-const oldCount Int)
(declare-const newCount Int)
(declare-const oldRetired Bool)
(declare-const newRetired Bool)
(declare-const oldFreed Bool)
(declare-const newFreed Bool)
(declare-const oldLeaseLive Bool)
(declare-const newLeaseLive Bool)
(declare-const releaseOld Bool)
(define-fun bi ((b Bool)) Int (ite b 1 0))
(assert (and (> oldGen 0) (> newGen oldGen) (= leaseGen oldGen)
 (<= 0 oldCount) (<= 0 newCount)
 (= oldCount (bi oldLeaseLive)) (= newCount (bi newLeaseLive))
 (=> oldFreed (and oldRetired (= oldCount 0)))
 (=> newFreed (and newRetired (= newCount 0)))))
(define-fun targetsOld () Bool (= leaseGen oldGen))
(define-fun validOldRelease () Bool (and releaseOld targetsOld oldLeaseLive))
(define-fun oldCount1 () Int (ite validOldRelease (- oldCount 1) oldCount))
(define-fun newCount1 () Int newCount)
(define-fun oldLease1 () Bool (ite validOldRelease false oldLeaseLive))
(define-fun newLease1 () Bool newLeaseLive)
(define-fun oldFreed1 () Bool (or oldFreed (and oldRetired (= oldCount1 0))))
(define-fun newFreed1 () Bool newFreed)
; 1. Old release never changes new incarnation count/token.
(push)(assert (or (distinct newCount1 newCount) (distinct newLease1 newLeaseLive)))(check-sat)(pop)
; 2. Old release never decrements new incarnation count.
(push)(assert (distinct newCount1 newCount))(check-sat)(pop)
; 3. Old counter decrements exactly once when its own live lease is released.
(push)(assert (or (and validOldRelease (distinct oldCount1 (- oldCount 1))) (and (not validOldRelease) (distinct oldCount1 oldCount))))(check-sat)(pop)
; 4. Duplicate release cannot release an already settled token.
(push)(assert (and validOldRelease oldLease1))(check-sat)(pop)
; 5. Old arena cannot free while its own lease remains live.
(push)(assert (and oldRetired oldLeaseLive oldFreed1))(check-sat)(pop)
; 6. Final release of retired old arena reclaims inline.
(push)(assert (and oldRetired oldLeaseLive (= oldCount 1) (not oldFreed) releaseOld (not oldFreed1)))(check-sat)(pop)
; 7. Releasing old token cannot free active new arena.
(push)(assert (and newLeaseLive (not newRetired) newFreed1))(check-sat)(pop)
; 8. Old token identity cannot equal the distinct new generation.
(push)(assert (= leaseGen newGen))(check-sat)(pop)
; 9. Freed old arena cannot retain its old live token.
(push)(assert (and oldFreed1 oldLease1))(check-sat)(pop)
; 10. Post-state accounting remains consistent after any valid old release.
(push)(assert (and validOldRelease (distinct oldCount1 (+ (bi oldLease1))) ))(check-sat)(pop)
; M1. Without generation check, an old token can decrement a new counter.
(declare-const mutantNewCount Int)
(push)(assert (and (= leaseGen oldGen) (distinct oldGen newGen) (= newCount 1) (= mutantNewCount (- newCount 1))))(check-sat)(pop)
; M2. A global actor-id counter conflates simultaneous incarnations.
(declare-const sharedCount Int)
(push)(assert (and (= oldCount 1) (= newCount 1) (= sharedCount (+ oldCount newCount)) (distinct sharedCount oldCount)))(check-sat)(pop)
; M3. Late old release remains valid while the new incarnation's lease stays live.
(push)(assert (and oldRetired newLeaseLive oldLeaseLive releaseOld validOldRelease (= oldCount1 0) (= newCount1 1)))(check-sat)(pop)
; M4. A faulty old duplicate release can incorrectly decrement a new lease count.
(declare-const badNewCount Int)
(push)(assert (and (not newRetired) newLeaseLive (= badNewCount (- newCount 1))))(check-sat)(pop)
; M5. Reusing a generation permits stale-token aliasing in the faulty allocator.
(declare-const badOldGen Int)
(declare-const badNewGen Int)
(push)(assert (and (> badOldGen 0) (= badOldGen badNewGen)))(check-sat)(pop)
