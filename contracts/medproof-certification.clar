;; title: medproof-certification
;; version: 1.0.0
;; summary: On-chain clinical certification system for doctor license verification
;; description: MedProof enables secure registration, verification, and management of doctor licenses
;;             and medical credentials on the Stacks blockchain with immutable audit trails.

;; ===========================================
;; CONSTANTS
;; ===========================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-LICENSE-EXISTS (err u101))
(define-constant ERR-LICENSE-NOT-FOUND (err u102))
(define-constant ERR-INVALID-LICENSE-ID (err u103))
(define-constant ERR-LICENSE-EXPIRED (err u104))
(define-constant ERR-LICENSE-SUSPENDED (err u105))
(define-constant ERR-LICENSE-REVOKED (err u106))
(define-constant ERR-AUTHORITY-EXISTS (err u107))
(define-constant ERR-AUTHORITY-NOT-FOUND (err u108))
(define-constant ERR-INVALID-STATUS (err u109))
(define-constant ERR-INVALID-EXPIRATION (err u110))

;; License status constants
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-SUSPENDED u2)
(define-constant STATUS-EXPIRED u3)
(define-constant STATUS-REVOKED u4)

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Maximum values
(define-constant MAX-LICENSE-ID-LENGTH u50)
(define-constant MAX-DOCTOR-NAME-LENGTH u100)
(define-constant MAX-SPECIALTY-LENGTH u100)
(define-constant MAX-AUTHORITY-NAME-LENGTH u200)

;; ===========================================
;; DATA VARIABLES
;; ===========================================

;; Total number of licenses registered
(define-data-var total-licenses uint u0)

;; Total number of authorities registered
(define-data-var total-authorities uint u0)

;; System statistics
(define-data-var active-licenses uint u0)
(define-data-var suspended-licenses uint u0)
(define-data-var expired-licenses uint u0)
(define-data-var revoked-licenses uint u0)

;; ===========================================
;; DATA MAPS
;; ===========================================

;; License information storage
(define-map license-registry
  { license-id: (string-ascii 50) }
  {
    doctor-name: (string-utf8 100),
    doctor-principal: principal,
    specialty: (string-utf8 100),
    issuing-authority: (string-utf8 200),
    issue-date: uint,
    expiration-date: uint,
    status: uint,
    last-updated: uint,
    update-count: uint
  }
)

;; Map doctor principals to their license IDs
(define-map doctor-license-map
  { doctor: principal }
  { license-id: (string-ascii 50) }
)

;; Authorized licensing authorities
(define-map authorized-authorities
  { authority: principal }
  {
    authority-name: (string-utf8 200),
    registration-date: uint,
    is-active: bool,
    licenses-issued: uint
  }
)

;; License status change history
(define-map license-history
  { license-id: (string-ascii 50), sequence: uint }
  {
    previous-status: uint,
    new-status: uint,
    changed-by: principal,
    change-date: uint,
    reason: (string-utf8 200)
  }
)

;; Track sequence numbers for history
(define-map license-sequence
  { license-id: (string-ascii 50) }
  { sequence: uint }
)

;; ===========================================
;; AUTHORIZATION FUNCTIONS
;; ===========================================

;; Check if caller is contract owner
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

;; Check if caller is authorized authority
(define-private (is-authorized-authority (caller principal))
  (match (map-get? authorized-authorities { authority: caller })
    authority-info (get is-active authority-info)
    false
  )
)

;; ===========================================
;; VALIDATION FUNCTIONS
;; ===========================================

;; Validate license ID format
(define-private (is-valid-license-id (license-id (string-ascii 50)))
  (and 
    (> (len license-id) u0)
    (<= (len license-id) MAX-LICENSE-ID-LENGTH)
  )
)

;; Validate status code
(define-private (is-valid-status (status uint))
  (or 
    (is-eq status STATUS-ACTIVE)
    (is-eq status STATUS-SUSPENDED)
    (is-eq status STATUS-EXPIRED)
    (is-eq status STATUS-REVOKED)
  )
)

;; Check if license is currently valid (active and not expired)
(define-private (is-license-currently-valid (license-info (tuple (doctor-name (string-utf8 100)) (doctor-principal principal) (specialty (string-utf8 100)) (issuing-authority (string-utf8 200)) (issue-date uint) (expiration-date uint) (status uint) (last-updated uint) (update-count uint))))
  (and 
    (is-eq (get status license-info) STATUS-ACTIVE)
    (> (get expiration-date license-info) stacks-block-height)
  )
)

;; ===========================================
;; AUTHORITY MANAGEMENT FUNCTIONS
;; ===========================================

;; Register a new licensing authority (owner only)
(define-public (register-authority (authority principal) (authority-name (string-utf8 200)))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (<= (len authority-name) MAX-AUTHORITY-NAME-LENGTH) ERR-NOT-AUTHORIZED)
    (asserts! (is-none (map-get? authorized-authorities { authority: authority })) ERR-AUTHORITY-EXISTS)
    
    (map-set authorized-authorities
      { authority: authority }
      {
        authority-name: authority-name,
        registration-date: stacks-block-height,
        is-active: true,
        licenses-issued: u0
      }
    )
    
    (var-set total-authorities (+ (var-get total-authorities) u1))
    (ok true)
  )
)

;; Deactivate a licensing authority (owner only)
(define-public (deactivate-authority (authority principal))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    
    (match (map-get? authorized-authorities { authority: authority })
      authority-info 
        (begin
          (map-set authorized-authorities
            { authority: authority }
            (merge authority-info { is-active: false })
          )
          (ok true)
        )
      ERR-AUTHORITY-NOT-FOUND
    )
  )
)

;; ===========================================
;; LICENSE MANAGEMENT FUNCTIONS
;; ===========================================

;; Register a new doctor license
(define-public (register-license 
    (license-id (string-ascii 50))
    (doctor-name (string-utf8 100))
    (doctor-principal principal)
    (specialty (string-utf8 100))
    (issuing-authority (string-utf8 200))
    (expiration-date uint)
  )
  (let (
    (caller tx-sender)
    (current-time stacks-block-height)
  )
    ;; Validations
    (asserts! (is-authorized-authority caller) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-license-id license-id) ERR-INVALID-LICENSE-ID)
    (asserts! (<= (len doctor-name) MAX-DOCTOR-NAME-LENGTH) ERR-INVALID-LICENSE-ID)
    (asserts! (<= (len specialty) MAX-SPECIALTY-LENGTH) ERR-INVALID-LICENSE-ID)
    (asserts! (<= (len issuing-authority) MAX-AUTHORITY-NAME-LENGTH) ERR-INVALID-LICENSE-ID)
    (asserts! (> expiration-date current-time) ERR-INVALID-EXPIRATION)
    (asserts! (is-none (map-get? license-registry { license-id: license-id })) ERR-LICENSE-EXISTS)
    (asserts! (is-none (map-get? doctor-license-map { doctor: doctor-principal })) ERR-LICENSE-EXISTS)
    
    ;; Register the license
    (map-set license-registry
      { license-id: license-id }
      {
        doctor-name: doctor-name,
        doctor-principal: doctor-principal,
        specialty: specialty,
        issuing-authority: issuing-authority,
        issue-date: current-time,
        expiration-date: expiration-date,
        status: STATUS-ACTIVE,
        last-updated: current-time,
        update-count: u0
      }
    )
    
    ;; Map doctor to license
    (map-set doctor-license-map
      { doctor: doctor-principal }
      { license-id: license-id }
    )
    
    ;; Initialize sequence counter for history
    (map-set license-sequence
      { license-id: license-id }
      { sequence: u0 }
    )
    
    ;; Update statistics
    (var-set total-licenses (+ (var-get total-licenses) u1))
    (var-set active-licenses (+ (var-get active-licenses) u1))
    
    ;; Update authority statistics
    (match (map-get? authorized-authorities { authority: caller })
      authority-info 
        (map-set authorized-authorities
          { authority: caller }
          (merge authority-info { licenses-issued: (+ (get licenses-issued authority-info) u1) })
        )
      false ;; This should not happen due to earlier validation
    )
    
    (ok license-id)
  )
)

;; Update license status
(define-public (update-license-status 
    (license-id (string-ascii 50))
    (new-status uint)
    (reason (string-utf8 200))
  )
  (let (
    (caller tx-sender)
    (current-time stacks-block-height)
  )
    ;; Validations
    (asserts! (is-authorized-authority caller) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-license-id license-id) ERR-INVALID-LICENSE-ID)
    (asserts! (is-valid-status new-status) ERR-INVALID-STATUS)
    
    (match (map-get? license-registry { license-id: license-id })
      license-info
        (let (
          (old-status (get status license-info))
          (sequence-info (unwrap! (map-get? license-sequence { license-id: license-id }) ERR-LICENSE-NOT-FOUND))
          (next-sequence (+ (get sequence sequence-info) u1))
        )
          ;; Update license status
          (map-set license-registry
            { license-id: license-id }
            (merge license-info {
              status: new-status,
              last-updated: current-time,
              update-count: (+ (get update-count license-info) u1)
            })
          )
          
          ;; Record history
          (map-set license-history
            { license-id: license-id, sequence: next-sequence }
            {
              previous-status: old-status,
              new-status: new-status,
              changed-by: caller,
              change-date: current-time,
              reason: reason
            }
          )
          
          ;; Update sequence
          (map-set license-sequence
            { license-id: license-id }
            { sequence: next-sequence }
          )
          
          ;; Update statistics
          (update-status-statistics old-status new-status)
          
          (ok true)
        )
      ERR-LICENSE-NOT-FOUND
    )
  )
)

;; Helper function to update status statistics
(define-private (update-status-statistics (old-status uint) (new-status uint))
  (begin
    ;; Decrease old status count
    (if (is-eq old-status STATUS-ACTIVE)
      (var-set active-licenses (- (var-get active-licenses) u1))
      (if (is-eq old-status STATUS-SUSPENDED)
        (var-set suspended-licenses (- (var-get suspended-licenses) u1))
        (if (is-eq old-status STATUS-EXPIRED)
          (var-set expired-licenses (- (var-get expired-licenses) u1))
          (var-set revoked-licenses (- (var-get revoked-licenses) u1))
        )
      )
    )
    
    ;; Increase new status count
    (if (is-eq new-status STATUS-ACTIVE)
      (var-set active-licenses (+ (var-get active-licenses) u1))
      (if (is-eq new-status STATUS-SUSPENDED)
        (var-set suspended-licenses (+ (var-get suspended-licenses) u1))
        (if (is-eq new-status STATUS-EXPIRED)
          (var-set expired-licenses (+ (var-get expired-licenses) u1))
          (var-set revoked-licenses (+ (var-get revoked-licenses) u1))
        )
      )
    )
    
    true
  )
)

;; ===========================================
;; READ-ONLY FUNCTIONS
;; ===========================================

;; Get complete license details
(define-read-only (get-license-details (license-id (string-ascii 50)))
  (map-get? license-registry { license-id: license-id })
)

;; Verify if a license exists and is valid
(define-read-only (verify-license (license-id (string-ascii 50)))
  (match (map-get? license-registry { license-id: license-id })
    license-info 
      (ok {
        exists: true,
        valid: (is-license-currently-valid license-info),
        status: (get status license-info),
        doctor-name: (get doctor-name license-info),
        specialty: (get specialty license-info),
        expiration-date: (get expiration-date license-info)
      })
    (ok {
      exists: false,
      valid: false,
      status: u0,
      doctor-name: u"",
      specialty: u"",
      expiration-date: u0
    })
  )
)

;; Check if license is valid (simple boolean)
(define-read-only (is-license-valid (license-id (string-ascii 50)))
  (match (map-get? license-registry { license-id: license-id })
    license-info (is-license-currently-valid license-info)
    false
  )
)

;; Get license by doctor principal
(define-read-only (get-doctor-license (doctor principal))
  (match (map-get? doctor-license-map { doctor: doctor })
    license-map 
      (match (map-get? license-registry { license-id: (get license-id license-map) })
        license-info (some license-info)
        none
      )
    none
  )
)

;; Get authority information
(define-read-only (get-authority-info (authority principal))
  (map-get? authorized-authorities { authority: authority })
)

;; Get license history entry
(define-read-only (get-license-history (license-id (string-ascii 50)) (sequence uint))
  (map-get? license-history { license-id: license-id, sequence: sequence })
)

;; Get current sequence for license history
(define-read-only (get-license-sequence (license-id (string-ascii 50)))
  (map-get? license-sequence { license-id: license-id })
)

;; Get system statistics
(define-read-only (get-system-stats)
  {
    total-licenses: (var-get total-licenses),
    total-authorities: (var-get total-authorities),
    active-licenses: (var-get active-licenses),
    suspended-licenses: (var-get suspended-licenses),
    expired-licenses: (var-get expired-licenses),
    revoked-licenses: (var-get revoked-licenses)
  }
)

;; Get license status name
(define-read-only (get-status-name (status uint))
  (if (is-eq status STATUS-ACTIVE)
    "Active"
    (if (is-eq status STATUS-SUSPENDED)
      "Suspended"
      (if (is-eq status STATUS-EXPIRED)
        "Expired"
        (if (is-eq status STATUS-REVOKED)
          "Revoked"
          "Unknown"
        )
      )
    )
  )
)

;; Check if caller is authorized
(define-read-only (is-caller-authorized)
  (or (is-contract-owner) (is-authorized-authority tx-sender))
)

