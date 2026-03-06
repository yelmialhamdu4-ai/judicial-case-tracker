;; Judicial Case Tracker Smart Contract
;; A blockchain-based system for monitoring and recording court cases with complete transparency

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-CASE-NOT-FOUND (err u101))
(define-constant ERR-CASE-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-STATUS (err u103))
(define-constant ERR-CLERK-NOT-FOUND (err u104))
(define-constant ERR-JUDGE-NOT-FOUND (err u105))
(define-constant ERR-ALREADY-REGISTERED (err u106))
(define-constant ERR-INVALID-INPUT (err u107))
(define-constant ERR-VERDICT-EXISTS (err u108))
(define-constant ERR-CASE-CLOSED (err u109))

;; Status codes for case progression
(define-constant STATUS-FILED u1)
(define-constant STATUS-PENDING u2)
(define-constant STATUS-IN-PROGRESS u3)
(define-constant STATUS-HEARING-SCHEDULED u4)
(define-constant STATUS-UNDER-REVIEW u5)
(define-constant STATUS-VERDICT-PENDING u6)
(define-constant STATUS-CLOSED u7)
(define-constant STATUS-APPEALED u8)

;; Case type constants
(define-constant TYPE-CIVIL u1)
(define-constant TYPE-CRIMINAL u2)
(define-constant TYPE-FAMILY u3)
(define-constant TYPE-ADMINISTRATIVE u4)
(define-constant TYPE-CONSTITUTIONAL u5)

;; Data Variables
(define-data-var case-counter uint u0)
(define-data-var clerk-counter uint u0)
(define-data-var judge-counter uint u0)
(define-data-var total-verdicts uint u0)

;; Data Maps

;; Store court clerk authorizations
(define-map court-clerks
  principal
  {
    clerk-id: uint,
    name: (string-ascii 100),
    registered-at: uint,
    active: bool,
    cases-filed: uint
  }
)

;; Store judge authorizations
(define-map court-judges
  principal
  {
    judge-id: uint,
    name: (string-ascii 100),
    registered-at: uint,
    active: bool,
    cases-presided: uint
  }
)

;; Main case data structure
(define-map cases
  uint
  {
    case-number: (string-ascii 50),
    plaintiff: (string-ascii 200),
    defendant: (string-ascii 200),
    case-type: uint,
    description: (string-utf8 500),
    filed-by: principal,
    filed-at: uint,
    status: uint,
    assigned-judge: (optional principal),
    last-updated: uint,
    closed: bool
  }
)

;; Map case numbers to case IDs for lookups
(define-map case-number-to-id
  (string-ascii 50)
  uint
)

;; Store hearing dates for cases
(define-map case-hearings
  uint
  {
    hearing-count: uint,
    next-hearing: (optional uint),
    last-hearing: (optional uint)
  }
)

;; Store individual hearing records
(define-map hearing-records
  { case-id: uint, hearing-index: uint }
  {
    scheduled-date: uint,
    hearing-type: (string-ascii 100),
    notes: (string-utf8 500),
    added-by: principal,
    completed: bool
  }
)

;; Store verdicts
(define-map case-verdicts
  uint
  {
    verdict: (string-utf8 1000),
    verdict-date: uint,
    verdict-type: (string-ascii 50),
    judge: principal,
    penalty: (optional (string-utf8 500)),
    appeal-eligible: bool
  }
)

;; Store case documents (IPFS hashes)
(define-map case-documents
  { case-id: uint, doc-index: uint }
  {
    document-hash: (string-ascii 100),
    document-type: (string-ascii 50),
    uploaded-by: principal,
    uploaded-at: uint,
    description: (string-utf8 200)
  }
)

;; Track document count per case
(define-map case-document-count
  uint
  uint
)

;; Store case notes and updates
(define-map case-notes
  { case-id: uint, note-index: uint }
  {
    note: (string-utf8 500),
    added-by: principal,
    added-at: uint,
    note-type: (string-ascii 50)
  }
)

;; Track note count per case
(define-map case-note-count
  uint
  uint
)

;; Private Functions

(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-authorized-clerk (clerk principal))
  (match (map-get? court-clerks clerk)
    clerk-data (get active clerk-data)
    false
  )
)

(define-private (is-authorized-judge (judge principal))
  (match (map-get? court-judges judge)
    judge-data (get active judge-data)
    false
  )
)

(define-private (is-valid-status (status uint))
  (and
    (>= status STATUS-FILED)
    (<= status STATUS-APPEALED)
  )
)

(define-private (is-valid-case-type (case-type uint))
  (and
    (>= case-type TYPE-CIVIL)
    (<= case-type TYPE-CONSTITUTIONAL)
  )
)

;; Public Functions - Administrative

(define-public (register-clerk (clerk principal) (name (string-ascii 100)))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (is-none (map-get? court-clerks clerk)) ERR-ALREADY-REGISTERED)
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)
    (let
      (
        (new-clerk-id (+ (var-get clerk-counter) u1))
      )
      (map-set court-clerks
        clerk
        {
          clerk-id: new-clerk-id,
          name: name,
          registered-at: stacks-block-height,
          active: true,
          cases-filed: u0
        }
      )
      (var-set clerk-counter new-clerk-id)
      (ok new-clerk-id)
    )
  )
)

(define-public (register-judge (judge principal) (name (string-ascii 100)))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (is-none (map-get? court-judges judge)) ERR-ALREADY-REGISTERED)
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)
    (let
      (
        (new-judge-id (+ (var-get judge-counter) u1))
      )
      (map-set court-judges
        judge
        {
          judge-id: new-judge-id,
          name: name,
          registered-at: stacks-block-height,
          active: true,
          cases-presided: u0
        }
      )
      (var-set judge-counter new-judge-id)
      (ok new-judge-id)
    )
  )
)

(define-public (revoke-clerk (clerk principal))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (match (map-get? court-clerks clerk)
      clerk-data
        (begin
          (map-set court-clerks
            clerk
            (merge clerk-data { active: false })
          )
          (ok true)
        )
      ERR-CLERK-NOT-FOUND
    )
  )
)

(define-public (revoke-judge (judge principal))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (match (map-get? court-judges judge)
      judge-data
        (begin
          (map-set court-judges
            judge
            (merge judge-data { active: false })
          )
          (ok true)
        )
      ERR-JUDGE-NOT-FOUND
    )
  )
)

;; Public Functions - Case Management

(define-public (file-new-case
  (case-number (string-ascii 50))
  (plaintiff (string-ascii 200))
  (defendant (string-ascii 200))
  (case-type uint)
  (description (string-utf8 500))
  )
  (begin
    (asserts! (is-authorized-clerk tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-none (map-get? case-number-to-id case-number)) ERR-CASE-ALREADY-EXISTS)
    (asserts! (is-valid-case-type case-type) ERR-INVALID-INPUT)
    (asserts! (and (> (len case-number) u0) (> (len plaintiff) u0) (> (len defendant) u0)) ERR-INVALID-INPUT)
    (let
      (
        (new-case-id (+ (var-get case-counter) u1))
        (clerk-data (unwrap! (map-get? court-clerks tx-sender) ERR-CLERK-NOT-FOUND))
      )
      (map-set cases
        new-case-id
        {
          case-number: case-number,
          plaintiff: plaintiff,
          defendant: defendant,
          case-type: case-type,
          description: description,
          filed-by: tx-sender,
          filed-at: stacks-block-height,
          status: STATUS-FILED,
          assigned-judge: none,
          last-updated: stacks-block-height,
          closed: false
        }
      )
      (map-set case-number-to-id case-number new-case-id)
      (map-set case-hearings
        new-case-id
        {
          hearing-count: u0,
          next-hearing: none,
          last-hearing: none
        }
      )
      (map-set case-document-count new-case-id u0)
      (map-set case-note-count new-case-id u0)
      (map-set court-clerks
        tx-sender
        (merge clerk-data { cases-filed: (+ (get cases-filed clerk-data) u1) })
      )
      (var-set case-counter new-case-id)
      (ok new-case-id)
    )
  )
)

(define-public (update-case-status (case-id uint) (new-status uint))
  (begin
    (asserts! (is-authorized-clerk tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-status new-status) ERR-INVALID-STATUS)
    (match (map-get? cases case-id)
      case-data
        (begin
          (asserts! (not (get closed case-data)) ERR-CASE-CLOSED)
          (map-set cases
            case-id
            (merge case-data
              {
                status: new-status,
                last-updated: stacks-block-height,
                closed: (is-eq new-status STATUS-CLOSED)
              }
            )
          )
          (ok true)
        )
      ERR-CASE-NOT-FOUND
    )
  )
)

(define-public (assign-judge (case-id uint) (judge principal))
  (begin
    (asserts! (or (is-contract-owner) (is-authorized-clerk tx-sender)) ERR-NOT-AUTHORIZED)
    (asserts! (is-authorized-judge judge) ERR-JUDGE-NOT-FOUND)
    (match (map-get? cases case-id)
      case-data
        (begin
          (asserts! (not (get closed case-data)) ERR-CASE-CLOSED)
          (let
            (
              (judge-data (unwrap! (map-get? court-judges judge) ERR-JUDGE-NOT-FOUND))
            )
            (map-set cases
              case-id
              (merge case-data
                {
                  assigned-judge: (some judge),
                  last-updated: stacks-block-height
                }
              )
            )
            (map-set court-judges
              judge
              (merge judge-data { cases-presided: (+ (get cases-presided judge-data) u1) })
            )
            (ok true)
          )
        )
      ERR-CASE-NOT-FOUND
    )
  )
)

(define-public (add-hearing-date
  (case-id uint)
  (scheduled-date uint)
  (hearing-type (string-ascii 100))
  (notes (string-utf8 500))
  )
  (begin
    (asserts! (is-authorized-clerk tx-sender) ERR-NOT-AUTHORIZED)
    (match (map-get? cases case-id)
      case-data
        (begin
          (asserts! (not (get closed case-data)) ERR-CASE-CLOSED)
          (let
            (
              (hearing-data (unwrap! (map-get? case-hearings case-id) ERR-CASE-NOT-FOUND))
              (new-hearing-count (+ (get hearing-count hearing-data) u1))
            )
            (map-set hearing-records
              { case-id: case-id, hearing-index: new-hearing-count }
              {
                scheduled-date: scheduled-date,
                hearing-type: hearing-type,
                notes: notes,
                added-by: tx-sender,
                completed: false
              }
            )
            (map-set case-hearings
              case-id
              {
                hearing-count: new-hearing-count,
                next-hearing: (some scheduled-date),
                last-hearing: (get next-hearing hearing-data)
              }
            )
            (ok new-hearing-count)
          )
        )
      ERR-CASE-NOT-FOUND
    )
  )
)

(define-public (record-verdict
  (case-id uint)
  (verdict (string-utf8 1000))
  (verdict-type (string-ascii 50))
  (penalty (optional (string-utf8 500)))
  (appeal-eligible bool)
  )
  (begin
    (asserts! (is-authorized-judge tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-none (map-get? case-verdicts case-id)) ERR-VERDICT-EXISTS)
    (match (map-get? cases case-id)
      case-data
        (begin
          (asserts! (not (get closed case-data)) ERR-CASE-CLOSED)
          (asserts!
            (match (get assigned-judge case-data)
              assigned-judge (is-eq assigned-judge tx-sender)
              false
            )
            ERR-NOT-AUTHORIZED
          )
          (map-set case-verdicts
            case-id
            {
              verdict: verdict,
              verdict-date: stacks-block-height,
              verdict-type: verdict-type,
              judge: tx-sender,
              penalty: penalty,
              appeal-eligible: appeal-eligible
            }
          )
          (map-set cases
            case-id
            (merge case-data
              {
                status: STATUS-VERDICT-PENDING,
                last-updated: stacks-block-height
              }
            )
          )
          (var-set total-verdicts (+ (var-get total-verdicts) u1))
          (ok true)
        )
      ERR-CASE-NOT-FOUND
    )
  )
)

(define-public (add-case-document
  (case-id uint)
  (document-hash (string-ascii 100))
  (document-type (string-ascii 50))
  (description (string-utf8 200))
  )
  (begin
    (asserts! (or (is-authorized-clerk tx-sender) (is-authorized-judge tx-sender)) ERR-NOT-AUTHORIZED)
    (match (map-get? cases case-id)
      case-data
        (begin
          (let
            (
              (current-count (default-to u0 (map-get? case-document-count case-id)))
              (new-count (+ current-count u1))
            )
            (map-set case-documents
              { case-id: case-id, doc-index: new-count }
              {
                document-hash: document-hash,
                document-type: document-type,
                uploaded-by: tx-sender,
                uploaded-at: stacks-block-height,
                description: description
              }
            )
            (map-set case-document-count case-id new-count)
            (ok new-count)
          )
        )
      ERR-CASE-NOT-FOUND
    )
  )
)

(define-public (add-case-note
  (case-id uint)
  (note (string-utf8 500))
  (note-type (string-ascii 50))
  )
  (begin
    (asserts! (or (is-authorized-clerk tx-sender) (is-authorized-judge tx-sender)) ERR-NOT-AUTHORIZED)
    (match (map-get? cases case-id)
      case-data
        (begin
          (let
            (
              (current-count (default-to u0 (map-get? case-note-count case-id)))
              (new-count (+ current-count u1))
            )
            (map-set case-notes
              { case-id: case-id, note-index: new-count }
              {
                note: note,
                added-by: tx-sender,
                added-at: stacks-block-height,
                note-type: note-type
              }
            )
            (map-set case-note-count case-id new-count)
            (map-set cases
              case-id
              (merge case-data { last-updated: stacks-block-height })
            )
            (ok new-count)
          )
        )
      ERR-CASE-NOT-FOUND
    )
  )
)

(define-public (mark-hearing-completed (case-id uint) (hearing-index uint))
  (begin
    (asserts! (or (is-authorized-clerk tx-sender) (is-authorized-judge tx-sender)) ERR-NOT-AUTHORIZED)
    (match (map-get? hearing-records { case-id: case-id, hearing-index: hearing-index })
      hearing-data
        (begin
          (map-set hearing-records
            { case-id: case-id, hearing-index: hearing-index }
            (merge hearing-data { completed: true })
          )
          (ok true)
        )
      ERR-CASE-NOT-FOUND
    )
  )
)

;; Read-only Functions

(define-read-only (get-case-by-id (case-id uint))
  (ok (map-get? cases case-id))
)

(define-read-only (get-case-by-number (case-number (string-ascii 50)))
  (match (map-get? case-number-to-id case-number)
    case-id (ok (map-get? cases case-id))
    (ok none)
  )
)

(define-read-only (get-case-verdict (case-id uint))
  (ok (map-get? case-verdicts case-id))
)

(define-read-only (get-case-hearings (case-id uint))
  (ok (map-get? case-hearings case-id))
)

(define-read-only (get-hearing-details (case-id uint) (hearing-index uint))
  (ok (map-get? hearing-records { case-id: case-id, hearing-index: hearing-index }))
)

(define-read-only (get-case-document (case-id uint) (doc-index uint))
  (ok (map-get? case-documents { case-id: case-id, doc-index: doc-index }))
)

(define-read-only (get-case-note (case-id uint) (note-index uint))
  (ok (map-get? case-notes { case-id: case-id, note-index: note-index }))
)

(define-read-only (get-document-count (case-id uint))
  (ok (default-to u0 (map-get? case-document-count case-id)))
)

(define-read-only (get-note-count (case-id uint))
  (ok (default-to u0 (map-get? case-note-count case-id)))
)

(define-read-only (get-clerk-info (clerk principal))
  (ok (map-get? court-clerks clerk))
)

(define-read-only (get-judge-info (judge principal))
  (ok (map-get? court-judges judge))
)

(define-read-only (get-total-cases)
  (ok (var-get case-counter))
)

(define-read-only (get-total-verdicts)
  (ok (var-get total-verdicts))
)

(define-read-only (get-total-clerks)
  (ok (var-get clerk-counter))
)

(define-read-only (get-total-judges)
  (ok (var-get judge-counter))
)

(define-read-only (get-contract-owner)
  (ok CONTRACT-OWNER)
)

(define-read-only (check-clerk-authorization (clerk principal))
  (ok (is-authorized-clerk clerk))
)

(define-read-only (check-judge-authorization (judge principal))
  (ok (is-authorized-judge judge))
)

;; title: case-tracker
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

