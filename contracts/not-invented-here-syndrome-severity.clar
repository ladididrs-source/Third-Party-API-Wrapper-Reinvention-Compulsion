;; title: not-invented-here-syndrome-severity
;; version: 1.0.0
;; summary: Tracks the resistance level to using battle-tested libraries vs building from scratch
;; description: This contract measures and records Not Invented Here (NIH) syndrome severity,
;;              helping teams assess when custom solutions are chosen over existing libraries.

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-SEVERITY (err u101))
(define-constant ERR-PROJECT-NOT-FOUND (err u102))
(define-constant ERR-ALREADY-EXISTS (err u103))
(define-constant ERR-INVALID-INPUT (err u104))
(define-constant ERR-CALCULATION-ERROR (err u105))

;; Severity thresholds
(define-constant SEVERITY-MIN u0)
(define-constant SEVERITY-MAX u100)
(define-constant SEVERITY-LOW-THRESHOLD u30)
(define-constant SEVERITY-MEDIUM-THRESHOLD u60)
(define-constant SEVERITY-HIGH-THRESHOLD u85)

;; Contract owner
(define-data-var contract-owner principal tx-sender)
(define-data-var total-projects uint u0)
(define-data-var total-assessments uint u0)

;; Data structure for project assessment
(define-map projects
  { project-id: uint }
  {
    owner: principal,
    project-name: (string-ascii 100),
    severity-score: uint,
    library-alternatives: uint,
    team-size: uint,
    estimated-dev-hours: uint,
    justification: (string-ascii 500),
    created-at: uint,
    updated-at: uint,
    is-active: bool
  }
)

;; Track decision history for each project
(define-map decision-history
  { project-id: uint, decision-index: uint }
  {
    decision-maker: principal,
    decision-type: (string-ascii 50),
    severity-before: uint,
    severity-after: uint,
    timestamp: uint,
    notes: (string-ascii 300)
  }
)

;; Track project decision counts
(define-map project-decision-count
  { project-id: uint }
  { count: uint }
)

;; User statistics
(define-map user-stats
  { user: principal }
  {
    projects-created: uint,
    total-assessments: uint,
    average-severity: uint,
    last-activity: uint
  }
)

;; Calculate severity level based on multiple factors
(define-private (calculate-severity-score 
  (library-alternatives uint) 
  (team-size uint) 
  (estimated-dev-hours uint))
  (let
    (
      (alt-score (if (> library-alternatives u5) u40 (* library-alternatives u8)))
      (team-score (if (> team-size u10) u30 (* team-size u3)))
      (hours-score (if (> estimated-dev-hours u500) u30 (/ estimated-dev-hours u17)))
      (total-score (+ alt-score (+ team-score hours-score)))
    )
    (if (<= total-score SEVERITY-MAX)
      (ok total-score)
      (ok SEVERITY-MAX)
    )
  )
)

;; Get severity category as string
(define-read-only (get-severity-category (severity uint))
  (if (<= severity SEVERITY-LOW-THRESHOLD)
    (ok "low")
    (if (<= severity SEVERITY-MEDIUM-THRESHOLD)
      (ok "medium")
      (if (<= severity SEVERITY-HIGH-THRESHOLD)
        (ok "high")
        (ok "critical")
      )
    )
  )
)

;; Create a new project assessment
(define-public (assess-severity
  (project-name (string-ascii 100))
  (library-alternatives uint)
  (team-size uint)
  (estimated-dev-hours uint)
  (justification (string-ascii 500)))
  (let
    (
      (project-id (+ (var-get total-projects) u1))
      (calculated-severity (unwrap! (calculate-severity-score library-alternatives team-size estimated-dev-hours) ERR-CALCULATION-ERROR))
    )
    (asserts! (> (len project-name) u0) ERR-INVALID-INPUT)
    (asserts! (> library-alternatives u0) ERR-INVALID-INPUT)
    (asserts! (> team-size u0) ERR-INVALID-INPUT)
    
    (map-set projects
      { project-id: project-id }
      {
        owner: tx-sender,
        project-name: project-name,
        severity-score: calculated-severity,
        library-alternatives: library-alternatives,
        team-size: team-size,
        estimated-dev-hours: estimated-dev-hours,
        justification: justification,
        created-at: burn-block-height,
        updated-at: burn-block-height,
        is-active: true
      }
    )
    
    (map-set project-decision-count
      { project-id: project-id }
      { count: u0 }
    )
    
    (update-user-stats tx-sender)
    (var-set total-projects project-id)
    (var-set total-assessments (+ (var-get total-assessments) u1))
    
    (ok project-id)
  )
)

;; Update project decision
(define-public (update-decision
  (project-id uint)
  (decision-type (string-ascii 50))
  (new-severity uint)
  (notes (string-ascii 300)))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
      (decision-count-data (unwrap! (map-get? project-decision-count { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
      (decision-index (get count decision-count-data))
      (old-severity (get severity-score project))
    )
    (asserts! (is-eq (get owner project) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (and (>= new-severity SEVERITY-MIN) (<= new-severity SEVERITY-MAX)) ERR-INVALID-SEVERITY)
    (asserts! (get is-active project) ERR-INVALID-INPUT)
    
    (map-set decision-history
      { project-id: project-id, decision-index: decision-index }
      {
        decision-maker: tx-sender,
        decision-type: decision-type,
        severity-before: old-severity,
        severity-after: new-severity,
        timestamp: burn-block-height,
        notes: notes
      }
    )
    
    (map-set projects
      { project-id: project-id }
      (merge project { severity-score: new-severity, updated-at: burn-block-height })
    )
    
    (map-set project-decision-count
      { project-id: project-id }
      { count: (+ decision-index u1) }
    )
    
    (ok true)
  )
)

;; Update user statistics
(define-private (update-user-stats (user principal))
  (let
    (
      (current-stats (default-to 
        { projects-created: u0, total-assessments: u0, average-severity: u0, last-activity: u0 }
        (map-get? user-stats { user: user })
      ))
    )
    (map-set user-stats
      { user: user }
      {
        projects-created: (+ (get projects-created current-stats) u1),
        total-assessments: (+ (get total-assessments current-stats) u1),
        average-severity: (get average-severity current-stats),
        last-activity: burn-block-height
      }
    )
    true
  )
)

;; Get project data
(define-read-only (get-project-data (project-id uint))
  (ok (map-get? projects { project-id: project-id }))
)

;; Get decision history
(define-read-only (get-decision-history (project-id uint) (decision-index uint))
  (ok (map-get? decision-history { project-id: project-id, decision-index: decision-index }))
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-stats { user: user }))
)

;; Get total projects
(define-read-only (get-total-projects)
  (ok (var-get total-projects))
)

;; Get total assessments
(define-read-only (get-total-assessments)
  (ok (var-get total-assessments))
)

;; Check if user owns project
(define-read-only (is-project-owner (project-id uint) (user principal))
  (match (map-get? projects { project-id: project-id })
    project (ok (is-eq (get owner project) user))
    (ok false)
  )
)

