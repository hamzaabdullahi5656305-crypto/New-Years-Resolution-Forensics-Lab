;; Vision Board Reality Divergence Mapper
;; Measures the distance between Pinterest inspiration and current life circumstances

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-score (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-invalid-update (err u205))
(define-constant err-goal-archived (err u206))

;; Category constants for vision board goals
(define-constant category-fitness u1)
(define-constant category-career u2)
(define-constant category-relationships u3)
(define-constant category-finance u4)
(define-constant category-lifestyle u5)
(define-constant category-creative u6)

;; Divergence threshold (0-100 scale)
(define-constant critical-divergence-threshold u75)
(define-constant moderate-divergence-threshold u50)
(define-constant low-divergence-threshold u25)

;; Data Variables
(define-data-var total-goals uint u0)
(define-data-var total-updates uint u0)
(define-data-var next-goal-id uint u1)
(define-data-var average-divergence uint u0)

;; Data Maps
(define-map vision-goals
  { goal-id: uint }
  {
    owner: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    category: uint,
    aspiration-score: uint,
    reality-score: uint,
    divergence-value: uint,
    created-at: uint,
    last-updated: uint,
    update-count: uint,
    is-archived: bool
  }
)

(define-map user-goals
  { user: principal }
  {
    goal-ids: (list 50 uint),
    total-goals: uint,
    average-user-divergence: uint
  }
)

(define-map reality-updates
  { goal-id: uint, update-number: uint }
  {
    timestamp: uint,
    previous-reality-score: uint,
    new-reality-score: uint,
    notes: (string-ascii 300),
    mood-rating: uint
  }
)

(define-map category-stats
  { category: uint }
  {
    total-goals: uint,
    average-divergence: uint,
    total-divergence-sum: uint
  }
)

(define-map divergence-history
  { goal-id: uint }
  {
    highest-divergence: uint,
    lowest-divergence: uint,
    divergence-trend: int
  }
)

;; Private Functions

(define-private (calculate-divergence (aspiration uint) (reality uint))
  (if (>= aspiration reality)
    (/ (* (- aspiration reality) u100) aspiration)
    u0
  )
)

(define-private (calculate-trend (old-divergence uint) (new-divergence uint))
  (if (> new-divergence old-divergence)
    (to-int (- new-divergence old-divergence))
    (- (to-int (- old-divergence new-divergence)))
  )
)

(define-private (get-divergence-level (divergence uint))
  (if (>= divergence critical-divergence-threshold)
    "critical"
    (if (>= divergence moderate-divergence-threshold)
      "moderate"
      (if (>= divergence low-divergence-threshold)
        "low"
        "minimal"
      )
    )
  )
)

(define-private (update-category-stats (category uint) (divergence uint))
  (let (
    (current-stats (default-to 
      { total-goals: u0, average-divergence: u0, total-divergence-sum: u0 }
      (map-get? category-stats { category: category })
    ))
    (new-total (+ (get total-goals current-stats) u1))
    (new-sum (+ (get total-divergence-sum current-stats) divergence))
  )
    (map-set category-stats
      { category: category }
      {
        total-goals: new-total,
        average-divergence: (/ new-sum new-total),
        total-divergence-sum: new-sum
      }
    )
  )
)

;; Public Functions

(define-public (create-vision-goal 
  (title (string-ascii 100)) 
  (description (string-ascii 500)) 
  (category uint) 
  (aspiration-score uint)
  (created-at uint)
)
  (let (
    (goal-id (var-get next-goal-id))
    (sender tx-sender)
  )
    (asserts! (<= aspiration-score u100) err-invalid-score)
    (asserts! (> aspiration-score u0) err-invalid-score)
    (asserts! (<= category u6) err-invalid-score)
    (asserts! (>= category u1) err-invalid-score)
    
    (let (
      (initial-reality u0)
      (initial-divergence (calculate-divergence aspiration-score initial-reality))
    )
      (map-set vision-goals
        { goal-id: goal-id }
        {
          owner: sender,
          title: title,
          description: description,
          category: category,
          aspiration-score: aspiration-score,
          reality-score: initial-reality,
          divergence-value: initial-divergence,
          created-at: created-at,
          last-updated: created-at,
          update-count: u0,
          is-archived: false
        }
      )
      
      (map-set divergence-history
        { goal-id: goal-id }
        {
          highest-divergence: initial-divergence,
          lowest-divergence: initial-divergence,
          divergence-trend: 0
        }
      )
      
      (let (
        (user-data (default-to 
          { goal-ids: (list), total-goals: u0, average-user-divergence: u0 }
          (map-get? user-goals { user: sender })
        ))
        (current-ids (get goal-ids user-data))
        (current-total (get total-goals user-data))
      )
        (map-set user-goals
          { user: sender }
          {
            goal-ids: (unwrap-panic (as-max-len? (append current-ids goal-id) u50)),
            total-goals: (+ current-total u1),
            average-user-divergence: (get average-user-divergence user-data)
          }
        )
      )
      
      (update-category-stats category initial-divergence)
      (var-set next-goal-id (+ goal-id u1))
      (var-set total-goals (+ (var-get total-goals) u1))
      (ok goal-id)
    )
  )
)

(define-public (update-reality-score 
  (goal-id uint) 
  (new-reality-score uint) 
  (timestamp uint) 
  (notes (string-ascii 300))
  (mood-rating uint)
)
  (let (
    (goal (unwrap! (map-get? vision-goals { goal-id: goal-id }) err-not-found))
    (sender tx-sender)
  )
    (asserts! (is-eq (get owner goal) sender) err-unauthorized)
    (asserts! (not (get is-archived goal)) err-goal-archived)
    (asserts! (<= new-reality-score u100) err-invalid-score)
    (asserts! (<= mood-rating u10) err-invalid-score)
    (asserts! (>= mood-rating u1) err-invalid-score)
    
    (let (
      (new-update-count (+ (get update-count goal) u1))
      (old-divergence (get divergence-value goal))
      (new-divergence (calculate-divergence (get aspiration-score goal) new-reality-score))
      (trend (calculate-trend old-divergence new-divergence))
      (history (unwrap-panic (map-get? divergence-history { goal-id: goal-id })))
    )
      (map-set reality-updates
        { goal-id: goal-id, update-number: new-update-count }
        {
          timestamp: timestamp,
          previous-reality-score: (get reality-score goal),
          new-reality-score: new-reality-score,
          notes: notes,
          mood-rating: mood-rating
        }
      )
      
      (map-set vision-goals
        { goal-id: goal-id }
        (merge goal {
          reality-score: new-reality-score,
          divergence-value: new-divergence,
          last-updated: timestamp,
          update-count: new-update-count
        })
      )
      
      (map-set divergence-history
        { goal-id: goal-id }
        {
          highest-divergence: (if (> new-divergence (get highest-divergence history)) 
            new-divergence 
            (get highest-divergence history)
          ),
          lowest-divergence: (if (< new-divergence (get lowest-divergence history)) 
            new-divergence 
            (get lowest-divergence history)
          ),
          divergence-trend: trend
        }
      )
      
      (var-set total-updates (+ (var-get total-updates) u1))
      (ok new-divergence)
    )
  )
)

(define-public (archive-goal (goal-id uint))
  (let (
    (goal (unwrap! (map-get? vision-goals { goal-id: goal-id }) err-not-found))
    (sender tx-sender)
  )
    (asserts! (is-eq (get owner goal) sender) err-unauthorized)
    (map-set vision-goals
      { goal-id: goal-id }
      (merge goal { is-archived: true })
    )
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-vision-goal (goal-id uint))
  (map-get? vision-goals { goal-id: goal-id })
)

(define-read-only (get-reality-update (goal-id uint) (update-number uint))
  (map-get? reality-updates { goal-id: goal-id, update-number: update-number })
)

(define-read-only (get-user-goals (user principal))
  (map-get? user-goals { user: user })
)

(define-read-only (get-divergence-history (goal-id uint))
  (map-get? divergence-history { goal-id: goal-id })
)

(define-read-only (get-category-stats (category uint))
  (map-get? category-stats { category: category })
)

(define-read-only (calculate-goal-divergence (aspiration-score uint) (reality-score uint))
  (ok (calculate-divergence aspiration-score reality-score))
)

(define-read-only (get-goal-analysis (goal-id uint))
  (let (
    (goal (unwrap! (map-get? vision-goals { goal-id: goal-id }) err-not-found))
    (history (unwrap! (map-get? divergence-history { goal-id: goal-id }) err-not-found))
  )
    (ok {
      current-divergence: (get divergence-value goal),
      highest-divergence: (get highest-divergence history),
      lowest-divergence: (get lowest-divergence history),
      trend: (get divergence-trend history),
      total-updates: (get update-count goal),
      days-tracked: (- (get last-updated goal) (get created-at goal))
    })
  )
)

(define-read-only (get-contract-overview)
  (ok {
    total-goals: (var-get total-goals),
    total-updates: (var-get total-updates),
    average-divergence: (var-get average-divergence),
    next-goal-id: (var-get next-goal-id)
  })
)

(define-read-only (is-critically-divergent (goal-id uint))
  (let (
    (goal (unwrap! (map-get? vision-goals { goal-id: goal-id }) err-not-found))
  )
    (ok (>= (get divergence-value goal) critical-divergence-threshold))
  )
)

;; title: vision-board-reality-divergence-mapper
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

