;; College Fund Guardian - Education Savings Contract
;; A smart contract for managing college funds with parental/trustee approval

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-fund-not-found (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-withdrawal-pending (err u106))

;; Data Variables
(define-data-var fund-counter uint u0)

;; Data Maps
(define-map college-funds
    { fund-id: uint }
    {
        beneficiary: principal,
        parent: principal,
        trustee: (optional principal),
        balance: uint,
        created-at: uint,
        withdrawal-locked: bool
    }
)

(define-map withdrawal-requests
    { fund-id: uint }
    {
        amount: uint,
        recipient: principal,
        parent-approved: bool,
        trustee-approved: bool,
        requested-at: uint
    }
)

;; Read-only functions
(define-read-only (get-fund (fund-id uint))
    (map-get? college-funds { fund-id: fund-id })
)

(define-read-only (get-withdrawal-request (fund-id uint))
    (map-get? withdrawal-requests { fund-id: fund-id })
)

(define-read-only (get-fund-balance (fund-id uint))
    (match (get-fund fund-id)
        fund (ok (get balance fund))
        (err err-fund-not-found)
    )
)

;; Public functions

;; Create a new college fund
(define-public (create-fund (beneficiary principal) (trustee (optional principal)))
    (let
        (
            (new-fund-id (+ (var-get fund-counter) u1))
        )
        (asserts! (is-none (get-fund new-fund-id)) err-already-exists)
        (map-set college-funds
            { fund-id: new-fund-id }
            {
                beneficiary: beneficiary,
                parent: tx-sender,
                trustee: trustee,
                balance: u0,
                created-at: stacks-block-height,
                withdrawal-locked: false
            }
        )
        (var-set fund-counter new-fund-id)
        (ok new-fund-id)
    )
)

;; Deposit funds into a college fund
(define-public (deposit (fund-id uint) (amount uint))
    (let
        (
            (fund (unwrap! (get-fund fund-id) err-fund-not-found))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (map-set college-funds
            { fund-id: fund-id }
            (merge fund { balance: (+ (get balance fund) amount) })
        )
        (ok true)
    )
)

;; Request withdrawal from the fund
(define-public (request-withdrawal (fund-id uint) (amount uint) (recipient principal))
    (let
        (
            (fund (unwrap! (get-fund fund-id) err-fund-not-found))
        )
        (asserts! (or 
            (is-eq tx-sender (get beneficiary fund))
            (is-eq tx-sender (get parent fund))
        ) err-not-authorized)
        (asserts! (>= (get balance fund) amount) err-insufficient-balance)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (not (get withdrawal-locked fund)) err-withdrawal-pending)
        
        (map-set withdrawal-requests
            { fund-id: fund-id }
            {
                amount: amount,
                recipient: recipient,
                parent-approved: (is-eq tx-sender (get parent fund)),
                trustee-approved: (is-none (get trustee fund)),
                requested-at: stacks-block-height
            }
        )
        (map-set college-funds
            { fund-id: fund-id }
            (merge fund { withdrawal-locked: true })
        )
        (ok true)
    )
)

;; Parent approves withdrawal
(define-public (approve-as-parent (fund-id uint))
    (let
        (
            (fund (unwrap! (get-fund fund-id) err-fund-not-found))
            (request (unwrap! (get-withdrawal-request fund-id) err-fund-not-found))
        )
        (asserts! (is-eq tx-sender (get parent fund)) err-not-authorized)
        (map-set withdrawal-requests
            { fund-id: fund-id }
            (merge request { parent-approved: true })
        )
        (try! (process-withdrawal-if-approved fund-id))
        (ok true)
    )
)

;; Trustee approves withdrawal
(define-public (approve-as-trustee (fund-id uint))
    (let
        (
            (fund (unwrap! (get-fund fund-id) err-fund-not-found))
            (request (unwrap! (get-withdrawal-request fund-id) err-fund-not-found))
        )
        (asserts! (is-some (get trustee fund)) err-not-authorized)
        (asserts! (is-eq tx-sender (unwrap-panic (get trustee fund))) err-not-authorized)
        (map-set withdrawal-requests
            { fund-id: fund-id }
            (merge request { trustee-approved: true })
        )
        (try! (process-withdrawal-if-approved fund-id))
        (ok true)
    )
)

;; Process withdrawal if all approvals are met
(define-private (process-withdrawal-if-approved (fund-id uint))
    (let
        (
            (fund (unwrap! (get-fund fund-id) err-fund-not-found))
            (request (unwrap! (get-withdrawal-request fund-id) err-fund-not-found))
        )
        (if (and (get parent-approved request) (get trustee-approved request))
            (begin
                (try! (as-contract (stx-transfer? 
                    (get amount request) 
                    tx-sender 
                    (get recipient request)
                )))
                (map-set college-funds
                    { fund-id: fund-id }
                    (merge fund { 
                        balance: (- (get balance fund) (get amount request)),
                        withdrawal-locked: false
                    })
                )
                (map-delete withdrawal-requests { fund-id: fund-id })
                (ok true)
            )
            (ok false)
        )
    )
)

;; Cancel withdrawal request (by parent only)
(define-public (cancel-withdrawal (fund-id uint))
    (let
        (
            (fund (unwrap! (get-fund fund-id) err-fund-not-found))
        )
        (asserts! (is-eq tx-sender (get parent fund)) err-not-authorized)
        (map-delete withdrawal-requests { fund-id: fund-id })
        (map-set college-funds
            { fund-id: fund-id }
            (merge fund { withdrawal-locked: false })
        )
        (ok true)
    )
)