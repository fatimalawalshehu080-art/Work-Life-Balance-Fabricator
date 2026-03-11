;; title: hobby-status-updater
;; version: 1.0.0
;; summary: Posts aspirational activities on social media without doing them
;; description: This contract manages and publishes aspirational activities to social platforms
;;              without requiring actual engagement. It handles creation, scheduling, and 
;;              broadcasting of lifestyle content that projects an image of balanced living.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-invalid-time (err u204))
(define-constant err-already-broadcasted (err u205))
(define-constant err-invalid-platform (err u206))
(define-constant err-activity-limit (err u207))

;; Activity status types
(define-constant status-scheduled u0)
(define-constant status-broadcasted u1)
(define-constant status-archived u2)
(define-constant status-draft u3)

;; Platform types
(define-constant platform-instagram u1)
(define-constant platform-twitter u2)
(define-constant platform-linkedin u3)
(define-constant platform-facebook u4)
(define-constant platform-tiktok u5)

;; Activity categories
(define-constant category-fitness u1)
(define-constant category-travel u2)
(define-constant category-cooking u3)
(define-constant category-reading u4)
(define-constant category-art u5)
(define-constant category-music u6)
(define-constant category-volunteering u7)
(define-constant category-networking u8)

;; Limits
(define-constant max-activities-per-user u100)
(define-constant max-platforms-per-activity u5)

;; Data Variables
(define-data-var activity-counter uint u0)
(define-data-var total-broadcasts uint u0)
(define-data-var total-engagements uint u0)

;; Data Maps

;; Main activity storage
(define-map activities
  { activity-id: uint }
  {
    owner: principal,
    activity-name: (string-ascii 128),
    description: (string-ascii 512),
    category: uint,
    scheduled-time: uint,
    broadcast-time: (optional uint),
    status: uint,
    created-at: uint,
    platforms: (list 5 uint),
    engagement-target: uint,
    actual-engagement: uint
  }
)

;; User activity profiles
(define-map user-activity-profiles
  { user: principal }
  {
    total-activities: uint,
    total-broadcasts: uint,
    total-engagement: uint,
    active-activities: uint,
    reputation-score: uint,
    last-broadcast: uint
  }
)

;; Platform broadcast history
(define-map broadcast-history
  { user: principal, platform: uint }
  {
    total-posts: uint,
    last-post-time: uint,
    engagement-rate: uint,
    follower-count: uint
  }
)

;; Activity engagement tracking
(define-map activity-engagement
  { activity-id: uint }
  {
    likes: uint,
    shares: uint,
    comments: uint,
    views: uint,
    last-updated: uint
  }
)

;; User preferences and settings
(define-map user-preferences
  { user: principal }
  {
    auto-broadcast: bool,
    preferred-platforms: (list 5 uint),
    preferred-categories: (list 5 uint),
    broadcast-frequency: uint,
    privacy-level: uint
  }
)

;; Scheduled broadcasts queue
(define-map broadcast-queue
  { user: principal, queue-position: uint }
  {
    activity-id: uint,
    scheduled-time: uint,
    priority: uint
  }
)

;; Public Functions

;; Create a new aspirational activity
(define-public (create-activity 
    (activity-name (string-ascii 128)) 
    (description (string-ascii 512))
    (category uint)
    (scheduled-time uint)
    (platforms (list 5 uint))
    (engagement-target uint))
  (let
    (
      (activity-id (+ (var-get activity-counter) u1))
      (sender tx-sender)
      (current-block stacks-block-height)
      (user-profile (default-to 
        { total-activities: u0, total-broadcasts: u0, total-engagement: u0, 
          active-activities: u0, reputation-score: u0, last-broadcast: u0 }
        (map-get? user-activity-profiles { user: sender })))
    )
    ;; Validate user hasn't exceeded activity limit
    (asserts! (< (get total-activities user-profile) max-activities-per-user) err-activity-limit)
    ;; Validate scheduled time is in the future
    (asserts! (> scheduled-time current-block) err-invalid-time)
    ;; Validate category
    (asserts! (and (>= category u1) (<= category u8)) err-invalid-platform)
    
    ;; Create activity
    (map-set activities
      { activity-id: activity-id }
      {
        owner: sender,
        activity-name: activity-name,
        description: description,
        category: category,
        scheduled-time: scheduled-time,
        broadcast-time: none,
        status: status-scheduled,
        created-at: current-block,
        platforms: platforms,
        engagement-target: engagement-target,
        actual-engagement: u0
      }
    )
    
    ;; Update counter
    (var-set activity-counter activity-id)
    
    ;; Update user profile
    (map-set user-activity-profiles
      { user: sender }
      {
        total-activities: (+ (get total-activities user-profile) u1),
        total-broadcasts: (get total-broadcasts user-profile),
        total-engagement: (get total-engagement user-profile),
        active-activities: (+ (get active-activities user-profile) u1),
        reputation-score: (get reputation-score user-profile),
        last-broadcast: (get last-broadcast user-profile)
      }
    )
    
    ;; Initialize engagement tracking
    (map-set activity-engagement
      { activity-id: activity-id }
      {
        likes: u0,
        shares: u0,
        comments: u0,
        views: u0,
        last-updated: current-block
      }
    )
    
    (ok activity-id)
  )
)

;; Broadcast an activity status
(define-public (broadcast-status (activity-id uint))
  (let
    (
      (activity (unwrap! (map-get? activities { activity-id: activity-id }) err-not-found))
      (sender tx-sender)
      (current-block stacks-block-height)
      (platforms (get platforms activity))
    )
    ;; Verify ownership
    (asserts! (is-eq sender (get owner activity)) err-unauthorized)
    ;; Verify not already broadcasted
    (asserts! (is-eq (get status activity) status-scheduled) err-already-broadcasted)
    
    ;; Update activity
    (map-set activities
      { activity-id: activity-id }
      (merge activity {
        status: status-broadcasted,
        broadcast-time: (some current-block)
      })
    )
    
    ;; Update user profile
    (match (map-get? user-activity-profiles { user: sender })
      profile
      (begin
        (map-set user-activity-profiles
          { user: sender }
          (merge profile {
            total-broadcasts: (+ (get total-broadcasts profile) u1),
            last-broadcast: current-block,
            reputation-score: (+ (get reputation-score profile) u10)
          })
        )
        ;; Update global counter
        (var-set total-broadcasts (+ (var-get total-broadcasts) u1))
        ;; Update platform broadcast history for each platform
        (unwrap! (update-platform-broadcasts sender platforms) (ok true))
        (ok true)
      )
      err-not-found
    )
  )
)

;; Update engagement metrics for an activity
(define-public (update-engagement (activity-id uint) (likes uint) (shares uint) (comments uint) (views uint))
  (let
    (
      (activity (unwrap! (map-get? activities { activity-id: activity-id }) err-not-found))
      (sender tx-sender)
      (total-engagement (+ likes (+ shares (+ comments views))))
    )
    ;; Verify ownership
    (asserts! (is-eq sender (get owner activity)) err-unauthorized)
    
    ;; Update engagement metrics
    (map-set activity-engagement
      { activity-id: activity-id }
      {
        likes: likes,
        shares: shares,
        comments: comments,
        views: views,
        last-updated: stacks-block-height
      }
    )
    
    ;; Update activity engagement
    (map-set activities
      { activity-id: activity-id }
      (merge activity { actual-engagement: total-engagement })
    )
    
    ;; Update user total engagement
    (match (map-get? user-activity-profiles { user: sender })
      profile
      (begin
        (map-set user-activity-profiles
          { user: sender }
          (merge profile {
            total-engagement: (+ (get total-engagement profile) total-engagement)
          })
        )
        (ok true)
      )
      err-not-found
    )
  )
)

;; Set user preferences
(define-public (set-preferences 
    (auto-broadcast bool)
    (preferred-platforms (list 5 uint))
    (preferred-categories (list 5 uint))
    (broadcast-frequency uint)
    (privacy-level uint))
  (let
    (
      (sender tx-sender)
    )
    (map-set user-preferences
      { user: sender }
      {
        auto-broadcast: auto-broadcast,
        preferred-platforms: preferred-platforms,
        preferred-categories: preferred-categories,
        broadcast-frequency: broadcast-frequency,
        privacy-level: privacy-level
      }
    )
    
    (ok true)
  )
)

;; Archive an activity
(define-public (archive-activity (activity-id uint))
  (let
    (
      (activity (unwrap! (map-get? activities { activity-id: activity-id }) err-not-found))
      (sender tx-sender)
    )
    ;; Verify ownership
    (asserts! (is-eq sender (get owner activity)) err-unauthorized)
    
    ;; Update activity status
    (map-set activities
      { activity-id: activity-id }
      (merge activity { status: status-archived })
    )
    
    ;; Update active activities count
    (match (map-get? user-activity-profiles { user: sender })
      profile
      (begin
        (map-set user-activity-profiles
          { user: sender }
          (merge profile {
            active-activities: (if (> (get active-activities profile) u0)
              (- (get active-activities profile) u1)
              u0)
          })
        )
        (ok true)
      )
      err-not-found
    )
  )
)

;; Update activity details
(define-public (update-activity 
    (activity-id uint)
    (activity-name (string-ascii 128))
    (description (string-ascii 512))
    (scheduled-time uint))
  (let
    (
      (activity (unwrap! (map-get? activities { activity-id: activity-id }) err-not-found))
      (sender tx-sender)
    )
    ;; Verify ownership
    (asserts! (is-eq sender (get owner activity)) err-unauthorized)
    ;; Verify not already broadcasted
    (asserts! (is-eq (get status activity) status-scheduled) err-already-broadcasted)
    
    ;; Update activity
    (map-set activities
      { activity-id: activity-id }
      (merge activity {
        activity-name: activity-name,
        description: description,
        scheduled-time: scheduled-time
      })
    )
    
    (ok true)
  )
)

;; Private Functions

;; Helper to update platform broadcast counts
(define-private (update-platform-broadcasts (user principal) (platforms (list 5 uint)))
  (begin
    (map update-single-platform-broadcast 
      (map create-platform-tuple 
        (list user user user user user)
        platforms))
    (ok true)
  )
)

;; Create tuple for platform update
(define-private (create-platform-tuple (user principal) (platform uint))
  { user: user, platform: platform }
)

;; Update single platform broadcast
(define-private (update-single-platform-broadcast (data { user: principal, platform: uint }))
  (let
    (
      (user (get user data))
      (platform (get platform data))
      (history (default-to 
        { total-posts: u0, last-post-time: u0, engagement-rate: u0, follower-count: u0 }
        (map-get? broadcast-history { user: user, platform: platform })))
    )
    (if (> platform u0)
      (map-set broadcast-history
        { user: user, platform: platform }
        {
          total-posts: (+ (get total-posts history) u1),
          last-post-time: stacks-block-height,
          engagement-rate: (get engagement-rate history),
          follower-count: (get follower-count history)
        })
      false)
  )
)

;; Read-only Functions

;; Get activity details
(define-read-only (get-activity (activity-id uint))
  (ok (map-get? activities { activity-id: activity-id }))
)

;; Get user activity profile
(define-read-only (get-user-profile (user principal))
  (ok (map-get? user-activity-profiles { user: user }))
)

;; Get activity engagement
(define-read-only (get-activity-engagement (activity-id uint))
  (ok (map-get? activity-engagement { activity-id: activity-id }))
)

;; Get platform broadcast history
(define-read-only (get-platform-history (user principal) (platform uint))
  (ok (map-get? broadcast-history { user: user, platform: platform }))
)

;; Get user preferences
(define-read-only (get-user-preferences (user principal))
  (ok (map-get? user-preferences { user: user }))
)

;; Get total activities
(define-read-only (get-total-activities)
  (ok (var-get activity-counter))
)

;; Get total broadcasts
(define-read-only (get-total-broadcasts)
  (ok (var-get total-broadcasts))
)

;; Get platform statistics
(define-read-only (get-platform-stats)
  (ok {
    total-activities: (var-get activity-counter),
    total-broadcasts: (var-get total-broadcasts),
    total-engagements: (var-get total-engagements)
  })
)

