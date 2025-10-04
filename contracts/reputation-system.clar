;; reputation-system
;; Smart contract for managing user profiles, reputation, skills, and feedback

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u200))
(define-constant ERR_PROFILE_EXISTS (err u201))
(define-constant ERR_PROFILE_NOT_FOUND (err u202))
(define-constant ERR_SKILL_NOT_FOUND (err u203))
(define-constant ERR_INVALID_RATING (err u204))
(define-constant ERR_FEEDBACK_EXISTS (err u205))
(define-constant ERR_SELF_FEEDBACK (err u206))
(define-constant ERR_INVALID_SKILL_LEVEL (err u207))
(define-constant ERR_VERIFICATION_FAILED (err u208))

;; Profile type constants
(define-constant PROFILE_FREELANCER u1)
(define-constant PROFILE_CLIENT u2)
(define-constant PROFILE_BOTH u3)

;; Skill level constants
(define-constant SKILL_BEGINNER u1)
(define-constant SKILL_INTERMEDIATE u2)
(define-constant SKILL_ADVANCED u3)
(define-constant SKILL_EXPERT u4)
(define-constant SKILL_MASTER u5)

;; Verification status constants
(define-constant VERIFICATION_PENDING u1)
(define-constant VERIFICATION_APPROVED u2)
(define-constant VERIFICATION_REJECTED u3)

;; Data Variables
(define-data-var next-feedback-id uint u1)
(define-data-var next-skill-id uint u1)
(define-data-var verification-authority principal CONTRACT_OWNER)

;; Data Maps
(define-map profiles principal {
  profile-type: uint,
  display-name: (string-ascii 50),
  bio: (string-ascii 500),
  location: (string-ascii 100),
  hourly-rate: (optional uint),
  portfolio-url: (optional (string-ascii 200)),
  created-at: uint,
  total-projects: uint,
  completed-projects: uint,
  reputation-score: uint,
  average-rating: uint,
  total-ratings: uint,
  verified: bool
})

(define-map user-skills {user: principal, skill-id: uint} {
  skill-name: (string-ascii 50),
  skill-level: uint,
  years-experience: uint,
  verified: bool,
  verification-status: uint,
  verification-date: (optional uint),
  endorsement-count: uint
})

(define-map skill-registry uint {
  skill-name: (string-ascii 50),
  category: (string-ascii 30),
  created-by: principal,
  total-users: uint
})

(define-map user-skill-count principal uint)

(define-map feedback uint {
  project-id: uint,
  from-user: principal,
  to-user: principal,
  rating: uint,
  comment: (string-ascii 300),
  skills-rated: (list 5 (string-ascii 50)),
  skill-ratings: (list 5 uint),
  created-at: uint,
  project-type: (string-ascii 50)
})

(define-map user-feedback-given principal (list 50 uint))
(define-map user-feedback-received principal (list 50 uint))

(define-map skill-endorsements {endorser: principal, user: principal, skill: (string-ascii 50)} {
  endorsed-at: uint,
  endorsement-note: (optional (string-ascii 200))
})

;; Private Functions
(define-private (calculate-reputation-score (user principal))
  (match (map-get? profiles user)
    profile 
      (let (
        (total-projects (get total-projects profile))
        (completed-projects (get completed-projects profile))
        (average-rating (get average-rating profile))
        (total-ratings (get total-ratings profile))
        (completion-rate (if (> total-projects u0) 
                          (/ (* completed-projects u100) total-projects) 
                          u0))
      )
        (+ 
          (* average-rating u20)     ;; Rating weight: 20x
          (* completion-rate u5)     ;; Completion rate weight: 5x
          (if (<= total-ratings u50) total-ratings u50)    ;; Rating count bonus (max 50)
        )
      )
    u0
  )
)

(define-private (update-reputation (user principal))
  (let (
    (new-score (calculate-reputation-score user))
    (profile (unwrap! (map-get? profiles user) ERR_PROFILE_NOT_FOUND))
  )
    (map-set profiles user (merge profile {reputation-score: new-score}))
    (ok new-score)
  )
)

(define-private (calculate-average-rating (user principal) (new-rating uint))
  (match (map-get? profiles user)
    profile 
      (let (
        (current-avg (get average-rating profile))
        (total-ratings (get total-ratings profile))
        (new-total (+ total-ratings u1))
        (total-points (+ (* current-avg total-ratings) new-rating))
        (new-avg (/ total-points new-total))
      )
        {new-average: new-avg, new-total: new-total}
      )
    {new-average: new-rating, new-total: u1}
  )
)

(define-private (is-valid-rating (rating uint))
  (and (>= rating u1) (<= rating u5))
)

(define-private (is-valid-skill-level (level uint))
  (and (>= level u1) (<= level u5))
)

;; Public Functions
(define-public (create-profile 
    (profile-type uint)
    (display-name (string-ascii 50))
    (bio (string-ascii 500))
    (location (string-ascii 100))
    (hourly-rate (optional uint))
    (portfolio-url (optional (string-ascii 200)))
  )
  (let (
    (current-time (unwrap! (get-stacks-block-info? time (- stacks-block-height u1)) (err u999)))
  )
    (asserts! (is-none (map-get? profiles tx-sender)) ERR_PROFILE_EXISTS)
    (asserts! (or (is-eq profile-type PROFILE_FREELANCER) 
                  (is-eq profile-type PROFILE_CLIENT)
                  (is-eq profile-type PROFILE_BOTH)) ERR_NOT_AUTHORIZED)
    (map-set profiles tx-sender {
      profile-type: profile-type,
      display-name: display-name,
      bio: bio,
      location: location,
      hourly-rate: hourly-rate,
      portfolio-url: portfolio-url,
      created-at: current-time,
      total-projects: u0,
      completed-projects: u0,
      reputation-score: u0,
      average-rating: u0,
      total-ratings: u0,
      verified: false
    })
    (map-set user-skill-count tx-sender u0)
    (ok true)
  )
)

(define-public (update-profile 
    (display-name (string-ascii 50))
    (bio (string-ascii 500))
    (location (string-ascii 100))
    (hourly-rate (optional uint))
    (portfolio-url (optional (string-ascii 200)))
  )
  (let (
    (profile (unwrap! (map-get? profiles tx-sender) ERR_PROFILE_NOT_FOUND))
  )
    (map-set profiles tx-sender (merge profile {
      display-name: display-name,
      bio: bio,
      location: location,
      hourly-rate: hourly-rate,
      portfolio-url: portfolio-url
    }))
    (ok true)
  )
)

(define-public (add-skill 
    (skill-name (string-ascii 50))
    (skill-level uint)
    (years-experience uint)
  )
  (let (
    (skill-id (var-get next-skill-id))
    (current-count (default-to u0 (map-get? user-skill-count tx-sender)))
    (current-time (unwrap! (get-stacks-block-info? time (- stacks-block-height u1)) (err u999)))
  )
    (asserts! (is-some (map-get? profiles tx-sender)) ERR_PROFILE_NOT_FOUND)
    (asserts! (is-valid-skill-level skill-level) ERR_INVALID_SKILL_LEVEL)
    (map-set user-skills {user: tx-sender, skill-id: skill-id} {
      skill-name: skill-name,
      skill-level: skill-level,
      years-experience: years-experience,
      verified: false,
      verification-status: VERIFICATION_PENDING,
      verification-date: none,
      endorsement-count: u0
    })
    (map-set user-skill-count tx-sender (+ current-count u1))
    (var-set next-skill-id (+ skill-id u1))
    (ok skill-id)
  )
)

(define-public (verify-skill (user principal) (skill-id uint) (approved bool))
  (let (
    (skill (unwrap! (map-get? user-skills {user: user, skill-id: skill-id}) ERR_SKILL_NOT_FOUND))
    (current-time (unwrap! (get-stacks-block-info? time (- stacks-block-height u1)) (err u999)))
  )
    (asserts! (is-eq tx-sender (var-get verification-authority)) ERR_NOT_AUTHORIZED)
    (map-set user-skills {user: user, skill-id: skill-id} (merge skill {
      verified: approved,
      verification-status: (if approved VERIFICATION_APPROVED VERIFICATION_REJECTED),
      verification-date: (some current-time)
    }))
    (ok approved)
  )
)

(define-public (endorse-skill 
    (user principal) 
    (skill-name (string-ascii 50))
    (endorsement-note (optional (string-ascii 200)))
  )
  (let (
    (current-time (unwrap! (get-stacks-block-info? time (- stacks-block-height u1)) (err u999)))
  )
    (asserts! (is-some (map-get? profiles tx-sender)) ERR_PROFILE_NOT_FOUND)
    (asserts! (is-some (map-get? profiles user)) ERR_PROFILE_NOT_FOUND)
    (asserts! (not (is-eq tx-sender user)) ERR_SELF_FEEDBACK)
    (map-set skill-endorsements {endorser: tx-sender, user: user, skill: skill-name} {
      endorsed-at: current-time,
      endorsement-note: endorsement-note
    })
    (ok true)
  )
)

(define-public (submit-feedback 
    (project-id uint)
    (to-user principal)
    (rating uint)
    (comment (string-ascii 300))
    (skills-rated (list 5 (string-ascii 50)))
    (skill-ratings (list 5 uint))
    (project-type (string-ascii 50))
  )
  (let (
    (feedback-id (var-get next-feedback-id))
    (current-time (unwrap! (get-stacks-block-info? time (- stacks-block-height u1)) (err u999)))
    (to-profile (unwrap! (map-get? profiles to-user) ERR_PROFILE_NOT_FOUND))
    (rating-calc (calculate-average-rating to-user rating))
  )
    (asserts! (is-some (map-get? profiles tx-sender)) ERR_PROFILE_NOT_FOUND)
    (asserts! (not (is-eq tx-sender to-user)) ERR_SELF_FEEDBACK)
    (asserts! (is-valid-rating rating) ERR_INVALID_RATING)
    
    ;; Create feedback record
    (map-set feedback feedback-id {
      project-id: project-id,
      from-user: tx-sender,
      to-user: to-user,
      rating: rating,
      comment: comment,
      skills-rated: skills-rated,
      skill-ratings: skill-ratings,
      created-at: current-time,
      project-type: project-type
    })
    
    ;; Update user's rating statistics
    (map-set profiles to-user (merge to-profile {
      average-rating: (get new-average rating-calc),
      total-ratings: (get new-total rating-calc)
    }))
    
    ;; Update reputation score
    (try! (update-reputation to-user))
    
    ;; Update feedback lists
    (let (
      (given-list (default-to (list) (map-get? user-feedback-given tx-sender)))
      (received-list (default-to (list) (map-get? user-feedback-received to-user)))
    )
      (map-set user-feedback-given tx-sender (unwrap! (as-max-len? (append given-list feedback-id) u50) ERR_NOT_AUTHORIZED))
      (map-set user-feedback-received to-user (unwrap! (as-max-len? (append received-list feedback-id) u50) ERR_NOT_AUTHORIZED))
    )
    
    (var-set next-feedback-id (+ feedback-id u1))
    (ok feedback-id)
  )
)

(define-public (update-project-stats (user principal) (completed bool))
  (let (
    (profile (unwrap! (map-get? profiles user) ERR_PROFILE_NOT_FOUND))
    (new-total (+ (get total-projects profile) u1))
    (new-completed (if completed 
                     (+ (get completed-projects profile) u1)
                     (get completed-projects profile)))
  )
    (map-set profiles user (merge profile {
      total-projects: new-total,
      completed-projects: new-completed
    }))
    (try! (update-reputation user))
    (ok true)
  )
)

(define-public (verify-profile (user principal) (verified bool))
  (let (
    (profile (unwrap! (map-get? profiles user) ERR_PROFILE_NOT_FOUND))
  )
    (asserts! (is-eq tx-sender (var-get verification-authority)) ERR_NOT_AUTHORIZED)
    (map-set profiles user (merge profile {verified: verified}))
    (ok verified)
  )
)

;; Read-only Functions
(define-read-only (get-profile (user principal))
  (map-get? profiles user)
)

(define-read-only (get-user-skill (user principal) (skill-id uint))
  (map-get? user-skills {user: user, skill-id: skill-id})
)

(define-read-only (get-feedback (feedback-id uint))
  (map-get? feedback feedback-id)
)

(define-read-only (get-user-skill-count (user principal))
  (default-to u0 (map-get? user-skill-count user))
)

(define-read-only (get-feedback-given (user principal))
  (default-to (list) (map-get? user-feedback-given user))
)

(define-read-only (get-feedback-received (user principal))
  (default-to (list) (map-get? user-feedback-received user))
)

(define-read-only (get-skill-endorsement (endorser principal) (user principal) (skill (string-ascii 50)))
  (map-get? skill-endorsements {endorser: endorser, user: user, skill: skill})
)

(define-read-only (get-reputation-score (user principal))
  (match (map-get? profiles user)
    profile (get reputation-score profile)
    u0
  )
)

