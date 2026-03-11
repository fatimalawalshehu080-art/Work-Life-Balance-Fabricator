;; title: perpetual-commute-simulator
;; version: 1.0.0
;; summary: Creates buffer time between work and home that never actually existed
;; description: This contract simulates commute periods, transition times, and availability 
;;              windows that signal professional boundaries to colleagues and personal 
;;              boundaries to family members.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-duration (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-status (err u105))
(define-constant err-commute-active (err u106))

;; Commute status types
(define-constant status-pending u0)
(define-constant status-in-transit u1)
(define-constant status-completed u2)
(define-constant status-cancelled u3)

;; Default commute durations (in minutes)
(define-constant min-commute-duration u15)
(define-constant max-commute-duration u120)
(define-constant default-buffer-time u30)

;; Data Variables
(define-data-var commute-counter uint u0)
(define-data-var total-simulated-time uint u0)
(define-data-var platform-fee uint u100) ;; in micro-STX

;; Data Maps
;; Stores individual commute sessions
(define-map commutes
  { commute-id: uint }
  {
    owner: principal,
    start-time: uint,
    end-time: uint,
    duration: uint,
    status: uint,
    buffer-before: uint,
    buffer-after: uint,
    created-at: uint,
    description: (string-ascii 256)
  }
)

;; User commute profiles
(define-map user-profiles
  { user: principal }
  {
    total-commutes: uint,
    total-time-simulated: uint,
    current-status: uint,
    active-commute-id: (optional uint),
    preferred-duration: uint,
    last-commute: uint
  }
)

;; Availability windows
(define-map availability-windows
  { user: principal, window-id: uint }
  {
    start-time: uint,
    end-time: uint,
    is-available: bool,
    reason: (string-ascii 128)
  }
)

;; User availability window counters
(define-map user-window-counters
  { user: principal }
  { counter: uint }
)

;; Transition periods tracking
(define-map transition-periods
  { user: principal }
  {
    work-to-home: uint,
    home-to-work: uint,
    last-transition: uint,
    transition-type: (string-ascii 64)
  }
)

;; Public Functions

;; Create a new commute simulation
(define-public (create-commute (duration uint) (start-time uint) (end-time uint) (description (string-ascii 256)))
  (let
    (
      (commute-id (+ (var-get commute-counter) u1))
      (sender tx-sender)
      (current-block stacks-block-height)
    )
    ;; Validate duration
    (asserts! (and (>= duration min-commute-duration) (<= duration max-commute-duration)) err-invalid-duration)
    (asserts! (> end-time start-time) err-invalid-duration)
    
    ;; Create commute entry
    (map-set commutes
      { commute-id: commute-id }
      {
        owner: sender,
        start-time: start-time,
        end-time: end-time,
        duration: duration,
        status: status-pending,
        buffer-before: default-buffer-time,
        buffer-after: default-buffer-time,
        created-at: current-block,
        description: description
      }
    )
    
    ;; Update counter
    (var-set commute-counter commute-id)
    
    ;; Update or create user profile
    (match (map-get? user-profiles { user: sender })
      profile
      (map-set user-profiles
        { user: sender }
        (merge profile {
          total-commutes: (+ (get total-commutes profile) u1),
          active-commute-id: (some commute-id)
        })
      )
      (map-set user-profiles
        { user: sender }
        {
          total-commutes: u1,
          total-time-simulated: u0,
          current-status: status-pending,
          active-commute-id: (some commute-id),
          preferred-duration: duration,
          last-commute: current-block
        }
      )
    )
    
    (ok commute-id)
  )
)

;; Start a commute (change status to in-transit)
(define-public (start-commute (commute-id uint))
  (let
    (
      (commute (unwrap! (map-get? commutes { commute-id: commute-id }) err-not-found))
      (sender tx-sender)
    )
    ;; Verify ownership
    (asserts! (is-eq sender (get owner commute)) err-unauthorized)
    ;; Verify current status
    (asserts! (is-eq (get status commute) status-pending) err-invalid-status)
    
    ;; Update commute status
    (map-set commutes
      { commute-id: commute-id }
      (merge commute { status: status-in-transit })
    )
    
    ;; Update user profile
    (match (map-get? user-profiles { user: sender })
      profile
      (begin
        (map-set user-profiles
          { user: sender }
          (merge profile { current-status: status-in-transit })
        )
        (ok true)
      )
      err-not-found
    )
  )
)

;; Complete a commute
(define-public (complete-commute (commute-id uint))
  (let
    (
      (commute (unwrap! (map-get? commutes { commute-id: commute-id }) err-not-found))
      (sender tx-sender)
      (duration (get duration commute))
    )
    ;; Verify ownership
    (asserts! (is-eq sender (get owner commute)) err-unauthorized)
    ;; Verify current status
    (asserts! (is-eq (get status commute) status-in-transit) err-invalid-status)
    
    ;; Update commute status
    (map-set commutes
      { commute-id: commute-id }
      (merge commute { status: status-completed })
    )
    
    ;; Update user profile
    (match (map-get? user-profiles { user: sender })
      profile
      (begin
        (map-set user-profiles
          { user: sender }
          (merge profile {
            current-status: status-completed,
            total-time-simulated: (+ (get total-time-simulated profile) duration),
            active-commute-id: none,
            last-commute: stacks-block-height
          })
        )
        ;; Update total simulated time
        (var-set total-simulated-time (+ (var-get total-simulated-time) duration))
        (ok true)
      )
      err-not-found
    )
  )
)

;; Set availability window
(define-public (set-availability-window (start-time uint) (end-time uint) (is-available bool) (reason (string-ascii 128)))
  (let
    (
      (sender tx-sender)
      (window-counter (default-to { counter: u0 } (map-get? user-window-counters { user: sender })))
      (new-window-id (+ (get counter window-counter) u1))
    )
    (asserts! (> end-time start-time) err-invalid-duration)
    
    ;; Create availability window
    (map-set availability-windows
      { user: sender, window-id: new-window-id }
      {
        start-time: start-time,
        end-time: end-time,
        is-available: is-available,
        reason: reason
      }
    )
    
    ;; Update counter
    (map-set user-window-counters
      { user: sender }
      { counter: new-window-id }
    )
    
    (ok new-window-id)
  )
)

;; Update transition periods
(define-public (set-transition-period (work-to-home-duration uint) (home-to-work-duration uint) (transition-type (string-ascii 64)))
  (let
    (
      (sender tx-sender)
    )
    (map-set transition-periods
      { user: sender }
      {
        work-to-home: work-to-home-duration,
        home-to-work: home-to-work-duration,
        last-transition: stacks-block-height,
        transition-type: transition-type
      }
    )
    
    (ok true)
  )
)

;; Cancel a commute
(define-public (cancel-commute (commute-id uint))
  (let
    (
      (commute (unwrap! (map-get? commutes { commute-id: commute-id }) err-not-found))
      (sender tx-sender)
    )
    ;; Verify ownership
    (asserts! (is-eq sender (get owner commute)) err-unauthorized)
    ;; Verify it's not already completed
    (asserts! (not (is-eq (get status commute) status-completed)) err-invalid-status)
    
    ;; Update commute status
    (map-set commutes
      { commute-id: commute-id }
      (merge commute { status: status-cancelled })
    )
    
    ;; Update user profile
    (match (map-get? user-profiles { user: sender })
      profile
      (begin
        (map-set user-profiles
          { user: sender }
          (merge profile {
            current-status: status-cancelled,
            active-commute-id: none
          })
        )
        (ok true)
      )
      err-not-found
    )
  )
)

;; Read-only Functions

;; Get commute details
(define-read-only (get-commute (commute-id uint))
  (ok (map-get? commutes { commute-id: commute-id }))
)

;; Get user profile
(define-read-only (get-user-profile (user principal))
  (ok (map-get? user-profiles { user: user }))
)

;; Get availability status
(define-read-only (get-availability-status (user principal))
  (ok (map-get? user-profiles { user: user }))
)

;; Get availability window
(define-read-only (get-availability-window (user principal) (window-id uint))
  (ok (map-get? availability-windows { user: user, window-id: window-id }))
)

;; Get transition periods
(define-read-only (get-transition-periods (user principal))
  (ok (map-get? transition-periods { user: user }))
)

;; Get total commutes
(define-read-only (get-total-commutes)
  (ok (var-get commute-counter))
)

;; Get total simulated time
(define-read-only (get-total-simulated-time)
  (ok (var-get total-simulated-time))
)

;; Get platform statistics
(define-read-only (get-platform-stats)
  (ok {
    total-commutes: (var-get commute-counter),
    total-simulated-time: (var-get total-simulated-time),
    platform-fee: (var-get platform-fee)
  })
)

