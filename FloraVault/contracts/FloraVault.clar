;; FloraVault - ERC-721 equivalent NFT contract for Stacks blockchain
;; A botanical collection system with cultivation, growth, and garden trading

;; Define the NFT
(define-non-fungible-token flora-seed uint)

;; Constants
(define-constant prime-gardener tx-sender)
(define-constant err-gardener-only (err u100))
(define-constant err-not-seed-owner (err u101))
(define-constant err-seed-not-grown (err u102))
(define-constant err-vault-sealed (err u103))
(define-constant err-plot-full (err u104))
(define-constant err-grow-limit-exceeded (err u105))
(define-constant err-vault-dormant (err u106))
(define-constant err-invalid-yield (err u107))
(define-constant err-seed-exists (err u108))
(define-constant err-insufficient-soil (err u109))
(define-constant err-root-locked (err u110))

;; Data variables
(define-data-var last-seed-id uint u0)
(define-data-var vault-base-uri (string-ascii 256) "https://api.floravault.bio/seeds/")
(define-data-var vault-sealed bool false)
(define-data-var plot-limit uint u10000)
(define-data-var vault-active bool true)
(define-data-var yield-rate uint u500) ;; 5% = 500 basis points
(define-data-var soil-bank principal tx-sender)
(define-data-var soil-cost uint u0) ;; Price in microSTX

;; Data maps
(define-map seed-vault uint {
    genus: (string-ascii 64),
    zone: (string-ascii 256),
    climate: (string-ascii 256),
    attrs: (string-ascii 512)
})

(define-map plant-rights {owner: principal, planter: principal} bool)
(define-map seed-tenders uint principal)
(define-map owner-seed-count principal uint)
(define-map vault-growers principal bool)
(define-map seed-offer uint uint)
(define-map seed-root uint bool)

;; Private functions
(define-private (is-seed-owner (seed-id uint) (user principal))
    (is-eq user (unwrap! (nft-get-owner? flora-seed seed-id) false)))

(define-private (is-plant-allowed (owner principal) (planter principal))
    (default-to false (map-get? plant-rights {owner: owner, planter: planter})))

(define-private (is-seed-tender (seed-id uint) (user principal))
    (match (map-get? seed-tenders seed-id)
        tender (is-eq tender user)
        false))

(define-private (is-vault-grower (user principal))
    (default-to false (map-get? vault-growers user)))

(define-private (update-owner-seed-count (owner principal) (delta int))
    (let ((current-count (default-to u0 (map-get? owner-seed-count owner))))
        (if (> delta 0)
            (map-set owner-seed-count owner (+ current-count (to-uint delta)))
            (map-set owner-seed-count owner (if (>= current-count (to-uint (- delta))) 
                                                (- current-count (to-uint (- delta))) 
                                                u0)))))

(define-private (calculate-yield (offer uint))
    (/ (* offer (var-get yield-rate)) u10000))

(define-private (add-vault-grower-helper (user principal))
    (map-set vault-growers user true))

;; Read-only functions
(define-read-only (get-last-seed-id)
    (ok (var-get last-seed-id)))

(define-read-only (get-seed-uri (seed-id uint))
    (ok (concat (var-get vault-base-uri) "seed")))

(define-read-only (get-seed-owner (seed-id uint))
    (ok (nft-get-owner? flora-seed seed-id)))

(define-read-only (get-seed-vault (seed-id uint))
    (map-get? seed-vault seed-id))

(define-read-only (get-plot-limit)
    (ok (var-get plot-limit)))

(define-read-only (get-vault-base-uri)
    (ok (var-get vault-base-uri)))

(define-read-only (get-vault-status)
    (ok (var-get vault-active)))

(define-read-only (get-yield-info)
    (ok {rate: (var-get yield-rate), bank: (var-get soil-bank)}))

(define-read-only (get-soil-cost)
    (ok (var-get soil-cost)))

(define-read-only (seed-balance-of (owner principal))
    (ok (default-to u0 (map-get? owner-seed-count owner))))

(define-read-only (get-seed-tender (seed-id uint))
    (map-get? seed-tenders seed-id))

(define-read-only (is-plant-for-all (owner principal) (planter principal))
    (is-plant-allowed owner planter))

(define-read-only (total-seeds-grown)
    (ok (var-get last-seed-id)))

(define-read-only (get-seed-offer (seed-id uint))
    (map-get? seed-offer seed-id))

(define-read-only (is-seed-root-active (seed-id uint))
    (default-to false (map-get? seed-root seed-id)))

;; Public functions

;; Grow a new seed NFT (gardener only)
(define-public (grow-seed (recipient principal) (genus (string-ascii 64)) (zone (string-ascii 256)) (climate (string-ascii 256)) (attrs (string-ascii 512)))
    (let 
        (
            (seed-id (+ (var-get last-seed-id) u1))
            (grow-cost (var-get soil-cost))
        )
        (asserts! (is-eq tx-sender prime-gardener) err-gardener-only)
        (asserts! (var-get vault-active) err-vault-dormant)
        (asserts! (<= seed-id (var-get plot-limit)) err-plot-full)
        (if (> grow-cost u0)
            (try! (stx-transfer? grow-cost tx-sender (var-get soil-bank)))
            true)
        (try! (nft-mint? flora-seed seed-id recipient))
        (map-set seed-vault seed-id {
            genus: genus,
            zone: zone, 
            climate: climate,
            attrs: attrs
        })
        (update-owner-seed-count recipient 1)
        (var-set last-seed-id seed-id)
        (ok seed-id)))

;; Public seed growing (for vault growers or open vault)
(define-public (public-grow-seed (genus (string-ascii 64)) (zone (string-ascii 256)) (climate (string-ascii 256)) (attrs (string-ascii 512)))
    (let 
        (
            (seed-id (+ (var-get last-seed-id) u1))
            (grow-cost (var-get soil-cost))
        )
        (asserts! (var-get vault-active) err-vault-dormant)
        (asserts! (or (is-vault-grower tx-sender) (is-eq (var-get soil-cost) u0)) err-gardener-only)
        (asserts! (<= seed-id (var-get plot-limit)) err-plot-full)
        (if (> grow-cost u0)
            (try! (stx-transfer? grow-cost tx-sender (var-get soil-bank)))
            true)
        (try! (nft-mint? flora-seed seed-id tx-sender))
        (map-set seed-vault seed-id {
            genus: genus,
            zone: zone, 
            climate: climate,
            attrs: attrs
        })
        (update-owner-seed-count tx-sender 1)
        (var-set last-seed-id seed-id)
        (ok seed-id)))

;; Plant seed NFT (enhanced with root check)
(define-public (plant-seed (seed-id uint) (sender principal) (recipient principal))
    (begin
        (asserts! (var-get vault-active) err-vault-dormant)
        (asserts! (not (is-seed-root-active seed-id)) err-root-locked)
        (asserts! (or (is-seed-owner seed-id tx-sender) 
                     (is-plant-allowed sender tx-sender)
                     (is-seed-tender seed-id tx-sender))
                 err-not-seed-owner)
        (update-owner-seed-count sender -1)
        (update-owner-seed-count recipient 1)
        (map-delete seed-tenders seed-id)
        (nft-transfer? flora-seed seed-id sender recipient)))

;; Safe plant with note
(define-public (safe-plant-seed (seed-id uint) (sender principal) (recipient principal) (note (buff 34)))
    (begin
        (try! (plant-seed seed-id sender recipient))
        (print note)
        (ok true)))

;; Authorize specific seed
(define-public (authorize-seed-tender (seed-id uint) (delegate principal))
    (let ((owner (unwrap! (nft-get-owner? flora-seed seed-id) err-seed-not-grown)))
        (asserts! (is-eq tx-sender owner) err-not-seed-owner)
        (ok (map-set seed-tenders seed-id delegate))))

;; Set plant authorization
(define-public (set-plant-right (planter principal) (allowed bool))
    (ok (map-set plant-rights {owner: tx-sender, planter: planter} allowed)))

;; Compost seed
(define-public (compost-seed (seed-id uint))
    (let ((owner (unwrap! (nft-get-owner? flora-seed seed-id) err-seed-not-grown)))
        (asserts! (is-eq tx-sender owner) err-not-seed-owner)
        (asserts! (not (is-seed-root-active seed-id)) err-root-locked)
        (update-owner-seed-count owner -1)
        (map-delete seed-vault seed-id)
        (map-delete seed-tenders seed-id)
        (map-delete seed-offer seed-id)
        (map-delete seed-root seed-id)
        (nft-burn? flora-seed seed-id owner)))

;; Marketplace functions
(define-public (list-seed (seed-id uint) (price uint))
    (let ((owner (unwrap! (nft-get-owner? flora-seed seed-id) err-seed-not-grown)))
        (asserts! (is-eq tx-sender owner) err-not-seed-owner)
        (asserts! (> price u0) err-invalid-yield)
        (ok (map-set seed-offer seed-id price))))

(define-public (unlist-seed (seed-id uint))
    (let ((owner (unwrap! (nft-get-owner? flora-seed seed-id) err-seed-not-grown)))
        (asserts! (is-eq tx-sender owner) err-not-seed-owner)
        (ok (map-delete seed-offer seed-id))))

(define-public (buy-seed (seed-id uint))
    (let 
        (
            (owner (unwrap! (nft-get-owner? flora-seed seed-id) err-seed-not-grown))
            (sale-price (unwrap! (map-get? seed-offer seed-id) err-seed-not-grown))
            (platform-yield (calculate-yield sale-price))
            (owner-payment (- sale-price platform-yield))
        )
        (asserts! (not (is-eq tx-sender owner)) err-not-seed-owner)
        (try! (stx-transfer? platform-yield tx-sender (var-get soil-bank)))
        (try! (stx-transfer? owner-payment tx-sender owner))
        (try! (plant-seed seed-id owner tx-sender))
        (map-delete seed-offer seed-id)
        (ok true)))

;; Admin functions

(define-public (close-vault)
    (begin
        (asserts! (is-eq tx-sender prime-gardener) err-gardener-only)
        (ok (var-set vault-active false))))

(define-public (open-vault)
    (begin
        (asserts! (is-eq tx-sender prime-gardener) err-gardener-only)
        (ok (var-set vault-active true))))

(define-public (set-soil-cost (new-cost uint))
    (begin
        (asserts! (is-eq tx-sender prime-gardener) err-gardener-only)
        (ok (var-set soil-cost new-cost))))

(define-public (add-vault-grower (user principal))
    (begin
        (asserts! (is-eq tx-sender prime-gardener) err-gardener-only)
        (ok (map-set vault-growers user true))))

(define-public (remove-vault-grower (user principal))
    (begin
        (asserts! (is-eq tx-sender prime-gardener) err-gardener-only)
        (ok (map-delete vault-growers user))))

(define-public (batch-add-growers (users (list 50 principal)))
    (begin
        (asserts! (is-eq tx-sender prime-gardener) err-gardener-only)
        (ok (map add-vault-grower-helper users))))

(define-public (activate-root (seed-id uint))
    (let ((owner (unwrap! (nft-get-owner? flora-seed seed-id) err-seed-not-grown)))
        (asserts! (is-eq tx-sender owner) err-not-seed-owner)
        (ok (map-set seed-root seed-id true))))

(define-public (deactivate-root (seed-id uint))
    (let ((owner (unwrap! (nft-get-owner? flora-seed seed-id) err-seed-not-grown)))
        (asserts! (is-eq tx-sender owner) err-not-seed-owner)
        (ok (map-delete seed-root seed-id))))

(define-public (set-yield-rate (new-rate uint))
    (begin
        (asserts! (is-eq tx-sender prime-gardener) err-gardener-only)
        (asserts! (<= new-rate u2000) err-invalid-yield)
        (ok (var-set yield-rate new-rate))))

(define-public (set-soil-bank (new-bank principal))
    (begin
        (asserts! (is-eq tx-sender prime-gardener) err-gardener-only)
        (ok (var-set soil-bank new-bank))))

(define-public (emergency-withdraw)
    (begin
        (asserts! (is-eq tx-sender prime-gardener) err-gardener-only)
        (let ((balance (stx-get-balance (as-contract tx-sender))))
            (if (> balance u0)
                (match (stx-transfer? balance (as-contract tx-sender) prime-gardener)
                    success (ok balance)
                    error (err error))
                (ok u0)))))

(define-public (set-vault-base-uri (new-uri (string-ascii 256)))
    (begin
        (asserts! (is-eq tx-sender prime-gardener) err-gardener-only)
        (asserts! (not (var-get vault-sealed)) err-vault-sealed)
        (ok (var-set vault-base-uri new-uri))))

(define-public (seal-vault)
    (begin
        (asserts! (is-eq tx-sender prime-gardener) err-gardener-only)
        (ok (var-set vault-sealed true))))

(define-public (set-plot-limit (new-limit uint))
    (begin
        (asserts! (is-eq tx-sender prime-gardener) err-gardener-only)
        (ok (var-set plot-limit new-limit))))

(define-public (batch-grow (recipient principal) (count uint) (base-genus (string-ascii 50)) (zone (string-ascii 256)) (climate (string-ascii 256)))
    (begin
        (asserts! (is-eq tx-sender prime-gardener) err-gardener-only)
        (asserts! (<= count u10) err-grow-limit-exceeded)
        (asserts! (<= (+ (var-get last-seed-id) count) (var-get plot-limit)) err-plot-full)
        (fold batch-grow-fold (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10) {
            recipient: recipient,
            base-genus: base-genus,
            zone: zone,
            climate: climate,
            count: count,
            grown: u0,
            success: true
        })
        (ok count)))

(define-private (batch-grow-fold (n uint) (data {recipient: principal, base-genus: (string-ascii 50), zone: (string-ascii 256), climate: (string-ascii 256), count: uint, grown: uint, success: bool}))
    (if (and (get success data) (<= (+ (get grown data) u1) (get count data)))
        (let ((seed-genus (default-to "Seed" (as-max-len? (concat (get base-genus data) " ") u64))))
            (match (grow-seed (get recipient data) seed-genus (get zone data) (get climate data) "")
                success (merge data {grown: (+ (get grown data) u1)})
                error (merge data {success: false})))
        data))

;; Initialize contract
(begin
    (print "FloraVault NFT contract deployed successfully")
    (print {prime-gardener: prime-gardener, plot-limit: (var-get plot-limit)}))