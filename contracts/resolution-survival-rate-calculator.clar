;; Resolution Survival Rate Calculator
;; Tracks which resolutions make it past Valentine's Day (historically: none)

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-checkpoint (err u103))
(define-constant err-resolution-abandoned (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-invalid-date (err u106))

;; Resolution status constants
(define-constant status-active u1)
(define-constant status-survived u2)
(define-constant status-abandoned u3)
(define-constant status-failed u4)

;; Valentine's Day (February 14th) - represented as day 45 of the year
(define-constant valentines-day-threshold u45)

;; Data Variables
(define-data-var total-resolutions uint u0)
(define-data-var survived-resolutions uint u0)
(define-data-var abandoned-resolutions uint u0)
(define-data-var failed-resolutions uint u0)
(define-data-var next-resolution-id uint u1)

;; Data Maps
(define-map resolutions
  { resolution-id: uint }
  {
    owner: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    start-date: uint,
    last-checkpoint: uint,
    status: uint,
    checkpoint-count: uint,
    commitment-score: uint
  }
)

(define-map user-resolutions
  { user: principal }
  { resolution-ids: (list 50 uint), total-count: uint }
)

(define-map checkpoints
  { resolution-id: uint, checkpoint-number: uint }
  {
    timestamp: uint,
    progress-score: uint,
    notes: (string-ascii 200)
  }
)

(define-map survival-stats
  { year: uint }
  {
    total: uint,
    survived: uint,
    abandoned: uint,
    failed: uint
  }
)

;; Private Functions

(define-private (calculate-commitment-score (checkpoint-count uint) (days-active uint))
  (+ (* checkpoint-count u10) (/ days-active u7))
)

(define-private (has-survived-valentines (start-date uint) (current-date uint))
  (let (
    (days-elapsed (- current-date start-date))
  )
    (>= days-elapsed valentines-day-threshold)
  )
)

(define-private (calculate-survival-rate (survived uint) (total uint))
  (if (is-eq total u0)
    u0
    (* (/ (* survived u10000) total) u1)
  )
)

;; Public Functions

(define-public (register-resolution (title (string-ascii 100)) (description (string-ascii 500)) (start-date uint))
  (let (
    (resolution-id (var-get next-resolution-id))
    (sender tx-sender)
  )
    (asserts! (> start-date u0) err-invalid-date)
    (map-set resolutions
      { resolution-id: resolution-id }
      {
        owner: sender,
        title: title,
        description: description,
        start-date: start-date,
        last-checkpoint: start-date,
        status: status-active,
        checkpoint-count: u0,
        commitment-score: u0
      }
    )
    (let (
      (user-data (default-to { resolution-ids: (list), total-count: u0 } 
                              (map-get? user-resolutions { user: sender })))
      (current-ids (get resolution-ids user-data))
      (current-count (get total-count user-data))
    )
      (map-set user-resolutions
        { user: sender }
        {
          resolution-ids: (unwrap-panic (as-max-len? (append current-ids resolution-id) u50)),
          total-count: (+ current-count u1)
        }
      )
    )
    (var-set next-resolution-id (+ resolution-id u1))
    (var-set total-resolutions (+ (var-get total-resolutions) u1))
    (ok resolution-id)
  )
)

(define-public (add-checkpoint (resolution-id uint) (timestamp uint) (progress-score uint) (notes (string-ascii 200)))
  (let (
    (resolution (unwrap! (map-get? resolutions { resolution-id: resolution-id }) err-not-found))
    (sender tx-sender)
  )
    (asserts! (is-eq (get owner resolution) sender) err-unauthorized)
    (asserts! (is-eq (get status resolution) status-active) err-resolution-abandoned)
    (asserts! (> timestamp (get last-checkpoint resolution)) err-invalid-checkpoint)
    
    (let (
      (new-checkpoint-count (+ (get checkpoint-count resolution) u1))
      (days-active (- timestamp (get start-date resolution)))
      (new-commitment-score (calculate-commitment-score new-checkpoint-count days-active))
    )
      (map-set checkpoints
        { resolution-id: resolution-id, checkpoint-number: new-checkpoint-count }
        {
          timestamp: timestamp,
          progress-score: progress-score,
          notes: notes
        }
      )
      (map-set resolutions
        { resolution-id: resolution-id }
        (merge resolution {
          last-checkpoint: timestamp,
          checkpoint-count: new-checkpoint-count,
          commitment-score: new-commitment-score
        })
      )
      (ok new-checkpoint-count)
    )
  )
)

(define-public (mark-resolution-status (resolution-id uint) (new-status uint) (current-date uint))
  (let (
    (resolution (unwrap! (map-get? resolutions { resolution-id: resolution-id }) err-not-found))
    (sender tx-sender)
  )
    (asserts! (is-eq (get owner resolution) sender) err-unauthorized)
    (asserts! (is-eq (get status resolution) status-active) err-resolution-abandoned)
    
    (map-set resolutions
      { resolution-id: resolution-id }
      (merge resolution { status: new-status })
    )
    
    (if (is-eq new-status status-survived)
      (var-set survived-resolutions (+ (var-get survived-resolutions) u1))
      (if (is-eq new-status status-abandoned)
        (var-set abandoned-resolutions (+ (var-get abandoned-resolutions) u1))
        (if (is-eq new-status status-failed)
          (var-set failed-resolutions (+ (var-get failed-resolutions) u1))
          true
        )
      )
    )
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-resolution (resolution-id uint))
  (map-get? resolutions { resolution-id: resolution-id })
)

(define-read-only (get-checkpoint (resolution-id uint) (checkpoint-number uint))
  (map-get? checkpoints { resolution-id: resolution-id, checkpoint-number: checkpoint-number })
)

(define-read-only (get-user-resolutions (user principal))
  (map-get? user-resolutions { user: user })
)

(define-read-only (get-global-survival-rate)
  (let (
    (total (var-get total-resolutions))
    (survived (var-get survived-resolutions))
  )
    (ok {
      total: total,
      survived: survived,
      abandoned: (var-get abandoned-resolutions),
      failed: (var-get failed-resolutions),
      survival-rate: (calculate-survival-rate survived total)
    })
  )
)

(define-read-only (check-valentines-survival (resolution-id uint) (current-date uint))
  (let (
    (resolution (unwrap! (map-get? resolutions { resolution-id: resolution-id }) err-not-found))
  )
    (ok (has-survived-valentines (get start-date resolution) current-date))
  )
)

(define-read-only (get-resolution-stats (resolution-id uint))
  (let (
    (resolution (unwrap! (map-get? resolutions { resolution-id: resolution-id }) err-not-found))
  )
    (ok {
      checkpoint-count: (get checkpoint-count resolution),
      commitment-score: (get commitment-score resolution),
      status: (get status resolution),
      days-active: (- (get last-checkpoint resolution) (get start-date resolution))
    })
  )
)

(define-read-only (get-contract-stats)
  (ok {
    total-resolutions: (var-get total-resolutions),
    survived-resolutions: (var-get survived-resolutions),
    abandoned-resolutions: (var-get abandoned-resolutions),
    failed-resolutions: (var-get failed-resolutions),
    next-resolution-id: (var-get next-resolution-id)
  })
)

;; title: resolution-survival-rate-calculator
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

