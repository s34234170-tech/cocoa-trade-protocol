;; Cocoa Trade Protocol - Fair-Trade Supply Chain Management
;; Tracks cocoa batches from farm to market with compliance verification and automated farmer payments

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-data (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-invalid-status (err u106))
(define-constant err-not-certified (err u107))
(define-constant err-payment-failed (err u108))
(define-constant err-batch-locked (err u109))
(define-constant err-invalid-quality (err u110))

;; Batch status codes
(define-constant status-harvested u1)
(define-constant status-inspected u2)
(define-constant status-certified u3)
(define-constant status-processing u4)
(define-constant status-ready u5)
(define-constant status-shipped u6)
(define-constant status-delivered u7)

;; Minimum quality score for certification (out of 100)
(define-constant min-quality-score u70)

;; Data Variables
(define-data-var batch-counter uint u0)
(define-data-var farmer-counter uint u0)
(define-data-var inspector-counter uint u0)
(define-data-var total-payments uint u0)
(define-data-var base-price-per-kg uint u5000000) ;; 5 STX per kg base price

;; Data Maps

;; Farmer registry with certification status
(define-map farmers
  principal
  {
    farmer-id: uint,
    name: (string-ascii 100),
    location: (string-ascii 200),
    registration-date: uint,
    certified: bool,
    total-batches: uint,
    total-earnings: uint,
    active: bool
  }
)

;; Inspector registry for compliance verification
(define-map inspectors
  principal
  {
    inspector-id: uint,
    name: (string-ascii 100),
    certification-body: (string-ascii 100),
    active: bool,
    total-inspections: uint
  }
)

;; Cocoa batch tracking
(define-map batches
  uint
  {
    batch-id: uint,
    farmer: principal,
    weight-kg: uint,
    harvest-date: uint,
    origin-location: (string-ascii 200),
    status: uint,
    quality-score: uint,
    certified: bool,
    inspector: (optional principal),
    inspection-date: (optional uint),
    payment-released: bool,
    payment-amount: uint,
    current-holder: principal,
    destination: (optional (string-ascii 200)),
    notes: (string-ascii 500)
  }
)

;; Compliance certificates for batches
(define-map compliance-records
  uint
  {
    batch-id: uint,
    inspector: principal,
    inspection-date: uint,
    quality-score: uint,
    organic-certified: bool,
    fair-trade-certified: bool,
    labor-compliance: bool,
    environmental-score: uint,
    notes: (string-ascii 500),
    valid-until: uint
  }
)

;; Payment history ledger
(define-map payment-records
  { batch-id: uint, payment-index: uint }
  {
    farmer: principal,
    amount: uint,
    payment-date: uint,
    batch-weight: uint,
    quality-score: uint
  }
)

;; Batch transfer history
(define-map transfer-history
  { batch-id: uint, transfer-index: uint }
  {
    from: principal,
    to: principal,
    transfer-date: uint,
    location: (string-ascii 200)
  }
)

;; Track transfer count per batch
(define-map batch-transfer-count
  uint
  uint
)

;; Track payment count per batch
(define-map batch-payment-count
  uint
  uint
)

;; Read-only functions

(define-read-only (get-farmer (farmer-principal principal))
  (map-get? farmers farmer-principal)
)

(define-read-only (get-inspector (inspector-principal principal))
  (map-get? inspectors inspector-principal)
)

(define-read-only (get-batch (batch-id uint))
  (map-get? batches batch-id)
)

(define-read-only (get-compliance-record (batch-id uint))
  (map-get? compliance-records batch-id)
)

(define-read-only (get-payment-record (batch-id uint) (payment-index uint))
  (map-get? payment-records { batch-id: batch-id, payment-index: payment-index })
)

(define-read-only (get-transfer-record (batch-id uint) (transfer-index uint))
  (map-get? transfer-history { batch-id: batch-id, transfer-index: transfer-index })
)

(define-read-only (get-batch-counter)
  (ok (var-get batch-counter))
)

(define-read-only (get-farmer-counter)
  (ok (var-get farmer-counter))
)

(define-read-only (get-total-payments)
  (ok (var-get total-payments))
)

(define-read-only (get-base-price)
  (ok (var-get base-price-per-kg))
)

(define-read-only (calculate-payment (weight-kg uint) (quality-score uint))
  (let
    (
      (base-price (var-get base-price-per-kg))
      (base-amount (* weight-kg base-price))
      (quality-multiplier (if (>= quality-score u90)
                            u150
                            (if (>= quality-score u80)
                              u125
                              (if (>= quality-score u70)
                                u100
                                u80))))
      (final-amount (/ (* base-amount quality-multiplier) u100))
    )
    (ok final-amount)
  )
)

(define-read-only (is-farmer-registered (farmer-principal principal))
  (is-some (map-get? farmers farmer-principal))
)

(define-read-only (is-inspector-authorized (inspector-principal principal))
  (match (map-get? inspectors inspector-principal)
    inspector (ok (get active inspector))
    (ok false)
  )
)

(define-read-only (get-batch-transfer-count (batch-id uint))
  (ok (default-to u0 (map-get? batch-transfer-count batch-id)))
)

;; Public functions

;; Register a new farmer
(define-public (register-farmer (name (string-ascii 100)) (location (string-ascii 200)))
  (let
    (
      (farmer-id (+ (var-get farmer-counter) u1))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (is-some (map-get? farmers tx-sender))) err-already-exists)
    (asserts! (> (len name) u0) err-invalid-data)
    (asserts! (> (len location) u0) err-invalid-data)
    
    (map-set farmers tx-sender
      {
        farmer-id: farmer-id,
        name: name,
        location: location,
        registration-date: current-block,
        certified: false,
        total-batches: u0,
        total-earnings: u0,
        active: true
      }
    )
    (var-set farmer-counter farmer-id)
    (ok farmer-id)
  )
)

;; Register a new inspector
(define-public (register-inspector (inspector-principal principal) (name (string-ascii 100)) (cert-body (string-ascii 100)))
  (let
    (
      (inspector-id (+ (var-get inspector-counter) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (is-some (map-get? inspectors inspector-principal))) err-already-exists)
    (asserts! (> (len name) u0) err-invalid-data)
    
    (map-set inspectors inspector-principal
      {
        inspector-id: inspector-id,
        name: name,
        certification-body: cert-body,
        active: true,
        total-inspections: u0
      }
    )
    (var-set inspector-counter inspector-id)
    (ok inspector-id)
  )
)

;; Create a new cocoa batch
(define-public (create-batch (weight-kg uint) (origin (string-ascii 200)) (notes (string-ascii 500)))
  (let
    (
      (batch-id (+ (var-get batch-counter) u1))
      (farmer-data (unwrap! (map-get? farmers tx-sender) err-unauthorized))
      (current-block stacks-block-height)
    )
    (asserts! (get active farmer-data) err-unauthorized)
    (asserts! (> weight-kg u0) err-invalid-data)
    (asserts! (> (len origin) u0) err-invalid-data)
    
    (map-set batches batch-id
      {
        batch-id: batch-id,
        farmer: tx-sender,
        weight-kg: weight-kg,
        harvest-date: current-block,
        origin-location: origin,
        status: status-harvested,
        quality-score: u0,
        certified: false,
        inspector: none,
        inspection-date: none,
        payment-released: false,
        payment-amount: u0,
        current-holder: tx-sender,
        destination: none,
        notes: notes
      }
    )
    
    (map-set farmers tx-sender
      (merge farmer-data { total-batches: (+ (get total-batches farmer-data) u1) })
    )
    
    (var-set batch-counter batch-id)
    (ok batch-id)
  )
)

;; Submit compliance inspection
(define-public (submit-inspection 
  (batch-id uint)
  (quality-score uint)
  (organic bool)
  (fair-trade bool)
  (labor-compliant bool)
  (env-score uint)
  (inspection-notes (string-ascii 500))
  (valid-days uint))
  (let
    (
      (inspector-data (unwrap! (map-get? inspectors tx-sender) err-unauthorized))
      (batch-data (unwrap! (map-get? batches batch-id) err-not-found))
      (current-block stacks-block-height)
      (valid-until (+ current-block valid-days))
      (is-certified (and 
                      (>= quality-score min-quality-score)
                      fair-trade
                      labor-compliant))
    )
    (asserts! (get active inspector-data) err-unauthorized)
    (asserts! (<= quality-score u100) err-invalid-quality)
    (asserts! (<= env-score u100) err-invalid-quality)
    (asserts! (is-eq (get status batch-data) status-harvested) err-invalid-status)
    
    (map-set compliance-records batch-id
      {
        batch-id: batch-id,
        inspector: tx-sender,
        inspection-date: current-block,
        quality-score: quality-score,
        organic-certified: organic,
        fair-trade-certified: fair-trade,
        labor-compliance: labor-compliant,
        environmental-score: env-score,
        notes: inspection-notes,
        valid-until: valid-until
      }
    )
    
    (map-set batches batch-id
      (merge batch-data {
        status: (if is-certified status-certified status-inspected),
        quality-score: quality-score,
        certified: is-certified,
        inspector: (some tx-sender),
        inspection-date: (some current-block)
      })
    )
    
    (map-set inspectors tx-sender
      (merge inspector-data { total-inspections: (+ (get total-inspections inspector-data) u1) })
    )
    
    (ok is-certified)
  )
)

;; Update batch status
(define-public (update-batch-status (batch-id uint) (new-status uint) (destination-info (optional (string-ascii 200))))
  (let
    (
      (batch-data (unwrap! (map-get? batches batch-id) err-not-found))
    )
    (asserts! (or 
                (is-eq tx-sender (get current-holder batch-data))
                (is-eq tx-sender contract-owner)) err-unauthorized)
    (asserts! (and (>= new-status status-harvested) (<= new-status status-delivered)) err-invalid-status)
    (asserts! (>= new-status (get status batch-data)) err-invalid-status)
    
    (map-set batches batch-id
      (merge batch-data {
        status: new-status,
        destination: destination-info
      })
    )
    (ok true)
  )
)

;; Transfer batch custody
(define-public (transfer-batch (batch-id uint) (new-holder principal) (transfer-location (string-ascii 200)))
  (let
    (
      (batch-data (unwrap! (map-get? batches batch-id) err-not-found))
      (current-block stacks-block-height)
      (transfer-count (default-to u0 (map-get? batch-transfer-count batch-id)))
      (new-transfer-index (+ transfer-count u1))
    )
    (asserts! (is-eq tx-sender (get current-holder batch-data)) err-unauthorized)
    (asserts! (not (is-eq tx-sender new-holder)) err-invalid-data)
    
    (map-set transfer-history
      { batch-id: batch-id, transfer-index: new-transfer-index }
      {
        from: tx-sender,
        to: new-holder,
        transfer-date: current-block,
        location: transfer-location
      }
    )
    
    (map-set batch-transfer-count batch-id new-transfer-index)
    
    (map-set batches batch-id
      (merge batch-data { current-holder: new-holder })
    )
    (ok new-transfer-index)
  )
)

;; Release payment to farmer
(define-public (release-payment (batch-id uint))
  (let
    (
      (batch-data (unwrap! (map-get? batches batch-id) err-not-found))
      (farmer-data (unwrap! (map-get? farmers (get farmer batch-data)) err-not-found))
      (payment-amount-result (unwrap! (calculate-payment (get weight-kg batch-data) (get quality-score batch-data)) err-invalid-data))
      (current-block stacks-block-height)
      (payment-count (default-to u0 (map-get? batch-payment-count batch-id)))
      (new-payment-index (+ payment-count u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get certified batch-data) err-not-certified)
    (asserts! (not (get payment-released batch-data)) err-already-exists)
    (asserts! (>= (get status batch-data) status-ready) err-invalid-status)
    
    (map-set payment-records
      { batch-id: batch-id, payment-index: new-payment-index }
      {
        farmer: (get farmer batch-data),
        amount: payment-amount-result,
        payment-date: current-block,
        batch-weight: (get weight-kg batch-data),
        quality-score: (get quality-score batch-data)
      }
    )
    
    (map-set batch-payment-count batch-id new-payment-index)
    
    (map-set batches batch-id
      (merge batch-data {
        payment-released: true,
        payment-amount: payment-amount-result
      })
    )
    
    (map-set farmers (get farmer batch-data)
      (merge farmer-data {
        total-earnings: (+ (get total-earnings farmer-data) payment-amount-result)
      })
    )
    
    (var-set total-payments (+ (var-get total-payments) payment-amount-result))
    (ok payment-amount-result)
  )
)

;; Update base price per kg
(define-public (update-base-price (new-price uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-price u0) err-invalid-data)
    (var-set base-price-per-kg new-price)
    (ok true)
  )
)

;; Certify a farmer
(define-public (certify-farmer (farmer-principal principal))
  (let
    (
      (farmer-data (unwrap! (map-get? farmers farmer-principal) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set farmers farmer-principal
      (merge farmer-data { certified: true })
    )
    (ok true)
  )
)

;; Deactivate farmer
(define-public (deactivate-farmer (farmer-principal principal))
  (let
    (
      (farmer-data (unwrap! (map-get? farmers farmer-principal) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set farmers farmer-principal
      (merge farmer-data { active: false })
    )
    (ok true)
  )
)

;; Deactivate inspector
(define-public (deactivate-inspector (inspector-principal principal))
  (let
    (
      (inspector-data (unwrap! (map-get? inspectors inspector-principal) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set inspectors inspector-principal
      (merge inspector-data { active: false })
    )
    (ok true)
  )
)

;; title: cocoa-supply-chain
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

