;; Simple Exercise Equipment Share
;; Home gym equipment lending system for apartment dwellers

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-borrowed (err u102))
(define-constant err-not-borrower (err u103))
(define-constant err-equipment-exists (err u104))

(define-map equipment
  { equipment-id: uint }
  {
    name: (string-ascii 64),
    owner: principal,
    borrower: (optional principal),
    borrowed-at: (optional uint),
    cleaning-required: bool
  }
)

(define-data-var next-equipment-id uint u1)

;; Add new equipment to the system
(define-public (add-equipment (name (string-ascii 64)))
  (let ((equipment-id (var-get next-equipment-id)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set equipment
      { equipment-id: equipment-id }
      {
        name: name,
        owner: tx-sender,
        borrower: none,
        borrowed-at: none,
        cleaning-required: false
      }
    )
    (var-set next-equipment-id (+ equipment-id u1))
    (ok equipment-id)
  )
)

;; Borrow equipment
(define-public (borrow-equipment (equipment-id uint))
  (match (map-get? equipment { equipment-id: equipment-id })
    equipment-data
    (begin
      (asserts! (is-none (get borrower equipment-data)) err-already-borrowed)
      (map-set equipment
        { equipment-id: equipment-id }
        (merge equipment-data {
          borrower: (some tx-sender),
          borrowed-at: (some stacks-block-height),
          cleaning-required: true
        })
      )
      (ok true)
    )
    err-not-found
  )
)

;; Return equipment
(define-public (return-equipment (equipment-id uint))
  (match (map-get? equipment { equipment-id: equipment-id })
    equipment-data
    (begin
      (asserts! (is-eq (some tx-sender) (get borrower equipment-data)) err-not-borrower)
      (map-set equipment
        { equipment-id: equipment-id }
        (merge equipment-data {
          borrower: none,
          borrowed-at: none,
          cleaning-required: false
        })
      )
      (ok true)
    )
    err-not-found
  )
)

;; Get equipment details
(define-read-only (get-equipment (equipment-id uint))
  (map-get? equipment { equipment-id: equipment-id })
)

;; Check if equipment is available
(define-read-only (is-equipment-available (equipment-id uint))
  (match (map-get? equipment { equipment-id: equipment-id })
    equipment-data (is-none (get borrower equipment-data))
    false
  )
)

;; Get total equipment count
(define-read-only (get-equipment-count)
  (- (var-get next-equipment-id) u1)
)
