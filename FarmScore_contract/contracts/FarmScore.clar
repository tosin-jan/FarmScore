;; title: FarmScore
;; version: 1.0.0
;; summary: A protocol that scores yield farming addresses based on strategy performance and sustainability
;; description: Creates synthetic yield derivatives based on farming performance metrics

;; ========================================
;; Traits
;; ========================================

;; ========================================
;; Token Definitions
;; ========================================

;; Synthetic yield derivative token - represents tokenized farming performance
(define-fungible-token farm-score-token)

;; ========================================
;; Constants
;; ========================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-FARMER-NOT-FOUND (err u101))
(define-constant ERR-INVALID-SCORE (err u102))
(define-constant ERR-STRATEGY-NOT-FOUND (err u103))
(define-constant ERR-ALREADY-REGISTERED (err u104))
(define-constant ERR-INSUFFICIENT-BALANCE (err u105))
(define-constant ERR-INVALID-AMOUNT (err u106))
(define-constant ERR-COOLDOWN-ACTIVE (err u107))
(define-constant ERR-STRATEGY-EXISTS (err u108))

;; Score thresholds
(define-constant SCORE-MAX u1000)
(define-constant SCORE-MIN u0)
(define-constant ELITE-THRESHOLD u800)
(define-constant GOOD-THRESHOLD u600)
(define-constant AVERAGE-THRESHOLD u400)

;; Sustainability weights (out of 100)
(define-constant WEIGHT-APY u30)
(define-constant WEIGHT-CONSISTENCY u25)
(define-constant WEIGHT-RISK u25)
(define-constant WEIGHT-LONGEVITY u20)

;; Token minting rates per score tier
(define-constant ELITE-MINT-RATE u100)
(define-constant GOOD-MINT-RATE u50)
(define-constant AVERAGE-MINT-RATE u25)
(define-constant LOW-MINT-RATE u10)

;; Cooldown period in blocks (approximately 24 hours)
(define-constant SCORE-UPDATE-COOLDOWN u144)

;; ========================================
;; Data Variables
;; ========================================

;; Contract owner
(define-data-var contract-owner principal tx-sender)

;; Protocol statistics
(define-data-var total-farmers uint u0)
(define-data-var total-strategies uint u0)
(define-data-var total-score-updates uint u0)

;; Protocol enabled flag
(define-data-var protocol-enabled bool true)

;; ========================================
;; Data Maps
;; ========================================

;; Farmer profile storing comprehensive yield farming data
(define-map farmers
  principal
  {
    registered-at: uint,
    total-deposits: uint,
    current-score: uint,
    lifetime-earnings: uint,
    strategies-count: uint,
    last-score-update: uint,
    tier: (string-ascii 10)
  }
)

;; Strategy performance tracking
(define-map strategies
  { farmer: principal, strategy-id: uint }
  {
    name: (string-ascii 50),
    created-at: uint,
    apy-score: uint,
    consistency-score: uint,
    risk-score: uint,
    longevity-score: uint,
    total-value-locked: uint,
    is-active: bool
  }
)

;; Score history for tracking performance over time
(define-map score-history
  { farmer: principal, update-id: uint }
  {
    score: uint,
    block-height: uint,
    reason: (string-ascii 100)
  }
)

;; Farmer's score update counter
(define-map farmer-update-counter
  principal
  uint
)

;; Authorized oracles that can submit performance data
(define-map authorized-oracles
  principal
  bool
)

;; ========================================
;; Private Functions
;; ========================================

;; Check if caller is contract owner
(define-private (is-owner)
  (is-eq tx-sender (var-get contract-owner))
)

;; Check if caller is authorized oracle
(define-private (is-oracle (caller principal))
  (default-to false (map-get? authorized-oracles caller))
)

;; Calculate weighted score from component scores
(define-private (calculate-weighted-score
  (apy-score uint)
  (consistency-score uint)
  (risk-score uint)
  (longevity-score uint))
  (let
    (
      (weighted-apy (/ (* apy-score WEIGHT-APY) u100))
      (weighted-consistency (/ (* consistency-score WEIGHT-CONSISTENCY) u100))
      (weighted-risk (/ (* risk-score WEIGHT-RISK) u100))
      (weighted-longevity (/ (* longevity-score WEIGHT-LONGEVITY) u100))
    )
    (+ weighted-apy (+ weighted-consistency (+ weighted-risk weighted-longevity)))
  )
)

;; Determine tier based on score
(define-private (get-tier-from-score (score uint))
  (if (>= score ELITE-THRESHOLD)
    "elite"
    (if (>= score GOOD-THRESHOLD)
      "good"
      (if (>= score AVERAGE-THRESHOLD)
        "average"
        "low"
      )
    )
  )
)

;; Get mint rate based on tier
(define-private (get-mint-rate (score uint))
  (if (>= score ELITE-THRESHOLD)
    ELITE-MINT-RATE
    (if (>= score GOOD-THRESHOLD)
      GOOD-MINT-RATE
      (if (>= score AVERAGE-THRESHOLD)
        AVERAGE-MINT-RATE
        LOW-MINT-RATE
      )
    )
  )
)

;; Record score update in history
(define-private (record-score-history (farmer principal) (score uint) (reason (string-ascii 100)))
  (let
    (
      (update-count (default-to u0 (map-get? farmer-update-counter farmer)))
      (new-count (+ update-count u1))
    )
    (map-set farmer-update-counter farmer new-count)
    (map-set score-history
      { farmer: farmer, update-id: new-count }
      {
        score: score,
        block-height: stacks-block-height,
        reason: reason
      }
    )
    (var-set total-score-updates (+ (var-get total-score-updates) u1))
    new-count
  )
)

;; ========================================
;; Public Functions
;; ========================================

;; Register a new farmer in the protocol
(define-public (register-farmer)
  (let
    (
      (caller tx-sender)
      (existing-farmer (map-get? farmers caller))
    )
    (asserts! (var-get protocol-enabled) ERR-NOT-AUTHORIZED)
    (asserts! (is-none existing-farmer) ERR-ALREADY-REGISTERED)

    (map-set farmers caller
      {
        registered-at: stacks-block-height,
        total-deposits: u0,
        current-score: u0,
        lifetime-earnings: u0,
        strategies-count: u0,
        last-score-update: u0,
        tier: "low"
      }
    )
    (var-set total-farmers (+ (var-get total-farmers) u1))
    (ok true)
  )
)

;; Create a new farming strategy
(define-public (create-strategy (strategy-id uint) (name (string-ascii 50)))
  (let
    (
      (caller tx-sender)
      (farmer-data (map-get? farmers caller))
      (existing-strategy (map-get? strategies { farmer: caller, strategy-id: strategy-id }))
    )
    (asserts! (var-get protocol-enabled) ERR-NOT-AUTHORIZED)
    (asserts! (is-some farmer-data) ERR-FARMER-NOT-FOUND)
    (asserts! (is-none existing-strategy) ERR-STRATEGY-EXISTS)

    (map-set strategies
      { farmer: caller, strategy-id: strategy-id }
      {
        name: name,
        created-at: stacks-block-height,
        apy-score: u0,
        consistency-score: u0,
        risk-score: u0,
        longevity-score: u0,
        total-value-locked: u0,
        is-active: true
      }
    )

    ;; Update farmer's strategy count
    (match farmer-data
      data (begin
        (map-set farmers caller
          (merge data { strategies-count: (+ (get strategies-count data) u1) })
        )
        (var-set total-strategies (+ (var-get total-strategies) u1))
        (ok strategy-id)
      )
      ERR-FARMER-NOT-FOUND
    )
  )
)

;; Update strategy performance metrics (oracle only)
(define-public (update-strategy-metrics
  (farmer principal)
  (strategy-id uint)
  (apy-score uint)
  (consistency-score uint)
  (risk-score uint)
  (longevity-score uint)
  (tvl uint))
  (let
    (
      (strategy-data (map-get? strategies { farmer: farmer, strategy-id: strategy-id }))
    )
    (asserts! (var-get protocol-enabled) ERR-NOT-AUTHORIZED)
    (asserts! (or (is-owner) (is-oracle tx-sender)) ERR-NOT-AUTHORIZED)
    (asserts! (is-some strategy-data) ERR-STRATEGY-NOT-FOUND)
    (asserts! (and (<= apy-score SCORE-MAX) (<= consistency-score SCORE-MAX)
                   (<= risk-score SCORE-MAX) (<= longevity-score SCORE-MAX)) ERR-INVALID-SCORE)

    (match strategy-data
      data (begin
        (map-set strategies
          { farmer: farmer, strategy-id: strategy-id }
          (merge data {
            apy-score: apy-score,
            consistency-score: consistency-score,
            risk-score: risk-score,
            longevity-score: longevity-score,
            total-value-locked: tvl
          })
        )
        (ok true)
      )
      ERR-STRATEGY-NOT-FOUND
    )
  )
)

;; Update farmer's composite score based on their strategies
(define-public (update-farmer-score (farmer principal) (strategy-id uint))
  (let
    (
      (farmer-data (map-get? farmers farmer))
      (strategy-data (map-get? strategies { farmer: farmer, strategy-id: strategy-id }))
    )
    (asserts! (var-get protocol-enabled) ERR-NOT-AUTHORIZED)
    (asserts! (or (is-owner) (is-oracle tx-sender)) ERR-NOT-AUTHORIZED)
    (asserts! (is-some farmer-data) ERR-FARMER-NOT-FOUND)
    (asserts! (is-some strategy-data) ERR-STRATEGY-NOT-FOUND)

    (match farmer-data
      f-data (match strategy-data
        s-data (let
          (
            (new-score (calculate-weighted-score
              (get apy-score s-data)
              (get consistency-score s-data)
              (get risk-score s-data)
              (get longevity-score s-data)))
            (new-tier (get-tier-from-score new-score))
            (last-update (get last-score-update f-data))
          )
          ;; Check cooldown (skip for first update)
          (asserts! (or (is-eq last-update u0)
                       (>= stacks-block-height (+ last-update SCORE-UPDATE-COOLDOWN)))
                   ERR-COOLDOWN-ACTIVE)

          ;; Update farmer data
          (map-set farmers farmer
            (merge f-data {
              current-score: new-score,
              tier: new-tier,
              last-score-update: stacks-block-height
            })
          )

          ;; Record in history
          (record-score-history farmer new-score "Strategy performance update")

          (ok new-score)
        )
        ERR-STRATEGY-NOT-FOUND
      )
      ERR-FARMER-NOT-FOUND
    )
  )
)

;; Mint synthetic yield tokens based on farmer's score
(define-public (mint-yield-tokens)
  (let
    (
      (caller tx-sender)
      (farmer-data (map-get? farmers caller))
    )
    (asserts! (var-get protocol-enabled) ERR-NOT-AUTHORIZED)
    (asserts! (is-some farmer-data) ERR-FARMER-NOT-FOUND)

    (match farmer-data
      data (let
        (
          (score (get current-score data))
          (mint-amount (get-mint-rate score))
        )
        (asserts! (> score u0) ERR-INVALID-SCORE)

        ;; Mint tokens to farmer
        (try! (ft-mint? farm-score-token mint-amount caller))

        ;; Update lifetime earnings
        (map-set farmers caller
          (merge data { lifetime-earnings: (+ (get lifetime-earnings data) mint-amount) })
        )

        (ok mint-amount)
      )
      ERR-FARMER-NOT-FOUND
    )
  )
)

;; Transfer yield tokens
(define-public (transfer-tokens (amount uint) (recipient principal))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (var-get protocol-enabled) ERR-NOT-AUTHORIZED)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)

    (try! (ft-transfer? farm-score-token amount caller recipient))
    (ok true)
  )
)

;; Deposit value into strategy (updates TVL tracking)
(define-public (record-deposit (strategy-id uint) (amount uint))
  (let
    (
      (caller tx-sender)
      (farmer-data (map-get? farmers caller))
      (strategy-data (map-get? strategies { farmer: caller, strategy-id: strategy-id }))
    )
    (asserts! (var-get protocol-enabled) ERR-NOT-AUTHORIZED)
    (asserts! (is-some farmer-data) ERR-FARMER-NOT-FOUND)
    (asserts! (is-some strategy-data) ERR-STRATEGY-NOT-FOUND)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)

    (match farmer-data
      f-data (match strategy-data
        s-data (begin
          ;; Update farmer total deposits
          (map-set farmers caller
            (merge f-data { total-deposits: (+ (get total-deposits f-data) amount) })
          )
          ;; Update strategy TVL
          (map-set strategies
            { farmer: caller, strategy-id: strategy-id }
            (merge s-data { total-value-locked: (+ (get total-value-locked s-data) amount) })
          )
          (ok true)
        )
        ERR-STRATEGY-NOT-FOUND
      )
      ERR-FARMER-NOT-FOUND
    )
  )
)

;; Deactivate a strategy
(define-public (deactivate-strategy (strategy-id uint))
  (let
    (
      (caller tx-sender)
      (strategy-data (map-get? strategies { farmer: caller, strategy-id: strategy-id }))
    )
    (asserts! (is-some strategy-data) ERR-STRATEGY-NOT-FOUND)

    (match strategy-data
      data (begin
        (map-set strategies
          { farmer: caller, strategy-id: strategy-id }
          (merge data { is-active: false })
        )
        (ok true)
      )
      ERR-STRATEGY-NOT-FOUND
    )
  )
)

;; ========================================
;; Admin Functions
;; ========================================

;; Add authorized oracle
(define-public (add-oracle (oracle principal))
  (begin
    (asserts! (is-owner) ERR-NOT-AUTHORIZED)
    (map-set authorized-oracles oracle true)
    (ok true)
  )
)

;; Remove authorized oracle
(define-public (remove-oracle (oracle principal))
  (begin
    (asserts! (is-owner) ERR-NOT-AUTHORIZED)
    (map-set authorized-oracles oracle false)
    (ok true)
  )
)

;; Transfer contract ownership
(define-public (transfer-ownership (new-owner principal))
  (begin
    (asserts! (is-owner) ERR-NOT-AUTHORIZED)
    (var-set contract-owner new-owner)
    (ok true)
  )
)

;; Toggle protocol enabled status
(define-public (set-protocol-enabled (enabled bool))
  (begin
    (asserts! (is-owner) ERR-NOT-AUTHORIZED)
    (var-set protocol-enabled enabled)
    (ok true)
  )
)

;; ========================================
;; Read Only Functions
;; ========================================

;; Get farmer profile
(define-read-only (get-farmer (farmer principal))
  (map-get? farmers farmer)
)

;; Get strategy details
(define-read-only (get-strategy (farmer principal) (strategy-id uint))
  (map-get? strategies { farmer: farmer, strategy-id: strategy-id })
)

;; Get farmer's current score
(define-read-only (get-farmer-score (farmer principal))
  (match (map-get? farmers farmer)
    data (ok (get current-score data))
    ERR-FARMER-NOT-FOUND
  )
)

;; Get farmer's tier
(define-read-only (get-farmer-tier (farmer principal))
  (match (map-get? farmers farmer)
    data (ok (get tier data))
    ERR-FARMER-NOT-FOUND
  )
)

;; Get score history entry
(define-read-only (get-score-history-entry (farmer principal) (update-id uint))
  (map-get? score-history { farmer: farmer, update-id: update-id })
)

;; Get farmer's total score updates
(define-read-only (get-farmer-update-count (farmer principal))
  (default-to u0 (map-get? farmer-update-counter farmer))
)

;; Get protocol statistics
(define-read-only (get-protocol-stats)
  {
    total-farmers: (var-get total-farmers),
    total-strategies: (var-get total-strategies),
    total-score-updates: (var-get total-score-updates),
    protocol-enabled: (var-get protocol-enabled)
  }
)

;; Check if address is registered farmer
(define-read-only (is-registered-farmer (farmer principal))
  (is-some (map-get? farmers farmer))
)

;; Check if address is authorized oracle
(define-read-only (is-authorized-oracle (oracle principal))
  (default-to false (map-get? authorized-oracles oracle))
)

;; Get token balance
(define-read-only (get-token-balance (account principal))
  (ft-get-balance farm-score-token account)
)

;; Get total token supply
(define-read-only (get-total-supply)
  (ft-get-supply farm-score-token)
)

;; Calculate score preview (without updating)
(define-read-only (preview-score
  (apy-score uint)
  (consistency-score uint)
  (risk-score uint)
  (longevity-score uint))
  (if (and (<= apy-score SCORE-MAX) (<= consistency-score SCORE-MAX)
           (<= risk-score SCORE-MAX) (<= longevity-score SCORE-MAX))
    (ok (calculate-weighted-score apy-score consistency-score risk-score longevity-score))
    ERR-INVALID-SCORE
  )
)

;; Get tier thresholds
(define-read-only (get-tier-thresholds)
  {
    elite: ELITE-THRESHOLD,
    good: GOOD-THRESHOLD,
    average: AVERAGE-THRESHOLD,
    score-max: SCORE-MAX
  }
)

;; Get scoring weights
(define-read-only (get-scoring-weights)
  {
    apy: WEIGHT-APY,
    consistency: WEIGHT-CONSISTENCY,
    risk: WEIGHT-RISK,
    longevity: WEIGHT-LONGEVITY
  }
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (var-get contract-owner)
)
