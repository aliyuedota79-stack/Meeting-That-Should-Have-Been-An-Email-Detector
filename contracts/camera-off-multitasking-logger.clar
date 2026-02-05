;; title: camera-off-multitasking-logger
;; version: 1.0.0
;; summary: Tracks actual coding done during video-optional meetings
;; description: This smart contract logs productivity metrics during meetings
;;              where cameras are off, tracking actual work output and
;;              generating meeting effectiveness reports

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-activity (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-meeting-not-started (err u205))
(define-constant err-meeting-ended (err u206))

(define-constant max-activity-score u1000)
(define-constant high-productivity-threshold u700)
(define-constant medium-productivity-threshold u400)
(define-constant min-meeting-duration u15) ;; 15 blocks minimum

;; Data Variables
(define-data-var total-meetings-logged uint u0)
(define-data-var total-activities-recorded uint u0)
(define-data-var global-avg-productivity uint u0)
(define-data-var contract-active bool true)

;; Data Maps

;; Store meeting sessions
(define-map meeting-sessions
  { meeting-id: uint }
  {
    participant: principal,
    start-block: uint,
    end-block: uint,
    is-camera-off: bool,
    meeting-duration: uint,
    is-active: bool
  }
)

;; Track activities during meetings
(define-map meeting-activities
  { meeting-id: uint, activity-id: uint }
  {
    activity-type: (string-ascii 50),
    lines-of-code: uint,
    commits-made: uint,
    files-modified: uint,
    timestamp: uint,
    productivity-score: uint
  }
)

;; Count activities per meeting
(define-map meeting-activity-count
  { meeting-id: uint }
  { count: uint }
)

;; Store productivity metrics
(define-map productivity-metrics
  { meeting-id: uint }
  {
    total-lines-coded: uint,
    total-commits: uint,
    total-files-modified: uint,
    overall-productivity-score: uint,
    effectiveness-rating: (string-ascii 25)
  }
)

;; User statistics
(define-map user-stats
  { user: principal }
  {
    total-meetings-attended: uint,
    total-camera-off-meetings: uint,
    total-productive-activities: uint,
    average-productivity: uint,
    highest-productivity-score: uint
  }
)

;; Meeting comparison data
(define-map meeting-comparison
  { meeting-id: uint }
  {
    expected-duration: uint,
    actual-productive-time: uint,
    time-waste-percentage: uint,
    multitasking-detected: bool
  }
)

;; Public Functions

;; Start a meeting session
(define-public (start-meeting-session (meeting-id uint) (camera-off bool))
  (begin
    (asserts! (var-get contract-active) (err u207))
    (asserts! (is-none (map-get? meeting-sessions { meeting-id: meeting-id })) err-already-exists)
    
    (map-set meeting-sessions
      { meeting-id: meeting-id }
      {
        participant: tx-sender,
        start-block: stacks-block-height,
        end-block: u0,
        is-camera-off: camera-off,
        meeting-duration: u0,
        is-active: true
      }
    )
    
    (map-set meeting-activity-count
      { meeting-id: meeting-id }
      { count: u0 }
    )
    
    (var-set total-meetings-logged (+ (var-get total-meetings-logged) u1))
    (ok true)
  )
)

;; Log activity during meeting
(define-public (log-activity
    (meeting-id uint)
    (activity-type (string-ascii 50))
    (lines-of-code uint)
    (commits-made uint)
    (files-modified uint))
  (let
    (
      (meeting (unwrap! (map-get? meeting-sessions { meeting-id: meeting-id }) err-not-found))
      (activity-count (unwrap! (map-get? meeting-activity-count { meeting-id: meeting-id }) err-not-found))
      (current-count (get count activity-count))
      (new-activity-id (+ current-count u1))
      (productivity-score (calculate-productivity-score lines-of-code commits-made files-modified))
    )
    (asserts! (is-eq (get participant meeting) tx-sender) err-unauthorized)
    (asserts! (get is-active meeting) err-meeting-ended)
    (asserts! (<= productivity-score max-activity-score) err-invalid-activity)
    
    ;; Store activity
    (map-set meeting-activities
      { meeting-id: meeting-id, activity-id: new-activity-id }
      {
        activity-type: activity-type,
        lines-of-code: lines-of-code,
        commits-made: commits-made,
        files-modified: files-modified,
        timestamp: stacks-block-height,
        productivity-score: productivity-score
      }
    )
    
    ;; Update activity count
    (map-set meeting-activity-count
      { meeting-id: meeting-id }
      { count: new-activity-id }
    )
    
    (var-set total-activities-recorded (+ (var-get total-activities-recorded) u1))
    (ok true)
  )
)

;; End meeting session
(define-public (end-meeting-session (meeting-id uint))
  (let
    (
      (meeting (unwrap! (map-get? meeting-sessions { meeting-id: meeting-id }) err-not-found))
      (duration (- stacks-block-height (get start-block meeting)))
    )
    (asserts! (is-eq (get participant meeting) tx-sender) err-unauthorized)
    (asserts! (get is-active meeting) err-meeting-ended)
    (asserts! (>= duration min-meeting-duration) (err u208))
    
    ;; Update meeting session
    (map-set meeting-sessions
      { meeting-id: meeting-id }
      (merge meeting {
        end-block: stacks-block-height,
        meeting-duration: duration,
        is-active: false
      })
    )
    
    (ok true)
  )
)

;; Calculate and store meeting productivity metrics
(define-public (calculate-meeting-metrics (meeting-id uint))
  (let
    (
      (meeting (unwrap! (map-get? meeting-sessions { meeting-id: meeting-id }) err-not-found))
      (activity-count-data (unwrap! (map-get? meeting-activity-count { meeting-id: meeting-id }) err-not-found))
      (total-activities (get count activity-count-data))
    )
    (asserts! (is-eq (get participant meeting) tx-sender) err-unauthorized)
    (asserts! (not (get is-active meeting)) (err u209))
    
    (if (> total-activities u0)
      (let
        (
          (activity-1 (unwrap! (map-get? meeting-activities { meeting-id: meeting-id, activity-id: u1 }) err-not-found))
          (lines-1 (get lines-of-code activity-1))
          (commits-1 (get commits-made activity-1))
          (files-1 (get files-modified activity-1))
          (score-1 (get productivity-score activity-1))
          (avg-score (/ score-1 total-activities))
          (rating (get-effectiveness-rating avg-score))
        )
        (map-set productivity-metrics
          { meeting-id: meeting-id }
          {
            total-lines-coded: lines-1,
            total-commits: commits-1,
            total-files-modified: files-1,
            overall-productivity-score: avg-score,
            effectiveness-rating: rating
          }
        )
        (update-user-stats-public tx-sender meeting-id (get is-camera-off meeting) avg-score total-activities)
      )
      (begin
        (map-set productivity-metrics
          { meeting-id: meeting-id }
          {
            total-lines-coded: u0,
            total-commits: u0,
            total-files-modified: u0,
            overall-productivity-score: u0,
            effectiveness-rating: "NO_ACTIVITY"
          }
        )
        (update-user-stats-public tx-sender meeting-id (get is-camera-off meeting) u0 u0)
      )
    )
  )
)

;; Update user statistics - public version
(define-public (update-user-stats-public 
    (user principal) 
    (meeting-id uint) 
    (camera-off bool) 
    (productivity-score uint)
    (activity-count uint))
  (let
    (
      (current-stats (default-to
        {
          total-meetings-attended: u0,
          total-camera-off-meetings: u0,
          total-productive-activities: u0,
          average-productivity: u0,
          highest-productivity-score: u0
        }
        (map-get? user-stats { user: user })))
      (new-meetings (+ (get total-meetings-attended current-stats) u1))
      (new-camera-off (if camera-off (+ (get total-camera-off-meetings current-stats) u1) (get total-camera-off-meetings current-stats)))
      (new-activities (+ (get total-productive-activities current-stats) activity-count))
      (new-avg (if (> new-meetings u0) (/ (+ (* (get average-productivity current-stats) (get total-meetings-attended current-stats)) productivity-score) new-meetings) u0))
      (new-highest (if (> productivity-score (get highest-productivity-score current-stats)) productivity-score (get highest-productivity-score current-stats)))
    )
    (map-set user-stats
      { user: user }
      {
        total-meetings-attended: new-meetings,
        total-camera-off-meetings: new-camera-off,
        total-productive-activities: new-activities,
        average-productivity: new-avg,
        highest-productivity-score: new-highest
      }
    )
    (ok true)
  )
)

;; Calculate productivity score for an activity
(define-private (calculate-productivity-score (lines uint) (commits uint) (files uint))
  (let
    (
      (lines-score (* lines u2))
      (commits-score (* commits u50))
      (files-score (* files u10))
      (total-score (+ (+ lines-score commits-score) files-score))
    )
    (if (<= total-score max-activity-score)
      total-score
      max-activity-score
    )
  )
)

;; Get effectiveness rating based on score
(define-private (get-effectiveness-rating (score uint))
  (if (>= score high-productivity-threshold)
    "HIGHLY_PRODUCTIVE"
    (if (>= score medium-productivity-threshold)
      "MODERATELY_PRODUCTIVE"
      "LOW_PRODUCTIVITY"
    )
  )
)

;; Toggle contract active status (owner only)
(define-public (set-contract-active (active bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-active active)
    (ok true)
  )
)

;; Read-Only Functions

;; Get meeting session info
(define-read-only (get-meeting-session (meeting-id uint))
  (map-get? meeting-sessions { meeting-id: meeting-id })
)

;; Get activity details
(define-read-only (get-activity (meeting-id uint) (activity-id uint))
  (map-get? meeting-activities { meeting-id: meeting-id, activity-id: activity-id })
)

;; Get productivity metrics
(define-read-only (get-productivity-metrics (meeting-id uint))
  (map-get? productivity-metrics { meeting-id: meeting-id })
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (map-get? user-stats { user: user })
)

;; Get activity count for meeting
(define-read-only (get-activity-count (meeting-id uint))
  (map-get? meeting-activity-count { meeting-id: meeting-id })
)

;; Get productivity score for meeting
(define-read-only (get-productivity-score (meeting-id uint))
  (match (map-get? productivity-metrics { meeting-id: meeting-id })
    metrics (ok (get overall-productivity-score metrics))
    err-not-found
  )
)

;; Get total meetings logged
(define-read-only (get-total-meetings)
  (ok (var-get total-meetings-logged))
)

;; Get total activities recorded
(define-read-only (get-total-activities)
  (ok (var-get total-activities-recorded))
)

;; Check if meeting is active
(define-read-only (is-meeting-active (meeting-id uint))
  (match (map-get? meeting-sessions { meeting-id: meeting-id })
    session (ok (get is-active session))
    err-not-found
  )
)

;; Get contract owner
(define-read-only (get-owner)
  (ok contract-owner)
)

;; Check if contract is active
(define-read-only (is-contract-active)
  (ok (var-get contract-active))
)
