;; NFT Creative Portfolios Contract
;; A system for artists to prove authenticity and ownership of digital portfolios

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-authorized (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-params (err u103))
(define-constant err-not-owner (err u104))
(define-constant err-piece-burned (err u105))
(define-constant err-invalid-string (err u106))

;; Data Variables
(define-data-var piece-id-counter uint u0)
(define-data-var total-pieces-minted uint u0)
(define-data-var total-pieces-burned uint u0)
(define-data-var platform-fee-percentage uint u250) ;; 2.5% in basis points

;; Data Maps

;; Core portfolio piece data
(define-map portfolio-pieces
  { piece-id: uint }
  {
    creator: principal,
    owner: principal,
    title: (string-ascii 100),
    description: (string-utf8 500),
    medium: (string-ascii 50),
    creation-timestamp: uint,
    mint-timestamp: uint,
    artwork-uri: (string-ascii 256),
    thumbnail-uri: (string-ascii 256),
    is-visible: bool,
    is-burned: bool,
    edition-number: uint,
    edition-total: uint
  }
)

;; Extended metadata
(define-map piece-metadata
  { piece-id: uint }
  {
    tags: (list 10 (string-ascii 30)),
    dimensions: (string-ascii 50),
    file-format: (string-ascii 20),
    color-palette: (string-ascii 100),
    software-used: (string-ascii 100)
  }
)

;; Ownership tracking
(define-map owner-pieces
  { owner: principal, piece-id: uint }
  { owned: bool }
)

;; Creator tracking
(define-map creator-pieces
  { creator: principal, piece-id: uint }
  { created: bool }
)

;; Transfer history
(define-map transfer-history
  { piece-id: uint, transfer-index: uint }
  {
    from: principal,
    to: principal,
    timestamp: uint,
    block-height: uint
  }
)

(define-map piece-transfer-count
  { piece-id: uint }
  { count: uint }
)

;; Creator statistics
(define-map creator-stats
  { creator: principal }
  {
    total-created: uint,
    total-owned: uint,
    first-mint-timestamp: uint,
    last-mint-timestamp: uint
  }
)

;; Piece verification data
(define-map verification-data
  { piece-id: uint }
  {
    verified: bool,
    verification-timestamp: uint,
    authenticity-hash: (buff 32)
  }
)

;; Private Functions

(define-private (increment-piece-id)
  (let ((current-id (var-get piece-id-counter)))
    (var-set piece-id-counter (+ current-id u1))
    current-id
  )
)

(define-private (update-creator-stats (creator principal) (is-new-mint bool))
  (let (
    (current-stats (default-to 
      { total-created: u0, total-owned: u0, first-mint-timestamp: u0, last-mint-timestamp: u0 }
      (map-get? creator-stats { creator: creator })
    ))
    (current-time stacks-block-height)
  )
    (map-set creator-stats
      { creator: creator }
      {
        total-created: (if is-new-mint (+ (get total-created current-stats) u1) (get total-created current-stats)),
        total-owned: (+ (get total-owned current-stats) u1),
        first-mint-timestamp: (if (is-eq (get first-mint-timestamp current-stats) u0) current-time (get first-mint-timestamp current-stats)),
        last-mint-timestamp: current-time
      }
    )
  )
)

(define-private (record-transfer (piece-id uint) (from principal) (to principal))
  (let (
    (transfer-count (default-to { count: u0 } (map-get? piece-transfer-count { piece-id: piece-id })))
    (new-count (+ (get count transfer-count) u1))
    (current-time stacks-block-height)
  )
    (map-set piece-transfer-count { piece-id: piece-id } { count: new-count })
    (map-set transfer-history
      { piece-id: piece-id, transfer-index: new-count }
      {
        from: from,
        to: to,
        timestamp: current-time,
        block-height: stacks-block-height
      }
    )
  )
)

;; Read-only Functions

(define-read-only (get-piece-details (piece-id uint))
  (ok (map-get? portfolio-pieces { piece-id: piece-id }))
)

(define-read-only (get-piece-metadata (piece-id uint))
  (ok (map-get? piece-metadata { piece-id: piece-id }))
)

(define-read-only (get-piece-owner (piece-id uint))
  (match (map-get? portfolio-pieces { piece-id: piece-id })
    piece (ok (get owner piece))
    (err err-not-found)
  )
)

(define-read-only (check-ownership (piece-id uint) (account principal))
  (match (map-get? portfolio-pieces { piece-id: piece-id })
    piece (ok (is-eq (get owner piece) account))
    (err err-not-found)
  )
)

(define-read-only (verify-authenticity (piece-id uint))
  (match (map-get? portfolio-pieces { piece-id: piece-id })
    piece (ok {
      creator: (get creator piece),
      creation-timestamp: (get creation-timestamp piece),
      mint-timestamp: (get mint-timestamp piece),
      is-burned: (get is-burned piece),
      verification: (map-get? verification-data { piece-id: piece-id })
    })
    (err err-not-found)
  )
)

(define-read-only (get-creator-stats (creator principal))
  (ok (map-get? creator-stats { creator: creator }))
)

(define-read-only (get-total-supply)
  (ok (- (var-get total-pieces-minted) (var-get total-pieces-burned)))
)

(define-read-only (get-total-minted)
  (ok (var-get total-pieces-minted))
)

(define-read-only (get-transfer-history (piece-id uint) (transfer-index uint))
  (ok (map-get? transfer-history { piece-id: piece-id, transfer-index: transfer-index }))
)

(define-read-only (get-transfer-count (piece-id uint))
  (match (map-get? piece-transfer-count { piece-id: piece-id })
    count-data (ok (get count count-data))
    (ok u0)
  )
)

(define-read-only (is-piece-owned-by (owner principal) (piece-id uint))
  (default-to false (get owned (map-get? owner-pieces { owner: owner, piece-id: piece-id })))
)

(define-read-only (is-piece-created-by (creator principal) (piece-id uint))
  (default-to false (get created (map-get? creator-pieces { creator: creator, piece-id: piece-id })))
)

;; Public Functions

(define-public (mint-portfolio-piece
  (title (string-ascii 100))
  (description (string-utf8 500))
  (medium (string-ascii 50))
  (creation-timestamp uint)
  (artwork-uri (string-ascii 256))
  (thumbnail-uri (string-ascii 256))
  (edition-number uint)
  (edition-total uint)
)
  (let (
    (new-piece-id (increment-piece-id))
    (current-time stacks-block-height)
  )
    (asserts! (> (len title) u0) err-invalid-params)
    (asserts! (> (len description) u0) err-invalid-params)
    (asserts! (> (len medium) u0) err-invalid-params)
    (asserts! (> (len artwork-uri) u0) err-invalid-params)
    (asserts! (or (is-eq edition-total u0) (<= edition-number edition-total)) err-invalid-params)
    
    (map-set portfolio-pieces
      { piece-id: new-piece-id }
      {
        creator: tx-sender,
        owner: tx-sender,
        title: title,
        description: description,
        medium: medium,
        creation-timestamp: creation-timestamp,
        mint-timestamp: current-time,
        artwork-uri: artwork-uri,
        thumbnail-uri: thumbnail-uri,
        is-visible: true,
        is-burned: false,
        edition-number: edition-number,
        edition-total: edition-total
      }
    )
    
    (map-set owner-pieces { owner: tx-sender, piece-id: new-piece-id } { owned: true })
    (map-set creator-pieces { creator: tx-sender, piece-id: new-piece-id } { created: true })
    
    (var-set total-pieces-minted (+ (var-get total-pieces-minted) u1))
    (update-creator-stats tx-sender true)
    
    (ok new-piece-id)
  )
)

(define-public (set-piece-metadata
  (piece-id uint)
  (tags (list 10 (string-ascii 30)))
  (dimensions (string-ascii 50))
  (file-format (string-ascii 20))
  (color-palette (string-ascii 100))
  (software-used (string-ascii 100))
)
  (let (
    (piece (unwrap! (map-get? portfolio-pieces { piece-id: piece-id }) err-not-found))
  )
    (asserts! (is-eq (get creator piece) tx-sender) err-not-authorized)
    (asserts! (not (get is-burned piece)) err-piece-burned)
    
    (map-set piece-metadata
      { piece-id: piece-id }
      {
        tags: tags,
        dimensions: dimensions,
        file-format: file-format,
        color-palette: color-palette,
        software-used: software-used
      }
    )
    (ok true)
  )
)

(define-public (transfer-piece (piece-id uint) (recipient principal))
  (let (
    (piece (unwrap! (map-get? portfolio-pieces { piece-id: piece-id }) err-not-found))
    (current-owner (get owner piece))
  )
    (asserts! (is-eq current-owner tx-sender) err-not-owner)
    (asserts! (not (get is-burned piece)) err-piece-burned)
    (asserts! (not (is-eq recipient tx-sender)) err-invalid-params)
    
    (map-set portfolio-pieces
      { piece-id: piece-id }
      (merge piece { owner: recipient })
    )
    
    (map-delete owner-pieces { owner: tx-sender, piece-id: piece-id })
    (map-set owner-pieces { owner: recipient, piece-id: piece-id } { owned: true })
    
    (record-transfer piece-id tx-sender recipient)
    
    (ok true)
  )
)

(define-public (update-piece-description (piece-id uint) (new-description (string-utf8 500)))
  (let (
    (piece (unwrap! (map-get? portfolio-pieces { piece-id: piece-id }) err-not-found))
  )
    (asserts! (is-eq (get owner piece) tx-sender) err-not-owner)
    (asserts! (not (get is-burned piece)) err-piece-burned)
    (asserts! (> (len new-description) u0) err-invalid-params)
    
    (map-set portfolio-pieces
      { piece-id: piece-id }
      (merge piece { description: new-description })
    )
    (ok true)
  )
)

(define-public (set-piece-visibility (piece-id uint) (visible bool))
  (let (
    (piece (unwrap! (map-get? portfolio-pieces { piece-id: piece-id }) err-not-found))
  )
    (asserts! (is-eq (get owner piece) tx-sender) err-not-owner)
    (asserts! (not (get is-burned piece)) err-piece-burned)
    
    (map-set portfolio-pieces
      { piece-id: piece-id }
      (merge piece { is-visible: visible })
    )
    (ok true)
  )
)

(define-public (burn-piece (piece-id uint))
  (let (
    (piece (unwrap! (map-get? portfolio-pieces { piece-id: piece-id }) err-not-found))
  )
    (asserts! (is-eq (get owner piece) tx-sender) err-not-owner)
    (asserts! (not (get is-burned piece)) err-piece-burned)
    
    (map-set portfolio-pieces
      { piece-id: piece-id }
      (merge piece { is-burned: true })
    )
    
    (map-delete owner-pieces { owner: tx-sender, piece-id: piece-id })
    (var-set total-pieces-burned (+ (var-get total-pieces-burned) u1))
    
    (ok true)
  )
)

(define-public (verify-piece (piece-id uint) (authenticity-hash (buff 32)))
  (let (
    (piece (unwrap! (map-get? portfolio-pieces { piece-id: piece-id }) err-not-found))
    (current-time stacks-block-height)
  )
    (asserts! (is-eq (get creator piece) tx-sender) err-not-authorized)
    (asserts! (not (get is-burned piece)) err-piece-burned)
    
    (map-set verification-data
      { piece-id: piece-id }
      {
        verified: true,
        verification-timestamp: current-time,
        authenticity-hash: authenticity-hash
      }
    )
    (ok true)
  )
)

(define-public (update-artwork-uri (piece-id uint) (new-uri (string-ascii 256)))
  (let (
    (piece (unwrap! (map-get? portfolio-pieces { piece-id: piece-id }) err-not-found))
  )
    (asserts! (is-eq (get creator piece) tx-sender) err-not-authorized)
    (asserts! (not (get is-burned piece)) err-piece-burned)
    (asserts! (> (len new-uri) u0) err-invalid-params)
    
    (map-set portfolio-pieces
      { piece-id: piece-id }
      (merge piece { artwork-uri: new-uri })
    )
    (ok true)
  )
)

(define-public (update-thumbnail-uri (piece-id uint) (new-uri (string-ascii 256)))
  (let (
    (piece (unwrap! (map-get? portfolio-pieces { piece-id: piece-id }) err-not-found))
  )
    (asserts! (is-eq (get creator piece) tx-sender) err-not-authorized)
    (asserts! (not (get is-burned piece)) err-piece-burned)
    (asserts! (> (len new-uri) u0) err-invalid-params)
    
    (map-set portfolio-pieces
      { piece-id: piece-id }
      (merge piece { thumbnail-uri: new-uri })
    )
    (ok true)
  )
)

;; title: creative-portfolio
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

