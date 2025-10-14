;; Agricultural Commodity Trading Smart Contract
;; A robust platform for trading agricultural commodities with quality assurance

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-already-exists (err u105))
(define-constant err-expired (err u106))
(define-constant err-invalid-status (err u107))
(define-constant err-invalid-quality (err u108))
(define-constant err-invalid-input (err u109))
(define-constant err-overflow (err u110))

(define-constant max-days-valid u365)
(define-constant max-quantity u1000000000)
(define-constant max-price u1000000000000)

;; Data Variables
(define-data-var listing-nonce uint u0)
(define-data-var order-nonce uint u0)
(define-data-var platform-fee-percent uint u2)
(define-data-var min-quality-score uint u50)

;; Data Maps
(define-map commodities 
    { commodity-id: uint }
    {
        seller: principal,
        name: (string-ascii 50),
        quantity: uint,
        price-per-unit: uint,
        quality-score: uint,
        location: (string-ascii 100),
        harvest-date: uint,
        expiry-block: uint,
        status: (string-ascii 20),
        certified: bool
    }
)

(define-map orders
    { order-id: uint }
    {
        buyer: principal,
        commodity-id: uint,
        quantity: uint,
        total-price: uint,
        status: (string-ascii 20),
        created-at: uint
    }
)

(define-map user-balances principal uint)
(define-map seller-ratings principal { total-score: uint, rating-count: uint })
(define-map escrow { order-id: uint } { amount: uint, released: bool })
(define-map verified-sellers principal bool)

;; Private Functions
(define-private (calculate-fee (amount uint))
    (/ (* amount (var-get platform-fee-percent)) u100)
)

(define-private (is-valid-quality (score uint))
    (and (>= score (var-get min-quality-score)) (<= score u100))
)

(define-private (is-string-valid (str (string-ascii 50)))
    (> (len str) u0)
)

(define-private (is-location-valid (loc (string-ascii 100)))
    (> (len loc) u0)
)

(define-private (safe-add (a uint) (b uint))
    (let ((result (+ a b)))
        (asserts! (>= result a) err-overflow)
        (ok result)
    )
)

(define-private (safe-multiply (a uint) (b uint))
    (if (is-eq a u0)
        (ok u0)
        (let ((result (* a b)))
            (asserts! (>= (/ result a) b) err-overflow)
            (ok result)
        )
    )
)

;; Read-Only Functions
(define-read-only (get-commodity (commodity-id uint))
    (map-get? commodities { commodity-id: commodity-id })
)

(define-read-only (get-order (order-id uint))
    (map-get? orders { order-id: order-id })
)

(define-read-only (get-user-balance (user principal))
    (default-to u0 (map-get? user-balances user))
)

(define-read-only (get-seller-rating (seller principal))
    (default-to { total-score: u0, rating-count: u0 } 
        (map-get? seller-ratings seller))
)

(define-read-only (calculate-average-rating (seller principal))
    (let ((rating-data (get-seller-rating seller)))
        (if (> (get rating-count rating-data) u0)
            (/ (get total-score rating-data) (get rating-count rating-data))
            u0
        )
    )
)

(define-read-only (get-platform-fee)
    (var-get platform-fee-percent)
)

(define-read-only (is-seller-verified (seller principal))
    (default-to false (map-get? verified-sellers seller))
)

;; Public Functions
(define-public (deposit (amount uint))
    (let (
        (current-balance (get-user-balance tx-sender))
        (new-balance (unwrap! (safe-add current-balance amount) err-overflow))
    )
        (asserts! (> amount u0) err-invalid-amount)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (map-set user-balances tx-sender new-balance)
        (ok true)
    )
)

(define-public (withdraw (amount uint))
    (let ((current-balance (get-user-balance tx-sender)))
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (>= current-balance amount) err-insufficient-balance)
        (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
        (map-set user-balances tx-sender (- current-balance amount))
        (ok true)
    )
)

(define-public (list-commodity 
    (name (string-ascii 50))
    (quantity uint)
    (price-per-unit uint)
    (quality-score uint)
    (location (string-ascii 100))
    (harvest-date uint)
    (days-valid uint)
)
    (let (
        (new-id (+ (var-get listing-nonce) u1))
        (expiry-block-calc (unwrap! (safe-add block-height days-valid) err-overflow))
    )
        (asserts! (is-string-valid name) err-invalid-input)
        (asserts! (is-location-valid location) err-invalid-input)
        (asserts! (and (> quantity u0) (<= quantity max-quantity)) err-invalid-amount)
        (asserts! (and (> price-per-unit u0) (<= price-per-unit max-price)) err-invalid-amount)
        (asserts! (is-valid-quality quality-score) err-invalid-quality)
        (asserts! (<= days-valid max-days-valid) err-invalid-input)
        (asserts! (> harvest-date u0) err-invalid-input)
        (asserts! (<= harvest-date block-height) err-invalid-input)
        
        (map-set commodities 
            { commodity-id: new-id }
            {
                seller: tx-sender,
                name: name,
                quantity: quantity,
                price-per-unit: price-per-unit,
                quality-score: quality-score,
                location: location,
                harvest-date: harvest-date,
                expiry-block: expiry-block-calc,
                status: "available",
                certified: false
            }
        )
        (var-set listing-nonce new-id)
        (ok new-id)
    )
)

(define-public (certify-commodity (commodity-id uint))
    (let ((commodity (unwrap! (get-commodity commodity-id) err-not-found)))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-eq (get status commodity) "available") err-invalid-status)
        (map-set commodities 
            { commodity-id: commodity-id }
            (merge commodity { certified: true })
        )
        (ok true)
    )
)

(define-public (verify-seller (seller principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set verified-sellers seller true)
        (ok true)
    )
)

(define-public (create-order (commodity-id uint) (quantity uint))
    (let (
        (commodity (unwrap! (get-commodity commodity-id) err-not-found))
        (total-price (unwrap! (safe-multiply (get price-per-unit commodity) quantity) err-overflow))
        (buyer-balance (get-user-balance tx-sender))
        (new-order-id (+ (var-get order-nonce) u1))
        (remaining-qty (- (get quantity commodity) quantity))
    )
        (asserts! (> quantity u0) err-invalid-amount)
        (asserts! (<= block-height (get expiry-block commodity)) err-expired)
        (asserts! (is-eq (get status commodity) "available") err-invalid-status)
        (asserts! (<= quantity (get quantity commodity)) err-invalid-amount)
        (asserts! (>= buyer-balance total-price) err-insufficient-balance)
        
        (map-set user-balances tx-sender (- buyer-balance total-price))
        (map-set escrow { order-id: new-order-id } { amount: total-price, released: false })
        (map-set orders 
            { order-id: new-order-id }
            {
                buyer: tx-sender,
                commodity-id: commodity-id,
                quantity: quantity,
                total-price: total-price,
                status: "pending",
                created-at: block-height
            }
        )
        (map-set commodities 
            { commodity-id: commodity-id }
            (merge commodity { 
                quantity: remaining-qty,
                status: (if (is-eq remaining-qty u0) "sold" "available")
            })
        )
        (var-set order-nonce new-order-id)
        (ok new-order-id)
    )
)

(define-public (confirm-delivery (order-id uint))
    (let (
        (order (unwrap! (get-order order-id) err-not-found))
        (commodity (unwrap! (get-commodity (get commodity-id order)) err-not-found))
        (escrow-data (unwrap! (map-get? escrow { order-id: order-id }) err-not-found))
        (fee (calculate-fee (get amount escrow-data)))
        (seller-payment (- (get amount escrow-data) fee))
        (seller-balance (get-user-balance (get seller commodity)))
        (new-seller-balance (unwrap! (safe-add seller-balance seller-payment) err-overflow))
        (owner-balance (get-user-balance contract-owner))
        (new-owner-balance (unwrap! (safe-add owner-balance fee) err-overflow))
    )
        (asserts! (is-eq tx-sender (get buyer order)) err-unauthorized)
        (asserts! (is-eq (get status order) "pending") err-invalid-status)
        (asserts! (not (get released escrow-data)) err-invalid-status)
        
        (map-set user-balances (get seller commodity) new-seller-balance)
        (map-set user-balances contract-owner new-owner-balance)
        (map-set escrow { order-id: order-id } (merge escrow-data { released: true }))
        (map-set orders 
            { order-id: order-id }
            (merge order { status: "completed" })
        )
        (ok true)
    )
)

(define-public (rate-seller (seller principal) (rating uint))
    (let (
        (current-rating (get-seller-rating seller))
        (new-total-score (unwrap! (safe-add (get total-score current-rating) rating) err-overflow))
        (new-rating-count (unwrap! (safe-add (get rating-count current-rating) u1) err-overflow))
    )
        (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-amount)
        (asserts! (not (is-eq seller tx-sender)) err-invalid-input)
        (map-set seller-ratings 
            seller
            {
                total-score: new-total-score,
                rating-count: new-rating-count
            }
        )
        (ok true)
    )
)

(define-public (cancel-order (order-id uint))
    (let (
        (order (unwrap! (get-order order-id) err-not-found))
        (commodity (unwrap! (get-commodity (get commodity-id order)) err-not-found))
        (escrow-data (unwrap! (map-get? escrow { order-id: order-id }) err-not-found))
        (buyer-balance (get-user-balance (get buyer order)))
        (new-buyer-balance (unwrap! (safe-add buyer-balance (get amount escrow-data)) err-overflow))
        (new-commodity-qty (unwrap! (safe-add (get quantity commodity) (get quantity order)) err-overflow))
    )
        (asserts! (is-eq tx-sender (get buyer order)) err-unauthorized)
        (asserts! (is-eq (get status order) "pending") err-invalid-status)
        (asserts! (not (get released escrow-data)) err-invalid-status)
        
        (map-set user-balances (get buyer order) new-buyer-balance)
        (map-set escrow { order-id: order-id } (merge escrow-data { released: true }))
        (map-set orders { order-id: order-id } (merge order { status: "cancelled" }))
        (map-set commodities 
            { commodity-id: (get commodity-id order) }
            (merge commodity { 
                quantity: new-commodity-qty,
                status: "available"
            })
        )
        (ok true)
    )
)

(define-public (update-platform-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-fee u10) err-invalid-amount)
        (var-set platform-fee-percent new-fee)
        (ok true)
    )
)

(define-public (update-min-quality (new-min uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (and (>= new-min u1) (<= new-min u100)) err-invalid-amount)
        (var-set min-quality-score new-min)
        (ok true)
    )
)