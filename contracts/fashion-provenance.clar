;; WearX - Blockchain Fashion Provenance System
;; This contract manages the verification and tracking of ethical apparel sources
;; from raw materials through manufacturing to final retail.

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_MANUFACTURER_NOT_FOUND (err u101))
(define-constant ERR_MANUFACTURER_NOT_ACTIVE (err u102))
(define-constant ERR_GARMENT_NOT_FOUND (err u103))
(define-constant ERR_GARMENT_ALREADY_EXISTS (err u104))
(define-constant ERR_INVALID_TRANSFER (err u105))
(define-constant ERR_CERTIFICATION_EXPIRED (err u106))
(define-constant ERR_CHECKPOINT_NOT_FOUND (err u107))
(define-constant ERR_ALREADY_INITIALIZED (err u108))
(define-constant ERR_NOT_INITIALIZED (err u109))
(define-constant ERR_INVALID_INPUT (err u110))

;; Data Variables
(define-data-var contract-admin principal CONTRACT_OWNER)
(define-data-var garment-id-nonce uint u0)
(define-data-var checkpoint-id-nonce uint u0)
(define-data-var certification-id-nonce uint u0)
(define-data-var contract-initialized bool false)

;; Data Maps

;; Manufacturer Registry
(define-map manufacturers
  principal
  {
    name: (string-ascii 100),
    registration-block: uint,
    is-active: bool,
    reputation-score: uint,
    total-garments-produced: uint,
    certifications: (list 10 (string-ascii 50)),
    location: (string-ascii 100)
  }
)

;; Garment Registry
(define-map garments
  uint
  {
    manufacturer: principal,
    garment-type: (string-ascii 50),
    material-composition: (string-ascii 200),
    production-date: uint,
    batch-number: (string-ascii 50),
    origin-country: (string-ascii 50),
    current-owner: principal,
    is-verified: bool,
    total-checkpoints: uint,
    color: (string-ascii 30),
    size: (string-ascii 10),
    weight-grams: uint
  }
)

;; Supply Chain Checkpoints
(define-map supply-chain-checkpoints
  uint
  {
    garment-id: uint,
    checkpoint-type: (string-ascii 50),
    handler: principal,
    location: (string-ascii 100),
    timestamp: uint,
    description: (string-ascii 200),
    verification-hash: (string-ascii 64)
  }
)

;; Certifications
(define-map certifications
  uint
  {
    garment-id: uint,
    certification-type: (string-ascii 50),
    issuing-authority: (string-ascii 100),
    issue-date: uint,
    expiry-date: uint,
    certification-number: (string-ascii 50),
    is-valid: bool
  }
)

;; Garment to Checkpoints mapping
(define-map garment-checkpoint-ids
  uint
  (list 50 uint)
)

;; Garment to Certifications mapping
(define-map garment-certification-ids
  uint
  (list 20 uint)
)

;; Transfer History
(define-map transfer-history
  { garment-id: uint, transfer-index: uint }
  {
    from: principal,
    to: principal,
    transfer-date: uint,
    transfer-type: (string-ascii 30)
  }
)

;; Garment transfer count
(define-map garment-transfer-count
  uint
  uint
)

;; Private Functions

(define-private (is-contract-admin (caller principal))
  (is-eq caller (var-get contract-admin))
)

(define-private (is-manufacturer-active (manufacturer principal))
  (match (map-get? manufacturers manufacturer)
    manufacturer-data (get is-active manufacturer-data)
    false
  )
)

(define-private (increment-garment-nonce)
  (let ((current-nonce (var-get garment-id-nonce)))
    (var-set garment-id-nonce (+ current-nonce u1))
    current-nonce
  )
)

(define-private (increment-checkpoint-nonce)
  (let ((current-nonce (var-get checkpoint-id-nonce)))
    (var-set checkpoint-id-nonce (+ current-nonce u1))
    current-nonce
  )
)

(define-private (increment-certification-nonce)
  (let ((current-nonce (var-get certification-id-nonce)))
    (var-set certification-id-nonce (+ current-nonce u1))
    current-nonce
  )
)

(define-private (append-checkpoint-to-garment (garment-id uint) (checkpoint-id uint))
  (let (
    (existing-checkpoints (default-to (list) (map-get? garment-checkpoint-ids garment-id)))
  )
    (map-set garment-checkpoint-ids garment-id (unwrap-panic (as-max-len? (append existing-checkpoints checkpoint-id) u50)))
    true
  )
)

(define-private (append-certification-to-garment (garment-id uint) (certification-id uint))
  (let (
    (existing-certifications (default-to (list) (map-get? garment-certification-ids garment-id)))
  )
    (map-set garment-certification-ids garment-id (unwrap-panic (as-max-len? (append existing-certifications certification-id) u20)))
    true
  )
)

;; Public Functions

;; Initialize Contract
(define-public (initialize-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (asserts! (not (var-get contract-initialized)) ERR_ALREADY_INITIALIZED)
    (var-set contract-initialized true)
    (ok true)
  )
)

;; Register Manufacturer
(define-public (register-manufacturer 
  (manufacturer principal)
  (name (string-ascii 100))
  (manufacturer-certifications (list 10 (string-ascii 50)))
  (location (string-ascii 100))
)
  (begin
    (asserts! (var-get contract-initialized) ERR_NOT_INITIALIZED)
    (asserts! (is-contract-admin tx-sender) ERR_NOT_AUTHORIZED)
    (asserts! (> (len name) u0) ERR_INVALID_INPUT)
    (ok (map-set manufacturers manufacturer {
      name: name,
      registration-block: stacks-block-height,
      is-active: true,
      reputation-score: u100,
      total-garments-produced: u0,
      certifications: manufacturer-certifications,
      location: location
    }))
  )
)

;; Update Manufacturer Status
(define-public (update-manufacturer-status (manufacturer principal) (is-active bool))
  (let (
    (manufacturer-data (unwrap! (map-get? manufacturers manufacturer) ERR_MANUFACTURER_NOT_FOUND))
  )
    (asserts! (var-get contract-initialized) ERR_NOT_INITIALIZED)
    (asserts! (is-contract-admin tx-sender) ERR_NOT_AUTHORIZED)
    (ok (map-set manufacturers manufacturer (merge manufacturer-data { is-active: is-active })))
  )
)

;; Register Garment
(define-public (register-garment
  (garment-type (string-ascii 50))
  (material-composition (string-ascii 200))
  (batch-number (string-ascii 50))
  (origin-country (string-ascii 50))
  (color (string-ascii 30))
  (size (string-ascii 10))
  (weight-grams uint)
)
  (let (
    (garment-id (increment-garment-nonce))
    (manufacturer-data (unwrap! (map-get? manufacturers tx-sender) ERR_MANUFACTURER_NOT_FOUND))
  )
    (asserts! (var-get contract-initialized) ERR_NOT_INITIALIZED)
    (asserts! (is-manufacturer-active tx-sender) ERR_MANUFACTURER_NOT_ACTIVE)
    (asserts! (> (len garment-type) u0) ERR_INVALID_INPUT)
    (asserts! (> (len material-composition) u0) ERR_INVALID_INPUT)
    
    (map-set garments garment-id {
      manufacturer: tx-sender,
      garment-type: garment-type,
      material-composition: material-composition,
      production-date: stacks-block-height,
      batch-number: batch-number,
      origin-country: origin-country,
      current-owner: tx-sender,
      is-verified: true,
      total-checkpoints: u0,
      color: color,
      size: size,
      weight-grams: weight-grams
    })
    
    (map-set manufacturers tx-sender 
      (merge manufacturer-data { total-garments-produced: (+ (get total-garments-produced manufacturer-data) u1) })
    )
    
    (map-set garment-transfer-count garment-id u0)
    (ok garment-id)
  )
)

;; Add Supply Chain Checkpoint
(define-public (add-supply-chain-checkpoint
  (garment-id uint)
  (checkpoint-type (string-ascii 50))
  (location (string-ascii 100))
  (description (string-ascii 200))
  (verification-hash (string-ascii 64))
)
  (let (
    (checkpoint-id (increment-checkpoint-nonce))
    (garment-data (unwrap! (map-get? garments garment-id) ERR_GARMENT_NOT_FOUND))
  )
    (asserts! (var-get contract-initialized) ERR_NOT_INITIALIZED)
    (asserts! (or 
      (is-eq tx-sender (get manufacturer garment-data))
      (is-eq tx-sender (get current-owner garment-data))
    ) ERR_NOT_AUTHORIZED)
    (asserts! (> (len checkpoint-type) u0) ERR_INVALID_INPUT)
    
    (map-set supply-chain-checkpoints checkpoint-id {
      garment-id: garment-id,
      checkpoint-type: checkpoint-type,
      handler: tx-sender,
      location: location,
      timestamp: stacks-block-height,
      description: description,
      verification-hash: verification-hash
    })
    
    (append-checkpoint-to-garment garment-id checkpoint-id)
    
    (map-set garments garment-id 
      (merge garment-data { total-checkpoints: (+ (get total-checkpoints garment-data) u1) })
    )
    
    (ok checkpoint-id)
  )
)

;; Add Certification
(define-public (add-certification
  (garment-id uint)
  (certification-type (string-ascii 50))
  (issuing-authority (string-ascii 100))
  (expiry-date uint)
  (certification-number (string-ascii 50))
)
  (let (
    (certification-id (increment-certification-nonce))
    (garment-data (unwrap! (map-get? garments garment-id) ERR_GARMENT_NOT_FOUND))
  )
    (asserts! (var-get contract-initialized) ERR_NOT_INITIALIZED)
    (asserts! (is-eq tx-sender (get manufacturer garment-data)) ERR_NOT_AUTHORIZED)
    (asserts! (> (len certification-type) u0) ERR_INVALID_INPUT)
    (asserts! (> expiry-date stacks-block-height) ERR_INVALID_INPUT)
    
    (map-set certifications certification-id {
      garment-id: garment-id,
      certification-type: certification-type,
      issuing-authority: issuing-authority,
      issue-date: stacks-block-height,
      expiry-date: expiry-date,
      certification-number: certification-number,
      is-valid: true
    })
    
    (append-certification-to-garment garment-id certification-id)
    (ok certification-id)
  )
)

;; Transfer Garment Ownership
(define-public (transfer-garment-ownership (garment-id uint) (new-owner principal) (transfer-type (string-ascii 30)))
  (let (
    (garment-data (unwrap! (map-get? garments garment-id) ERR_GARMENT_NOT_FOUND))
    (current-transfer-count (default-to u0 (map-get? garment-transfer-count garment-id)))
  )
    (asserts! (var-get contract-initialized) ERR_NOT_INITIALIZED)
    (asserts! (is-eq tx-sender (get current-owner garment-data)) ERR_NOT_AUTHORIZED)
    (asserts! (not (is-eq tx-sender new-owner)) ERR_INVALID_TRANSFER)
    
    (map-set garments garment-id (merge garment-data { current-owner: new-owner }))
    
    (map-set transfer-history 
      { garment-id: garment-id, transfer-index: current-transfer-count }
      {
        from: tx-sender,
        to: new-owner,
        transfer-date: stacks-block-height,
        transfer-type: transfer-type
      }
    )
    
    (map-set garment-transfer-count garment-id (+ current-transfer-count u1))
    (ok true)
  )
)

;; Update Manufacturer Reputation
(define-public (update-manufacturer-reputation (manufacturer principal) (new-score uint))
  (let (
    (manufacturer-data (unwrap! (map-get? manufacturers manufacturer) ERR_MANUFACTURER_NOT_FOUND))
  )
    (asserts! (var-get contract-initialized) ERR_NOT_INITIALIZED)
    (asserts! (is-contract-admin tx-sender) ERR_NOT_AUTHORIZED)
    (asserts! (<= new-score u100) ERR_INVALID_INPUT)
    (ok (map-set manufacturers manufacturer (merge manufacturer-data { reputation-score: new-score })))
  )
)

;; Revoke Certification
(define-public (revoke-certification (certification-id uint))
  (let (
    (certification-data (unwrap! (map-get? certifications certification-id) ERR_CERTIFICATION_EXPIRED))
  )
    (asserts! (var-get contract-initialized) ERR_NOT_INITIALIZED)
    (asserts! (is-contract-admin tx-sender) ERR_NOT_AUTHORIZED)
    (ok (map-set certifications certification-id (merge certification-data { is-valid: false })))
  )
)

;; Read-Only Functions

;; Verify Garment
(define-read-only (verify-garment (garment-id uint))
  (ok (map-get? garments garment-id))
)

;; Get Garment Details
(define-read-only (get-garment-details (garment-id uint))
  (ok (map-get? garments garment-id))
)

;; Get Manufacturer Info
(define-read-only (get-manufacturer-info (manufacturer principal))
  (ok (map-get? manufacturers manufacturer))
)

;; Get Supply Chain Checkpoint
(define-read-only (get-checkpoint-details (checkpoint-id uint))
  (ok (map-get? supply-chain-checkpoints checkpoint-id))
)

;; Get Certification Details
(define-read-only (get-certification-details (certification-id uint))
  (ok (map-get? certifications certification-id))
)

;; Check Certification Validity
(define-read-only (check-certification-validity (certification-id uint))
  (match (map-get? certifications certification-id)
    certification-data 
      (ok {
        is-valid: (and 
          (get is-valid certification-data)
          (> (get expiry-date certification-data) stacks-block-height)
        ),
        expiry-date: (get expiry-date certification-data)
      })
    (err ERR_CERTIFICATION_EXPIRED)
  )
)

;; Get Garment Checkpoint IDs
(define-read-only (get-garment-checkpoints (garment-id uint))
  (ok (map-get? garment-checkpoint-ids garment-id))
)

;; Get Garment Certification IDs
(define-read-only (get-garment-certifications (garment-id uint))
  (ok (map-get? garment-certification-ids garment-id))
)

;; Get Transfer History
(define-read-only (get-transfer-record (garment-id uint) (transfer-index uint))
  (ok (map-get? transfer-history { garment-id: garment-id, transfer-index: transfer-index }))
)

;; Get Total Transfers
(define-read-only (get-transfer-count (garment-id uint))
  (ok (default-to u0 (map-get? garment-transfer-count garment-id)))
)

;; Get Contract Admin
(define-read-only (get-contract-admin)
  (ok (var-get contract-admin))
)

;; Check if Manufacturer is Active
(define-read-only (is-manufacturer-registered (manufacturer principal))
  (ok (is-some (map-get? manufacturers manufacturer)))
)

;; Get Current Garment Owner
(define-read-only (get-garment-owner (garment-id uint))
  (match (map-get? garments garment-id)
    garment-data (ok (some (get current-owner garment-data)))
    (ok none)
  )
)

;; Get Total Garments Count
(define-read-only (get-total-garments)
  (ok (var-get garment-id-nonce))
)

;; Get Total Checkpoints Count
(define-read-only (get-total-checkpoints)
  (ok (var-get checkpoint-id-nonce))
)

;; Get Total Certifications Count
(define-read-only (get-total-certifications)
  (ok (var-get certification-id-nonce))
)

;; Check Contract Initialization Status
(define-read-only (is-contract-initialized)
  (ok (var-get contract-initialized))
)

;; title: fashion-provenance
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

