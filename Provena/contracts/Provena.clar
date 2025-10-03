;; Provena - Digital Art Registry Smart Contract
;; Track digital artworks through their lifecycle with provenance and exhibition history

;; Define constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-state (err u103))
(define-constant err-already-exists (err u104))

;; Define artwork states
(define-constant state-minted u0)
(define-constant state-listed u1)
(define-constant state-on-exhibition u2)
(define-constant state-sold u3)
(define-constant state-disputed u4)

;; Define data structures
(define-map artworks
  { artwork-id: uint }
  {
    curator: principal,
    artist: principal,
    current-gallery: (string-ascii 100),
    exhibition-venue: (string-ascii 100),
    state: uint,
    minted-at: uint,
    modified-at: uint,
    description: (string-ascii 200),
    edition-size: uint,
    appraisal-value: uint
  }
)

(define-map provenance-record
  { artwork-id: uint, entry: uint }
  {
    event: (string-ascii 50),
    participant: principal,
    timestamp: uint,
    venue: (string-ascii 100),
    details: (string-ascii 200)
  }
)

(define-data-var next-artwork-id uint u1)
(define-data-var total-artworks uint u0)

;; Read-only functions
(define-read-only (get-artwork (artwork-id uint))
  (map-get? artworks { artwork-id: artwork-id })
)

(define-read-only (get-provenance (artwork-id uint) (entry uint))
  (map-get? provenance-record { artwork-id: artwork-id, entry: entry })
)

(define-read-only (get-total-artworks)
  (var-get total-artworks)
)

(define-read-only (get-next-artwork-id)
  (var-get next-artwork-id)
)

(define-read-only (is-valid-state (state uint))
  (or
    (is-eq state state-minted)
    (or
      (is-eq state state-listed)
      (or
        (is-eq state state-on-exhibition)
        (or
          (is-eq state state-sold)
          (is-eq state state-disputed)
        )
      )
    )
  )
)

;; Public functions
(define-public (mint-artwork 
  (description (string-ascii 200))
  (exhibition-venue (string-ascii 100))
  (current-gallery (string-ascii 100))
  (edition-size uint)
  (appraisal-value uint))
  (let 
    (
      (artwork-id (var-get next-artwork-id))
      (current-time stacks-block-height)
    )
    (asserts! (> (len description) u0) err-not-found)
    (asserts! (> (len exhibition-venue) u0) err-not-found)
    (asserts! (> edition-size u0) err-not-found)
    
    ;; Mint the artwork
    (map-set artworks
      { artwork-id: artwork-id }
      {
        curator: tx-sender,
        artist: tx-sender,
        current-gallery: current-gallery,
        exhibition-venue: exhibition-venue,
        state: state-minted,
        minted-at: current-time,
        modified-at: current-time,
        description: description,
        edition-size: edition-size,
        appraisal-value: appraisal-value
      }
    )
    
    ;; Add to provenance
    (map-set provenance-record
      { artwork-id: artwork-id, entry: u0 }
      {
        event: "MINTED",
        participant: tx-sender,
        timestamp: current-time,
        venue: current-gallery,
        details: "Artwork minted"
      }
    )
    
    ;; Update counters
    (var-set next-artwork-id (+ artwork-id u1))
    (var-set total-artworks (+ (var-get total-artworks) u1))
    
    (ok artwork-id)
  )
)

(define-public (update-artwork-state 
  (artwork-id uint)
  (new-state uint)
  (new-venue (string-ascii 100))
  (details (string-ascii 200)))
  (let 
    (
      (artwork-data (unwrap! (map-get? artworks { artwork-id: artwork-id }) err-not-found))
      (current-time stacks-block-height)
      (provenance-entry (get-provenance-entry artwork-id))
    )
    (asserts! (is-valid-state new-state) err-invalid-state)
    (asserts! (is-eq (get curator artwork-data) tx-sender) err-unauthorized)
    
    ;; Update artwork
    (map-set artworks
      { artwork-id: artwork-id }
      (merge artwork-data {
        state: new-state,
        current-gallery: new-venue,
        modified-at: current-time
      })
    )
    
    ;; Add to provenance
    (map-set provenance-record
      { artwork-id: artwork-id, entry: provenance-entry }
      {
        event: (state-to-string new-state),
        participant: tx-sender,
        timestamp: current-time,
        venue: new-venue,
        details: details
      }
    )
    
    (ok true)
  )
)

(define-public (transfer-artwork (artwork-id uint) (new-curator principal))
  (let 
    (
      (artwork-data (unwrap! (map-get? artworks { artwork-id: artwork-id }) err-not-found))
      (current-time stacks-block-height)
      (provenance-entry (get-provenance-entry artwork-id))
    )
    (asserts! (is-eq (get curator artwork-data) tx-sender) err-unauthorized)
    
    ;; Transfer curatorship
    (map-set artworks
      { artwork-id: artwork-id }
      (merge artwork-data {
        curator: new-curator,
        modified-at: current-time
      })
    )
    
    ;; Add to provenance
    (map-set provenance-record
      { artwork-id: artwork-id, entry: provenance-entry }
      {
        event: "TRANSFERRED",
        participant: tx-sender,
        timestamp: current-time,
        venue: (get current-gallery artwork-data),
        details: "Curatorship transferred"
      }
    )
    
    (ok true)
  )
)

(define-public (mark-artwork-disputed (artwork-id uint) (dispute-details (string-ascii 200)))
  (let 
    (
      (artwork-data (unwrap! (map-get? artworks { artwork-id: artwork-id }) err-not-found))
      (current-time stacks-block-height)
      (provenance-entry (get-provenance-entry artwork-id))
    )
    (asserts! (is-eq (get curator artwork-data) tx-sender) err-unauthorized)
    
    ;; Mark as disputed
    (map-set artworks
      { artwork-id: artwork-id }
      (merge artwork-data {
        state: state-disputed,
        modified-at: current-time
      })
    )
    
    ;; Add to provenance
    (map-set provenance-record
      { artwork-id: artwork-id, entry: provenance-entry }
      {
        event: "DISPUTED",
        participant: tx-sender,
        timestamp: current-time,
        venue: (get current-gallery artwork-data),
        details: dispute-details
      }
    )
    
    (ok true)
  )
)

;; Private functions
(define-private (get-provenance-entry (artwork-id uint))
  (let ((entry u0))
    (+ entry u1)
  )
)

(define-private (state-to-string (state uint))
  (if (is-eq state state-minted)
    "MINTED"
    (if (is-eq state state-listed)
      "LISTED"
      (if (is-eq state state-on-exhibition)
        "ON_EXHIBITION"
        (if (is-eq state state-sold)
          "SOLD"
          "DISPUTED"
        )
      )
    )
  )
)

;; Initialize contract
(begin
  (var-set next-artwork-id u1)
  (var-set total-artworks u0)
)