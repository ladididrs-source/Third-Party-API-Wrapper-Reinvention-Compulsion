;; title: api-wrapper-maintenance-burden-realization
;; version: 1.0.0
;; summary: Captures regret metrics when teams realize the cost of maintaining custom API wrappers
;; description: This contract tracks the maintenance burden and regret experienced when
;;              custom API wrappers require updates after upstream API changes.

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-WRAPPER-NOT-FOUND (err u201))
(define-constant ERR-INVALID-BURDEN-SCORE (err u202))
(define-constant ERR-INVALID-INPUT (err u203))
(define-constant ERR-INCIDENT-NOT-FOUND (err u204))
(define-constant ERR-CALCULATION-ERROR (err u205))

;; Burden level constants
(define-constant BURDEN-MIN u0)
(define-constant BURDEN-MAX u100)
(define-constant BURDEN-LOW u25)
(define-constant BURDEN-MEDIUM u50)
(define-constant BURDEN-HIGH u75)

;; Regret multipliers
(define-constant REGRET-MULTIPLIER-LOW u1)
(define-constant REGRET-MULTIPLIER-MEDIUM u2)
(define-constant REGRET-MULTIPLIER-HIGH u3)
(define-constant REGRET-MULTIPLIER-CRITICAL u5)

;; Contract state
(define-data-var contract-owner principal tx-sender)
(define-data-var total-wrappers uint u0)
(define-data-var total-incidents uint u0)
(define-data-var global-regret-score uint u0)

;; Main wrapper tracking
(define-map api-wrappers
  { wrapper-id: uint }
  {
    owner: principal,
    wrapper-name: (string-ascii 100),
    api-provider: (string-ascii 100),
    initial-dev-hours: uint,
    total-maintenance-hours: uint,
    api-updates-handled: uint,
    breaking-changes: uint,
    current-burden-score: uint,
    cumulative-regret-score: uint,
    created-at: uint,
    last-updated: uint,
    is-active: bool
  }
)

;; Track individual maintenance incidents
(define-map maintenance-incidents
  { wrapper-id: uint, incident-id: uint }
  {
    reporter: principal,
    incident-type: (string-ascii 50),
    hours-spent: uint,
    breaking-change: bool,
    burden-increase: uint,
    description: (string-ascii 500),
    timestamp: uint,
    resolved: bool
  }
)

;; Track incident counts per wrapper
(define-map wrapper-incident-count
  { wrapper-id: uint }
  { count: uint }
)

;; Burden history snapshots
(define-map burden-snapshots
  { wrapper-id: uint, snapshot-id: uint }
  {
    burden-score: uint,
    regret-score: uint,
    total-hours: uint,
    timestamp: uint
  }
)

;; Track snapshot counts
(define-map wrapper-snapshot-count
  { wrapper-id: uint }
  { count: uint }
)

;; Team statistics
(define-map team-stats
  { team-principal: principal }
  {
    wrappers-created: uint,
    total-incidents: uint,
    total-maintenance-hours: uint,
    average-regret-score: uint,
    last-activity: uint
  }
)

;; Calculate burden score based on maintenance factors
(define-private (calculate-burden-score
  (maintenance-hours uint)
  (api-updates uint)
  (breaking-changes uint))
  (let
    (
      (hours-score (if (> maintenance-hours u200) u40 (/ maintenance-hours u5)))
      (updates-score (if (> api-updates u10) u30 (* api-updates u3)))
      (breaking-score (* breaking-changes u10))
      (total-burden (+ hours-score (+ updates-score breaking-score)))
    )
    (if (<= total-burden BURDEN-MAX)
      (ok total-burden)
      (ok BURDEN-MAX)
    )
  )
)

;; Calculate regret score with multipliers
(define-private (calculate-regret-score
  (burden-score uint)
  (incidents uint))
  (let
    (
      (multiplier 
        (if (>= burden-score BURDEN-HIGH)
          REGRET-MULTIPLIER-CRITICAL
          (if (>= burden-score BURDEN-MEDIUM)
            REGRET-MULTIPLIER-HIGH
            (if (>= burden-score BURDEN-LOW)
              REGRET-MULTIPLIER-MEDIUM
              REGRET-MULTIPLIER-LOW
            )
          )
        )
      )
      (base-regret (* burden-score multiplier))
      (incident-factor (+ u1 (/ incidents u5)))
      (final-regret (* base-regret incident-factor))
    )
    (ok final-regret)
  )
)

;; Register a new API wrapper
(define-public (record-burden
  (wrapper-name (string-ascii 100))
  (api-provider (string-ascii 100))
  (initial-dev-hours uint))
  (let
    (
      (wrapper-id (+ (var-get total-wrappers) u1))
    )
    (asserts! (> (len wrapper-name) u0) ERR-INVALID-INPUT)
    (asserts! (> (len api-provider) u0) ERR-INVALID-INPUT)
    (asserts! (> initial-dev-hours u0) ERR-INVALID-INPUT)
    
    (map-set api-wrappers
      { wrapper-id: wrapper-id }
      {
        owner: tx-sender,
        wrapper-name: wrapper-name,
        api-provider: api-provider,
        initial-dev-hours: initial-dev-hours,
        total-maintenance-hours: u0,
        api-updates-handled: u0,
        breaking-changes: u0,
        current-burden-score: u0,
        cumulative-regret-score: u0,
        created-at: burn-block-height,
        last-updated: burn-block-height,
        is-active: true
      }
    )
    
    (map-set wrapper-incident-count
      { wrapper-id: wrapper-id }
      { count: u0 }
    )
    
    (map-set wrapper-snapshot-count
      { wrapper-id: wrapper-id }
      { count: u0 }
    )
    
    (update-team-stats tx-sender)
    (var-set total-wrappers wrapper-id)
    
    (ok wrapper-id)
  )
)

;; Report a maintenance incident
(define-public (report-incident
  (wrapper-id uint)
  (incident-type (string-ascii 50))
  (hours-spent uint)
  (breaking-change bool)
  (description (string-ascii 500)))
  (let
    (
      (wrapper (unwrap! (map-get? api-wrappers { wrapper-id: wrapper-id }) ERR-WRAPPER-NOT-FOUND))
      (incident-count-data (unwrap! (map-get? wrapper-incident-count { wrapper-id: wrapper-id }) ERR-WRAPPER-NOT-FOUND))
      (incident-id (get count incident-count-data))
      (new-maintenance-hours (+ (get total-maintenance-hours wrapper) hours-spent))
      (new-updates (+ (get api-updates-handled wrapper) u1))
      (new-breaking (if breaking-change (+ (get breaking-changes wrapper) u1) (get breaking-changes wrapper)))
      (burden-increase (if breaking-change u15 u5))
      (new-burden-score-result (calculate-burden-score new-maintenance-hours new-updates new-breaking))
      (new-burden-score (unwrap! new-burden-score-result ERR-CALCULATION-ERROR))
      (new-regret-score-result (calculate-regret-score new-burden-score (+ incident-id u1)))
      (new-regret-score (unwrap! new-regret-score-result ERR-CALCULATION-ERROR))
    )
    (asserts! (is-eq (get owner wrapper) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (get is-active wrapper) ERR-INVALID-INPUT)
    (asserts! (> hours-spent u0) ERR-INVALID-INPUT)
    
    (map-set maintenance-incidents
      { wrapper-id: wrapper-id, incident-id: incident-id }
      {
        reporter: tx-sender,
        incident-type: incident-type,
        hours-spent: hours-spent,
        breaking-change: breaking-change,
        burden-increase: burden-increase,
        description: description,
        timestamp: burn-block-height,
        resolved: false
      }
    )
    
    (map-set api-wrappers
      { wrapper-id: wrapper-id }
      (merge wrapper {
        total-maintenance-hours: new-maintenance-hours,
        api-updates-handled: new-updates,
        breaking-changes: new-breaking,
        current-burden-score: new-burden-score,
        cumulative-regret-score: new-regret-score,
        last-updated: burn-block-height
      })
    )
    
    (map-set wrapper-incident-count
      { wrapper-id: wrapper-id }
      { count: (+ incident-id u1) }
    )
    
    (var-set total-incidents (+ (var-get total-incidents) u1))
    (unwrap! (create-burden-snapshot wrapper-id new-burden-score new-regret-score new-maintenance-hours) ERR-CALCULATION-ERROR)
    
    (ok incident-id)
  )
)

;; Create a burden snapshot
(define-private (create-burden-snapshot
  (wrapper-id uint)
  (burden-score uint)
  (regret-score uint)
  (total-hours uint))
  (let
    (
      (snapshot-count-data (unwrap! (map-get? wrapper-snapshot-count { wrapper-id: wrapper-id }) (ok false)))
      (snapshot-id (get count snapshot-count-data))
    )
    (map-set burden-snapshots
      { wrapper-id: wrapper-id, snapshot-id: snapshot-id }
      {
        burden-score: burden-score,
        regret-score: regret-score,
        total-hours: total-hours,
        timestamp: burn-block-height
      }
    )
    
    (map-set wrapper-snapshot-count
      { wrapper-id: wrapper-id }
      { count: (+ snapshot-id u1) }
    )
    
    (ok true)
  )
)

;; Update team statistics
(define-private (update-team-stats (team principal))
  (let
    (
      (current-stats (default-to
        { wrappers-created: u0, total-incidents: u0, total-maintenance-hours: u0, average-regret-score: u0, last-activity: u0 }
        (map-get? team-stats { team-principal: team })
      ))
    )
    (map-set team-stats
      { team-principal: team }
      {
        wrappers-created: (+ (get wrappers-created current-stats) u1),
        total-incidents: (get total-incidents current-stats),
        total-maintenance-hours: (get total-maintenance-hours current-stats),
        average-regret-score: (get average-regret-score current-stats),
        last-activity: burn-block-height
      }
    )
    true
  )
)

;; Calculate current regret score for a wrapper
(define-public (calculate-regret-score-public (wrapper-id uint))
  (let
    (
      (wrapper (unwrap! (map-get? api-wrappers { wrapper-id: wrapper-id }) ERR-WRAPPER-NOT-FOUND))
      (incident-count-data (unwrap! (map-get? wrapper-incident-count { wrapper-id: wrapper-id }) ERR-WRAPPER-NOT-FOUND))
      (incidents (get count incident-count-data))
      (burden-score (get current-burden-score wrapper))
    )
    (calculate-regret-score burden-score incidents)
  )
)

;; Get wrapper data
(define-read-only (get-wrapper-data (wrapper-id uint))
  (ok (map-get? api-wrappers { wrapper-id: wrapper-id }))
)

;; Get incident data
(define-read-only (get-incident-data (wrapper-id uint) (incident-id uint))
  (ok (map-get? maintenance-incidents { wrapper-id: wrapper-id, incident-id: incident-id }))
)

;; Get burden history snapshot
(define-read-only (get-burden-history (wrapper-id uint) (snapshot-id uint))
  (ok (map-get? burden-snapshots { wrapper-id: wrapper-id, snapshot-id: snapshot-id }))
)

;; Get team statistics
(define-read-only (get-team-stats (team principal))
  (ok (map-get? team-stats { team-principal: team }))
)

;; Get total wrappers
(define-read-only (get-total-wrappers)
  (ok (var-get total-wrappers))
)

;; Get total incidents
(define-read-only (get-total-incidents)
  (ok (var-get total-incidents))
)

;; Get burden category
(define-read-only (get-burden-category (burden-score uint))
  (if (<= burden-score BURDEN-LOW)
    (ok "low")
    (if (<= burden-score BURDEN-MEDIUM)
      (ok "medium")
      (if (<= burden-score BURDEN-HIGH)
        (ok "high")
        (ok "critical")
      )
    )
  )
)

;; Check if user owns wrapper
(define-read-only (is-wrapper-owner (wrapper-id uint) (user principal))
  (match (map-get? api-wrappers { wrapper-id: wrapper-id })
    wrapper (ok (is-eq (get owner wrapper) user))
    (ok false)
  )
)

