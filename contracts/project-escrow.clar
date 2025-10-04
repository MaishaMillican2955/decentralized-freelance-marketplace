;; project-escrow
;; Smart contract for managing freelance project escrow, milestones, and payments

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_PROJECT_NOT_FOUND (err u101))
(define-constant ERR_MILESTONE_NOT_FOUND (err u102))
(define-constant ERR_INSUFFICIENT_FUNDS (err u103))
(define-constant ERR_ALREADY_COMPLETED (err u104))
(define-constant ERR_NOT_CLIENT (err u105))
(define-constant ERR_NOT_FREELANCER (err u106))
(define-constant ERR_INVALID_STATUS (err u107))
(define-constant ERR_DISPUTE_ACTIVE (err u108))
(define-constant ERR_NOT_ARBITRATOR (err u109))
(define-constant ERR_PAYMENT_FAILED (err u110))

;; Project status constants
(define-constant STATUS_ACTIVE u1)
(define-constant STATUS_COMPLETED u2)
(define-constant STATUS_CANCELLED u3)
(define-constant STATUS_DISPUTED u4)

;; Milestone status constants
(define-constant MILESTONE_PENDING u1)
(define-constant MILESTONE_SUBMITTED u2)
(define-constant MILESTONE_APPROVED u3)
(define-constant MILESTONE_PAID u4)

;; Data Variables
(define-data-var next-project-id uint u1)
(define-data-var contract-arbitrator principal CONTRACT_OWNER)

;; Data Maps
(define-map projects uint {
  client: principal,
  freelancer: principal,
  total-amount: uint,
  title: (string-ascii 100),
  description: (string-ascii 500),
  status: uint,
  created-at: uint,
  dispute-reason: (optional (string-ascii 200)),
  arbitrator-decision: (optional (string-ascii 200))
})

(define-map milestones {project-id: uint, milestone-index: uint} {
  title: (string-ascii 100),
  description: (string-ascii 300),
  amount: uint,
  status: uint,
  submitted-at: (optional uint),
  approved-at: (optional uint),
  freelancer-notes: (optional (string-ascii 300))
})

(define-map project-escrow uint uint)
(define-map milestone-count uint uint)
(define-map project-payments uint uint)

;; Private Functions
(define-private (is-project-client (project-id uint) (user principal))
  (match (map-get? projects project-id)
    project (is-eq (get client project) user)
    false
  )
)

(define-private (is-project-freelancer (project-id uint) (user principal))
  (match (map-get? projects project-id)
    project (is-eq (get freelancer project) user)
    false
  )
)

(define-private (get-project-status (project-id uint))
  (match (map-get? projects project-id)
    project (get status project)
    u0
  )
)


;; Public Functions
(define-public (create-project 
    (freelancer principal) 
    (title (string-ascii 100)) 
    (description (string-ascii 500))
    (total-amount uint)
  )
  (let (
    (project-id (var-get next-project-id))
    (current-time (unwrap! (get-stacks-block-info? time (- stacks-block-height u1)) (err u999)))
  )
    (try! (stx-transfer? total-amount tx-sender (as-contract tx-sender)))
    (map-set projects project-id {
      client: tx-sender,
      freelancer: freelancer,
      total-amount: total-amount,
      title: title,
      description: description,
      status: STATUS_ACTIVE,
      created-at: current-time,
      dispute-reason: none,
      arbitrator-decision: none
    })
    (map-set project-escrow project-id total-amount)
    (map-set milestone-count project-id u0)
    (map-set project-payments project-id u0)
    (var-set next-project-id (+ project-id u1))
    (ok project-id)
  )
)

(define-public (add-milestone 
    (project-id uint) 
    (title (string-ascii 100)) 
    (description (string-ascii 300))
    (amount uint)
  )
  (let (
    (project (unwrap! (map-get? projects project-id) ERR_PROJECT_NOT_FOUND))
    (current-count (default-to u0 (map-get? milestone-count project-id)))
  )
    (asserts! (is-project-client project-id tx-sender) ERR_NOT_CLIENT)
    (asserts! (is-eq (get status project) STATUS_ACTIVE) ERR_INVALID_STATUS)
    (map-set milestones {project-id: project-id, milestone-index: current-count} {
      title: title,
      description: description,
      amount: amount,
      status: MILESTONE_PENDING,
      submitted-at: none,
      approved-at: none,
      freelancer-notes: none
    })
    (map-set milestone-count project-id (+ current-count u1))
    (ok current-count)
  )
)

(define-public (submit-milestone 
    (project-id uint) 
    (milestone-index uint)
    (freelancer-notes (string-ascii 300))
  )
  (let (
    (project (unwrap! (map-get? projects project-id) ERR_PROJECT_NOT_FOUND))
    (milestone (unwrap! (map-get? milestones {project-id: project-id, milestone-index: milestone-index}) ERR_MILESTONE_NOT_FOUND))
    (current-time (unwrap! (get-stacks-block-info? time (- stacks-block-height u1)) (err u999)))
  )
    (asserts! (is-project-freelancer project-id tx-sender) ERR_NOT_FREELANCER)
    (asserts! (is-eq (get status project) STATUS_ACTIVE) ERR_INVALID_STATUS)
    (asserts! (is-eq (get status milestone) MILESTONE_PENDING) ERR_ALREADY_COMPLETED)
    (map-set milestones {project-id: project-id, milestone-index: milestone-index} 
      (merge milestone {
        status: MILESTONE_SUBMITTED,
        submitted-at: (some current-time),
        freelancer-notes: (some freelancer-notes)
      })
    )
    (ok true)
  )
)

(define-public (approve-milestone 
    (project-id uint) 
    (milestone-index uint)
  )
  (let (
    (project (unwrap! (map-get? projects project-id) ERR_PROJECT_NOT_FOUND))
    (milestone (unwrap! (map-get? milestones {project-id: project-id, milestone-index: milestone-index}) ERR_MILESTONE_NOT_FOUND))
    (current-time (unwrap! (get-stacks-block-info? time (- stacks-block-height u1)) (err u999)))
  )
    (asserts! (is-project-client project-id tx-sender) ERR_NOT_CLIENT)
    (asserts! (is-eq (get status project) STATUS_ACTIVE) ERR_INVALID_STATUS)
    (asserts! (is-eq (get status milestone) MILESTONE_SUBMITTED) ERR_INVALID_STATUS)
    (map-set milestones {project-id: project-id, milestone-index: milestone-index} 
      (merge milestone {
        status: MILESTONE_APPROVED,
        approved-at: (some current-time)
      })
    )
    (try! (release-milestone-payment project-id milestone-index))
    (ok true)
  )
)

(define-public (release-milestone-payment (project-id uint) (milestone-index uint))
  (let (
    (project (unwrap! (map-get? projects project-id) ERR_PROJECT_NOT_FOUND))
    (milestone (unwrap! (map-get? milestones {project-id: project-id, milestone-index: milestone-index}) ERR_MILESTONE_NOT_FOUND))
    (escrow-amount (default-to u0 (map-get? project-escrow project-id)))
    (milestone-amount (get amount milestone))
    (total-paid (default-to u0 (map-get? project-payments project-id)))
  )
    (asserts! (is-eq (get status milestone) MILESTONE_APPROVED) ERR_INVALID_STATUS)
    (asserts! (>= escrow-amount milestone-amount) ERR_INSUFFICIENT_FUNDS)
    (try! (as-contract (stx-transfer? milestone-amount tx-sender (get freelancer project))))
    (map-set project-escrow project-id (- escrow-amount milestone-amount))
    (map-set project-payments project-id (+ total-paid milestone-amount))
    (map-set milestones {project-id: project-id, milestone-index: milestone-index} 
      (merge milestone {status: MILESTONE_PAID})
    )
    ;; Check if project is complete
    (let ((total-project-amount (get total-amount project)))
      (if (is-eq (+ total-paid milestone-amount) total-project-amount)
        (begin
          (map-set projects project-id (merge project {status: STATUS_COMPLETED}))
          (ok "Project completed")
        )
        (ok "Milestone paid")
      )
    )
  )
)

(define-public (initiate-dispute (project-id uint) (reason (string-ascii 200)))
  (let (
    (project (unwrap! (map-get? projects project-id) ERR_PROJECT_NOT_FOUND))
  )
    (asserts! (or (is-project-client project-id tx-sender) 
                  (is-project-freelancer project-id tx-sender)) ERR_NOT_AUTHORIZED)
    (asserts! (is-eq (get status project) STATUS_ACTIVE) ERR_INVALID_STATUS)
    (map-set projects project-id 
      (merge project {
        status: STATUS_DISPUTED,
        dispute-reason: (some reason)
      })
    )
    (ok true)
  )
)

(define-public (resolve-dispute 
    (project-id uint) 
    (decision (string-ascii 200))
    (client-refund uint)
    (freelancer-payment uint)
  )
  (let (
    (project (unwrap! (map-get? projects project-id) ERR_PROJECT_NOT_FOUND))
    (escrow-amount (default-to u0 (map-get? project-escrow project-id)))
  )
    (asserts! (is-eq tx-sender (var-get contract-arbitrator)) ERR_NOT_ARBITRATOR)
    (asserts! (is-eq (get status project) STATUS_DISPUTED) ERR_INVALID_STATUS)
    (asserts! (is-eq (+ client-refund freelancer-payment) escrow-amount) ERR_INSUFFICIENT_FUNDS)
    
    ;; Process payments
    (if (> client-refund u0)
      (try! (as-contract (stx-transfer? client-refund tx-sender (get client project))))
      true
    )
    (if (> freelancer-payment u0)
      (try! (as-contract (stx-transfer? freelancer-payment tx-sender (get freelancer project))))
      true
    )
    
    (map-set projects project-id 
      (merge project {
        status: STATUS_COMPLETED,
        arbitrator-decision: (some decision)
      })
    )
    (map-set project-escrow project-id u0)
    (ok true)
  )
)

(define-public (cancel-project (project-id uint))
  (let (
    (project (unwrap! (map-get? projects project-id) ERR_PROJECT_NOT_FOUND))
    (escrow-amount (default-to u0 (map-get? project-escrow project-id)))
  )
    (asserts! (is-project-client project-id tx-sender) ERR_NOT_CLIENT)
    (asserts! (is-eq (get status project) STATUS_ACTIVE) ERR_INVALID_STATUS)
    (try! (as-contract (stx-transfer? escrow-amount tx-sender (get client project))))
    (map-set projects project-id (merge project {status: STATUS_CANCELLED}))
    (map-set project-escrow project-id u0)
    (ok true)
  )
)

;; Read-only functions
(define-read-only (get-project (project-id uint))
  (map-get? projects project-id)
)

(define-read-only (get-milestone (project-id uint) (milestone-index uint))
  (map-get? milestones {project-id: project-id, milestone-index: milestone-index})
)

(define-read-only (get-project-escrow (project-id uint))
  (default-to u0 (map-get? project-escrow project-id))
)

(define-read-only (get-total-milestones (project-id uint))
  (default-to u0 (map-get? milestone-count project-id))
)

(define-read-only (get-project-payments (project-id uint))
  (default-to u0 (map-get? project-payments project-id))
)

