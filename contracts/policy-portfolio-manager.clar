(define-constant err-unauthorized (err u300))
(define-constant err-invalid-input (err u301))
(define-constant err-farmer-not-found (err u302))

(define-data-var total-farmers uint u0)
(define-data-var total-portfolio-value uint u0)

(define-map farmer-portfolios principal {
  policies-created: uint,
  total-premiums-paid: uint,
  total-claims-received: uint,
  active-policies: uint,
  reputation-score: uint,
  first-policy-block: uint,
  last-activity-block: uint
})

(define-map farmer-loyalty-tier principal (string-ascii 12))

(define-public (register-policy-creation 
  (farmer principal)
  (premium-amount uint)
  (coverage-amount uint))
  (let (
    (existing-portfolio (default-to
      {
        policies-created: u0,
        total-premiums-paid: u0,
        total-claims-received: u0,
        active-policies: u0,
        reputation-score: u50,
        first-policy-block: stacks-block-height,
        last-activity-block: stacks-block-height
      }
      (map-get? farmer-portfolios farmer)
    ))
    (new-policies (+ (get policies-created existing-portfolio) u1))
    (new-active (+ (get active-policies existing-portfolio) u1))
    (new-premiums (+ (get total-premiums-paid existing-portfolio) premium-amount))
  )
    (asserts! (> premium-amount u0) err-invalid-input)
    (map-set farmer-portfolios farmer (merge existing-portfolio {
      policies-created: new-policies,
      total-premiums-paid: new-premiums,
      active-policies: new-active,
      last-activity-block: stacks-block-height
    }))
    (if (is-eq (get policies-created existing-portfolio) u0)
      (var-set total-farmers (+ (var-get total-farmers) u1))
      true
    )
    (var-set total-portfolio-value (+ (var-get total-portfolio-value) coverage-amount))
    (update-loyalty-tier farmer new-policies new-premiums)
    (ok true)
  )
)

(define-public (register-claim-payout (farmer principal) (payout-amount uint))
  (let (
    (portfolio (unwrap! (map-get? farmer-portfolios farmer) err-farmer-not-found))
    (new-claims (+ (get total-claims-received portfolio) payout-amount))
    (new-active (if (> (get active-policies portfolio) u0) 
      (- (get active-policies portfolio) u1) u0))
    (new-reputation (calculate-reputation-score portfolio payout-amount))
  )
    (map-set farmer-portfolios farmer (merge portfolio {
      total-claims-received: new-claims,
      active-policies: new-active,
      reputation-score: new-reputation,
      last-activity-block: stacks-block-height
    }))
    (ok true)
  )
)

(define-private (calculate-reputation-score 
  (portfolio {policies-created: uint, total-premiums-paid: uint, total-claims-received: uint, active-policies: uint, reputation-score: uint, first-policy-block: uint, last-activity-block: uint})
  (new-claim uint))
  (let (
    (total-paid (get total-premiums-paid portfolio))
    (total-claimed (+ (get total-claims-received portfolio) new-claim))
    (claim-ratio (if (> total-paid u0) (/ (* total-claimed u100) total-paid) u200))
  )
    (if (< claim-ratio u50) u90
      (if (< claim-ratio u100) u70
        (if (< claim-ratio u150) u50 u30)
      )
    )
  )
)

(define-private (update-loyalty-tier (farmer principal) (policy-count uint) (total-paid uint))
  (let (
    (tier (if (>= policy-count u10) "PLATINUM"
      (if (>= policy-count u5) "GOLD"
        (if (>= policy-count u2) "SILVER" "BRONZE")
      )
    ))
  )
    (map-set farmer-loyalty-tier farmer tier)
  )
)

(define-read-only (get-farmer-portfolio (farmer principal))
  (map-get? farmer-portfolios farmer)
)

(define-read-only (get-loyalty-tier (farmer principal))
  (default-to "BRONZE" (map-get? farmer-loyalty-tier farmer))
)

(define-read-only (calculate-loyalty-discount (farmer principal))
  (let (
    (tier (get-loyalty-tier farmer))
  )
    (if (is-eq tier "PLATINUM") u20
      (if (is-eq tier "GOLD") u15
        (if (is-eq tier "SILVER") u10 u0)
      )
    )
  )
)

(define-read-only (get-total-farmers)
  (var-get total-farmers)
)

(define-read-only (get-total-portfolio-value)
  (var-get total-portfolio-value)
)

(define-read-only (get-farmer-metrics (farmer principal))
  (match (map-get? farmer-portfolios farmer)
    portfolio (ok {
      portfolio: portfolio,
      loyalty-tier: (get-loyalty-tier farmer),
      discount-percent: (calculate-loyalty-discount farmer),
      lifetime-roi: (if (> (get total-premiums-paid portfolio) u0)
        (/ (* (get total-claims-received portfolio) u100) (get total-premiums-paid portfolio))
        u0
      )
    })
    err-farmer-not-found
  )
)
