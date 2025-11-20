
(define-constant contract-owner tx-sender)
(define-constant err-not-owner (err u100))
(define-constant err-invalid-valuation (err u101))
(define-constant err-agency-not-found (err u102))
(define-constant err-invalid-stage (err u103))
(define-constant err-unauthorized-buyer (err u104))

(define-map agencies
  { agency-id: uint }
  {
    owner: principal,
    name: (string-ascii 50),
    valuation: uint,
    status: (string-ascii 20),
    revenue-multiple: uint,
    created-at: uint
  }
)

(define-map buyout-structures
  { structure-id: uint }
  {
    agency-id: uint,
    buyer: principal,
    offer-price: uint,
    payment-terms: uint,
    approved: bool
  }
)

(define-map financing-arrangements
  { financing-id: uint }
  {
    buyout-id: uint,
    loan-amount: uint,
    loan-term-months: uint,
    interest-rate: uint,
    approved-by: principal
  }
)

(define-data-var next-agency-id uint u0)
(define-data-var next-buyout-id uint u0)
(define-data-var next-financing-id uint u0)
(define-data-var total-valuations uint u0)

(define-public (register-agency (name (string-ascii 50)) (revenue uint))
  (begin
    (asserts! (> revenue u0) err-invalid-valuation)
    (let (
      (agency-id (var-get next-agency-id))
      (valuation (* revenue u300))
    )
      (map-set agencies
        { agency-id: agency-id }
        {
          owner: tx-sender,
          name: name,
          valuation: valuation,
          status: "active",
          revenue-multiple: u300,
          created-at: u0
        }
      )
      (var-set next-agency-id (+ agency-id u1))
      (var-set total-valuations (+ (var-get total-valuations) valuation))
      (ok agency-id)
    )
  )
)

(define-public (create-buyout-offer (agency-id uint) (buyer principal) (offer-price uint))
  (begin
    (asserts! (> offer-price u0) err-invalid-valuation)
    (let (
      (agency (map-get? agencies { agency-id: agency-id }))
      (buyout-id (var-get next-buyout-id))
    )
      (asserts! (is-some agency) err-agency-not-found)
      (let (
        (current-agency (unwrap-panic agency))
      )
        (asserts! (is-eq tx-sender (get owner current-agency)) err-unauthorized-buyer)
        (map-set buyout-structures
          { structure-id: buyout-id }
          {
            agency-id: agency-id,
            buyer: buyer,
            offer-price: offer-price,
            payment-terms: u36,
            approved: false
          }
        )
        (var-set next-buyout-id (+ buyout-id u1))
        (ok buyout-id)
      )
    )
  )
)

(define-public (approve-buyout-structure (structure-id uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-not-owner)
    (let (
      (structure (map-get? buyout-structures { structure-id: structure-id }))
    )
      (asserts! (is-some structure) err-agency-not-found)
      (let (
        (current-structure (unwrap-panic structure))
      )
        (map-set buyout-structures
          { structure-id: structure-id }
          (merge current-structure { approved: true })
        )
        (ok true)
      )
    )
  )
)

(define-public (setup-financing (buyout-id uint) (loan-amount uint) (months uint) (rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-not-owner)
    (asserts! (and (> loan-amount u0) (<= rate u2000)) err-invalid-valuation)
    (let (
      (financing-id (var-get next-financing-id))
    )
      (map-set financing-arrangements
        { financing-id: financing-id }
        {
          buyout-id: buyout-id,
          loan-amount: loan-amount,
          loan-term-months: months,
          interest-rate: rate,
          approved-by: tx-sender
        }
      )
      (var-set next-financing-id (+ financing-id u1))
      (ok financing-id)
    )
  )
)

(define-read-only (get-agency (agency-id uint))
  (map-get? agencies { agency-id: agency-id })
)

(define-read-only (get-buyout-structure (structure-id uint))
  (map-get? buyout-structures { structure-id: structure-id })
)

(define-read-only (get-financing-arrangement (financing-id uint))
  (map-get? financing-arrangements { financing-id: financing-id })
)

(define-read-only (calculate-payment-monthly (offer-price uint) (months uint))
  (/ offer-price months)
)

(define-read-only (get-total-valuations)
  (var-get total-valuations)
)

