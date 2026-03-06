;; GrantEdu - Blockchain Academic Grants Platform
;; A decentralized platform for managing academic research grants with milestone-based fund releases

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-already-exists (err u105))
(define-constant err-invalid-status (err u106))
(define-constant err-milestone-not-ready (err u107))
(define-constant err-already-approved (err u108))
(define-constant err-already-submitted (err u109))
(define-constant err-grant-inactive (err u110))
(define-constant err-invalid-milestone (err u111))
(define-constant err-milestone-incomplete (err u112))
(define-constant err-funds-already-withdrawn (err u113))
(define-constant err-invalid-parameters (err u114))

;; Grant status constants
(define-constant status-active u1)
(define-constant status-completed u2)
(define-constant status-cancelled u3)
(define-constant status-paused u4)

;; Milestone status constants
(define-constant milestone-pending u1)
(define-constant milestone-submitted u2)
(define-constant milestone-approved u3)
(define-constant milestone-rejected u4)
(define-constant milestone-paid u5)

;; Data Variables
(define-data-var grant-nonce uint u0)
(define-data-var milestone-nonce uint u0)
(define-data-var platform-fee-percentage uint u2) ;; 2% platform fee
(define-data-var total-grants-created uint u0)
(define-data-var total-funds-distributed uint u0)
(define-data-var contract-paused bool false)

;; Data Maps

;; Grant structure
(define-map grants
    { grant-id: uint }
    {
        title: (string-ascii 100),
        description: (string-ascii 500),
        administrator: principal,
        researcher: principal,
        total-amount: uint,
        released-amount: uint,
        status: uint,
        created-at: uint,
        updated-at: uint,
        milestone-count: uint,
        institution: (string-ascii 100),
        research-field: (string-ascii 50)
    }
)

;; Milestone structure
(define-map milestones
    { milestone-id: uint }
    {
        grant-id: uint,
        milestone-number: uint,
        title: (string-ascii 100),
        description: (string-ascii 300),
        amount: uint,
        status: uint,
        submitted-at: uint,
        approved-at: uint,
        reviewer: (optional principal),
        deliverable-hash: (optional (string-ascii 64)),
        payment-withdrawn: bool
    }
)

;; Track grants by researcher
(define-map researcher-grants
    { researcher: principal, index: uint }
    { grant-id: uint }
)

(define-map researcher-grant-count
    { researcher: principal }
    { count: uint }
)

;; Track grants by administrator
(define-map admin-grants
    { administrator: principal, index: uint }
    { grant-id: uint }
)

(define-map admin-grant-count
    { administrator: principal }
    { count: uint }
)

;; Grant milestones lookup
(define-map grant-milestone-ids
    { grant-id: uint, milestone-number: uint }
    { milestone-id: uint }
)

;; Administrator permissions
(define-map authorized-admins
    { admin: principal }
    { authorized: bool }
)

;; Reviewer permissions
(define-map authorized-reviewers
    { reviewer: principal }
    { authorized: bool }
)

;; Fund deposits tracking
(define-map grant-deposits
    { grant-id: uint }
    { deposited-amount: uint }
)

;; Private Functions

(define-private (is-contract-owner)
    (is-eq tx-sender contract-owner)
)

(define-private (is-admin (address principal))
    (or 
        (is-eq address contract-owner)
        (default-to false (get authorized (map-get? authorized-admins { admin: address })))
    )
)

(define-private (is-reviewer (address principal))
    (or 
        (is-eq address contract-owner)
        (default-to false (get authorized (map-get? authorized-reviewers { reviewer: address })))
    )
)

(define-private (increment-grant-nonce)
    (let ((current-nonce (var-get grant-nonce)))
        (var-set grant-nonce (+ current-nonce u1))
        current-nonce
    )
)

(define-private (increment-milestone-nonce)
    (let ((current-nonce (var-get milestone-nonce)))
        (var-set milestone-nonce (+ current-nonce u1))
        current-nonce
    )
)

(define-private (add-researcher-grant (researcher principal) (grant-id uint))
    (begin
        (let 
            (
                (current-count (default-to u0 (get count (map-get? researcher-grant-count { researcher: researcher }))))
            )
            (map-set researcher-grants { researcher: researcher, index: current-count } { grant-id: grant-id })
            (map-set researcher-grant-count { researcher: researcher } { count: (+ current-count u1) })
            true
        )
    )
)

(define-private (add-admin-grant (administrator principal) (grant-id uint))
    (begin
        (let 
            (
                (current-count (default-to u0 (get count (map-get? admin-grant-count { administrator: administrator }))))
            )
            (map-set admin-grants { administrator: administrator, index: current-count } { grant-id: grant-id })
            (map-set admin-grant-count { administrator: administrator } { count: (+ current-count u1) })
            true
        )
    )
)

;; Public Functions

;; Administrative Functions

(define-public (authorize-admin (admin principal))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (ok (map-set authorized-admins { admin: admin } { authorized: true }))
    )
)

(define-public (revoke-admin (admin principal))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (ok (map-set authorized-admins { admin: admin } { authorized: false }))
    )
)

(define-public (authorize-reviewer (reviewer principal))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (ok (map-set authorized-reviewers { reviewer: reviewer } { authorized: true }))
    )
)

(define-public (revoke-reviewer (reviewer principal))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (ok (map-set authorized-reviewers { reviewer: reviewer } { authorized: false }))
    )
)

(define-public (set-platform-fee (new-fee uint))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (asserts! (<= new-fee u10) err-invalid-parameters) ;; Max 10%
        (ok (var-set platform-fee-percentage new-fee))
    )
)

(define-public (toggle-contract-pause)
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (ok (var-set contract-paused (not (var-get contract-paused))))
    )
)

;; Grant Management Functions

(define-public (create-grant 
    (title (string-ascii 100))
    (description (string-ascii 500))
    (researcher principal)
    (total-amount uint)
    (institution (string-ascii 100))
    (research-field (string-ascii 50))
    )
    (let 
        (
            (grant-id (increment-grant-nonce))
            (caller tx-sender)
        )
        (asserts! (not (var-get contract-paused)) err-grant-inactive)
        (asserts! (is-admin caller) err-unauthorized)
        (asserts! (> total-amount u0) err-invalid-amount)
        (asserts! (not (is-eq researcher caller)) err-invalid-parameters)
        
        (map-set grants
            { grant-id: grant-id }
            {
                title: title,
                description: description,
                administrator: caller,
                researcher: researcher,
                total-amount: total-amount,
                released-amount: u0,
                status: status-active,
                created-at: stacks-block-height,
                updated-at: stacks-block-height,
                milestone-count: u0,
                institution: institution,
                research-field: research-field
            }
        )
        
        (add-researcher-grant researcher grant-id)
        (add-admin-grant caller grant-id)
        (var-set total-grants-created (+ (var-get total-grants-created) u1))
        
        (ok grant-id)
    )
)

(define-public (add-milestone
    (grant-id uint)
    (title (string-ascii 100))
    (description (string-ascii 300))
    (amount uint)
    )
    (let 
        (
            (grant (unwrap! (map-get? grants { grant-id: grant-id }) err-not-found))
            (milestone-id (increment-milestone-nonce))
            (milestone-number (+ (get milestone-count grant) u1))
        )
        (asserts! (is-eq tx-sender (get administrator grant)) err-unauthorized)
        (asserts! (is-eq (get status grant) status-active) err-grant-inactive)
        (asserts! (> amount u0) err-invalid-amount)
        
        ;; Verify total milestone amounts don't exceed grant total
        (asserts! (<= (+ (get released-amount grant) amount) (get total-amount grant)) err-invalid-amount)
        
        (map-set milestones
            { milestone-id: milestone-id }
            {
                grant-id: grant-id,
                milestone-number: milestone-number,
                title: title,
                description: description,
                amount: amount,
                status: milestone-pending,
                submitted-at: u0,
                approved-at: u0,
                reviewer: none,
                deliverable-hash: none,
                payment-withdrawn: false
            }
        )
        
        (map-set grant-milestone-ids
            { grant-id: grant-id, milestone-number: milestone-number }
            { milestone-id: milestone-id }
        )
        
        (map-set grants
            { grant-id: grant-id }
            (merge grant { milestone-count: milestone-number, updated-at: stacks-block-height })
        )
        
        (ok milestone-id)
    )
)

(define-public (submit-milestone
    (grant-id uint)
    (milestone-number uint)
    (deliverable-hash (string-ascii 64))
    )
    (let 
        (
            (grant (unwrap! (map-get? grants { grant-id: grant-id }) err-not-found))
            (milestone-lookup (unwrap! (map-get? grant-milestone-ids { grant-id: grant-id, milestone-number: milestone-number }) err-not-found))
            (milestone-id (get milestone-id milestone-lookup))
            (milestone (unwrap! (map-get? milestones { milestone-id: milestone-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get researcher grant)) err-unauthorized)
        (asserts! (is-eq (get status grant) status-active) err-grant-inactive)
        (asserts! (is-eq (get status milestone) milestone-pending) err-already-submitted)
        
        (map-set milestones
            { milestone-id: milestone-id }
            (merge milestone {
                status: milestone-submitted,
                submitted-at: stacks-block-height,
                deliverable-hash: (some deliverable-hash)
            })
        )
        
        (ok true)
    )
)

(define-public (approve-milestone
    (grant-id uint)
    (milestone-number uint)
    )
    (let 
        (
            (grant (unwrap! (map-get? grants { grant-id: grant-id }) err-not-found))
            (milestone-lookup (unwrap! (map-get? grant-milestone-ids { grant-id: grant-id, milestone-number: milestone-number }) err-not-found))
            (milestone-id (get milestone-id milestone-lookup))
            (milestone (unwrap! (map-get? milestones { milestone-id: milestone-id }) err-not-found))
        )
        (asserts! (or (is-eq tx-sender (get administrator grant)) (is-reviewer tx-sender)) err-unauthorized)
        (asserts! (is-eq (get status grant) status-active) err-grant-inactive)
        (asserts! (is-eq (get status milestone) milestone-submitted) err-milestone-not-ready)
        
        (map-set milestones
            { milestone-id: milestone-id }
            (merge milestone {
                status: milestone-approved,
                approved-at: stacks-block-height,
                reviewer: (some tx-sender)
            })
        )
        
        (ok true)
    )
)

(define-public (reject-milestone
    (grant-id uint)
    (milestone-number uint)
    )
    (let 
        (
            (grant (unwrap! (map-get? grants { grant-id: grant-id }) err-not-found))
            (milestone-lookup (unwrap! (map-get? grant-milestone-ids { grant-id: grant-id, milestone-number: milestone-number }) err-not-found))
            (milestone-id (get milestone-id milestone-lookup))
            (milestone (unwrap! (map-get? milestones { milestone-id: milestone-id }) err-not-found))
        )
        (asserts! (or (is-eq tx-sender (get administrator grant)) (is-reviewer tx-sender)) err-unauthorized)
        (asserts! (is-eq (get status milestone) milestone-submitted) err-milestone-not-ready)
        
        (map-set milestones
            { milestone-id: milestone-id }
            (merge milestone {
                status: milestone-rejected,
                reviewer: (some tx-sender)
            })
        )
        
        (ok true)
    )
)

(define-public (withdraw-milestone-payment
    (grant-id uint)
    (milestone-number uint)
    )
    (let 
        (
            (grant (unwrap! (map-get? grants { grant-id: grant-id }) err-not-found))
            (milestone-lookup (unwrap! (map-get? grant-milestone-ids { grant-id: grant-id, milestone-number: milestone-number }) err-not-found))
            (milestone-id (get milestone-id milestone-lookup))
            (milestone (unwrap! (map-get? milestones { milestone-id: milestone-id }) err-not-found))
            (payment-amount (get amount milestone))
        )
        (asserts! (is-eq tx-sender (get researcher grant)) err-unauthorized)
        (asserts! (is-eq (get status milestone) milestone-approved) err-milestone-incomplete)
        (asserts! (not (get payment-withdrawn milestone)) err-funds-already-withdrawn)
        
        (map-set milestones
            { milestone-id: milestone-id }
            (merge milestone {
                status: milestone-paid,
                payment-withdrawn: true
            })
        )
        
        (map-set grants
            { grant-id: grant-id }
            (merge grant {
                released-amount: (+ (get released-amount grant) payment-amount),
                updated-at: stacks-block-height
            })
        )
        
        (var-set total-funds-distributed (+ (var-get total-funds-distributed) payment-amount))
        
        (ok payment-amount)
    )
)

(define-public (complete-grant (grant-id uint))
    (let 
        (
            (grant (unwrap! (map-get? grants { grant-id: grant-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get administrator grant)) err-unauthorized)
        (asserts! (is-eq (get status grant) status-active) err-invalid-status)
        
        (map-set grants
            { grant-id: grant-id }
            (merge grant {
                status: status-completed,
                updated-at: stacks-block-height
            })
        )
        
        (ok true)
    )
)

(define-public (cancel-grant (grant-id uint))
    (let 
        (
            (grant (unwrap! (map-get? grants { grant-id: grant-id }) err-not-found))
        )
        (asserts! (or (is-eq tx-sender (get administrator grant)) (is-contract-owner)) err-unauthorized)
        (asserts! (is-eq (get status grant) status-active) err-invalid-status)
        
        (map-set grants
            { grant-id: grant-id }
            (merge grant {
                status: status-cancelled,
                updated-at: stacks-block-height
            })
        )
        
        (ok true)
    )
)

(define-public (pause-grant (grant-id uint))
    (let 
        (
            (grant (unwrap! (map-get? grants { grant-id: grant-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get administrator grant)) err-unauthorized)
        (asserts! (is-eq (get status grant) status-active) err-invalid-status)
        
        (map-set grants
            { grant-id: grant-id }
            (merge grant {
                status: status-paused,
                updated-at: stacks-block-height
            })
        )
        
        (ok true)
    )
)

(define-public (resume-grant (grant-id uint))
    (let 
        (
            (grant (unwrap! (map-get? grants { grant-id: grant-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get administrator grant)) err-unauthorized)
        (asserts! (is-eq (get status grant) status-paused) err-invalid-status)
        
        (map-set grants
            { grant-id: grant-id }
            (merge grant {
                status: status-active,
                updated-at: stacks-block-height
            })
        )
        
        (ok true)
    )
)

;; Read-only Functions

(define-read-only (get-grant-details (grant-id uint))
    (map-get? grants { grant-id: grant-id })
)

(define-read-only (get-milestone-details (milestone-id uint))
    (map-get? milestones { milestone-id: milestone-id })
)

(define-read-only (get-milestone-by-number (grant-id uint) (milestone-number uint))
    (match (map-get? grant-milestone-ids { grant-id: grant-id, milestone-number: milestone-number })
        milestone-lookup (map-get? milestones { milestone-id: (get milestone-id milestone-lookup) })
        none
    )
)

(define-read-only (get-researcher-grant-count (researcher principal))
    (default-to u0 (get count (map-get? researcher-grant-count { researcher: researcher })))
)

(define-read-only (get-researcher-grant-at-index (researcher principal) (index uint))
    (map-get? researcher-grants { researcher: researcher, index: index })
)

(define-read-only (get-admin-grant-count (administrator principal))
    (default-to u0 (get count (map-get? admin-grant-count { administrator: administrator })))
)

(define-read-only (get-admin-grant-at-index (administrator principal) (index uint))
    (map-get? admin-grants { administrator: administrator, index: index })
)

(define-read-only (is-authorized-admin (admin principal))
    (is-admin admin)
)

(define-read-only (is-authorized-reviewer (reviewer principal))
    (is-reviewer reviewer)
)

(define-read-only (get-total-grants-created)
    (var-get total-grants-created)
)

(define-read-only (get-total-funds-distributed)
    (var-get total-funds-distributed)
)

(define-read-only (get-platform-fee-percentage)
    (var-get platform-fee-percentage)
)

(define-read-only (is-contract-paused)
    (var-get contract-paused)
)

(define-read-only (get-contract-owner)
    contract-owner
)

(define-read-only (get-grant-progress (grant-id uint))
    (match (map-get? grants { grant-id: grant-id })
        grant (ok {
            total-amount: (get total-amount grant),
            released-amount: (get released-amount grant),
            remaining-amount: (- (get total-amount grant) (get released-amount grant)),
            milestone-count: (get milestone-count grant),
            status: (get status grant)
        })
        err-not-found
    )
)

;; title: grant-platform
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

