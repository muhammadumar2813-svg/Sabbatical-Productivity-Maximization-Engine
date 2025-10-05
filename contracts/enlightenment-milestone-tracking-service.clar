;; Enlightenment Milestone Tracking Service
;; Creates gantt charts for spiritual awakening and KPIs for personal transformation

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_GOAL (err u101))
(define-constant ERR_GOAL_NOT_FOUND (err u102))
(define-constant ERR_MILESTONE_NOT_FOUND (err u103))
(define-constant ERR_ALREADY_CLAIMED (err u104))
(define-constant ERR_INSUFFICIENT_PROGRESS (err u105))
(define-constant ERR_INVALID_INPUT (err u106))

;; Data Variables
(define-data-var next-goal-id uint u1)
(define-data-var next-milestone-id uint u1)
(define-data-var total-rewards-distributed uint u0)

;; Data Maps
(define-map transformation-goals
  { goal-id: uint }
  {
    owner: principal,
    title: (string-ascii 50),
    description: (string-ascii 200),
    target-value: uint,
    current-progress: uint,
    created-at: uint,
    completed-at: (optional uint),
    reward-amount: uint,
    is-active: bool
  }
)

(define-map spiritual-milestones
  { milestone-id: uint }
  {
    goal-id: uint,
    owner: principal,
    title: (string-ascii 50),
    description: (string-ascii 150),
    achievement-date: uint,
    enlightenment-points: uint,
    verified: bool
  }
)

(define-map user-stats
  { user: principal }
  {
    total-goals: uint,
    completed-goals: uint,
    total-enlightenment-points: uint,
    current-streak: uint,
    longest-streak: uint,
    last-activity: uint,
    level: uint
  }
)

(define-map achievement-rewards
  { user: principal, goal-id: uint }
  {
    claimed: bool,
    claim-date: (optional uint)
  }
)

(define-map reflection-journal
  { user: principal, entry-id: uint }
  {
    content: (string-ascii 500),
    mood-score: uint,
    insights: (string-ascii 200),
    created-at: uint,
    tags: (list 5 (string-ascii 20))
  }
)

;; Helper Functions
(define-private (calculate-enlightenment-level (points uint))
  (if (<= points u100) u1
    (if (<= points u500) u2
      (if (<= points u1000) u3
        (if (<= points u2500) u4
          (if (<= points u5000) u5
            (if (<= points u10000) u6
              u7
            )
          )
        )
      )
    )
  )
)

(define-private (calculate-reward-amount (target-value uint))
  (+ u10 (/ target-value u10))
)

(define-private (update-user-streak (user principal))
  (let (
    (current-stats (default-to 
      { 
        total-goals: u0, 
        completed-goals: u0, 
        total-enlightenment-points: u0,
        current-streak: u0,
        longest-streak: u0,
        last-activity: u0,
        level: u1
      }
      (map-get? user-stats { user: user })
    ))
    (current-block stacks-block-height)
    (last-activity (get last-activity current-stats))
    (streak-broken (> (- current-block last-activity) u144)) ;; More than 24 hours (144 blocks)
  )
    (let (
      (new-streak (if streak-broken u1 (+ (get current-streak current-stats) u1)))
      (new-longest (if (> new-streak (get longest-streak current-stats)) 
                     new-streak 
                     (get longest-streak current-stats)))
    )
      (map-set user-stats 
        { user: user }
        (merge current-stats {
          current-streak: new-streak,
          longest-streak: new-longest,
          last-activity: current-block
        })
      )
      new-streak
    )
  )
)

;; Public Functions

;; Set Transformation Goal
(define-public (set-transformation-goal (title (string-ascii 50)) (description (string-ascii 200)) (target-value uint))
  (let (
    (goal-id (var-get next-goal-id))
    (reward (calculate-reward-amount target-value))
  )
    (asserts! (> (len title) u0) ERR_INVALID_INPUT)
    (asserts! (> target-value u0) ERR_INVALID_GOAL)
    
    (map-set transformation-goals
      { goal-id: goal-id }
      {
        owner: tx-sender,
        title: title,
        description: description,
        target-value: target-value,
        current-progress: u0,
        created-at: stacks-block-height,
        completed-at: none,
        reward-amount: reward,
        is-active: true
      }
    )
    
    ;; Update user stats
    (let (
      (current-stats (default-to 
        { 
          total-goals: u0, 
          completed-goals: u0, 
          total-enlightenment-points: u0,
          current-streak: u0,
          longest-streak: u0,
          last-activity: u0,
          level: u1
        }
        (map-get? user-stats { user: tx-sender })
      ))
    )
      (map-set user-stats
        { user: tx-sender }
        (merge current-stats {
          total-goals: (+ (get total-goals current-stats) u1),
          last-activity: stacks-block-height
        })
      )
    )
    
    (var-set next-goal-id (+ goal-id u1))
    (ok goal-id)
  )
)

;; Record Milestone Achievement
(define-public (record-milestone (goal-id uint) (title (string-ascii 50)) (description (string-ascii 150)) (enlightenment-points uint))
  (let (
    (goal (unwrap! (map-get? transformation-goals { goal-id: goal-id }) ERR_GOAL_NOT_FOUND))
    (milestone-id (var-get next-milestone-id))
  )
    (asserts! (is-eq (get owner goal) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (get is-active goal) ERR_INVALID_GOAL)
    (asserts! (> (len title) u0) ERR_INVALID_INPUT)
    
    (map-set spiritual-milestones
      { milestone-id: milestone-id }
      {
        goal-id: goal-id,
        owner: tx-sender,
        title: title,
        description: description,
        achievement-date: stacks-block-height,
        enlightenment-points: enlightenment-points,
        verified: true
      }
    )
    
    ;; Update user stats
    (let (
      (current-stats (default-to 
        { 
          total-goals: u0, 
          completed-goals: u0, 
          total-enlightenment-points: u0,
          current-streak: u0,
          longest-streak: u0,
          last-activity: u0,
          level: u1
        }
        (map-get? user-stats { user: tx-sender })
      ))
      (new-points (+ (get total-enlightenment-points current-stats) enlightenment-points))
      (new-level (calculate-enlightenment-level new-points))
    )
      (map-set user-stats
        { user: tx-sender }
        (merge current-stats {
          total-enlightenment-points: new-points,
          level: new-level,
          last-activity: stacks-block-height
        })
      )
      (update-user-streak tx-sender)
    )
    
    (var-set next-milestone-id (+ milestone-id u1))
    (ok milestone-id)
  )
)

;; Update Progress
(define-public (update-progress (goal-id uint) (progress-increment uint))
  (let (
    (goal (unwrap! (map-get? transformation-goals { goal-id: goal-id }) ERR_GOAL_NOT_FOUND))
    (new-progress (+ (get current-progress goal) progress-increment))
    (is-completed (>= new-progress (get target-value goal)))
  )
    (asserts! (is-eq (get owner goal) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (get is-active goal) ERR_INVALID_GOAL)
    (asserts! (> progress-increment u0) ERR_INVALID_INPUT)
    
    (map-set transformation-goals
      { goal-id: goal-id }
      (merge goal {
        current-progress: new-progress,
        completed-at: (if is-completed (some stacks-block-height) none),
        is-active: (not is-completed)
      })
    )
    
    ;; Update completed goals count if goal is completed
    (if is-completed
      (let (
        (current-stats (default-to 
          { 
            total-goals: u0, 
            completed-goals: u0, 
            total-enlightenment-points: u0,
            current-streak: u0,
            longest-streak: u0,
            last-activity: u0,
            level: u1
          }
          (map-get? user-stats { user: tx-sender })
        ))
      )
        (map-set user-stats
          { user: tx-sender }
          (merge current-stats {
            completed-goals: (+ (get completed-goals current-stats) u1),
            last-activity: stacks-block-height
          })
        )
        (update-user-streak tx-sender)
        (ok { completed: true, new-progress: new-progress })
      )
      (ok { completed: false, new-progress: new-progress })
    )
  )
)

;; Calculate Enlightenment Score
(define-read-only (calculate-enlightenment-score (user principal))
  (let (
    (stats (default-to 
      { 
        total-goals: u0, 
        completed-goals: u0, 
        total-enlightenment-points: u0,
        current-streak: u0,
        longest-streak: u0,
        last-activity: u0,
        level: u1
      }
      (map-get? user-stats { user: user })
    ))
  )
    {
      base-score: (get total-enlightenment-points stats),
      completion-bonus: (* (get completed-goals stats) u50),
      streak-multiplier: (get current-streak stats),
      level: (get level stats),
      total-score: (+ 
        (get total-enlightenment-points stats)
        (* (get completed-goals stats) u50)
        (* (get current-streak stats) u10)
      )
    }
  )
)

;; Claim Achievement Reward
(define-public (claim-achievement-reward (goal-id uint))
  (let (
    (goal (unwrap! (map-get? transformation-goals { goal-id: goal-id }) ERR_GOAL_NOT_FOUND))
    (reward-record (map-get? achievement-rewards { user: tx-sender, goal-id: goal-id }))
  )
    (asserts! (is-eq (get owner goal) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-some (get completed-at goal)) ERR_INSUFFICIENT_PROGRESS)
    
    (match reward-record
      record (asserts! (not (get claimed record)) ERR_ALREADY_CLAIMED)
      (map-set achievement-rewards
        { user: tx-sender, goal-id: goal-id }
        { claimed: false, claim-date: none }
      )
    )
    
    (map-set achievement-rewards
      { user: tx-sender, goal-id: goal-id }
      { claimed: true, claim-date: (some stacks-block-height) }
    )
    
    (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) (get reward-amount goal)))
    (ok (get reward-amount goal))
  )
)

;; Add Reflection Journal Entry
(define-public (add-reflection-entry (content (string-ascii 500)) (mood-score uint) (insights (string-ascii 200)) (tags (list 5 (string-ascii 20))))
  (let (
    (entry-id (default-to u0 (get total-goals (map-get? user-stats { user: tx-sender }))))
  )
    (asserts! (> (len content) u0) ERR_INVALID_INPUT)
    (asserts! (<= mood-score u10) ERR_INVALID_INPUT)
    
    (map-set reflection-journal
      { user: tx-sender, entry-id: entry-id }
      {
        content: content,
        mood-score: mood-score,
        insights: insights,
        created-at: stacks-block-height,
        tags: tags
      }
    )
    (ok entry-id)
  )
)

;; Read-only functions
(define-read-only (get-transformation-goal (goal-id uint))
  (map-get? transformation-goals { goal-id: goal-id })
)

(define-read-only (get-spiritual-milestone (milestone-id uint))
  (map-get? spiritual-milestones { milestone-id: milestone-id })
)

(define-read-only (get-user-stats (user principal))
  (map-get? user-stats { user: user })
)

(define-read-only (get-reflection-entry (user principal) (entry-id uint))
  (map-get? reflection-journal { user: user, entry-id: entry-id })
)

(define-read-only (get-contract-stats)
  {
    total-goals: (- (var-get next-goal-id) u1),
    total-milestones: (- (var-get next-milestone-id) u1),
    total-rewards-distributed: (var-get total-rewards-distributed)
  }
)
