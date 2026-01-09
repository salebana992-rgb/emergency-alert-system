;; Emergency Alert System Smart Contract
;; Manages verified emergency alerts for disasters and health emergencies

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-alert-not-found (err u102))
(define-constant err-invalid-severity (err u103))
(define-constant err-invalid-category (err u104))
(define-constant err-alert-already-resolved (err u105))
(define-constant err-alert-cancelled (err u106))
(define-constant err-cannot-verify-own-alert (err u107))
(define-constant err-already-verified (err u108))
(define-constant err-invalid-status (err u109))

;; Alert severity levels
(define-constant severity-info u1)
(define-constant severity-low u2)
(define-constant severity-medium u3)
(define-constant severity-high u4)
(define-constant severity-critical u5)

;; Alert categories
(define-constant category-natural-disaster u1)
(define-constant category-health-emergency u2)
(define-constant category-security-threat u3)
(define-constant category-infrastructure-failure u4)

;; Alert status
(define-constant status-active u1)
(define-constant status-resolved u2)
(define-constant status-cancelled u3)

;; Data Variables
(define-data-var alert-nonce uint u0)
(define-data-var total-authorities uint u0)
(define-data-var total-alerts uint u0)

;; Data Maps
;; Stores authorized alert broadcasters
(define-map authorized-authorities
  principal
  {
    authorized: bool,
    registered-at: uint,
    total-alerts: uint,
    active-alerts: uint,
    organization-name: (string-ascii 100)
  }
)

;; Stores emergency alerts
(define-map alerts
  uint
  {
    broadcaster: principal,
    category: uint,
    severity: uint,
    title: (string-utf8 200),
    description: (string-utf8 1000),
    location: (string-ascii 100),
    affected-area: (string-ascii 100),
    status: uint,
    created-at: uint,
    updated-at: uint,
    resolved-at: (optional uint),
    verification-count: int,
    total-verifications: uint
  }
)

;; Tracks alert verification votes
(define-map alert-verifications
  { alert-id: uint, verifier: principal }
  { vote: bool, verified-at: uint }
)

;; Tracks user verification history
(define-map user-verifications
  principal
  { total-verifications: uint, last-verification: uint }
)

;; Tracks alerts by category
(define-map category-alerts
  { category: uint, index: uint }
  uint
)

(define-map category-count
  uint
  uint
)

;; Tracks alerts by severity
(define-map severity-alerts
  { severity: uint, index: uint }
  uint
)

(define-map severity-count
  uint
  uint
)

;; Private Functions
(define-private (is-valid-severity (severity uint))
  (and (>= severity severity-info) (<= severity severity-critical))
)

(define-private (is-valid-category (category uint))
  (and (>= category category-natural-disaster) (<= category category-infrastructure-failure))
)

(define-private (is-valid-status (status uint))
  (and (>= status status-active) (<= status status-cancelled))
)

;; Authority Management Functions

;; Register a new authorized alert broadcaster
(define-public (register-authority (authority principal) (org-name (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-authorities
      authority
      {
        authorized: true,
        registered-at: stacks-block-height,
        total-alerts: u0,
        active-alerts: u0,
        organization-name: org-name
      }
    ))
  )
)

;; Revoke authority from a broadcaster
(define-public (revoke-authority (authority principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (match (map-get? authorized-authorities authority)
      auth-data
        (ok (map-set authorized-authorities
          authority
          (merge auth-data { authorized: false })
        ))
      err-not-authorized
    )
  )
)

;; Check if an address is an authorized broadcaster
(define-read-only (is-authorized (authority principal))
  (match (map-get? authorized-authorities authority)
    auth-data (get authorized auth-data)
    false
  )
)

;; Alert Broadcasting Functions

;; Broadcast a new emergency alert
(define-public (broadcast-alert
  (category uint)
  (severity uint)
  (title (string-utf8 200))
  (description (string-utf8 1000))
  (location (string-ascii 100))
  (affected-area (string-ascii 100))
)
  (let
    (
      (alert-id (+ (var-get alert-nonce) u1))
      (current-height stacks-block-height)
    )
    (asserts! (is-authorized tx-sender) err-not-authorized)
    (asserts! (is-valid-category category) err-invalid-category)
    (asserts! (is-valid-severity severity) err-invalid-severity)
    
    ;; Create the alert
    (map-set alerts
      alert-id
      {
        broadcaster: tx-sender,
        category: category,
        severity: severity,
        title: title,
        description: description,
        location: location,
        affected-area: affected-area,
        status: status-active,
        created-at: current-height,
        updated-at: current-height,
        resolved-at: none,
        verification-count: 0,
        total-verifications: u0
      }
    )
    
    ;; Update category index
    (let ((cat-count (default-to u0 (map-get? category-count category))))
      (map-set category-alerts { category: category, index: cat-count } alert-id)
      (map-set category-count category (+ cat-count u1))
    )
    
    ;; Update severity index
    (let ((sev-count (default-to u0 (map-get? severity-count severity))))
      (map-set severity-alerts { severity: severity, index: sev-count } alert-id)
      (map-set severity-count severity (+ sev-count u1))
    )
    
    ;; Update authority stats
    (match (map-get? authorized-authorities tx-sender)
      auth-data
        (map-set authorized-authorities
          tx-sender
          (merge auth-data {
            total-alerts: (+ (get total-alerts auth-data) u1),
            active-alerts: (+ (get active-alerts auth-data) u1)
          })
        )
      false
    )
    
    ;; Update global counters
    (var-set alert-nonce alert-id)
    (var-set total-alerts (+ (var-get total-alerts) u1))
    
    (ok alert-id)
  )
)

;; Update alert details
(define-public (update-alert-details
  (alert-id uint)
  (title (string-utf8 200))
  (description (string-utf8 1000))
)
  (match (map-get? alerts alert-id)
    alert-data
      (begin
        (asserts! (is-eq tx-sender (get broadcaster alert-data)) err-not-authorized)
        (asserts! (is-eq (get status alert-data) status-active) err-alert-already-resolved)
        (ok (map-set alerts
          alert-id
          (merge alert-data {
            title: title,
            description: description,
            updated-at: stacks-block-height
          })
        ))
      )
    err-alert-not-found
  )
)

;; Resolve an alert
(define-public (resolve-alert (alert-id uint))
  (match (map-get? alerts alert-id)
    alert-data
      (begin
        (asserts! (is-eq tx-sender (get broadcaster alert-data)) err-not-authorized)
        (asserts! (is-eq (get status alert-data) status-active) err-alert-already-resolved)
        
        ;; Update alert status
        (map-set alerts
          alert-id
          (merge alert-data {
            status: status-resolved,
            resolved-at: (some stacks-block-height),
            updated-at: stacks-block-height
          })
        )
        
        ;; Update authority active alerts count
        (match (map-get? authorized-authorities tx-sender)
          auth-data
            (map-set authorized-authorities
              tx-sender
              (merge auth-data {
                active-alerts: (if (> (get active-alerts auth-data) u0)
                  (- (get active-alerts auth-data) u1)
                  u0
                )
              })
            )
          false
        )
        
        (ok true)
      )
    err-alert-not-found
  )
)

;; Cancel an alert
(define-public (cancel-alert (alert-id uint))
  (match (map-get? alerts alert-id)
    alert-data
      (begin
        (asserts! (is-eq tx-sender (get broadcaster alert-data)) err-not-authorized)
        (asserts! (is-eq (get status alert-data) status-active) err-alert-already-resolved)
        
        ;; Update alert status
        (map-set alerts
          alert-id
          (merge alert-data {
            status: status-cancelled,
            updated-at: stacks-block-height
          })
        )
        
        ;; Update authority active alerts count
        (match (map-get? authorized-authorities tx-sender)
          auth-data
            (map-set authorized-authorities
              tx-sender
              (merge auth-data {
                active-alerts: (if (> (get active-alerts auth-data) u0)
                  (- (get active-alerts auth-data) u1)
                  u0
                )
              })
            )
          false
        )
        
        (ok true)
      )
    err-alert-not-found
  )
)

;; Verification Functions

;; Verify an alert (upvote/downvote)
(define-public (verify-alert (alert-id uint) (is-valid bool))
  (match (map-get? alerts alert-id)
    alert-data
      (begin
        ;; Check alert exists and is active
        (asserts! (is-eq (get status alert-data) status-active) err-alert-already-resolved)
        
        ;; Broadcaster cannot verify their own alert
        (asserts! (not (is-eq tx-sender (get broadcaster alert-data))) err-cannot-verify-own-alert)
        
        ;; Check if user already verified this alert
        (asserts! (is-none (map-get? alert-verifications { alert-id: alert-id, verifier: tx-sender }))
          err-already-verified
        )
        
        ;; Record verification
        (map-set alert-verifications
          { alert-id: alert-id, verifier: tx-sender }
          { vote: is-valid, verified-at: stacks-block-height }
        )
        
        ;; Update alert verification count
        (let
          (
            (vote-value (if is-valid 1 -1))
            (new-count (+ (get verification-count alert-data) vote-value))
            (new-total (+ (get total-verifications alert-data) u1))
          )
          (map-set alerts
            alert-id
            (merge alert-data {
              verification-count: new-count,
              total-verifications: new-total
            })
          )
        )
        
        ;; Update user verification stats
        (match (map-get? user-verifications tx-sender)
          user-data
            (map-set user-verifications
              tx-sender
              {
                total-verifications: (+ (get total-verifications user-data) u1),
                last-verification: stacks-block-height
              }
            )
          (map-set user-verifications
            tx-sender
            {
              total-verifications: u1,
              last-verification: stacks-block-height
            }
          )
        )
        
        (ok true)
      )
    err-alert-not-found
  )
)

;; Read-only Functions

;; Get alert details
(define-read-only (get-alert (alert-id uint))
  (map-get? alerts alert-id)
)

;; Get authority information
(define-read-only (get-authority-info (authority principal))
  (map-get? authorized-authorities authority)
)

;; Get user verification stats
(define-read-only (get-user-verification-stats (user principal))
  (map-get? user-verifications user)
)

;; Check if user verified an alert
(define-read-only (get-verification (alert-id uint) (verifier principal))
  (map-get? alert-verifications { alert-id: alert-id, verifier: verifier })
)

;; Get total number of alerts
(define-read-only (get-total-alerts)
  (ok (var-get total-alerts))
)

;; Get alert by category and index
(define-read-only (get-alert-by-category (category uint) (index uint))
  (map-get? category-alerts { category: category, index: index })
)

;; Get count of alerts in category
(define-read-only (get-category-alert-count (category uint))
  (ok (default-to u0 (map-get? category-count category)))
)

;; Get alert by severity and index
(define-read-only (get-alert-by-severity (severity uint) (index uint))
  (map-get? severity-alerts { severity: severity, index: index })
)

;; Get count of alerts by severity
(define-read-only (get-severity-alert-count (severity uint))
  (ok (default-to u0 (map-get? severity-count severity)))
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  (ok {
    total-alerts: (var-get total-alerts),
    total-authorities: (var-get total-authorities),
    current-block: stacks-block-height
  })
)

;; Check if alert is active
(define-read-only (is-alert-active (alert-id uint))
  (match (map-get? alerts alert-id)
    alert-data (ok (is-eq (get status alert-data) status-active))
    err-alert-not-found
  )
)

;; Get alert verification score
(define-read-only (get-alert-verification-score (alert-id uint))
  (match (map-get? alerts alert-id)
    alert-data (ok (get verification-count alert-data))
    err-alert-not-found
  )
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; title: emergency-alerts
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

