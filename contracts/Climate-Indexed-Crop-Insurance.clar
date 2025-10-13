(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-insufficient-funds (err u102))
(define-constant err-policy-expired (err u103))
(define-constant err-already-claimed (err u104))
(define-constant err-threshold-not-met (err u105))
(define-constant err-invalid-oracle (err u106))

(define-data-var contract-owner principal tx-sender)
(define-data-var oracle-address principal tx-sender)
(define-data-var policy-counter uint u0)

(define-map policies uint {
  farmer: principal,
  coverage-amount: uint,
  premium-paid: uint,
  start-block: uint,
  end-block: uint,
  rainfall-threshold: uint,
  temperature-threshold: uint,
  claimed: bool
})

(define-map weather-data uint {
  stacks-block-height: uint,
  rainfall: uint,
  temperature: uint,
  reporter: principal
})

(define-public (set-oracle (new-oracle principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) err-owner-only)
    (ok (var-set oracle-address new-oracle))
  )
)

(define-public (create-policy 
  (coverage-amount uint) 
  (premium uint) 
  (duration-blocks uint)
  (rainfall-threshold uint)
  (temperature-threshold uint))
  (let (
    (policy-id (+ (var-get policy-counter) u1))
    (current-block stacks-block-height)
  )
    (try! (stx-transfer? premium tx-sender (as-contract tx-sender)))
    (map-set policies policy-id {
      farmer: tx-sender,
      coverage-amount: coverage-amount,
      premium-paid: premium,
      start-block: current-block,
      end-block: (+ current-block duration-blocks),
      rainfall-threshold: rainfall-threshold,
      temperature-threshold: temperature-threshold,
      claimed: false
    })
    (var-set policy-counter policy-id)
    (ok policy-id)
  )
)

(define-public (report-weather (rainfall uint) (temperature uint))
  (begin
    (asserts! (is-eq tx-sender (var-get oracle-address)) err-invalid-oracle)
    (map-set weather-data stacks-block-height {
      stacks-block-height: stacks-block-height,
      rainfall: rainfall,
      temperature: temperature,
      reporter: tx-sender
    })
    (ok true)
  )
)

(define-public (claim-payout (policy-id uint))
  (let (
    (policy (unwrap! (map-get? policies policy-id) err-not-found))
    (current-block stacks-block-height)
  )
    (asserts! (is-eq tx-sender (get farmer policy)) err-owner-only)
    (asserts! (<= (get start-block policy) current-block) err-policy-expired)
    (asserts! (>= (get end-block policy) current-block) err-policy-expired)
    (asserts! (not (get claimed policy)) err-already-claimed)
    
    (let (
      (weather (get-weather-in-range (get start-block policy) (get end-block policy)))
      (avg-rainfall (get rainfall weather))
      (avg-temperature (get temperature weather))
      (payout-amount (calculate-payout policy avg-rainfall avg-temperature))
    )
      (asserts! (> payout-amount u0) err-threshold-not-met)
      
      (try! (as-contract (stx-transfer? payout-amount tx-sender (get farmer policy))))
      
      (map-set policies policy-id (merge policy { claimed: true }))
      (ok payout-amount)
    )
  )
)

(define-private (get-weather-in-range (start-block uint) (end-block uint))
  (let (
    (mid-block (/ (+ start-block end-block) u2))
  )
    (default-to 
      { rainfall: u0, temperature: u0 }
      (map-get? weather-data mid-block)
    )
  )
)

(define-private (calculate-payout (policy {farmer: principal, coverage-amount: uint, premium-paid: uint, start-block: uint, end-block: uint, rainfall-threshold: uint, temperature-threshold: uint, claimed: bool}) (rainfall uint) (temperature uint))
  (let (
    (rainfall-trigger (< rainfall (get rainfall-threshold policy)))
    (temperature-trigger (> temperature (get temperature-threshold policy)))
  )
    (if (or rainfall-trigger temperature-trigger)
      (let (
        (severity-multiplier 
          (if (and rainfall-trigger temperature-trigger) u100
            (if rainfall-trigger u75 u50)
          )
        )
      )
        (/ (* (get coverage-amount policy) severity-multiplier) u100)
      )
      u0
    )
  )
)

(define-public (get-policy (policy-id uint))
  (ok (map-get? policies policy-id))
)

(define-public (get-weather (height uint))
  (ok (map-get? weather-data height))
)

(define-public (get-contract-balance)
  (ok (stx-get-balance (as-contract tx-sender)))
)

(define-public (withdraw-funds (amount uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) err-owner-only)
    (try! (as-contract (stx-transfer? amount tx-sender (var-get contract-owner))))
    (ok amount)
  )
)

(define-public (fund-contract)
  (let (
    (amount (stx-get-balance tx-sender))
  )
    (if (> amount u0)
      (begin 
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (ok amount)
      )
      (ok u0)
    )
  )
)

(define-read-only (get-policy-count)
  (var-get policy-counter)
)

(define-read-only (get-oracle)
  (var-get oracle-address)
)

(define-read-only (is-policy-active (policy-id uint))
  (match (map-get? policies policy-id)
    policy (and 
      (<= (get start-block policy) stacks-block-height)
      (>= (get end-block policy) stacks-block-height)
      (not (get claimed policy))
    )
    false
  )
)

(define-read-only (estimate-payout (policy-id uint) (rainfall uint) (temperature uint))
  (match (map-get? policies policy-id)
    policy (ok (calculate-payout policy rainfall temperature))
    err-not-found
  )
)
