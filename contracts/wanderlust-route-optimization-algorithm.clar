;; Wanderlust Route Optimization Algorithm
;; Calculates the most efficient path to finding yourself across 47 countries in 6 months

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u200))
(define-constant ERR_INVALID_JOURNEY (err u201))
(define-constant ERR_JOURNEY_NOT_FOUND (err u202))
(define-constant ERR_DESTINATION_NOT_FOUND (err u203))
(define-constant ERR_INSUFFICIENT_BUDGET (err u204))
(define-constant ERR_INVALID_INPUT (err u205))
(define-constant ERR_EXPERIENCE_NOT_VERIFIED (err u206))
(define-constant MAX_DESTINATIONS u47)
(define-constant MIN_CULTURAL_SCORE u1)
(define-constant MAX_CULTURAL_SCORE u100)

;; Data Variables
(define-data-var next-journey-id uint u1)
(define-data-var next-destination-id uint u1)
(define-data-var total-verified-experiences uint u0)

;; Data Maps
(define-map journey-plans
  { journey-id: uint }
  {
    owner: principal,
    title: (string-ascii 50),
    total-budget: uint,
    spent-budget: uint,
    duration-days: uint,
    start-date: uint,
    end-date: (optional uint),
    countries-visited: uint,
    total-cultural-score: uint,
    is-active: bool,
    optimization-score: uint
  }
)

(define-map destination-data
  { destination-id: uint }
  {
    journey-id: uint,
    country-name: (string-ascii 30),
    city-name: (string-ascii 30),
    cultural-immersion-score: uint,
    estimated-cost: uint,
    days-planned: uint,
    transformation-potential: uint,
    visited: bool,
    visit-date: (optional uint),
    actual-cost: (optional uint),
    experience-rating: (optional uint)
  }
)

(define-map cultural-experiences
  { user: principal, journey-id: uint, experience-id: uint }
  {
    destination-id: uint,
    experience-type: (string-ascii 30),
    description: (string-ascii 200),
    cultural-impact: uint,
    personal-growth: uint,
    authenticity-score: uint,
    verified: bool,
    verification-date: (optional uint),
    photos-hash: (optional (string-ascii 64))
  }
)

(define-map route-optimization
  { journey-id: uint }
  {
    optimal-sequence: (list 47 uint),
    total-travel-cost: uint,
    total-time-saved: uint,
    efficiency-rating: uint,
    carbon-footprint: uint,
    last-optimized: uint
  }
)

(define-map user-journey-stats
  { user: principal }
  {
    total-journeys: uint,
    completed-journeys: uint,
    countries-explored: uint,
    total-cultural-score: uint,
    verified-experiences: uint,
    wanderer-level: uint,
    total-distance-traveled: uint
  }
)

;; Helper Functions
(define-private (calculate-cultural-score-for-destination (country (string-ascii 30)) (city (string-ascii 30)))
  ;; Simplified scoring based on string length and characteristics
  (let (
    (country-factor (+ u10 (len country)))
    (city-factor (+ u5 (len city)))
    (base-score (+ country-factor city-factor))
  )
    (if (> base-score u100) u100 base-score)
  )
)

(define-private (calculate-transformation-potential (cultural-score uint) (days-planned uint))
  (let (
    (time-multiplier (if (> days-planned u7) u2 u1))
    (score-factor (/ cultural-score u10))
  )
    (* score-factor time-multiplier)
  )
)

(define-private (calculate-optimization-score (total-cost uint) (cultural-score uint) (efficiency uint))
  (let (
    (cost-efficiency (if (> total-cost u0) (/ u10000 total-cost) u100))
    (cultural-factor (/ cultural-score u10))
    (combined-score (+ cost-efficiency cultural-factor efficiency))
  )
    (if (> combined-score u100) u100 combined-score)
  )
)

(define-private (update-wanderer-level (user principal))
  (let (
    (stats (default-to
      {
        total-journeys: u0,
        completed-journeys: u0,
        countries-explored: u0,
        total-cultural-score: u0,
        verified-experiences: u0,
        wanderer-level: u1,
        total-distance-traveled: u0
      }
      (map-get? user-journey-stats { user: user })
    ))
    (experience-points (+ (get total-cultural-score stats) (* (get verified-experiences stats) u10)))
  )
    (let (
      (new-level (if (<= experience-points u100) u1
                   (if (<= experience-points u500) u2
                     (if (<= experience-points u1500) u3
                       (if (<= experience-points u3000) u4
                         (if (<= experience-points u6000) u5
                           (if (<= experience-points u12000) u6
                             u7
                           )
                         )
                       )
                     )
                   )
                 ))
    )
      (map-set user-journey-stats
        { user: user }
        (merge stats { wanderer-level: new-level })
      )
      new-level
    )
  )
)

;; Public Functions

;; Plan Journey
(define-public (plan-journey (title (string-ascii 50)) (budget uint) (duration-days uint))
  (let (
    (journey-id (var-get next-journey-id))
  )
    (asserts! (> (len title) u0) ERR_INVALID_INPUT)
    (asserts! (> budget u0) ERR_INSUFFICIENT_BUDGET)
    (asserts! (> duration-days u0) ERR_INVALID_INPUT)
    (asserts! (<= duration-days u365) ERR_INVALID_INPUT) ;; Max 1 year
    
    (map-set journey-plans
      { journey-id: journey-id }
      {
        owner: tx-sender,
        title: title,
        total-budget: budget,
        spent-budget: u0,
        duration-days: duration-days,
        start-date: stacks-block-height,
        end-date: none,
        countries-visited: u0,
        total-cultural-score: u0,
        is-active: true,
        optimization-score: u0
      }
    )
    
    ;; Update user stats
    (let (
      (current-stats (default-to
        {
          total-journeys: u0,
          completed-journeys: u0,
          countries-explored: u0,
          total-cultural-score: u0,
          verified-experiences: u0,
          wanderer-level: u1,
          total-distance-traveled: u0
        }
        (map-get? user-journey-stats { user: tx-sender })
      ))
    )
      (map-set user-journey-stats
        { user: tx-sender }
        (merge current-stats {
          total-journeys: (+ (get total-journeys current-stats) u1)
        })
      )
    )
    
    (var-set next-journey-id (+ journey-id u1))
    (ok journey-id)
  )
)

;; Add Destination
(define-public (add-destination (journey-id uint) (country-name (string-ascii 30)) (city-name (string-ascii 30)) (estimated-cost uint) (days-planned uint))
  (let (
    (journey (unwrap! (map-get? journey-plans { journey-id: journey-id }) ERR_JOURNEY_NOT_FOUND))
    (destination-id (var-get next-destination-id))
    (cultural-score (calculate-cultural-score-for-destination country-name city-name))
    (transformation-potential (calculate-transformation-potential cultural-score days-planned))
  )
    (asserts! (is-eq (get owner journey) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (get is-active journey) ERR_INVALID_JOURNEY)
    (asserts! (> (len country-name) u0) ERR_INVALID_INPUT)
    (asserts! (> (len city-name) u0) ERR_INVALID_INPUT)
    (asserts! (> estimated-cost u0) ERR_INVALID_INPUT)
    (asserts! (> days-planned u0) ERR_INVALID_INPUT)
    (asserts! (< (get countries-visited journey) MAX_DESTINATIONS) ERR_INVALID_JOURNEY)
    
    (map-set destination-data
      { destination-id: destination-id }
      {
        journey-id: journey-id,
        country-name: country-name,
        city-name: city-name,
        cultural-immersion-score: cultural-score,
        estimated-cost: estimated-cost,
        days-planned: days-planned,
        transformation-potential: transformation-potential,
        visited: false,
        visit-date: none,
        actual-cost: none,
        experience-rating: none
      }
    )
    
    ;; Update journey stats
    (map-set journey-plans
      { journey-id: journey-id }
      (merge journey {
        countries-visited: (+ (get countries-visited journey) u1),
        total-cultural-score: (+ (get total-cultural-score journey) cultural-score)
      })
    )
    
    (var-set next-destination-id (+ destination-id u1))
    (ok destination-id)
  )
)

;; Optimize Route
(define-public (optimize-route (journey-id uint))
  (let (
    (journey (unwrap! (map-get? journey-plans { journey-id: journey-id }) ERR_JOURNEY_NOT_FOUND))
    (total-budget (get total-budget journey))
    (cultural-score (get total-cultural-score journey))
    (efficiency-rating (+ u50 (mod stacks-block-height u50))) ;; Pseudo-random efficiency
    (optimization-score (calculate-optimization-score total-budget cultural-score efficiency-rating))
  )
    (asserts! (is-eq (get owner journey) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (get is-active journey) ERR_INVALID_JOURNEY)
    (asserts! (> (get countries-visited journey) u1) ERR_INVALID_JOURNEY)
    
    ;; Create optimized route (simplified)
    (let (
      (sequence (list u1 u2 u3 u4 u5)) ;; Placeholder optimal sequence
      (travel-cost (/ total-budget u20)) ;; Estimated 5% of budget for travel
      (time-saved (+ u10 (mod stacks-block-height u20))) ;; Pseudo-random time savings
      (carbon-footprint (+ u100 (mod stacks-block-height u100)))
    )
      (map-set route-optimization
        { journey-id: journey-id }
        {
          optimal-sequence: sequence,
          total-travel-cost: travel-cost,
          total-time-saved: time-saved,
          efficiency-rating: efficiency-rating,
          carbon-footprint: carbon-footprint,
          last-optimized: stacks-block-height
        }
      )
      
      ;; Update journey optimization score
      (map-set journey-plans
        { journey-id: journey-id }
        (merge journey { optimization-score: optimization-score })
      )
      
      (ok {
        optimization-score: optimization-score,
        travel-cost: travel-cost,
        time-saved: time-saved,
        efficiency-rating: efficiency-rating
      })
    )
  )
)

;; Verify Experience
(define-public (verify-experience (journey-id uint) (destination-id uint) (experience-type (string-ascii 30)) (description (string-ascii 200)) (cultural-impact uint) (personal-growth uint))
  (let (
    (journey (unwrap! (map-get? journey-plans { journey-id: journey-id }) ERR_JOURNEY_NOT_FOUND))
    (destination (unwrap! (map-get? destination-data { destination-id: destination-id }) ERR_DESTINATION_NOT_FOUND))
    (experience-id (get verified-experiences (default-to
      {
        total-journeys: u0,
        completed-journeys: u0,
        countries-explored: u0,
        total-cultural-score: u0,
        verified-experiences: u0,
        wanderer-level: u1,
        total-distance-traveled: u0
      }
      (map-get? user-journey-stats { user: tx-sender })
    )))
    (authenticity-score (+ cultural-impact personal-growth))
  )
    (asserts! (is-eq (get owner journey) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get journey-id destination) journey-id) ERR_INVALID_INPUT)
    (asserts! (> (len experience-type) u0) ERR_INVALID_INPUT)
    (asserts! (> (len description) u0) ERR_INVALID_INPUT)
    (asserts! (<= cultural-impact u10) ERR_INVALID_INPUT)
    (asserts! (<= personal-growth u10) ERR_INVALID_INPUT)
    
    (map-set cultural-experiences
      { user: tx-sender, journey-id: journey-id, experience-id: experience-id }
      {
        destination-id: destination-id,
        experience-type: experience-type,
        description: description,
        cultural-impact: cultural-impact,
        personal-growth: personal-growth,
        authenticity-score: authenticity-score,
        verified: true,
        verification-date: (some stacks-block-height),
        photos-hash: none
      }
    )
    
    ;; Update destination as visited
    (map-set destination-data
      { destination-id: destination-id }
      (merge destination {
        visited: true,
        visit-date: (some stacks-block-height),
        experience-rating: (some authenticity-score)
      })
    )
    
    ;; Update user stats
    (let (
      (current-stats (default-to
        {
          total-journeys: u0,
          completed-journeys: u0,
          countries-explored: u0,
          total-cultural-score: u0,
          verified-experiences: u0,
          wanderer-level: u1,
          total-distance-traveled: u0
        }
        (map-get? user-journey-stats { user: tx-sender })
      ))
    )
      (map-set user-journey-stats
        { user: tx-sender }
        (merge current-stats {
          verified-experiences: (+ (get verified-experiences current-stats) u1),
          total-cultural-score: (+ (get total-cultural-score current-stats) authenticity-score)
        })
      )
      (update-wanderer-level tx-sender)
    )
    
    (var-set total-verified-experiences (+ (var-get total-verified-experiences) u1))
    (ok experience-id)
  )
)

;; Complete Journey
(define-public (complete-journey (journey-id uint))
  (let (
    (journey (unwrap! (map-get? journey-plans { journey-id: journey-id }) ERR_JOURNEY_NOT_FOUND))
  )
    (asserts! (is-eq (get owner journey) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (get is-active journey) ERR_INVALID_JOURNEY)
    
    (map-set journey-plans
      { journey-id: journey-id }
      (merge journey {
        is-active: false,
        end-date: (some stacks-block-height)
      })
    )
    
    ;; Update user stats
    (let (
      (current-stats (default-to
        {
          total-journeys: u0,
          completed-journeys: u0,
          countries-explored: u0,
          total-cultural-score: u0,
          verified-experiences: u0,
          wanderer-level: u1,
          total-distance-traveled: u0
        }
        (map-get? user-journey-stats { user: tx-sender })
      ))
    )
      (map-set user-journey-stats
        { user: tx-sender }
        (merge current-stats {
          completed-journeys: (+ (get completed-journeys current-stats) u1),
          countries-explored: (+ (get countries-explored current-stats) (get countries-visited journey))
        })
      )
    )
    
    (ok true)
  )
)

;; Calculate Journey Efficiency Score
(define-read-only (calculate-journey-efficiency (journey-id uint))
  (match (map-get? journey-plans { journey-id: journey-id })
    journey
    (let (
      (route-data (map-get? route-optimization { journey-id: journey-id }))
      (cultural-per-dollar (if (> (get spent-budget journey) u0)
                             (/ (get total-cultural-score journey) (get spent-budget journey))
                             u0))
      (countries-per-day (if (> (get duration-days journey) u0)
                          (/ (get countries-visited journey) (get duration-days journey))
                          u0))
      (optimization-bonus (get optimization-score journey))
    )
      {
        cultural-efficiency: cultural-per-dollar,
        time-efficiency: countries-per-day,
        optimization-score: optimization-bonus,
        total-efficiency: (+ cultural-per-dollar countries-per-day optimization-bonus),
        route-optimized: (is-some route-data)
      }
    )
    {
      cultural-efficiency: u0,
      time-efficiency: u0,
      optimization-score: u0,
      total-efficiency: u0,
      route-optimized: false
    }
  )
)

;; Read-only functions
(define-read-only (get-journey-plan (journey-id uint))
  (map-get? journey-plans { journey-id: journey-id })
)

(define-read-only (get-destination (destination-id uint))
  (map-get? destination-data { destination-id: destination-id })
)

(define-read-only (get-cultural-experience (user principal) (journey-id uint) (experience-id uint))
  (map-get? cultural-experiences { user: user, journey-id: journey-id, experience-id: experience-id })
)

(define-read-only (get-route-optimization (journey-id uint))
  (map-get? route-optimization { journey-id: journey-id })
)

(define-read-only (get-user-journey-stats (user principal))
  (map-get? user-journey-stats { user: user })
)

(define-read-only (get-contract-stats)
  {
    total-journeys: (- (var-get next-journey-id) u1),
    total-destinations: (- (var-get next-destination-id) u1),
    total-verified-experiences: (var-get total-verified-experiences)
  }
)
