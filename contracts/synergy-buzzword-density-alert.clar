;; title: synergy-buzzword-density-alert
;; version: 1.0.0
;; summary: Flags meetings with excessive corporate buzzword usage
;; description: This smart contract analyzes meeting metadata and flags meetings
;;              with more than 5 occurrences of corporate buzzwords like
;;              'circle back', 'synergy', or 'low-hanging fruit'

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-buzzword-count (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-threshold (err u105))

(define-constant alert-threshold u5)
(define-constant max-buzzword-count u100)
(define-constant max-meeting-title-length u200)

;; Data Variables
(define-data-var total-meetings-flagged uint u0)
(define-data-var total-meetings-analyzed uint u0)
(define-data-var global-buzzword-threshold uint u5)
(define-data-var contract-paused bool false)

;; Data Maps
(define-map meetings
  { meeting-id: uint }
  {
    organizer: principal,
    buzzword-count: uint,
    is-flagged: bool,
    timestamp: uint,
    meeting-title: (string-ascii 200),
    attendee-count: uint
  }
)

(define-map meeting-buzzword-details
  { meeting-id: uint }
  {
    circle-back-count: uint,
    synergy-count: uint,
    low-hanging-fruit-count: uint,
    leverage-count: uint,
    touch-base-count: uint
  }
)

(define-map organizer-stats
  { organizer: principal }
  {
    total-meetings: uint,
    flagged-meetings: uint,
    total-buzzwords: uint,
    average-buzzword-density: uint
  }
)

(define-map meeting-alerts
  { meeting-id: uint }
  {
    alert-level: (string-ascii 20),
    severity-score: uint,
    alerted-at: uint,
    reviewed: bool
  }
)

;; Public Functions

;; Submit a meeting for analysis
(define-public (submit-meeting
    (meeting-id uint)
    (meeting-title (string-ascii 200))
    (attendee-count uint)
    (circle-back uint)
    (synergy uint)
    (low-hanging-fruit uint)
    (leverage uint)
    (touch-base uint))
  (let
    (
      (total-buzzwords (+ (+ (+ circle-back synergy) (+ low-hanging-fruit leverage)) touch-base))
      (is-flagged (>= total-buzzwords (var-get global-buzzword-threshold)))
    )
    (asserts! (not (var-get contract-paused)) (err u106))
    (asserts! (is-none (map-get? meetings { meeting-id: meeting-id })) err-already-exists)
    (asserts! (<= total-buzzwords max-buzzword-count) err-invalid-buzzword-count)
    
    ;; Store meeting data
    (map-set meetings
      { meeting-id: meeting-id }
      {
        organizer: tx-sender,
        buzzword-count: total-buzzwords,
        is-flagged: is-flagged,
        timestamp: stacks-block-height,
        meeting-title: meeting-title,
        attendee-count: attendee-count
      }
    )
    
    ;; Store buzzword details
    (map-set meeting-buzzword-details
      { meeting-id: meeting-id }
      {
        circle-back-count: circle-back,
        synergy-count: synergy,
        low-hanging-fruit-count: low-hanging-fruit,
        leverage-count: leverage,
        touch-base-count: touch-base
      }
    )
    
    ;; Update organizer stats
    (update-organizer-stats tx-sender total-buzzwords is-flagged)
    
    ;; Update global counters
    (var-set total-meetings-analyzed (+ (var-get total-meetings-analyzed) u1))
    
    ;; Create alert if flagged
    (if is-flagged
      (begin
        (var-set total-meetings-flagged (+ (var-get total-meetings-flagged) u1))
        (create-alert meeting-id total-buzzwords)
      )
      (ok true)
    )
  )
)

;; Create an alert for a flagged meeting
(define-private (create-alert (meeting-id uint) (buzzword-count uint))
  (let
    (
      (severity-score (calculate-severity-score buzzword-count))
      (alert-level (get-alert-level severity-score))
    )
    (map-set meeting-alerts
      { meeting-id: meeting-id }
      {
        alert-level: alert-level,
        severity-score: severity-score,
        alerted-at: stacks-block-height,
        reviewed: false
      }
    )
    (ok true)
  )
)

;; Mark an alert as reviewed
(define-public (mark-alert-reviewed (meeting-id uint))
  (let
    (
      (meeting (unwrap! (map-get? meetings { meeting-id: meeting-id }) err-not-found))
      (alert (unwrap! (map-get? meeting-alerts { meeting-id: meeting-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender (get organizer meeting)) (is-eq tx-sender contract-owner)) err-unauthorized)
    (map-set meeting-alerts
      { meeting-id: meeting-id }
      (merge alert { reviewed: true })
    )
    (ok true)
  )
)

;; Update organizer statistics
(define-private (update-organizer-stats (organizer principal) (buzzwords uint) (flagged bool))
  (let
    (
      (current-stats (default-to
        { total-meetings: u0, flagged-meetings: u0, total-buzzwords: u0, average-buzzword-density: u0 }
        (map-get? organizer-stats { organizer: organizer })))
      (new-total-meetings (+ (get total-meetings current-stats) u1))
      (new-flagged-meetings (if flagged (+ (get flagged-meetings current-stats) u1) (get flagged-meetings current-stats)))
      (new-total-buzzwords (+ (get total-buzzwords current-stats) buzzwords))
      (new-average (/ new-total-buzzwords new-total-meetings))
    )
    (map-set organizer-stats
      { organizer: organizer }
      {
        total-meetings: new-total-meetings,
        flagged-meetings: new-flagged-meetings,
        total-buzzwords: new-total-buzzwords,
        average-buzzword-density: new-average
      }
    )
  )
)

;; Calculate severity score based on buzzword count
(define-private (calculate-severity-score (buzzword-count uint))
  (if (>= buzzword-count u20)
    u100
    (if (>= buzzword-count u15)
      u75
      (if (>= buzzword-count u10)
        u50
        u25
      )
    )
  )
)

;; Get alert level based on severity score
(define-private (get-alert-level (severity-score uint))
  (if (>= severity-score u75)
    "CRITICAL"
    (if (>= severity-score u50)
      "HIGH"
      (if (>= severity-score u25)
        "MEDIUM"
        "LOW"
      )
    )
  )
)

;; Update global buzzword threshold (owner only)
(define-public (update-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (>= new-threshold u1) (<= new-threshold u50)) err-invalid-threshold)
    (var-set global-buzzword-threshold new-threshold)
    (ok true)
  )
)

;; Pause or unpause the contract (owner only)
(define-public (set-contract-paused (paused bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused paused)
    (ok true)
  )
)

;; Read-Only Functions

;; Get meeting details
(define-read-only (get-meeting (meeting-id uint))
  (map-get? meetings { meeting-id: meeting-id })
)

;; Get meeting buzzword breakdown
(define-read-only (get-buzzword-details (meeting-id uint))
  (map-get? meeting-buzzword-details { meeting-id: meeting-id })
)

;; Get meeting alert status
(define-read-only (get-alert (meeting-id uint))
  (map-get? meeting-alerts { meeting-id: meeting-id })
)

;; Get organizer statistics
(define-read-only (get-organizer-stats (organizer principal))
  (map-get? organizer-stats { organizer: organizer })
)

;; Get total meetings flagged
(define-read-only (get-total-flagged)
  (ok (var-get total-meetings-flagged))
)

;; Get total meetings analyzed
(define-read-only (get-total-analyzed)
  (ok (var-get total-meetings-analyzed))
)

;; Get current threshold
(define-read-only (get-threshold)
  (ok (var-get global-buzzword-threshold))
)

;; Check if contract is paused
(define-read-only (is-paused)
  (ok (var-get contract-paused))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; Check if meeting is flagged
(define-read-only (is-meeting-flagged (meeting-id uint))
  (match (map-get? meetings { meeting-id: meeting-id })
    meeting (ok (get is-flagged meeting))
    err-not-found
  )
)


