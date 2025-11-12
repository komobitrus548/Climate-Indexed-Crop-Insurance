(define-constant err-invalid-params (err u200))
(define-constant err-no-history (err u201))

(define-data-var total-risk-exposure uint u0)
(define-data-var risk-calculation-count uint u0)

(define-map policy-risk-scores uint {
  policy-id: uint,
  risk-score: uint,
  risk-category: (string-ascii 10),
  calculation-block: uint
})

(define-map historical-weather-stats uint {
  block-range-start: uint,
  avg-rainfall: uint,
  avg-temperature: uint,
  data-points: uint
})

(define-public (calculate-risk-score 
  (coverage-amount uint)
  (premium uint)
  (rainfall-threshold uint)
  (temperature-threshold uint)
  (duration-blocks uint))
  (let (
    (leverage-ratio (if (> premium u0) (/ (* coverage-amount u100) premium) u1000))
    (rainfall-risk (calculate-rainfall-risk rainfall-threshold))
    (temperature-risk (calculate-temperature-risk temperature-threshold))
    (duration-risk (calculate-duration-risk duration-blocks))
    (base-risk (+ (+ rainfall-risk temperature-risk) duration-risk))
    (adjusted-risk (/ (* base-risk leverage-ratio) u100))
    (final-score (if (> adjusted-risk u100) u100 adjusted-risk))
  )
    (asserts! (and (> coverage-amount u0) (> premium u0)) err-invalid-params)
    (ok {
      risk-score: final-score,
      risk-category: (categorize-risk final-score),
      leverage-ratio: leverage-ratio,
      component-risks: { rainfall: rainfall-risk, temperature: temperature-risk, duration: duration-risk }
    })
  )
)

(define-public (register-policy-risk (policy-id uint) (risk-score uint))
  (begin
    (map-set policy-risk-scores policy-id {
      policy-id: policy-id,
      risk-score: risk-score,
      risk-category: (categorize-risk risk-score),
      calculation-block: stacks-block-height
    })
    (var-set total-risk-exposure (+ (var-get total-risk-exposure) risk-score))
    (var-set risk-calculation-count (+ (var-get risk-calculation-count) u1))
    (ok true)
  )
)

(define-private (calculate-rainfall-risk (threshold uint))
  (if (< threshold u30) u40
    (if (< threshold u50) u30
      (if (< threshold u70) u20 u10)
    )
  )
)

(define-private (calculate-temperature-risk (threshold uint))
  (if (> threshold u40) u35
    (if (> threshold u35) u25
      (if (> threshold u30) u15 u5)
    )
  )
)

(define-private (calculate-duration-risk (duration uint))
  (if (> duration u4320) u25
    (if (> duration u2880) u20
      (if (> duration u1440) u15 u10)
    )
  )
)

(define-private (categorize-risk (score uint))
  (if (>= score u70) "CRITICAL"
    (if (>= score u50) "HIGH"
      (if (>= score u30) "MODERATE" "LOW")
    )
  )
)

(define-read-only (get-policy-risk (policy-id uint))
  (map-get? policy-risk-scores policy-id)
)

(define-read-only (get-total-risk-exposure)
  (var-get total-risk-exposure)
)

(define-read-only (get-average-portfolio-risk)
  (let (
    (total-risk (var-get total-risk-exposure))
    (count (var-get risk-calculation-count))
  )
    (if (> count u0) (/ total-risk count) u0)
  )
)

(define-read-only (suggest-premium 
  (coverage-amount uint)
  (base-premium uint)
  (risk-score uint))
  (let (
    (risk-multiplier (+ u100 risk-score))
    (suggested (/ (* base-premium risk-multiplier) u100))
  )
    (if (< suggested base-premium) base-premium suggested)
  )
)
