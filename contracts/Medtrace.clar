(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_MEDICINE_NOT_FOUND (err u101))
(define-constant ERR_INVALID_EXPIRY (err u102))
(define-constant ERR_ALREADY_EXISTS (err u103))
(define-constant ERR_INVALID_QUANTITY (err u104))
(define-constant ERR_PHARMACIST_NOT_FOUND (err u105))
(define-constant ERR_INVALID_BATCH (err u106))

(define-data-var contract-owner principal tx-sender)
(define-data-var medicine-counter uint u0)
(define-data-var alert-threshold-days uint u30)

(define-map pharmacists principal 
    {
        name: (string-ascii 50),
        license: (string-ascii 30),
        active: bool,
        registered-at: uint
    }
)

(define-map medicines uint 
    {
        name: (string-ascii 100),
        batch-id: (string-ascii 50),
        manufacturer: (string-ascii 100),
        expiry-date: uint,
        quantity: uint,
        unit: (string-ascii 20),
        category: (string-ascii 30),
        pharmacist: principal,
        created-at: uint,
        last-updated: uint
    }
)

(define-map medicine-alerts uint
    {
        medicine-id: uint,
        alert-type: (string-ascii 20),
        message: (string-ascii 200),
        created-at: uint,
        resolved: bool
    }
)

(define-map pharmacist-medicines principal (list 1000 uint))

(define-data-var alert-counter uint u0)

(define-public (register-pharmacist (name (string-ascii 50)) (license (string-ascii 30)))
    (let ((caller tx-sender))
        (asserts! (is-none (map-get? pharmacists caller)) ERR_ALREADY_EXISTS)
        (ok (map-set pharmacists caller {
            name: name,
            license: license,
            active: true,
            registered-at: stacks-block-height
        }))
    )
)

(define-public (add-medicine 
    (name (string-ascii 100))
    (batch-id (string-ascii 50))
    (manufacturer (string-ascii 100))
    (expiry-date uint)
    (quantity uint)
    (unit (string-ascii 20))
    (category (string-ascii 30)))
    (let (
        (caller tx-sender)
        (current-id (+ (var-get medicine-counter) u1))
        (current-block stacks-block-height)
    )
        (asserts! (is-some (map-get? pharmacists caller)) ERR_UNAUTHORIZED)
        (asserts! (> expiry-date current-block) ERR_INVALID_EXPIRY)
        (asserts! (> quantity u0) ERR_INVALID_QUANTITY)
        
        (var-set medicine-counter current-id)
        (map-set medicines current-id {
            name: name,
            batch-id: batch-id,
            manufacturer: manufacturer,
            expiry-date: expiry-date,
            quantity: quantity,
            unit: unit,
            category: category,
            pharmacist: caller,
            created-at: current-block,
            last-updated: current-block
        })
        
        (let ((current-medicines (default-to (list) (map-get? pharmacist-medicines caller))))
            (map-set pharmacist-medicines caller (unwrap-panic (as-max-len? (append current-medicines current-id) u1000)))
        )
        
        (let ((alert-result (check-expiry-alert current-id)))
            (ok current-id)
        )
    )
)

(define-public (update-medicine-quantity (medicine-id uint) (new-quantity uint))
    (let (
        (medicine (unwrap! (map-get? medicines medicine-id) ERR_MEDICINE_NOT_FOUND))
        (caller tx-sender)
    )
        (asserts! (is-eq caller (get pharmacist medicine)) ERR_UNAUTHORIZED)
        (asserts! (> new-quantity u0) ERR_INVALID_QUANTITY)
        
        (ok (map-set medicines medicine-id (merge medicine {
            quantity: new-quantity,
            last-updated: stacks-block-height
        })))
    )
)

(define-public (mark-medicine-expired (medicine-id uint))
    (let (
        (medicine (unwrap! (map-get? medicines medicine-id) ERR_MEDICINE_NOT_FOUND))
        (caller tx-sender)
    )
        (asserts! (is-eq caller (get pharmacist medicine)) ERR_UNAUTHORIZED)
        (asserts! (<= (get expiry-date medicine) stacks-block-height) ERR_INVALID_EXPIRY)
        
        (create-alert medicine-id "EXPIRED" "Medicine has expired and should be removed from inventory")
    )
)

(define-public (set-alert-threshold (days uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_UNAUTHORIZED)
        (var-set alert-threshold-days days)
        (ok true)
    )
)

(define-public (deactivate-pharmacist (pharmacist principal))
    (let ((pharmacist-data (unwrap! (map-get? pharmacists pharmacist) ERR_PHARMACIST_NOT_FOUND)))
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_UNAUTHORIZED)
        (ok (map-set pharmacists pharmacist (merge pharmacist-data { active: false })))
    )
)

(define-public (resolve-alert (alert-id uint))
    (let (
        (alert (unwrap! (map-get? medicine-alerts alert-id) ERR_MEDICINE_NOT_FOUND))
        (medicine (unwrap! (map-get? medicines (get medicine-id alert)) ERR_MEDICINE_NOT_FOUND))
    )
        (asserts! (is-eq tx-sender (get pharmacist medicine)) ERR_UNAUTHORIZED)
        (ok (map-set medicine-alerts alert-id (merge alert { resolved: true })))
    )
)

(define-private (check-expiry-alert (medicine-id uint))
    (let (
        (medicine (unwrap! (map-get? medicines medicine-id) ERR_MEDICINE_NOT_FOUND))
        (current-block stacks-block-height)
        (threshold-blocks (var-get alert-threshold-days))
        (expiry-block (get expiry-date medicine))
    )
        (if (<= (- expiry-block current-block) threshold-blocks)
            (create-alert medicine-id "EXPIRING_SOON" "Medicine will expire within threshold period")
            (ok true)
        )
    )
)

(define-private (create-alert (medicine-id uint) (alert-type (string-ascii 20)) (message (string-ascii 200)))
    (let ((alert-id (+ (var-get alert-counter) u1)))
        (var-set alert-counter alert-id)
        (ok (map-set medicine-alerts alert-id {
            medicine-id: medicine-id,
            alert-type: alert-type,
            message: message,
            created-at: stacks-block-height,
            resolved: false
        }))
    )
)

(define-read-only (get-medicine (medicine-id uint))
    (map-get? medicines medicine-id)
)

(define-read-only (get-pharmacist (pharmacist principal))
    (map-get? pharmacists pharmacist)
)

(define-read-only (get-alert (alert-id uint))
    (map-get? medicine-alerts alert-id)
)

(define-read-only (get-pharmacist-medicines (pharmacist principal))
    (map-get? pharmacist-medicines pharmacist)
)

(define-read-only (is-medicine-expired (medicine-id uint))
    (match (map-get? medicines medicine-id)
        medicine (<= (get expiry-date medicine) stacks-block-height)
        false
    )
)

(define-read-only (is-medicine-expiring-soon (medicine-id uint))
    (match (map-get? medicines medicine-id)
        medicine (let (
            (current-block stacks-block-height)
            (threshold-blocks (var-get alert-threshold-days))
            (expiry-block (get expiry-date medicine))
        )
            (and 
                (> expiry-block current-block)
                (<= (- expiry-block current-block) threshold-blocks)
            )
        )
        false
    )
)

(define-read-only (get-medicine-count)
    (var-get medicine-counter)
)

(define-read-only (get-alert-count)
    (var-get alert-counter)
)

(define-read-only (get-alert-threshold)
    (var-get alert-threshold-days)
)

(define-read-only (get-contract-owner)
    (var-get contract-owner)
)

(define-read-only (get-medicines-by-category (category (string-ascii 30)))
    (ok category)
)

(define-read-only (get-current-block)
    stacks-block-height
)
