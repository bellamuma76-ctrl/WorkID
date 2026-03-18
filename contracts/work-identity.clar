;; WorkID - Remote Work Identity Verification System
;; A comprehensive smart contract for verifying employee legitimacy in remote work environments
;; Provides secure, decentralized identity verification for employers and employees

;; ===========================================
;; CONSTANTS
;; ===========================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-EXISTS (err u101))
(define-constant ERR-NOT-FOUND (err u102))
(define-constant ERR-INVALID-STATUS (err u103))
(define-constant ERR-INSUFFICIENT-REPUTATION (err u104))
(define-constant ERR-INVALID-SKILL-LEVEL (err u105))
(define-constant ERR-VERIFICATION-FAILED (err u106))
(define-constant ERR-INVALID-RATING (err u107))
(define-constant ERR-EMPLOYMENT-ACTIVE (err u108))
(define-constant ERR-INVALID-DURATION (err u109))

;; Status constants
(define-constant STATUS-PENDING u0)
(define-constant STATUS-VERIFIED u1)
(define-constant STATUS-REJECTED u2)
(define-constant STATUS-SUSPENDED u3)

;; Skill level constants
(define-constant SKILL-BEGINNER u1)
(define-constant SKILL-INTERMEDIATE u2)
(define-constant SKILL-ADVANCED u3)
(define-constant SKILL-EXPERT u4)

;; Rating constants
(define-constant MIN-RATING u1)
(define-constant MAX-RATING u5)

;; Minimum reputation required for certain actions
(define-constant MIN-REPUTATION-THRESHOLD u50)

;; Maximum work history entries per user
(define-constant MAX-WORK-HISTORY u100)

;; ===========================================
;; DATA MAPS AND VARIABLES
;; ===========================================

;; Contract deployer
(define-data-var contract-owner principal tx-sender)

;; Global counters
(define-data-var next-employee-id uint u1)
(define-data-var next-employer-id uint u1)
(define-data-var next-job-id uint u1)
(define-data-var next-work-history-id uint u1)

;; Employee profiles
(define-map employees
  { employee-id: uint }
  {
    wallet: principal,
    name: (string-ascii 50),
    email: (string-ascii 100),
    status: uint,
    reputation-score: uint,
    skills-count: uint,
    work-history-count: uint,
    created-at: uint,
    verified-at: (optional uint),
    last-active: uint
  }
)

;; Employee wallet to ID mapping
(define-map employee-wallets
  { wallet: principal }
  { employee-id: uint }
)

;; Employer profiles
(define-map employers
  { employer-id: uint }
  {
    wallet: principal,
    company-name: (string-ascii 100),
    industry: (string-ascii 50),
    status: uint,
    reputation-score: uint,
    employees-hired: uint,
    created-at: uint,
    verified-at: (optional uint)
  }
)

;; Employer wallet to ID mapping
(define-map employer-wallets
  { wallet: principal }
  { employer-id: uint }
)

;; Employee skills
(define-map employee-skills
  { employee-id: uint, skill-name: (string-ascii 50) }
  {
    skill-level: uint,
    certified: bool,
    certification-date: (optional uint),
    certifier: (optional principal)
  }
)

;; Work history records
(define-map work-history
  { history-id: uint }
  {
    employee-id: uint,
    employer-id: uint,
    position: (string-ascii 100),
    start-date: uint,
    end-date: (optional uint),
    rating: (optional uint),
    feedback: (optional (string-ascii 500)),
    verified: bool
  }
)

;; Active employment relationships
(define-map active-employment
  { employee-id: uint, employer-id: uint }
  {
    position: (string-ascii 100),
    start-date: uint,
    is-active: bool
  }
)

;; Verification requests
(define-map verification-requests
  { requestor: principal, target: principal }
  {
    request-type: (string-ascii 20),
    status: uint,
    created-at: uint,
    processed-at: (optional uint),
    verifier: (optional principal)
  }
)

;; ===========================================
;; PRIVATE FUNCTIONS
;; ===========================================

;; Check if caller is contract owner
(define-private (is-contract-owner)
  (is-eq tx-sender (var-get contract-owner))
)

;; Validate status value
(define-private (is-valid-status (status uint))
  (or (is-eq status STATUS-PENDING)
      (is-eq status STATUS-VERIFIED)
      (is-eq status STATUS-REJECTED)
      (is-eq status STATUS-SUSPENDED))
)

;; Validate skill level
(define-private (is-valid-skill-level (level uint))
  (and (>= level SKILL-BEGINNER)
       (<= level SKILL-EXPERT))
)

;; Validate rating
(define-private (is-valid-rating (rating uint))
  (and (>= rating MIN-RATING)
       (<= rating MAX-RATING))
)

;; Calculate reputation score based on ratings
(define-private (calculate-reputation-score (total-ratings uint) (sum-ratings uint))
  (if (is-eq total-ratings u0)
    u0
    (* (/ sum-ratings total-ratings) u10)
  )
)

;; Get current block height (simulating timestamp)
(define-private (get-current-time)
  stacks-block-height
)

;; ===========================================
;; PUBLIC FUNCTIONS - Employee Management
;; ===========================================

;; Register a new employee
(define-public (register-employee (name (string-ascii 50)) (email (string-ascii 100)))
  (let
    (
      (employee-id (var-get next-employee-id))
      (current-time (get-current-time))
    )
    ;; Check if employee already exists
    (if (is-some (map-get? employee-wallets { wallet: tx-sender }))
      ERR-ALREADY-EXISTS
      (begin
        ;; Create employee profile
        (map-set employees
          { employee-id: employee-id }
          {
            wallet: tx-sender,
            name: name,
            email: email,
            status: STATUS-PENDING,
            reputation-score: u0,
            skills-count: u0,
            work-history-count: u0,
            created-at: current-time,
            verified-at: none,
            last-active: current-time
          }
        )
        ;; Create wallet mapping
        (map-set employee-wallets
          { wallet: tx-sender }
          { employee-id: employee-id }
        )
        ;; Increment counter
        (var-set next-employee-id (+ employee-id u1))
        (ok employee-id)
      )
    )
  )
)

;; Register a new employer
(define-public (register-employer (company-name (string-ascii 100)) (industry (string-ascii 50)))
  (let
    (
      (employer-id (var-get next-employer-id))
      (current-time (get-current-time))
    )
    ;; Check if employer already exists
    (if (is-some (map-get? employer-wallets { wallet: tx-sender }))
      ERR-ALREADY-EXISTS
      (begin
        ;; Create employer profile
        (map-set employers
          { employer-id: employer-id }
          {
            wallet: tx-sender,
            company-name: company-name,
            industry: industry,
            status: STATUS-PENDING,
            reputation-score: u0,
            employees-hired: u0,
            created-at: current-time,
            verified-at: none
          }
        )
        ;; Create wallet mapping
        (map-set employer-wallets
          { wallet: tx-sender }
          { employer-id: employer-id }
        )
        ;; Increment counter
        (var-set next-employer-id (+ employer-id u1))
        (ok employer-id)
      )
    )
  )
)

;; Verify an employee (only contract owner)
(define-public (verify-employee (employee-id uint))
  (let
    (
      (employee (unwrap! (map-get? employees { employee-id: employee-id }) ERR-NOT-FOUND))
      (current-time (get-current-time))
    )
    (if (is-contract-owner)
      (begin
        (map-set employees
          { employee-id: employee-id }
          (merge employee {
            status: STATUS-VERIFIED,
            verified-at: (some current-time),
            reputation-score: u25  ;; Starting reputation for verified employees
          })
        )
        (ok true)
      )
      ERR-NOT-AUTHORIZED
    )
  )
)

;; Verify an employer (only contract owner)
(define-public (verify-employer (employer-id uint))
  (let
    (
      (employer (unwrap! (map-get? employers { employer-id: employer-id }) ERR-NOT-FOUND))
      (current-time (get-current-time))
    )
    (if (is-contract-owner)
      (begin
        (map-set employers
          { employer-id: employer-id }
          (merge employer {
            status: STATUS-VERIFIED,
            verified-at: (some current-time),
            reputation-score: u25  ;; Starting reputation for verified employers
          })
        )
        (ok true)
      )
      ERR-NOT-AUTHORIZED
    )
  )
)

;; Add skill to employee profile
(define-public (add-skill (skill-name (string-ascii 50)) (skill-level uint))
  (let
    (
      (employee-wallet-data (unwrap! (map-get? employee-wallets { wallet: tx-sender }) ERR-NOT-AUTHORIZED))
      (employee-id (get employee-id employee-wallet-data))
      (employee (unwrap! (map-get? employees { employee-id: employee-id }) ERR-NOT-FOUND))
    )
    ;; Validate skill level
    (if (is-valid-skill-level skill-level)
      (begin
        ;; Add skill
        (map-set employee-skills
          { employee-id: employee-id, skill-name: skill-name }
          {
            skill-level: skill-level,
            certified: false,
            certification-date: none,
            certifier: none
          }
        )
        ;; Update skills count
        (map-set employees
          { employee-id: employee-id }
          (merge employee {
            skills-count: (+ (get skills-count employee) u1),
            last-active: (get-current-time)
          })
        )
        (ok true)
      )
      ERR-INVALID-SKILL-LEVEL
    )
  )
)

;; Certify employee skill (employers only)
(define-public (certify-skill (employee-id uint) (skill-name (string-ascii 50)))
  (let
    (
      (employer-wallet-data (unwrap! (map-get? employer-wallets { wallet: tx-sender }) ERR-NOT-AUTHORIZED))
      (skill (unwrap! (map-get? employee-skills { employee-id: employee-id, skill-name: skill-name }) ERR-NOT-FOUND))
      (current-time (get-current-time))
    )
    ;; Update skill certification
    (map-set employee-skills
      { employee-id: employee-id, skill-name: skill-name }
      (merge skill {
        certified: true,
        certification-date: (some current-time),
        certifier: (some tx-sender)
      })
    )
    (ok true)
  )
)

;; ===========================================
;; PUBLIC FUNCTIONS - Employment Management
;; ===========================================

;; Start employment relationship
(define-public (start-employment (employee-id uint) (position (string-ascii 100)))
  (let
    (
      (employer-wallet-data (unwrap! (map-get? employer-wallets { wallet: tx-sender }) ERR-NOT-AUTHORIZED))
      (employer-id (get employer-id employer-wallet-data))
      (employee (unwrap! (map-get? employees { employee-id: employee-id }) ERR-NOT-FOUND))
      (employer (unwrap! (map-get? employers { employer-id: employer-id }) ERR-NOT-FOUND))
      (current-time (get-current-time))
    )
    ;; Check if employee is verified
    (if (is-eq (get status employee) STATUS-VERIFIED)
      ;; Check if employment already exists
      (if (is-none (map-get? active-employment { employee-id: employee-id, employer-id: employer-id }))
        (begin
          ;; Create active employment record
          (map-set active-employment
            { employee-id: employee-id, employer-id: employer-id }
            {
              position: position,
              start-date: current-time,
              is-active: true
            }
          )
          ;; Update employer stats
          (map-set employers
            { employer-id: employer-id }
            (merge employer {
              employees-hired: (+ (get employees-hired employer) u1)
            })
          )
          (ok true)
        )
        ERR-ALREADY-EXISTS
      )
      ERR-VERIFICATION-FAILED
    )
  )
)

;; End employment relationship and add to work history
(define-public (end-employment (employee-id uint) (rating uint) (feedback (string-ascii 500)))
  (let
    (
      (employer-wallet-data (unwrap! (map-get? employer-wallets { wallet: tx-sender }) ERR-NOT-AUTHORIZED))
      (employer-id (get employer-id employer-wallet-data))
      (employment (unwrap! (map-get? active-employment { employee-id: employee-id, employer-id: employer-id }) ERR-NOT-FOUND))
      (history-id (var-get next-work-history-id))
      (current-time (get-current-time))
      (employee (unwrap! (map-get? employees { employee-id: employee-id }) ERR-NOT-FOUND))
    )
    ;; Validate rating
    (if (is-valid-rating rating)
      ;; Check if employment is active
      (if (get is-active employment)
        (begin
          ;; End active employment
          (map-set active-employment
            { employee-id: employee-id, employer-id: employer-id }
            (merge employment { is-active: false })
          )
          ;; Create work history record
          (map-set work-history
            { history-id: history-id }
            {
              employee-id: employee-id,
              employer-id: employer-id,
              position: (get position employment),
              start-date: (get start-date employment),
              end-date: (some current-time),
              rating: (some rating),
              feedback: (some feedback),
              verified: true
            }
          )
          ;; Update employee work history count
          (map-set employees
            { employee-id: employee-id }
            (merge employee {
              work-history-count: (+ (get work-history-count employee) u1),
              last-active: current-time
            })
          )
          ;; Increment work history counter
          (var-set next-work-history-id (+ history-id u1))
          (ok history-id)
        )
        ERR-EMPLOYMENT-ACTIVE
      )
      ERR-INVALID-RATING
    )
  )
)

;; ===========================================
;; PUBLIC FUNCTIONS - Read-Only
;; ===========================================

;; Get employee profile
(define-read-only (get-employee (employee-id uint))
  (map-get? employees { employee-id: employee-id })
)

;; Get employer profile  
(define-read-only (get-employer (employer-id uint))
  (map-get? employers { employer-id: employer-id })
)

;; Get employee by wallet
(define-read-only (get-employee-by-wallet (wallet principal))
  (match (map-get? employee-wallets { wallet: wallet })
    employee-data (map-get? employees { employee-id: (get employee-id employee-data) })
    none
  )
)

;; Get employer by wallet
(define-read-only (get-employer-by-wallet (wallet principal))
  (match (map-get? employer-wallets { wallet: wallet })
    employer-data (map-get? employers { employer-id: (get employer-id employer-data) })
    none
  )
)

;; Get employee skill
(define-read-only (get-employee-skill (employee-id uint) (skill-name (string-ascii 50)))
  (map-get? employee-skills { employee-id: employee-id, skill-name: skill-name })
)

;; Get work history record
(define-read-only (get-work-history (history-id uint))
  (map-get? work-history { history-id: history-id })
)

;; Get active employment
(define-read-only (get-active-employment (employee-id uint) (employer-id uint))
  (map-get? active-employment { employee-id: employee-id, employer-id: employer-id })
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-employees: (- (var-get next-employee-id) u1),
    total-employers: (- (var-get next-employer-id) u1),
    total-work-history: (- (var-get next-work-history-id) u1),
    contract-owner: (var-get contract-owner)
  }
)
