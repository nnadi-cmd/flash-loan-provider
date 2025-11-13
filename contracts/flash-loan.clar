;; Flash Loan Provider Contract
;; A decentralized flash loan protocol on Stacks blockchain

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-insufficient-liquidity (err u101))
(define-constant err-loan-not-repaid (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-loan-in-progress (err u104))
(define-constant err-fee-too-high (err u105))
(define-constant err-paused (err u106))
(define-constant err-invalid-recipient (err u107))

;; Data Variables
(define-data-var total-liquidity uint u0)
(define-data-var flash-loan-fee uint u30) ;; 0.3% fee (30 basis points)
(define-data-var protocol-paused bool false)
(define-data-var total-fees-collected uint u0)

;; Data Maps
(define-map active-loans principal uint)
(define-map liquidity-providers principal uint)
(define-map approved-recipients principal bool)

;; Read-only functions
(define-read-only (get-total-liquidity)
    (ok (var-get total-liquidity))
)

(define-read-only (get-flash-loan-fee)
    (ok (var-get flash-loan-fee))
)

(define-read-only (get-provider-balance (provider principal))
    (ok (default-to u0 (map-get? liquidity-providers provider)))
)

(define-read-only (get-fees-collected)
    (ok (var-get total-fees-collected))
)

(define-read-only (is-paused)
    (ok (var-get protocol-paused))
)

(define-read-only (calculate-fee (amount uint))
    (ok (/ (* amount (var-get flash-loan-fee)) u10000))
)

(define-read-only (has-active-loan (borrower principal))
    (ok (is-some (map-get? active-loans borrower)))
)

(define-read-only (is-approved-recipient (recipient principal))
    (ok (default-to false (map-get? approved-recipients recipient)))
)

;; Private functions
(define-private (is-contract-owner)
    (is-eq tx-sender contract-owner)
)

(define-private (is-valid-recipient (recipient principal))
    (or 
        (is-standard recipient)
        (default-to false (map-get? approved-recipients recipient))
    )
)

;; Public functions

;; Add liquidity to the pool
(define-public (add-liquidity (amount uint))
    (let
        (
            (sender tx-sender)
            (current-balance (default-to u0 (map-get? liquidity-providers tx-sender)))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (try! (stx-transfer? amount sender (as-contract tx-sender)))
        (map-set liquidity-providers sender (+ current-balance amount))
        (var-set total-liquidity (+ (var-get total-liquidity) amount))
        (ok amount)
    )
)

;; Remove liquidity from the pool
(define-public (remove-liquidity (amount uint))
    (let
        (
            (sender tx-sender)
            (current-balance (default-to u0 (map-get? liquidity-providers sender)))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (>= current-balance amount) err-insufficient-liquidity)
        (asserts! (>= (var-get total-liquidity) amount) err-insufficient-liquidity)
        (try! (as-contract (stx-transfer? amount tx-sender sender)))
        (map-set liquidity-providers sender (- current-balance amount))
        (var-set total-liquidity (- (var-get total-liquidity) amount))
        (ok amount)
    )
)

;; Execute flash loan
(define-public (execute-flash-loan (amount uint) (recipient principal))
    (let
        (
            (sender tx-sender)
            (fee (unwrap-panic (calculate-fee amount)))
            (total-repayment (+ amount fee))
            (initial-balance (stx-get-balance (as-contract tx-sender)))
        )
        (asserts! (not (var-get protocol-paused)) err-paused)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (>= (var-get total-liquidity) amount) err-insufficient-liquidity)
        (asserts! (is-none (map-get? active-loans sender)) err-loan-in-progress)
        (asserts! (is-valid-recipient recipient) err-invalid-recipient)
        
        ;; Mark loan as active
        (map-set active-loans sender amount)
        
        ;; Transfer loan amount to recipient
        (try! (as-contract (stx-transfer? amount tx-sender recipient)))
        
        ;; The recipient must implement logic to use the funds and repay within the same transaction
        ;; This is enforced by checking the contract balance after execution
        
        ;; Verify repayment
        (let
            (
                (final-balance (stx-get-balance (as-contract tx-sender)))
            )
            (asserts! (>= final-balance (+ initial-balance fee)) err-loan-not-repaid)
            
            ;; Remove active loan marker
            (map-delete active-loans sender)
            
            ;; Update fees collected
            (var-set total-fees-collected (+ (var-get total-fees-collected) fee))
            
            (ok {amount: amount, fee: fee, total-repayment: total-repayment})
        )
    )
)

;; Admin function to approve a recipient contract
(define-public (approve-recipient (recipient principal))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (ok (map-set approved-recipients recipient true))
    )
)

;; Admin function to revoke recipient approval
(define-public (revoke-recipient (recipient principal))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (ok (map-delete approved-recipients recipient))
    )
)

;; Admin function to set flash loan fee (in basis points)
(define-public (set-flash-loan-fee (new-fee uint))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (asserts! (<= new-fee u1000) err-fee-too-high) ;; Max 10% fee
        (var-set flash-loan-fee new-fee)
        (ok new-fee)
    )
)

;; Admin function to pause/unpause protocol
(define-public (toggle-pause)
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (var-set protocol-paused (not (var-get protocol-paused)))
        (ok (var-get protocol-paused))
    )
)

;; Admin function to withdraw collected fees
(define-public (withdraw-fees (amount uint))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (asserts! (<= amount (var-get total-fees-collected)) err-insufficient-liquidity)
        (try! (as-contract (stx-transfer? amount tx-sender contract-owner)))
        (var-set total-fees-collected (- (var-get total-fees-collected) amount))
        (ok amount)
    )
)