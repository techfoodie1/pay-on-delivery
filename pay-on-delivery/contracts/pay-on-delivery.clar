;; Pay-on-Delivery E-commerce Smart Contract
;; Enables secure payments that are released only after delivery confirmation

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-already-exists (err u105))

;; Order status types
(define-constant status-pending u1)
(define-constant status-paid u2)
(define-constant status-shipped u3)
(define-constant status-delivered u4)
(define-constant status-completed u5)
(define-constant status-disputed u6)
(define-constant status-cancelled u7)

;; Data Variables
(define-data-var order-nonce uint u0)

;; Data Maps
(define-map orders
  uint
  {
    buyer: principal,
    seller: principal,
    amount: uint,
    status: uint,
    created-at: uint,
    delivered-at: (optional uint)
  }
)

(define-map escrow
  uint
  uint
)

;; Read-only functions
(define-read-only (get-order (order-id uint))
  (map-get? orders order-id)
)

(define-read-only (get-escrow-balance (order-id uint))
  (default-to u0 (map-get? escrow order-id))
)

(define-read-only (get-order-status (order-id uint))
  (match (map-get? orders order-id)
    order (ok (get status order))
    err-not-found
  )
)

;; Public functions

;; Create a new order
(define-public (create-order (seller principal) (amount uint))
  (let
    (
      (order-id (+ (var-get order-nonce) u1))
    )
    (asserts! (> amount u0) err-insufficient-funds)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set orders order-id
      {
        buyer: tx-sender,
        seller: seller,
        amount: amount,
        status: status-paid,
        created-at: stacks-block-height,
        delivered-at: none
      }
    )
    (map-set escrow order-id amount)
    (var-set order-nonce order-id)
    (ok order-id)
  )
)

;; Seller marks order as shipped
(define-public (mark-shipped (order-id uint))
  (let
    (
      (order (unwrap! (map-get? orders order-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get seller order)) err-unauthorized)
    (asserts! (is-eq (get status order) status-paid) err-invalid-status)
    (map-set orders order-id
      (merge order { status: status-shipped })
    )
    (ok true)
  )
)

;; Buyer confirms delivery and releases payment
(define-public (confirm-delivery (order-id uint))
  (let
    (
      (order (unwrap! (map-get? orders order-id) err-not-found))
      (escrowed-amount (unwrap! (map-get? escrow order-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get buyer order)) err-unauthorized)
    (asserts! (is-eq (get status order) status-shipped) err-invalid-status)
    (try! (as-contract (stx-transfer? escrowed-amount tx-sender (get seller order))))
    (map-set orders order-id
      (merge order { 
        status: status-completed,
        delivered-at: (some stacks-block-height)
      })
    )
    (map-delete escrow order-id)
    (ok true)
  )
)

;; Buyer can dispute an order
(define-public (dispute-order (order-id uint))
  (let
    (
      (order (unwrap! (map-get? orders order-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get buyer order)) err-unauthorized)
    (asserts! (or 
      (is-eq (get status order) status-shipped)
      (is-eq (get status order) status-paid)
    ) err-invalid-status)
    (map-set orders order-id
      (merge order { status: status-disputed })
    )
    (ok true)
  )
)

;; Contract owner resolves dispute (can refund buyer or pay seller)
(define-public (resolve-dispute (order-id uint) (refund-buyer bool))
  (let
    (
      (order (unwrap! (map-get? orders order-id) err-not-found))
      (escrowed-amount (unwrap! (map-get? escrow order-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status order) status-disputed) err-invalid-status)
    (if refund-buyer
      (begin
        (try! (as-contract (stx-transfer? escrowed-amount tx-sender (get buyer order))))
        (map-set orders order-id
          (merge order { status: status-cancelled })
        )
      )
      (begin
        (try! (as-contract (stx-transfer? escrowed-amount tx-sender (get seller order))))
        (map-set orders order-id
          (merge order { 
            status: status-completed,
            delivered-at: (some stacks-block-height)
          })
        )
      )
    )
    (map-delete escrow order-id)
    (ok true)
  )
)

;; Buyer can cancel order before it ships (gets refund)
(define-public (cancel-order (order-id uint))
  (let
    (
      (order (unwrap! (map-get? orders order-id) err-not-found))
      (escrowed-amount (unwrap! (map-get? escrow order-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get buyer order)) err-unauthorized)
    (asserts! (is-eq (get status order) status-paid) err-invalid-status)
    (try! (as-contract (stx-transfer? escrowed-amount tx-sender (get buyer order))))
    (map-set orders order-id
      (merge order { status: status-cancelled })
    )
    (map-delete escrow order-id)
    (ok true)
  )
)