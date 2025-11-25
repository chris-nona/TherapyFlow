;; title: TherapyFlow
;; version: 1.0.0
;; summary: IP registry for securing and tokenizing medical treatment and therapeutic method patents
;; description: This contract enables registration, management, and tokenization of medical treatment
;; and therapeutic method patents on the Stacks blockchain. Patent holders can register their IP,
;; transfer ownership, license rights, and tokenize their patents as NFTs.

;; traits
;;

;; token definitions
;; Define NFT for patent tokenization
(define-non-fungible-token therapy-patent uint)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-not-patent-owner (err u105))
(define-constant err-patent-suspended (err u106))
(define-constant err-already-licensed (err u107))

;; data vars
;;
(define-data-var patent-id-nonce uint u0)
(define-data-var registry-paused bool false)

;; data maps
;;
;; Patent registry storing patent details
(define-map patents
  { patent-id: uint }
  {
    owner: principal,
    title: (string-ascii 256),
    description: (string-utf8 1024),
    patent-number: (string-ascii 64),
    filing-date: uint,
    registration-block: uint,
    status: (string-ascii 20),
    ipfs-hash: (optional (string-ascii 64))
  }
)

;; Patent metadata for additional information
(define-map patent-metadata
  { patent-id: uint }
  {
    therapeutic-area: (string-ascii 128),
    inventors: (list 10 principal),
    jurisdiction: (string-ascii 64),
    expiration-date: uint
  }
)

;; License agreements for patents
(define-map licenses
  { patent-id: uint, licensee: principal }
  {
    license-type: (string-ascii 32),
    granted-at: uint,
    expires-at: uint,
    royalty-percentage: uint,
    active: bool
  }
)

;; Track patents owned by each principal
(define-map owner-patents
  { owner: principal, patent-id: uint }
  { active: bool }
)

;; public functions
;;

;; Register a new patent
(define-public (register-patent
    (title (string-ascii 256))
    (description (string-utf8 1024))
    (patent-number (string-ascii 64))
    (filing-date uint)
    (therapeutic-area (string-ascii 128))
    (inventors (list 10 principal))
    (jurisdiction (string-ascii 64))
    (expiration-date uint)
    (ipfs-hash (optional (string-ascii 64)))
  )
  (let
    (
      (new-patent-id (+ (var-get patent-id-nonce) u1))
    )
    ;; Validate registry is not paused
    (asserts! (not (var-get registry-paused)) err-unauthorized)

    ;; Validate input
    (asserts! (> (len title) u0) err-invalid-input)
    (asserts! (> (len patent-number) u0) err-invalid-input)
    (asserts! (> expiration-date stacks-block-height) err-invalid-input)

    ;; Store patent information
    (map-set patents
      { patent-id: new-patent-id }
      {
        owner: tx-sender,
        title: title,
        description: description,
        patent-number: patent-number,
        filing-date: filing-date,
        registration-block: stacks-block-height,
        status: "active",
        ipfs-hash: ipfs-hash
      }
    )

    ;; Store patent metadata
    (map-set patent-metadata
      { patent-id: new-patent-id }
      {
        therapeutic-area: therapeutic-area,
        inventors: inventors,
        jurisdiction: jurisdiction,
        expiration-date: expiration-date
      }
    )

    ;; Track ownership
    (map-set owner-patents
      { owner: tx-sender, patent-id: new-patent-id }
      { active: true }
    )

    ;; Mint NFT for the patent
    (try! (nft-mint? therapy-patent new-patent-id tx-sender))

    ;; Increment nonce
    (var-set patent-id-nonce new-patent-id)

    (ok new-patent-id)
  )
)

;; Transfer patent ownership
(define-public (transfer-patent (patent-id uint) (new-owner principal))
  (let
    (
      (patent (unwrap! (map-get? patents { patent-id: patent-id }) err-not-found))
      (current-owner (get owner patent))
    )
    ;; Verify caller is current owner
    (asserts! (is-eq tx-sender current-owner) err-not-patent-owner)

    ;; Verify patent is active
    (asserts! (is-eq (get status patent) "active") err-patent-suspended)

    ;; Transfer NFT
    (try! (nft-transfer? therapy-patent patent-id tx-sender new-owner))

    ;; Update patent owner
    (map-set patents
      { patent-id: patent-id }
      (merge patent { owner: new-owner })
    )

    ;; Update ownership tracking
    (map-set owner-patents
      { owner: current-owner, patent-id: patent-id }
      { active: false }
    )

    (map-set owner-patents
      { owner: new-owner, patent-id: patent-id }
      { active: true }
    )

    (ok true)
  )
)

;; Grant a license for a patent
(define-public (grant-license
    (patent-id uint)
    (licensee principal)
    (license-type (string-ascii 32))
    (expires-at uint)
    (royalty-percentage uint)
  )
  (let
    (
      (patent (unwrap! (map-get? patents { patent-id: patent-id }) err-not-found))
    )
    ;; Verify caller is patent owner
    (asserts! (is-eq tx-sender (get owner patent)) err-not-patent-owner)

    ;; Verify patent is active
    (asserts! (is-eq (get status patent) "active") err-patent-suspended)

    ;; Verify license doesn't already exist
    (asserts! (is-none (map-get? licenses { patent-id: patent-id, licensee: licensee })) err-already-licensed)

    ;; Validate inputs
    (asserts! (> expires-at stacks-block-height) err-invalid-input)
    (asserts! (<= royalty-percentage u100) err-invalid-input)

    ;; Create license
    (map-set licenses
      { patent-id: patent-id, licensee: licensee }
      {
        license-type: license-type,
        granted-at: stacks-block-height,
        expires-at: expires-at,
        royalty-percentage: royalty-percentage,
        active: true
      }
    )

    (ok true)
  )
)

;; Revoke a license
(define-public (revoke-license (patent-id uint) (licensee principal))
  (let
    (
      (patent (unwrap! (map-get? patents { patent-id: patent-id }) err-not-found))
      (license (unwrap! (map-get? licenses { patent-id: patent-id, licensee: licensee }) err-not-found))
    )
    ;; Verify caller is patent owner
    (asserts! (is-eq tx-sender (get owner patent)) err-not-patent-owner)

    ;; Deactivate license
    (map-set licenses
      { patent-id: patent-id, licensee: licensee }
      (merge license { active: false })
    )

    (ok true)
  )
)

;; Update patent status (suspend/reactivate)
(define-public (update-patent-status (patent-id uint) (new-status (string-ascii 20)))
  (let
    (
      (patent (unwrap! (map-get? patents { patent-id: patent-id }) err-not-found))
    )
    ;; Verify caller is patent owner
    (asserts! (is-eq tx-sender (get owner patent)) err-not-patent-owner)

    ;; Update status
    (map-set patents
      { patent-id: patent-id }
      (merge patent { status: new-status })
    )

    (ok true)
  )
)

;; Admin function to pause/unpause registry
(define-public (toggle-registry-pause)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set registry-paused (not (var-get registry-paused)))
    (ok (var-get registry-paused))
  )
)

;; read only functions
;;

;; Get patent details
(define-read-only (get-patent (patent-id uint))
  (map-get? patents { patent-id: patent-id })
)

;; Get patent metadata
(define-read-only (get-patent-metadata (patent-id uint))
  (map-get? patent-metadata { patent-id: patent-id })
)

;; Get license details
(define-read-only (get-license (patent-id uint) (licensee principal))
  (map-get? licenses { patent-id: patent-id, licensee: licensee })
)

;; Check if address owns a patent
(define-read-only (is-patent-owner (owner principal) (patent-id uint))
  (match (map-get? owner-patents { owner: owner, patent-id: patent-id })
    entry (get active entry)
    false
  )
)

;; Get current patent ID nonce
(define-read-only (get-patent-id-nonce)
  (ok (var-get patent-id-nonce))
)

;; Check if registry is paused
(define-read-only (is-registry-paused)
  (ok (var-get registry-paused))
)

;; Get patent owner
(define-read-only (get-patent-owner (patent-id uint))
  (ok (nft-get-owner? therapy-patent patent-id))
)

;; Verify license is active and valid
(define-read-only (is-license-valid (patent-id uint) (licensee principal))
  (match (map-get? licenses { patent-id: patent-id, licensee: licensee })
    license (and
              (get active license)
              (> (get expires-at license) stacks-block-height)
            )
    false
  )
)

;; private functions
;;
