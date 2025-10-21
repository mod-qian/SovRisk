;; title: SovRisk
;; version: 1.0.0
;; summary: Risk-weighted synthetic token reflecting political stability, sovereign credit events, and conflict indices
;; description: A decentralized system for tracking and trading sovereign risk exposure through synthetic positions

;; traits
;;

;; token definitions
;; SIP-010 fungible token for the synthetic risk token
(define-fungible-token sovrisk-token)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-invalid-country (err u102))
(define-constant err-invalid-score (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-already-exists (err u105))
(define-constant err-not-found (err u106))
(define-constant err-invalid-amount (err u107))
(define-constant err-paused (err u108))

;; Score ranges: 0-100 where lower = higher risk
(define-constant min-score u0)
(define-constant max-score u100)

;; Risk weights for synthetic calculation
(define-constant political-stability-weight u40)
(define-constant credit-event-weight u35)
(define-constant conflict-index-weight u25)

;; data vars
;;
(define-data-var contract-paused bool false)
(define-data-var oracle-address principal contract-owner)
(define-data-var total-countries uint u0)
(define-data-var risk-adjustment-factor uint u100) ;; 100 = 1.0x (in basis points)

;; data maps
;;
;; Country risk data structure
(define-map country-risk-data
  { country-code: (string-ascii 3) }
  {
    political-stability-score: uint,
    credit-event-score: uint,
    conflict-index-score: uint,
    composite-risk-score: uint,
    last-updated: uint,
    is-active: bool
  }
)

;; User positions tracking
(define-map user-positions
  { user: principal, country-code: (string-ascii 3) }
  {
    long-position: uint,
    short-position: uint,
    entry-risk-score: uint,
    last-updated: uint
  }
)

;; Oracle whitelist
(define-map authorized-oracles
  { oracle: principal }
  { authorized: bool }
)

;; Country metadata
(define-map country-metadata
  { country-code: (string-ascii 3) }
  {
    country-name: (string-ascii 50),
    region: (string-ascii 30),
    is-registered: bool
  }
)

;; public functions
;;

;; Initialize a new country for risk tracking
(define-public (register-country (country-code (string-ascii 3))
                                 (country-name (string-ascii 50))
                                 (region (string-ascii 30)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? country-metadata { country-code: country-code })) err-already-exists)

    (map-set country-metadata
      { country-code: country-code }
      {
        country-name: country-name,
        region: region,
        is-registered: true
      }
    )

    (map-set country-risk-data
      { country-code: country-code }
      {
        political-stability-score: u50,
        credit-event-score: u50,
        conflict-index-score: u50,
        composite-risk-score: u50,
        last-updated: block-height,
        is-active: true
      }
    )

    (var-set total-countries (+ (var-get total-countries) u1))
    (ok true)
  )
)

;; Update risk scores (Oracle function)
(define-public (update-risk-scores (country-code (string-ascii 3))
                                   (political-score uint)
                                   (credit-score uint)
                                   (conflict-score uint))
  (let
    (
      (composite-score (calculate-composite-risk political-score credit-score conflict-score))
    )
    (asserts! (is-authorized-oracle tx-sender) err-not-authorized)
    (asserts! (is-some (map-get? country-metadata { country-code: country-code })) err-invalid-country)
    (asserts! (and
                (and (<= political-score max-score) (>= political-score min-score))
                (and (<= credit-score max-score) (>= credit-score min-score))
                (and (<= conflict-score max-score) (>= conflict-score min-score)))
              err-invalid-score)

    (map-set country-risk-data
      { country-code: country-code }
      {
        political-stability-score: political-score,
        credit-event-score: credit-score,
        conflict-index-score: conflict-score,
        composite-risk-score: composite-score,
        last-updated: block-height,
        is-active: true
      }
    )
    (ok composite-score)
  )
)

;; Open a long position (betting risk will decrease)
(define-public (open-long-position (country-code (string-ascii 3)) (amount uint))
  (let
    (
      (current-risk (get-country-risk-score country-code))
      (current-position (get-user-position tx-sender country-code))
    )
    (asserts! (not (var-get contract-paused)) err-paused)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-some current-risk) err-invalid-country)

    (try! (ft-mint? sovrisk-token amount tx-sender))

    (map-set user-positions
      { user: tx-sender, country-code: country-code }
      {
        long-position: (+ (get long-position current-position) amount),
        short-position: (get short-position current-position),
        entry-risk-score: (unwrap! current-risk err-invalid-country),
        last-updated: block-height
      }
    )
    (ok amount)
  )
)

;; Open a short position (betting risk will increase)
(define-public (open-short-position (country-code (string-ascii 3)) (amount uint))
  (let
    (
      (current-risk (get-country-risk-score country-code))
      (current-position (get-user-position tx-sender country-code))
    )
    (asserts! (not (var-get contract-paused)) err-paused)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-some current-risk) err-invalid-country)

    (try! (ft-mint? sovrisk-token amount tx-sender))

    (map-set user-positions
      { user: tx-sender, country-code: country-code }
      {
        long-position: (get long-position current-position),
        short-position: (+ (get short-position current-position) amount),
        entry-risk-score: (unwrap! current-risk err-invalid-country),
        last-updated: block-height
      }
    )
    (ok amount)
  )
)

;; Close a long position
(define-public (close-long-position (country-code (string-ascii 3)) (amount uint))
  (let
    (
      (current-position (get-user-position tx-sender country-code))
      (current-long (get long-position current-position))
    )
    (asserts! (not (var-get contract-paused)) err-paused)
    (asserts! (>= current-long amount) err-insufficient-balance)

    (try! (ft-burn? sovrisk-token amount tx-sender))

    (map-set user-positions
      { user: tx-sender, country-code: country-code }
      {
        long-position: (- current-long amount),
        short-position: (get short-position current-position),
        entry-risk-score: (get entry-risk-score current-position),
        last-updated: block-height
      }
    )
    (ok amount)
  )
)

;; Close a short position
(define-public (close-short-position (country-code (string-ascii 3)) (amount uint))
  (let
    (
      (current-position (get-user-position tx-sender country-code))
      (current-short (get short-position current-position))
    )
    (asserts! (not (var-get contract-paused)) err-paused)
    (asserts! (>= current-short amount) err-insufficient-balance)

    (try! (ft-burn? sovrisk-token amount tx-sender))

    (map-set user-positions
      { user: tx-sender, country-code: country-code }
      {
        long-position: (get long-position current-position),
        short-position: (- current-short amount),
        entry-risk-score: (get entry-risk-score current-position),
        last-updated: block-height
      }
    )
    (ok amount)
  )
)

;; Authorize a new oracle
(define-public (authorize-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-oracles
      { oracle: oracle }
      { authorized: true }
    )
    (ok true)
  )
)

;; Revoke oracle authorization
(define-public (revoke-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-oracles
      { oracle: oracle }
      { authorized: false }
    )
    (ok true)
  )
)

;; Toggle contract pause state
(define-public (set-contract-paused (paused bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused paused)
    (ok true)
  )
)

;; Update risk adjustment factor
(define-public (set-risk-adjustment-factor (factor uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set risk-adjustment-factor factor)
    (ok true)
  )
)

;; Deactivate a country
(define-public (deactivate-country (country-code (string-ascii 3)))
  (let
    (
      (country-data (unwrap! (map-get? country-risk-data { country-code: country-code }) err-invalid-country))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)

    (map-set country-risk-data
      { country-code: country-code }
      (merge country-data { is-active: false })
    )
    (ok true)
  )
)

;; read only functions
;;

;; Get composite risk score for a country
(define-read-only (get-country-risk-score (country-code (string-ascii 3)))
  (match (map-get? country-risk-data { country-code: country-code })
    country-data (some (get composite-risk-score country-data))
    none
  )
)

;; Get full country risk data
(define-read-only (get-country-data (country-code (string-ascii 3)))
  (map-get? country-risk-data { country-code: country-code })
)

;; Get country metadata
(define-read-only (get-country-metadata (country-code (string-ascii 3)))
  (map-get? country-metadata { country-code: country-code })
)

;; Get user position for a specific country
(define-read-only (get-user-position (user principal) (country-code (string-ascii 3)))
  (default-to
    {
      long-position: u0,
      short-position: u0,
      entry-risk-score: u0,
      last-updated: u0
    }
    (map-get? user-positions { user: user, country-code: country-code })
  )
)

;; Calculate position P&L
(define-read-only (calculate-position-pnl (user principal) (country-code (string-ascii 3)))
  (let
    (
      (position (get-user-position user country-code))
      (current-risk (unwrap! (get-country-risk-score country-code) (err err-invalid-country)))
      (entry-risk (get entry-risk-score position))
      (risk-change (if (> current-risk entry-risk)
                      (- current-risk entry-risk)
                      (- entry-risk current-risk)))
      (is-risk-increased (> current-risk entry-risk))
      (long-pos (get long-position position))
      (short-pos (get short-position position))
    )
    (ok {
      long-pnl: (if is-risk-increased
                   (- u0 (* long-pos risk-change))
                   (* long-pos risk-change)),
      short-pnl: (if is-risk-increased
                    (* short-pos risk-change)
                    (- u0 (* short-pos risk-change))),
      total-pnl: (if is-risk-increased
                    (+ (* short-pos risk-change) (- u0 (* long-pos risk-change)))
                    (+ (* long-pos risk-change) (- u0 (* short-pos risk-change))))
    })
  )
)

;; Check if an oracle is authorized
(define-read-only (is-authorized-oracle (oracle principal))
  (default-to false
    (get authorized (map-get? authorized-oracles { oracle: oracle }))
  )
)

;; Get token balance
(define-read-only (get-balance (account principal))
  (ok (ft-get-balance sovrisk-token account))
)

;; Get total token supply
(define-read-only (get-total-supply)
  (ok (ft-get-supply sovrisk-token))
)

;; Get contract state
(define-read-only (get-contract-state)
  (ok {
    paused: (var-get contract-paused),
    total-countries: (var-get total-countries),
    risk-adjustment-factor: (var-get risk-adjustment-factor),
    oracle: (var-get oracle-address)
  })
)

;; private functions
;;

;; Calculate composite risk score from individual components
(define-private (calculate-composite-risk (political uint) (credit uint) (conflict uint))
  (let
    (
      (weighted-political (/ (* political political-stability-weight) u100))
      (weighted-credit (/ (* credit credit-event-weight) u100))
      (weighted-conflict (/ (* conflict conflict-index-weight) u100))
      (total-score (+ (+ weighted-political weighted-credit) weighted-conflict))
      (adjusted-score (/ (* total-score (var-get risk-adjustment-factor)) u100))
    )
    adjusted-score
  )
)

;; Initialize contract with owner as oracle
(begin
  (map-set authorized-oracles
    { oracle: contract-owner }
    { authorized: true }
  )
)
